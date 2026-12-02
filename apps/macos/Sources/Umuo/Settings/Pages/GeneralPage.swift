import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// 通用：外观（主题、浮窗布局）、语言、开机启动、引导、菜单栏图标、配置导入导出。
struct GeneralPage: View {
    let model: SettingsModel

    private var t: Translate { model.t }
    private var s: SettingsValues { model.values }
    private var general: GeneralEditor { model.general }

    var body: some View {
        Group {
            PrefGroup {
                PrefRow(title: t("prefs.general.theme"), description: t("prefs.general.themeHint")) {
                    PrefPicker(label: t("prefs.general.theme"), value: s.string("theme", "system"),
                               options: ThemeChoice.allCases.map { ($0.rawValue, t($0.titleKey)) }) {
                        model.commit(["theme": .string($0)])
                    }
                }
            }

            PrefGroup {
                PrefRow(title: t("prefs.general.targetLang"), description: t("prefs.general.targetLangHint")) {
                    LanguagePicker(label: t("prefs.general.targetLang"), value: s.string("targetLang")) {
                        model.commit(["targetLang": .string($0)])
                    }
                }
                PrefRow(title: t("prefs.general.extraTargetLangs"), description: t("prefs.general.extraTargetLangsHint")) {
                    ExtraLanguagesPicker(label: t("prefs.general.extraTargetLangs"), none: t("prefs.general.extraTargetLangsNone"),
                                         selected: s.strings("extraTargetLangs"), excluded: s.string("targetLang")) {
                        model.commit(["extraTargetLangs": .array($0.map(JSONValue.string))])
                    }
                }
                PrefRow(title: t("prefs.general.nativeLang"), description: t("prefs.general.nativeLangHint")) {
                    PrefPicker(label: t("prefs.general.nativeLang"), value: s.string("nativeLang"),
                               options: [("", t("prefs.general.nativeLangUnset"))] + Languages.all.map { ($0.code, $0.label) }) {
                        model.commit(["nativeLang": .string($0)])
                    }
                }
                PrefRow(title: t("prefs.general.uiLang"), description: t("prefs.general.uiLangHint")) {
                    // 语言名用该语言自己写（通行做法）；只有「跟随系统」跟着界面语言走。
                    PrefPicker(label: t("prefs.general.uiLang"), value: s.string("locale", "system"),
                               options: Languages.uiLocales.map { ($0.value, $0.value == "system" ? t("prefs.followSystem") : $0.label) }) {
                        model.commit(["locale": .string($0)])
                    }
                }
            }

            PrefGroup {
                PrefRow(title: t("prefs.general.autostart"), description: t("prefs.general.autostartHint"),
                        error: general.autostartError) {
                    Toggle(t("prefs.general.autostart"), isOn: Binding(
                        get: { model.autostart ?? s.bool("launchAtLogin") },
                        set: { enabled in Task { await model.setAutostart(enabled) } }
                    ))
                    .toggleStyle(.switch).labelsHidden()
                }
                PrefRow(title: t("prefs.general.onboarding"), description: t("prefs.general.onboardingHint")) {
                    PrefButton(title: t("prefs.general.onboardingRun")) { model.backend.openOnboarding() }
                }
            }

            PrefGroup(title: t("prefs.general.configTitle")) {
                PrefRow(title: t("prefs.general.export"), description: t("prefs.general.exportHint"),
                        note: general.exportNotice) {
                    if let path = general.exportedPath {
                        PrefButton(title: t("prefs.general.reveal")) {
                            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
                        }
                    }
                    PrefButton(title: t("prefs.general.exportAction")) {
                        Task { await general.exportConfig() }
                    }
                }
                PrefRow(title: t("prefs.general.import"), description: t("prefs.general.importHint"),
                        note: general.configNotice) {
                    PrefButton(title: t("prefs.general.importChoose")) { chooseAndImport() }
                }
            }
        }
    }

    /// 选一个导出过的配置文件：系统的打开面板，以表单附在设置窗上；选好后先预览、确认了才导入。
    private func chooseAndImport() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.json]
        let picked: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else { return }
            general.configPath = url.path
            Task { await general.importConfig() }
        }
        if let window = NSApp.keyWindow { panel.beginSheetModal(for: window, completionHandler: picked) } else {
            picked(panel.runModal())
        }
    }
}

/// 语言下拉（设置页与首次引导共用同一份语言表，见 `Languages`）。
/// 多选目标语言：菜单里勾选，最多 3 种（与 Rust 的 `MAX_EXTRA_TARGETS` 一致）；第一目标语言不在候选里。
/// 标签列出已选的语言，没选时显示「不额外翻译」。
struct ExtraLanguagesPicker: View {
    static let limit = 3

    let label: String
    let none: String
    let selected: [String]
    let excluded: String
    let onChange: ([String]) -> Void

    private var chosen: [String] { selected.filter { $0 != excluded } }

    var body: some View {
        Menu {
            ForEach(Languages.all.filter { $0.code != excluded }, id: \.code) { language in
                Toggle(language.label, isOn: Binding(
                    get: { chosen.contains(language.code) },
                    set: { on in onChange(on ? chosen + [language.code] : chosen.filter { $0 != language.code }) }
                ))
                .disabled(!chosen.contains(language.code) && chosen.count >= Self.limit)
            }
        } label: {
            Text(chosen.isEmpty ? none : chosen.map(Languages.label).joined(separator: "、"))
        }
        .fixedSize()
        .accessibilityLabel(label)
    }
}

struct LanguagePicker: View {
    let label: String
    let value: String
    let onChange: (String) -> Void

    var body: some View {
        PrefPicker(label: label, value: value, options: Languages.all.map { ($0.code, $0.label) }, onChange: onChange)
    }
}
