import AppKit
import SwiftUI
import UmuoCore

/// 语音浮层：屏幕下方居中的非激活面板。录音与处理中是一颗小胶囊（实时波形 / 加载点），
/// 完成、没能输入、出错与首次下载模型时展开成卡片。
///
/// 与翻译浮窗共用系统外壳（`FloatingPanelChrome`，macOS 26 为 Liquid Glass）和咖啡色外观。
/// 非激活：按住说话时焦点留在用户正在打字的应用里，完整结果交付到那里（交付成功即收起）。
/// Esc 与翻译浮窗共用 `EscapeRouter`：可见期间认领系统级 Esc（面板不是 key，收不到 keyDown），收起即交还；
/// 两边同时可见时 Esc 给最近弹出的那一个。
@MainActor
final class VoicePanelController: VoiceOverlayPresenting {
    static let width: CGFloat = 360
    /// 录音与处理中的胶囊尺寸：左边状态图标、中间波形或加载点、右边计时（悬停时换成取消）。
    /// 高度 32 = 系统窗口圆角（约 16pt）的两倍，窗口框架自己就裁成药丸形，不用另画外壳。
    nonisolated static let capsuleSize = CGSize(width: 176, height: 32)

    /// 这一阶段是不是胶囊：录音、转写、翻译、写入中。首次加载引擎要说明「约需 45 秒」，仍用卡片。
    nonisolated static func isCapsule(_ phase: VoicePhase, preparingEngine: Bool) -> Bool {
        switch phase {
        case .starting, .recording, .postProcessing, .delivering: true
        case .transcribing: !preparingEngine
        default: false
        }
    }
    /// 离屏幕可见区域底边的距离（在程序坞之上）。
    nonisolated static let bottomInset: CGFloat = 96

    private let model: VoiceOverlayModel
    private let escape: EscapeRouter
    private var hosting: NSView?
    private var observation: Task<Void, Never>?
    var locale: () -> AppLocale = { .source }

    /// 语音浮层的窗口。正式浮层、静态预览与布局自检共用，免得三处各写一份样式与尺寸。
    static func makePanel(origin: CGPoint = .zero) -> NSPanel {
        NSPanel(contentRect: NSRect(origin: origin, size: CGSize(width: width, height: 120)),
                styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
                backing: .buffered, defer: true)
    }

    /// 按内容定高：量 SwiftUI 内容的 `fittingSize`（宿主须以 `sizesToContent: true` 接入外壳，否则恒为 0 而被压成下限）。
    static func fittedHeight(_ hosting: NSView?) -> CGFloat {
        hosting?.layoutSubtreeIfNeeded()
        return max(hosting?.fittingSize.height ?? 120, 60)
    }

    private lazy var panel: NSPanel = {
        let panel = Self.makePanel()
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .utilityWindow
        hosting = FloatingPanelChrome.apply(to: panel, rootView: VoiceOverlayView(model: model), sizesToContent: true)
        return panel
    }()

    init(model: VoiceOverlayModel, escape: EscapeRouter) {
        self.model = model
        self.escape = escape
    }

    func show() {
        let locale = locale()
        if model.t.locale != locale { model.t = Translate(locale: locale) }
        let wasVisible = panel.isVisible
        fit(reposition: !wasVisible)
        if !wasVisible { panel.orderFrontRegardless() }
        escape.claim(.voice) { [weak self] in self?.model.onCancel?() }
        observeSize()
    }

    func hide() {
        observation?.cancel()
        observation = nil
        escape.release(.voice)
        if panel.isVisible { panel.orderOut(nil) }
    }

    /// 内容变了（换阶段、进度条出现、结果文本定高、复制提示出现）就按内容重新定高，底边不动。
    private func observeSize() {
        guard observation == nil else { return }
        observation = Task { [weak self] in
            while !Task.isCancelled {
                await withCheckedContinuation { continuation in
                    withObservationTracking {
                        guard let self else { return }
                        _ = self.model.phase
                        _ = self.model.models.state
                        _ = self.model.preparingEngine
                        _ = self.model.copyError
                        _ = self.model.licenseBlock?.message
                        _ = self.model.layoutRevision
                    } onChange: {
                        continuation.resume()
                    }
                }
                // 等 SwiftUI 把新内容排好再量
                try? await Task.sleep(for: .milliseconds(16))
                self?.fit(reposition: false)
            }
        }
    }

    /// 按屏幕可见区域计算语音浮层的目标位置与大小：
    /// - 卡片高度限制在 `min(visible.height - bottomInset - 24, visible.height * 0.7)` 以内；
    /// - 无论是否重新定位，水平与垂直位置均夹在 `visible` 边界内，避免胶囊展开成卡片时越出屏幕。
    nonisolated static func fittedFrame(current: CGRect, width: CGFloat, contentHeight: CGFloat,
                                        visible: CGRect, capsule: Bool, reposition: Bool) -> CGRect
    {
        let clampedWidth = visible.width > 0 ? min(width, visible.width) : width
        let height: CGFloat
        if capsule {
            height = contentHeight
        } else if visible.height > 0 {
            let maxCardHeight = min(visible.height - bottomInset - 24, visible.height * 0.7)
            let ceiling = min(visible.height, max(60, maxCardHeight))
            height = min(max(contentHeight, 60), ceiling)
        } else {
            height = max(contentHeight, 60)
        }
        var x = reposition ? (visible.midX - clampedWidth / 2) : (current.midX - clampedWidth / 2)
        var y = reposition ? (visible.minY + bottomInset) : current.minY
        if visible.width > 0 {
            x = min(max(x, visible.minX), visible.maxX - clampedWidth)
        }
        if visible.height > 0 {
            y = min(max(y, visible.minY), max(visible.minY, visible.maxY - height))
        }
        return CGRect(x: x, y: y, width: clampedWidth, height: height)
    }

    private func fit(reposition: Bool) {
        let capsule = Self.isCapsule(model.phase, preparingEngine: model.preparingEngine)
        let width = capsule ? Self.capsuleSize.width : Self.width
        let contentHeight = capsule ? Self.capsuleSize.height : Self.fittedHeight(hosting)
        let screen: NSScreen?
        if reposition {
            let mouse = NSEvent.mouseLocation
            screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        } else {
            screen = panel.screen ?? NSScreen.main
        }
        let visible = screen?.visibleFrame ?? .zero
        let frame = Self.fittedFrame(current: panel.frame, width: width, contentHeight: contentHeight,
                                     visible: visible, capsule: capsule, reposition: reposition)
        panel.setFrame(frame, display: true)
    }

}

/// 浮层内容。全部用系统控件、语义颜色与文字样式。
struct VoiceOverlayView: View {
    @Bindable var model: VoiceOverlayModel
    var previewModelState: VoiceModelStore.State?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var t: Translate { model.t }
    private var secondaryText: Color { CoffeeColor.secondaryText(in: scheme, contrast: contrast) }
    private var modelState: VoiceModelStore.State { previewModelState ?? model.models.state }
    private var hidesModelProgress: Bool {
        guard case .needsModel = model.phase else { return false }
        return switch modelState {
        case .downloading, .verifying: true
        default: false
        }
    }

    /// 读屏要播报的一句话：阶段标题，没交付或失败时附带原因。
    private var phaseAnnouncement: String {
        guard !title.isEmpty else { return "" }
        return announcedReason.map { "\(title)。\($0)" } ?? title
    }

    var body: some View {
        Group {
            if VoicePanelController.isCapsule(model.phase, preparingEngine: model.preparingEngine) {
                capsule
            } else {
                card
            }
        }
        .accessibilityElement(children: .contain)
        // 浮层不抢焦点：首次懒加载展示以及录音、处理、完成、失败各播报一次，读屏用户才知道进行到哪一步
        .onChange(of: phaseAnnouncement, initial: true) { _, announcement in
            guard !announcement.isEmpty else { return }
            AccessibilityNotification.Announcement(announcement).post()
        }
        // 复制成功或失败只改了浮层内容，读屏焦点不在浮层上时听不到
        .onChange(of: model.copied) { _, copied in
            if copied { AccessibilityNotification.Announcement(t("voice.copied")).post() }
        }
        .onChange(of: model.copyError) { _, error in
            if let error, !error.isEmpty { AccessibilityNotification.Announcement(error).post() }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            VStack(alignment: .leading, spacing: 12) {
                content
                if let block = model.licenseBlock { LicenseBlockView(block: block, t: t) }
                if let copyError = model.copyError {
                    NoticeLine(text: copyError, systemImage: "exclamationmark.triangle.fill")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .frame(width: VoicePanelController.width, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// 录音与处理中的胶囊：左边是状态图标（录音时咖啡色麦克风轻轻呼吸），中间录音时是随音量起伏的波形、之后是三个起伏的点，
    /// 右边是录音时长；悬停时时长换成取消（Esc 同样取消）。
    private var capsule: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isListening ? AnyShapeStyle(.tint) : AnyShapeStyle(secondaryText))
                .symbolEffect(.pulse, isActive: isRecording && !reduceMotion)
                .frame(width: 16)
            Group {
                if isListening {
                    VoiceWaveform(reduceMotion: reduceMotion)
                } else {
                    ProcessingDots(reduceMotion: reduceMotion)
                }
            }
            .frame(maxWidth: .infinity)
            trailing.frame(width: 30, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .frame(width: VoicePanelController.capsuleSize.width, height: VoicePanelController.capsuleSize.height)
        .contentShape(Rectangle())
        // 非激活面板里 `.onHover` 只在 umuo 在前台时生效，而录音时用户在别的应用里
        .background(HoverTracker { model.capsuleHovered = $0 })
        .floatingControl("voice.capsule")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAction(named: t("voice.close")) { model.onCancel?() }
    }

    @ViewBuilder private var trailing: some View {
        if model.capsuleHovered {
            Button { model.onCancel?() } label: {
                Image(systemName: "xmark.circle.fill").font(.body).symbolRenderingMode(.hierarchical)
            }
            .buttonStyle(.borderless).foregroundStyle(secondaryText)
            .help(t("voice.close"))
        } else if isRecording, let since = model.recordingSince {
            TimelineView(.periodic(from: since, by: 1)) { context in
                Text(Self.elapsed(from: since, to: context.date))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(secondaryText)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(isRecording ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .frame(width: 36, height: 36)
                .background(.fill.tertiary, in: Circle())
                .symbolEffect(.pulse, isActive: isRecording && !reduceMotion)
                .accessibilityHidden(true)
            Text(title).font(.headline).fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if isProcessing {
                ProgressView().controlSize(.small).accessibilityHidden(true) // 状态已由标题朗读
            }
            PanelButton(t(hidesModelProgress ? "voice.model.hideProgress" : "voice.close"), systemImage: "xmark") {
                model.onCancel?()
            }
                .floatingControl("voice.close")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .idle, .cancelled:
            EmptyView()
        case .needsModel:
            VoiceModelSection(model: model, state: modelState)
        case .starting, .recording:
            VStack(alignment: .leading, spacing: 8) {
                if case .recording = model.phase, let since = model.recordingSince {
                    TimelineView(.periodic(from: since, by: 1)) { context in
                        Text(Self.elapsed(from: since, to: context.date))
                            .font(.title2.monospacedDigit())
                    }
                }
                // 录音由语音键触发，正常总有键名；万一没有也不留空，只提示 Esc 取消录音
                Text(model.hotkeyLabel.map { t("voice.recordingHint", ["hotkey": $0]) } ?? t("voice.escCancelHint"))
                    .foregroundStyle(secondaryText).fixedSize(horizontal: false, vertical: true)
            }
            .font(.callout)
        case .transcribing:
            if model.preparingEngine {
                Text(t("voice.preparingEngine")).font(.callout).foregroundStyle(secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case let .postProcessing(transcript):
            ResultText(text: transcript) { model.layoutRevision &+= 1 }
                .foregroundStyle(secondaryText)
        case let .delivering(text, _):
            ResultText(text: text) { model.layoutRevision &+= 1 }
        case let .undelivered(text, _, reason):
            Text(t(Self.refusalKey(reason))).font(.callout).foregroundStyle(secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            ResultText(text: text) { model.layoutRevision &+= 1 }
            undeliveredActions(text: text, reason: reason)
        case let .done(text, _, truncated):
            if truncated {
                Text(t("voice.truncated")).font(.callout).foregroundStyle(secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ResultText(text: text) { model.layoutRevision &+= 1 }
            HStack {
                copyButton(text)
                if truncated {
                    PanelButton(t("voice.retry"), bordered: true) { model.onRetry?() }
                }
                Spacer()
                Text(t("voice.escHint")).font(.callout).foregroundStyle(secondaryText)
            }
        case let .failed(failure, transcript):
            // 页头已是警告图标，这里只放说明文字，不再叠一个红色警告符号
            Text(t(Self.messageKey(failure.kind))).font(.callout)
                .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            if failure.kind == .postProcess, !failure.detail.isEmpty {
                // Rust 给的具体原因（Key、网络、供应商……）
                ResultText(text: failure.detail, font: .callout) { model.layoutRevision &+= 1 }
                    .foregroundStyle(secondaryText)
            }
            if let transcript {
                ResultText(text: transcript) { model.layoutRevision &+= 1 }
                    .foregroundStyle(secondaryText)
            }
            if transcript != nil || failure.kind == .postProcess || failure.kind == .micPermissionDenied {
                failedActions(failure: failure, transcript: transcript)
            }
        }
    }

    @ViewBuilder
    private func undeliveredActions(text: String, reason: VoiceDeliveryRefusal) -> some View {
        if reason == .noPermission {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    copyButton(text)
                    openAccessibilityButton
                    Spacer(minLength: 0)
                    Text(t("voice.escHint")).font(.callout).foregroundStyle(secondaryText).fixedSize()
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        copyButton(text)
                        openAccessibilityButton
                    }
                    Text(t("voice.escHint")).font(.callout).foregroundStyle(secondaryText)
                }
                VStack(alignment: .leading, spacing: 8) {
                    copyButton(text)
                    openAccessibilityButton
                    Text(t("voice.escHint")).font(.callout).foregroundStyle(secondaryText)
                }
            }
        } else {
            HStack {
                copyButton(text)
                Spacer()
                Text(t("voice.escHint")).font(.callout).foregroundStyle(secondaryText)
            }
        }
    }

    @ViewBuilder
    private func failedActions(failure: VoiceFailure, transcript: String?) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                if let transcript { copyButton(transcript, title: t("voice.copyTranscript")) }
                if failure.kind == .postProcess {
                    PanelButton(t("voice.retry"), bordered: true) { model.onRetry?() }
                    PanelButton(t("panel.actionOpenModelSettings"), bordered: true) { model.onOpenModelSettings?() }
                }
                if failure.kind == .micPermissionDenied {
                    PanelButton(t("voice.openMicSettings"), bordered: true) { model.onOpenMicSettings?() }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                if transcript != nil || failure.kind == .postProcess {
                    HStack(spacing: 8) {
                        if let transcript { copyButton(transcript, title: t("voice.copyTranscript")) }
                        if failure.kind == .postProcess {
                            PanelButton(t("voice.retry"), bordered: true) { model.onRetry?() }
                        }
                    }
                }
                if failure.kind == .postProcess {
                    PanelButton(t("panel.actionOpenModelSettings"), bordered: true) { model.onOpenModelSettings?() }
                }
                if failure.kind == .micPermissionDenied {
                    PanelButton(t("voice.openMicSettings"), bordered: true) { model.onOpenMicSettings?() }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                if let transcript { copyButton(transcript, title: t("voice.copyTranscript")) }
                if failure.kind == .postProcess {
                    PanelButton(t("voice.retry"), bordered: true) { model.onRetry?() }
                    PanelButton(t("panel.actionOpenModelSettings"), bordered: true) { model.onOpenModelSettings?() }
                }
                if failure.kind == .micPermissionDenied {
                    PanelButton(t("voice.openMicSettings"), bordered: true) { model.onOpenMicSettings?() }
                }
            }
        }
    }

    private var openAccessibilityButton: some View {
        PanelButton(t("panel.actionOpenSystemSettings"), bordered: true) {
            model.onOpenAccessibilitySettings?()
        }
    }

    private var isRecording: Bool {
        if case .recording = model.phase { true } else { false }
    }

    /// 麦克风开着（含刚按下、还在开麦）：胶囊画波形。
    private var isListening: Bool {
        switch model.phase {
        case .starting, .recording: true
        default: false
        }
    }

    private var isProcessing: Bool {
        switch model.phase {
        case .starting, .transcribing, .postProcessing, .delivering: true
        default: false
        }
    }

    private func copyButton(_ text: String, title: String? = nil) -> some View {
        PanelButton(model.copied ? t("voice.copied") : (title ?? t("voice.copy")),
                    systemImage: model.copied ? "checkmark" : "doc.on.doc", iconOnly: false, prominent: true) {
            model.onCopy?(text)
        }
        .floatingControl("voice.copy")
    }

    /// 终态播报时跟在标题后面的原因。
    private var announcedReason: String? {
        switch model.phase {
        case let .undelivered(_, _, reason): t(Self.refusalKey(reason))
        case let .failed(failure, _): t(Self.messageKey(failure.kind))
        default: nil
        }
    }

    private var title: String {
        switch model.phase {
        // 空闲时只有被门控拦下才显示浮层，原因由 `LicenseBlockView` 说明与播报
        case .idle, .cancelled: model.licenseBlock == nil ? "" : t("license.blocked.title")
        case .needsModel:
            if case .downloading = modelState { t("voice.model.downloading") } else { t("voice.model.title") }
        case .starting, .recording: t("voice.recording")
        case .transcribing: t("voice.transcribing")
        case .postProcessing: t("voice.translating")
        case .done: t("voice.done")
        case .delivering: t("voice.delivering")
        case .undelivered: t("voice.undelivered")
        case .failed: t("voice.failed")
        }
    }

    private var symbol: String {
        switch model.phase {
        case .needsModel: "arrow.down.circle"
        case .starting, .recording: "mic.fill"
        case .transcribing, .postProcessing: "waveform"
        case .done, .delivering: "checkmark.circle"
        case .undelivered: "doc.on.clipboard"
        case .failed: "exclamationmark.triangle"
        case .idle, .cancelled: "mic"
        }
    }

    static func elapsed(from start: Date, to now: Date) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(start)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    /// 没交付的原因 → 文案 key。
    static func refusalKey(_ reason: VoiceDeliveryRefusal) -> String {
        switch reason {
        case .appChanged: "voice.undelivered.appChanged"
        case .focusChanged: "voice.undelivered.focusChanged"
        case .notEditable: "voice.undelivered.notEditable"
        case .secureInput: "voice.undelivered.secureInput"
        case .targetGone: "voice.undelivered.targetGone"
        case .unverifiable: "voice.undelivered.unverifiable"
        case .noPermission: "voice.undelivered.noPermission"
        case .failed: "voice.undelivered.failed"
        }
    }

    /// 错误类别 → 文案 key。
    static func messageKey(_ kind: VoiceErrorKind) -> String {
        switch kind {
        case .micPermissionDenied: "voice.error.micDenied"
        case .noInputDevice: "voice.error.noDevice"
        case .recording: "voice.error.recording"
        case .tooShort: "voice.error.tooShort"
        case .noSpeech: "voice.error.noSpeech"
        case .modelUnavailable: "voice.error.model"
        case .transcription: "voice.error.transcription"
        case .postProcess: "voice.error.postProcess"
        }
    }
}

/// 可选中、可滚动的结果文本：短文本按实际高度紧凑展示，长文本封顶 160pt 并内部滚动。
private struct ResultText: View {
    static let maxHeight: CGFloat = 160
    let text: String
    var font: Font = .body
    var onHeightChange: (() -> Void)?
    @State private var contentHeight: CGFloat = 0

    private var visibleHeight: CGFloat? {
        contentHeight > 0 ? min(contentHeight, Self.maxHeight) : nil
    }

    var body: some View {
        ScrollView {
            Text(text)
                .font(font).lineSpacing(4)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(12)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                    let prevClamped = min(contentHeight, Self.maxHeight)
                    let nextClamped = min(height, Self.maxHeight)
                    guard abs(contentHeight - height) >= 0.5 else { return }
                    contentHeight = height
                    if abs(prevClamped - nextClamped) >= 0.5 {
                        onHeightChange?()
                    }
                }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: visibleHeight)
        .frame(maxHeight: Self.maxHeight)
        .readingSurface()
    }
}

/// 首次使用：下载语音模型（PRD §7.4：进度、取消、错误与重试）。
private struct VoiceModelSection: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    let model: VoiceOverlayModel
    let state: VoiceModelStore.State

    private var t: Translate { model.t }
    private var store: VoiceModelStore { model.models }
    private var secondaryText: Color { CoffeeColor.secondaryText(in: scheme, contrast: contrast) }

    var body: some View {
        switch state {
        case .missing:
            Text(t("voice.model.needed"))
                .fixedSize(horizontal: false, vertical: true)
            PanelButton(t("voice.model.download"), prominent: true) { store.download() }
        case let .downloading(received, total):
            let fraction = min(max(Double(received) / Double(max(total, 1)), 0), 1)
            let percentage = fraction.formatted(.percent.precision(.fractionLength(0)).locale(Locale(identifier: t.locale.rawValue)))
            VStack(alignment: .leading, spacing: 8) {
                Text(percentage)
                    .font(.headline.monospacedDigit())
                    .fixedSize()
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .accessibilityHidden(true)
                ProgressView(value: fraction)
                    .accessibilityLabel(t("voice.model.downloading"))
                    .accessibilityValue(percentage)
            }
            .padding(12)
            .readingSurface()
            HStack {
                Spacer()
                PanelButton(t("voice.model.cancelDownload"), bordered: true) { store.cancel() }
                    .floatingControl("voice.cancelDownload")
            }
        case .verifying:
            ProgressView().progressViewStyle(.linear)
            Text(t("voice.model.verifying")).font(.callout).foregroundStyle(secondaryText)
        case .ready:
            Text(model.hotkeyLabel.map { t("voice.model.ready", ["hotkey": $0]) } ?? t("voice.model.readyNoHotkey"))
                .fixedSize(horizontal: false, vertical: true)
        case let .failed(failure):
            Text(t(Self.failureKey(failure))).fixedSize(horizontal: false, vertical: true)
            PanelButton(t("voice.model.retry"), bordered: true) { store.download() }
        }
    }

    static func failureKey(_ failure: VoiceModelStore.Failure) -> String {
        switch failure {
        case .network: "voice.model.error.network"
        case .incomplete: "voice.model.error.incomplete"
        case .checksum: "voice.model.error.checksum"
        case .disk: "voice.model.error.disk"
        }
    }
}

/// 录音波形：通过 `Canvas` 一次绘制 20 根胶囊竖条，避免 30 fps 重建视图树与打断隐式动画。
/// 开启「减少动态效果」时停止 4 Hz 刷新跳动，改为静止的低对比度对称波形。
struct VoiceWaveform: View {
    static let barWidth: CGFloat = 2.5
    static let barSpacing: CGFloat = 2
    static let minBarHeight: CGFloat = 3
    static let maxBarHeight: CGFloat = 18

    struct Bar: Equatable {
        let rect: CGRect
        let opacity: Double
    }

    let reduceMotion: Bool

    var body: some View {
        Group {
            if reduceMotion {
                waveformCanvas(levels: Self.reducedMotionLevels(count: VoiceLevel.capacity), reduceMotion: true)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { _ in
                    waveformCanvas(levels: VoiceLevel.shared.recent(), reduceMotion: false)
                }
            }
        }
        .frame(height: Self.maxBarHeight)
        .accessibilityHidden(true)
    }

    private func waveformCanvas(levels: [Float], reduceMotion: Bool) -> some View {
        Canvas { context, size in
            for bar in Self.bars(levels: levels, reduceMotion: reduceMotion, in: size) {
                let path = Path(roundedRect: bar.rect, cornerRadius: Self.barWidth / 2)
                context.opacity = bar.opacity
                context.fill(path, with: .style(TintShapeStyle.tint))
            }
        }
    }

    /// 减少动态效果时的静止对称电平：温和示意录音进行中，不随帧跳动。
    static func reducedMotionLevels(count: Int) -> [Float] {
        guard count > 0 else { return [] }
        guard count > 1 else { return [0.25] }
        return (0 ..< count).map { index in
            let progress = Double(index) / Double(count - 1)
            return Float(0.08 + 0.22 * sin(progress * .pi))
        }
    }

    /// 计算每根胶囊竖条的居中矩形与透明度。
    static func bars(levels: [Float], reduceMotion: Bool, in size: CGSize) -> [Bar] {
        let source = reduceMotion ? reducedMotionLevels(count: max(levels.count, VoiceLevel.capacity)) : levels
        let count = source.count
        guard count > 0 else { return [] }
        let totalWidth = CGFloat(count) * barWidth + CGFloat(max(0, count - 1)) * barSpacing
        let originX = (size.width - totalWidth) / 2
        let midY = size.height / 2
        return source.indices.map { index in
            let level = Double(min(1, max(0, source[index])))
            let height = minBarHeight + CGFloat(level) * (maxBarHeight - minBarHeight)
            let x = originX + CGFloat(index) * (barWidth + barSpacing)
            let rect = CGRect(x: x, y: midY - height / 2, width: barWidth, height: height)
            let baseOpacity = reduceMotion ? 0.45 : (0.35 + 0.65 * level)
            return Bar(rect: rect, opacity: baseOpacity * edgeFade(index, count: count))
        }
    }

    /// 两端各三格渐隐。
    static func edgeFade(_ index: Int, count: Int) -> Double {
        let distance = min(index, count - 1 - index)
        return distance >= 3 ? 1 : 0.4 + 0.2 * Double(distance)
    }
}

/// 处理中的三个点：依次轻微放大、变亮。减少动态效果时静止。
struct ProcessingDots: View {
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { context in
            let phase = context.date.timeIntervalSinceReferenceDate * 2.4
            HStack(spacing: 6) {
                ForEach(0 ..< 3, id: \.self) { index in
                    let wave = reduceMotion ? 0.5 : (sin(phase - Double(index) * 0.9) + 1) / 2
                    Circle().fill(.tint)
                        .frame(width: 5, height: 5)
                        .scaleEffect(0.8 + 0.4 * wave)
                        .opacity(0.35 + 0.65 * wave)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
