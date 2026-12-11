import AppKit
import SwiftUI
import UmuoCore

/// 翻译入口的快捷键、引擎与语言规则。
struct TranslatePage: View {
    let model: SettingsModel

    private var t: Translate { model.t }
    private var s: SettingsValues { model.values }

    var body: some View {
        Group {
            PrefGroup(title: t("prefs.translate.hotkey")) {
                HotkeyRow(model: model, field: "selectionHotkey", description: t("prefs.translate.selectionHint"),
                          title: t("prefs.translate.selection"))
                HotkeyRow(model: model, field: "silentReplaceHotkey", description: t("prefs.translate.silentHint"),
                          title: t("prefs.translate.silent"))
                HotkeyRow(model: model, field: "composeHotkey", description: t("prefs.translate.composeHint"),
                          title: t("prefs.translate.compose"))
                HotkeyRow(model: model, field: "ocrHotkey", description: t("prefs.translate.ocrHint"),
                          title: t("prefs.translate.ocr"))
                HotkeyRow(model: model, field: HotkeyCenter.voiceField,
                          description: t("prefs.voice.translateHint"), title: t("prefs.voice.translate"))
            }

            LanguageRules(model: model)

            PrefGroup(title: t("prefs.voice.group")) {
                PrefRow(title: t("prefs.voice.microphone"), description: t("prefs.voice.microphoneHint")) {
                    PrefPicker(label: t("prefs.voice.microphone"), value: s.string("voiceInputDevice"),
                               options: microphoneOptions) {
                        model.commit(["voiceInputDevice": .string($0)])
                    }
                }
            }

            PrefGroup(title: t("prefs.translate.engine")) {
                PrefRow(title: t("prefs.translate.engine"), note: engineLine) {
                    Button(t("prefs.translate.engineManage")) { model.tab = .engine }
                }
                PrefRow(title: t("prefs.translate.ocrEngine"), note: t("prefs.translate.ocrEngineHint"))
            }
        }
    }

    /// 「跟随系统」+ 当前连着的麦克风；选过但现在没连的那个也列出来，免得选择框显示空白。
    // shortcut: 列表在页面渲染时读一次，插拔耳机后要重开设置页才刷新；需要时再监听设备变更通知。
    private var microphoneOptions: [(String, String)] {
        let devices = Microphones.list()
        let saved = s.string("voiceInputDevice")
        var options = [("", t("prefs.followSystem"))] + devices.map { ($0.uid, $0.name) }
        if !saved.isEmpty, !devices.contains(where: { $0.uid == saved }) {
            options.append((saved, t("prefs.voice.microphoneMissing")))
        }
        return options
    }

    private var engineLine: String {
        guard let provider = model.provider else { return t("prefs.translate.engineUnset") }
        let modelName = s.string("model")
        return "\(provider.label) · \(modelName.isEmpty ? provider.defaultModel : modelName)"
    }
}

/// 一行快捷键：录键器 + 行下的错误 / 注册失败 / 冲突提醒（`HotkeyRow`）。
struct HotkeyRow: View {
    let model: SettingsModel
    let field: String
    let description: String
    let title: String

    var body: some View {
        PrefRow(title: title, description: description, error: model.hotkeys.message(field)) {
            HotkeyRecorderButton(model: model, editor: model.hotkeys, field: field, title: title)
        }
    }
}

/// 录快捷键：点一下进入录制，按下新的组合就保存。按键事件由设置窗的本地监听交给
/// `HotkeyEditor`（`SettingsWindowController`），这里只画状态。
struct HotkeyRecorderButton: View {
    let model: SettingsModel
    let editor: HotkeyEditor
    let field: String
    /// 行名：清空按钮的提示与 VoiceOver 标签带上它，各行的清空按钮才分得清
    let title: String

    /// 读屏播报的合并快照：把录制状态、键位、不可录提示与冲突 / 失败信息放进同一处判断，避免重复播报。
    private struct AnnouncementState: Equatable {
        let recording: Bool
        let value: String
        let notice: String?
        let message: String?
    }

    /// 语音键支持按住 Fn、右 ⌘ 或组合键（不支持连按修饰键），录制提示与普通快捷键区分开。
    nonisolated static func recordingHintKey(for field: String) -> String {
        field == HotkeyCenter.voiceField ? "prefs.hotkey.recordingVoice" : "prefs.hotkey.recording"
    }

    var body: some View {
        let t = model.t
        let recording = editor.recording == field
        let value = model.values.string(field)
        let parts = HotkeyFormat.parts(value, rightLabel: t("prefs.hotkey.right"))
        let shortcut = parts.isEmpty ? t("prefs.hotkey.unset") : parts.joined(separator: " ")
        let label = recording ? t("prefs.hotkey.recordingShort") : shortcut
        let recordingHint = t(Self.recordingHintKey(for: field))
        let announcement = AnnouncementState(recording: recording, value: value,
                                             notice: recording ? editor.notice : nil,
                                             message: editor.message(field))
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 6) {
                let button = Button {
                    editor.toggle(field)
                    // 焦点停在文本框里时必须先收走，否则第一个按键会被 `yieldsToText` 判为给文本框输入而立刻结束录制；
                    // 焦点本来在按钮或别处时不清空，免得键盘与读屏焦点丢失
                    if editor.recording == field,
                       let window = NSApp.keyWindow,
                       SettingsWindowController.yieldsToText(window.firstResponder)
                    {
                        window.makeFirstResponder(nil)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(label).monospaced().lineLimit(1).truncationMode(.middle)
                        if !recording {
                            Spacer(minLength: 0)
                            Image(systemName: "keyboard").accessibilityHidden(true)
                        }
                    }
                    .frame(minWidth: 132)
                }
                // 留足最小宽并允许按长文案（德语 / 法语）自然伸展；录制中用强调样式，与系统录键控件一致
                Group {
                    if recording { button.buttonStyle(.borderedProminent) } else { button.buttonStyle(.bordered) }
                }
                .background(HotkeyFocusRestorer(editor: editor, recording: recording))
                // 只读键位的话几行分不清是哪个功能：名字是行名，值是键位
                .accessibilityLabel(title)
                .accessibilityValue(label)
                .accessibilityHint(t("prefs.hotkey.edit"))
                .help(t("prefs.hotkey.edit"))
                .accessibilityAddTraits(recording ? .isSelected : [])
                // 清空：有值且不在录这一行时才出现。不出现时仍占着位置（`hidden` 不响应点击、也不给 VoiceOver 读），
                // 各行的录键框才对得齐
                let clear = Button { editor.clear(field) } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help(t("prefs.hotkey.clear", ["name": title]))
                .accessibilityLabel(t("prefs.hotkey.clear", ["name": title]))
                if recording || HotkeyCenter.isCleared(value) { clear.hidden() } else { clear }
            }
            // 录制中的完整说明放在按钮下：按钮放不下整句（各界面语言都会被截断）。
            // 冲突提示用多色警告符号表达状态，文字保持次要色，浅色模式下橙色小字对比度不够
            if recording {
                Group {
                    if let notice = editor.notice {
                        Label(notice, systemImage: "exclamationmark.triangle.fill").symbolRenderingMode(.multicolor)
                    } else {
                        Text(recordingHint)
                    }
                }
                .font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 320, alignment: .trailing)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        // 录键开始 / 结束、不可录按键与冲突提醒主动播报，读屏用户才知道当前状态与结果
        .onChange(of: announcement) { old, new in
            if !old.recording, new.recording {
                AccessibilityNotification.Announcement("\(title), \(recordingHint)").post()
                return
            }
            if new.recording, new.notice != old.notice, let notice = new.notice, !notice.isEmpty {
                AccessibilityNotification.Announcement(notice).post()
                return
            }
            if old.recording, !new.recording {
                // 直接点到另一行开始录制时，把播报留给新那一行，避免两条播报互相打断
                guard editor.recording == nil else { return }
                if let error = editor.errors[field], !error.isEmpty {
                    AccessibilityNotification.Announcement("\(title), \(error)").post()
                } else if let message = new.message, !message.isEmpty, new.value != old.value {
                    AccessibilityNotification.Announcement("\(title), \(shortcut), \(message)").post()
                } else if let message = new.message, !message.isEmpty, message != old.message {
                    AccessibilityNotification.Announcement("\(title), \(message)").post()
                } else {
                    AccessibilityNotification.Announcement("\(title), \(shortcut)").post()
                }
                return
            }
            if new.value != old.value {
                if let message = new.message, !message.isEmpty {
                    AccessibilityNotification.Announcement("\(title), \(shortcut), \(message)").post()
                } else {
                    AccessibilityNotification.Announcement("\(title), \(shortcut)").post()
                }
            } else if new.message != old.message, let message = new.message, !message.isEmpty {
                AccessibilityNotification.Announcement("\(title), \(message)").post()
            }
        }
    }
}

/// 录键结束后把键盘焦点交回这一行的录键按钮（不用 `@FocusState`，兼容仅安装 CLT 的构建）。
/// 按钮在普通 / 录制两种样式之间切换时会重建底层 `NSButton`，或开始录制前从文本框清走焦点；
/// 录制结束时若焦点停在窗口上而非用户刚点进的别的控件，就把焦点交回按钮，免得键盘与读屏焦点丢失。
private struct HotkeyFocusRestorer: NSViewRepresentable {
    let editor: HotkeyEditor
    let recording: Bool

    final class AnchorView: NSView {
        var wasRecording = false
        override func hitTest(_: NSPoint) -> NSView? { nil }

        static func button(containing point: NSPoint, in view: NSView?) -> NSButton? {
            guard let view, !view.isHidden else { return nil }
            if let button = view as? NSButton, button.isEnabled,
               button.convert(button.bounds, to: nil).contains(point)
            {
                return button
            }
            for child in view.subviews {
                if let found = button(containing: point, in: child) { return found }
            }
            return nil
        }
    }

    func makeNSView(context _: Context) -> AnchorView {
        AnchorView()
    }

    func updateNSView(_ view: AnchorView, context _: Context) {
        let ended = view.wasRecording && !recording
        view.wasRecording = recording
        guard ended else { return }
        let editor = editor
        Task { @MainActor [weak view] in
            // 等 SwiftUI 把按钮从强调样式换回普通样式并排好版，再按同位置找回对应的 NSButton
            try? await Task.sleep(for: .milliseconds(16))
            guard let view, editor.recording == nil, let window = view.window, window.isKeyWindow else { return }
            let responder = window.firstResponder
            // 用户点进了文本框或其他控件而结束录制时，不把焦点抢回来
            if SettingsWindowController.yieldsToText(responder) || responder is NSControl { return }
            let frame = view.convert(view.bounds, to: nil)
            let center = NSPoint(x: frame.midX, y: frame.midY)
            if let button = AnchorView.button(containing: center, in: window.contentView) {
                window.makeFirstResponder(button)
            }
        }
    }
}

/// 翻译语言、按 App 记忆与取词范围。
/// 记住的应用单独成组，一个应用一行，右边是「忘记」。
struct LanguageRules: View {
    let model: SettingsModel

    var body: some View {
        let t = model.t
        let s = model.values
        let remembered = s.object("appTargetLangs").sorted { $0.key < $1.key }
        PrefGroup(title: t("prefs.translate.rules")) {
            PrefRow(title: t("prefs.general.targetLang"), description: t("prefs.general.targetLangHint")) {
                LanguagePicker(label: t("prefs.general.targetLang"), value: s.string("targetLang")) {
                    model.commit(["targetLang": .string($0)])
                }
            }
            PrefRow(title: t("prefs.translate.secondaryLang"), description: t("prefs.translate.secondaryLangHint")) {
                LanguagePicker(label: t("prefs.translate.secondaryLang"), value: s.string("secondaryTargetLang")) {
                    model.commit(["secondaryTargetLang": .string($0)])
                }
            }
            PrefRow(title: t("prefs.general.extraTargetLangs"), description: t("prefs.general.extraTargetLangsHint")) {
                ExtraLanguagesPicker(label: t("prefs.general.extraTargetLangs"), none: t("prefs.general.extraTargetLangsNone"),
                                     selected: s.strings("extraTargetLangs"), excluded: s.string("targetLang"),
                                     locale: t.locale) {
                    model.commit(["extraTargetLangs": .array($0.map(JSONValue.string))])
                }
            }
            PrefRow(title: t("prefs.general.nativeLang"), description: t("prefs.general.nativeLangHint")) {
                PrefPicker(label: t("prefs.general.nativeLang"), value: s.string("nativeLang"),
                           options: [("", t("prefs.general.nativeLangUnset"))] + Languages.all.map { ($0.code, $0.label) }) {
                    model.commit(["nativeLang": .string($0)])
                }
            }
            PrefRow(title: t("prefs.translate.targetMode"), description: t("prefs.translate.targetModeHint")) {
                PrefPicker(label: t("prefs.translate.targetMode"), value: s.string("targetLangMode", "fixed"), options: [
                    ("fixed", t("prefs.translate.targetFixed")), ("perApp", t("prefs.translate.targetPerApp")),
                ]) { model.commit(["targetLangMode": .string($0)]) }
            }
        }
        PrefGroup {
            PrefBlock(title: t("prefs.translate.blacklist"), description: t("prefs.translate.blacklistHint"),
                      error: model.rowErrors["selectionBlacklist"]) {
                DraftField(value: s.strings("selectionBlacklist").joined(separator: "\n"), multiline: true,
                           label: t("prefs.translate.blacklist")) { text in
                    model.commitRow("selectionBlacklist",
                                    ["selectionBlacklist": .array(SettingsRules.blacklist(text).map(JSONValue.string))])
                }
            }
        }
        if s.string("targetLangMode") == "perApp" {
            PrefGroup(title: t("prefs.translate.targetPerApp")) {
                if remembered.isEmpty {
                    Text(t("prefs.translate.rememberedEmpty")).foregroundStyle(Color.secondary)
                }
                ForEach(remembered, id: \.key) { app, code in
                    LabeledContent(app) {
                        HStack(spacing: 8) {
                            Text(Languages.label(code.stringValue ?? ""))
                            PrefButton(title: t("prefs.translate.forget")) {
                                var next = s.object("appTargetLangs")
                                next[app] = nil
                                model.commit(["appTargetLangs": .object(next)])
                            }
                        }
                    }
                }
            }
        }
    }
}

/// 多选目标语言：菜单里勾选，最多 3 种（与 Rust 的 `MAX_EXTRA_TARGETS` 一致）；第一目标语言不在候选里。
/// 标签列出已选的语言，没选时显示「不额外翻译」。
struct ExtraLanguagesPicker: View {
    static let limit = 3

    let label: String
    let none: String
    let selected: [String]
    let excluded: String
    var locale: AppLocale = .source
    let onChange: ([String]) -> Void

    private var chosen: [String] { selected.filter { $0 != excluded } }
    private var summary: String { Self.summary(selected: selected, excluded: excluded, none: none, locale: locale) }

    /// 按当前界面语言拼接语言清单，避免英文、德语、法语等界面出现中文顿号。
    nonisolated static func formatList(_ items: [String], locale: AppLocale) -> String {
        guard !items.isEmpty else { return "" }
        let formatter = ListFormatter()
        formatter.locale = Locale(identifier: locale.catalogCode)
        return formatter.string(from: items) ?? items.joined(separator: ", ")
    }

    nonisolated static func summary(selected: [String], excluded: String, none: String, locale: AppLocale) -> String {
        let chosen = selected.filter { $0 != excluded }
        return chosen.isEmpty ? none : formatList(chosen.map(Languages.label), locale: locale)
    }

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
            Text(summary)
        }
        .fixedSize()
        .accessibilityLabel(label)
        .accessibilityValue(summary)
    }
}
