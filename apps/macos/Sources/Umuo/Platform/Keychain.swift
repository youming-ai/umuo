import Foundation
import Security

/// API Key 的 Keychain 读写：service 是 Bundle ID（`app.umuo.desktop`），account = 供应商 id。
///
/// **必须读到已发布版本（v0.2.x）写的同一个条目**：它们都存在旧的文件 Keychain（用户的默认 Keychain）。这里用
/// `SecItem*` 查 `kSecClassGenericPassword`，**不设 `kSecUseDataProtectionKeychain`**：设了就只查
/// Data Protection Keychain，已安装用户的 Key 全部「消失」。也不设访问组，理由相同。
/// 自签名 / ad-hoc 包没有 Team ID，也拿不到 Data Protection Keychain 需要的权利；
/// 换 Developer ID 时如何迁移见 `docs/release/RELEASE.md`「升级后的 Keychain 访问」。
///
/// 写入与删除由设置窗（`EngineSettingsBackend`）在后台调；`SwiftHost.apiKey` 只读，且**不弹框**（见 `read`）。
/// Key 不进日志：错误信息里只有状态码与系统的描述，没有 Key 本身。
struct Keychain {
    enum Failure: UserFacingError {
        enum Operation { case read, write, delete }

        case status(OSStatus, Operation)
        case notUtf8

        var text: UserText {
            switch self {
            case let .status(code, operation):
                let key = switch operation {
                case .read: "keychain.readFailed"
                case .write: "keychain.writeFailed"
                case .delete: "keychain.deleteFailed"
                }
                return UserText(key, ["code": String(code), "reason": Keychain.message(code)])
            case .notUtf8: return UserText("keychain.notUtf8")
            }
        }

        /// 系统要用户操作才肯给（默认 Keychain 锁着要解锁、条目的 ACL 不信任本程序要授权），
        /// 而 `read` 不许弹框，于是拿到这两个状态。无界面的 CI 也是这样；selftest 据此跳过而不是失败。
        var interactionNotAllowed: Bool {
            if case let .status(code, _) = self { code == errSecInteractionNotAllowed || code == errSecAuthFailed } else { false }
        }
    }

    let service: String

    /// 默认调用系统 Security.framework，测试用替身隔离真实 Keychain。
    struct Calls: Sendable {
        var copyMatching: @Sendable (CFDictionary, UnsafeMutablePointer<CFTypeRef?>) -> OSStatus = {
            SecItemCopyMatching($0, $1)
        }
        var add: @Sendable (CFDictionary) -> OSStatus = { SecItemAdd($0, nil) }
        var update: @Sendable (CFDictionary, CFDictionary) -> OSStatus = { SecItemUpdate($0, $1) }
        var delete: @Sendable (CFDictionary) -> OSStatus = { SecItemDelete($0) }
    }

    var calls = Calls()

    private func query(_ account: String) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: account]
    }

    /// 读一条。「没存过」是正常状态（首次启动就是这样），返回 nil 而不是报错——与 Rust 的 `NoEntry → None` 一致。
    ///
    /// **不弹框**：它在 tokio 工作线程上被同步调用（`HostBridge` 约定不许等用户操作）。已有条目的
    /// 默认 ACL 只信任写它的那个程序，签名对不上的构建（未签名 / ad-hoc 的 `swift build`、别的签名者）
    /// 去读会弹「想要使用机密信息」，默认 Keychain 锁着会弹解锁框，都会把这次请求卡到用户点完为止。
    /// 所以读的期间关掉 Keychain 的用户交互，要交互时直接返回 `errSecInteractionNotAllowed` /
    /// `errSecAuthFailed`（`Failure.interactionNotAllowed`），由设置页提供独立的授权入口。
    func read(account: String) throws(Failure) -> String? {
        try read(account: account, interactive: false)
    }

    /// 只有用户在设置页明确请求授权时才调用。授权由系统处理，Key 留在原条目里。
    func authorize(account: String) throws(Failure) {
        _ = try read(account: account, interactive: true)
    }

    private func read(account: String, interactive: Bool) throws(Failure) -> String? {
        var item: CFTypeRef?
        var q = query(account)
        q[kSecReturnData] = true
        q[kSecMatchLimit] = kSecMatchLimitOne
        let status = Self.access.run(interactive: interactive) {
            if interactive { return calls.copyMatching(q as CFDictionary, &item) }
            return Self.withoutUserInteraction { calls.copyMatching(q as CFDictionary, &item) }
        }
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw .status(status, .read) }
        guard let data = item as? Data, let text = String(data: data, encoding: .utf8) else { throw .notUtf8 }
        return text
    }

    /// 保存时重建旧条目，让 Keychain 记录当前构建的访问分区。原地更新只替换值，保留旧分区。
    /// 删除失败时回退到原地更新。删掉之后重建失败（钥匙串被锁、用户拒绝）时，把删前静默读到的旧值写回，
    /// 不让用户丢掉已保存的 Key；读不到旧值（当前构建还没获授权）就没有可写回的。操作可能弹框，需在后台调用；
    /// `interactive: false` 时不弹框，要用户操作就直接失败（启动时与后台写许可证记录）。
    func write(account: String, secret: String, interactive: Bool = true) throws(Failure) {
        let data = Data(secret.utf8)
        var add = query(account)
        add[kSecValueData] = data
        let save = {
            let first = calls.add(add as CFDictionary)
            guard first == errSecDuplicateItem else { return first }
            var previous: CFTypeRef?
            var lookup = query(account)
            lookup[kSecReturnData] = true
            lookup[kSecMatchLimit] = kSecMatchLimitOne
            let readOld = Self.withoutUserInteraction { calls.copyMatching(lookup as CFDictionary, &previous) }
            let old = readOld == errSecSuccess ? previous as? Data : nil
            guard calls.delete(query(account) as CFDictionary) == errSecSuccess else {
                return calls.update(query(account) as CFDictionary, [kSecValueData: data] as CFDictionary)
            }
            let recreated = calls.add(add as CFDictionary)
            if recreated != errSecSuccess, let old {
                var restore = query(account)
                restore[kSecValueData] = old
                _ = calls.add(restore as CFDictionary)
            }
            return recreated
        }
        let status = Self.access.run(interactive: interactive) { interactive ? save() : Self.withoutUserInteraction(save) }
        guard status == errSecSuccess else { throw .status(status, .write) }
    }

    /// 删一条。删一个本来就不存在的条目算成功，否则「清空全部 Key」会中途报错（与 Rust 一致）。
    /// 锁与线程的要求同 `write`。
    func delete(account: String) throws(Failure) {
        let status = Self.access.run(interactive: true) { calls.delete(query(account) as CFDictionary) }
        guard status == errSecSuccess || status == errSecItemNotFound else { throw .status(status, .delete) }
    }

    /// 交互开关是进程级的，因此所有 SecItem 调用串行。宿主静默读遇到设置里的交互操作时立即返回，
    /// 避免 Rust 工作线程间接等用户关闭授权对话框。
    private static let access = AccessGate()

    private final class AccessGate: @unchecked Sendable {
        private let condition = NSCondition()
        private var activeInteraction: Bool?

        func run(interactive: Bool, _ body: () -> OSStatus) -> OSStatus {
            condition.lock()
            while let activeInteraction {
                if activeInteraction && !interactive {
                    condition.unlock()
                    return errSecInteractionNotAllowed
                }
                condition.wait()
            }
            activeInteraction = interactive
            condition.unlock()
            defer {
                condition.lock()
                activeInteraction = nil
                condition.broadcast()
                condition.unlock()
            }
            return body()
        }
    }

    /// 旧文件 Keychain 的 ACL 授权不受 kSecUseAuthenticationUI 或 LAContext 控制。
    private static func withoutUserInteraction(_ body: () -> OSStatus) -> OSStatus {
        var previous: DarwinBoolean = true
        let got = SecKeychainGetUserInteractionAllowed(&previous)
        SecKeychainSetUserInteractionAllowed(false)
        defer { SecKeychainSetUserInteractionAllowed(got == errSecSuccess ? previous.boolValue : true) }
        return body()
    }

    static func message(_ status: OSStatus) -> String {
        (SecCopyErrorMessageString(status, nil) as String?) ?? "OSStatus \(status)"
    }
}
