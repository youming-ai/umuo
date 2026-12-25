import SwiftUI
import UmuoCore

/// 输入翻译：单行语言工具栏、输入区、译文区与提交栏。
/// 内容调度与提交守卫仍由 `ComposeSession` 负责。
struct ComposeView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Bindable var session: ComposeSession
    /// 出错需要调整模型 / Key 时打开设置窗。
    var onOpenSettings: (() -> Void)?

    private var t: Translate { session.t }
    private var state: PanelState { session.state }
    private var secondaryText: Color { CoffeeColor.secondaryText(in: scheme, contrast: contrast) }

    /// 出错块里是否提供「打开模型设置」（与翻译浮窗保持一致）。
    static func offersModelSettings(for state: PanelState) -> Bool {
        state.errorActions.contains(.openModelSettings)
    }

    /// 译文页头是否提供朗读按钮：非词卡、非流式且已有译文时显示（词卡自带朗读按钮）。
    static func offersSpeakTranslation(for state: PanelState) -> Bool {
        !state.translation.isEmpty && state.card == nil && state.status != .streaming
    }

    /// 译文完成或出错播报的触发键：带上请求号与错误文本，连续出错或首次即出错也会触发播报。
    private struct ResultAnnouncement: Equatable {
        let requestId: UInt64
        let status: PanelStatus
        let error: String?
    }

    private var resultAnnouncement: ResultAnnouncement {
        ResultAnnouncement(requestId: state.requestId, status: state.status, error: state.error)
    }

    var body: some View {
        VStack(spacing: 0) {
            pickers
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    TranslationSectionTitle(title: t("panel.source")).padding(.horizontal, 16).padding(.top, 12)
                    editor
                }
                .frame(minHeight: 100, maxHeight: .infinity)
                Divider().padding(.horizontal, 16)
                ScrollView { translation }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(minHeight: 80, maxHeight: .infinity)
            }
            .readingSurface()
            .padding(.horizontal, 10)
            footer
        }
        // 焦点通常留在输入框里，译文完成或出错时主动播报一次，免得读屏用户反复切去结果区查看
        .onChange(of: resultAnnouncement, initial: true) { _, next in
            guard next.status != .idle else { return }
            let text = next.status == .done ? (state.card?.spoken ?? state.translation)
                : next.status == .error ? next.error : nil
            if let text, !text.isEmpty { AccessibilityNotification.Announcement(text).post() }
        }
        // 提交失败留在撰写窗里时主动播报（成功提交已收起窗口，由 ComposeController 直接播报，免得静默或重复播报）
        .onChange(of: session.notice, initial: true) { _, notice in
            guard let notice, !notice.isEmpty,
                  notice != t("compose.copied"), notice != t("compose.copiedPasted") else { return }
            AccessibilityNotification.Announcement(notice).post()
        }
    }

    // MARK: - 源语言 / 目标语言（PRD §5.3）

    /// 语言选择与窗口关闭同排，翻译选项留在底部操作栏。
    private var pickers: some View {
        HStack(spacing: 8) {
            picker($session.overrides.sourceLang, hint: t("compose.sourceLangHint"),
                   none: t("compose.autoDetect"), options: Languages.all.map { ($0.code, $0.label) })
            Image(systemName: "arrow.right").foregroundStyle(Color.secondary).accessibilityHidden(true)
            picker($session.overrides.targetLang, hint: t("compose.targetLangHint"),
                   none: t("compose.bySettings"), options: Languages.all.map { ($0.code, $0.label) })
            Spacer(minLength: 0)
            PanelButton(t("compose.close"), systemImage: "xmark") { session.escape() }
                .accessibilityIdentifier("compose.close")
                .floatingControl("compose.close")
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(WindowDragHandle())
    }

    private func picker(_ selection: Binding<String>, hint: String, none: String,
                        options: [(String, String)]) -> some View
    {
        Picker(hint, selection: selection) {
            Text(none).tag("")
            ForEach(options, id: \.0) { option in Text(option.1).tag(option.0) }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .controlSize(.small)
        .font(.subheadline)
        .fixedSize()
        .help(hint)
        .accessibilityLabel(hint)
    }

    // MARK: - 输入框

    private var editor: some View {
        TextEditor(text: $session.input)
            .font(.body).foregroundStyle(Color.primary)
            .scrollContentBackground(.hidden)
            .scrollIndicators(session.input.isEmpty ? .hidden : .automatic)
            .autocorrectionDisabled()
            .accessibilityLabel(t("panel.source"))
            .accessibilityHint(t("compose.placeholder"))
            .padding(.horizontal, 12).padding(.bottom, 12)
            .frame(minHeight: 80, maxHeight: .infinity)
            .overlay(alignment: .topLeading) {
                if session.input.isEmpty {
                    Text(t("compose.placeholder"))
                        .font(.body).foregroundStyle(secondaryText)
                        .padding(.horizontal, 17).padding(.top, 0)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }

    // MARK: - 译文区

    private var translation: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let notice = session.notice {
                NoticeLine(text: notice, systemImage: nil)
                    .textSelection(.enabled)
            }
            if let block = session.licenseBlock {
                LicenseBlockView(block: block, t: t)
                PanelButton(t("compose.retry"), bordered: true) { session.retry() }
            }
            HStack(spacing: 8) {
                TranslationSectionTitle(title: state.targetLang.isEmpty ? t("panel.translation") : Languages.label(state.targetLang))
                Spacer(minLength: 0)
                if state.status == .streaming {
                    ProgressView().controlSize(.mini).accessibilityLabel(t("compose.translating"))
                }
                if Self.offersSpeakTranslation(for: state) {
                    PanelButton(t("panel.speakTranslation"), systemImage: "speaker.wave.2", compact: true) {
                        session.speak(state.translation)
                    }
                }
                if !state.provider.isEmpty {
                    Text(state.provider).font(.caption).foregroundStyle(secondaryText).lineLimit(1)
                        .help(state.statusLine(t))
                }
            }
            if state.status == .idle {
                Text(t("compose.emptyResult")).font(.callout).foregroundStyle(secondaryText)
            }
            if state.status == .streaming, state.translation.isEmpty, state.card == nil {
                Text(t("compose.translating")).font(.body).foregroundStyle(secondaryText)
            }
            // 撰写窗里打一个单词也会出词卡——它和划词走的是同一条判定规则
            if let card = state.card {
                WordCardView(card: card, t: t) { session.speak(card.word) }
            } else if !state.translation.isEmpty {
                Text(state.translation)
                    .font(.body).foregroundStyle(Color.primary)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let warning = state.warning {
                NoticeLine(text: warning, systemImage: "exclamationmark.triangle.fill")
            }
            if state.status == .error { errorBlock(state.error ?? "") }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
    }

    private func errorBlock(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ErrorLine(message: message)
            HStack(spacing: 4) {
                PanelButton(t("compose.retry"), bordered: true) {
                    session.retry()
                }
                if Self.offersModelSettings(for: state) {
                    PanelButton(t("panel.actionOpenModelSettings"), bordered: true) {
                        onOpenSettings?()
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 底部：复制 / 复制并粘贴 + 提示

    /// 未完成时突出「翻译」，完成后突出「复制」。⌘↩ 由窗口的按键监听处理，避免输入法组字时误触。
    private var footer: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                translationOptions
                Spacer(minLength: 12)
                submitActions
            }
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    translationOptions
                    Spacer(minLength: 0)
                }
                HStack {
                    Spacer(minLength: 0)
                    submitActions
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
    }

    @ViewBuilder private var translationOptions: some View {
        Toggle(t("compose.autoTranslate"), isOn: $session.autoTranslate)
            .toggleStyle(.checkbox).font(.callout).fixedSize()
        if !session.autoTranslate {
            PanelButton(t("compose.translate"), bordered: true, prominent: !session.settled,
                        help: "\(t("compose.translate")) (⌘T)") { session.translateNow() }
                .accessibilityIdentifier("compose.translate")
                .floatingControl("compose.translate")
                .disabled(session.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private var submitActions: some View {
        HStack(spacing: 8) {
            PanelButton(t("compose.copyPaste"), bordered: true,
                        help: "\(t("compose.copyPaste")) (⌘⇧↵)") { session.commit(paste: true) }
                .accessibilityIdentifier("compose.copyPaste")
                .floatingControl("compose.copyPaste")
                .disabled(!session.canPaste)
            PanelButton(t("compose.copy"), systemImage: "doc.on.doc", iconOnly: false, bordered: true,
                        prominent: session.settled,
                        help: "\(t("compose.copy")) (⌘↵)") { session.commit(paste: false) }
                .accessibilityIdentifier("compose.copy")
                .floatingControl("compose.copy")
                .disabled(!session.settled)
        }
        .fixedSize()
    }
}
