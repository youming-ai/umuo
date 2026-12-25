import AppKit
import Observation
import UmuoCore

/// 买断许可证与 7 天试用（PRD §5.12）：读写 Keychain、调许可证 API、算出此刻的授权状态。
///
/// - 老用户：收费版发布前就装过 umuo 的 Mac 永久免费（`LicensePolicy.cohort`）。
/// - 试用：首次启动把开始时间写进 Keychain（重装应用不重置），7 天。
/// - 激活：输入密钥 → `activate`；设备满了（409）就列出已激活的设备，用户解绑一台后自动重试。
/// - 验证：已激活时每 24 小时后台 `verify` 一次；网络失败不改状态，离线宽限 14 天（从最近一次成功验证算起），
///   收到 revoked / invalid / not_activated 立即失效。没有密钥时不联网。
///
/// 构造时不做 I/O，`bootstrap` 与 `startBackgroundVerify` 由 `AppModel.start()` 调：测试进程会构造 `AppModel`。
@MainActor @Observable
final class LicenseManager {
    static let purchaseURL = "https://umuo.app/pricing"
    /// UserDefaults 里存的 `LicensePolicy.Cohort`。只存分类；试用开始时间与密钥只在 Keychain。
    static let cohortKey = "licenseCohort"

    /// 设置页上的一次性提示（操作结果 / 错误）。
    struct Notice: Equatable {
        let text: UserText
        var isError = true

        static func done(_ key: String) -> Notice { Notice(text: UserText(key), isError: false) }
        static func error(_ key: String) -> Notice { Notice(text: UserText(key)) }
    }

    /// 设备已满时待重试的激活：没激活成功，密钥还没存进 Keychain。
    struct PendingActivation: Equatable {
        let licenseKey: String
        var devices: [LicenseDevice]
        let maxDevices: Int
    }

    /// 是否要求许可证。只有正式发行包要：`bundle.sh` 正式组装时写入 `UmuoLicenseRequired`。
    /// 开发构建与自行编译的包（GPL）没有这个键，不限制使用，也不碰 Keychain 与网络。
    /// 不按 Bundle ID 判断：`bundle.sh --quick` 打出的包 Bundle ID 也是正式的。
    @ObservationIgnored let enforced: Bool
    @ObservationIgnored private let store: LicenseSecretStore
    @ObservationIgnored private let client: LicenseClient
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let priorData: () -> Bool
    @ObservationIgnored private let deviceName: () -> String
    @ObservationIgnored private let copyText: @Sendable (String) -> UserText?
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var verifyLoop: Task<Void, Never>?
    /// Keychain 上次没读出来或没写进去：后台循环里再试。
    @ObservationIgnored private var needsRetry = false
    @ObservationIgnored private var licenseKey: String?
    @ObservationIgnored private var trialStart: Date?
    @ObservationIgnored private var isLegacy = false
    @ObservationIgnored private var verifying = false
    /// 从不可用变回可用（激活、联网验证成功）：各界面收起到期说明。
    @ObservationIgnored var onRestored: @MainActor () -> Void = {}

    private(set) var snapshot: LicenseSnapshot
    /// 本机设备 id：第一次激活时才生成。
    private(set) var deviceId = ""
    private(set) var record: LicenseRecord?
    /// 已存密钥的掩码（末 4 位）；界面不回显明文。
    private(set) var maskedKey: String?
    private(set) var pending: PendingActivation?
    private(set) var notice: Notice?
    private(set) var busy = false
    /// 输入框里的密钥草稿。激活成功或关窗后清空。
    var keyDraft = ""

    init(enforced: Bool = true, store: LicenseSecretStore, client: LicenseClient, defaults: UserDefaults,
         priorData: @escaping () -> Bool, deviceName: @escaping () -> String = DeviceName.current,
         copyText: @escaping @Sendable (String) -> UserText? = { Pasteboard.copy($0) },
         now: @escaping () -> Date = Date.init)
    {
        self.enforced = enforced
        self.store = store
        self.client = client
        self.defaults = defaults
        self.priorData = priorData
        self.deviceName = deviceName
        self.copyText = copyText
        self.now = now
        snapshot = LicenseSnapshot(state: enforced ? .unavailable : .selfBuilt, entitled: true)
    }

    /// 正式实例：系统 Keychain + umuo.app。
    static func live(
        enforced: Bool = Bundle.main.object(forInfoDictionaryKey: "UmuoLicenseRequired") as? Bool == true
    ) -> LicenseManager {
        LicenseManager(enforced: enforced, store: KeychainLicenseStore(),
                       client: LicenseClient(transport: URLSessionLicenseTransport()),
                       defaults: .standard, priorData: { hasPriorData(in: defaultConfigDir()) })
    }

    /// 旧版留下的文件。任何版本第一次打开内核就会建 `history.db`（没走完引导也有），保存过设置才有 `settings.json`。
    nonisolated static func hasPriorData(in configDir: String?) -> Bool {
        guard let configDir else { return false }
        return ["history.db", "settings.json"].contains { FileManager.default.fileExists(atPath: "\(configDir)/\($0)") }
    }

    var isEntitled: Bool { snapshot.entitled }
    var state: LicenseState { snapshot.state }
    var hasLicense: Bool { licenseKey != nil }
    var devices: [LicenseDevice] { record?.devices ?? [] }
    var maxDevices: Int { record?.maxDevices ?? LicensePolicy.maxDevices }

    // MARK: - 启动

    /// 读出 Keychain 里的东西，判定老用户还是试用。**必须在 `Engine.open` 之前调**：内核一打开就会写出
    /// `history.db`，之后「有没有旧文件」就不再能区分新老用户。
    ///
    /// 分类先写 UserDefaults 再写 Keychain，且 Keychain 读写失败时也写：否则全新用户下次启动会被当成老用户。
    /// 读写都不弹框，直接在主线程上做。
    func bootstrap() {
        guard enforced else { return }
        var legacyMark = false
        var storedStart: Date?
        needsRetry = false
        do {
            legacyMark = try store.read(LicenseAccount.legacy) != nil
            storedStart = try store.read(LicenseAccount.trialStartedAt).flatMap(TimeInterval.init)
                .map(Date.init(timeIntervalSince1970:))
            let id = try store.read(LicenseAccount.deviceId) ?? ""
            let key = try store.read(LicenseAccount.licenseKey).flatMap { $0.isEmpty ? nil : $0 }
            let saved = try store.read(LicenseAccount.record).flatMap {
                try? JSONDecoder().decode(LicenseRecord.self, from: Data($0.utf8))
            }
            // 全部读出来才采用：只读到试用、没读到密钥时，会把已付费的用户当成试用到期
            (deviceId, licenseKey, record) = (id, key, saved)
            trialStart = storedStart ?? trialStart
        } catch {
            needsRetry = true
            print("umuo: 读不出许可证信息，暂不限制使用：\(Self.reason(error))")
        }

        let cohort = LicensePolicy.cohort(legacyMark: legacyMark, trialStarted: storedStart != nil,
                                          saved: defaults.string(forKey: Self.cohortKey), priorData: priorData)
        isLegacy = cohort == .legacy
        defaults.set(cohort.rawValue, forKey: Self.cohortKey)
        // 内核马上要写文件：先落盘，中途被强退也不会丢掉分类
        defaults.synchronize()

        if !needsRetry {
            do {
                if isLegacy, !legacyMark {
                    try store.write(LicenseAccount.legacy, "1", interactive: false)
                } else if !isLegacy, storedStart == nil {
                    let started = trialStart ?? now()
                    trialStart = started
                    try store.write(LicenseAccount.trialStartedAt, String(started.timeIntervalSince1970), interactive: false)
                }
            } catch {
                needsRetry = true
                print("umuo: 许可证信息没写进钥匙串，稍后再试：\(Self.reason(error))")
            }
        }
        refresh()
    }

    /// 按当前时间重算状态（试用天数、宽限会随时间变化）。
    func refresh() {
        guard enforced else { return }
        let wasEntitled = snapshot.entitled
        defer { if snapshot.entitled, !wasEntitled { onRestored() } }
        maskedKey = licenseKey.map(Self.mask)
        snapshot = isLegacy ? LicenseSnapshot(state: .legacy, entitled: true)
            : LicensePolicy.evaluate(trialStart: trialStart, hasLicense: licenseKey != nil, record: record, now: now())
    }

    /// 后台每小时看一眼：到了 24 小时就验证，顺带刷新试用天数。失败的下一小时再试。
    func startBackgroundVerify(every interval: Duration = .seconds(3600)) {
        guard enforced else { return }
        verifyLoop?.cancel()
        verifyLoop = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if self.needsRetry, !self.busy { self.bootstrap() }
                await self.verifyIfDue()
                self.refresh()
                try? await Task.sleep(for: interval)
            }
        }
    }

    // MARK: - 激活与解绑

    /// 用输入框里的密钥激活本机。格式不对当场提示，不发请求。
    func activate() async {
        guard let key = LicenseClient.normalize(keyDraft) else {
            notice = .error("prefs.license.malformed")
            return
        }
        await activate(key: key)
    }

    /// 用已存的密钥再激活一次（本机被别处解绑后）。
    func reactivate() async {
        guard let licenseKey else { return }
        await activate(key: licenseKey)
    }

    private func activate(key: String) async {
        guard enforced, !busy else { return }
        busy = true
        defer { busy = false }
        notice = nil
        do {
            deviceId = try await storedDeviceId()
            switch try await client.activate(licenseKey: key, deviceId: deviceId, deviceName: deviceName()) {
            case let .active(devices, maxDevices):
                let fresh = LicenseRecord(status: .active, lastVerifiedAt: now(), devices: devices, maxDevices: maxDevices)
                // 先删旧记录：写到一半失败时落在「有密钥没有记录」，会自动验证补回，而不是新密钥配着旧密钥的失效记录
                let store = store
                try await Task.detached { try store.delete(LicenseAccount.record) }.value
                try await save([(LicenseAccount.licenseKey, key), (LicenseAccount.record, Self.encode(fresh))])
                licenseKey = key
                record = fresh
                pending = nil
                keyDraft = ""
                notice = .done("prefs.license.activated")
            case let .deviceLimit(devices, maxDevices):
                pending = PendingActivation(licenseKey: key, devices: devices, maxDevices: maxDevices)
                notice = Notice(text: UserText("prefs.license.deviceLimit", ["max": "\(maxDevices)"]))
            case .invalidLicense:
                pending = nil
                notice = .error("prefs.license.notFound")
            case .revoked:
                pending = nil
                notice = .error("prefs.license.errorRevoked")
            }
        } catch {
            notice = Self.notice(for: error)
            // 名额已经腾出来、只是激活没成功：退回密钥输入，让用户重试，不要引导他再解绑一台
            if let waiting = pending, waiting.devices.count < waiting.maxDevices {
                pending = nil
                if keyDraft.isEmpty { keyDraft = key }
            }
        }
        refresh()
    }

    /// 设备 id 先存好再激活：存不进去就激活的话，每次启动都换一个 id，会把 3 个名额占满。
    private func storedDeviceId() async throws -> String {
        guard deviceId.isEmpty else { return deviceId }
        let store = store
        return try await Task.detached {
            if let id = try store.read(LicenseAccount.deviceId), !id.isEmpty { return id }
            let id = UUID().uuidString
            try store.write(LicenseAccount.deviceId, id, interactive: true)
            return id
        }.value
    }

    /// 解绑一台设备。
    /// - 设备已满时（`pending`）：解绑选中的那台，成功后自动重试激活本机。
    /// - 已激活时解绑别的 Mac：更新设备列表。
    /// - 解绑本机：清掉本机的许可证，回到试用 / 到期状态，名额留给别的 Mac。
    func deactivate(_ target: String) async {
        guard !busy, let key = pending?.licenseKey ?? licenseKey else { return }
        busy = true
        notice = nil
        do {
            let remaining = try await client.deactivate(licenseKey: key, deviceId: target)
            if pending != nil {
                pending?.devices = remaining
                busy = false
                return await activate(key: key)
            }
            if target == deviceId {
                try await clearLicense()
                notice = .done("prefs.license.deactivated")
            } else if var updated = record {
                updated.devices = remaining
                record = updated
                try await save([(LicenseAccount.record, Self.encode(updated))])
            }
        } catch {
            notice = Self.notice(for: error)
        }
        busy = false
        refresh()
    }

    /// 放弃这次设备已满的激活（不解绑任何设备）。
    func cancelPending() {
        pending = nil
        notice = nil
    }

    /// 从本机移除已失效的许可证（不调服务端：失效的密钥解绑也没有意义）。
    func removeLicense() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        notice = nil
        do { try await clearLicense() } catch { notice = Self.notice(for: error) }
        refresh()
    }

    /// 服务端只存密钥的哈希，用户丢了密钥只能从已激活的 Mac 上取回。
    func copyKey() async {
        guard let licenseKey else { return }
        let copyText = copyText
        let failure = await Task.detached { copyText(licenseKey) }.value
        notice = failure.map { Notice(text: $0) } ?? .done("prefs.license.copied")
    }

    /// 关掉设置窗：丢掉没用上的密钥明文与一次性提示。
    func windowClosed() {
        keyDraft = ""
        if !busy { cancelPending() }
    }

    // MARK: - 验证

    /// 距上次成功验证满 24 小时才验证（`force` = 设置页的「立即验证」）。
    /// 网络失败不改任何状态：宽限从最近一次**成功**算起，到期由 `evaluate` 判定。
    func verifyIfDue(force: Bool = false) async {
        guard enforced, let key = licenseKey, !verifying, !busy else { return }
        let before = record
        // 有密钥却没有记录（写到一半失败）：当作很久没验证过，验证成功就把记录补回来
        var updated = before ?? LicenseRecord(status: .active, lastVerifiedAt: .distantPast, devices: [],
                                              maxDevices: LicensePolicy.maxDevices)
        guard force ? updated.status == .active : LicensePolicy.verifyDue(record: updated, now: now()) else { return }
        verifying = true
        defer { verifying = false }
        if force { notice = nil }
        let result: VerifyStatus
        do {
            result = try await client.verify(licenseKey: key, deviceId: deviceId)
        } catch {
            if force { notice = Self.notice(for: error) }
            print("umuo: 许可证验证失败（离线宽限内仍可用）：\(Self.reason(error))")
            return
        }
        // 等回应时用户换了密钥、解绑或重新激活了：旧结果不能盖掉新状态
        guard licenseKey == key, record == before else { return }
        switch result {
        case .active:
            updated.lastVerifiedAt = now()
            if force { notice = .done("prefs.license.verified") }
        case .revoked: updated.status = .revoked
        case .invalid: updated.status = .invalid
        case .notActivated: updated.status = .notActivated
        }
        // 写不进 Keychain 也以内存里的为准：失效必须当场生效，成功验证至少在本次运行里算数
        try? store.write(LicenseAccount.record, Self.encode(updated), interactive: false)
        record = updated
        refresh()
    }

    // MARK: - 小工具

    /// 用户操作引起的写入可能弹系统授权框，不能占着主线程等。
    private func save(_ items: [(account: String, value: String)]) async throws {
        let store = store
        try await Task.detached {
            for item in items { try store.write(item.account, item.value, interactive: true) }
        }.value
    }

    private func clearLicense() async throws {
        let store = store
        try await Task.detached {
            try store.delete(LicenseAccount.licenseKey)
            try store.delete(LicenseAccount.record)
        }.value
        licenseKey = nil
        record = nil
    }

    private static func encode(_ record: LicenseRecord) -> String {
        String(decoding: (try? JSONEncoder().encode(record)) ?? Data(), as: UTF8.self)
    }

    /// 只露末 4 位。
    nonisolated static func mask(_ key: String) -> String { "••••\(key.suffix(4))" }

    nonisolated static func reason(_ error: Error) -> String {
        (error as? URLError)?.localizedDescription ?? String(describing: error)
    }

    private static func notice(for error: Error) -> Notice {
        if let error = error as? any UserFacingError { return Notice(text: error.text) }
        return switch error as? LicenseAPIError {
        case .invalidLicense: .error("prefs.license.notFound")
        case .revoked: .error("prefs.license.errorRevoked")
        case .http(429): .error("prefs.license.rateLimited")
        default: Notice(text: UserText("prefs.license.errorNetwork", ["reason": reason(error)]))
        }
    }
}
