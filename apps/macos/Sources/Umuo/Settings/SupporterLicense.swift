import Foundation

/// 支持者许可（PRD §5.12）：可选的 US$9 买断，**不锁任何功能**，激活后设置里只显示致谢。
///
/// 只在用户点「激活」时请求一次官网 Worker（`POST /api/license/activate`），不登记设备、不定期校验；
/// 没输入过密钥的用户不发任何请求。密钥只存 Keychain（与 API Key 同一 service，account 固定），
/// 不进设置、日志与历史。退款吊销只挡之后的新激活，已激活的这台不回收——反正什么也不锁。
enum SupporterLicense {
    /// Keychain account：带 `umuo.` 前缀，不会与供应商 id（API Key 的 account）重名。
    static let account = "umuo.supporter-license"
    static let activateURL = URL(string: "https://umuo.app/api/license/activate")!
    /// 购买按钮只在定价页，官网首页没有。
    static let purchaseURL = "https://umuo.app/pricing"

    enum Failure: UserFacingError, Equatable {
        case malformed, invalid, revoked, rateLimited, unreachable

        var text: UserText {
            switch self {
            case .malformed: UserText("prefs.supporter.malformed")
            case .invalid: UserText("prefs.supporter.invalid")
            case .revoked: UserText("prefs.supporter.revoked")
            case .rateLimited: UserText("prefs.supporter.rateLimited")
            case .unreachable: UserText("prefs.supporter.unreachable")
            }
        }
    }

    /// 与 Worker 的 `normalizeLicenseKey` 同一规则：去空白、转大写，`UMUO-` 加四组 Crockford Base32。
    static func normalize(_ raw: String) -> String? {
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return key.wholeMatch(of: /UMUO(-[0-9A-HJKMNP-TV-Z]{5}){4}/) != nil ? key : nil
    }

    /// Worker 的回应 → 结果。只有 200 且 `status == "active"` 算激活成功。
    static func outcome(status: Int, body: Data) -> Failure? {
        switch status {
        case 200:
            let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any]
            return json?["status"] as? String == "active" ? nil : .unreachable
        case 400, 404: return .invalid
        case 403: return .revoked
        case 429: return .rateLimited
        default: return .unreachable
        }
    }

    typealias Send = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    /// 向 Worker 确认密钥有效；成功不返回值，失败抛 `Failure`。走系统代理（URLSession 默认）。
    static func activate(_ key: String, send: Send = { try await URLSession.shared.data(for: $0) }) async throws(Failure) {
        var request = URLRequest(url: activateURL, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["licenseKey": key])
        let data: Data, response: URLResponse
        do { (data, response) = try await send(request) } catch { throw .unreachable }
        if let failure = outcome(status: (response as? HTTPURLResponse)?.statusCode ?? 0, body: data) { throw failure }
    }
}
