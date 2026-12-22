import AppKit
import SwiftUI

/// 关于：版本、Sparkle 更新与外链。
struct AboutPage: View {
    let model: SettingsModel
    let updater: AppUpdater?

    static let siteURL = "https://umuo.app"
    static let sourceURL = "https://github.com/youming-ai/umuo"
    static let feedbackURL = "mailto:hello@umuo.app"

    var body: some View {
        let t = model.t
        Group {
            Section {
                VStack(spacing: 4) {
                    Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(width: 64, height: 64)
                        .accessibilityHidden(true)
                    Text("umuo").font(.title3.weight(.semibold)).foregroundStyle(Color.primary)
                    Text(t("prefs.about.version", ["version": model.backend.appVersion ?? t("prefs.about.versionUnknown")]))
                        .font(.callout).foregroundStyle(Color.secondary).textSelection(.enabled)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            PrefGroup(title: t("prefs.about.updates")) {
                PrefRow(
                    title: t("prefs.about.appUpdates"),
                    description: t("prefs.about.checkUpdatesHint"),
                    note: updater?.isConfigured == true ? nil : t("prefs.about.checkUpdatesUnavailable")
                ) {
                    Button(t("prefs.about.checkUpdates")) { updater?.checkForUpdates() }
                        .disabled(updater?.canCheckForUpdates != true)
                }
            }

            SupporterGroup(model: model)

            PrefGroup(title: t("prefs.about.links")) {
                // 外链直接把地址写成链接（同系统「关于」窗口），点了交给默认的邮件与浏览器
                PrefRow(title: t("prefs.about.feedback")) {
                    Button("hello@umuo.app") { model.backend.openURL(Self.feedbackURL) }.buttonStyle(.link)
                }
                PrefRow(title: t("prefs.about.website")) {
                    Button("umuo.app") { model.backend.openURL(Self.siteURL) }.buttonStyle(.link)
                }
                PrefRow(title: t("prefs.about.sourceCode"), description: t("prefs.about.sourceCodeHint")) {
                    Button("github.com/youming-ai/umuo") { model.backend.openURL(Self.sourceURL) }.buttonStyle(.link)
                }
            }

            PrefGroup(title: t("prefs.about.data")) {
                PrefRow(title: t("prefs.about.dataLocal"), note: t("prefs.about.dataLocalHint"))
            }
        }
    }
}

/// 支持者许可：未激活时给购买链接与密钥输入框，激活后只显示致谢。不锁任何功能。
private struct SupporterGroup: View {
    let model: SettingsModel

    var body: some View {
        let t = model.t
        @Bindable var supporter = model.supporter
        PrefGroup(title: t("prefs.supporter.title")) {
            if supporter.activated == true {
                PrefRow(title: t("prefs.supporter.thanks"), description: t("prefs.supporter.thanksHint"))
            } else {
                PrefRow(title: t("prefs.supporter.buy"), description: t("prefs.supporter.buyHint")) {
                    Button("umuo.app") { model.backend.openURL(SupporterLicense.purchaseURL) }.buttonStyle(.link)
                }
                PrefRow(title: t("prefs.supporter.key"), error: supporter.error) {
                    TextField(t("prefs.supporter.key"), text: $supporter.key, prompt: Text(verbatim: "UMUO-XXXXX-XXXXX-XXXXX-XXXXX"))
                        .labelsHidden()
                        .frame(width: 260)
                        .onSubmit { Task { await supporter.activate() } }
                    Button(t("prefs.supporter.activate")) { Task { await supporter.activate() } }
                        .disabled(!supporter.canActivate)
                }
            }
        }
        .task { await supporter.refresh() }
    }
}
