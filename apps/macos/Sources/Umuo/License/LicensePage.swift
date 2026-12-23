import SwiftUI

/// 设置 · 许可证：授权状态、输入密钥激活、已激活设备与解绑、购买链接。
/// 密钥只显示末 4 位（与 API Key 一样不从界面读回明文），需要时可以复制出来。
struct LicensePage: View {
    let model: SettingsModel
    @Bindable var license: LicenseManager

    private var t: Translate { model.t }

    var body: some View {
        Group {
            PrefGroup(title: t("prefs.license.status")) {
                PrefRow(title: statusTitle, description: statusDescription) {
                    if license.busy { ProgressView().controlSize(.small) }
                    statusActions
                }
                if showsDevices {
                    PrefRow(title: t("prefs.license.key"), description: t("prefs.license.copyKeyHint"),
                            note: license.maskedKey) {
                        PrefButton(title: t("prefs.license.copyKey")) { Task { await license.copyKey() } }
                    }
                }
                if let notice = license.notice {
                    Label(t(notice.text), systemImage: notice.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .foregroundStyle(notice.isError ? Color.red : Color.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            }

            if let pending = license.pending {
                deviceGroup(pending.devices, max: pending.maxDevices) {
                    HStack {
                        Spacer(minLength: 0)
                        PrefButton(title: t("common.cancel"), disabled: license.busy) { license.cancelPending() }
                    }
                }
            } else if showsDevices, !license.devices.isEmpty {
                deviceGroup(license.devices, max: license.maxDevices) {}
            }

            if needsLicense, license.pending == nil {
                PrefGroup(title: t("prefs.license.enter")) {
                    PrefRow(title: t("prefs.license.buy"), description: t("prefs.license.buyHint")) {
                        Button("umuo.app/pricing") { model.backend.openURL(LicenseManager.purchaseURL) }
                            .buttonStyle(.link)
                    }
                    PrefRow(title: t("prefs.license.key")) {
                        TextField(t("prefs.license.key"), text: $license.keyDraft,
                                  prompt: Text(verbatim: "UMUO-XXXXX-XXXXX-XXXXX-XXXXX"))
                            .labelsHidden()
                            .frame(width: 260)
                            .onSubmit { Task { await license.activate() } }
                        PrefButton(title: t("prefs.license.activate"), prominent: true,
                                   disabled: license.busy
                                       || license.keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                            Task { await license.activate() }
                        }
                    }
                }
            }
        }
    }

    // MARK: - 状态

    /// 要不要给购买链接与密钥输入框。
    private var needsLicense: Bool {
        switch license.state {
        case .selfBuilt, .legacy, .active, .needsVerification: false
        case .unavailable, .trial, .trialExpired, .invalid: true
        }
    }

    /// 本机有一把服务端没说失效的密钥。
    private var showsDevices: Bool {
        switch license.state {
        case .active, .needsVerification: true
        default: false
        }
    }

    private var statusTitle: String {
        switch license.state {
        case .selfBuilt: t("prefs.license.selfBuilt")
        case .legacy: t("prefs.license.legacy")
        case .unavailable: t("prefs.license.unavailable")
        case let .trial(days): t("prefs.license.trial", ["days": "\(days)"])
        case .trialExpired: t("prefs.license.trialExpired")
        case .active: t("prefs.license.active")
        case .needsVerification: t("prefs.license.needsVerify")
        case .invalid(.revoked): t("prefs.license.revoked")
        case .invalid(.notActivated): t("prefs.license.notActivated")
        case .invalid: t("prefs.license.invalid")
        }
    }

    private var statusDescription: String {
        switch license.state {
        case .selfBuilt: t("prefs.license.selfBuiltHint")
        case .legacy: t("prefs.license.legacyHint")
        case .unavailable: t("prefs.license.unavailableHint")
        case .trial: t("prefs.license.trialHint")
        case .trialExpired: t("license.blocked.trialExpired")
        case let .active(date): t("prefs.license.lastVerified", ["date": format(date)])
        case .needsVerification: t("license.blocked.needsVerify")
        case .invalid: t("prefs.license.invalidHint")
        }
    }

    @ViewBuilder private var statusActions: some View {
        switch license.state {
        case .active, .needsVerification:
            PrefButton(title: t("prefs.license.verifyNow"), disabled: license.busy) {
                Task { await license.verifyIfDue(force: true) }
            }
        case .invalid:
            PrefButton(title: t("prefs.license.reactivate"), disabled: license.busy) {
                Task { await license.reactivate() }
            }
            PrefButton(title: t("prefs.license.remove"), danger: true, disabled: license.busy) {
                Task { await license.removeLicense() }
            }
        default:
            EmptyView()
        }
    }

    // MARK: - 设备

    private func deviceGroup(_ devices: [LicenseDevice], max: Int, @ViewBuilder footer: () -> some View) -> some View {
        let footer = footer()
        return PrefGroup(title: t("prefs.license.devices", ["count": "\(devices.count)", "max": "\(max)"])) {
            ForEach(devices) { device in deviceRow(device) }
            footer
        }
    }

    private func deviceRow(_ device: LicenseDevice) -> some View {
        let isThisMac = device.deviceId == license.deviceId
        let name = device.deviceName.isEmpty ? device.deviceId : device.deviceName
        return PrefRow(title: isThisMac ? t("prefs.license.thisMac", ["name": name]) : name,
                       note: device.activatedAt.map { t("prefs.license.activatedAt", ["date": format($0)]) }) {
            PrefButton(title: t(isThisMac ? "prefs.license.unbindThis" : "prefs.license.unbind"),
                       danger: isThisMac, disabled: license.busy) {
                Task {
                    let question = isThisMac ? t("prefs.license.unbindThisConfirm")
                        : t("prefs.license.unbindConfirm", ["name": name])
                    guard await PrefConfirm.ask(question, confirm: t("prefs.license.unbind"),
                                                cancel: t("common.cancel")) else { return }
                    await license.deactivate(device.deviceId)
                }
            }
        }
    }

    private func format(_ date: Date) -> String {
        date.formatted(.dateTime.year().month().day().locale(Locale(identifier: t.locale.rawValue)))
    }
}
