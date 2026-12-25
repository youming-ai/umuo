import AppKit
import SwiftUI

/// 被授权门控拦下时要显示的东西：原因，以及购买与输入密钥两个去处。
/// 浮窗、撰写窗与语音浮层都显示在自己的界面里，不弹模态框。
struct LicenseBlock {
    let message: String
    let purchase: @MainActor () -> Void
    let enterKey: @MainActor () -> Void
}

extension AppModel {
    /// 授权门控：nil = 可以用。每个会**开始**新的翻译、截图翻译或录音的入口都先问它；已经开始的不受影响。
    func licenseBlock() -> LicenseBlock? {
        license.refresh()
        guard !license.isEntitled else { return nil }
        let key: String
        switch license.state {
        case .needsVerification:
            key = "license.blocked.needsVerify"
            // 多半是刚开机还没连上网：顺手再验证一次，不让用户等下一轮后台验证
            Task { await license.verifyIfDue() }
        case .invalid: key = "license.blocked.invalid"
        default: key = "license.blocked.trialExpired"
        }
        return LicenseBlock(
            message: t(key),
            purchase: { if let url = URL(string: LicenseManager.purchaseURL) { NSWorkspace.shared.open(url) } },
            enterKey: { [weak self] in self?.openSettings(tab: .license) }
        )
    }
}

/// `LicenseBlock` 的显示：警告、原因、两个按钮。
struct LicenseBlockView: View {
    let block: LicenseBlock
    let t: Translate

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            NoticeLine(text: block.message, systemImage: "exclamationmark.triangle.fill")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { buttons }
                VStack(alignment: .leading, spacing: 8) { buttons }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: block.message, initial: true) { _, message in
            AccessibilityNotification.Announcement(message).post()
        }
    }

    @ViewBuilder private var buttons: some View {
        PanelButton(t("license.blocked.purchase"), bordered: true, prominent: true) { block.purchase() }
        PanelButton(t("license.blocked.enterKey"), bordered: true) { block.enterKey() }
    }
}
