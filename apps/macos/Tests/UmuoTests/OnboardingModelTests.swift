import Foundation
import Testing
import UmuoCore
@testable import Umuo

// 首次引导的视图模型：语言与引擎经 applySettingsPatch 只交改了的键（审查 H6：存 Key 后连首选与默认模型一起存）、
// 本机 Ollama / LM Studio 探测、不抢已能用的首选、结束前等最后一次保存、走完记下 onboardingDone 并关窗。
// 假 backend 只记调用：不碰真实 Keychain、TCC 与网络。

private struct Rejected: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}

@MainActor
private class FakeOnboarding: OnboardingBackend {
    var stored: SettingsValues
    var patches: [SettingsValues] = []
    var rejectKeys: Set<String> = []
    var keys: [String: String] = [:]
    /// 供应商 → 模型列表；不在表里的当作连不上。
    var local: [String: [String]] = [:]
    var listed: [String] = []
    var perms = PermissionStatus(accessibility: false, screenRecording: false)
    var calls: [String] = []
    var closed = 0
    var translated: [String] = []
    var translateError: Error?
    var holdTranslation = false
    var pendingTranslation: ((Result<Void, EngineError>) -> Void)?
    /// 保存前的等待（模拟一次慢保存，看「结束」会不会等它）。
    var saveDelay: Duration?
    /// 探测本机模型的等待（模拟探测结果在引导结束之后才回来）。
    var listDelay: Duration?
    /// 控制 Key 状态返回的时刻，覆盖等待期间结束引导与更换首选的竞争。
    var holdKeyChecks = false
    var waitingKey: CheckedContinuation<Bool, Never>?
    var holdKeySaves = false
    var waitingSave: CheckedContinuation<Void, Never>?
    var keySaveFailure: Error?

    init(_ stored: SettingsValues) { self.stored = stored }

    func loadSettings() async throws -> SettingsValues { stored }

    func applyPatch(_ patch: SettingsValues) async throws -> SettingsValues {
        if let saveDelay { try? await Task.sleep(for: saveDelay) }
        await Task.yield()
        patches.append(patch)
        if let bad = patch.keys.first(where: rejectKeys.contains) { throw Rejected(message: "\(bad) 不合法") }
        stored.merge(patch) { _, new in new }
        return stored
    }

    func providers() async -> [ProviderDetail] {
        [
            ProviderDetail(id: "openai", label: "OpenAI", defaultModel: "gpt-4o-mini", suggestedModels: [],
                           keysUrl: "https://platform.openai.com/api-keys", requiresKey: true, requiresBaseUrl: false,
                           local: false),
            ProviderDetail(id: "anthropic", label: "Anthropic", defaultModel: "claude-3-5-haiku-latest", suggestedModels: [],
                           keysUrl: "", requiresKey: true, requiresBaseUrl: false, local: false),
            ProviderDetail(id: "ollama", label: "Ollama", defaultModel: "qwen2.5", suggestedModels: [], keysUrl: "",
                           requiresKey: false, requiresBaseUrl: false, local: true),
            ProviderDetail(id: "ollama-cloud", label: "Ollama Cloud", defaultModel: "gemma4:31b", suggestedModels: [],
                           keysUrl: "", requiresKey: true, requiresBaseUrl: false, local: false),
            ProviderDetail(id: "custom", label: "自定义端点", defaultModel: "", suggestedModels: [], keysUrl: "",
                           requiresKey: true, requiresBaseUrl: true, local: false),
        ]
    }

    func keyStatus(_ providerId: String) async throws -> Bool {
        if holdKeyChecks { return await withCheckedContinuation { waitingKey = $0 } }
        return keys[providerId] != nil
    }
    func saveApiKey(_ providerId: String, _ key: String) async throws {
        if holdKeySaves { await withCheckedContinuation { waitingSave = $0 } }
        if let keySaveFailure { throw keySaveFailure }
        keys[providerId] = key
    }

    func listModels(_ providerId: String) async throws -> [String] {
        listed.append(providerId)
        if let listDelay { try? await Task.sleep(for: listDelay) }
        guard let models = local[providerId] else { throw Rejected(message: "连不上") }
        return models
    }

    func permissions() async -> PermissionStatus { perms }
    func requestScreenRecording() async { calls.append("requestScreen") }
    func openSystemSettings(_ permission: PermissionKind) { calls.append("open:\(permission.rawValue)") }
    func openURL(_ url: String) { calls.append("url:\(url)") }

    func translateSample(_ text: String, completion: @escaping (Result<Void, EngineError>) -> Void) throws {
        if let translateError { throw translateError }
        translated.append(text)
        if holdTranslation { pendingTranslation = completion } else { completion(.success(())) }
    }

    func close() { closed += 1 }
}

private let defaults: SettingsValues = [
    "providerId": .string("openai"), "model": .string("gpt-4o-mini"), "targetLang": .string("zh-CN"),
    "secondaryTargetLang": .string("en"), "onboardingDone": .bool(false), "selectionHotkey": .string("Alt+D"),
]

@MainActor
private func loaded(_ backend: FakeOnboarding) async -> OnboardingModel {
    let model = OnboardingModel(backend: backend)
    model.t = Translate(locale: .zhCN)
    await model.load()
    return model
}

/// 等队列里的保存落定。
@MainActor
private func settle() async {
    for _ in 0 ..< 30 { await Task.yield() }
}

@MainActor
@Suite("首次引导视图模型")
struct OnboardingModelTests {
    @Test func 保存Key期间换供应商_不清空新草稿或改变首选() async throws {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        backend.holdKeySaves = true
        model.draftKey = "openai-key"
        let pending = Task { await model.saveKey() }
        await settle()
        let gate = try #require(backend.waitingSave)
        model.draftProvider = "anthropic"
        model.draftKey = "新草稿"
        await settle()
        gate.resume()
        await pending.value
        await settle()
        #expect(backend.keys["openai"] == "openai-key", "已发出的 Keychain 写入仍归原供应商")
        #expect(model.draftKey == "新草稿")
        #expect(!model.keyConfigured)
        #expect(backend.patches.isEmpty)
    }

    @Test func 同一供应商改了模型草稿_旧Key结果也不覆盖() async throws {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        model.draftProvider = "custom"
        model.draftModel = "旧模型"
        model.draftKey = "key"
        backend.holdKeySaves = true
        let pending = Task { await model.saveKey() }
        await settle()
        let gate = try #require(backend.waitingSave)
        model.draftModel = "新模型"
        gate.resume()
        await pending.value
        await settle()
        #expect(model.draftKey == "key")
        #expect(model.draftModel == "新模型")
        #expect(backend.patches.isEmpty)
    }

    @Test func 引导结束后保存Key才返回_不再写首选或显示迟到错误() async throws {
        for fails in [true, false] {
            let backend = FakeOnboarding(defaults)
            let model = await loaded(backend)
            model.draftProvider = "anthropic"
            model.draftKey = "key"
            backend.holdKeySaves = true
            if fails { backend.keySaveFailure = Rejected(message: "迟到错误") }
            let pending = Task { await model.saveKey() }
            await settle()
            let gate = try #require(backend.waitingSave)
            await model.finish()
            let notice = model.notice
            gate.resume()
            await pending.value
            await settle()
            #expect(backend.closed == 1)
            #expect(backend.patches == [["onboardingDone": .bool(true)]])
            #expect(model.notice == notice)
        }
    }

    @Test func 载入后从欢迎页开始且草稿供应商是当前首选() async {
        let model = await loaded(FakeOnboarding(defaults))
        #expect(model.isLoaded)
        #expect(model.step == .welcome)
        #expect(model.draftProvider == "openai")
        #expect(!model.keyConfigured)
        #expect(model.state.progress == (2, 5)) // 欢迎页 + 已有第一目标语言
    }

    @Test func 读不到设置时停在载入页并说明原因() async {
        final class Failing: FakeOnboarding {
            override func loadSettings() async throws -> SettingsValues { throw Rejected(message: "内核启动失败") }
        }
        let model = await loaded(Failing(defaults))
        #expect(!model.isLoaded)
        #expect(model.notice == "读取设置失败：内核启动失败")
    }

    @Test func 不阻止前进且第一页没有上一步() async {
        let model = await loaded(FakeOnboarding(defaults))
        model.previous()
        #expect(model.step == .welcome)
        for _ in 0 ..< 10 { model.next() }
        // 一步都没完成也能走到最后
        #expect(model.step == .practice)
    }

    @Test func 改语言只交那一个键() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        model.commit(["targetLang": .string("ja")])
        #expect(model.values.string("targetLang") == "ja")
        await settle()
        #expect(backend.patches == [["targetLang": .string("ja")]])
    }

    @Test func 存Key后首选与模型一起换成这家() async {
        // 审查 H6：只存 Key 不改首选的话，第一次划词仍走出厂的 OpenAI，报「缺少 Key」；沿用上一家的模型名会 404
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        model.draftProvider = "anthropic"
        model.draftKey = "  sk-ant-1  "
        await model.saveKey()
        await settle()
        #expect(backend.keys["anthropic"] == "sk-ant-1")
        #expect(backend.patches == [["providerId": .string("anthropic"), "model": .string("claude-3-5-haiku-latest")]])
        #expect(model.keyConfigured)
        #expect(model.draftKey.isEmpty)
        #expect(model.notice == "已保存 Anthropic 的 Key")
    }

    @Test func 自定义端点要填地址与模型_地址写进customBaseUrl_存Key用填写的模型() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        #expect(!model.needsEndpoint, "OpenAI 不需要地址框")
        model.draftProvider = "custom"
        #expect(model.needsEndpoint)
        _ = try? await model.saveEndpoint("  https://gateway.internal/v1  ")?.value
        #expect(backend.patches.last == ["customBaseUrl": .string("https://gateway.internal/v1")])
        #expect(model.draftEndpoint == "https://gateway.internal/v1")
        model.draftModel = " qwen-max "
        model.draftKey = "sk-c"
        await model.saveKey()
        await settle()
        #expect(backend.keys["custom"] == "sk-c")
        #expect(backend.patches.last == ["providerId": .string("custom"), "model": .string("qwen-max")])
    }

    @Test func 无鉴权自定义端点填地址和模型后可启用() async throws {
        var values = defaults
        values["customBaseUrl"] = .string("https://original.example/v1")
        let backend = FakeOnboarding(values)
        let model = await loaded(backend)
        model.draftProvider = "custom"
        model.setCustomEndpointAnonymous(true)
        #expect(!model.draftRequiresKey)
        #expect(!model.canUseAnonymousCustom)
        try await model.saveEndpoint(" http://192.0.2.10:8800/v1 ")?.value
        model.draftModel = " test-model "
        await model.useAnonymousCustom()
        await settle()
        #expect(backend.stored["providerId"] == .string("custom"))
        #expect(backend.stored["model"] == .string("test-model"))
        #expect(backend.stored["customBaseUrl"] == .string("https://original.example/v1"))
        #expect(backend.stored["customAnonymousBaseUrl"] == .string("http://192.0.2.10:8800/v1"))
        #expect(backend.keys["custom"] == nil)
        #expect(model.draftModel == "test-model")
        #expect(model.state.hasUsableEngine)
        #expect(OnboardingStep.model.isSatisfied(model.state))
        #expect(model.notice == model.t("onboarding.customModelSaved", ["model": "test-model", "provider": "自定义端点"]))
        #expect(!model.noticeIsError)

        backend.holdTranslation = true
        await model.practice()
        let failed = try #require(backend.pendingTranslation)
        failed(.failure(.Failed(message: "模型不可用")))
        #expect(!model.practiced)
        #expect(model.notice == "模型不可用")
        #expect(model.noticeIsError)
        #expect(model.state.hasUsableEngine)

        await model.practice()
        let completed = try #require(backend.pendingTranslation)
        completed(.success(()))
        #expect(model.practiced)
        #expect(!model.noticeIsError)
        #expect(model.state.hasUsableEngine)

        try await model.saveEndpoint("")?.value
        await settle()
        #expect(!model.state.hasUsableEngine)
    }

    @Test func 载入时从已保存设置初始化draftModel_切走再切回保留已保存模型() async {
        var values = defaults
        values["providerId"] = .string("custom")
        values["model"] = .string("saved-custom-model")
        values["customBaseUrl"] = .string("https://gw.internal/v1")
        let model = await loaded(FakeOnboarding(values))
        #expect(model.draftProvider == "custom")
        #expect(model.draftModel == "saved-custom-model")
        model.draftProvider = "openai"
        #expect(model.draftModel.isEmpty)
        model.draftProvider = "custom"
        #expect(model.draftModel == "saved-custom-model")
    }

    @Test func 自定义端点单独修改模型名不重输Key也能持久化() async throws {
        var values = defaults
        values["providerId"] = .string("custom")
        values["model"] = .string("old-model")
        values["customBaseUrl"] = .string("https://gw.internal/v1")
        let backend = FakeOnboarding(values)
        backend.keys["custom"] = "sk-c"
        let model = await loaded(backend)
        #expect(model.draftModel == "old-model")

        try await model.saveModel("  new-model  ")?.value
        await settle()
        #expect(model.draftModel == "new-model")
        #expect(backend.patches.last == ["model": .string("new-model")])
        #expect(backend.stored.string("model") == "new-model")
        #expect(model.notice == model.t("onboarding.modelSaved", ["model": "new-model"]))
        #expect(!model.noticeIsError)

        backend.rejectKeys = ["model"]
        await #expect(throws: Rejected.self) { try await model.saveModel("bad-model")?.value }
        await settle()
        #expect(model.draftModel == "new-model")
        #expect(backend.stored.string("model") == "new-model")
        #expect(model.noticeIsError)
    }

    @Test func 未启用自定义端点时改模型草稿不污染当前首选引擎() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        model.draftProvider = "custom"
        let task = model.saveModel("  qwen-max  ")
        #expect(task == nil)
        #expect(model.draftModel == "qwen-max")
        #expect(backend.patches.isEmpty)
        #expect(backend.stored.string("model") == "gpt-4o-mini")
    }

    @Test func 已保存的无鉴权自定义端点重新打开引导即算可用() async {
        var values = defaults
        values["providerId"] = .string("custom")
        values["model"] = .string("local-vllm")
        values["customAnonymousBaseUrl"] = .string("http://127.0.0.1:8000/v1")
        let model = await loaded(FakeOnboarding(values))
        #expect(model.draftModel == "local-vllm")
        #expect(model.state.hasUsableEngine)
        #expect(OnboardingStep.model.isSatisfied(model.state))
    }

    @Test func 云端供应商展示当前或默认模型且可验证连接() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        #expect(model.draftDisplayModel == "gpt-4o-mini")
        #expect(!model.canVerifyConnection)

        model.draftProvider = "anthropic"
        await settle()
        #expect(model.draftDisplayModel == "claude-3-5-haiku-latest")
        #expect(!model.canVerifyConnection)

        model.draftKey = "sk-ant"
        await model.saveKey()
        await settle()
        #expect(model.canVerifyConnection)

        await model.verifyConnection()
        #expect(model.notice == model.t("onboarding.verifyFailed", ["reason": "连不上"]))
        #expect(model.noticeIsError)

        backend.local["anthropic"] = ["claude-3-5-haiku-latest"]
        await model.verifyConnection()
        #expect(model.notice == model.t("onboarding.verifySuccess", ["provider": "Anthropic"]))
        #expect(!model.noticeIsError)
    }

    @Test func 自定义端点没填模型时不写空模型() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        model.draftProvider = "custom"
        model.draftKey = "k"
        await model.saveKey()
        await settle()
        #expect(backend.keys["custom"] == "k")
        #expect(backend.patches.last == ["providerId": .string("custom")])
    }

    @Test func OllamaCloud保存独立的Key并选用云端模型() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        model.draftProvider = "ollama-cloud"
        #expect(model.draftRequiresKey)
        model.draftKey = "sk-cloud"
        await model.saveKey()
        await settle()
        #expect(backend.keys["ollama-cloud"] == "sk-cloud")
        #expect(backend.keys["ollama"] == nil)
        #expect(backend.stored.string("providerId") == "ollama-cloud")
        #expect(backend.stored.string("model") == "gemma4:31b")
    }

    @Test func 重新运行引导换Key不把改过的模型改回默认() async {
        for (providerId, custom) in [("custom", "my-model"), ("openai", "gpt-4o")] {
            var values = defaults
            values["providerId"] = .string(providerId)
            values["model"] = .string(custom)
            let backend = FakeOnboarding(values)
            let model = await loaded(backend)
            #expect(model.draftProvider == providerId)
            model.draftKey = "sk-new"
            await model.saveKey()
            await settle()
            #expect(backend.keys[providerId] == "sk-new")
            #expect(backend.patches.last?["model"] == nil, "\(providerId)")
            #expect(backend.stored.string("model") == custom, "\(providerId)")
        }
    }

    @Test func 换了下拉里的供应商就清掉没保存的Key草稿() async {
        // 草稿是给上一个供应商填的：不清掉的话按「保存」会把它存到新供应商名下
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        model.draftKey = "sk-typed-for-openai"
        model.draftProvider = "anthropic"
        #expect(model.draftKey.isEmpty)
        await model.saveKey()
        #expect(backend.keys.isEmpty)
    }

    @Test func Key状态跟着下拉里选的供应商() async {
        let backend = FakeOnboarding(defaults)
        backend.keys = ["anthropic": "sk-ant"]
        let model = await loaded(backend)
        #expect(model.keyConfigured == false)
        model.draftProvider = "anthropic"
        await settle()
        #expect(model.keyConfigured == true)
        model.draftProvider = "openai"
        await settle()
        #expect(model.keyConfigured == false)
    }

    @Test func 首选是不需要Key的本机引擎时重新运行引导也算有引擎() async {
        var values = defaults
        values["providerId"] = .string("ollama")
        values["model"] = .string("qwen3-8b")
        let model = await loaded(FakeOnboarding(values))
        #expect(model.state.hasUsableEngine)
        #expect(OnboardingStep.model.isSatisfied(model.state))
    }

    @Test func 下拉草稿有Key或不需要Key也不能代替未配置的首选() async {
        for providerId in ["ollama", "anthropic"] {
            let backend = FakeOnboarding(defaults)
            backend.keys["anthropic"] = "sk-ant"
            let model = await loaded(backend)
            model.draftProvider = providerId
            await model.refreshKeyStatus()
            #expect(model.keyConfigured)
            #expect(!model.state.hasUsableEngine)
            #expect(!OnboardingStep.model.isSatisfied(model.state))
            #expect(backend.stored.string("providerId") == "openai")
            #expect(backend.patches.isEmpty)
        }
    }

    @Test func 首选可用时切到缺Key草稿不应丢掉完成度() async {
        let backend = FakeOnboarding(defaults)
        backend.keys["openai"] = "sk"
        let model = await loaded(backend)
        model.draftProvider = "anthropic"
        await model.refreshKeyStatus()
        #expect(!model.keyConfigured)
        #expect(model.state.hasUsableEngine)
    }

    @Test func 检测到本机模型但保存失败不能算有引擎() async {
        let backend = FakeOnboarding(defaults)
        backend.rejectKeys = ["providerId"]
        backend.local = ["ollama": ["qwen"]]
        let model = await loaded(backend)
        await model.detectLocal()
        await settle()
        #expect(model.localModel != nil)
        #expect(!model.state.hasUsableEngine)
        #expect(backend.stored.string("providerId") == "openai")
    }

    @Test func 空白Key不保存() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        model.draftKey = "   "
        await model.saveKey()
        #expect(backend.keys.isEmpty)
        #expect(backend.patches.isEmpty)
    }

    @Test func 首选用不了时探测到Ollama就换成它() async {
        let backend = FakeOnboarding(defaults)
        backend.local = ["ollama": ["qwen2.5:7b", "llama3"]]
        let model = await loaded(backend)
        await model.detectLocal()
        await settle()
        #expect(model.localModel == EngineChoice(providerId: "ollama", model: "qwen2.5:7b"))
        #expect(model.notice == "检测到本机模型：qwen2.5:7b（Ollama）", "与别家一样统一显示「模型（供应商）」")
        #expect(backend.patches == [["providerId": .string("ollama"), "model": .string("qwen2.5:7b")]])
        #expect(model.state.hasUsableEngine)
    }

    @Test func 引导结束后才回来的探测结果不再改首选() async {
        let backend = FakeOnboarding(defaults)
        backend.local = ["ollama": ["qwen2.5:7b"]]
        backend.listDelay = .milliseconds(50)
        let model = await loaded(backend)
        let detecting = Task { await model.detectLocal() }
        await model.finish()
        #expect(backend.closed == 1)
        await detecting.value
        await settle()
        #expect(backend.patches == [["onboardingDone": .bool(true)]])
        #expect(backend.stored["providerId"] == .string("openai"))
    }

    @Test func 关掉引导窗后才回来的探测结果也不改首选() async {
        let backend = FakeOnboarding(defaults)
        backend.local = ["ollama": ["qwen2.5:7b"]]
        backend.listDelay = .milliseconds(50)
        let model = await loaded(backend)
        let detecting = Task { await model.detectLocal() }
        await Task.yield()
        model.windowClosed()
        await detecting.value
        await settle()
        #expect(backend.patches.isEmpty)
    }

    @Test func 等Key状态时结束或关窗也不能让探测结果改首选() async throws {
        for closeWindow in [false, true] {
            let backend = FakeOnboarding(defaults)
            backend.local = ["ollama": ["qwen"]]
            let model = await loaded(backend)
            await settle()
            backend.holdKeyChecks = true
            let detecting = Task { await model.detectLocal() }
            for _ in 0 ..< 1000 where backend.waitingKey == nil { await Task.yield() }
            let waiting = try #require(backend.waitingKey)
            backend.holdKeyChecks = false
            if closeWindow { model.windowClosed() } else { await model.finish() }
            waiting.resume(returning: false)
            backend.waitingKey = nil
            await detecting.value
            await settle()
            #expect(backend.stored.string("providerId") == "openai")
            #expect(backend.patches == (closeWindow ? [] : [["onboardingDone": .bool(true)]]))
        }
    }

    @Test func 等Key状态期间换了首选就丢弃旧探测决策() async throws {
        let backend = FakeOnboarding(defaults)
        backend.local = ["ollama": ["qwen"]]
        backend.keys["anthropic"] = "sk-ant"
        let model = await loaded(backend)
        await settle()
        backend.holdKeyChecks = true
        let detecting = Task { await model.detectLocal() }
        for _ in 0 ..< 1000 where backend.waitingKey == nil { await Task.yield() }
        let waiting = try #require(backend.waitingKey)
        backend.holdKeyChecks = false
        let patch: SettingsValues = ["providerId": .string("anthropic"), "model": .string("claude")]
        let saving = model.commitTask(patch)
        try await saving?.value
        waiting.resume(returning: false)
        backend.waitingKey = nil
        await detecting.value
        await settle()
        #expect(backend.patches == [patch])
        #expect(backend.stored.string("providerId") == "anthropic")
    }

    @Test func 只探测本地Ollama并写入模型() async {
        let backend = FakeOnboarding(defaults)
        backend.local = ["ollama": ["qwen3-8b"]]
        let model = await loaded(backend)
        await model.detectLocal()
        await settle()
        #expect(backend.listed == ["ollama"])
        #expect(model.localModel == EngineChoice(providerId: "ollama", model: "qwen3-8b"))
        #expect(model.notice == "检测到本机模型：qwen3-8b（Ollama）")
        #expect(backend.patches == [["providerId": .string("ollama"), "model": .string("qwen3-8b")]])
    }

    @Test func 下拉选了本机供应商再探测_仍按首选有没有Key决定换不换() async {
        // Key 状态跟着下拉走、本机供应商算已配；但「首选此刻能不能用」看的是存着的首选，不是下拉
        let backend = FakeOnboarding(defaults)
        backend.local = ["ollama": ["qwen2.5:7b"]]
        let model = await loaded(backend)
        model.draftProvider = "ollama"
        await settle()
        await model.detectLocal()
        await settle()
        #expect(backend.patches == [["providerId": .string("ollama"), "model": .string("qwen2.5:7b")]])
    }

    @Test func 首选已能用时探测到本机模型也不抢() async {
        let backend = FakeOnboarding(defaults)
        backend.keys = ["openai": "sk"]
        backend.local = ["ollama": ["qwen2.5:7b"]]
        let model = await loaded(backend)
        #expect(model.keyConfigured)
        await model.detectLocal()
        await settle()
        #expect(model.localModel != nil)
        #expect(backend.patches.isEmpty)
    }

    @Test func 首选本来就是本机供应商时不覆盖他挑的模型() async {
        var values = defaults
        values["providerId"] = .string("ollama")
        values["model"] = .string("my-model")
        let backend = FakeOnboarding(values)
        backend.local = ["ollama": ["other"]]
        let model = await loaded(backend)
        await model.detectLocal()
        await settle()
        #expect(backend.patches.isEmpty)
    }

    @Test func 在跑但没有模型与压根没检测到说法不同() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        await model.detectLocal()
        #expect(model.notice == model.t("onboarding.localMissing"))
        #expect(model.localModel == nil)
        backend.local = ["ollama": []]
        await model.detectLocal()
        #expect(model.notice == model.t("onboarding.localNoModels"))
    }

    @Test func 翻一句看看走真实流水线() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        await model.practice()
        #expect(backend.translated == [OnboardingModel.sampleText])
        #expect(model.practiced)
        #expect(OnboardingStep.practice.isSatisfied(model.state))

        backend.translateError = Rejected(message: "没有 Key")
        let again = await loaded(backend)
        await again.practice()
        #expect(!again.practiced)
        #expect(again.notice == "没有 Key")
    }

    @Test func 初始载入失败记下loadError_重试后可正常进入引导() async {
        final class Flaky: FakeOnboarding {
            var shouldFail = true
            override func loadSettings() async throws -> SettingsValues {
                if shouldFail { throw Rejected(message: "内核尚未就绪") }
                return try await super.loadSettings()
            }
        }
        let backend = Flaky(defaults)
        let model = await loaded(backend)
        #expect(!model.isLoaded)
        #expect(!model.loading)
        #expect(model.loadError == "读取设置失败：内核尚未就绪")
        #expect(model.notice == "读取设置失败：内核尚未就绪")

        backend.shouldFail = false
        await model.load()
        #expect(model.isLoaded)
        #expect(!model.loading)
        #expect(model.loadError == nil)
        #expect(model.notice == nil)
    }

    @Test func 示例句随第一目标语言调整_目标为英文时使用非英文示例句() async {
        var values = defaults
        values["targetLang"] = .string("en")
        let backend = FakeOnboarding(values)
        let model = OnboardingModel(backend: backend)
        model.t = Translate(locale: .en)
        await model.load()
        #expect(model.sampleText == OnboardingModel.chineseSampleText)
        await model.practice()
        #expect(backend.translated == [OnboardingModel.chineseSampleText])

        #expect(OnboardingModel.sampleText(for: "en", locale: .ja) == "今日はいい天気ですね。コーヒーでも飲みに行きましょう。")
        #expect(OnboardingModel.sampleText(for: "en-US", locale: .fr) == "Il fait beau aujourd'hui, allons prendre un café.")
        #expect(OnboardingModel.sampleText(for: "ja", locale: .en) == OnboardingModel.sampleText)
    }

    @Test func 权限只在点了请求时才申请并重新检查() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        #expect(model.permissions.accessibility == false)
        backend.perms = PermissionStatus(accessibility: true, screenRecording: true)
        await model.requestScreenRecording()
        #expect(backend.calls == ["requestScreen"])
        #expect(model.state.accessibilityTrusted)
        #expect(OnboardingStep.permissions.isSatisfied(model.state))
    }

    @Test func 结束前等最后一次保存再记下走完并关窗() async {
        let backend = FakeOnboarding(defaults)
        backend.saveDelay = .milliseconds(30)
        let model = await loaded(backend)
        model.commit(["targetLang": .string("ja")])
        await model.finish()
        #expect(backend.patches == [["targetLang": .string("ja")], ["onboardingDone": .bool(true)]])
        #expect(backend.closed == 1)
    }

    @Test func 没有引擎也可以结束() async {
        let backend = FakeOnboarding(defaults)
        let model = await loaded(backend)
        #expect(!model.state.hasUsableEngine)
        await model.finish()
        #expect(backend.stored["onboardingDone"] == .bool(true))
        #expect(backend.closed == 1)
    }

    @Test func 记不下走完时不关窗并说明原因() async {
        let backend = FakeOnboarding(defaults)
        backend.rejectKeys = ["onboardingDone"]
        let model = await loaded(backend)
        await model.finish()
        #expect(backend.closed == 0)
        #expect(model.notice == "onboardingDone 不合法")
    }

    @Test func 前面的保存失败了也照样结束() async {
        let backend = FakeOnboarding(defaults)
        backend.rejectKeys = ["targetLang"]
        let model = await loaded(backend)
        model.commit(["targetLang": .string("xx")])
        await model.finish()
        #expect(backend.closed == 1)
        // 失败的那个字段退回存好的值
        #expect(model.values.string("targetLang") == "zh-CN")
    }
}

@Suite("首次引导：挑本机模型")
struct PickLocalTests {
    @Test func 按顺序挑第一家有模型的() {
        #expect(Onboarding.pickLocal([("ollama", .models(["a"])), ("lmstudio", .models(["b"]))])
            == .success(EngineChoice(providerId: "ollama", model: "a")))
        #expect(Onboarding.pickLocal([("ollama", .unreachable), ("lmstudio", .models(["b", "c"]))])
            == .success(EngineChoice(providerId: "lmstudio", model: "b")))
    }

    @Test func 没挑出来时区分在跑没模型与没检测到() {
        #expect(Onboarding.pickLocal([("ollama", .models([])), ("lmstudio", .unreachable)]) == .failure(.noModels))
        #expect(Onboarding.pickLocal([("ollama", .unreachable), ("lmstudio", .unreachable)]) == .failure(.missing))
        #expect(Onboarding.pickLocal([]) == .failure(.missing))
    }

    @Test func 仅探测本地Ollama() {
        #expect(Onboarding.localProviders == ["ollama"])
    }

    @Test func 探测到的供应商写进默认引擎() {
        #expect(Onboarding.engineForLocalModel("m", providerId: "lmstudio", keyConfigured: false, requiresKey: true)
            == EngineChoice(providerId: "lmstudio", model: "m"))
    }
}
