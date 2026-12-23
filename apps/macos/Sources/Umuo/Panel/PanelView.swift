import SwiftUI
import UmuoCore

/// 翻译浮窗：一张阅读面，顶部预留拖动与操作条，原文在上（次要色、小一号）、译文在下（正文色、常规字重）。
/// 操作条独占顶部一行，不覆盖首行原文或 OCR 编辑区；设置、撰写窗与计量收在右键菜单里，Esc、点外部或点关闭收起。
/// 窗口行为由 AppKit 外壳负责，操作与请求归属仍由 `PanelSession` 决定。
struct PanelView: View {
    @Bindable var session: PanelSession
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    /// 鼠标停在哪段译文上（语言代码）：多目标语言时那段才露出自己的朗读与复制。
    @State private var hoveredBlock: String?
    /// 原文三行上限与不限行时的实测高度，用于判断当前宽度下原文是否被截断。
    @State private var sourceClampedHeight: CGFloat = 0
    @State private var sourceFullHeight: CGFloat = 0

    private var t: Translate { session.t }
    private var state: PanelState { session.state }
    private var secondaryText: Color { CoffeeColor.secondaryText(in: scheme, contrast: contrast) }

    /// 主译文或错误播报的触发键：带上请求号与错误文本，首次展示即出错或连续两次出错也会触发播报。
    private struct ResultAnnouncement: Equatable {
        let requestId: UInt64
        let status: PanelStatus
        let errorText: String?
    }

    /// 附加译文的播报快照：每种附加语言在当前请求里进入完成或出错时各播报一次。
    private enum ExtraStatus: Equatable { case streaming, done, error }

    private struct ExtraSnapshot: Equatable {
        let requestId: UInt64
        let language: String
        let status: ExtraStatus
    }

    /// 复制成功的播报键：覆盖主译文与附加语言的复制按钮。
    private struct CopyAnnouncement: Equatable {
        let requestId: UInt64?
        let text: String?
    }

    private var resultAnnouncement: ResultAnnouncement {
        ResultAnnouncement(requestId: state.requestId, status: state.status, errorText: session.errorText)
    }

    private var extraSnapshots: [ExtraSnapshot] {
        state.extras.map { extra in
            let status: ExtraStatus = extra.error != nil ? .error : (extra.finished ? .done : .streaming)
            return ExtraSnapshot(requestId: state.requestId, language: extra.targetLang, status: status)
        }
    }

    private var copyAnnouncement: CopyAnnouncement {
        CopyAnnouncement(requestId: session.copiedRequestId, text: session.copiedText)
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    content
                    notices
                    if let block = session.licenseBlock {
                        LicenseBlockView(block: block, t: t).padding(.horizontal, 16).padding(.bottom, 16)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { session.measuredContent($0) }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(session.scrollsInPlace ? .automatic : .never)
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
        .onChange(of: resultAnnouncement, initial: true) { _, next in
            guard next.status != .idle else { return }
            let text = next.status == .done ? (state.card?.spoken ?? state.translation)
                : next.status == .error ? next.errorText : nil
            if let text, !text.isEmpty { AccessibilityNotification.Announcement(text).post() }
        }
        // 替换结果、复制失败等一次性提示也需要主动播报
        .onChange(of: session.actionNotice, initial: true) { _, notice in
            if let notice, !notice.isEmpty { AccessibilityNotification.Announcement(notice).post() }
        }
        // 多目标语言的附加译文往往晚于主译文收尾，每段完成或出错时各播报一次
        .onChange(of: extraSnapshots) { previous, current in
            var messages: [String] = []
            for (index, snapshot) in current.enumerated() {
                guard snapshot.status != .streaming else { continue }
                let prior = previous.indices.contains(index) ? previous[index] : nil
                guard prior != snapshot, state.extras.indices.contains(index) else { continue }
                let extra = state.extras[index]
                let detail = snapshot.status == .error ? extra.error : extra.text
                guard let detail, !detail.isEmpty else { continue }
                let label = Languages.label(extra.targetLang)
                messages.append(label.isEmpty ? detail : "\(label), \(detail)")
            }
            if !messages.isEmpty {
                AccessibilityNotification.Announcement(messages.joined(separator: "; ")).post()
            }
        }
        // 复制成功只改了按钮，读屏焦点不在浮窗上时听不到（含附加语言的复制按钮）
        .onChange(of: copyAnnouncement) { _, next in
            guard next.requestId == state.requestId else { return }
            if session.copied || !(next.text ?? "").isEmpty {
                AccessibilityNotification.Announcement(t("panel.copied")).post()
            }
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

    // MARK: - 顶部拖动与操作条：朗读、替换、复制、钉住、关闭

    /// 主译文完成后附加译文可能还在流：一起算「还在翻」
    private var translating: Bool {
        state.status == .streaming || (state.status == .done && state.extras.contains { !$0.finished })
    }

    /// 顶部拖动与操作条：独占一行，避免拖动区或按钮覆盖原文首行与 OCR 编辑框。
    private var topBar: some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            actionBar
        }
        .padding(.horizontal, 6)
        .padding(.top, 4)
        .frame(minHeight: 32)
        .background(WindowDragHandle())
    }

    /// 顶栏是否显示朗读菜单：词卡自带独立的朗读按钮，不再重复显示（也避免把读原词标成「朗读译文」）。
    static func showsSpeakMenu(hasContent: Bool, card: WordCard?) -> Bool {
        hasContent && card == nil
    }

    private var actionBar: some View {
        HStack(spacing: 0) {
            if translating {
                ProgressView().controlSize(.mini).accessibilityLabel(t("panel.translating"))
                    .padding(.horizontal, 6)
            }
            if Self.showsSpeakMenu(hasContent: session.hasContent, card: state.card) { speakMenu }
            if session.canReplace {
                PanelButton(t("panel.replace"), systemImage: "arrow.left.arrow.right",
                            help: t("panel.replaceHint")) { session.replace() }
                    .keyboardShortcut(.return, modifiers: .command)
            }
            if session.canCopy {
                PanelButton(session.copied ? t("panel.copied") : t("panel.copy"),
                            systemImage: session.copied ? "checkmark" : "doc.on.doc",
                            active: session.copied) { session.copy() }
                    .floatingControl("panel.copy")
                    // 浮窗成为 key（点进可改原文、或读屏聚焦）时才生效，不注册全局键、不抢源应用的 ⌘C；
                    // 原文可编辑时把 ⌘C 留给文本框复制选区
                    .keyboardShortcut(session.editableSource ? nil : KeyboardShortcut("c", modifiers: .command))
            }
            PanelButton(session.pinned ? t("panel.pinned") : t("panel.pin"),
                        systemImage: session.pinned ? "pin.fill" : "pin",
                        prominent: session.pinned,
                        help: t("panel.pinHint")) { session.togglePin() }
                .floatingControl("panel.pin")
            PanelButton(t("panel.collapseAria"), systemImage: "xmark") { session.close() }
                .floatingControl("panel.close")
        }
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
        .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 16)
    }

    /// 主译文；多目标语言时下面依次是附加译文，每段上方一个小小的语言名（只有一种语言时不标）。
    @ViewBuilder private var translationBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !state.extras.isEmpty, !state.targetLang.isEmpty {
                languageTag(state.targetLang, text: state.card == nil ? state.translation : "")
            }
            if state.status == .streaming, state.translation.isEmpty, state.card == nil {
                Text(t("panel.translating")).font(.body).foregroundStyle(secondaryText)
            }
            if let card = state.card {
                WordCardView(card: card, t: t) { session.speak(card.word) }
            } else if !state.translation.isEmpty {
                translationText(state.translation)
            }
            if let error = session.errorText { errorBlock(error) }
        }
        .background(HoverTracker { hoveredBlock = $0 ? state.targetLang : nil })
        ForEach(state.extras.indices, id: \.self) { index in
            extraBlock(state.extras[index])
        }
    }

    private func extraBlock(_ extra: PanelExtra) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            languageTag(extra.targetLang, text: extra.finished ? extra.text : "")
            if extra.text.isEmpty, !extra.finished {
                Text(t("panel.translating")).font(.body).foregroundStyle(secondaryText)
            }
            if !extra.text.isEmpty { translationText(extra.text) }
            if let error = extra.error { ErrorLine(message: error) }
            if let warning = extra.warning { NoticeLine(text: warning, systemImage: "exclamationmark.triangle.fill") }
        }
        .padding(.top, 6)
        .background(HoverTracker { hoveredBlock = $0 ? extra.targetLang : nil })
    }

    /// 语言名一行；多目标语言时这段译文自己的朗读与复制挂在行尾，鼠标停在这段上（或开着读屏）才出现。
    /// 叠在行上、不参与布局，出现消失时正文不跳。
    private func languageTag(_ language: String, text: String) -> some View {
        Text(Languages.label(language)).font(.caption).foregroundStyle(secondaryText)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .trailing) {
                if !text.isEmpty, hoveredBlock == language || voiceOver {
                    let copied = session.isCopied(text)
                    let label = Languages.label(language)
                    HStack(spacing: 0) {
                        PanelButton("\(t("panel.speakTranslation")) · \(label)", systemImage: "speaker.wave.2",
                                    compact: true) { session.speak(text) }
                        PanelButton("\(copied ? t("panel.copied") : t("panel.copy")) · \(label)",
                                    systemImage: copied ? "checkmark" : "doc.on.doc",
                                    compact: true, active: copied) { session.copy(text) }
                    }
                }
            }
    }

    private func translationText(_ text: String) -> some View {
        Text(text)
            .font(.body).foregroundStyle(.primary)
            .lineSpacing(5)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// 只读原文：次要色，默认三行，放不下时给「展开原文 / 收起原文」。
    private var sourceText: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(state.source)
                // 可选中的 Text 在 macOS 上不认层级色 `.secondary`，原文会显示成正文色：用阅读区的次要文字色
                .font(.callout).foregroundStyle(secondaryText)
                .lineSpacing(3)
                .lineLimit(session.sourceExpanded ? nil : 3)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                // 按当前渲染宽度对比三行受限高度与不限行高度，缩放窗口宽度或换新原文时实时刷新截断状态
                .background {
                    GeometryReader { proxy in
                        let width = proxy.size.width
                        if width > 0 {
                            ZStack(alignment: .topLeading) {
                                Text(state.source)
                                    .font(.callout).lineSpacing(3)
                                    .lineLimit(3)
                                    .frame(width: width, alignment: .leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                                        sourceClampedHeight = height
                                        updateSourceTruncated()
                                    }
                                Text(state.source)
                                    .font(.callout).lineSpacing(3)
                                    .lineLimit(nil)
                                    .frame(width: width, alignment: .leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                                        sourceFullHeight = height
                                        updateSourceTruncated()
                                    }
                            }
                            .hidden()
                            .accessibilityHidden(true)
                        }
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

    private func updateSourceTruncated() {
        guard sourceClampedHeight > 0 else { return }
        let truncated = sourceFullHeight > sourceClampedHeight + 1
        if session.sourceTruncated != truncated {
            session.sourceTruncated = truncated
        }
    }

    private var ocrEditor: some View {
        VStack(alignment: .leading, spacing: 4) {
            PlainTextEditor(text: session.draft, label: t("panel.ocrEditAria")) { session.draft = $0 }
                .floatingControl("panel.ocrEditor")
            VStack(alignment: .leading, spacing: 8) {
                Text(t("panel.ocrEditHint")).font(.callout).foregroundStyle(secondaryText)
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

/// 浮窗里的一行提示：可选的系统多色符号 + 暖纸阅读区次要色文字（增强对比度时回落正文色）。
struct NoticeLine: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    let text: String
    let systemImage: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage).symbolRenderingMode(.multicolor).accessibilityHidden(true)
            }
            Text(text).foregroundStyle(CoffeeColor.secondaryText(in: scheme, contrast: contrast))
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

/// 浮窗里的按钮：使用系统按钮样式与控件尺寸。给了 `systemImage` 且 `iconOnly` 时只显示图标（文字作为默认悬停提示与读屏标签），
/// 否则是文字按钮（出错块里的「重试」等用带边框款）；调用方可通过 `help` 传入更详细的悬停说明或快捷键提示，避免被内部 `.help` 覆盖。
/// 咖啡色只表示状态：已钉住（实心）、刚复制（`active`）；平时的图标按钮一律次要色。`compact` 是段落行尾的小号图标。
struct PanelButton: View {
    static let regularHitSize = CGSize(width: 28, height: 28)
    static let compactHitSize = CGSize(width: 24, height: 24)

    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    let title: String
    var systemImage: String?
    var iconOnly = true
    var bordered = false
    var prominent = false
    var compact = false
    var active = false
    var help: String?
    let action: () -> Void

    init(_ title: String, systemImage: String? = nil, iconOnly: Bool = true, bordered: Bool = false,
         prominent: Bool = false, compact: Bool = false, active: Bool = false, help: String? = nil,
         action: @escaping () -> Void)
    {
        self.title = title
        self.systemImage = systemImage
        self.iconOnly = iconOnly
        self.bordered = bordered
        self.prominent = prominent
        self.compact = compact
        self.active = active
        self.help = help
        self.action = action
    }

    var body: some View {
        let buttonTint = CoffeeColor.buttonTint(in: scheme, contrast: contrast)
        let tooltip = help ?? (iconOnly && systemImage != nil ? title : "")
        let button = Button(action: action) {
            if let systemImage, iconOnly {
                let hitSize = compact ? Self.compactHitSize : Self.regularHitSize
                Label(title, systemImage: systemImage).labelStyle(.iconOnly)
                    .font(compact ? .caption : nil)
                    .frame(width: hitSize.width, height: hitSize.height).contentShape(Rectangle())
            } else if let systemImage {
                Label(title, systemImage: systemImage).lineLimit(1).fixedSize()
            } else {
                Text(title).lineLimit(1)
            }
        }
        .controlSize(.regular).tint(buttonTint)
        .help(tooltip)
        if prominent {
            button.buttonStyle(.borderedProminent)
        } else if bordered {
            button.buttonStyle(.bordered)
        } else {
            button.buttonStyle(.borderless).foregroundStyle(active ? (buttonTint ?? .accentColor) : .secondary)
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
