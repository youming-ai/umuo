import Foundation
import SwiftUI
import Testing
import UmuoCore
@testable import Umuo

// 设置窗的视图模型：只交改了的键、失败只退回那一行、换供应商的连带规则、录键暂停全局快捷键、
// 假 backend 只记调用：不碰真实 Keychain、剪贴板、TCC 与 LaunchAgents。

private struct Rejected: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}

@MainActor
private final class FakeBackend: SettingsBackend {
    var stored: SettingsValues
    var patches: [SettingsValues] = []
    /// 这些键一出现在 patch 里就保存失败（模拟 Rust 的校验）。
    var rejectKeys: Set<String> = []
    var keys: [String: String] = [:]
    var keyChecks: [String] = []
    var recording: [Bool] = []
    var perms = PermissionStatus(accessibility: true, screenRecording: true)
    var calls: [String] = []
    var autostartResult: Result<Bool, Error> = .success(true)
    var failures: [String] = []
    var keyError: Error?
    var authorizationError: Error?

    init(_ stored: SettingsValues) { self.stored = stored }

    func loadSettings() async throws -> SettingsValues { stored }

    func applyPatch(_ patch: SettingsValues) async throws -> SettingsValues {
        await Task.yield()
        patches.append(patch)
        if let bad = patch.keys.first(where: rejectKeys.contains) { throw Rejected(message: "\(bad) 不合法") }
        stored.merge(patch) { _, new in new }
        return stored
    }

    func providers() async -> [ProviderDetail] {
        [
            ProviderDetail(id: "openai", label: "OpenAI", defaultModel: "gpt-4o-mini", suggestedModels: ["gpt-4o"],
                           keysUrl: "https://x", requiresKey: true, requiresBaseUrl: false, local: false),
            ProviderDetail(id: "deepseek", label: "DeepSeek", defaultModel: "deepseek-chat", suggestedModels: [],
                           keysUrl: "", requiresKey: true, requiresBaseUrl: false, local: false),
            ProviderDetail(id: "ollama", label: "Ollama", defaultModel: "qwen", suggestedModels: [],
                           keysUrl: "", requiresKey: false, requiresBaseUrl: false, local: true),
            ProviderDetail(id: "custom", label: "自定义端点", defaultModel: "", suggestedModels: [],
                           keysUrl: "", requiresKey: true, requiresBaseUrl: true, local: false),
        ]
    }

    func providerDetail(_ id: String) async -> ProviderDetail? {
        guard id == "azure" else { return nil }
        return ProviderDetail(id: id, label: "Azure OpenAI", defaultModel: "", suggestedModels: [],
                              keysUrl: "", requiresKey: true, requiresBaseUrl: true, local: false)
    }

    /// 置 true 时 keyStatus 先按当时的 Key 得出结论，再挂起到 `pendingKeyStatus` 被放行（模拟慢的钥匙串读取）。
    var holdKeyStatus = false
    var pendingKeyStatus: CheckedContinuation<Void, Never>?

    func keyStatus(_ providerId: String) async throws -> Bool {
        keyChecks.append(providerId)
        if let keyError { throw keyError }
        let configured = keys[providerId] != nil
        if holdKeyStatus { await withCheckedContinuation { pendingKeyStatus = $0 } }
        return configured
    }

    func authorizeApiKey(_ providerId: String) async throws {
        calls.append("authorize:\(providerId)")
        if let authorizationError { throw authorizationError }
        keyError = nil
    }

    var holdSaveKey = false
    var pendingSaveKey: CheckedContinuation<Void, Never>?
    var saveKeyCalls = 0

    func saveApiKey(_ providerId: String, _ key: String) async throws {
        saveKeyCalls += 1
        if holdSaveKey { await withCheckedContinuation { pendingSaveKey = $0 } }
        keys[providerId] = key
    }
    func deleteApiKey(_ providerId: String) async throws { keys[providerId] = nil }
    /// 每次拉模型时后端存着的设置：看拉的是不是刚提交的端点。
    var listedWith: [SettingsValues] = []
    var holdModelList = false
    var pendingModelList: CheckedContinuation<[String], Never>?

    func listModels(_ providerId: String) async throws -> [String] {
        listedWith.append(stored)
        if holdModelList { return await withCheckedContinuation { pendingModelList = $0 } }
        return ["\(providerId)-a", "\(providerId)-b"]
    }
    var permissionChecks = 0
    func permissions() async -> PermissionStatus {
        permissionChecks += 1
        return perms
    }
    func requestScreenRecording() async { calls.append("requestScreen") }
    func openSystemSettings(_ permission: PermissionKind) { calls.append("open:\(permission.rawValue)") }
    func openURL(_ url: String) { calls.append("url:\(url)") }
    func autostartStatus() async -> Bool? { false }
    func setAutostart(_: Bool) async throws -> Bool { try autostartResult.get() }
    func hotkeyFailures() -> [String] { failures }
    func setHotkeyRecording(_ active: Bool) { recording.append(active) }
    func exportConfig() async throws -> String { "/tmp/umuo-config.json" }

    func previewImport(_ path: String) async throws -> PendingImport {
        calls.append("preview:\(path)")
        return PendingImport(contents: "contents-of:\(path)", summary: summary(retention: 7))
    }

    func importConfig(_ contents: String) async throws -> ImportResult {
        calls.append("import:\(contents)")
        stored["theme"] = .string("dark")
        return ImportResult(summary: summary(), settingsJson: JSONValue.json(stored), hotkeysChanged: false)
    }

    func openHistory() { calls.append("history") }
    func openOnboarding() { calls.append("onboarding") }
    var appVersion: String? { nil }
    var supporterKey: String?
    var supporterError: Error?
    func supporterActivated() async -> Bool { supporterKey != nil }
    func activateSupporter(_ key: String) async throws {
        calls.append("activate:\(key)")
        if let supporterError { throw supporterError }
        supporterKey = key
    }
}

func summary(styles: UInt32 = 0, glossaries: UInt32 = 0, version: UInt32 = 1,
             endpoints: [EndpointChange] = [], added: [String] = [], removed: [String] = [],
             replacedStyles: UInt32 = 0, replacedGlossaries: UInt32 = 0, retention: UInt32? = nil,
             proxy: String? = nil, hotkeys: Bool = false) -> ImportSummary
{
    ImportSummary(providerId: "openai", targetLang: "en", customStyleCount: styles, glossaryCount: glossaries,
                  bundleVersion: version, endpointChanges: endpoints, customAnonymousChange: nil,
                  blacklistAdded: added, blacklistRemoved: removed,
                  replacedCustomStyleCount: replacedStyles, replacedGlossaryCount: replacedGlossaries,
                  retentionShortenedTo: retention, proxyChange: proxy, hotkeysDiffer: hotkeys)
}

private let base: SettingsValues = [
    "providerId": .string("openai"), "model": .string("gpt-4o-mini"), "theme": .string("system"),
    "locale": .string("zh-CN"), "selectionHotkey": .string("Alt+D"), "composeHotkey": .string("Alt+Cmd+A"),
    "silentReplaceHotkey": .string("Alt+Shift+T"), "ocrHotkey": .string("Alt+Cmd+O"),
    "ocrSilentHotkey": .string("Alt+Shift+O"), "compareHotkey": .string("Alt+P"), "speakHotkey": .string("Alt+R"),
    "proxyMode": .string("system"), "proxyUrl": .string(""),
    "sceneModels": .object(["compare": .array([]), "futureScene": .string("keep")]),
    "customStyles": .array([]), "monthlyLimits": .array([]),
    "futureTopLevel": .string("keep"),
]

/// 等一个「保存在路上」的结果落定：轮流让出主线程，最多约 2 秒（不靠固定的 sleep，机器忙时也不误判）。
@MainActor
/// 上限放宽到 10 秒：CI 的 macOS runner 慢，全量并行时主线程排队，2 秒曾不够（条件满足即返回，不拖慢通过的用例）。
private func eventually(_ condition: () -> Bool) async {
    let deadline = ContinuousClock.now + .seconds(10)
    while !condition(), ContinuousClock.now < deadline {
        await Task.yield()
        try? await Task.sleep(for: .milliseconds(1))
    }
}

@MainActor
private func loaded(_ backend: FakeBackend,
                    checkMicrophonePermission: @escaping @MainActor () -> Bool = { true }) async -> SettingsModel
{
    let model = SettingsModel(backend: backend, checkMicrophonePermission: checkMicrophonePermission)
    await model.load()
    return model
}

@Suite("设置窗：载入与保存")
@MainActor
struct SettingsModelTests {
    @Test func 没配Key的新用户落在引擎页且点灯() async {
        let model = await loaded(FakeBackend(base))
        #expect(model.isLoaded)
        #expect(model.tab == .engine)
        #expect(model.keyConfigured == false)
        #expect(model.attention == [.engine])
    }

    @Test func 钥匙串读不出_显示原因而不是没配置() async {
        let backend = FakeBackend(base)
        backend.keyError = Rejected(message: "请在设置里重新保存 Key")
        let model = await loaded(backend)
        #expect(model.keyConfigured == nil)
        #expect(model.keyStatusError == "请在设置里重新保存 Key")
        #expect(model.tab == .engine)
        #expect(model.attention == [.engine])
        backend.keyError = nil
        backend.keys["openai"] = "sk"
        await model.refreshKeyStatus()
        #expect(model.keyConfigured == true)
        #expect(model.keyStatusError == nil)
    }

    @Test func 存Key时旧的状态查询晚到_不盖掉已配置() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        #expect(model.keyConfigured == false)
        backend.holdKeyStatus = true
        let refresh = Task { await model.refreshKeyStatus() }
        while backend.pendingKeyStatus == nil { await Task.yield() }
        model.keyConfigured(true, for: model.providerId)
        backend.pendingKeyStatus?.resume()
        await refresh.value
        #expect(model.keyConfigured == true)
    }

    @Test func 授权后重查旧Key且不回填_被拒绝后仍可重试() async {
        let backend = FakeBackend(base)
        backend.keys["openai"] = "sk-existing"
        backend.keyError = Rejected(message: "需要授权")
        backend.authorizationError = Rejected(message: "已拒绝")
        let model = await loaded(backend)

        await model.engine.authorizeKey()
        #expect(model.engine.keyError == "已拒绝")
        #expect(model.keyStatusError == "需要授权")
        #expect(backend.keyChecks == ["openai"])

        backend.authorizationError = nil
        await model.engine.authorizeKey()
        #expect(backend.calls == ["authorize:openai", "authorize:openai"])
        #expect(backend.keyChecks == ["openai", "openai"])
        #expect(model.keyConfigured == true)
        #expect(model.keyStatusError == nil)
        #expect(model.engine.keyError == nil)
        #expect(model.engine.apiKey.isEmpty)
        #expect(backend.keys["openai"] == "sk-existing")
    }

    @Test func 关掉再打开清掉各页草稿并整份重读() async {
        let backend = FakeBackend(base)
        backend.keys["openai"] = "sk"
        let model = await loaded(backend)
        #expect(model.tab == .general)
        model.tab = .advanced
        model.engine.apiKey = "sk-typed-not-saved"
        model.engine.modelNotice = "x"
        model.hotkeys.errors["ocrHotkey"] = "x"
        model.general.configPath = "/tmp/x"
        model.windowClosed()
        #expect(model.engine.apiKey.isEmpty)

        // 退役的月度上限还在配置里：原样保留，但不再让「高级」分区点灯。
        backend.stored["monthlyLimits"] = .array([.object(["providerId": .string("openai"), "limitUsd": .number(0)])])
        await model.reopen()
        #expect(!model.attention.contains(.advanced))
        #expect(model.tab == .general)
        #expect(model.engine.modelNotice == nil)
        #expect(model.hotkeys.errors.isEmpty)
        #expect(model.general.configPath.isEmpty)
        #expect(model.values.array("monthlyLimits").count == 1)
    }

    @Test func 配了Key缺权限落在权限页() async {
        let backend = FakeBackend(base)
        backend.keys["openai"] = "sk"
        backend.perms = PermissionStatus(accessibility: false, screenRecording: nil)
        let model = await loaded(backend)
        #expect(model.tab == .permissions)
        #expect(model.attention == [.permissions])
    }

    @Test func 自定义端点切换无鉴权时跳过Key检查() async throws {
        var values = base
        values["providerId"] = .string("custom")
        values["customAnonymousBaseUrl"] = .string("http://192.0.2.10:8800/v1")
        let backend = FakeBackend(values)
        let model = await loaded(backend)
        #expect(model.keyConfigured == true)
        #expect(backend.keyChecks.isEmpty)

        try await model.commit(["customAnonymousBaseUrl": .null]).value
        #expect(model.keyConfigured == false)
        #expect(backend.keyChecks == ["custom"])

        try await model.commit(["customAnonymousBaseUrl": .string("")]).value
        #expect(model.keyConfigured == true)
        #expect(backend.keyChecks == ["custom"])
    }

    @Test func 本机模型不需要Key不点灯() async {
        var settings = base
        settings["providerId"] = .string("ollama")
        let model = await loaded(FakeBackend(settings))
        #expect(model.keyConfigured == true)
        #expect(model.tab == .general)
    }

    @Test func 已配置的旧供应商仍能维护Key但不加入选择列表() async {
        var values = base
        values["providerId"] = .string("azure")
        let backend = FakeBackend(values)
        let model = await loaded(backend)
        #expect(model.isLegacyProvider)
        #expect(model.provider?.requiresBaseUrl == true)
        #expect(!model.providers.contains { $0.id == "azure" })
        model.engine.apiKey = "test-key"
        await model.engine.saveKey()
        #expect(backend.keys["azure"] == "test-key")
    }

    @Test func 切换Ollama地址清除已有列表并忽略旧地址迟到的列表() async throws {
        var values = base
        values["providerId"] = .string("ollama")
        values["providerBaseUrls"] = .object(["ollama": .string("http://first.example/v1")])
        let backend = FakeBackend(values)
        let model = await loaded(backend)
        await model.engine.fetchModels()
        #expect(model.engine.models == ["ollama-a", "ollama-b"])

        backend.holdModelList = true
        let querying = Task { await model.engine.fetchModels() }
        await eventually { backend.pendingModelList != nil }
        let reply = try #require(backend.pendingModelList)
        let saved = await model.commit(["providerBaseUrls": .object(["ollama": .string("http://second.example/v1")])]).result
        #expect(model.engine.models.isEmpty)
        backend.pendingModelList = nil
        reply.resume(returning: ["old-model"])
        await querying.value
        try saved.get()
        #expect(model.engine.models.isEmpty)
        #expect(model.engine.modelNotice == nil)
    }

    @Test func 只交改了的键() async throws {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        try await model.commit(["theme": .string("dark")]).value
        #expect(backend.patches == [["theme": .string("dark")]])
        #expect(model.values["theme"] == .string("dark"))
        // 别的键（含本版本不认识的）没被整份写回，原样留在后端
        #expect(backend.stored["futureTopLevel"] == .string("keep"))
    }

    @Test func 保存失败退回那个字段并显示在页面顶部() async {
        let backend = FakeBackend(base)
        backend.rejectKeys = ["proxyUrl"]
        let model = await loaded(backend)
        await #expect(throws: Rejected.self) { try await model.commit(["proxyUrl": .string("bad")]).value }
        #expect(model.values["proxyUrl"] == .string(""))
        #expect(model.saveError == "proxyUrl 不合法")
        // 下一次提交先清掉旧错误
        model.commit(["theme": .string("light")])
        #expect(model.saveError == nil)
    }

    @Test func 文本框一行的错误记在那一行() async {
        let backend = FakeBackend(base)
        backend.rejectKeys = ["model"]
        let model = await loaded(backend)
        _ = try? await model.commitRow("model", ["model": .string("")]).value
        #expect(model.rowErrors["model"] == "model 不合法")
    }

    @Test func 换供应商清掉Key草稿换成默认模型并重查Key状态() async throws {
        let backend = FakeBackend(base)
        backend.keys["deepseek"] = "sk-d"
        let model = await loaded(backend)
        model.engine.apiKey = "sk-typed-for-openai"
        model.engine.switchProvider("deepseek")
        #expect(model.engine.apiKey == "")
        // 等保存与随后的 Key 重查落定
        await eventually { backend.keyChecks.last == "deepseek" && model.keyConfigured == true }
        #expect(backend.patches.last == ["providerId": .string("deepseek"), "model": .string("deepseek-chat")])
        #expect(backend.keyChecks.last == "deepseek")
        #expect(model.keyConfigured == true)
    }

    @Test func 存Key去掉首尾空白清空草稿并点亮已配置() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.engine.confirmClearKey = { _ in true }
        model.engine.apiKey = "  sk-new  "
        await model.engine.saveKey()
        #expect(backend.keys["openai"] == "sk-new")
        #expect(model.engine.apiKey == "")
        #expect(model.keyConfigured == true)
        await model.engine.clearKey()
        #expect(backend.keys["openai"] == nil)
        #expect(model.keyConfigured == false)
    }

    @Test func 清除Key前先确认_取消保留_确认才删除() async {
        let backend = FakeBackend(base)
        backend.keys["openai"] = "sk-keep"
        let model = await loaded(backend)
        #expect(model.keyConfigured == true)

        var asked: [String] = []
        model.engine.confirmClearKey = { provider in
            asked.append(provider)
            return false
        }
        await model.engine.clearKey()
        #expect(asked == ["OpenAI"])
        #expect(backend.keys["openai"] == "sk-keep")
        #expect(model.keyConfigured == true)

        model.engine.confirmClearKey = { provider in
            asked.append(provider)
            return true
        }
        await model.engine.clearKey()
        #expect(asked == ["OpenAI", "OpenAI"])
        #expect(backend.keys["openai"] == nil)
        #expect(model.keyConfigured == false)
    }

    @Test func 拉到的模型列表在换了供应商之后不作数() async {
        let model = await loaded(FakeBackend(base))
        await model.engine.fetchModels()
        #expect(model.engine.models == ["openai-a", "openai-b"])
        #expect(model.engine.modelNotice == model.t("prefs.engine.gotModels", ["count": "2"]))
    }

    @Test func 拉模型等刚提交的端点存好再拉() async {
        // 端点框失焦即提交，与点「拉取模型」是同一下点击；内核按存好的地址拉，不等的话拉的是旧地址
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.commitRow("endpoint", ["customBaseUrl": .string("https://new.example/v1")])
        await model.engine.fetchModels()
        #expect(backend.listedWith.last?.string("customBaseUrl") == "https://new.example/v1")
    }

    @Test func 开机启动以实现返回的状态为准被拒时说出原因且不存设置() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        backend.autostartResult = .failure(EngineError.Failed(message: "临时位置"))
        await model.setAutostart(true)
        #expect(model.general.autostartError == "临时位置")
        #expect(backend.patches.isEmpty)
        backend.autostartResult = .success(true)
        await model.setAutostart(true)
        #expect(model.autostart == true)
        #expect(backend.patches.last == ["launchAtLogin": .bool(true)])
    }

    @Test func 导入配置后整页跟上新设置() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        var asked: [String] = []
        model.general.confirmImport = { _, detail in asked.append(detail); return true }
        model.general.configPath = " /tmp/a.json "
        await model.general.importConfig()
        #expect(model.values["theme"] == .string("dark"))
        #expect(model.general.configNotice?.isEmpty == false)
        #expect(backend.calls.suffix(2) == ["preview:/tmp/a.json", "import:contents-of:/tmp/a.json"], "应用的是预览时读到的那份内容")
        #expect(asked.count == 1)
        #expect(asked.first?.contains(model.t("prefs.general.importRetention", ["days": "7"])) == true, "确认框里说清楚会删历史")
    }

    @Test func 取消导入什么都不写() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.general.confirmImport = { _, _ in false }
        model.general.configPath = "/tmp/a.json"
        await model.general.importConfig()
        #expect(backend.calls.contains("preview:/tmp/a.json"))
        #expect(!backend.calls.contains { $0.hasPrefix("import:") })
        #expect(model.values["theme"] == .string("system"))
        #expect(model.general.configNotice == nil)
    }

    @Test func 导出的结果只显示在导出那一行并记下文件位置() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        await model.general.exportConfig()
        #expect(model.general.exportedPath == "/tmp/umuo-config.json")
        #expect(model.general.exportNotice?.contains("/tmp/umuo-config.json") == true)
        #expect(model.general.configNotice == nil)
    }

    @Test func 聚焦时跟上别处写进来的值() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        backend.stored["appTargetLangs"] = .object(["Slack": .string("en")])
        backend.perms = PermissionStatus(accessibility: false, screenRecording: true)
        await model.windowFocused()
        #expect(model.values.object("appTargetLangs")["Slack"] == .string("en"))
        #expect(model.permissions.accessibility == false)
    }

    @Test func 别处存了同一供应商的Key后聚焦就显示已配置() async {
        // 首次引导或另一个窗口存了 Key：供应商没变，但 Key 状态变了
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        #expect(model.keyConfigured == false)
        backend.keys["openai"] = "sk-from-onboarding"
        await model.windowFocused()
        #expect(model.keyConfigured == true)
        #expect(model.attention.isEmpty)
    }

    @Test func 别处换了供应商就清掉没保存的Key草稿() async {
        // 草稿是给上一个供应商填的：不清掉的话按「保存」会把它存到新供应商名下
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.engine.apiKey = "sk-typed-for-openai"
        backend.stored["providerId"] = .string("deepseek")
        await model.windowFocused()
        #expect(model.providerId == "deepseek")
        #expect(model.engine.apiKey == "")
        await model.engine.saveKey()
        #expect(backend.keys.isEmpty)

        // 导入配置换了首选也一样
        model.engine.apiKey = "sk-typed-for-deepseek"
        backend.stored["providerId"] = .string("openai")
        model.general.confirmImport = { _, _ in true }
        model.general.configPath = "/tmp/a.json"
        await model.general.importConfig()
        #expect(model.providerId == "openai")
        #expect(model.engine.apiKey == "")
    }
}

@Suite("设置窗：快捷键与录键")
@MainActor
struct HotkeyEditorTests {
    @Test func 录键期间暂停全局快捷键录到组合就保存并恢复() async throws {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.hotkeys.toggle("selectionHotkey")
        #expect(model.hotkeys.recording == "selectionHotkey")
        #expect(backend.recording == [true])
        // 只按修饰键：还在等
        #expect(model.hotkeys.modifiersChanged(keyCode: 0x3A, flags: 0x20, atMs: 1000))
        #expect(model.hotkeys.recording != nil)
        #expect(model.hotkeys.keyDown(HotkeyFormat.Key(code: "KeyE", alt: true), atMs: 1100))
        #expect(model.hotkeys.recording == nil)
        #expect(backend.recording == [true, false])
        await eventually { !backend.patches.isEmpty }
        #expect(backend.patches.last == ["selectionHotkey": .string("Alt+E")])
    }

    @Test func 换分区就结束录键并恢复全局快捷键() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        #expect(model.tab == .engine)
        model.hotkeys.toggle("selectionHotkey")
        // 同一个分区再点一下不算换页，照常在录
        model.tab = .engine
        #expect(model.hotkeys.recording == "selectionHotkey")
        model.tab = .general
        #expect(model.hotkeys.recording == nil)
        #expect(backend.recording == [true, false])
        // 换页之后按的键不再被录进去
        #expect(model.hotkeys.keyDown(HotkeyFormat.Key(code: "KeyV", cmd: true), atMs: 10) == false)
        #expect(backend.patches.isEmpty)
    }

    @Test func Esc只结束录制不保存() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.hotkeys.toggle("ocrHotkey")
        model.hotkeys.keyDown(HotkeyFormat.Key(code: "Escape"), atMs: 1)
        #expect(model.hotkeys.recording == nil)
        #expect(backend.recording == [true, false])
        #expect(backend.patches.isEmpty)
    }

    @Test func 录不了的键给提示继续录() async {
        let model = await loaded(FakeBackend(base))
        model.hotkeys.toggle("ocrHotkey")
        model.hotkeys.keyDown(HotkeyFormat.Key(code: "NumpadEnter", alt: true), atMs: 1)
        #expect(model.hotkeys.recording == "ocrHotkey")
        #expect(model.hotkeys.notice == model.t("prefs.hotkey.unsupported"))
    }

    @Test func 连按两下修饰键录成连按() async throws {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.hotkeys.toggle("selectionHotkey")
        for (down, up) in [(UInt64(1000), UInt64(1050)), (1150, 1200)] {
            model.hotkeys.modifiersChanged(keyCode: 0x3B, flags: 0x1, atMs: down)
            model.hotkeys.modifiersChanged(keyCode: 0x3B, flags: 0, atMs: up)
        }
        #expect(model.hotkeys.recording == nil)
        await eventually { !backend.patches.isEmpty }
        #expect(backend.patches.last == ["selectionHotkey": .string("Ctrl Ctrl")])
    }

    @Test func 同一时刻只有一行在录() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.hotkeys.toggle("selectionHotkey")
        model.hotkeys.toggle("ocrHotkey")
        #expect(model.hotkeys.recording == "ocrHotkey")
        // 先恢复、再暂停：暂停截止时间按新的这一次重新算
        #expect(backend.recording == [true, false, true])
        model.hotkeys.toggle("ocrHotkey")
        #expect(model.hotkeys.recording == nil)
        #expect(backend.recording == [true, false, true, false])
    }

    @Test func 与别的功能撞键就不存并在那一行说明() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        #expect(model.hotkeys.commit("ocrHotkey", "Option+D") == nil)
        #expect(backend.patches.isEmpty)
        #expect(model.hotkeys.message("ocrHotkey") == model.t("prefs.hotkey.duplicate", ["name": model.t("prefs.translate.selection")]))
    }

    @Test func 不带修饰键的F键也查重复不让两个功能都用F5() async {
        // 「缺修饰键」只是提醒、照样能存；它若抢在重复检查之前返回，两个功能就能同时设成 F5，其中一个注册时静默失败。
        #expect(HotkeyConflict.check("F5", others: [(label: "划词翻译", value: "F5")])?.kind == .duplicate)
        var settings = base
        settings["selectionHotkey"] = .string("F5")
        let backend = FakeBackend(settings)
        let model = await loaded(backend)
        #expect(model.hotkeys.commit("ocrHotkey", "F5") == nil)
        #expect(model.hotkeys.errors["ocrHotkey"] == model.t("prefs.hotkey.duplicate", ["name": model.t("prefs.translate.selection")]))
        #expect(backend.patches.isEmpty)
    }

    @Test func 语音键与翻译入口互查冲突且只收组合键() async {
        var settings = base
        settings[HotkeyCenter.voiceField] = .string("Alt+Cmd+V")
        let backend = FakeBackend(settings)
        let model = await loaded(backend)
        // 语音键撞上翻译入口：不存
        #expect(model.hotkeys.commit(HotkeyCenter.voiceField, "Option+D") == nil)
        #expect(model.hotkeys.errors[HotkeyCenter.voiceField] != nil)
        // 按住说话不能用连按两下修饰键
        #expect(model.hotkeys.commit(HotkeyCenter.voiceField, "Ctrl Ctrl") == nil)
        #expect(model.hotkeys.errors[HotkeyCenter.voiceField] == model.t("prefs.hotkey.comboOnly"))
        #expect(backend.patches.isEmpty)
        // 合法的组合键照常保存
        let pending = model.hotkeys.commit(HotkeyCenter.voiceField, "Ctrl+Alt+T")
        #expect(pending != nil)
        try? await pending?.value
        #expect(backend.patches.last == [HotkeyCenter.voiceField: .string("Ctrl+Alt+T")])
    }

    @Test func 清空存空串_先结束录制_那一行不再提示() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.hotkeys.toggle("selectionHotkey")
        model.hotkeys.errors["ocrHotkey"] = "保存失败"
        // 录着另一行时点清空：与点别的键帽一样先结束录制、恢复全局快捷键
        try? await model.hotkeys.clear("ocrHotkey")?.value
        #expect(model.hotkeys.recording == nil)
        #expect(backend.recording == [true, false])
        #expect(backend.patches.last == ["ocrHotkey": .string("")])
        #expect(model.hotkeys.errors["ocrHotkey"] == nil)
        #expect(model.hotkeys.message("ocrHotkey") == nil)
        // 两行都清空不算撞键，照样能存
        try? await model.hotkeys.clear("composeHotkey")?.value
        #expect(backend.patches.last == ["composeHotkey": .string("")])
        #expect(model.hotkeys.message("composeHotkey") == nil)
    }

    @Test func 注册失败的行标出来连按与组合键文案不同() async {
        var settings = base
        settings["selectionHotkey"] = .string("Ctrl Ctrl")
        let backend = FakeBackend(settings)
        backend.failures = ["selectionHotkey", "ocrHotkey"]
        let model = await loaded(backend)
        #expect(model.hotkeys.message("selectionHotkey") == model.t("prefs.hotkey.tapFailed"))
        #expect(model.hotkeys.message("ocrHotkey") == model.t("prefs.hotkey.registerFailed"))
        #expect(model.hotkeys.message("composeHotkey") == nil)
    }
}

@Suite("设置窗：高级与路由")
@MainActor
struct SettingsEditorsTests {

    @Test func 代理选自定义先展开地址填好再一起保存() async throws {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.advanced.selectProxy("custom")
        #expect(model.advanced.proxyMode == "custom")
        #expect(backend.patches.isEmpty)
        try await model.advanced.commitProxyUrl("socks5://127.0.0.1:1080").value
        #expect(backend.patches.last == ["proxyMode": .string("custom"), "proxyUrl": .string("socks5://127.0.0.1:1080")])
        #expect(model.advanced.pendingCustom == false)
    }

    @Test func 保留天数取整负数归零() async throws {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        try await model.advanced.commitRetention("-3")?.value
        #expect(backend.patches.last == ["historyRetentionDays": .number(0)])
        #expect(model.advanced.commitRetention("abc") == nil)
    }

    @Test func 保留天数改短先确认_取消不保存() async throws {
        var values = base
        values["historyRetentionDays"] = .number(90)
        let backend = FakeBackend(values)
        let model = await loaded(backend)
        var asked: [Int] = []
        model.advanced.confirmShrink = { asked.append($0); return false }
        // 想填 30 先敲了 3 就失焦：会删掉 3 天前的历史，必须先问
        await #expect(throws: CancellationError.self) { try await model.advanced.commitRetention("3")?.value }
        #expect(asked == [3])
        #expect(backend.patches.isEmpty)
        model.advanced.confirmShrink = { asked.append($0); return true }
        try await model.advanced.commitRetention("30")?.value
        #expect(backend.patches.last == ["historyRetentionDays": .number(30)])
        // 改长、改成一直保留都不删东西，不问
        try await model.advanced.commitRetention("365")?.value
        try await model.advanced.commitRetention("0")?.value
        #expect(asked == [3, 30])
        #expect(backend.patches.last == ["historyRetentionDays": .number(0)])
    }

    @Test func 退役键位保留但不阻止活跃入口复用() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        // 旧对比默认是 Alt+P；OCR 可以复用它，不被退役字段误报冲突。
        let pending = model.hotkeys.commit("ocrHotkey", "Alt+P")
        #expect(pending != nil)
        try? await pending?.value
        #expect(backend.stored.string("ocrHotkey") == "Alt+P")
        #expect(backend.stored.string("compareHotkey") == "Alt+P")
        #expect(backend.stored.string("ocrSilentHotkey") == "Alt+Shift+O")
        #expect(backend.stored.string("speakHotkey") == "Alt+R")
        let count = backend.patches.count
        model.hotkeys.toggle("compareHotkey")
        #expect(model.hotkeys.recording == nil)
        #expect(model.hotkeys.commit("speakHotkey", "Alt+S") == nil)
        #expect(backend.patches.count == count)
    }

    @Test func 保存Key显示确认提示_重新编辑或切供应商后清除() async {
        let backend = FakeBackend(base)
        backend.keys["openai"] = "sk-old"
        let model = await loaded(backend)
        #expect(model.keyConfigured == true)
        #expect(model.engine.keyNotice == nil)

        model.engine.apiKey = "sk-updated"
        await model.engine.saveKey()
        #expect(backend.keys["openai"] == "sk-updated")
        #expect(model.engine.keyNotice == model.t("prefs.engine.keySaved"))

        model.engine.apiKey = "sk-typing"
        #expect(model.engine.keyNotice == nil)

        await model.engine.saveKey()
        #expect(model.engine.keyNotice == model.t("prefs.engine.keySaved"))
        model.engine.switchProvider("deepseek")
        #expect(model.engine.keyNotice == nil)
    }

    @Test func 并发保存Key和并发拉取模型列表均防重() async throws {
        let backend = FakeBackend(base)
        let model = await loaded(backend)

        backend.holdSaveKey = true
        model.engine.apiKey = "sk-once"
        let save1 = Task { await model.engine.saveKey() }
        await eventually { backend.pendingSaveKey != nil }
        #expect(model.engine.savingKey)
        let save2 = Task { await model.engine.saveKey() }
        await save2.value
        #expect(backend.saveKeyCalls == 1)
        let saveGate = try #require(backend.pendingSaveKey)
        backend.pendingSaveKey = nil
        saveGate.resume()
        await save1.value
        #expect(!model.engine.savingKey)
        #expect(backend.saveKeyCalls == 1)

        backend.holdModelList = true
        let fetch1 = Task { await model.engine.fetchModels() }
        await eventually { backend.pendingModelList != nil }
        #expect(model.engine.fetchingModels)
        let fetch2 = Task { await model.engine.fetchModels() }
        await fetch2.value
        #expect(backend.listedWith.count == 1)
        let listGate = try #require(backend.pendingModelList)
        backend.pendingModelList = nil
        listGate.resume(returning: ["gpt-4o"])
        await fetch1.value
        #expect(!model.engine.fetchingModels)
        #expect(model.engine.models == ["gpt-4o"])
    }

    @Test func 切到权限页自动重查权限并同步麦克风状态() async {
        let backend = FakeBackend(base)
        backend.keys["openai"] = "sk"
        var micGranted = false
        let model = await loaded(backend) { micGranted }
        #expect(model.tab == .general)
        #expect(model.microphonePermission == false)
        #expect(backend.permissionChecks == 1)

        backend.perms = PermissionStatus(accessibility: true, screenRecording: true,
                                         inputMonitoring: false, needsInputMonitoring: true)
        micGranted = true
        model.tab = .permissions
        await eventually { backend.permissionChecks == 2 }
        #expect(model.permissions.needsInputMonitoring == true)
        #expect(model.permissions.inputMonitoring == false)
        #expect(model.microphonePermission == true)
    }

}

@Suite("设置窗：每一页都画得出来")
@MainActor
struct SettingsViewRenderTests {
    @Test(arguments: SettingsTab.allCases)
    func 每一页在浅色与深色下渲染不崩(tab: SettingsTab) async {
        var settings = base
        settings["targetLangMode"] = .string("perApp")
        settings["appTargetLangs"] = .object(["Slack": .string("en")])
        settings["monthlyLimits"] = .array([.object(["providerId": .string("openai"), "limitUsd": .number(1)])])
        let backend = FakeBackend(settings)
        let model = await loaded(backend)
        model.tab = tab
        for scheme in [ColorScheme.light, .dark] {
            let view = SettingsPane(model: model, tab: tab).frame(width: 680, height: 560).environment(\.colorScheme, scheme)
            #expect(ImageRenderer(content: view).nsImage != nil, "\(tab) / \(scheme)")
        }
    }
}

@Suite("设置侧栏与详情语言同步", .serialized)
@MainActor
struct SettingsPaneLocalizationTests {
    @Test func 首次载入已保存语言后刷新分区标题() async {
        _ = NSApplication.shared
        let backend = FakeBackend(base)
        let model = SettingsModel(backend: backend, checkMicrophonePermission: { true })
        // 控制器先创建、设置后载入，与设置窗口首次打开的顺序一致。
        backend.stored["locale"] = .string(model.t.locale == .en ? "ja" : "en")
        let controller = SettingsPaneController(model: model, updater: nil)
        let window = NSWindow(contentViewController: controller)
        window.isReleasedWhenClosed = false
        await model.load()
        await eventually { controller.tabViewItems.first?.label == model.t(SettingsTab.general.titleKey) }
        checkLabels(controller, window: window, model: model)
    }

    @Test func 切换语言及保存失败回滚时保持当前分区() async throws {
        _ = NSApplication.shared
        let backend = FakeBackend(base)
        let model = SettingsModel(backend: backend, checkMicrophonePermission: { true })
        await model.load()
        let controller = SettingsPaneController(model: model, updater: nil)
        let window = NSWindow(contentViewController: controller)
        window.isReleasedWhenClosed = false
        model.tab = .engine
        for locale in AppLocale.allCases {
            try await model.commit(["locale": .string(locale.rawValue)]).value
            await eventually { controller.tabViewItems.first?.label == model.t(SettingsTab.general.titleKey) }
            checkLabels(controller, window: window, model: model)
            #expect(model.tab == .engine)
        }
        backend.rejectKeys = ["locale"]
        let failed = model.commit(["locale": .string("en")])
        _ = await failed.result
        await eventually { controller.tabViewItems.first?.label == model.t(SettingsTab.general.titleKey) }
        checkLabels(controller, window: window, model: model)
        // 保存失败回滚到循环里最后成功切换的那种语言
        #expect(model.values.string("locale") == AppLocale.allCases.last?.rawValue)
        #expect(model.tab == .engine)
    }

    private func checkLabels(_ controller: SettingsPaneController, window: NSWindow, model: SettingsModel) {
        for (tab, item) in zip(SettingsTab.allCases, controller.tabViewItems) {
            let label = model.t(tab.titleKey)
            #expect(item.label == label)
            #expect(item.viewController?.title == label)
            #expect(item.image?.accessibilityDescription == label)
        }
        if let tab = model.tab { #expect(window.title == model.t(tab.titleKey)) }
        #expect(controller.splitViewItems.count == 2)
        #expect(controller.splitViewItems.first?.canCollapse == false)
        if let tab = model.tab {
            #expect(controller.selectedTabViewItemIndex == SettingsTab.allCases.firstIndex(of: tab))
        }
    }
}

@Suite("设置窗：支持者许可")
@MainActor
struct SupporterEditorTests {
    @Test func 格式不对不发请求() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        model.supporter.key = "umuo-123"
        await model.supporter.activate()
        #expect(!backend.calls.contains { $0.hasPrefix("activate:") })
        #expect(model.supporter.error == model.t("prefs.supporter.malformed"))
    }

    @Test func 激活成功_规范化密钥并显示致谢() async {
        let backend = FakeBackend(base)
        let model = await loaded(backend)
        await model.supporter.refresh()
        #expect(model.supporter.activated == false)
        model.supporter.key = "  umuo-abcde-fghjk-mnpqr-stvwx\n"
        await model.supporter.activate()
        #expect(backend.calls.contains("activate:UMUO-ABCDE-FGHJK-MNPQR-STVWX"))
        #expect(model.supporter.activated == true)
        #expect(model.supporter.key.isEmpty)
        #expect(model.supporter.error == nil)
    }

    /// 页面的任务可能晚于模型释放才执行（CI 上崩过）。
    @Test func 模型已释放时刷新与激活都不崩() async {
        let supporter = await loaded(FakeBackend(base)).supporter
        supporter.key = "UMUO-ABCDE-FGHJK-MNPQR-STVWX"
        await supporter.refresh()
        await supporter.activate()
        #expect(supporter.activated == nil)
    }

    @Test func 服务端拒绝_显示本地化原因且不算激活() async {
        let backend = FakeBackend(base)
        backend.supporterError = SupporterLicense.Failure.revoked
        let model = await loaded(backend)
        model.supporter.key = "UMUO-ABCDE-FGHJK-MNPQR-STVWX"
        await model.supporter.activate()
        #expect(model.supporter.error == model.t("prefs.supporter.revoked"))
        #expect(model.supporter.activated != true)
    }
}

@Suite("支持者许可：密钥与回应")
struct SupporterLicenseTests {
    @Test func 规范化与Worker同一规则() {
        #expect(SupporterLicense.normalize(" umuo-00000-zzzzz-abcde-12345 ") == "UMUO-00000-ZZZZZ-ABCDE-12345")
        // Crockford Base32 不含 I L O U
        #expect(SupporterLicense.normalize("UMUO-IIIII-00000-00000-00000") == nil)
        #expect(SupporterLicense.normalize("UMUO-00000-00000-00000") == nil)
        #expect(SupporterLicense.normalize("XUMUO-00000-00000-00000-00000") == nil)
    }

    @Test func 回应映射() {
        let active = Data(#"{"status":"active"}"#.utf8)
        #expect(SupporterLicense.outcome(status: 200, body: active) == nil)
        #expect(SupporterLicense.outcome(status: 200, body: Data("{}".utf8)) == .unreachable)
        #expect(SupporterLicense.outcome(status: 404, body: Data()) == .invalid)
        #expect(SupporterLicense.outcome(status: 403, body: Data()) == .revoked)
        #expect(SupporterLicense.outcome(status: 429, body: Data()) == .rateLimited)
        #expect(SupporterLicense.outcome(status: 503, body: Data()) == .unreachable)
    }

    @Test func 请求只带密钥且网络失败算连不上() async throws {
        nonisolated(unsafe) var sent: URLRequest?
        try await SupporterLicense.activate("UMUO-00000-00000-00000-00000") { request in
            sent = request
            return (Data(#"{"status":"active"}"#.utf8),
                    HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        #expect(sent?.httpMethod == "POST")
        #expect(sent?.url == SupporterLicense.activateURL)
        let body = try #require(sent?.httpBody)
        #expect(try JSONSerialization.jsonObject(with: body) as? [String: String] == ["licenseKey": "UMUO-00000-00000-00000-00000"])

        await #expect(throws: SupporterLicense.Failure.unreachable) {
            try await SupporterLicense.activate("UMUO-00000-00000-00000-00000") { _ in throw URLError(.notConnectedToInternet) }
        }
    }
}
