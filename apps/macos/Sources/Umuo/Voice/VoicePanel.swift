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
    static let bottomInset: CGFloat = 96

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

    /// 内容变了（换阶段、进度条出现）就按内容重新定高，底边不动。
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

    private func fit(reposition: Bool) {
        let capsule = Self.isCapsule(model.phase, preparingEngine: model.preparingEngine)
        let width = capsule ? Self.capsuleSize.width : Self.width
        let height = capsule ? Self.capsuleSize.height : Self.fittedHeight(hosting)
        var frame = panel.frame
        if reposition {
            let mouse = NSEvent.mouseLocation
            let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
            let visible = screen?.visibleFrame ?? .zero
            frame.origin = CGPoint(x: visible.midX - width / 2, y: visible.minY + Self.bottomInset)
        } else {
            // 胶囊与卡片互换时保持水平居中、底边不动
            frame.origin.x = frame.midX - width / 2
        }
        frame.size = CGSize(width: width, height: height)
        panel.setFrame(frame, display: true)
    }

}

/// 浮层内容。全部用系统控件、语义颜色与文字样式。
struct VoiceOverlayView: View {
    @Bindable var model: VoiceOverlayModel
    var previewModelState: VoiceModelStore.State?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var t: Translate { model.t }
    private var modelState: VoiceModelStore.State { previewModelState ?? model.models.state }
    private var hidesModelProgress: Bool {
        guard case .needsModel = model.phase else { return false }
        return switch modelState {
        case .downloading, .verifying: true
        default: false
        }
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
        // 浮层不抢焦点：录音、处理、完成、失败各播报一次，读屏用户才知道进行到哪一步
        .onChange(of: title) { _, title in
            guard !title.isEmpty else { return }
            // 没交付、失败时连原因一起读：只读「未能输入」「失败」，读屏用户不知道为什么、下一步该做什么
            let reason = announcedReason.map { "\(title)。\($0)" } ?? title
            AccessibilityNotification.Announcement(reason).post()
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            VStack(alignment: .leading, spacing: 12) { content }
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
                .foregroundStyle(isListening ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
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
            .buttonStyle(.borderless).foregroundStyle(.secondary)
            .help(t("voice.close"))
        } else if isRecording, let since = model.recordingSince {
            TimelineView(.periodic(from: since, by: 1)) { context in
                Text(Self.elapsed(from: since, to: context.date))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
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
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .font(.callout)
        case .transcribing:
            if model.preparingEngine {
                Text(t("voice.preparingEngine")).font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case let .postProcessing(transcript):
            ResultText(text: transcript).foregroundStyle(.secondary)
        case let .delivering(text, _):
            ResultText(text: text)
        case let .undelivered(text, _, reason):
            Text(t(Self.refusalKey(reason))).font(.callout).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            ResultText(text: text)
            HStack {
                copyButton(text)
                Spacer()
                Text(t("voice.escHint")).font(.callout).foregroundStyle(.secondary)
            }
        case let .done(text, _, truncated):
            if truncated {
                Text(t("voice.truncated")).font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ResultText(text: text)
            HStack {
                copyButton(text)
                if truncated {
                    PanelButton(t("voice.retry"), bordered: true) { model.onRetry?() }
                }
                Spacer()
                Text(t("voice.escHint")).font(.callout).foregroundStyle(.secondary)
            }
        case let .failed(failure, transcript):
            // 页头已是警告图标，这里只放说明文字，不再叠一个红色警告符号
            Text(t(Self.messageKey(failure.kind))).font(.callout)
                .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            if failure.kind == .postProcess, !failure.detail.isEmpty {
                // Rust 给的具体原因（Key、网络、供应商……）
                ResultText(text: failure.detail, font: .callout).foregroundStyle(.secondary)
            }
            if let transcript {
                ResultText(text: transcript).foregroundStyle(.secondary)
                HStack {
                    copyButton(transcript, title: t("voice.copyTranscript"))
                    if failure.kind == .postProcess {
                        PanelButton(t("voice.retry"), bordered: true) { model.onRetry?() }
                    }
                }
            }
            if failure.kind == .micPermissionDenied {
                Button(t("voice.openMicSettings")) { model.onOpenMicSettings?() }
            }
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
        case .idle, .cancelled: ""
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

/// 可选中、可滚动的结果文本。
private struct ResultText: View {
    let text: String
    var font: Font = .body

    var body: some View {
        ScrollView {
            Text(text)
                .font(font).lineSpacing(4)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: 160)
        .fixedSize(horizontal: false, vertical: true)
        .readingSurface()
    }
}

/// 首次使用：下载语音模型（PRD §7.4：进度、取消、错误与重试）。
private struct VoiceModelSection: View {
    let model: VoiceOverlayModel
    let state: VoiceModelStore.State

    private var t: Translate { model.t }
    private var store: VoiceModelStore { model.models }

    var body: some View {
        switch state {
        case .missing:
            Text(t("voice.model.needed", ["size": Self.megabytes(store.spec.sizeBytes)]))
                .fixedSize(horizontal: false, vertical: true)
            Button(t("voice.model.download")) { store.download() }
                .buttonStyle(.borderedProminent)
        case let .downloading(received, total):
            let fraction = min(max(Double(received) / Double(max(total, 1)), 0), 1)
            let amount = t("voice.model.progress", ["received": Self.megabytes(received), "total": Self.megabytes(total)])
            let percentage = fraction.formatted(.percent.precision(.fractionLength(0)).locale(Locale(identifier: t.locale.rawValue)))
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(amount).font(.callout)
                    Spacer(minLength: 8)
                    Text(percentage).font(.headline).fixedSize()
                }
                .monospacedDigit()
                .accessibilityHidden(true)
                ProgressView(value: fraction)
                    .accessibilityLabel(amount)
                    .accessibilityValue(percentage)
            }
            .padding(12)
            .readingSurface()
            HStack {
                Spacer()
                Button(t("voice.model.cancelDownload")) { store.cancel() }
                    .buttonStyle(.bordered)
                    .floatingControl("voice.cancelDownload")
            }
        case .verifying:
            ProgressView().progressViewStyle(.linear)
            Text(t("voice.model.verifying")).font(.callout).foregroundStyle(.secondary)
        case .ready:
            Text(model.hotkeyLabel.map { t("voice.model.ready", ["hotkey": $0]) } ?? t("voice.model.readyNoHotkey"))
                .fixedSize(horizontal: false, vertical: true)
        case let .failed(failure):
            Text(t(Self.failureKey(failure))).fixedSize(horizontal: false, vertical: true)
            Button(t("voice.model.retry")) { store.download() }
        }
    }

    static func megabytes(_ bytes: Int64) -> String {
        String(format: "%.0f MB", Double(bytes) / 1_000_000)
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

/// 录音波形：每帧读最近的电平（`VoiceLevel`），一格一根竖条，新的在右。减少动态效果时降到每秒几帧。
struct VoiceWaveform: View {
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 0.25 : 1.0 / 30)) { _ in
            let levels = VoiceLevel.shared.recent()
            HStack(spacing: 2) {
                ForEach(levels.indices, id: \.self) { index in
                    let level = CGFloat(levels[index])
                    // 安静时是一排低矮的竖条，说话时上下对称地长高、变实；两端渐隐，像声音从中间传出来
                    Capsule().fill(.tint)
                        .frame(width: 2.5, height: 3 + level * 15)
                        .opacity((0.35 + 0.65 * level) * Self.edgeFade(index, count: levels.count))
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: levels)
        }
        .accessibilityHidden(true)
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
