import Foundation
import Observation
import UmuoCore

/// 首次引导往外要做的事。正式实现是 `EngineOnboardingBackend`（转给设置窗的 `EngineSettingsBackend`，
/// Keychain、权限、模型列表只有一份实现），测试换成只记调用的假实现——不碰真实 Keychain、TCC 与网络。
@MainActor
protocol OnboardingBackend: AnyObject {
    func loadSettings() async throws -> SettingsValues
    /// 只交改了的顶层键（`applySettingsPatch`），返回规范化之后的整份设置。
    func applyPatch(_ patch: SettingsValues) async throws -> SettingsValues
    func providers() async -> [ProviderDetail]
    func keyStatus(_ providerId: String) async throws -> Bool
    func saveApiKey(_ providerId: String, _ key: String) async throws
    func listModels(_ providerId: String) async throws -> [String]
    func permissions() async -> PermissionStatus
    func requestScreenRecording() async
    func openSystemSettings(_ permission: PermissionKind)
    func openURL(_ url: String)
    /// 「翻一句看看」：走与划词完全相同的流水线，浮窗弹出来显示结果。
    func translateSample(_ text: String, completion: @escaping (Result<Void, EngineError>) -> Void) throws
    /// 引导走完：关掉窗口（关掉而不是隐藏：之后用「重新运行首次引导」再打开）。
    func close()
    /// 正在试用：只有这时才说明试用（老用户永久免费，已激活与自行编译的也不用说）。
    var isTrial: Bool { get }
}

extension OnboardingBackend {
    var isTrial: Bool { false }
}

/// 首次启动引导的视图模型（PRD §7.4，ARCHITECTURE §4.11）。
///
/// 两条刻意的产品规则：**不阻止前进**（权限可以稍后授予、模型可以稍后再配），**但要说清后果**
/// （一个引擎都没有时最后一页写明「现在结束的话翻不了任何东西」）。
///
/// 引导里改的语言与引擎都**真的写进设置**（审查 H6），与设置窗同一条 `SettingsQueue`：逐个保存、每次只交自己改的键、
/// 失败时界面退回存好的值。结束前等最后一次保存落定，否则窗口关掉时最后一次改动可能还在路上。
@MainActor @Observable
final class OnboardingModel {
    /// 默认英文示例句：当第一目标语言不是英文时使用，够短、看一眼就知道翻得对不对。
    static let sampleText = "The quick brown fox jumps over the lazy dog."
    /// 第一目标语言是英文时的默认非英文示例句，避免落到第二目标语言。
    static let chineseSampleText = "今天天气不错，我们去喝杯咖啡吧。"

    /// 按当前第一目标语言与界面语言选择试译示例句：
    /// 目标语言为英文时提供非英文句子（按界面语言优先匹配，其余回落中文），否则提供英文句子。
    static func sampleText(for targetLang: String, locale: AppLocale) -> String {
        let primary = targetLang.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard primary == "en" || primary.hasPrefix("en-") || primary.hasPrefix("en_") else {
            return sampleText
        }
        switch locale {
        case .zhTW: return "今天天氣不錯，我們去喝杯咖啡吧。"
        case .ja: return "今日はいい天気ですね。コーヒーでも飲みに行きましょう。"
        case .ko: return "오늘 날씨가 참 좋네요. 커피 한잔 마시러 갈까요?"
        case .fr: return "Il fait beau aujourd'hui, allons prendre un café."
        case .de: return "Heute ist schönes Wetter, lass uns einen Kaffee trinken gehen."
        case .es: return "Hace buen tiempo hoy, vamos a tomar un café."
        case .vi: return "Hôm nay thời tiết đẹp quá, chúng ta đi uống cà phê nhé."
        case .zhCN, .en: return chineseSampleText
        }
    }

    let backend: OnboardingBackend
    var step = OnboardingStep.welcome
    private(set) var queue: SettingsQueue<JSONValue>?
    private(set) var loading = false
    private(set) var loadError: String?
    private(set) var providers: [ProviderDetail] = []
    private(set) var keyConfigured = false
    /// 探测到的本机模型（供应商 + 模型名）。
    private(set) var localModel: EngineChoice?
    private(set) var detecting = false
    private(set) var verifying = false
    private(set) var permissions = PermissionStatus()
    private(set) var practiced = false
    private(set) var practicing = false
    private struct ConfiguredEngine: Equatable {
        let source: ModelListSource
        let model: String
    }
    private(set) var noticeIsError = false
    var notice: String? {
        didSet { if notice == nil { noticeIsError = false } }
    }

    /// 模型这一步的草稿：选中的供应商与还没保存的 Key。
    /// 换供应商就清掉 Key 草稿：它属于上一个供应商，留着的话按「保存」会把它存到新供应商名下；Key 状态也改查这一家。
    /// 切回当前已保存的首选供应商时恢复已保存的模型名，切到别的供应商时清空，避免把上一家的模型名带过去。
    var draftProvider = "" {
        didSet {
            guard draftProvider != oldValue else { return }
            draftRevision += 1
            draftKey = ""
            draftModel = draftProvider == values.string("providerId") ? values.string("model") : ""
            Task { await refreshKeyStatus() }
        }
    }
    var draftKey = "" {
        didSet { if draftKey != oldValue { draftRevision += 1 } }
    }
    /// 自定义端点的模型名，需在引导中填写。
    var draftModel = "" {
        didSet { if draftModel != oldValue { draftRevision += 1 } }
    }

    var t = Translate(locale: .source)

    @ObservationIgnored private var lastSave: Task<Void, Error>?
    @ObservationIgnored private var draftRevision = 0
    @ObservationIgnored private var keySave = 0
    /// 引导已经结束（点了「完成」、或窗口被关掉）。之后才回来的探测结果不能再改设置里的首选引擎。
    @ObservationIgnored private var ended = false
    /// 最近一次查 Key 状态的序号：结果回来时下拉可能又换了，只认最后一次。
    @ObservationIgnored private var keyCheck = 0
    /// 草稿的 Key 状态只用于输入框；完成度必须对应已经保存的首选引擎。
    @ObservationIgnored private var engineCheck = 0
    private var configuredEngine: ConfiguredEngine?

    init(backend: OnboardingBackend) {
        self.backend = backend
    }

    var values: SettingsValues { queue?.current ?? [:] }
    var isLoaded: Bool { queue != nil }
    var sampleText: String { Self.sampleText(for: values.string("targetLang"), locale: t.locale) }

    private func setNotice(_ text: String, isError: Bool = false) {
        noticeIsError = isError
        notice = text
    }

    private var currentEngine: EngineChoice {
        EngineChoice(providerId: values.string("providerId"), model: values.string("model"))
    }

    private var currentEngineConfiguration: ConfiguredEngine {
        ConfiguredEngine(source: ModelListSource(values), model: currentEngine.model)
    }

    var state: OnboardingState {
        OnboardingState(targetLang: values.string("targetLang"),
                        keyConfigured: configuredEngine == currentEngineConfiguration,
                        accessibilityTrusted: permissions.accessibility == true,
                        screenRecordingGranted: permissions.screenRecording == true,
                        inputMonitoringReady: !permissions.needsInputMonitoring || permissions.inputMonitoring == true,
                        practiced: practiced)
    }

    var draftDetail: ProviderDetail? { providers.first { $0.id == draftProvider } }
    var draftRequiresKey: Bool { values.requiresKey(for: draftDetail) }
    var draftIsAnonymousCustom: Bool { draftProvider == "custom" && values.customEndpointIsAnonymous }

    /// 选中的供应商是否需要用户填地址。
    var needsEndpoint: Bool { draftDetail?.requiresBaseUrl ?? false }

    /// 当前鉴权模式下已保存的自定义地址。
    var draftEndpoint: String { values.string(values.customEndpointUrlKey) }

    /// 非自定义端点（云端供应商）在引导页展示的当前或默认模型名。
    var draftDisplayModel: String {
        if draftProvider == values.string("providerId") {
            let saved = values.string("model").trimmingCharacters(in: .whitespacesAndNewlines)
            if !saved.isEmpty { return saved }
        }
        return draftDetail?.defaultModel ?? ""
    }

    /// 当前选中的云端或自定义端点是否具备验证连接的条件（本机 Ollama 由下方「检测本机模型」负责）。
    var canVerifyConnection: Bool {
        guard let detail = draftDetail, !detail.local else { return false }
        if detail.requiresBaseUrl {
            let hasUrl = !draftEndpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            return hasUrl && (draftIsAnonymousCustom || keyConfigured)
        }
        return keyConfigured
    }

    /// 打开窗口时载入。失败时页面停在载入页并说明原因，支持重试。
    func load() async {
        guard !loading else { return }
        loading = true
        loadError = nil
        notice = nil
        defer { loading = false }
        do {
            let current = try await backend.loadSettings()
            providers = await backend.providers()
            queue = SettingsQueue(initial: current) { [backend] patch in try await backend.applyPatch(patch) }
            draftProvider = current.string("providerId")
            draftModel = current.string("model")
            permissions = await backend.permissions()
            await refreshKeyStatus()
            await refreshEngineStatus()
        } catch {
            let message = t("onboarding.settingsFailed", ["reason": SettingsRules.message(error)])
            loadError = message
            setNotice(message, isError: true)
        }
    }

    /// 查下拉里选中的供应商有没有配 Key。本机模型（不需要 Key）算已配，与设置窗同一条规则。
    func refreshKeyStatus() async {
        let providerId = draftProvider
        keyCheck += 1
        let mine = keyCheck
        if !draftRequiresKey {
            keyConfigured = true
            return
        }
        do {
            let configured = try await backend.keyStatus(providerId)
            guard mine == keyCheck else { return }
            keyConfigured = configured
        } catch {
            guard mine == keyCheck else { return }
            keyConfigured = false
            // 读不出（钥匙串拒绝）不等于没配：说出原因，免得用户以为 Key 丢了
            setNotice(SettingsRules.message(error), isError: true)
        }
    }

    /// 按保存成功的引擎检查完成度，探测结果或下拉草稿都不能代替实际配置。
    private func refreshEngineStatus() async {
        await queue?.settled()
        engineCheck += 1
        let mine = engineCheck
        let requested = currentEngineConfiguration
        guard let detail = providers.first(where: { $0.id == requested.source.providerId }) else {
            configuredEngine = nil
            return
        }
        let configured: Bool
        if values.requiresKey(for: detail) {
            configured = (try? await backend.keyStatus(requested.source.providerId)) ?? false
        } else if detail.id == "custom" {
            // 无鉴权自定义端点不需要 Key，但必须已保存非空地址与模型名才算可用。
            configured = !requested.source.url.isEmpty
                && !requested.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } else {
            configured = true
        }
        guard mine == engineCheck, requested == currentEngineConfiguration else { return }
        configuredEngine = configured ? requested : nil
    }

    func commit(_ patch: SettingsValues) {
        _ = commitTask(patch)
    }

    /// 同 `commit`，但把保存任务交回去：草稿输入框据此在失败时退回原值。
    @discardableResult
    func commitTask(_ patch: SettingsValues) -> Task<Void, Error>? {
        guard let queue else { return nil }
        let task = queue.commit(patch)
        lastSave = task
        Task {
            do {
                try await task.value
                await refreshEngineStatus()
            } catch { self.setNotice(SettingsRules.message(error), isError: true) }
        }
        return task
    }

    /// 保存选中供应商的地址，写法与设置的引擎页一致；不合法的地址由内核拒绝，原因显示在提示行。
    func saveEndpoint(_ url: String) -> Task<Void, Error>? {
        draftRevision += 1
        let url = url.trimmingCharacters(in: .whitespacesAndNewlines)
        return commitTask([values.customEndpointUrlKey: .string(url)])
    }

    /// 保存自定义端点的模型名：当前已启用该供应商时立即写入设置，未启用时只更新草稿供「保存 Key」或「使用此模型」提交。
    @discardableResult
    func saveModel(_ raw: String) -> Task<Void, Error>? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let previous = draftModel
        let providerId = draftProvider
        draftModel = trimmed
        guard values.string("providerId") == providerId else { return nil }
        let revision = draftRevision
        guard let task = commitTask(["model": .string(trimmed)]) else { return nil }
        return Task {
            do {
                try await task.value
                guard !ended, revision == draftRevision, values.string("providerId") == providerId else { return }
                if !trimmed.isEmpty {
                    setNotice(t("onboarding.modelSaved", ["model": trimmed]))
                }
            } catch {
                if draftModel == trimmed, draftProvider == providerId { draftModel = previous }
                throw error
            }
        }
    }

    func setCustomEndpointAnonymous(_ anonymous: Bool) {
        draftRevision += 1
        draftKey = ""
        if let task = commitTask(["customAnonymousBaseUrl": anonymous ? .string("") : .null]) {
            Task {
                _ = await task.result
                await refreshKeyStatus()
            }
        }
    }

    var canUseAnonymousCustom: Bool {
        draftIsAnonymousCustom
            && !draftEndpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !draftModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func useAnonymousCustom() async {
        let revision = draftRevision
        await queue?.settled()
        guard revision == draftRevision else { return }
        guard !ended, canUseAnonymousCustom else { return }
        let chosenModel = draftModel.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let task = commitTask(["providerId": .string("custom"),
                                     "model": .string(chosenModel)])
        else { return }
        do {
            try await task.value
            guard !ended, revision == draftRevision else { return }
            draftModel = chosenModel
            let savedRevision = draftRevision
            await refreshEngineStatus()
            guard !ended, savedRevision == draftRevision else { return }
            let providerLabel = draftDetail?.label ?? "custom"
            setNotice(t("onboarding.customModelSaved", ["model": chosenModel, "provider": providerLabel]))
        } catch {
            guard !ended else { return }
            setNotice(SettingsRules.message(error), isError: true)
        }
    }

    /// 用当前已保存的 Key 或端点拉一次模型列表，确认连接与凭证可用（同设置窗「拉取模型」）。
    func verifyConnection() async {
        guard !verifying, !ended, canVerifyConnection else { return }
        let providerId = draftProvider
        let providerLabel = draftDetail?.label ?? providerId
        let revision = draftRevision
        verifying = true
        defer { verifying = false }
        await queue?.settled()
        guard !ended, revision == draftRevision, draftProvider == providerId else { return }
        do {
            _ = try await backend.listModels(providerId)
            guard !ended, revision == draftRevision, draftProvider == providerId else { return }
            setNotice(t("onboarding.verifySuccess", ["provider": providerLabel]))
        } catch {
            guard !ended, revision == draftRevision, draftProvider == providerId else { return }
            setNotice(t("onboarding.verifyFailed", ["reason": SettingsRules.message(error)]), isError: true)
        }
    }

    // MARK: - 步骤

    func next() { if let next = step.next { step = next } }
    func previous() { if let previous = step.previous { step = previous } }

    // MARK: - 模型

    /// 存 Key 之后首选换成这家；换了供应商时模型用它的默认模型（`engineForSavedKey`，审查 H6）。
    func saveKey() async {
        let key = draftKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, !ended, draftRequiresKey else { return }
        let providerId = draftProvider
        let detail = draftDetail
        let revision = draftRevision
        let typed = draftModel.trimmingCharacters(in: .whitespacesAndNewlines)
        let needsEndpoint = detail?.requiresBaseUrl ?? false
        keySave += 1
        let mine = keySave
        do {
            try await backend.saveApiKey(providerId, key)
            guard !ended, mine == keySave, revision == draftRevision else { return }
            // 已发出的 Keychain 写入不能撤回；只有仍属于当前草稿的结果才更新界面与首选。
            keyCheck += 1
            draftKey = ""
            keyConfigured = true
            // 模型：需要端点的供应商用用户填的；没填或未改动时只有**换了供应商**才用新供应商的默认模型（沿用上一家的会 404）。
            // 重新运行引导只换 Key 时保留模型；自定义端点没有默认模型。
            let sameProvider = providerId == values.string("providerId")
            let fallback = sameProvider ? nil : detail?.defaultModel
            let modelChanged = !sameProvider || typed != values.string("model")
            let chosen = needsEndpoint && !typed.isEmpty && modelChanged ? typed : fallback
            let engine = Onboarding.engineForSavedKey(providerId: providerId, defaultModel: chosen)
            var patch: SettingsValues = ["providerId": .string(engine.providerId)]
            if !engine.model.isEmpty { patch["model"] = .string(engine.model) }
            if needsEndpoint, !typed.isEmpty { draftModel = typed }
            commit(patch)
            setNotice(t("onboarding.keySaved", ["provider": detail?.label ?? providerId]))
        } catch {
            guard !ended, mine == keySave, revision == draftRevision else { return }
            setNotice(SettingsRules.message(error), isError: true)
        }
    }

    /// 探测本地 Ollama。探测到了、且首选此刻用不了，才把首选换成它。
    func detectLocal() async {
        guard !detecting else { return }
        detecting = true
        defer { detecting = false }
        var probes: [(providerId: String, probe: Onboarding.LocalProbe)] = []
        for providerId in Onboarding.localProviders {
            do { probes.append((providerId, .models(try await backend.listModels(providerId)))) } catch {
                probes.append((providerId, .unreachable))
            }
        }
        // 探测要走网络：结果回来时用户可能已经走完或关掉了引导，这时不再动首选
        guard !ended else { return }
        switch Onboarding.pickLocal(probes) {
        case let .success(found):
            localModel = found
            setNotice(t("onboarding.detectedModel", ["model": detectedLabel(found)]))
            // 看存着的首选有没有 Key，不看 `keyConfigured`：那是下拉里选中的那一家
            let requestedEngine = currentEngine
            let current = requestedEngine.providerId
            let requiresKey = values.requiresKey(for: providers.first { $0.id == current })
            // 读不出 Key 时按「有」处理：情况不明不替用户换掉首选引擎
            let currentHasKey = requiresKey ? (try? await backend.keyStatus(current)) ?? true : true
            guard !ended, requestedEngine == currentEngine else { return }
            if let engine = Onboarding.engineForLocalModel(found.model, providerId: found.providerId,
                                                           keyConfigured: currentHasKey, requiresKey: requiresKey)
            {
                commit(["providerId": .string(engine.providerId), "model": .string(engine.model)])
            }
        case let .failure(miss):
            localModel = nil
            setNotice(miss == .noModels ? t("onboarding.localNoModels") : t("onboarding.localMissing"))
        }
    }

    /// 探测结果的显示：一律「模型（供应商）」，看得出是哪一家本机服务上的模型。
    func detectedLabel(_ found: EngineChoice) -> String {
        let label = providers.first { $0.id == found.providerId }?.label ?? found.providerId
        return t("onboarding.modelWithProvider", ["model": found.model, "provider": label])
    }

    // MARK: - 权限

    func recheckPermissions() async {
        permissions = await backend.permissions()
    }

    /// 屏幕录制的系统对话框一个进程只弹一次：只在用户点了「请求授权」时才调。
    func requestScreenRecording() async {
        await backend.requestScreenRecording()
        await recheckPermissions()
    }

    // MARK: - 试一试与结束

    func practice() async {
        guard !practicing, !ended else { return }
        practicing = true
        practiced = false
        notice = nil
        await queue?.settled()
        guard !ended else { practicing = false; return }
        let configuration = currentEngineConfiguration
        do {
            try backend.translateSample(sampleText) { [weak self] result in
                guard let self else { return }
                practicing = false
                guard !ended, configuration == currentEngineConfiguration else { return }
                switch result {
                case .success:
                    practiced = true
                    setNotice(t("onboarding.practiceSeen"))
                case let .failure(error):
                    setNotice(SettingsRules.message(error), isError: true)
                }
            }
        } catch {
            practicing = false
            setNotice(SettingsRules.message(error), isError: true)
        }
    }

    /// 无论有没有配好引擎都记下「走完了」——他可能就是想先看看客户端长什么样。界面负责说清后果。
    /// 先等最后一次保存落定（失败也照样结束：原因已经显示过了）。
    func finish() async {
        ended = true
        _ = await lastSave?.result
        do {
            _ = try await backend.applyPatch(["onboardingDone": .bool(true)])
            backend.close()
        } catch {
            // 没记下来、窗口也没关：引导还在，之后的探测结果照常生效
            ended = false
            setNotice(SettingsRules.message(error), isError: true)
        }
    }

    /// 窗口被关掉（含点关闭按钮跳过引导）。
    func windowClosed() { ended = true }
}
