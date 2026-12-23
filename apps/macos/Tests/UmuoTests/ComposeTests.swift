import Testing
import UmuoCore
@testable import Umuo

// 撰写窗：纯规则（粘贴目标、请求构造）与视图模型的调度、回译、提交。
// backend 换成只记调用的假实现：不开窗口、不碰 Engine、剪贴板、AX，也不投递按键。

@MainActor
private final class FakeBackend: ComposeBackend {
    var translated: [TranslateRequest] = []
    var translateFailure: String?
    var commits: [(text: String, paste: Bool, owner: String?)] = []
    var commitFailure: String?
    var hidden = 0
    var spoken: [String] = []
    var recorded: [UInt64] = []

    func translate(_ request: TranslateRequest) -> String? {
        translated.append(request)
        return translateFailure
    }

    func commit(_ text: String, paste: Bool, owner: String?) async -> (delivered: Bool, notice: String?) {
        commits.append((text, paste, owner))
        return (commitFailure == nil, commitFailure)
    }

    func hideCompose() { hidden += 1 }
    func recordCommitted(_ requestId: UInt64) async { recorded.append(requestId) }
    func speak(_ text: String) { spoken.append(text) }
    var block: LicenseBlock?
    func licenseBlock() -> LicenseBlock? { block }
}

private func route(_ id: UInt64) -> Route { Route(surface: "compose", requestId: id) }

private func start(_ text: String) -> TranslateEvent {
    .start(text: text, provider: "OpenAI", model: "gpt-4o-mini", targetLang: "en", wordMode: false, mode: "compose")
}

private let doneEvent = TranslateEvent.done(warning: nil, model: "gpt-4o-mini", inputTokens: 1, outputTokens: 1,
                                            estimated: false, firstTokenMs: nil, totalMs: 10,
                                            replaced: false)

private func errorEvent(_ message: String) -> TranslateEvent {
    .error(message: message, details: nil, actions: [], needsPermission: false, permission: nil, source: nil)
}

/// 让 session 里起的 Task 跑完（防抖传 0、假 backend 的方法都立即返回）。
private func settle() async {
    for _ in 0 ..< 20 { await Task.yield() }
    try? await Task.sleep(for: .milliseconds(20))
}

/// 等到条件成立（最多约 2 秒）。并行跑测试时主线程忙，固定让出几次不一定够。
@MainActor
private func until(_ condition: () -> Bool) async {
    for _ in 0 ..< 200 where !condition() {
        try? await Task.sleep(for: .milliseconds(10))
    }
}

@MainActor
private func session(debounce: Duration = .zero) -> (ComposeSession, FakeBackend) {
    let backend = FakeBackend()
    let session = ComposeSession(backend: backend, debounce: debounce)
    return (session, backend)
}

/// 一次完整的主译文：在输入框里写下原文、等它真的发出去，再 start → delta → done。
@MainActor
private func translate(_ session: ComposeSession, id: UInt64, source: String = "你好", translation: String = "Hello") async {
    session.input = source
    await until { session.sentText == source }
    session.apply(route: route(id), event: start(source))
    session.apply(route: route(id), event: .delta(text: translation))
    session.apply(route: route(id), event: doneEvent)
}

@Suite("撰写窗的纯规则")
struct ComposeRulesTests {
    @Test func 前台是umuo自己时没有粘贴目标() {
        // 从历史窗「再次编辑」唤出：前台是 umuo 自己，⌘⇧↩ 不该往那里粘贴。
        #expect(ComposeRules.owner("42", own: "42") == nil)
        #expect(ComposeRules.owner(nil, own: "42") == nil)
        #expect(ComposeRules.owner("7", own: "42") == "7")
    }

    @Test func 粘贴目标每次按来源重新算() {
        let target = ComposeRules.ownerForCaller
        // 浮窗点「在撰写窗打开」：用浮窗归属的应用
        #expect(target("42", "7", "42") == "7")
        // 撰写窗一直开着、当初由 A(9) 唤出，用户在 B(7) 划词后从浮窗打开：目标应为 B
        #expect(target("9", "7", "42") == "7")
        // 浮窗归属是 umuo 自己（截图翻译）：退回当前前台的外部应用，没有就没有目标
        #expect(target("9", "42", "42") == "9")
        #expect(target("42", "42", "42") == nil)
        // 历史窗「再次编辑」不带浮窗归属：前台是 umuo 自己时没有目标
        #expect(target("42", nil, "42") == nil)
    }

    @Test func 主译文请求只带用户选过的覆盖且交trim过的文本() throws {
        let plain = try #require(ComposeRules.request("  你好  ", .init()))
        #expect(plain.text == "你好")
        #expect(plain.mode == .compose)
        #expect(plain.sourceOverride == nil && plain.targetOverride == nil)

        let chosen = try #require(ComposeRules.request("你好", .init(sourceLang: "zh-CN", targetLang: "ja")))
        #expect(chosen.sourceOverride == "zh-CN")
        #expect(chosen.targetOverride == "ja")
        #expect(chosen.focusSource == nil)
    }

    @Test func 只有空白时不发请求() {
        #expect(ComposeRules.request(" \n\t ", .init()) == nil)
    }

    @Test func 快捷键Esc收起_命令回车提交_带Shift还要粘贴() {
        #expect(ComposeKey.of(keyCode: 53, command: false, shift: false, composing: false) == .escape)
        #expect(ComposeKey.of(keyCode: 36, command: true, shift: false, composing: false) == .commit(paste: false))
        #expect(ComposeKey.of(keyCode: 36, command: true, shift: true, composing: false) == .commit(paste: true))
        #expect(ComposeKey.of(keyCode: 76, command: true, shift: false, composing: false) == .commit(paste: false))
        // 不带 ⌘ 的回车是换行，交给输入框
        #expect(ComposeKey.of(keyCode: 36, command: false, shift: false, composing: false) == nil)
        #expect(ComposeKey.of(keyCode: 0, command: true, shift: false, composing: false) == nil)
    }

    @Test func 命令T立即翻译_控制T仍是输入框的对调字符() {
        // kVK_ANSI_T = 17。调用方把 ⌃ 并进 command，所以另传 control 区分 ⌘T 与 ⌃T
        #expect(ComposeKey.of(keyCode: 17, command: true, shift: false, composing: false, control: false) == .translate)
        #expect(ComposeKey.of(keyCode: 17, command: true, shift: false, composing: false, control: true) == nil)
        #expect(ComposeKey.of(keyCode: 17, command: true, shift: true, composing: false, control: false) == nil)
        #expect(ComposeKey.of(keyCode: 17, command: false, shift: false, composing: false, control: false) == nil)
        #expect(ComposeKey.of(keyCode: 17, command: true, shift: false, composing: true, control: false) == nil)
    }

    @Test func 输入法组字时Esc与回车属于输入法() {
        #expect(ComposeKey.of(keyCode: 53, command: false, shift: false, composing: true) == nil)
        #expect(ComposeKey.of(keyCode: 36, command: true, shift: false, composing: true) == nil)
    }
}

@Suite("撰写窗视图模型")
@MainActor
struct ComposeSessionTests {
    @Test func 停下输入后带着当前选择发一次() async {
        let (session, backend) = session()
        session.overrides.targetLang = "ja"
        session.input = "你好"
        await settle()
        #expect(backend.translated.map(\.text) == ["你好"])
        #expect(backend.translated.first?.targetOverride == "ja")
    }

    @Test func 连续输入只在停下之后发最后那一版() async throws {
        let (session, backend) = session(debounce: .milliseconds(50))
        session.input = "你"
        session.input = "你好"
        session.input = "你好呀"
        await until { !backend.translated.isEmpty }
        // 再多等几个防抖周期：被顶掉的计时不该迟到地再发一次
        try await Task.sleep(for: .milliseconds(200))
        #expect(backend.translated.map(\.text) == ["你好呀"])
    }

    @Test func 翻译中的新输入只排队_这次结束后才发() async {
        let (session, backend) = session()
        session.input = "第一版"
        await settle()
        session.apply(route: route(1), event: start("第一版"))
        session.input = "第二版"
        await settle()
        #expect(backend.translated.map(\.text) == ["第一版"])
        session.apply(route: route(1), event: doneEvent)
        #expect(backend.translated.map(\.text) == ["第一版", "第二版"])
    }

    @Test func 主译文出错同样推动排队的那一次() async {
        let (session, backend) = session()
        session.input = "第一版"
        await settle()
        session.input = "第二版"
        await settle()
        session.apply(route: route(1), event: errorEvent("网络错误"))
        #expect(backend.translated.map(\.text) == ["第一版", "第二版"])
    }

    @Test(arguments: [false, true])
    func 清空输入或停用自动翻译_丢弃已排队的自动请求(disable: Bool) async {
        let (session, backend) = session()
        session.input = "第一版"
        await until { backend.translated.count == 1 }
        session.input = "第二版"
        await until { session.queue.pending == "第二版" }
        if disable { session.autoTranslate = false } else { session.input = "" }
        session.apply(route: route(1), event: errorEvent("网络错误"))
        #expect(backend.translated.map(\.text) == ["第一版"])
    }

    @Test func 有截断警告时不粘回_仍能复制() async {
        let (session, backend) = session()
        session.input = "你好"
        await until { backend.translated.count == 1 }
        session.apply(route: route(1), event: start("你好"))
        session.apply(route: route(1), event: .delta(text: "Hel"))
        session.apply(route: route(1), event: .done(warning: "译文可能不完整", model: "mock",
                      inputTokens: 1, outputTokens: 1, estimated: false,
                      firstTokenMs: nil, totalMs: 10, replaced: false))
        session.commit(paste: true)
        await settle()
        #expect(backend.commits.isEmpty)
        session.commit(paste: false)
        await until { backend.commits.count == 1 }
        #expect(backend.commits.map(\.paste) == [false])
    }

    @Test func 关掉自动翻译时输入不发_再打开就按当前输入发() async {
        let (session, backend) = session()
        session.autoTranslate = false
        session.input = "你好"
        await settle()
        #expect(backend.translated.isEmpty)
        session.autoTranslate = true
        await settle()
        #expect(backend.translated.map(\.text) == ["你好"])
    }

    @Test func 关掉自动翻译时手动翻译按当前输入发一次() async {
        let (session, backend) = session()
        session.autoTranslate = false
        session.input = "你好"
        await settle()
        #expect(backend.translated.isEmpty)
        session.translateNow()
        await settle()
        #expect(backend.translated.map(\.text) == ["你好"])
    }

    @Test func 从浮窗带过来的原文只填输入框_自动翻译关着就不翻() async {
        let (session, backend) = session()
        session.autoTranslate = false
        session.prefill("Hello world")
        await settle()
        #expect(session.input == "Hello world")
        #expect(backend.translated.isEmpty)
    }

    @Test func 换一个下拉就按新选择再翻一次() async {
        let (session, backend) = session()
        session.input = "你好"
        await settle()
        await translate(session, id: 1)
        session.overrides.targetLang = "ja"
        await settle()
        #expect(backend.translated.count == 2)
        #expect(backend.translated.last?.targetOverride == "ja")
    }

    @Test func 没能发出去时显示原因并且不卡在翻译中() async {
        let (session, backend) = session()
        backend.translateFailure = "内核启动中…"
        session.input = "第一版"
        await settle()
        #expect(session.state.status == .error)
        #expect(session.state.error == "内核启动中…")
        #expect(!session.queue.streaming)
        backend.translateFailure = nil
        session.input = "第二版"
        await settle()
        #expect(backend.translated.map(\.text) == ["第一版", "第二版"])
    }

    @Test func 流式中途不能提交() async {
        let (session, backend) = session()
        session.apply(route: route(1), event: start("你好"))
        session.apply(route: route(1), event: .delta(text: "Hel"))
        #expect(!session.settled)
        session.commit(paste: false)
        await settle()
        #expect(backend.translated.isEmpty)
        #expect(backend.commits.isEmpty)
        #expect(backend.recorded.isEmpty, "没提交成的不进历史")
    }

    @Test func 提交带上唤出时记下的目标并说明结果() async {
        let (session, backend) = session()
        session.owner = "7"
        await translate(session, id: 1)
        session.commit(paste: true)
        await settle()
        #expect(backend.commits.count == 1)
        #expect(backend.commits.first?.text == "Hello")
        #expect(backend.commits.first?.paste == true)
        #expect(backend.commits.first?.owner == "7")
        #expect(backend.recorded == [1], "提交的这一版才记历史")
        #expect(session.notice == "已复制并粘贴")
        session.commit(paste: false)
        await settle()
        #expect(session.notice == "已复制译文")
    }

    @Test func 改了原文之后旧译文不能提交() async {
        let (session, backend) = session(debounce: .seconds(60))
        session.input = "你好"
        session.flushInput()
        session.apply(route: route(1), event: start("你好"))
        session.apply(route: route(1), event: .delta(text: "Hello"))
        session.apply(route: route(1), event: doneEvent)
        #expect(session.settled)
        // 防抖还没到点：译文区仍是上一版，不能提交
        session.input = "你好呀"
        #expect(!session.settled)
        session.commit(paste: false)
        await settle()
        #expect(backend.commits.isEmpty)
        #expect(backend.recorded.isEmpty)
        // 改回同一版原文（只差首尾空白）又能提交
        session.input = " 你好 "
        #expect(session.settled)
    }

    @Test func 新请求发出但尚未开始时不能提交旧译文() async {
        let (session, backend) = session()
        await translate(session, id: 1)
        session.input = "下一版"
        session.translateNow()
        #expect(backend.translated.last?.text == "下一版")
        #expect(!session.settled)
        session.commit(paste: false)
        await settle()
        #expect(backend.commits.isEmpty)
        #expect(backend.recorded.isEmpty)
    }

    @Test func 关掉自动翻译后改了原文或语言都不能提交旧译文() async {
        let (session, _) = session()
        await translate(session, id: 1)
        #expect(session.settled)
        session.autoTranslate = false
        session.input = "再见"
        #expect(!session.settled)
        session.input = "你好"
        #expect(session.settled)
        session.overrides.targetLang = "ja"
        #expect(!session.settled)
    }

    @Test func 提交失败时说出原因() async {
        let (session, backend) = session()
        backend.commitFailure = "译文已复制到剪贴板，但原来的应用没能回到前台，没有自动粘贴。可以手动 ⌘V。"
        await translate(session, id: 1)
        session.commit(paste: true)
        await settle()
        #expect(backend.recorded.isEmpty)
        #expect(session.notice == "提交失败：译文已复制到剪贴板，但原来的应用没能回到前台，没有自动粘贴。可以手动 ⌘V。")
    }

    @Test func 重试走调度器() async {
        let (session, backend) = session()
        session.input = "你好"
        await settle()
        session.apply(route: route(1), event: start("你好"))
        session.apply(route: route(1), event: errorEvent("网络错误"))
        session.retry()
        #expect(backend.translated.map(\.text) == ["你好", "你好"])
        // 重试的这次还没结束：再来一次输入只排队
        session.input = "你好呀"
        await settle()
        #expect(backend.translated.count == 2)
    }

    @Test func Esc只收起() {
        let (session, backend) = session()
        session.escape()
        #expect(backend.hidden == 1)
    }

    @Test func 词卡朗读交给backend() {
        let (session, backend) = session()
        session.speak("hello")
        #expect(backend.spoken == ["hello"])
    }

    @Test func 词卡结果完成后可以提交并粘贴主释义() async {
        let (session, backend) = session()
        session.owner = "7"
        session.input = "hello"
        await until { session.sentText == "hello" }
        session.apply(route: route(1), event: .start(text: "hello", provider: "OpenAI", model: "gpt-4o-mini",
                                                     targetLang: "zh-CN", wordMode: true, mode: "compose"))
        session.apply(route: route(1), event: .card(word: "hello", phonetic: "/həˈloʊ/",
                                                    senses: [.init(partOfSpeech: "int.", definition: "你好")]))
        #expect(!session.settled && !session.canPaste, "流式未完成时词卡不能提交")

        session.apply(route: route(1), event: doneEvent)
        #expect(session.settled)
        #expect(session.canPaste)

        session.commit(paste: true)
        await settle()
        #expect(backend.commits.count == 1)
        #expect(backend.commits.first?.text == "你好")
        #expect(backend.commits.first?.paste == true)
        #expect(backend.commits.first?.owner == "7")
        #expect(backend.recorded == [1])
        #expect(session.notice == "已复制并粘贴")

        session.commit(paste: false)
        await settle()
        #expect(backend.commits.count == 2)
        #expect(backend.commits.last?.text == "你好")
        #expect(backend.commits.last?.paste == false)
        #expect(session.notice == "已复制译文")
    }

    @Test func 词卡无释义回退原词_有截断提醒时不能自动粘贴() async {
        let (session, backend) = session()
        session.input = "hello"
        await until { session.sentText == "hello" }
        session.apply(route: route(1), event: .start(text: "hello", provider: "OpenAI", model: "gpt-4o-mini",
                                                     targetLang: "zh-CN", wordMode: true, mode: "compose"))
        session.apply(route: route(1), event: .card(word: "hello", phonetic: nil, senses: []))
        session.apply(route: route(1), event: .done(warning: "译文可能不完整", model: "mock",
                                                    inputTokens: 1, outputTokens: 1, estimated: false,
                                                    firstTokenMs: nil, totalMs: 10, replaced: false))
        #expect(session.settled)
        #expect(!session.canPaste)

        session.commit(paste: true)
        await settle()
        #expect(backend.commits.isEmpty)

        session.commit(paste: false)
        await until { backend.commits.count == 1 }
        #expect(backend.commits.first?.text == "hello")
        #expect(backend.commits.first?.paste == false)
    }

    @Test func 出错带模型设置建议时提供打开模型设置入口() {
        let (session, _) = session()
        session.apply(route: route(1), event: .error(message: "缺少 API Key", details: nil,
                                                     actions: [.retry, .openModelSettings],
                                                     needsPermission: false, permission: nil, source: nil))
        #expect(ComposeView.offersModelSettings(for: session.state))

        session.apply(route: route(2), event: .error(message: "网络超时", details: nil,
                                                     actions: [.retry],
                                                     needsPermission: false, permission: nil, source: nil))
        #expect(!ComposeView.offersModelSettings(for: session.state))
    }

    @Test func 复制提交收起窗口后仍发出读屏播报() async {
        let app = AppModel(arguments: [], bundleIdentifier: nil)
        let controller = ComposeController(app: app)
        controller.session.locale = .en
        var announced: [String] = []
        controller.announce = { announced.append($0) }
        controller.copyClipboard = { _ in nil }

        let ok = await controller.commit("Hello", paste: false, owner: nil)
        #expect(ok.delivered && ok.notice == nil)
        #expect(announced == [controller.session.t("compose.copied")])

        controller.copyClipboard = { _ in UserText("error.copyFailed") }
        let failed = await controller.commit("Hello", paste: false, owner: nil)
        #expect(!failed.delivered && failed.notice != nil)
        #expect(announced.count == 1, "复制失败留在撰写窗里提示，不重复播报复制成功")
    }

    @Test func 译文页头仅在非词卡非流式且已有译文时提供朗读按钮() async {
        let (session, _) = session()
        #expect(!ComposeView.offersSpeakTranslation(for: session.state))

        session.apply(route: route(1), event: start("你好"))
        session.apply(route: route(1), event: .delta(text: "Hello"))
        #expect(!ComposeView.offersSpeakTranslation(for: session.state), "流式翻译进行中不显示朗读按钮")

        session.apply(route: route(1), event: doneEvent)
        #expect(ComposeView.offersSpeakTranslation(for: session.state))

        // 词卡自带朗读按钮，译文页头不重复显示
        session.apply(route: route(2), event: .start(text: "hello", provider: "OpenAI", model: "gpt-4o-mini",
                                                     targetLang: "zh-CN", wordMode: true, mode: "compose"))
        session.apply(route: route(2), event: .card(word: "hello", phonetic: "/həˈloʊ/",
                                                    senses: [.init(partOfSpeech: "int.", definition: "你好")]))
        session.apply(route: route(2), event: doneEvent)
        #expect(!ComposeView.offersSpeakTranslation(for: session.state))
    }
}

@Suite("撰写窗：许可证门控")
@MainActor
struct ComposeLicenseTests {
    private let block = LicenseBlock(message: "到期", purchase: {}, enterKey: {})

    @Test func 窗口开着时到期_输入与重试都不再发_激活后重试照常() async {
        let (session, backend) = session()
        await translate(session, id: 1)
        backend.block = block
        session.input = "再翻一句"
        await until { session.licenseBlock != nil }
        session.retry()
        session.translateNow()
        #expect(backend.translated.count == 1)
        #expect(session.licenseBlock?.message == "到期")
        #expect(session.main.state.translation == "Hello", "已有译文留着")
        #expect(session.input == "再翻一句")

        backend.block = nil
        session.retry()
        #expect(session.licenseBlock == nil)
        #expect(backend.translated.last?.text == "再翻一句")
    }

    @Test func 到期前发出的翻译照常完成() async {
        let (session, backend) = session()
        session.input = "你好"
        await until { session.sentText == "你好" }
        session.apply(route: route(1), event: start("你好"))
        backend.block = block
        session.apply(route: route(1), event: .delta(text: "Hello"))
        session.apply(route: route(1), event: doneEvent)
        #expect(session.main.state.translation == "Hello")
    }
}
