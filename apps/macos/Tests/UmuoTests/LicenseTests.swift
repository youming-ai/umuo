import AppKit
import Testing
import UmuoCore
@testable import Umuo

// 买断许可证与 7 天试用：内存 Keychain + 假网络 + 可拨的时钟 + 内存 UserDefaults，不碰真实 Keychain、不访问 umuo.app。

private let day: TimeInterval = 86400
private let key = "UMUO-ABCDE-FGHJK-MNPQR-STVWX"

/// 内存里的 Keychain。`failReads` / `failWrites` 模拟钥匙串锁着、签名变了要授权。
private final class MemoryStore: LicenseSecretStore, @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String: String] = [:]
    var failReads = false
    var failWrites = false
    private(set) var touched = 0
    /// 允许弹授权框的写入。
    private(set) var interactiveWrites: [String] = []

    struct Locked: Error {}

    subscript(account: String) -> String? {
        lock.withLock { items[account] }
    }

    func read(_ account: String) throws -> String? {
        try lock.withLock {
            touched += 1
            if failReads { throw Locked() }
            return items[account]
        }
    }

    /// 只有这一个条目写不进去。
    var failAccount: String?
    func write(_ account: String, _ value: String, interactive: Bool) throws {
        try lock.withLock {
            touched += 1
            if failWrites || failAccount == account { throw Locked() }
            if interactive { interactiveWrites.append(account) }
            items[account] = value
        }
    }

    func seed(_ account: String, _ value: String) { lock.withLock { items[account] = value } }
    func delete(_ account: String) throws { lock.withLock { items[account] = nil } }
}

/// 假的许可证服务：按路径排队回应，记下每次请求的正文。
private final class FakeTransport: LicenseTransport, @unchecked Sendable {
    struct Offline: Error {}

    private let lock = NSLock()
    private var queued: [String: [Result<(Int, String), Error>]] = [:]
    /// 验证请求回应之前等它（模拟等回应期间用户又做了别的）。
    var holdVerify: (@Sendable () async -> Void)?
    private(set) var requests: [(path: String, body: [String: String])] = []

    func reply(_ path: String, _ status: Int, _ body: String) {
        lock.withLock { queued[path, default: []].append(.success((status, body))) }
    }

    func fail(_ path: String) {
        lock.withLock { queued[path, default: []].append(.failure(Offline())) }
    }

    func count(_ path: String) -> Int { lock.withLock { requests.filter { $0.path == path }.count } }

    func post(_ path: String, json: Data) async throws -> (status: Int, body: Data) {
        let next: Result<(Int, String), Error> = try lock.withLock {
            let body = (try? JSONSerialization.jsonObject(with: json)) as? [String: String] ?? [:]
            requests.append((path, body))
            guard var list = queued[path], !list.isEmpty else { throw Offline() }
            let first = list.removeFirst()
            queued[path] = list
            return first
        }
        if path == verifyPath { await holdVerify?() }
        let (status, body) = try next.get()
        return (status, Data(body.utf8))
    }
}

/// 只在内存里的 UserDefaults：不往用户的偏好设置目录里留文件。
private final class MemoryDefaults: UserDefaults, @unchecked Sendable {
    private var values: [String: Any] = [:]
    override func set(_ value: Any?, forKey key: String) { values[key] = value }
    override func string(forKey key: String) -> String? { values[key] as? String }
}

/// 可拨的时钟。
private final class Clock: @unchecked Sendable {
    var now = Date(timeIntervalSince1970: 1_800_000_000)
    func advance(days: Double) { now = now.addingTimeInterval(days * day) }
}

private let activePath = "api/license/activate"
private let verifyPath = "api/license/verify"
private let deactivatePath = "api/license/deactivate"

private func devicesJSON(_ ids: [String]) -> String {
    ids.map { #"{"deviceId":"\#($0)","deviceName":"Mac \#($0)","activatedAt":"2026-10-01T00:00:00Z"}"# }
        .joined(separator: ",")
}

@MainActor
private struct Harness {
    let store = MemoryStore()
    let net = FakeTransport()
    let clock = Clock()

    let defaults: UserDefaults = MemoryDefaults()
    let disk = Disk()

    /// 默认配置目录里有没有文件。
    final class Disk { var hasFiles = false }

    /// `reinstalled`：重装或换了用户目录，UserDefaults 是空的，Keychain 还在。
    func manager(enforced: Bool = true, reinstalled: Bool = false) -> LicenseManager {
        let (clock, disk) = (clock, disk)
        return LicenseManager(enforced: enforced, store: store, client: LicenseClient(transport: net),
                              defaults: reinstalled ? MemoryDefaults() : defaults, priorData: { disk.hasFiles },
                              deviceName: { "测试机" }, copyText: { _ in nil }, now: { clock.now })
    }

    /// 启动过一次、打开过内核（之后磁盘上就有新版自己写的文件）。
    func launched(reinstalled: Bool = false) -> LicenseManager {
        let license = manager(reinstalled: reinstalled)
        license.bootstrap()
        disk.hasFiles = true
        return license
    }

    /// 已激活的管理器（激活一次成功）。
    func activated(devices: [String] = ["me"]) async -> LicenseManager {
        store.seed(LicenseAccount.deviceId, "me")
        let license = launched()
        net.reply(activePath, 200, #"{"status":"active","devices":[\#(devicesJSON(devices))],"maxDevices":3}"#)
        license.keyDraft = key
        await license.activate()
        return license
    }

    /// 试用到期、未激活。
    func expired() -> LicenseManager {
        let license = launched()
        clock.advance(days: 8)
        license.refresh()
        return license
    }
}

@Suite("许可证：老用户判定")
@MainActor
struct LicenseCohortTests {
    @Test(arguments: [
        // Keychain 标记、Keychain 试用、UserDefaults、旧文件 → 结论
        (true, false, nil, false, LicensePolicy.Cohort.legacy), // 老用户重装
        (true, true, "trial", false, .legacy),
        (false, true, nil, true, .trial), // 试用用户重装，但留着数据目录
        (false, true, "legacy", true, .trial),
        (false, false, "trial", true, .trial), // 首次 Keychain 没写进去，磁盘上已有新版写的文件
        (false, false, "legacy", false, .legacy),
        (false, false, nil, true, .legacy), // 从旧版更新上来
        (false, false, nil, false, .trial), // 全新安装
        (false, false, "看不懂", true, .legacy),
    ] as [(Bool, Bool, String?, Bool, LicensePolicy.Cohort)])
    func 判定顺序(mark: Bool, trial: Bool, saved: String?, files: Bool, expected: LicensePolicy.Cohort) {
        #expect(LicensePolicy.cohort(legacyMark: mark, trialStarted: trial, saved: saved, priorData: { files }) == expected)
    }

    @Test func 从旧版更新上来_永久免费且两处都记下_不写试用时间() {
        let h = Harness()
        h.disk.hasFiles = true
        let license = h.launched()
        #expect(license.state == .legacy)
        #expect(h.store[LicenseAccount.legacy] != nil)
        #expect(h.store[LicenseAccount.trialStartedAt] == nil)
        #expect(h.defaults.string(forKey: LicenseManager.cohortKey) == "legacy")
        h.clock.advance(days: 4000)
        license.refresh()
        #expect(license.isEntitled)
    }

    @Test func 老用户重装后仍是老用户() {
        let h = Harness()
        h.disk.hasFiles = true
        _ = h.launched()
        h.disk.hasFiles = false
        #expect(h.launched(reinstalled: true).state == .legacy)
    }

    @Test func 全新用户第二次启动不会因为新版自己写的文件变成老用户() {
        let h = Harness()
        #expect(h.launched().state == .trial(daysLeft: 7))
        #expect(h.launched().state == .trial(daysLeft: 7))
    }

    @Test func 全新用户首次Keychain写失败_下次启动仍是试用() {
        let h = Harness()
        h.store.failWrites = true
        #expect(h.launched().isEntitled)
        #expect(h.store[LicenseAccount.trialStartedAt] == nil)
        h.store.failWrites = false
        #expect(h.launched().state == .trial(daysLeft: 7))
        #expect(h.store[LicenseAccount.legacy] == nil)
        #expect(h.store[LicenseAccount.trialStartedAt] != nil)
    }

    @Test func 全新用户首次Keychain读失败_下次启动仍是试用() {
        let h = Harness()
        h.store.failReads = true
        #expect(h.launched().state == .unavailable)
        h.store.failReads = false
        #expect(h.launched().state == .trial(daysLeft: 7))
    }

    @Test func 老用户首次Keychain写失败_之后补写标记() {
        let h = Harness()
        h.disk.hasFiles = true
        h.store.failWrites = true
        #expect(h.launched().state == .legacy)
        h.store.failWrites = false
        #expect(h.launched().state == .legacy)
        #expect(h.store[LicenseAccount.legacy] != nil)
    }

    @Test func 重装不重置试用() {
        let h = Harness()
        _ = h.launched()
        h.clock.advance(days: 8)
        h.disk.hasFiles = false
        #expect(h.launched(reinstalled: true).state == .trialExpired)
        // 留着数据目录重装也一样
        #expect(h.launched(reinstalled: true).state == .trialExpired)
    }

    /// 旧版第一次打开内核就会建 `history.db`，没走完引导、没存过设置的人也算老用户。
    @Test func 旧文件_有历史库或设置文件其一即可() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("umuo-prior-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(!LicenseManager.hasPriorData(in: nil))
        #expect(!LicenseManager.hasPriorData(in: dir.path))
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        #expect(!LicenseManager.hasPriorData(in: dir.path))
        _ = try Engine.open(configDir: dir.path, host: ExternalURLTests.NoKeyHost())
        #expect(LicenseManager.hasPriorData(in: dir.path), "打开一次内核就留下证据：判定必须在这之前")
    }
}

@Suite("许可证：试用")
@MainActor
struct LicenseTrialTests {
    @Test func 首次启动写下试用开始时间_不弹授权框() {
        let h = Harness()
        let license = h.manager()
        license.bootstrap()
        #expect(h.store[LicenseAccount.trialStartedAt] == String(h.clock.now.timeIntervalSince1970))
        #expect(h.store[LicenseAccount.deviceId] == nil, "没激活就不生成设备 id")
        #expect(h.store.interactiveWrites.isEmpty)
        #expect(license.state == .trial(daysLeft: 7))
        #expect(license.isEntitled)
    }

    @Test func 重新启动不会重置试用() {
        let h = Harness()
        h.manager().bootstrap()
        h.clock.advance(days: 3.5)
        let again = h.manager()
        again.bootstrap()
        #expect(again.state == .trial(daysLeft: 4))
    }

    @Test func 剩余天数向上取整且到期后拦截() {
        let start = Date(timeIntervalSince1970: 0)
        #expect(LicensePolicy.trialDaysLeft(start: start, now: start.addingTimeInterval(1)) == 7)
        #expect(LicensePolicy.trialDaysLeft(start: start, now: start.addingTimeInterval(6 * day + 1)) == 1)
        #expect(LicensePolicy.trialDaysLeft(start: start, now: start.addingTimeInterval(7 * day)) == 0)
        // 时钟往回拨不会多出天数
        #expect(LicensePolicy.trialDaysLeft(start: start, now: start.addingTimeInterval(-30 * day)) == 7)

        let h = Harness()
        let license = h.manager()
        license.bootstrap()
        h.clock.advance(days: 7)
        license.refresh()
        #expect(license.state == .trialExpired)
        #expect(!license.isEntitled)
    }

    @Test func 钥匙串读不出来时不写入也不限制使用() {
        let h = Harness()
        h.store.failReads = true
        let license = h.manager()
        license.bootstrap()
        #expect(h.store[LicenseAccount.trialStartedAt] == nil)
        #expect(license.state == .unavailable)
        h.clock.advance(days: 30)
        license.refresh()
        #expect(license.isEntitled)
    }

    @Test func 自行编译与开发构建_不限制_不碰Keychain也不联网() async {
        let h = Harness()
        let license = h.manager(enforced: false)
        license.bootstrap()
        license.keyDraft = key
        await license.activate()
        await license.verifyIfDue(force: true)
        h.clock.advance(days: 100)
        license.refresh()
        #expect(license.state == .selfBuilt)
        #expect(license.isEntitled)
        #expect(h.store.touched == 0)
        #expect(h.net.requests.isEmpty)
        #expect(h.defaults.string(forKey: LicenseManager.cohortKey) == nil)
        // 测试进程、裸二进制与 --quick 包都没有 Info.plist 里的开关
        #expect(!LicenseManager.live().enforced)
    }

    @Test func 没有密钥就不联网() async {
        let h = Harness()
        let license = h.expired()
        await license.verifyIfDue()
        await license.verifyIfDue(force: true)
        #expect(h.net.requests.isEmpty)
    }
}

@Suite("许可证：激活与解绑")
@MainActor
struct LicenseActivationTests {
    @Test func 激活成功后存进Keychain并清空草稿() async {
        let h = Harness()
        let license = await h.activated(devices: ["me", "other"])
        #expect(license.state == .active(lastVerifiedAt: h.clock.now))
        #expect(license.isEntitled)
        #expect(license.notice == .done("prefs.license.activated"))
        #expect(license.keyDraft.isEmpty)
        #expect(license.maskedKey == "••••TVWX")
        #expect(license.devices.map(\.deviceId) == ["me", "other"])
        #expect(license.devices.first?.activatedAt != nil)
        #expect(h.store[LicenseAccount.licenseKey] == key)
        // 与模型 API Key 分开：只用许可证自己的几个 account
        #expect(h.net.requests.first?.body == ["licenseKey": key, "deviceId": "me", "deviceName": "测试机"])
    }

    @Test func 试用到期后激活即恢复可用() async {
        let h = Harness()
        let license = h.manager()
        license.bootstrap()
        h.clock.advance(days: 10)
        license.refresh()
        #expect(!license.isEntitled)
        h.net.reply(activePath, 200, #"{"status":"active","devices":[],"maxDevices":3}"#)
        license.keyDraft = "  \(key.lowercased())\n"
        await license.activate()
        #expect(license.isEntitled)
        #expect(h.store[LicenseAccount.licenseKey] == key)
        #expect(UUID(uuidString: h.store[LicenseAccount.deviceId] ?? "") != nil)
    }

    @Test func 密钥无效时不存密钥() async {
        let h = Harness()
        let license = h.manager()
        license.bootstrap()
        h.net.reply(activePath, 404, #"{"error":"invalid_license"}"#)
        license.keyDraft = key
        await license.activate()
        #expect(license.notice == .error("prefs.license.notFound"))
        #expect(h.store[LicenseAccount.licenseKey] == nil)
        #expect(license.state == .trial(daysLeft: 7))
        #expect(license.keyDraft == key)
    }

    @Test func 已撤销的许可证不能激活() async {
        let h = Harness()
        let license = h.manager()
        license.bootstrap()
        h.net.reply(activePath, 403, #"{"error":"revoked"}"#)
        license.keyDraft = key
        await license.activate()
        #expect(license.notice == .error("prefs.license.errorRevoked"))
        #expect(!license.hasLicense)
    }

    @Test func 网络失败时说明原因() async {
        let h = Harness()
        let license = h.manager()
        license.bootstrap()
        h.net.fail(activePath)
        license.keyDraft = key
        await license.activate()
        #expect(license.notice?.text.key == "prefs.license.errorNetwork")
        h.net.reply(activePath, 429, #"{"error":"rate_limited"}"#)
        await license.activate()
        #expect(license.notice == .error("prefs.license.rateLimited"))
        #expect(!license.hasLicense)
    }

    @Test func 密钥格式不对不发请求() async {
        let h = Harness()
        let license = h.launched()
        license.keyDraft = "umuo-123"
        await license.activate()
        #expect(license.notice == .error("prefs.license.malformed"))
        #expect(h.net.requests.isEmpty)
    }

    /// 设备 id 存不下来就激活的话，每次启动换一个 id，会把名额占满。
    @Test func 设备id存不进Keychain就不激活() async {
        let h = Harness()
        let license = h.launched()
        h.store.failWrites = true
        license.keyDraft = key
        await license.activate()
        #expect(h.net.requests.isEmpty)
        #expect(license.notice?.isError == true)
    }

    @Test func 复制密钥只交给剪贴板_提示里没有明文() async {
        nonisolated(unsafe) var copied: String?
        let h = Harness()
        h.store.seed(LicenseAccount.licenseKey, key)
        let license = LicenseManager(store: h.store, client: LicenseClient(transport: h.net), defaults: h.defaults,
                                     priorData: { false }, copyText: { copied = $0; return nil })
        license.bootstrap()
        await license.copyKey()
        #expect(copied == key)
        #expect(license.notice == .done("prefs.license.copied"))
    }

    @Test func 设备满了列出设备_解绑一台后自动重试() async {
        let h = Harness()
        h.store.seed(LicenseAccount.deviceId, "me")
        let license = h.manager()
        license.bootstrap()
        h.net.reply(activePath, 409, #"{"error":"device_limit","devices":[\#(devicesJSON(["a", "b", "c"]))],"maxDevices":3}"#)
        license.keyDraft = key
        await license.activate()
        #expect(license.notice?.text == UserText("prefs.license.deviceLimit", ["max": "3"]))
        #expect(license.pending?.devices.map(\.deviceId) == ["a", "b", "c"])
        #expect(h.store[LicenseAccount.licenseKey] == nil)

        h.net.reply(deactivatePath, 200, #"{"devices":[\#(devicesJSON(["a", "c"]))]}"#)
        h.net.reply(activePath, 200, #"{"status":"active","devices":[\#(devicesJSON(["a", "c", "me"]))],"maxDevices":3}"#)
        await license.deactivate("b")
        #expect(h.net.requests.last(where: { $0.path == deactivatePath })?.body == ["licenseKey": key, "deviceId": "b"])
        #expect(h.net.count(activePath) == 2)
        #expect(license.pending == nil)
        #expect(license.isEntitled)
        #expect(license.devices.map(\.deviceId) == ["a", "c", "me"])
    }

    @Test func 解绑后自动激活没成功_退回密钥输入可以重试() async {
        let h = Harness()
        let license = h.expired()
        h.net.reply(activePath, 409, #"{"error":"device_limit","devices":[\#(devicesJSON(["a", "b", "c"]))],"maxDevices":3}"#)
        license.keyDraft = key
        await license.activate()
        h.net.reply(deactivatePath, 200, #"{"devices":[\#(devicesJSON(["a", "c"]))]}"#)
        h.net.reply(activePath, 500, "")
        await license.deactivate("b")
        #expect(license.pending == nil)
        #expect(license.keyDraft == key)
        #expect(license.notice != nil)
        #expect(!license.isEntitled)
    }

    @Test func 没有设备登记的旧服务端不算激活成功() async {
        let h = Harness()
        let license = h.expired()
        h.net.reply(activePath, 200, #"{"status":"active"}"#)
        license.keyDraft = key
        await license.activate()
        #expect(!license.isEntitled)
        #expect(h.store[LicenseAccount.licenseKey] == nil)
    }

    @Test func 换新密钥时记录没写进去_下次启动自动验证恢复() async {
        let h = Harness()
        let license = await h.activated()
        h.clock.advance(days: 8)
        h.net.reply(verifyPath, 200, #"{"status":"revoked"}"#)
        await license.verifyIfDue()
        #expect(!license.isEntitled)
        h.store.failAccount = LicenseAccount.record
        h.net.reply(activePath, 200, #"{"status":"active","devices":[\#(devicesJSON(["me"]))],"maxDevices":3}"#)
        license.keyDraft = key
        await license.activate()
        #expect(h.store[LicenseAccount.record] == nil)
        h.store.failAccount = nil
        let again = h.launched()
        h.net.reply(verifyPath, 200, #"{"status":"active"}"#)
        await again.verifyIfDue()
        #expect(again.isEntitled)
    }

    @Test func 解绑别的Mac只更新设备列表() async {
        let h = Harness()
        let license = await h.activated(devices: ["me", "old"])
        h.net.reply(deactivatePath, 200, #"{"devices":[\#(devicesJSON(["me"]))]}"#)
        await license.deactivate("old")
        #expect(license.devices.map(\.deviceId) == ["me"])
        #expect(license.hasLicense)
        // 重启后读出同一份设备列表
        let again = h.manager()
        again.bootstrap()
        #expect(again.devices.map(\.deviceId) == ["me"])
    }

    @Test func 解绑本机后清掉本机的许可证() async {
        let h = Harness()
        let license = await h.activated()
        h.clock.advance(days: 8)
        h.net.reply(deactivatePath, 200, #"{"devices":[]}"#)
        await license.deactivate("me")
        #expect(license.notice == .done("prefs.license.deactivated"))
        #expect(!license.hasLicense)
        #expect(h.store[LicenseAccount.licenseKey] == nil)
        #expect(h.store[LicenseAccount.record] == nil)
        // 试用早就过了：回到到期状态
        #expect(license.state == .trialExpired)
    }
}

@Suite("许可证：后台验证与离线宽限")
@MainActor
struct LicenseVerifyTests {
    @Test func 未满24小时不验证_满了才验证并更新时间() async {
        let h = Harness()
        let license = await h.activated()
        h.clock.advance(days: 0.5)
        await license.verifyIfDue()
        #expect(h.net.count(verifyPath) == 0)

        h.clock.advance(days: 0.6)
        h.net.reply(verifyPath, 200, #"{"status":"active"}"#)
        await license.verifyIfDue()
        #expect(h.net.requests.last?.body == ["licenseKey": key, "deviceId": "me"])
        #expect(license.state == .active(lastVerifiedAt: h.clock.now))
        // 写回 Keychain：重启后宽限从这次算起
        let again = h.manager()
        again.bootstrap()
        #expect(again.record?.lastVerifiedAt == h.clock.now)
    }

    @Test func 离线宽限内仍有效_超出后需要联网验证() async {
        let h = Harness()
        let license = await h.activated()
        let activatedAt = h.clock.now
        h.clock.advance(days: 13)
        h.net.fail(verifyPath)
        await license.verifyIfDue()
        license.refresh()
        #expect(license.state == .active(lastVerifiedAt: activatedAt))
        #expect(license.isEntitled)

        h.clock.advance(days: 1.5)
        h.net.fail(verifyPath)
        await license.verifyIfDue()
        license.refresh()
        #expect(license.state == .needsVerification(lastVerifiedAt: activatedAt))
        #expect(!license.isEntitled)

        // 联网后验证成功即恢复
        h.net.reply(verifyPath, 200, #"{"status":"active"}"#)
        await license.verifyIfDue(force: true)
        #expect(license.isEntitled)
        #expect(license.notice == .done("prefs.license.verified"))
    }

    @Test(arguments: [("revoked", LicenseRecord.Status.revoked), ("invalid", .invalid), ("not_activated", .notActivated)])
    func 服务端说失效就立即失效(raw: String, status: LicenseRecord.Status) async {
        let h = Harness()
        let license = await h.activated()
        h.clock.advance(days: 9)
        h.net.reply(verifyPath, 200, #"{"status":"\#(raw)"}"#)
        await license.verifyIfDue()
        #expect(license.state == .invalid(status))
        #expect(!license.isEntitled)
        // 失效状态写回 Keychain，重启后仍失效，也不再后台验证
        let again = h.manager()
        again.bootstrap()
        #expect(again.state == .invalid(status))
        h.clock.advance(days: 2)
        await again.verifyIfDue()
        #expect(h.net.count(verifyPath) == 1)
    }

    @Test func 请求错误限流与服务不可用不判为失效() async {
        let h = Harness()
        let license = await h.activated()
        for code in [400, 429, 503] {
            h.clock.advance(days: 2)
            h.net.reply(verifyPath, code, #"{"ok":false,"error":"x"}"#)
            await license.verifyIfDue()
            license.refresh()
            if case .active = license.state {} else { Issue.record("\(code) 不该让许可证失效：\(license.state)") }
        }
        #expect(h.net.count(verifyPath) == 3)
    }

    @Test func 已付费用户读不出Keychain时不受限_恢复后照常() async {
        let h = Harness()
        _ = await h.activated()
        h.clock.advance(days: 10)
        h.store.failReads = true
        let again = h.manager()
        again.bootstrap()
        #expect(again.isEntitled)
        h.store.failReads = false
        again.bootstrap()
        if case .active = again.state {} else { Issue.record("应恢复为已激活：\(again.state)") }
    }

    /// 等验证回应时用户重新激活过：迟到的「已失效」不能盖掉新状态。
    @Test func 迟到的验证结果不盖掉新状态() async {
        let h = Harness()
        let license = await h.activated()
        h.clock.advance(days: 2)
        h.net.reply(verifyPath, 200, #"{"status":"not_activated"}"#)
        let (waiting, arrived) = AsyncStream.makeStream(of: Void.self)
        let (release, released) = AsyncStream.makeStream(of: Void.self)
        h.net.holdVerify = { arrived.finish(); for await _ in release {} }
        let verify = Task { await license.verifyIfDue() }
        for await _ in waiting {}
        h.net.reply(activePath, 200, #"{"status":"active","devices":[],"maxDevices":3}"#)
        await license.reactivate()
        released.finish()
        await verify.value
        #expect(license.state == .active(lastVerifiedAt: h.clock.now))
    }

    @Test func 时钟曾经拨快过_立即再验证一次() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let record = LicenseRecord(status: .active, lastVerifiedAt: now.addingTimeInterval(30 * day), devices: [], maxDevices: 3)
        #expect(LicensePolicy.verifyDue(record: record, now: now))
    }

    @Test func 有密钥但记录丢了时验证一次补回记录() async {
        let h = Harness()
        h.store.seed(LicenseAccount.deviceId, "me")
        h.store.seed(LicenseAccount.licenseKey, key)
        let license = h.manager()
        license.bootstrap()
        if case .needsVerification = license.state {} else { Issue.record("应需要验证：\(license.state)") }
        h.net.reply(verifyPath, 200, #"{"status":"active"}"#)
        await license.verifyIfDue()
        #expect(h.net.count(verifyPath) == 1)
        #expect(license.state == .active(lastVerifiedAt: h.clock.now))
        #expect(h.store[LicenseAccount.record] != nil)
    }

    @Test func 试用期内许可证失效仍可用到试用结束() {
        let start = Date(timeIntervalSince1970: 0)
        let record = LicenseRecord(status: .revoked, lastVerifiedAt: start, devices: [], maxDevices: 3)
        let early = LicensePolicy.evaluate(trialStart: start, hasLicense: true, record: record, now: start.addingTimeInterval(day))
        #expect(early == LicenseSnapshot(state: .invalid(.revoked), entitled: true))
        let late = LicensePolicy.evaluate(trialStart: start, hasLicense: true, record: record, now: start.addingTimeInterval(8 * day))
        #expect(!late.entitled)
    }

    @Test func 移除失效的许可证() async {
        let h = Harness()
        let license = await h.activated()
        h.clock.advance(days: 9)
        h.net.reply(verifyPath, 200, #"{"status":"revoked"}"#)
        await license.verifyIfDue()
        await license.removeLicense()
        #expect(!license.hasLicense)
        #expect(license.state == .trialExpired)
    }
}

@Suite("许可证：门控")
@MainActor
struct LicenseGateTests {
    /// 装上浮窗与撰写窗的应用，不开窗口。`shown` 记下浮窗为说明原因弹出了几次。
    @MainActor
    private final class Rig {
        let app: AppModel
        let panel: PanelController
        let compose: ComposeController
        var shown = 0

        init(_ license: LicenseManager) {
            app = AppModel(arguments: [], bundleIdentifier: nil, license: license)
            panel = PanelController(app: app)
            compose = ComposeController(app: app)
            app.panel = panel
            app.compose = compose
            panel.showBlocked = { [unowned self] in shown += 1 }
        }
    }

    private let request = TranslateRequest(text: "hi", mode: .selection, targetOverride: nil, sourceOverride: nil,
                                           focusSource: nil)

    /// 每条会开始新翻译的入口。放行时会取词、框选、开窗口，所以只在到期时跑。
    @Test func 到期时每条入口都被拦下并说明原因() {
        let entries: [(String, (Rig) -> Void)] = HotkeyAction.allCases.map { action in
            ("快捷键与菜单栏 \(action)", { $0.app.perform(action) })
        } + [
            ("PopClip 链接（冷启动，内核打开后重放）", {
                $0.app.handle(.translate("hi"))
                $0.app.opened(nil, settingsJson: nil)
            }),
            ("PopClip 链接", { $0.panel.translateExternal("hi") }),
            ("浮窗打开撰写窗与历史里再次编辑", { $0.app.openCompose(ComposePrefill(text: "hi", translation: "", sourceOwner: nil)) }),
            ("浮窗里重试、切语言、改原文、OCR 重译", { [request] in $0.panel.translate(request) }),
        ]
        _ = NSApplication.shared
        for (name, run) in entries {
            let rig = Rig(Harness().expired())
            run(rig)
            #expect(rig.panel.session.licenseBlock?.message == rig.app.t("license.blocked.trialExpired"), "\(name)")
            #expect(rig.shown == 1, "\(name)")
            #expect(rig.panel.session.pendingStart == nil, "\(name)")
        }
    }

    @Test func 到期时首次引导的试译抛出原因() {
        let rig = Rig(Harness().expired())
        defer { withExtendedLifetime(rig) {} }
        #expect(throws: EngineError.Failed(message: rig.app.t("license.blocked.trialExpired"))) {
            try rig.panel.translateText("hi", empty: "") { _ in }
        }
    }

    /// 撰写窗已经开着时每次发送都经 `ComposeSession.send` 问这一句（要走协议，不能落到默认实现）。
    @Test func 撰写窗接在同一个门控上() {
        for (license, blocked) in [(Harness().expired(), true), (Harness().launched(), false)] {
            let rig = Rig(license)
            defer { withExtendedLifetime(rig) {} }
            #expect(((rig.compose as ComposeBackend).licenseBlock() != nil) == blocked)
        }
    }

    @Test func 到期时正在进行的翻译与译文不受影响() {
        let h = Harness()
        let rig = Rig(h.launched())
        let route = Route(surface: "panel", requestId: 1)
        rig.panel.session.apply(route: route, event: .start(text: "hi", provider: "OpenAI", model: "m", targetLang: "zh-CN",
                                                            wordMode: false, mode: "selection"))
        h.clock.advance(days: 8)
        rig.panel.translate(request)
        #expect(rig.panel.session.licenseBlock != nil)
        #expect(rig.panel.session.inFlight)
        rig.panel.session.apply(route: route, event: .delta(text: "你好"))
        rig.panel.session.apply(route: route, event: .done(warning: nil, model: "m", inputTokens: 1, outputTokens: 1,
                                                           estimated: false, firstTokenMs: nil, totalMs: 1, replaced: false))
        #expect(rig.panel.session.state.translation == "你好")
    }

    @Test func 试用_已激活_老用户_自行编译都放行() async {
        let legacy = Harness()
        legacy.disk.hasFiles = true
        for license in [Harness().launched(), await Harness().activated(), legacy.launched(), Harness().manager(enforced: false)] {
            let rig = Rig(license)
            #expect(rig.app.licenseBlock() == nil)
            #expect(!rig.panel.blockedByLicense())
            #expect(rig.shown == 0)
        }
    }

    @Test func 激活后再试_提示随之清掉() async {
        let h = Harness()
        let license = h.expired()
        let rig = Rig(license)
        #expect(rig.panel.blockedByLicense())
        h.net.reply(activePath, 200, #"{"status":"active","devices":[],"maxDevices":3}"#)
        license.keyDraft = key
        await license.activate()
        // 激活当场清掉，不用等下一次触发
        #expect(!rig.panel.blockedByLicense())
        #expect(rig.panel.session.licenseBlock == nil)
    }

    @Test func 各种失效各有说明() async {
        let h = Harness()
        let license = await h.activated()
        let rig = Rig(license)
        h.clock.advance(days: 20)
        #expect(rig.app.licenseBlock()?.message == rig.app.t("license.blocked.needsVerify"))
        h.net.reply(verifyPath, 200, #"{"status":"revoked"}"#)
        await license.verifyIfDue()
        #expect(rig.app.licenseBlock()?.message == rig.app.t("license.blocked.invalid"))
    }
}

@Suite("许可证：API 解码")
struct LicenseAPITests {
    @Test func 激活时间认得ISO与Unix秒() throws {
        let json = #"[{"deviceId":"a","deviceName":"A","activatedAt":"2026-10-01T00:00:00.123Z"},{"deviceId":"b","deviceName":"B","activatedAt":1790000000},{"deviceId":"c","deviceName":"C"}]"#
        let devices = try JSONDecoder().decode([LicenseDevice].self, from: Data(json.utf8))
        #expect(devices[0].activatedAt != nil)
        #expect(devices[1].activatedAt == Date(timeIntervalSince1970: 1_790_000_000))
        #expect(devices[2].activatedAt == nil)
    }

    @Test func 契约外的状态码当作网络失败() async {
        let net = FakeTransport()
        net.reply(verifyPath, 502, "bad gateway")
        let client = LicenseClient(transport: net)
        await #expect(throws: LicenseAPIError.http(502)) { try await client.verify(licenseKey: "k", deviceId: "d") }
    }

    @Test func 规范化与Worker同一规则() {
        #expect(LicenseClient.normalize(" umuo-00000-zzzzz-abcde-12345 ") == "UMUO-00000-ZZZZZ-ABCDE-12345")
        // Crockford Base32 不含 I L O U
        #expect(LicenseClient.normalize("UMUO-IIIII-00000-00000-00000") == nil)
        #expect(LicenseClient.normalize("UMUO-00000-00000-00000") == nil)
        #expect(LicenseClient.normalize("XUMUO-00000-00000-00000-00000") == nil)
    }

    @Test func 掩码只露末4位() {
        #expect(LicenseManager.mask("UMUO-1234-ABCD") == "••••ABCD")
    }
}
