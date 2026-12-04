import SwiftUI
import UmuoCore

/// 翻译浮窗：一张阅读面，原文在上（次要色）、译文在下（正文色加粗），右上角一排小图标。
/// 没有标题栏、分区小标题和底部工具栏；设置、撰写窗、计量与关闭收在右键菜单里，Esc 或点浮窗外部收起。
/// 窗口行为由 AppKit 外壳负责，操作与请求归属仍由 `PanelSession` 决定。
struct PanelView: View {
    @Bindable var session: PanelSession

    private var t: Translate { session.t }
    private var state: PanelState { session.state }

    var body: some View {
        VStack(spacing: 0) {
            actionBar
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    content
                    notices
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { session.measuredContent($0) }
            }
                .scrollBounceBehavior(.basedOnSize)
                .onGeometryChange(for: CGSize.self) { $0.size } action: { session.measuredViewport($0) }
                .frame(maxHeight: .infinity, alignment: .top)
        }
        .readingSurface()
        .padding(6)
        .contextMenu { moreMenu }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { session.measuredRoot($0) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(t("panel.resultAria"))
        // 浮窗不抢焦点，读屏焦点留在源应用里：译文出来或出错时主动播报一次，否则读屏用户收不到结果
        .onChange(of: state.status) { _, status in
            let text = status == .done ? (state.card?.spoken ?? state.translation)
                : status == .error ? session.errorText : nil
            if let text, !text.isEmpty { AccessibilityNotification.Announcement(text).post() }
        }
        // 复制成功只改了按钮，读屏焦点不在浮窗上时听不到
        .onChange(of: session.copied) { _, copied in
            if copied { AccessibilityNotification.Announcement(t("panel.copied")).post() }
        }
    }

    /// 结果之外的几句话：可能不完整、操作结果、原文是否已被替换。翻译本身是成功的，所以是提示而不是错误块。
    /// 文字一律次要色，状态靠系统的多色符号区分（警告三角、完成对勾），不给文字本身染色。
    @ViewBuilder private var notices: some View {
        let lines: [(String, String?)] = [
            state.warning.map { ($0, "exclamationmark.triangle.fill") },
            session.actionNotice.map { ($0, nil) },
            state.replaceNotice(t).map { ($0, state.replaced ? "checkmark.circle.fill" : nil) },
        ].compactMap { $0 }
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(lines.indices, id: \.self) { index in
                    NoticeLine(text: lines[index].0, systemImage: lines[index].1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
    }

    // MARK: - 右上角的图标：朗读、替换、复制、钉住

    private var actionBar: some View {
        HStack(spacing: 0) {
            // 主译文完成后附加译文可能还在流：一起算「还在翻」
            if state.status == .streaming || (state.status == .done && state.extras.contains { !$0.finished }) {
                ProgressView().controlSize(.mini).accessibilityLabel(t("panel.translating"))
                    .padding(.leading, 8)
            }
            Spacer(minLength: 0)
            if session.hasContent { speakMenu }
            if session.canReplace {
                PanelButton(t("panel.replace"), systemImage: "arrow.left.arrow.right") { session.replace() }
                    .help(t("panel.replaceHint"))
                    .keyboardShortcut(.return, modifiers: .command)
            }
            if session.canCopy {
                PanelButton(session.copied ? t("panel.copied") : t("panel.copy"),
                            systemImage: session.copied ? "checkmark" : "doc.on.doc") { session.copy() }
                    .floatingControl("panel.copy")
                    // 浮窗成为 key（点进可改原文、或读屏聚焦）时才生效，不注册全局键、不抢源应用的 ⌘C；
                    // 原文可编辑时把 ⌘C 留给文本框复制选区
                    .keyboardShortcut(session.editableSource ? nil : KeyboardShortcut("c", modifiers: .command))
            }
            PanelButton(session.pinned ? t("panel.pinned") : t("panel.pin"),
                        systemImage: session.pinned ? "pin.fill" : "pin",
                        tint: session.pinned ? .accentColor : nil) { session.togglePin() }
                .help(t("panel.pinHint"))
                .floatingControl("panel.pin")
        }
        .padding(.horizontal, 6).padding(.top, 6)
        // 拖动区垫在底下：只有直接按在空白处才拖窗口，按钮照常可点
        .background(WindowDragHandle())
        .floatingControl("panel.actions")
    }

    /// 点按直接朗读译文，旁边的小箭头展开「朗读原文 / 停止」：系统的分体菜单按钮
    private var speakMenu: some View {
        Menu {
            if !state.source.isEmpty {
                Button(t("panel.speakSource")) { session.speak(state.source) }
            }
            if !state.translation.isEmpty {
                Button(t("panel.speakTranslation")) { session.speak(state.translation) }
            }
            Divider()
            Button(t("panel.stop")) { session.stopSpeaking() }
        } label: {
            Label(t("panel.speakTranslation"), systemImage: "speaker.wave.2")
        } primaryAction: {
            if !state.translation.isEmpty { session.speak(state.translation) } else { session.speak(state.source) }
        }
        .menuStyle(.borderlessButton).labelStyle(.iconOnly).fixedSize()
        .frame(minWidth: 28, minHeight: 28)
        .help(t("panel.speakTranslation"))
    }

    /// 右键菜单：图标栏放不下的次要操作，以及模型与计量信息。
    @ViewBuilder private var moreMenu: some View {
        if session.hasContent {
            Button(t("panel.compose")) { session.openCompose() }
        }
        Button(t("panel.settings")) { session.openSettings() }
        if let metrics = metricsLine(state.metrics, t) {
            Divider()
            Text(state.provider.isEmpty ? metrics : "\(state.provider) · \(metrics)")
        }
        Divider()
        Button(t("panel.collapseAria")) { session.close() }
    }

    // MARK: - 正文：原文（次要色）、译文或词卡、出错块

    private var content: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !state.source.isEmpty {
                if session.editableSource { ocrEditor } else { sourceText }
            }
            translationBlock
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.top, 2).padding(.bottom, 16)
    }

    /// 主译文；多目标语言时下面依次是附加译文，每段上方一个小小的语言名（只有一种语言时不标）。
    @ViewBuilder private var translationBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !state.extras.isEmpty, !state.targetLang.isEmpty { languageTag(state.targetLang) }
            if state.status == .streaming, state.translation.isEmpty, state.card == nil {
                Text(t("panel.translating")).font(.body).foregroundStyle(.secondary)
            }
            if let card = state.card {
                WordCardView(card: card, t: t) { session.speak(card.word) }
            } else if !state.translation.isEmpty {
                translationText(state.translation)
            }
            if let error = session.errorText { errorBlock(error) }
        }
        ForEach(state.extras.indices, id: \.self) { index in
            extraBlock(state.extras[index])
        }
    }

    private func extraBlock(_ extra: PanelExtra) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            languageTag(extra.targetLang)
            if extra.text.isEmpty, !extra.finished {
                Text(t("panel.translating")).font(.body).foregroundStyle(.secondary)
            }
            if !extra.text.isEmpty { translationText(extra.text) }
            if let error = extra.error { ErrorLine(message: error) }
            if let warning = extra.warning { NoticeLine(text: warning, systemImage: "exclamationmark.triangle.fill") }
        }
        .padding(.top, 6)
    }

    private func languageTag(_ language: String) -> some View {
        Text(Languages.label(language)).font(.caption).foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func translationText(_ text: String) -> some View {
        Text(text)
            .font(.body.weight(.semibold)).foregroundStyle(.primary)
            .lineSpacing(5)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// 只读原文：次要色，默认三行，放不下时给「展开原文 / 收起原文」。
    private var sourceText: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(state.source)
                .font(.body).foregroundStyle(.secondary)
                .lineSpacing(3)
                .lineLimit(session.sourceExpanded ? nil : 3)
                .textSelection(.enabled)
                // 实测是否被截断：同宽下完整原文能装进这块高度就选第一个分支，否则落到第二个
                .background {
                    ViewThatFits(in: .vertical) {
                        Text(state.source).font(.body).lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true).hidden()
                            .onAppear { session.sourceTruncated = false }
                        Color.clear.onAppear { session.sourceTruncated = true }
                    }
                }
            if session.sourceTruncated || session.sourceExpanded {
                Button(session.sourceExpanded ? t("panel.collapseSource") : t("panel.expandSource")) {
                    session.sourceExpanded.toggle()
                }
                .buttonStyle(.link).font(.callout)
            }
        }
    }

    private var ocrEditor: some View {
        VStack(alignment: .leading, spacing: 4) {
            PlainTextEditor(text: session.draft, label: t("panel.ocrEditAria")) { session.draft = $0 }
                .floatingControl("panel.ocrEditor")
            VStack(alignment: .leading, spacing: 8) {
                Text(t("panel.ocrEditHint")).font(.callout).foregroundStyle(Color.secondary)
                if session.canRetranslateDraft {
                    PanelButton(t("panel.retranslate"), prominent: true) { session.retranslateDraft() }
                        .floatingControl("panel.retranslate")
                }
            }
        }
    }

    /// 出错：系统的警告符号加正文色文字，下面是可做的操作；不垫彩色底板。
    private func errorBlock(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ErrorLine(message: message)
            HStack(spacing: 4) {
                if state.needsPermission {
                    PanelButton(t("panel.actionOpenSystemSettings"), bordered: true) { session.openSystemSettings() }
                } else {
                    if state.errorActions.contains(.retry) {
                        PanelButton(t("panel.actionRetry"), bordered: true) { session.retry() }
                    }
                    if session.offersModelSettings {
                        PanelButton(t("panel.actionOpenModelSettings"), bordered: true) { session.openSettings() }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 浮窗里的一行提示：可选的系统多色符号 + 次要色文字。
struct NoticeLine: View {
    let text: String
    let systemImage: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage).symbolRenderingMode(.multicolor).accessibilityHidden(true)
            }
            Text(text).foregroundStyle(Color.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.callout)
    }
}

/// 出错的那一行：红色警告符号 + 正文色、可选中的错误说明（浮窗与撰写窗共用）。
struct ErrorLine: View {
    let message: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color.red).accessibilityHidden(true)
            Text(message).foregroundStyle(Color.primary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.callout)
    }
}

/// 浮窗里的按钮：使用系统按钮样式与控件尺寸。给了 `systemImage` 就只显示图标（文字作为悬停提示与读屏标签），
/// 否则是文字按钮（出错块里的「重试」等用带边框款）。`tint` 只给「已钉住」这类状态着色。
struct PanelButton: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    let title: String
    var systemImage: String?
    var iconOnly = true
    var tint: Color?
    var bordered = false
    var prominent = false
    let action: () -> Void

    init(_ title: String, systemImage: String? = nil, iconOnly: Bool = true, tint: Color? = nil, bordered: Bool = false,
         prominent: Bool = false, action: @escaping () -> Void)
    {
        self.title = title
        self.systemImage = systemImage
        self.iconOnly = iconOnly
        self.tint = tint
        self.bordered = bordered
        self.prominent = prominent
        self.action = action
    }

    var body: some View {
        let buttonTint = tint ?? CoffeeColor.buttonTint(in: scheme, contrast: contrast, prominent: prominent)
        let button = Button(action: action) {
            if let systemImage, iconOnly {
                Label(title, systemImage: systemImage).labelStyle(.iconOnly)
                    .frame(width: 28, height: 28).contentShape(Rectangle())
            } else if let systemImage {
                Label(title, systemImage: systemImage).lineLimit(1).fixedSize()
            } else {
                Text(title).lineLimit(1)
            }
        }
        .controlSize(.regular).tint(buttonTint)
        .help(systemImage == nil ? "" : title)
        if prominent {
            button.buttonStyle(.borderedProminent)
        } else if bordered {
            button.buttonStyle(.bordered)
        } else {
            button.buttonStyle(.borderless).foregroundStyle(buttonTint ?? .secondary)
        }
    }
}

/// 原文与译文的分区标题：使用系统文字层级，供两个翻译窗口共用。
struct TranslationSectionTitle: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    let title: String

    var body: some View {
        Text(title).font(.caption.weight(.medium))
            .foregroundStyle(CoffeeColor.secondaryText(in: scheme, contrast: contrast))
            .lineLimit(1)
            .accessibilityAddTraits(.isHeader)
    }
}
