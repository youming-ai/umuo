import SwiftUI

/// 权限：每一项都如实显示状态，并能「重新检查」——用户多半是从系统设置切回来的，
/// 窗口重新成为 key 时外层也会自动再查一次。
///
/// 辅助功能、屏幕录制与麦克风总是列出；「输入监控」只在配了连按修饰键（⌃⌃ 等）时列出——缺它时监听会被系统停用，辅助功能代替不了。
/// 麦克风只在这里查状态并提供去系统设置的入口，不在设置页主动弹系统授权框（首次按语音键时才申请）。
struct PermissionsPage: View {
    let model: SettingsModel

    var body: some View {
        let t = model.t
        Section {
            PermissionRow(t: t, title: t("prefs.permissions.accessibility"),
                          description: t("prefs.permissions.accessibilityHint"),
                          granted: model.permissions.accessibility) {
                PrefButton(title: t("prefs.permissions.openSettings")) {
                    model.backend.openSystemSettings(.accessibility)
                }
            }
            if model.permissions.needsInputMonitoring {
                PermissionRow(t: t, title: t("prefs.permissions.inputMonitoring"),
                              description: t("prefs.permissions.inputMonitoringHint"),
                              granted: model.permissions.inputMonitoring) {
                    PrefButton(title: t("prefs.permissions.openSettings")) {
                        model.backend.openSystemSettings(.inputMonitoring)
                    }
                }
            }
            PermissionRow(t: t, title: t("prefs.permissions.screen"), description: t("prefs.permissions.screenHint"),
                          granted: model.permissions.screenRecording) {
                PrefButton(title: t("prefs.permissions.request")) {
                    Task {
                        await model.backend.requestScreenRecording()
                        await model.recheckPermissions()
                    }
                }
                PrefButton(title: t("prefs.permissions.openSettings")) {
                    model.backend.openSystemSettings(.screenRecording)
                }
            }
            PermissionRow(t: t, title: t("prefs.permissions.microphone"),
                          description: t("prefs.permissions.microphoneHint"),
                          granted: model.microphonePermission) {
                PrefButton(title: t("prefs.permissions.openSettings")) {
                    model.backend.openURL(MicrophoneAccess.settingsURL.absoluteString)
                }
            }
        }
        Section {
            HStack {
                Spacer(minLength: 0)
                PrefButton(title: t("prefs.permissions.recheck")) { Task { await model.recheckPermissions() } }
            }
        }
    }
}

/// 一项权限，一行：名字与说明在左，右边是此刻的状态（系统的多色符号）；未授权时把操作按钮放在下方独立动作行，
/// 避免德语 / 法语等长按钮文案在横向挤占左侧说明文字。设置窗与首次引导共用。
struct PermissionRow<Actions: View>: View {
    let t: Translate
    let title: String
    let description: String
    let granted: Bool?
    @ViewBuilder let actions: () -> Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledContent {
                PermissionStateLabel(t: t, granted: granted)
                    .fixedSize(horizontal: true, vertical: false)
            } label: {
                Text(title)
                Text(description)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if granted != true {
                HStack(spacing: 8) {
                    Spacer(minLength: 0)
                    actions()
                }
            }
        }
    }
}

/// 权限状态：已授权是绿色对勾，未授权是黄色警告三角，还没读出来只有文字。
struct PermissionStateLabel: View {
    let t: Translate
    let granted: Bool?

    var body: some View {
        switch granted {
        case nil:
            Text(t("prefs.permissions.unknown")).foregroundStyle(Color.secondary)
        case true?:
            Label(t("prefs.permissions.granted"), systemImage: "checkmark.circle.fill").symbolRenderingMode(.multicolor)
        case false?:
            Label(t("prefs.permissions.missing"), systemImage: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
        }
    }
}
