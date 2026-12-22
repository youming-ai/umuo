import Foundation
import Observation
import UmuoCore

/// 设置窗的视图模型。
///
/// **改了就存**，没有「保存」按钮：顺序与失败回滚交给 `SettingsQueue`（逐个保存、只交自己改的键、
/// 失败只退回这几个字段）；API Key 是唯一例外（要明确按「保存」，见 `EngineEditor`）。
/// 下拉框、开关这类控件没有自己的错误位置，保存失败时原因显示在页面顶部（`saveError`），否则它们会「悄悄弹回去」。
///
/// 各页自己的一次性状态（草稿、行内错误、编辑中的预设）在下面几个子模型里，都只在 MainActor 上改。
@MainActor @Observable
final class SettingsModel {
    let backend: SettingsBackend

    private(set) var queue: SettingsQueue<JSONValue>?
    private(set) var loadError: String?
    private(set) var providers: [ProviderDetail] = []
    /// 当前供应商是否已配 Key。nil = 还没读出来 / 读不到。本机模型（不需要 Key）算已配。
    private(set) var keyConfigured: Bool?
    /// 读 Key 出错的原因，例如自签名版本升级后 Keychain 需要重新授权。
    private(set) var keyStatusError: String?
    private(set) var permissions = PermissionStatus()
    /// 当前麦克风授权状态；nil = 还没读出来。由 `checkMicrophonePermission` 闭包提供，避免单测碰真实 TCC。
    private(set) var microphonePermission: Bool?
    /// 开机启动以磁盘上的 LaunchAgent 为准；nil = 还没读出来。
    private(set) var autostart: Bool?
    private(set) var hotkeyFailures: [String] = []
    /// 换分区就结束录键：录键器不随页面消失，不停的话
    /// 在别的页上按的键（比如在 Key 输入框里按 ⌘V）会被当成快捷键录进去，全局快捷键也一直停着。
    /// 切到「权限」页时自动重查权限，避免在翻译页改完修饰键快捷键后「输入监控」状态陈旧。
    var tab: SettingsTab? {
        didSet {
            guard tab != oldValue else { return }
            hotkeys.stop()
            onTabChange?(tab)
            if tab == .permissions, !settingInitialTab, queue != nil {
                Task { await recheckPermissions() }
            }
        }
    }
    /// 窗口的分区工具栏跟着切页（`SettingsPaneController`）。
    @ObservationIgnored var onTabChange: ((SettingsTab?) -> Void)?
    /// 读取麦克风授权状态（只读，不弹系统授权框）；测试可注入假实现，不碰真实 TCC。
    @ObservationIgnored var checkMicrophonePermission: @MainActor () -> Bool
    @ObservationIgnored private var settingInitialTab = false
    var saveError: String?
    /// 文本框一行的保存错误（行名 → 原因），显示在那一行下面。
    var rowErrors: [String: String] = [:]

    /// 各页的子模型。
    @ObservationIgnored private(set) lazy var engine = EngineEditor(self)
    @ObservationIgnored private(set) lazy var hotkeys = HotkeyEditor(self)
    @ObservationIgnored private(set) lazy var general = GeneralEditor(self)
    @ObservationIgnored private(set) lazy var advanced = AdvancedEditor(self)
    @ObservationIgnored private(set) lazy var supporter = SupporterEditor(self)

    /// 最近一次查 Key 状态的序号：结果回来时供应商可能又换了，只认最后一次。
    private var keyCheck = 0
    private var keyCheckedProvider: String?
    private var keyCheckedRequiresKey: Bool?
    /// 界面上此刻显示的供应商：变了就清引擎页的草稿（见 `adopt`）。
    @ObservationIgnored private var shownModelSource: ModelListSource?
    private var legacyProvider: ProviderDetail?

    init(backend: SettingsBackend,
         checkMicrophonePermission: @escaping @MainActor () -> Bool = { MicrophoneAccess.status == .authorized })
    {
        self.backend = backend
        self.checkMicrophonePermission = checkMicrophonePermission
    }

    /// 界面上此刻的设置（含尚在保存中的改动）。
    var values: SettingsValues { queue?.current ?? [:] }
    var isLoaded: Bool { queue != nil && tab != nil }

    var t: Translate { Translate(locale: AppLocale.resolve(setting: values.string("locale", "system"))) }

    var providerId: String { values.string("providerId") }
    var provider: ProviderDetail? {
        providers.first { $0.id == providerId } ?? (legacyProvider?.id == providerId ? legacyProvider : nil)
    }
    var isLegacyProvider: Bool { legacyProvider?.id == providerId }
    var modelListSource: ModelListSource { ModelListSource(values) }

    var attention: Set<SettingsTab> {
        SettingsTabs.attention(SettingsAttentionInput(
            keyConfigured: keyStatusError == nil ? keyConfigured : false,
            permissionMissing: permissions.missing
        ))
    }

    // MARK: - 载入与刷新

    /// 打开窗口时载入。这一段失败时页面会永远停在「载入中」，所以把原因显示出来。
    func load() async {
        loadError = nil
        let current: SettingsValues
        do { current = try await backend.loadSettings() } catch {
            loadError = SettingsRules.message(error)
            return
        }
        providers = await backend.providers()
        // 重新打开时队列已在：用 `refresh` 叠上最新值（有保存在路上时它会等落定），不另起一条队列打乱保存顺序。
        if let queue {
            queue.refresh(current)
        } else {
            adopt(current)
        }

        await refreshKeyStatus()
        let perms = await backend.permissions()
        permissions = perms
        microphonePermission = checkMicrophonePermission()
        settingInitialTab = true
        tab = SettingsTabs.initial(SettingsAttentionInput(
            keyConfigured: keyStatusError == nil ? keyConfigured : false,
            permissionMissing: perms.missing
        ))
        settingInitialTab = false

        // 下面这些都是参考信息：读不到不该拖垮设置窗。
        hotkeyFailures = backend.hotkeyFailures()
        autostart = await backend.autostartStatus()
    }

    private func adopt(_ loaded: SettingsValues) {
        // 每次保存都叠在后端此刻的值上（`applyPatch` 即 `applySettingsPatch`）：设置窗开着时浮窗也会写设置
        // （按 App 记住的目标语言等），拿窗口里的旧快照整份写回会把它们抹掉。
        let queue = SettingsQueue(initial: loaded) { [backend] patch in try await backend.applyPatch(patch) }
        shownModelSource = ModelListSource(loaded)
        // 供应商不管从哪里变的（引擎页下拉、常用组合、聚焦刷新、导入配置、保存失败退回），都在这一处清掉引擎页的草稿：
        // 没保存的 Key 属于上一个供应商，留着的话按「保存」会把它存到新供应商名下。
        queue.onChange = { [weak self] values in
            guard let self else { return }
            let next = ModelListSource(values)
            let previous = shownModelSource
            guard previous != next else { return }
            shownModelSource = next
            engine.clearModels()
            guard previous?.providerId != next.providerId || previous?.anonymous != next.anonymous else { return }
            engine.apiKey = ""
            engine.keyError = nil
            engine.keyNotice = nil
            // 端点、模型那两行的错误属于上一个供应商（Azure 端点存失败后切到自定义端点，错误不该挂到新那一行上）
            rowErrors["endpoint"] = nil
            rowErrors["model"] = nil
            keyStatusError = nil
        }
        self.queue = queue
    }

    /// 关掉后再打开：全量重读，各页的草稿与行内状态都从头开始。
    /// 这里窗口与模型复用，所以先把各页的一次性状态清掉，再整份重新载入（开机启动、初始分区……）。
    func reopen() async {
        resetDrafts()
        await load()
    }

    /// 窗口关闭：结束录键，并丢掉没保存的 Key 草稿——明文不该在关掉的窗口里留到下次打开。
    func windowClosed() {
        hotkeys.stop()
        engine.apiKey = ""
        supporter.key = ""
    }

    private func resetDrafts() {
        saveError = nil
        rowErrors = [:]
        engine.reset()
        hotkeys.reset()
        general.reset()
        advanced.reset()
        supporter.reset()
    }

    /// 窗口重新成为 key 时：用户多半是去系统设置授完权、或在浮窗里改了点什么再切回来——权限与设置都再读一次。
    /// Key 状态无条件重查：首次引导可能刚给同一个供应商存了 Key，供应商没变也得跟上。
    func windowFocused() async {
        guard queue != nil else { return }
        await recheckPermissions()
        if let latest = try? await backend.loadSettings() {
            queue?.refresh(latest)
            await refreshKeyStatus()
        }
    }

    func recheckPermissions() async {
        permissions = await backend.permissions()
        microphonePermission = checkMicrophonePermission()
    }

    /// 快捷键重注册完成之后（`HotkeyCenter.onRegistered`）重读失败清单。
    func hotkeysRegistered() {
        hotkeyFailures = backend.hotkeyFailures()
    }

    // MARK: - 保存

    /// 提交一次改动。失败时除了交给调用方（文本框把原因写在自己那一行），也显示在页面顶部。
    /// 返回的任务在保存落定时结束；不关心结果的调用方直接丢掉它，不会变成未处理的错误。
    @discardableResult
    func commit(_ patch: SettingsValues) -> Task<Void, Error> {
        guard let queue else { return Task {} }
        saveError = nil
        let pending = queue.commit(patch)
        return Task {
            do { try await pending.value } catch {
                saveError = SettingsRules.message(error)
                throw error
            }
            // 供应商一变就重查 Key 状态，不管是从哪里改的：引擎页的下拉、翻译页的「常用组合」……
            if patch["providerId"] != nil || patch["customAnonymousBaseUrl"] != nil {
                await providerMaybeChanged()
            }
        }
    }

    /// 文本框那种「这一行自己显示错误」的提交：先清掉这一行的旧错误，失败时把原因记在这一行。
    @discardableResult
    func commitRow(_ row: String, _ patch: SettingsValues) -> Task<Void, Error> {
        rowErrors[row] = nil
        let pending = commit(patch)
        return Task {
            do { try await pending.value } catch {
                rowErrors[row] = SettingsRules.message(error)
                throw error
            }
        }
    }

    /// 当前供应商变了（保存、聚焦刷新）就重查 Key 状态。查不到时置为「不知道」，而不是留着上一个供应商的结论。
    func providerMaybeChanged() async {
        let id = providerId
        guard id != keyCheckedProvider || values.requiresKey(for: provider) != keyCheckedRequiresKey else { return }
        await refreshKeyStatus()
    }

    func refreshKeyStatus() async {
        let id = providerId
        keyCheck += 1
        let mine = keyCheck
        if provider == nil, !id.isEmpty {
            let detail = await backend.providerDetail(id)
            guard mine == keyCheck, id == providerId else { return }
            legacyProvider = detail
        }
        let needsKey = values.requiresKey(for: provider)
        keyCheckedProvider = id
        keyCheckedRequiresKey = needsKey
        // 本机模型不需要 Key：与首次载入时同一条规则。
        if !needsKey {
            keyConfigured = true
            keyStatusError = nil
            return
        }
        let result: Result<Bool, Error>
        do { result = .success(try await backend.keyStatus(id)) } catch { result = .failure(error) }
        guard mine == keyCheck, id == providerId, needsKey == values.requiresKey(for: provider) else { return }
        switch result {
        case let .success(configured): keyConfigured = configured; keyStatusError = nil
        case let .failure(error): keyConfigured = nil; keyStatusError = SettingsRules.message(error)
        }
    }

    /// 存 / 删 Key 之后，由引擎页告诉外层（不必再查一遍）。
    func keyConfigured(_ configured: Bool, for providerId: String) {
        guard providerId == self.providerId else { return }
        // 作废还在途中的 refreshKeyStatus：它晚到的旧结论不能盖掉刚存好的状态
        keyCheck += 1
        let needsKey = values.requiresKey(for: provider)
        keyConfigured = needsKey ? configured : true
        keyStatusError = nil
    }

    /// 开机启动：磁盘写得成不成功只有实现知道，以它返回的状态为准；被拒绝时把原因摆出来，不能只是开关弹回去。
    func setAutostart(_ enabled: Bool) async {
        general.autostartError = nil
        let actual: Bool
        do { actual = try await backend.setAutostart(enabled) } catch {
            general.autostartError = SettingsRules.message(error)
            return
        }
        autostart = actual
        _ = try? await commit(["launchAtLogin": .bool(actual)]).value
    }

    /// 导入配置之后整页重读：设置，以及首选供应商变了时它的 Key 状态。
    func imported(_ result: ImportResult) async {
        if let latest = JSONValue.object(json: result.settingsJson) {
            if let queue { queue.refresh(latest) } else { adopt(latest) }
        }
        await providerMaybeChanged()
    }
}

/// 模型列表只在同一供应商、鉴权方式和生效地址下有效。
struct ModelListSource: Equatable {
    let providerId: String
    let anonymous: Bool
    let url: String

    init(_ settings: SettingsValues) {
        let id = settings.string("providerId")
        providerId = id
        anonymous = id == "custom" && settings.customEndpointIsAnonymous
        let override = settings.object("providerBaseUrls").string(id).trimmingCharacters(in: .whitespacesAndNewlines)
        if anonymous {
            url = settings.string("customAnonymousBaseUrl").trimmingCharacters(in: .whitespacesAndNewlines)
        } else if id == "custom" && override.isEmpty {
            url = settings.string("customBaseUrl").trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            url = override
        }
    }
}

// MARK: - 引擎页：Key、模型、端点

/// 引擎页的状态。**Key 只出不进**：输入框永远不回填明文，只显示「已配置」；
/// Key 也不走改了就存——它是密钥，必须由用户明确按下「保存」才写进 Keychain。
@MainActor @Observable
final class EngineEditor {
    @ObservationIgnored private unowned let model: SettingsModel
    var apiKey = "" {
        didSet {
            if apiKey != oldValue, !apiKey.isEmpty { keyNotice = nil }
        }
    }
    var keyError: String?
    /// 保存或更新 Key 成功后的确认提示；切供应商、重新输入或清掉时清空。
    var keyNotice: String?
    private(set) var savingKey = false
    private(set) var authorizingKey = false
    private(set) var clearingKey = false
    private(set) var fetchingModels = false
    var models: [String] = []
    var modelNotice: String?
    @ObservationIgnored private var modelListRevision = 0
    /// 清除 Key 前请用户确认（供应商名称），返回是否继续。默认是附在设置窗上的系统警告框；测试换成直接回答。
    @ObservationIgnored var confirmClearKey: @MainActor (_ provider: String) async -> Bool

    init(_ model: SettingsModel) {
        self.model = model
        confirmClearKey = { [unowned model] provider in
            await PrefConfirm.ask(model.t("prefs.engine.keyClearConfirm", ["provider": provider]),
                                  detail: model.t("prefs.engine.keyClearConfirmDetail"),
                                  confirm: model.t("prefs.engine.keyClear"),
                                  cancel: model.t("common.cancel"))
        }
    }

    func reset() {
        apiKey = ""
        keyError = nil
        keyNotice = nil
        clearModels()
    }

    func clearModels() {
        modelListRevision += 1
        fetchingModels = false
        models = []
        modelNotice = nil
    }

    /// 换供应商，模型换成新供应商的默认模型。没保存的 Key 草稿由 `SettingsModel.adopt` 里的那一处统一清掉。
    func switchProvider(_ providerId: String) {
        let next = model.providers.first { $0.id == providerId }
        model.commit(["providerId": .string(providerId), "model": .string(next?.defaultModel ?? "")])
    }

    /// 用用户自己的 Key 拉一次模型列表（同时也就校验了 Key）。结果回来时供应商换了就不作数。
    /// 内核按存好的设置取地址：先等还在路上的保存（端点框失焦提交与点这个按钮是同一下点击），否则拉的是旧地址。
    func fetchModels() async {
        guard !fetchingModels else { return }
        fetchingModels = true
        await model.queue?.settled()
        let requested = model.modelListSource
        modelListRevision += 1
        let revision = modelListRevision
        fetchingModels = true
        func stillCurrent() -> Bool {
            revision == modelListRevision && requested == model.modelListSource
        }
        defer {
            if revision == modelListRevision { fetchingModels = false }
        }
        modelNotice = nil
        do {
            let list = try await model.backend.listModels(requested.providerId)
            guard stillCurrent() else { return }
            models = list
            modelNotice = list.isEmpty ? model.t("prefs.engine.noModels")
                : model.t("prefs.engine.gotModels", ["count": String(list.count)])
        } catch {
            guard stillCurrent() else { return }
            modelNotice = model.t("prefs.engine.fetchModelsFailed", ["reason": SettingsRules.message(error)])
        }
    }

    var canSaveKey: Bool { !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    func authorizeKey() async {
        guard !savingKey, !authorizingKey, !clearingKey, model.keyStatusError != nil, model.values.requiresKey(for: model.provider) else { return }
        let providerId = model.providerId
        authorizingKey = true
        defer { authorizingKey = false }
        keyError = nil
        keyNotice = nil
        do {
            try await model.backend.authorizeApiKey(providerId)
            guard model.providerId == providerId else { return }
            await model.refreshKeyStatus()
        } catch {
            guard model.providerId == providerId, model.values.requiresKey(for: model.provider) else { return }
            keyError = SettingsRules.message(error)
        }
    }

    func saveKey() async {
        let providerId = model.providerId
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !savingKey, !authorizingKey, !clearingKey, !key.isEmpty else { return }
        savingKey = true
        defer { savingKey = false }
        keyError = nil
        keyNotice = nil
        do {
            try await model.backend.saveApiKey(providerId, key)
            guard model.providerId == providerId else { return }
            apiKey = ""
            model.keyConfigured(true, for: providerId)
            keyNotice = model.t("prefs.engine.keySaved")
        } catch {
            // 等钥匙串期间换了供应商：这条错误不属于现在显示的那个 Key
            guard model.providerId == providerId else { return }
            keyError = SettingsRules.message(error)
        }
    }

    func clearKey() async {
        guard !savingKey, !authorizingKey, !clearingKey else { return }
        let providerId = model.providerId
        let providerName = model.provider?.label ?? providerId
        clearingKey = true
        defer { clearingKey = false }
        guard await confirmClearKey(providerName) else { return }
        // 确认期间供应商变了就不删另一家的 Key
        guard model.providerId == providerId else { return }
        keyError = nil
        keyNotice = nil
        do {
            try await model.backend.deleteApiKey(providerId)
            model.keyConfigured(false, for: providerId)
        } catch {
            guard model.providerId == providerId else { return }
            keyError = SettingsRules.message(error)
        }
    }
}

// MARK: - 快捷键：每行的冲突检查与录键

/// 四个文字和截图入口与一个语音键的快捷键（翻译页）。录键期间暂停所有全局快捷键——否则录 ⌥D 的那一下会顺手触发一次划词翻译；
/// 同一时刻只有一行在录（`recording`），开始录另一行就先停掉这一行。五个键互相做冲突检查。
@MainActor @Observable
final class HotkeyEditor {
    /// 设置字段名 → 文案键（功能名）。顺序即冲突检查里「别的功能」的顺序。
    static let names: [(field: String, key: String)] = [
        ("selectionHotkey", "prefs.translate.selection"),
        ("silentReplaceHotkey", "prefs.translate.silent"),
        ("composeHotkey", "prefs.translate.compose"),
        ("ocrHotkey", "prefs.translate.ocr"),
        (HotkeyCenter.voiceField, "prefs.voice.translate"),
    ]

    static func isDoubleTap(_ value: String) -> Bool {
        if case .doubleTap = parseHotkey(value: value) { true } else { false }
    }

    /// 录键最多等这么久就自动放弃（`HotkeyCenter` 的暂停截止是 30 秒，这里留出余量）。
    nonisolated static let recordTimeout: Duration = .seconds(25)

    @ObservationIgnored private unowned let model: SettingsModel
    /// 正在录的那一行（字段名）。
    private(set) var recording: String?
    /// 录键时的提示（按了录不了的键）。
    private(set) var notice: String?
    /// 行内错误（保存失败、与别的功能撞键）。
    var errors: [String: String] = [:]
    @ObservationIgnored private var taps = DoubleTapRecorder()
    @ObservationIgnored private var voiceGesture = VoiceModifier.Detector()
    @ObservationIgnored private var timeout: Task<Void, Never>?

    init(_ model: SettingsModel) { self.model = model }

    func reset() {
        stop()
        notice = nil
        errors = [:]
    }

    private func others(_ field: String) -> [(label: String, value: String)] {
        Self.names.filter { $0.field != field }.map { (model.t($0.key), model.values.string($0.field)) }
    }

    /// 这一行下面要显示的话：行内错误优先，其次是注册失败，最后是静态冲突检查的提醒。
    func message(_ field: String) -> String? {
        let t = model.t
        if let error = errors[field] { return error }
        let value = model.values.string(field)
        if field == HotkeyCenter.voiceField, Self.isDoubleTap(value) { return t("prefs.hotkey.comboOnly") }
        let conflict = HotkeyConflict.check(value, others: others(field))
        if conflict?.kind == .duplicate { return Self.warning(conflict, t) }
        if model.hotkeyFailures.contains(field) {
            if Self.isDoubleTap(value) || VoiceModifier(value: value) != nil {
                return t("prefs.hotkey.tapFailed")
            }
            return t("prefs.hotkey.registerFailed")
        }
        return Self.warning(conflict, t)
    }

    nonisolated static func warning(_ conflict: HotkeyConflict.Conflict?, _ t: Translate) -> String? {
        guard let conflict else { return nil }
        switch conflict.kind {
        case .noModifier: return t("prefs.hotkey.noModifier")
        case .unrecognized: return t("prefs.hotkey.unrecognized")
        case .duplicate: return t("prefs.hotkey.duplicate", ["name": conflict.subject ?? ""])
        case .system: return t("prefs.hotkey.system", ["name": conflict.subject.map { t($0) } ?? ""])
        }
    }

    /// 点一下键帽：没在录就开始录（别的行在录的话先停掉），在录就停。
    func toggle(_ field: String) {
        guard Self.names.contains(where: { $0.field == field }) else { return }
        notice = nil
        if recording == field { return stop() }
        if recording != nil { stop() }
        recording = field
        taps = DoubleTapRecorder()
        voiceGesture = .init()
        model.backend.setHotkeyRecording(true)
        timeout = Task { [weak self] in
            try? await Task.sleep(for: Self.recordTimeout)
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    /// 结束录制并恢复全局快捷键。Esc、窗口失焦、超时、窗口关闭、开始录另一行都走这里；没在录时是空操作。
    func stop() {
        guard recording != nil else { return }
        recording = nil
        timeout?.cancel()
        timeout = nil
        model.backend.setHotkeyRecording(false)
    }

    /// 录键时的一次按下（keyDown）。返回 true = 这个事件被录键器吃掉了（不再交给窗口）。
    @discardableResult
    func keyDown(_ key: HotkeyFormat.Key, atMs: UInt64) -> Bool {
        guard recording != nil else { return false }
        if key.code == "Escape" {
            stop()
            return true
        }
        // 两下之间按了别的键：打断连按
        taps.other(atMs: atMs)
        _ = voiceGesture.feed(.other)
        switch HotkeyFormat.combo(from: key) {
        case .waiting: break
        case .unsupported: notice = model.t("prefs.hotkey.unsupported")
        case let .combo(value): save(value)
        }
        return true
    }

    /// 录键时的一次修饰键变化（flagsChanged）。连按两下修饰键只能从按下 / 松开的节奏里认出来。
    @discardableResult
    func modifiersChanged(keyCode: UInt16, flags: UInt64, atMs: UInt64) -> Bool {
        guard let field = recording else { return false }
        if field == HotkeyCenter.voiceField,
           let (key, action) = voiceGesture.feed(.flagsChanged(code: keyCode, flags: flags)),
           action == .release {
            save(key.rawValue)
            return true
        }
        if let value = taps.modifierChanged(keyCode: keyCode, flags: flags, atMs: atMs) { save(value) }
        return true
    }

    /// 录键时点了鼠标：打断连按（与 Rust 侧判定同一规则）。
    func pointer(atMs: UInt64) {
        guard recording != nil else { return }
        taps.other(atMs: atMs)
        _ = voiceGesture.feed(.other)
    }

    private func save(_ value: String) {
        guard let field = recording else { return }
        stop()
        guard value != model.values.string(field) else { return }
        commit(field, value)
    }

    /// 保存一行。与别的功能撞键就不存：两个功能抢同一个键，其中一个注册时会静默失败。
    @discardableResult
    func commit(_ field: String, _ value: String) -> Task<Void, Error>? {
        guard Self.names.contains(where: { $0.field == field }) else { return nil }
        errors[field] = nil
        if field == HotkeyCenter.voiceField, Self.isDoubleTap(value) {
            errors[field] = model.t("prefs.hotkey.comboOnly")
            return nil
        }
        if let clash = HotkeyConflict.check(value, others: others(field)), clash.kind == .duplicate {
            errors[field] = model.t("prefs.hotkey.duplicate", ["name": clash.subject ?? ""])
            return nil
        }
        let pending = model.commit([field: .string(value)])
        return Task {
            do { try await pending.value } catch {
                errors[field] = SettingsRules.message(error)
                throw error
            }
        }
    }

    /// 清空一行：存空串，这个功能就不注册全局快捷键（`HotkeyCenter.isCleared`）。
    /// 与点别的键帽一样，先结束正在录的那一行。
    @discardableResult
    func clear(_ field: String) -> Task<Void, Error>? {
        stop()
        return commit(field, "")
    }
}

// MARK: - 通用页：开机启动、配置导入导出

@MainActor @Observable
final class GeneralEditor {
    @ObservationIgnored private unowned let model: SettingsModel
    /// 导入路径不是设置项，不走「失焦才提交」：按钮要随着输入立刻可点。
    /// 要导入的文件（打开面板选中的路径）。
    var configPath = ""
    /// 上次导出写到哪里：有了才显示「在访达中显示」。
    var exportedPath: String?
    /// 导出的结果（写到了哪里，或失败原因），显示在「导出」那一行。
    var exportNotice: String?
    /// 导入的结果（摘要或失败原因），显示在「导入」那一行。
    var configNotice: String?
    var autostartError: String?
    /// 导入前请用户确认（标题、说明），返回是否导入。默认是附在设置窗上的系统警告框；测试换成直接回答。
    @ObservationIgnored var confirmImport: @MainActor (_ title: String, _ detail: String) async -> Bool

    init(_ model: SettingsModel) {
        self.model = model
        confirmImport = { [unowned model] title, detail in
            await PrefConfirm.ask(title, detail: detail, confirm: model.t("prefs.general.importConfirmAction"),
                                  cancel: model.t("common.cancel"))
        }
    }

    func reset() {
        configPath = ""
        exportedPath = nil
        exportNotice = nil
        configNotice = nil
        autostartError = nil
    }

    func exportConfig() async {
        do {
            let path = try await model.backend.exportConfig()
            exportedPath = path
            exportNotice = model.t("prefs.general.exported", ["path": path])
        } catch {
            exportNotice = SettingsRules.message(error)
        }
    }

    var canImport: Bool { !configPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// 先预览、请用户确认，确认了才应用；取消什么都不写，也不留提示。
    func importConfig() async {
        let path = configPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty else { return }
        do {
            let pending = try await model.backend.previewImport(path)
            let detail = SettingsRules.importPreview(pending.summary, model.t)
            guard await confirmImport(model.t("prefs.general.importConfirmTitle"), detail) else {
                configNotice = nil
                return
            }
            let result = try await model.backend.importConfig(pending.contents)
            await model.imported(result)
            configNotice = SettingsRules.importNotice(result.summary, model.t)
        } catch {
            configNotice = SettingsRules.message(error)
        }
    }
}

// MARK: - 高级页：代理、历史

@MainActor @Observable
final class AdvancedEditor {
    @ObservationIgnored private unowned let model: SettingsModel
    /// 选了「自定义」但还没存过地址：只在本地展开地址栏（见 `SettingsRules.proxyChoice`）。
    var pendingCustom = false
    var proxyError: String?
    var retentionError: String?
    /// 保留期改短前请用户确认（会当场删掉更早的历史），返回是否继续。测试换成直接回答。
    @ObservationIgnored var confirmShrink: @MainActor (_ days: Int) async -> Bool

    init(_ model: SettingsModel) {
        self.model = model
        confirmShrink = { [unowned model] days in
            await PrefConfirm.ask(model.t("prefs.advanced.retentionConfirm", ["days": String(days)]),
                                  detail: model.t("prefs.advanced.retentionConfirmDetail"),
                                  confirm: model.t("prefs.advanced.retentionConfirmAction"),
                                  cancel: model.t("common.cancel"))
        }
    }

    func reset() {
        pendingCustom = false
        proxyError = nil
        retentionError = nil
    }

    var proxyMode: String { pendingCustom ? "custom" : model.values.string("proxyMode", "system") }

    func selectProxy(_ next: String) {
        proxyError = nil
        switch SettingsRules.proxyChoice(next, savedMode: model.values.string("proxyMode", "system"),
                                         savedUrl: model.values.string("proxyUrl")) {
        case .expandCustom:
            pendingCustom = true
        case .unchanged:
            pendingCustom = false
        case let .commit(mode):
            pendingCustom = false
            let pending = model.commit(["proxyMode": .string(mode)])
            Task { do { try await pending.value } catch { proxyError = SettingsRules.message(error) } }
        }
    }

    func commitProxyUrl(_ url: String) -> Task<Void, Error> {
        let pending = model.commit(["proxyMode": .string("custom"), "proxyUrl": .string(url)])
        return Task {
            try await pending.value
            pendingCustom = false
        }
    }

    func commitRetention(_ text: String) -> Task<Void, Error>? {
        if SettingsRules.isBadNumber(text) {
            retentionError = model.t("prefs.invalidNumber")
            return nil
        }
        retentionError = nil
        let days = SettingsRules.retentionDays(text)
        let patch: SettingsValues = ["historyRetentionDays": .number(Double(days))]
        // 改短（含从「一直保留」改成有限天数）保存即删掉更早的历史：失焦就存，半截输入（想填 30 先敲了 3）也会触发，先确认
        let current = Int(model.values.number("historyRetentionDays"))
        guard days > 0, current == 0 || days < current else { return model.commit(patch) }
        let confirm = confirmShrink
        return Task { @MainActor [model] in
            // 取消：抛错让输入框退回已存的值
            guard await confirm(days) else { throw CancellationError() }
            try await model.commit(patch).value
        }
    }
}

// MARK: - 关于页：支持者许可

/// 支持者许可（`SupporterLicense`）。不锁功能，这里只管激活与显示致谢；只在用户点「激活」时联网。
@MainActor @Observable
final class SupporterEditor {
    /// 关于页的 `.task` 会自动触发 `refresh`，可能晚于模型释放，所以用 weak 而不是其他编辑器的 unowned。
    @ObservationIgnored private weak var model: SettingsModel?
    var key = "" {
        didSet { if key != oldValue { error = nil } }
    }
    /// nil = 还没读 Keychain。
    private(set) var activated: Bool?
    private(set) var activating = false
    var error: String?

    init(_ model: SettingsModel) { self.model = model }

    func reset() {
        key = ""
        error = nil
    }

    func refresh() async {
        guard let model else { return }
        activated = await model.backend.supporterActivated()
    }

    var canActivate: Bool { !activating && !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    func activate() async {
        guard !activating, let model else { return }
        // 格式不对就不发请求：抄错一个字符时当场提示，也少给 Worker 一次无效调用
        guard let normalized = SupporterLicense.normalize(key) else {
            error = model.t(SupporterLicense.Failure.malformed.text)
            return
        }
        activating = true
        defer { activating = false }
        error = nil
        do {
            try await model.backend.activateSupporter(normalized)
            key = ""
            activated = true
        } catch {
            self.error = error is any UserFacingError ? model.t.message(error) : SettingsRules.message(error)
        }
    }
}
