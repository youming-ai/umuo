import AppKit
import SwiftUI
import UmuoCore

/// 开发用静态预览：不读用户设置、不访问 Keychain、不调用模型，也不注册快捷键。
/// 用 `--preview-ui` 启动，与正常应用入口分开，便于人工检查真实 AppKit 窗口。
///
/// 支持的命令行参数：
/// - `--preview-window=panel|compose|voice|onboarding|history|settings|translation-settings|<tab>|settings-<tab>`
/// - `--preview-tab=general|translate|engine|permissions|advanced|about`
/// - `--preview-step=welcome|languages|model|permissions|practice`（首次引导步骤）
/// - `--preview-locale=<locale>`、`--preview-dark`、`--preview-ocr`、`--preview-extras`、`--preview-voice=...`
@MainActor
struct UIPreview: App {
    init() {
        DispatchQueue.main.async { Task { await PreviewWindows.show() } }
    }

    var body: some Scene {
        MenuBarExtra("umuo", systemImage: "character.bubble", isInserted: .constant(false)) { EmptyView() }
    }
}

private enum PreviewTarget: Equatable {
    case panel
    case compose
    case voice
    case onboarding
    case history
    case settings(SettingsTab)

    static func resolve(arguments: [String]) -> PreviewTarget {
        let explicitTab = arguments.first { $0.hasPrefix("--preview-tab=") }
            .flatMap { SettingsTab(rawValue: String($0.dropFirst("--preview-tab=".count))) }
        let rawWindow = arguments.first { $0.hasPrefix("--preview-window=") }
            .map { String($0.dropFirst("--preview-window=".count)) }
        switch rawWindow {
        case "panel": return .panel
        case "compose": return .compose
        case "voice": return .voice
        case "onboarding": return .onboarding
        case "history": return .history
        case "translation-settings": return .settings(.translate)
        case "settings", nil: return .settings(explicitTab ?? .general)
        case let value?:
            if let tab = SettingsTab(rawValue: value) {
                return .settings(tab)
            }
            for prefix in ["settings-", "settings:"] where value.hasPrefix(prefix) {
                if let tab = SettingsTab(rawValue: String(value.dropFirst(prefix.count))) {
                    return .settings(tab)
                }
            }
            return .settings(explicitTab ?? .general)
        }
    }

    static func resolveOnboardingStep(arguments: [String]) -> OnboardingStep? {
        for prefix in ["--preview-onboarding-step=", "--preview-step="] {
            if let arg = arguments.first(where: { $0.hasPrefix(prefix) }),
               let step = OnboardingStep(rawValue: String(arg.dropFirst(prefix.count)))
            {
                return step
            }
        }
        return nil
    }
}

@MainActor
private enum PreviewWindows {
    static var windows: [NSWindow] = []
    static let backend = PreviewSettingsBackend()

    static func show() async {
        let arguments = CommandLine.arguments
        NSApp.setActivationPolicy(.regular)
        NSApp.appearance = NSAppearance(named: arguments.contains("--preview-dark") ? .darkAqua : .aqua)
        let locale = arguments.first { $0.hasPrefix("--preview-locale=") }
            .flatMap { AppLocale(rawValue: String($0.dropFirst("--preview-locale=".count))) } ?? .source
        backend.values["locale"] = .string(locale.rawValue)

        let target = PreviewTarget.resolve(arguments: arguments)

        let panel = PanelSession()
        let ocr = arguments.contains("--preview-ocr")
        panel.locale = locale
        panel.apply(.start(PanelStart(requestId: 1,
                                     text: ocr ? "Good design makes tools feel effortless."
                                         : "Good design makes a useful tool feel effortless. Keep the important things clear, and let everything else stay quietly in the background.",
                                     provider: "OpenAI", model: "gpt-4o-mini", targetLang: "简体中文",
                                     wordMode: false, mode: ocr ? .ocr : .selection)))
        panel.apply(.delta(requestId: 1, text: ocr ? "好的设计让工具用起来毫不费力。"
            : "好的设计让实用的工具用起来毫不费力。让重要的内容清晰可见，让其他细节安静地退到背景中。"))
        panel.apply(.done(PanelDone(requestId: 1, model: "gpt-4o-mini", inputTokens: 48,
                                   outputTokens: 42, estimated: false, firstTokenMs: 320,
                                   totalMs: 980, replaced: false)))
        if arguments.contains("--preview-extras") {
            panel.apply(.extra(requestId: 1, index: 0, PanelExtra(targetLang: "ja", text: "優れたデザインは、役立つ道具を楽に使えるものにする。", finished: true)))
        }
        let result = PanelWindow(rootView: PanelView(session: panel))
        result.setContentSize(NSSize(width: PanelRules.initialSize.width, height: 300))
        result.setFrameOrigin(NSPoint(x: 40, y: 150))
        // 与正式浮窗同一条定高规则（`PanelController.fit`），预览里也按内容收放
        var neededHeight: CGFloat?
        panel.onNeededHeight = { [weak result] height in
            let fitScheduled = neededHeight != nil
            neededHeight = height
            guard !fitScheduled else { return }
            DispatchQueue.main.async {
                guard let height = neededHeight else { return }
                neededHeight = nil
                guard let result, let visible = result.screen?.visibleFrame else { return }
                let frame = PanelRules.fittedFrame(current: result.frame, width: result.frame.width,
                                                   contentHeight: height,
                                                   visible: visible, growsUp: false)
                let capped = PanelRules.isCapped(frame: frame, contentHeight: height)
                if panel.scrollsInPlace != capped { panel.scrollsInPlace = capped }
                if abs(frame.height - result.frame.height) >= 1 { result.setFrame(frame, display: true) }
            }
        }

        let compose = ComposeSession()
        compose.locale = locale
        compose.autoTranslate = false
        compose.input = "设计应该让表达更简单。"
        let input = ComposeWindow(rootView: ComposeView(session: compose))
        input.setFrameOrigin(NSPoint(x: 480, y: 100))

        let voiceModel = VoicePreviewFixture.makeModel()
        voiceModel.t = Translate(locale: locale)
        var previewModelState: VoiceModelStore.State?
        let voiceText = "好的设计，让你专注于真正重要的事。"
        switch arguments.first(where: { $0.hasPrefix("--preview-voice=") }) {
        case "--preview-voice=result": voiceModel.phase = .undelivered(text: voiceText, transcript: voiceText, reason: .focusChanged)
        case "--preview-voice=processing": voiceModel.phase = .postProcessing(transcript: voiceText)
        case "--preview-voice=model": voiceModel.phase = .needsModel
        case "--preview-voice=download":
            voiceModel.phase = .needsModel
            previewModelState = VoicePreviewFixture.download
        case "--preview-voice=error":
            voiceModel.phase = .failed(failure: VoiceFailure(kind: .postProcess, detail: "请检查模型连接后重试。"), transcript: voiceText)
        default:
            voiceModel.phase = .recording
            VoiceLevel.shared.show([0.1, 0.2, 0.35, 0.6, 0.8, 0.55, 0.7, 0.95, 0.75, 0.5,
                                    0.65, 0.85, 0.6, 0.4, 0.55, 0.3, 0.45, 0.25, 0.15, 0.1])
        }
        let voice = VoicePanelController.makePanel(origin: CGPoint(x: 40, y: 80))
        let voiceHosting = FloatingPanelChrome.apply(
            to: voice, rootView: VoiceOverlayView(model: voiceModel, previewModelState: previewModelState), sizesToContent: true
        )
        voice.isReleasedWhenClosed = false
        voiceModel.onCancel = { [weak voice] in voice?.orderOut(nil) }
        if VoicePanelController.isCapsule(voiceModel.phase, preparingEngine: false) {
            voice.setContentSize(VoicePanelController.capsuleSize)
        } else {
            voice.setContentSize(NSSize(width: VoicePanelController.width, height: VoicePanelController.fittedHeight(voiceHosting)))
        }

        let onboardingWindow = NSWindow(contentRect: NSRect(origin: .zero, size: OnboardingWindowController.size),
                                        styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                        backing: .buffered, defer: true)
        let onboardingModel = OnboardingModel(backend: PreviewOnboardingBackend(settings: backend) { [weak onboardingWindow] in
            onboardingWindow?.orderOut(nil)
        })
        onboardingModel.t = Translate(locale: locale)
        await onboardingModel.load()
        if let step = PreviewTarget.resolveOnboardingStep(arguments: arguments) {
            onboardingModel.step = step
        }
        onboardingWindow.contentMinSize = OnboardingWindowController.minSize
        onboardingWindow.isReleasedWhenClosed = false
        onboardingWindow.title = onboardingModel.t("onboarding.title")
        onboardingWindow.contentView = NSHostingView(rootView: OnboardingView(model: onboardingModel).coffeeTint())
        onboardingWindow.center()

        let historyModel = HistoryModel(backend: PreviewHistoryBackend())
        historyModel.t = Translate(locale: locale)
        await historyModel.reload()
        let historyWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 620),
                                     styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                     backing: .buffered, defer: true)
        historyWindow.minSize = NSSize(width: 560, height: 420)
        historyWindow.isReleasedWhenClosed = false
        historyWindow.title = historyModel.t("menu.history")
        historyWindow.contentView = NSHostingView(rootView: HistoryView(model: historyModel).coffeeTint())
        historyWindow.center()

        backend.onOpenHistory = { [weak historyWindow] in
            historyWindow?.makeKeyAndOrderFront(nil)
        }
        backend.onOpenOnboarding = { [weak onboardingWindow] in
            onboardingWindow?.makeKeyAndOrderFront(nil)
        }
        backend.onLocaleChange = { [weak onboardingWindow, weak historyWindow] next in
            let nextT = Translate(locale: next)
            onboardingModel.t = nextT
            onboardingWindow?.title = nextT("onboarding.title")
            historyModel.t = nextT
            historyWindow?.title = nextT("menu.history")
        }

        let model = SettingsModel(backend: backend)
        await model.load()
        if case let .settings(tab) = target {
            model.tab = tab
        } else {
            model.tab = .general
        }
        let settings = NSWindow(contentViewController: SettingsPaneController(model: model, updater: nil))
        settings.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        settings.contentMinSize = SettingsPaneController.paneSize
        settings.setContentSize(NSSize(width: 820, height: 600))
        settings.isReleasedWhenClosed = false
        settings.center()

        windows = [result, input, voice, onboardingWindow, historyWindow, settings]
        NSApp.activate(ignoringOtherApps: true)
        switch target {
        case .panel:
            result.center()
            result.makeKeyAndOrderFront(nil)
        case .compose:
            input.center()
            input.makeKeyAndOrderFront(nil)
        case .voice:
            voice.center()
            voice.makeKeyAndOrderFront(nil)
        case .onboarding:
            onboardingWindow.center()
            onboardingWindow.makeKeyAndOrderFront(nil)
        case .history:
            historyWindow.center()
            historyWindow.makeKeyAndOrderFront(nil)
        case .settings:
            settings.makeKeyAndOrderFront(nil)
        }
    }
}

/// 所有修改仅留在内存，确保检查界面时不会改动用户配置或申请权限。
@MainActor
private final class PreviewSettingsBackend: SettingsBackend {
    var values: SettingsValues = [
        "locale": .string("zh-CN"), "theme": .string("system"), "targetLang": .string("zh-CN"),
        "nativeLang": .string("zh-CN"), "secondaryTargetLang": .string("en"),
        "selectionHotkey": .string("Alt+D"), "composeHotkey": .string("Alt+A"),
        "silentReplaceHotkey": .string("Shift Shift"), "ocrHotkey": .string("Alt+S"), "voiceHotkey": .string("Fn"),
        "providerId": .string("openai"), "model": .string("gpt-4o-mini"),
        "historyEnabled": .bool(true), "historyRetentionDays": .number(90),
    ]
    var onOpenHistory: (() -> Void)?
    var onOpenOnboarding: (() -> Void)?
    var onLocaleChange: ((AppLocale) -> Void)?

    private var t: Translate {
        Translate(locale: AppLocale.resolve(setting: values.string("locale", "system")))
    }

    private var mockProviders: [ProviderDetail] {
        [
            ProviderDetail(id: "anthropic", label: "Anthropic", defaultModel: "claude-haiku-5-5",
                           suggestedModels: ["claude-haiku-5-5", "claude-sonnet-5-5"],
                           keysUrl: "https://console.anthropic.com/settings/keys",
                           requiresKey: true, requiresBaseUrl: false, local: false),
            ProviderDetail(id: "openai", label: "OpenAI", defaultModel: "gpt-4o-mini",
                           suggestedModels: ["gpt-4o-mini", "gpt-4o", "gpt-4.1-mini"],
                           keysUrl: "https://platform.openai.com/api-keys",
                           requiresKey: true, requiresBaseUrl: false, local: false),
            ProviderDetail(id: "gemini", label: "Google Gemini", defaultModel: "gemini-2.5-flash",
                           suggestedModels: ["gemini-2.5-flash", "gemini-2.5-flash-lite", "gemini-2.5-pro"],
                           keysUrl: "https://aistudio.google.com/apikey",
                           requiresKey: true, requiresBaseUrl: false, local: false),
            ProviderDetail(id: "deepseek", label: "DeepSeek", defaultModel: "deepseek-chat",
                           suggestedModels: ["deepseek-chat", "deepseek-reasoner"],
                           keysUrl: "https://platform.deepseek.com/api_keys",
                           requiresKey: true, requiresBaseUrl: false, local: false),
            ProviderDetail(id: "ollama", label: "Ollama", defaultModel: "",
                           suggestedModels: ["qwen2.5:7b", "llama3.2:3b"],
                           keysUrl: "https://ollama.com/download",
                           requiresKey: false, requiresBaseUrl: false, local: true),
            ProviderDetail(id: "ollama-cloud", label: "Ollama Cloud", defaultModel: "gemma4:31b",
                           suggestedModels: ["gemma4:31b"],
                           keysUrl: "https://ollama.com/settings/keys",
                           requiresKey: true, requiresBaseUrl: false, local: false),
            ProviderDetail(id: "custom", label: t("prefs.advanced.proxyCustom"), defaultModel: "",
                           suggestedModels: [],
                           keysUrl: "",
                           requiresKey: true, requiresBaseUrl: true, local: false),
        ]
    }

    func loadSettings() async throws -> SettingsValues { values }
    func applyPatch(_ patch: SettingsValues) async throws -> SettingsValues {
        values.merge(patch) { _, new in new }
        if patch["locale"] != nil {
            onLocaleChange?(AppLocale.resolve(setting: values.string("locale", "system")))
        }
        return values
    }
    func providers() async -> [ProviderDetail] { mockProviders }
    func providerDetail(_ id: String) async -> ProviderDetail? { mockProviders.first { $0.id == id } }
    func keyStatus(_: String) async throws -> Bool { true }
    func authorizeApiKey(_: String) async throws {}
    func saveApiKey(_: String, _: String) async throws {}
    func deleteApiKey(_: String) async throws {}
    func listModels(_ providerId: String) async throws -> [String] {
        mockProviders.first { $0.id == providerId }?.suggestedModels ?? []
    }
    func permissions() async -> PermissionStatus { PermissionStatus(accessibility: true, screenRecording: true) }
    func requestScreenRecording() async {}
    func openSystemSettings(_: PermissionKind) {}
    func openURL(_: String) {}
    func autostartStatus() async -> Bool? { false }
    func setAutostart(_ enabled: Bool) async throws -> Bool { enabled }
    func hotkeyFailures() -> [String] { [] }
    func setHotkeyRecording(_: Bool) {}
    func exportConfig() async throws -> String { "" }
    func previewImport(_: String) async throws -> PendingImport {
        throw EngineError.Failed(message: t("prefs.general.importUnreadable"))
    }
    func importConfig(_: String) async throws -> ImportResult {
        throw EngineError.Failed(message: t("prefs.general.importUnreadable"))
    }
    func openHistory() { onOpenHistory?() }
    func openOnboarding() { onOpenOnboarding?() }
    var appVersion: String? { t("prefs.about.versionUnknown") }
    func supporterActivated() async -> Bool { false }
    func activateSupporter(_: String) async throws {}
}

/// 首次引导静态预览后端：复用 `PreviewSettingsBackend` 的内存数据，不碰 Keychain、权限或真实模型请求。
@MainActor
private final class PreviewOnboardingBackend: OnboardingBackend {
    private let settings: PreviewSettingsBackend
    private let onClose: @MainActor () -> Void

    init(settings: PreviewSettingsBackend, onClose: @escaping @MainActor () -> Void) {
        self.settings = settings
        self.onClose = onClose
    }

    func loadSettings() async throws -> SettingsValues { try await settings.loadSettings() }
    func applyPatch(_ patch: SettingsValues) async throws -> SettingsValues { try await settings.applyPatch(patch) }
    func providers() async -> [ProviderDetail] { await settings.providers() }
    func keyStatus(_ providerId: String) async throws -> Bool { try await settings.keyStatus(providerId) }
    func saveApiKey(_ providerId: String, _ key: String) async throws { try await settings.saveApiKey(providerId, key) }
    func listModels(_ providerId: String) async throws -> [String] { try await settings.listModels(providerId) }
    func permissions() async -> PermissionStatus { await settings.permissions() }
    func requestScreenRecording() async { await settings.requestScreenRecording() }
    func openSystemSettings(_ permission: PermissionKind) { settings.openSystemSettings(permission) }
    func openURL(_ url: String) { settings.openURL(url) }
    func translateSample(_: String, completion: @escaping (Result<Void, EngineError>) -> Void) throws {
        completion(.success(()))
    }
    func close() { onClose() }
}

/// 历史窗静态预览后端：仅保留内存示例记录，不碰真实 SQLite 与系统剪贴板。
@MainActor
private final class PreviewHistoryBackend: HistoryBackend {
    private var rows: [HistoryRecord] = {
        let now = Int64(Date().timeIntervalSince1970)
        return [
            HistoryRecord(
                id: 4, createdAt: now - 120,
                sourceText: "Good design makes a useful tool feel effortless.",
                translatedText: "好的设计让实用的工具用起来毫不费力。",
                sourceLang: "en", targetLang: "zh-CN",
                providerId: "openai", model: "gpt-4o-mini", styleId: "standard",
                scene: "selection", sourceApp: "Safari",
                inputTokens: 48, outputTokens: 24, estimated: false
            ),
            HistoryRecord(
                id: 3, createdAt: now - 900,
                sourceText: "Keep the important things clear, and let everything else stay quietly in the background.",
                translatedText: "让重要的内容清晰可见，让其他细节安静地退到背景中。真正顺手的桌面工具不会抢占你的注意力，只在需要的时候及时出现，完成之后悄悄退场，把屏幕和思绪都还给正在处理的工作。",
                sourceLang: "en", targetLang: "zh-CN",
                providerId: "anthropic", model: "claude-haiku-5-5", styleId: "standard",
                scene: "ocr", sourceApp: "Preview",
                inputTokens: 86, outputTokens: 74, estimated: false
            ),
            HistoryRecord(
                id: 2, createdAt: now - 3600,
                sourceText: "设计应该让表达更简单。",
                translatedText: "Design should make expression simpler.",
                sourceLang: "zh-CN", targetLang: "en",
                providerId: "gemini", model: "gemini-2.5-flash", styleId: "standard",
                scene: "compose", sourceApp: "Notes",
                inputTokens: 32, outputTokens: 18, estimated: false
            ),
            HistoryRecord(
                id: 1, createdAt: now - 7200,
                sourceText: "好的设计，让你专注于真正重要的事。",
                translatedText: "Good design lets you focus on what truly matters.",
                sourceLang: "zh-CN", targetLang: "en",
                providerId: "deepseek", model: "deepseek-chat", styleId: "standard",
                scene: "voice", sourceApp: "Slack",
                inputTokens: 40, outputTokens: 22, estimated: true
            ),
        ]
    }()

    func query(_ filter: HistoryFilter, limit: UInt32, beforeId: Int64?) async throws -> [HistoryRecord] {
        let keyword = filter.query?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let matched = rows
            .sorted { $0.id > $1.id }
            .filter { row in
                let afterCursor = beforeId == nil || row.id < beforeId!
                let matchesQuery = keyword.isEmpty
                    || row.sourceText.localizedCaseInsensitiveContains(keyword)
                    || row.translatedText.localizedCaseInsensitiveContains(keyword)
                return afterCursor && matchesQuery
            }
        return Array(matched.prefix(Int(limit)))
    }

    func privacyMode() async throws -> Bool { false }
    func delete(id: Int64) async throws { rows.removeAll { $0.id == id } }
    func clear() async throws -> UInt32 {
        let count = UInt32(rows.count)
        rows.removeAll()
        return count
    }
    func confirmClear(_: String, confirm _: String, cancel _: String) async -> Bool { true }
    func copy(_: String) async -> String? { nil }
    func openCompose(text _: String, translation _: String) throws {}
}

/// 语音预览与布局自检共用固定模型，不下载、不读真实模型目录。
@MainActor
enum VoicePreviewFixture {
    static let download: VoiceModelStore.State = .downloading(received: 156 * 1_048_576, total: 589_560_480)

    static func makeModel() -> VoiceOverlayModel {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let spec = VoiceModelStore.Spec(url: URL(string: "https://example.invalid/model")!, sizeBytes: 589_560_480,
                                       sha256: "fixture", path: directory.appendingPathComponent("model"),
                                       partialPath: directory.appendingPathComponent("partial"))
        let model = VoiceOverlayModel(models: VoiceModelStore(spec: spec, fetcher: PreviewModelFetcher()))
        model.setHotkeys([:])
        model.recordingSince = Date().addingTimeInterval(-8)
        return model
    }
}

private struct PreviewModelFetcher: ModelFetching {
    func fetch(_: URL, from _: Int64) async throws -> ModelFetchResponse { throw CancellationError() }
}
