import AppKit
import UmuoCore

/// 升级后主动请用户授权一次读取已保存的 Key。
///
/// 自签名包没有 Team ID，文件 Keychain 的访问分区记的是构建的 cdhash，每次升级都会对不上
/// （`docs/release/RELEASE.md`「升级后的 Keychain 访问」）。流水线只能静默读，读不到就报错；
/// 与其让用户在翻译时撞上「凭据存储不可用」、以为 Key 失效而重填，不如启动后先问一次。
/// 每个版本最多问一次，「稍后」之后仍可在设置 → 引擎里点「授权读取」。
extension AppModel {
    nonisolated static let reauthPromptedKey = "keychainReauthPromptedVersion"

    /// 要不要问：当前供应商的 Key 读取被系统要求授权，且这个版本还没问过。
    nonisolated static func shouldPromptReauth(needsAuthorization: Bool, promptedVersion: String?,
                                               currentVersion: String) -> Bool
    {
        needsAuthorization && promptedVersion != currentVersion
    }

    /// Engine 打开后调用。读 Keychain 在后台做；开发构建（Bundle ID 不同）签名必然对不上，不问。
    func checkKeychainAccess(settingsJson: String?) {
        guard Bundle.main.bundleIdentifier == bundleId(),
              let providerId = settingsJson.flatMap(JSONValue.object(json:))?["providerId"]?.stringValue,
              !providerId.isEmpty else { return }
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        let defaults = UserDefaults.standard
        guard defaults.string(forKey: Self.reauthPromptedKey) != version else { return }
        let keychain = Keychain(service: bundleId())
        Task.detached {
            let needsAuthorization: Bool
            do throws(Keychain.Failure) {
                _ = try keychain.read(account: providerId)
                needsAuthorization = false
            } catch {
                needsAuthorization = error.interactionNotAllowed
            }
            guard Self.shouldPromptReauth(needsAuthorization: needsAuthorization,
                                          promptedVersion: defaults.string(forKey: Self.reauthPromptedKey),
                                          currentVersion: version) else { return }
            await self.promptReauth(keychain: keychain, providerId: providerId, version: version)
        }
    }

    private func promptReauth(keychain: Keychain, providerId: String, version: String) async {
        // 和首次引导一样错开一点，别在菜单栏图标还没出来时就弹窗
        try? await Task.sleep(for: .milliseconds(600))
        UserDefaults.standard.set(version, forKey: Self.reauthPromptedKey)
        let alert = NSAlert()
        alert.messageText = t("keychain.reauthTitle")
        alert.informativeText = t("keychain.reauthMessage")
        alert.addButton(withTitle: t("prefs.engine.keyAuthorize"))
        alert.addButton(withTitle: t("keychain.reauthLater"))
        // 菜单栏应用不在前台，不激活的话对话框会躲在别的窗口后面
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        // 授权后再静默读一次：选了「允许」（只这一次）而不是「始终允许」时，之后的静默读取仍会失败
        let failed = await Task.detached { () -> Bool in
            do {
                try keychain.authorize(account: providerId)
                _ = try keychain.read(account: providerId)
                return false
            } catch { return true }
        }.value
        // 系统授权没成（取消或输错密码）：带到设置 → 引擎，那里能再授权或重新保存
        if failed { openSettings() }
    }
}
