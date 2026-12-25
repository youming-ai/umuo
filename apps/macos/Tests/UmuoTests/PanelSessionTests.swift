import Testing
import UmuoCore
@testable import Umuo

// 浮窗视图模型的交互规则。
// backend 换成只记调用的假实现：不开窗口、不碰 Engine、剪贴板与 AX。

@MainActor
private final class FakeBackend: PanelBackend {
    var translated: [TranslateRequest] = []
    var cancelled = 0
    var hidden = 0
    var autoHidden = 0
    var abandonedTriggers = 0
    var copied: [String] = []
    var copyFailure: String?
    var spoken: [String] = []
    var replaceResult: String?
    var replaced: [(String, String, String?)] = []
    var composed: [(String, String?, String?)] = []
    var settingsOpened = 0
    var systemSettings: [PermissionKind] = []

    func translate(_ request: TranslateRequest) { translated.append(request) }
    func cancelTranslation() { cancelled += 1 }
    func hidePanel() { hidden += 1 }
    func autoHidePanel() { autoHidden += 1 }
    func abandonPendingTrigger() { abandonedTriggers += 1 }
    func copy(_ text: String) async -> String? {
        copied.append(text)
        return copyFailure
    }

    func speak(_ text: String) { spoken.append(text) }
    func stopSpeaking() {}
    func replace(_ text: String, original: String, owner: String?, target: String) async -> String? {
        replaced.append((text, original, owner))
        return replaceResult
    }

    func openCompose(text: String, translation: String?, owner: String?) { composed.append((text, translation, owner)) }
    func openSettings() { settingsOpened += 1 }
    func openSystemSettings(_ permission: PermissionKind) { systemSettings.append(permission) }
}

/// 写回要等测试放行才返回：用来模拟「写回期间浮窗换成了新的一次翻译」。
@MainActor
private final class SlowReplaceBackend: PanelBackend {
    private var pending: CheckedContinuation<String?, Never>?

    func translate(_: TranslateRequest) {}
    func cancelTranslation() {}
    func hidePanel() {}
    func autoHidePanel() {}
    func copy(_: String) async -> String? { nil }
    func speak(_: String) {}
    func stopSpeaking() {}
    func replace(_: String, original _: String, owner _: String?, target _: String) async -> String? {
        await withCheckedContinuation { pending = $0 }
    }

    func finish(_ result: String?) {
        pending?.resume(returning: result)
        pending = nil
    }

    func openCompose(text _: String, translation _: String?, owner _: String?) {}
    func openSettings() {}
    func openSystemSettings(_: PermissionKind) {}
}

private func route(_ id: UInt64) -> Route { Route(surface: "panel", requestId: id) }

private func start(_ id: UInt64, _ text: String = "Hello world", mode: String = "selection") -> TranslateEvent {
    .start(text: text, provider: "OpenAI", model: "gpt-4o-mini", targetLang: "中文", wordMode: false, mode: mode)
}

private let doneEvent = TranslateEvent.done(warning: nil, model: "gpt-4o-mini", inputTokens: 1, outputTokens: 1,
                                            estimated: false, firstTokenMs: nil, totalMs: 10,
                                            replaced: false)

/// 让 session 里起的 Task 跑完（假 backend 的方法都立即返回）。
private func settle() async {
    for _ in 0 ..< 20 { await Task.yield() }
}

@MainActor
private func translatedSession(mode: String = "selection", text: String = "Hello world")
    -> (PanelSession, FakeBackend)
{
    let backend = FakeBackend()
    let session = PanelSession(backend: backend)
    session.writeTarget = "取词目标"
    session.apply(route: route(1), event: start(1, text, mode: mode))
    session.apply(route: route(1), event: .delta(text: "你好世界"))
    session.apply(route: route(1), event: doneEvent)
    return (session, backend)
}

@Suite("浮窗视图模型")
@MainActor
struct PanelSessionTests {
    @Test func 新的一次翻译重置可改原文与提示() {
        let session = PanelSession(backend: FakeBackend())
        session.actionNotice = "上一次的提示"
        session.apply(route: route(1), event: start(1, "识别的原文", mode: "ocr"))
        #expect(session.draft == "识别的原文")
        #expect(session.actionNotice == nil)
    }

    @Test func 展开的长原文在下一次翻译开始时收回() {
        let session = PanelSession(backend: FakeBackend())
        session.apply(route: route(1), event: start(1, "很长的原文"))
        session.sourceExpanded = true
        session.apply(route: route(2), event: start(2, "下一段"))
        #expect(!session.sourceExpanded)
    }

    @Test func 被顶掉的旧请求不改窗口状态() async {
        let backend = FakeBackend()
        let session = PanelSession(backend: backend)
        session.apply(route: route(2), event: start(2, "新的"))
        // 迟到的旧 start：丢掉，可改原文不跟着变
        #expect(!session.apply(route: route(1), event: start(1, "旧的")))
        #expect(session.draft == "新的")
    }

    @Test func Esc翻译中取消_空闲时收起() {
        let backend = FakeBackend()
        let session = PanelSession(backend: backend)
        session.apply(route: route(1), event: start(1))
        session.escape()
        #expect(backend.cancelled == 1 && backend.hidden == 0)
        session.apply(route: route(1), event: doneEvent)
        session.escape()
        #expect(backend.cancelled == 1 && backend.hidden == 1)
    }

    @Test func 新按键已开始翻译_Start之前不能拿上一次的译文替换() {
        let (session, _) = translatedSession()
        #expect(session.canReplace)
        // 浮窗带着上一次的结果重新弹出，这次的 Start 还没到：此刻的归属已是新的应用
        session.pendingStart = 2
        #expect(!session.canReplace)
        // 被顶掉的旧请求迟到的事件不算这次的开始
        session.apply(route: route(1), event: doneEvent)
        #expect(!session.canReplace)
        session.apply(route: route(2), event: start(2, "下一段"))
        session.apply(route: route(2), event: .delta(text: "下一段的译文"))
        session.apply(route: route(2), event: doneEvent)
        #expect(session.canReplace)
    }

    @Test func 截断或没有原始目标时不能替换() {
        let (session, _) = translatedSession()
        session.writeTarget = nil
        #expect(!session.canReplace)
        session.writeTarget = "取词目标"
        session.apply(route: route(2), event: start(2))
        session.apply(route: route(2), event: .delta(text: "部分译文"))
        session.apply(route: route(2), event: .done(warning: "输出截断", model: "gpt-4o-mini",
                                                   inputTokens: 1, outputTokens: 1, estimated: false,
                                                   firstTokenMs: nil, totalMs: 10, replaced: false))
        #expect(session.canCopy)
        #expect(!session.canReplace)
    }

    @Test func 新按键在Start之前就出错_不再等待() {
        let (session, _) = translatedSession()
        session.pendingStart = 2
        session.apply(.error(PanelError(requestId: 2, message: "没有检测到选中的文本", actions: [],
                                        needsPermission: false, permission: nil, source: nil)))
        #expect(session.pendingStart == nil)
    }

    @Test func 新按键已开始翻译_Start之前按Esc也取消请求() {
        let (session, backend) = translatedSession()
        session.pendingStart = 2
        session.escape()
        #expect(backend.cancelled == 1, "静默替换否则会在浮窗收起后照样写回")
        #expect(backend.hidden == 0)
    }

    @Test func 等待的请求已被更新的提示顶掉_Esc照样收起() {
        // 取词慢时中途插进一条提示（showNotice 占了更新的请求号），取词完成才记下等待：它永远等不到 Start
        let (session, backend) = translatedSession()
        session.apply(route: route(3), event: start(3))
        session.apply(route: route(3), event: doneEvent)
        session.pendingStart = 2
        session.escape()
        #expect(backend.hidden == 1 && backend.cancelled == 0)
    }

    @Test func 点叉收起时放弃还没出结果的请求() {
        let (session, backend) = translatedSession()
        session.close()
        #expect(backend.hidden == 1 && backend.cancelled == 0, "已完成的不用取消")
        #expect(backend.abandonedTriggers == 1, "取词中的按键取完后不能再把浮窗弹回来")

        session.pendingStart = 2
        session.close()
        #expect(backend.cancelled == 1)
        session.apply(route: route(3), event: start(3))
        session.close()
        #expect(backend.cancelled == 2 && backend.hidden == 3, "流式中点叉同样取消，不只是藏起来")
    }

    @Test func 半截译文不能复制替换() {
        let backend = FakeBackend()
        let session = PanelSession(backend: backend)
        session.apply(route: route(1), event: start(1))
        session.apply(route: route(1), event: .delta(text: "你好"))
        #expect(!session.canCopy && !session.canReplace)
        session.copy()
        session.replace()
        #expect(backend.copied.isEmpty && backend.replaced.isEmpty)
    }

    @Test func 出错时保留的半段译文能复制但不能替换() {
        let backend = FakeBackend()
        let session = PanelSession(backend: backend)
        session.locale = .en
        session.apply(route: route(1), event: start(1))
        session.apply(route: route(1), event: .delta(text: "你好"))
        session.apply(route: route(1), event: .error(message: "连接中断",
                                                     details: .init(kind: "network", params: ["detail": "DNS"]),
                                                     actions: [.retry], needsPermission: false,
                                                     permission: nil, source: nil))
        #expect(session.errorText == "Network connection failed: DNS")
        #expect(session.canCopy)
        #expect(!session.canReplace)
    }

    @Test func 错误按界面语言展示_未知分类回退_取消静默收尾() {
        let session = PanelSession()
        session.locale = .ja
        session.apply(route: route(1), event: .error(message: "模型不可用",
                                                     details: .init(kind: "model_unavailable", params: ["model": "gpt-4o"]),
                                                     actions: [.openModelSettings], needsPermission: false,
                                                     permission: nil, source: nil))
        #expect(session.errorText == "モデルを利用できません：gpt-4o")
        session.apply(route: route(2), event: .error(message: "fallback",
                                                     details: .init(kind: "future_kind", params: [:]), actions: [],
                                                     needsPermission: false, permission: nil, source: nil))
        #expect(session.errorText == "fallback")

        session.apply(route: route(3), event: start(3))
        session.apply(route: route(3), event: .delta(text: "partial"))
        let cancelled = TranslateEvent.error(message: "请求已取消", details: .init(kind: "cancelled", params: [:]),
                                             actions: [], needsPermission: false, permission: nil, source: nil)
        #expect(!session.apply(route: route(2), event: cancelled))
        #expect(session.apply(route: route(3), event: cancelled))
        #expect(session.state.status == .idle)
        #expect(session.errorText == nil && !session.canCopy)
        #expect(!session.apply(route: route(3), event: .delta(text: "late")))

        session.pendingStart = 4
        #expect(session.apply(route: route(4), event: cancelled))
        #expect(session.pendingStart == nil && session.errorText == nil)
    }

    @Test func 替换原文写回浮窗归属的应用并说明结果() async {
        let (session, backend) = translatedSession()
        session.locale = .en
        session.owner = "4242"
        backend.replaceResult = session.t("requestError.write_target_changed")
        session.replace()
        await settle()
        #expect(session.actionNotice == "Could not replace: The active app changed. The original text was left unchanged.")
        // 失败了可以再试
        #expect(session.canReplace)

        backend.replaceResult = nil
        session.replace()
        await settle()
        #expect(backend.replaced.map(\.0) == ["你好世界", "你好世界"])
        #expect(backend.replaced.map(\.1) == ["Hello world", "Hello world"], "写入前要按原文核对选区")
        #expect(backend.replaced.map(\.2) == ["4242", "4242"])
        #expect(session.actionNotice == "Replaced")
    }

    @Test func 替换原文只写回一次_连点与成功后再点都不重复插入() async {
        let (session, backend) = translatedSession()
        session.owner = "4242"
        session.replace()
        session.replace() // 双击：第一次还没回来
        #expect(!session.canReplace)
        await settle()
        session.replace() // 成功之后再点
        await settle()
        #expect(backend.replaced.count == 1)
        #expect(!session.canReplace)

        // 新的一次翻译又可以替换
        session.apply(route: route(2), event: start(2))
        session.apply(route: route(2), event: .delta(text: "新的译文"))
        session.apply(route: route(2), event: doneEvent)
        #expect(session.canReplace)
    }

    @Test func 静默替换已写回与OCR结果不给替换原文() {
        let replacedDone = TranslateEvent.done(warning: nil, model: "gpt-4o-mini", inputTokens: 1, outputTokens: 1,
                                               estimated: false, firstTokenMs: nil, totalMs: 10, replaced: true)
        let session = PanelSession(backend: FakeBackend())
        session.apply(route: route(1), event: start(1, mode: "silentReplace"))
        session.apply(route: route(1), event: .delta(text: "你好世界"))
        session.apply(route: route(1), event: replacedDone)
        #expect(!session.canReplace)

        // 静默替换被守卫拦下、没有写回：仍可手动替换
        let (refused, _) = translatedSession(mode: "silentReplace")
        #expect(refused.canReplace)

        let (ocr, _) = translatedSession(mode: "ocr", text: "截图里的字")
        #expect(!ocr.canReplace)
    }

    @Test func 写回期间换了新翻译_旧结果的提示不落在新译文上() async {
        let backend = SlowReplaceBackend()
        let session = PanelSession(backend: backend)
        session.apply(route: route(1), event: start(1))
        session.apply(route: route(1), event: .delta(text: "你好世界"))
        session.apply(route: route(1), event: doneEvent)
        session.owner = "4242"
        session.writeTarget = "第一次的目标"
        session.replace()
        await settle()
        session.writeTarget = "第二次的目标"
        session.apply(route: route(2), event: start(2, "Another"))
        backend.finish(nil)
        await settle()
        #expect(session.actionNotice == nil)
        session.apply(route: route(2), event: .delta(text: "另一句"))
        session.apply(route: route(2), event: doneEvent)
        #expect(session.canReplace)
    }

    @Test func 复制失败要说出来() async {
        let (session, backend) = translatedSession()
        session.copy()
        await settle()
        #expect(backend.copied == ["你好世界"])
        #expect(session.actionNotice == nil)
        #expect(session.copied, "复制成功要在按钮上看得到")
        backend.copyFailure = "复制失败：剪贴板不可用：写入失败"
        session.copy()
        await settle()
        #expect(session.actionNotice == "复制失败：剪贴板不可用：写入失败")
        #expect(!session.copied, "这次没复制成功，不能还显示已复制")
    }

    @Test func 换了结果不再显示已复制() async {
        let (session, _) = translatedSession()
        session.copy()
        await settle()
        #expect(session.copied)
        session.apply(route: route(2), event: start(2, "Another"))
        #expect(!session.copied, "新的一次结果还没复制过")
    }

    @Test func OCR结果窗的重译保住ocr模式() {
        let (session, backend) = translatedSession(mode: "ocr", text: "识别有错")
        session.retry()
        #expect(backend.translated.last?.mode == .ocr)

        // 没改原文、或改成空白：不给重译
        #expect(!session.canRetranslateDraft)
        session.draft = "   "
        #expect(!session.canRetranslateDraft)
        session.draft = "  识别无误 "
        session.retranslateDraft()
        #expect(backend.translated.last?.text == "识别无误")
        #expect(backend.translated.last?.mode == .ocr)
    }

    @Test func 重试_划词走首次翻译的路径_OCR保住模式() {
        let backend = FakeBackend()
        let session = PanelSession(backend: backend)
        session.apply(route: route(1), event: start(1, " Hello "))
        session.apply(route: route(1), event: .error(message: "", details: .init(kind: "rate_limited", params: [:]),
                                                     actions: [.retry], needsPermission: false,
                                                     permission: nil, source: nil))
        session.retry()
        #expect(backend.translated.last?.mode == .selection)
        #expect(backend.translated.last?.text == " Hello ")

        session.apply(route: route(2), event: start(2, "截图里的字", mode: "ocr"))
        session.apply(route: route(2), event: .error(message: "", details: .init(kind: "timeout", params: [:]),
                                                     actions: [.retry], needsPermission: false,
                                                     permission: nil, source: nil))
        session.retry()
        #expect(backend.translated.last?.mode == .ocr)
    }

    @Test func 缺权限的错误送去对应的系统设置面板() {
        let backend = FakeBackend()
        let session = PanelSession(backend: backend)
        session.apply(.error(PanelError(requestId: 3, message: "", actions: [], needsPermission: true,
                                        permission: .screenRecording, source: nil)))
        #expect(session.errorText == "缺少系统权限。")
        session.openSystemSettings()
        session.apply(.error(PanelError(requestId: 4, message: "需要系统权限：辅助功能", actions: [],
                                        needsPermission: true, permission: .accessibility, source: nil)))
        #expect(session.errorText == "需要系统权限：辅助功能")
        session.openSystemSettings()
        #expect(backend.systemSettings == [.screenRecording, .accessibility])
    }

    @Test func 只有打开模型设置的建议才给模型设置按钮() {
        let session = PanelSession()
        session.apply(.error(PanelError(requestId: nil, message: "x", actions: [.openModelSettings],
                                        needsPermission: false, permission: nil, source: nil)))
        #expect(session.offersModelSettings)
        session.apply(.error(PanelError(requestId: nil, message: "x", actions: [.retry, .checkNetwork],
                                        needsPermission: false, permission: nil, source: nil)))
        #expect(!session.offersModelSettings)
    }

    @Test func 在撰写窗打开带上原文译文与浮窗归属() {
        let (session, backend) = translatedSession()
        session.owner = "777"
        session.openCompose()
        #expect(backend.composed.map(\.0) == ["Hello world"])
        #expect(backend.composed.map(\.1) == ["你好世界"])
        #expect(backend.composed.map(\.2) == ["777"])
    }

    @Test func 只有OCR结果窗的原文可编辑() {
        #expect(!translatedSession(mode: "selection").0.editableSource)
        #expect(translatedSession(mode: "ocr").0.editableSource)
    }

    @Test func 钉住是窗口状态() {
        let session = PanelSession()
        #expect(session.capturesGlobalEscape)
        session.togglePin()
        #expect(session.pinned)
        #expect(!session.capturesGlobalEscape, "钉住且空闲时不应抢占全局 Esc")
        session.apply(route: route(1), event: start(1))
        #expect(session.capturesGlobalEscape, "钉住状态下流式翻译进行中仍可按 Esc 取消")
        session.apply(route: route(1), event: doneEvent)
        #expect(!session.capturesGlobalEscape, "流式翻译完成后再次释放全局 Esc")
        session.pendingStart = 2
        #expect(session.capturesGlobalEscape, "钉住时已发请求、Start 还没到，也要能按 Esc 取消")
        session.apply(route: route(2), event: start(2))
        session.apply(route: route(2), event: doneEvent)
        #expect(session.pendingStart == nil)
        session.togglePin()
        #expect(!session.pinned)
        #expect(session.capturesGlobalEscape)
    }

    @Test func 词卡完成后可复制替换与在撰写窗打开() async {
        let backend = FakeBackend()
        let session = PanelSession(backend: backend)
        session.writeTarget = "取词目标"
        session.owner = "4242"

        session.apply(route: route(1), event: .start(text: "hello", provider: "OpenAI", model: "gpt-4o-mini",
                                                     targetLang: "中文", wordMode: true, mode: "selection"))
        session.apply(route: route(1), event: .card(word: "hello", phonetic: "/həˈloʊ/",
                                                    senses: [.init(partOfSpeech: "int.", definition: "你好"),
                                                             .init(partOfSpeech: "n.", definition: "问候")]))
        #expect(!session.canCopy && !session.canReplace, "词卡流式未完成时仍不能复制或替换")

        session.apply(route: route(1), event: doneEvent)
        #expect(session.hasContent)
        #expect(session.canCopy)
        #expect(session.canReplace)

        session.copy()
        await settle()
        #expect(backend.copied == ["你好"])
        #expect(session.copied)
        #expect(session.isCopied("你好"))

        session.replace()
        await settle()
        #expect(backend.replaced.map(\.0) == ["你好"])
        #expect(backend.replaced.map(\.1) == ["hello"])
        #expect(backend.replaced.map(\.2) == ["4242"])
        #expect(session.actionNotice == "已替换原文")
        #expect(!session.canReplace)

        session.openCompose()
        #expect(backend.composed.map(\.0) == ["hello"])
        #expect(backend.composed.map(\.1) == ["你好"])
        #expect(backend.composed.map(\.2) == ["4242"])
    }

    @Test func 词卡无释义回退到原词且保留OCR与截断守卫() async {
        let backend = FakeBackend()
        let session = PanelSession(backend: backend)
        session.writeTarget = "取词目标"
        session.owner = "4242"

        // 原文为空、词卡无释义：仍以原词作为主文本，有内容且可复制与替换
        session.apply(route: route(1), event: .start(text: "", provider: "OpenAI", model: "gpt-4o-mini",
                                                     targetLang: "中文", wordMode: true, mode: "selection"))
        session.apply(route: route(1), event: .card(word: "hello", phonetic: nil, senses: []))
        session.apply(route: route(1), event: doneEvent)
        #expect(session.hasContent)
        #expect(session.canCopy && session.canReplace)
        session.copy()
        await settle()
        #expect(backend.copied == ["hello"])

        // OCR 模式下的词卡可复制但不可替换
        session.apply(route: route(2), event: .start(text: "hello", provider: "OpenAI", model: "gpt-4o-mini",
                                                     targetLang: "中文", wordMode: true, mode: "ocr"))
        session.apply(route: route(2), event: .card(word: "hello", phonetic: nil,
                                                    senses: [.init(partOfSpeech: "int.", definition: "你好")]))
        session.apply(route: route(2), event: doneEvent)
        #expect(session.canCopy)
        #expect(!session.canReplace)

        // 有截断提醒的词卡可复制但不可替换
        session.apply(route: route(3), event: .start(text: "hello", provider: "OpenAI", model: "gpt-4o-mini",
                                                     targetLang: "中文", wordMode: true, mode: "selection"))
        session.apply(route: route(3), event: .card(word: "hello", phonetic: nil,
                                                    senses: [.init(partOfSpeech: "int.", definition: "你好")]))
        session.apply(route: route(3), event: .done(warning: "输出截断", model: "gpt-4o-mini",
                                                    inputTokens: 1, outputTokens: 1, estimated: false,
                                                    firstTokenMs: nil, totalMs: 10, replaced: false))
        #expect(session.canCopy)
        #expect(!session.canReplace)
    }

    @Test func 新的一次翻译重置原文截断标记() {
        let session = PanelSession(backend: FakeBackend())
        session.apply(route: route(1), event: start(1, "第一段很长的原文"))
        session.sourceTruncated = true
        session.sourceExpanded = true
        session.apply(route: route(2), event: start(2, "短原文"))
        #expect(!session.sourceTruncated)
        #expect(!session.sourceExpanded)
    }

    @Test func 流式翻译取消重置回空闲时自动收起浮窗() {
        let backend = FakeBackend()
        let session = PanelSession(backend: backend)
        let cancelled = TranslateEvent.error(message: "请求已取消", details: .init(kind: "cancelled", params: [:]),
                                             actions: [], needsPermission: false, permission: nil, source: nil)

        session.apply(route: route(1), event: start(1, "Hello"))
        session.apply(route: route(1), event: .delta(text: "你"))
        session.escape()
        #expect(backend.cancelled == 1 && backend.hidden == 0)

        #expect(session.apply(route: route(1), event: cancelled))
        #expect(session.state.status == .idle)
        #expect(backend.autoHidden == 1, "取消回到空白状态后应自动收起，不留空卡片")

        // 已有更新的请求等待接棒时，旧请求的取消不应把浮窗藏掉
        session.apply(route: route(2), event: start(2, "Second"))
        session.pendingStart = 3
        #expect(session.apply(route: route(2), event: cancelled))
        #expect(session.state.status == .idle)
        #expect(backend.autoHidden == 1, "还有更新的请求在等 Start，浮窗应继续显示")

        // 连正在等的请求自己也被取消时再收起
        #expect(session.apply(route: route(3), event: cancelled))
        #expect(session.pendingStart == nil)
        #expect(backend.autoHidden == 2 && backend.hidden == 0)
    }

    @Test func 流式高度调整节流合并高频增量_终态与交互立即调整() {
        var throttle = PanelFitThrottle(interval: 0.07)
        // 首次有效测量前未真正调整窗口（fitted == false），不应节流第一次真实高度测量
        #expect(throttle.request(streaming: false, immediate: true, now: 1.0) == .immediate)
        throttle.didFire(now: 1.0, fitted: false)
        #expect(throttle.request(streaming: true, now: 1.01) == .immediate)
        throttle.didFire(now: 1.01, fitted: true)

        // 流式增量落在 70 ms 窗口内：第一次排延迟，后续增量直接合并
        if case let .delay(delay) = throttle.request(streaming: true, now: 1.03) {
            #expect(abs(delay - 0.05) < 0.001)
        } else {
            Issue.record("流式窗口内应返回延迟决策")
        }
        #expect(throttle.request(streaming: true, now: 1.04) == .coalesce)
        #expect(throttle.request(streaming: true, now: 1.05) == .coalesce)

        // 状态切到完成 / 出错 / 空闲，或用户展开原文 / 编辑 OCR：取消延迟并立即排程
        #expect(throttle.request(streaming: false, now: 1.055) == .immediate)
        #expect(throttle.request(streaming: false, now: 1.056) == .coalesce)
        throttle.didFire(now: 1.056, fitted: true)

        // 用户在流式中显式触发立即调整（如展开原文）也绕过节流
        if case .delay = throttle.request(streaming: true, now: 1.06) {} else {
            Issue.record("流式窗口内应先进入延迟态")
        }
        #expect(throttle.request(streaming: true, immediate: true, now: 1.065) == .immediate)
        throttle.reset()
        #expect(throttle.lastFitTime == nil)
        #expect(throttle.request(streaming: true, now: 1.07) == .immediate)
    }

    @Test func 词卡模式下顶栏隐藏重复朗读菜单_紧凑按钮热区不小于24pt() {
        let card = WordCard(word: "hello", phonetic: "/həˈloʊ/",
                            senses: [.init(partOfSpeech: "int.", definition: "你好")])
        #expect(!PanelView.showsSpeakMenu(hasContent: false, card: nil))
        #expect(PanelView.showsSpeakMenu(hasContent: true, card: nil))
        #expect(!PanelView.showsSpeakMenu(hasContent: true, card: card))
        #expect(PanelButton.compactHitSize.width >= 24 && PanelButton.compactHitSize.height >= 24)
    }
}
