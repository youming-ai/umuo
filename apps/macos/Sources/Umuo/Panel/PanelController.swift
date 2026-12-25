import AppKit
import os
import SwiftUI
import UmuoCore

/// 浮窗的宿主：NSPanel 的显示、定位与收起，Engine 事件 → `PanelSession`，以及 `PanelBackend` 的正式实现。
///
/// 线程（ARCHITECTURE §2.3）：这个类在 MainActor 上；Engine 的同步方法、AX（取词、前台 pid、写回）、剪贴板互斥
/// 一律在 `Task.detached` 里做，结果再回主线程。Engine 的 sink 只把事件 `yield` 进 `AsyncStream`，
/// 这里在 MainActor 上逐个取出来交给 `PanelSession`——不 `DispatchQueue.main.sync`。
@MainActor
final class PanelController: PanelBackend {
    /// 浮窗的请求登记名（`umuo_app::translate::PANEL_SURFACE`）。
    nonisolated static let surface = "panel"
    /// 本应用自己的前台标识，与 `FrontmostApp.liveToken()` 同一口径（pid）。
    nonisolated static let ownToken = String(ProcessInfo.processInfo.processIdentifier)

    let session = PanelSession()
    unowned let app: AppModel
    private lazy var window: PanelWindow = {
        let window = PanelWindow(rootView: PanelView(session: session))
        window.onEscape = { [weak self] in self?.userEscape() }
        // 用户亲手拖过大小：这次显示期间不再按内容改高度，下次弹出再恢复
        NotificationCenter.default.addObserver(forName: NSWindow.didEndLiveResizeNotification, object: window,
                                               queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.userSized = true
                self?.session.scrollsInPlace = true
                self?.cancelPendingFit()
            }
        }
        return window
    }()

    /// 浮窗在光标上方（下方放不下时翻上去）：按内容长高时固定底边，不往下盖住选区。
    private var growsUp = false
    /// 这次显示期间用户拖过窗口大小。
    private var userSized = false
    /// 视图最近一次量到的「完整放下内容所需的窗口高度」。
    private var neededHeight: CGFloat = 0
    private var fitThrottle = PanelFitThrottle()
    private var fitWorkItem: DispatchWorkItem?
    private var lastSourceExpanded = false
    private var lastDraft = ""

    /// 每次显示加一：显示之后在后台取到的归属只认最新的那次显示。
    private var showGeneration = 0
    /// 划词 / 原地替换按键的先后（见 `TriggerGate`）。只在 MainActor 上读写。
    var triggers = TriggerGate()
    /// 截图翻译的框选（`screencapture -i`）正在进行：再按一次快捷键直接忽略，不再起第二个框选。只在 MainActor 上读写。
    var ocrInFlight = false {
        // 框选期间 Esc 要留给系统框选：浮窗认领着的话，第一下 Esc 只收起浮窗、作废这次截图，框完的结果被静默丢掉
        didSet { if ocrInFlight != oldValue, window.isVisible { syncEscape() } }
    }
    /// 看门狗的参照：浮窗出现时的前台应用（pid）。前台换成别的应用（不是它、也不是本应用）即收起。
    /// 划词与 PopClip 就是归属；截图翻译的归属是本应用自己（没有可替换的原文），参照另取当时的前台。
    /// nil = 还没取到，看门狗不收起。
    private var anchor: String?
    private var watchdog: Task<Void, Never>?
    /// 浮窗可见期间监听别的应用里的鼠标按下（点到浮窗外面即收起），收起时移除。
    private var outsideClicks: Any?
    /// 浮窗可见期间的 Esc（见 `armEscape`），与语音浮层共用一个注册者，按最近认领的一方路由。
    private var escape: EscapeRouter { app.escape }

    init(app: AppModel) {
        self.app = app
        session.backend = self
        session.onNeededHeight = { [weak self] height in
            guard let self else { return }
            self.neededHeight = height
            let userChanged = self.session.sourceExpanded != self.lastSourceExpanded
                || self.session.draft != self.lastDraft
            self.lastSourceExpanded = self.session.sourceExpanded
            self.lastDraft = self.session.draft
            self.scheduleFit(immediate: userChanged)
        }
    }

    // MARK: - 显示与收起

    /// 把浮窗放到鼠标旁边显示，并在后台记下「这次翻译属于哪个应用」（看门狗、替换原文用）。
    ///
    /// 归属**在显示之后**取：那是一次 AX 往返，只服务于 500 ms 一轮的看门狗，排在前面就是白白拖慢唤起。
    /// 取到之前先清空：清空 = 看门狗不收起；沿用上一次的归属的话，换了应用划词会被当场判成「切走」。
    func setWriteTarget(_ target: String?, owner: String?) {
        showGeneration += 1
        session.writeTarget = owner == nil ? nil : target
        session.owner = owner
        anchor = owner
    }

    /// `anchor`：原文在屏幕上的外框（AX 坐标）。给了且可用就贴着它的下方或上方放，否则放在鼠标旁。
    func showNearCursor(anchor: CGRect? = nil) {
        session.writeTarget = nil
        refreshAppearance()
        place(anchor: anchor.flatMap { rect in
            PanelRules.appKitRect(fromAX: rect, primaryHeight: NSScreen.screens.first?.frame.height ?? 0)
        })
        window.orderFrontRegardless()
        scheduleFit(immediate: true)
        syncEscape()
        startAutoHide()
        session.owner = nil
        sampleFrontmost(asOwner: true)
    }

    /// 截图翻译这类**不经划词**的入口：浮窗没开就开出来；已经开着就不挪位置（免得把用户正在看的浮窗拽到鼠标下）。
    ///
    /// 无论开没开，归属都重设为本应用自己：原文不来自任何应用，没有可替换的原文；
    /// 也不能沿用上一次划词的归属（「替换原文」会把 OCR 译文写进那个应用）。先写归属再显示。
    /// 切走即收起的参照另取显示之后的前台应用（`anchor`），与归属无关。
    /// `region`：截图翻译的框选区域（AppKit 坐标），浮窗没开时贴着它放。
    func ensureShown(region: CGRect? = nil) {
        session.writeTarget = nil
        // 浮窗换成了这次的内容：还没取完的划词按键不能再把它挪走、把归属改回某个应用
        triggers.invalidate()
        session.owner = Self.ownToken
        refreshAppearance()
        if !window.isVisible {
            place(anchor: region)
            window.orderFrontRegardless()
        }
        scheduleFit(immediate: true)
        syncEscape()
        startAutoHide()
        sampleFrontmost(asOwner: false)
    }

    /// 显示之后在后台取一次前台应用，记成看门狗的参照；`asOwner` 时同时记成归属。只认最新的那次显示。
    /// 取到之前参照为空（看门狗不收起）：沿用上一次的参照的话，换了应用唤起会被当场判成「切走」。
    private func sampleFrontmost(asOwner: Bool) {
        anchor = nil
        showGeneration += 1
        let generation = showGeneration
        Task.detached {
            let token = FrontmostApp.liveToken()
            await MainActor.run {
                guard self.showGeneration == generation else { return }
                self.anchor = token
                if asOwner { self.session.owner = token }
            }
        }
    }

    /// 用户收起（Esc、✕）：还没取完的按键一并作废，取完后不再把浮窗弹出来。
    func hidePanel() {
        triggers.invalidate()
        autoHidePanel()
    }

    /// 只收窗口，不碰按键：切走、点到外面、旧请求取消后的自动收起走这里——新按的快捷键还要照常弹出浮窗。
    func autoHidePanel() {
        cancelPendingFit()
        window.orderOut(nil)
        escape.release(.panel)
        stopAutoHide()
    }

    /// 按 `session.capturesGlobalEscape` 同步全局 Esc：未钉住或正在流式翻译时挂载，已钉住且空闲、或截图框选中时注销。
    func syncEscape() {
        guard window.isVisible, session.capturesGlobalEscape, !ocrInFlight else {
            escape.release(.panel)
            return
        }
        armEscape()
    }

    /// 浮窗可见期间把 Esc 注册成系统级热键（Carbon，无需 TCC 权限），收起时注销。
    ///
    /// 为什么不靠窗口的 keyDown：浮窗是非激活面板且 `becomesKeyOnlyIfNeeded`，弹出后、点按钮后都不是 key，
    /// Esc 根本到不了它——而 Esc 是取消流式翻译的唯一途径。
    /// 也不让浮窗在显示 / 点击时成为 key：「替换原文」的 ⌘V 兜底发往 HID，落在 key 窗口上，浮窗是 key 就粘进了自己。
    /// 代价：浮窗开着时 Esc 被它独占，不再送到源应用；收起即恢复。OCR 原文框是 key 时也先走这里，不会处理两次。
    /// 语音浮层同时可见时，Esc 给最近弹出的那一个（`EscapeRouter`）；注册不上时退回窗口自己的 keyDown。
    private func armEscape() {
        escape.claim(.panel) { [weak self] in
            guard let self else { return }
            // 系统级热键先于输入法拿到 Esc：OCR 原文框里正在组字（拼音、日文候选）时，这一下只取消组字
            if self.cancelComposition() { return }
            self.userEscape()
        }
    }

    /// 用户按了 Esc（取消翻译或收起浮窗）：还没取完的按键一并作废，免得取完后又把浮窗弹出来。
    private func userEscape() {
        triggers.invalidate()
        session.escape()
    }

    /// 浮窗是 key、第一响应者是正在组字的文本视图时，丢弃未上屏的组字（等同输入法自己处理 Esc），返回 true。
    private func cancelComposition() -> Bool {
        guard window.isKeyWindow, let view = window.firstResponder as? NSTextView, view.hasMarkedText() else {
            return false
        }
        view.inputContext?.discardMarkedText()
        // 输入法没有同步清掉时，自己把标记区换成空串
        if view.hasMarkedText() { view.insertText("", replacementRange: view.markedRange()) }
        return true
    }

    /// kVK_Escape
    nonisolated static let escapeKeyCode: UInt32 = 0x35

    /// 贴着原文放，没有原文外框时放到鼠标旁边。宽度按布局取（左右布局更宽），高度先给初始值，内容排好后由 `fit` 按内容调整。
    /// `rect`：原文外框（AppKit 坐标）。
    private func place(anchor rect: CGRect? = nil) {
        userSized = false
        session.scrollsInPlace = false
        cancelPendingFit()
        let mouse = NSEvent.mouseLocation
        let screens = NSScreen.screens
        let anchor = PanelRules.usableAnchor(rect, screens: screens.map(\.frame))
        let point = anchor.map { CGPoint(x: $0.midX, y: $0.midY) } ?? mouse
        let screen = screens.first { NSMouseInRect(point, $0.frame, false) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(origin: .zero, size: PanelRules.initialSize)
        let size = PanelRules.initialSize
        let placement = anchor.map { PanelRules.placement(anchor: $0, size: size, visible: visible) }
            ?? PanelRules.placement(mouse: mouse, size: size, visible: visible)
        growsUp = placement.growsUp
        window.setFrame(placement.frame, display: true)
    }

    /// 取消尚未执行的窗口高度调整，并重置节流状态。
    private func cancelPendingFit() {
        fitWorkItem?.cancel()
        fitWorkItem = nil
        fitThrottle.reset()
    }

    private func makeFitWorkItem() -> DispatchWorkItem {
        DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.fitWorkItem = nil
                let fitted = self.fit()
                self.fitThrottle.didFire(now: ProcessInfo.processInfo.systemUptime, fitted: fitted)
            }
        }
    }

    /// 视图在布局过程中回调尺寸：排到下一轮主线程再改窗口，不在 SwiftUI 布局当中改。
    /// 流式翻译期间按 `PanelFitThrottle.streamingInterval` 节流，避免每来一个增量都触发向上扩展的窗口抖动；
    /// 切到终态、展开原文或编辑 OCR 时立即取消延迟并调整到最终尺寸。
    private func scheduleFit(immediate: Bool = false) {
        let now = ProcessInfo.processInfo.systemUptime
        switch fitThrottle.request(streaming: session.state.status == .streaming, immediate: immediate, now: now) {
        case .coalesce:
            return
        case .immediate:
            fitWorkItem?.cancel()
            let item = makeFitWorkItem()
            fitWorkItem = item
            DispatchQueue.main.async(execute: item)
        case let .delay(delay):
            fitWorkItem?.cancel()
            let item = makeFitWorkItem()
            fitWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
        }
    }

    /// 按内容调窗口：高度放下全部内容（有上限，超出滚动），宽度随这次排不排两栏。
    /// 用户拖过大小、正在拖、窗口没显示时不动。返回值表示是否已按有效测量高度执行调整检查。
    @discardableResult
    private func fit() -> Bool {
        guard window.isVisible, !userSized, !window.inLiveResize, neededHeight > 0,
              let visible = window.screen?.visibleFrame else { return false }
        let current = window.frame
        let width = PanelRules.initialSize.width
        let frame = PanelRules.fittedFrame(current: current, width: width,
                                           contentHeight: neededHeight,
                                           visible: visible, growsUp: growsUp)
        let capped = PanelRules.isCapped(frame: frame, contentHeight: neededHeight)
        if session.scrollsInPlace != capped { session.scrollsInPlace = capped }
        guard abs(frame.height - current.height) >= 1 || abs(frame.width - current.width) >= 1 else { return true }
        window.setFrame(frame, display: true)
        return true
    }

    /// 每次显示时同步界面语言和布局设置；主题由 `ThemeChoice.apply` 设到整个应用上。
    private func refreshAppearance() {
        session.locale = app.locale
    }

    // MARK: - 自动收起（PRD §5.1：切走或点击外部即收起，可钉住）

    /// 浮窗可见期间的两路自动收起：切到别的应用（看门狗）、点到浮窗外面（全局鼠标监听）。
    /// 钉住时都不收起；截图框选进行中也不收起：框选的拖动与焦点变化不是用户要离开，收了就挡掉了正在等的识别结果。
    private func startAutoHide() {
        startWatchdog()
        guard outsideClicks == nil else { return }
        // 全局监听只收到发往别的应用的事件：点浮窗自己、撰写窗、设置窗都不会触发；鼠标事件不需要额外授权
        let mouseDown: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        outsideClicks = NSEvent.addGlobalMonitorForEvents(matching: mouseDown) { [weak self] _ in
            // 全局监听在主线程上回调
            MainActor.assumeIsolated {
                guard let self, self.autoHideAllowed else { return }
                self.autoHidePanel()
            }
        }
    }

    private func stopAutoHide() {
        watchdog?.cancel()
        watchdog = nil
        if let outsideClicks { NSEvent.removeMonitor(outsideClicks) }
        outsideClicks = nil
    }

    private var autoHideAllowed: Bool { window.isVisible && !session.pinned && !ocrInFlight }

    /// 「切走就收起」看门狗。
    ///
    /// 为什么轮询：浮窗不激活、不拿焦点，没有可靠的失焦事件；用户真正想表达的是「切到了别的应用」。
    /// 键盘切换（⌘Tab、Spotlight）没有鼠标点击，只能靠它。
    /// 500 ms 一次，**只在浮窗可见时才查**（收起时整个循环停掉）；前台 pid 是 AX 调用，后台取，
    /// 判据是 Rust 的 `should_auto_hide`（拿不到标识不收起、前台是自己不算切走）。
    private func startWatchdog() {
        guard watchdog == nil else { return }
        watchdog = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                // 控制器没了就结束循环，不再空转
                guard let self else { return }
                // 钉住时一定不收起：不必每 500 ms 做一次 AX 往返
                guard self.autoHideAllowed else { continue }
                let anchor = self.anchor
                let current = await Task.detached { FrontmostApp.liveToken() }.value
                // 取 pid 的这一会儿里浮窗可能已经换了参照、被钉住或开始框选：以最新的为准
                guard self.autoHideAllowed, anchor == self.anchor else { continue }
                if shouldAutoHide(pinned: self.session.pinned, anchor: anchor, current: current, own: Self.ownToken) {
                    self.autoHidePanel()
                }
            }
        }
    }

    // MARK: - 翻译与提示

    /// 浮窗没开时把它弹到鼠标旁，好说明为什么被拦下。测试换成空实现，不开窗口。
    lazy var showBlocked: @MainActor () -> Void = { [unowned self] in
        guard !window.isVisible else { return }
        // 浮窗收着、里面是上一次的结果：不和这次的说明混在一起
        if !session.inFlight { session.apply(.reset(requestId: nil)) }
        showNearCursor()
    }

    /// 许可证门控：被拦下时在浮窗里说明原因并返回 true。已经在流的翻译、正在看的译文都不动。
    func blockedByLicense() -> Bool {
        let block = app.licenseBlock()
        if block != nil {
            refreshAppearance()
            showBlocked()
        }
        session.licenseBlock = block
        return block != nil
    }

    /// 激活后收起到期说明；浮窗里没有别的内容就一起收起。
    func licenseRestored() {
        guard session.licenseBlock != nil else { return }
        session.licenseBlock = nil
        if session.state.status == .idle { hidePanel() }
    }

    /// 开始一次浮窗的翻译。`Engine.translateWithTicket` 是同步方法（核对凭据、交给运行时），在后台调；
    /// 事件按顺序进这次请求自己的 `AsyncStream`，在 MainActor 上逐个交给 session（它按 requestId 丢旧事件）。
    ///
    /// `ticketId`：划词与原地替换按下快捷键时 `beginRequest` 登记的那一次。带上它就沿用这张凭据
    /// （`translateWithTicket`），不再登记新的——取词慢的旧按键否则会后登记、拿到更大的 id，旧译文反而赢；
    /// 已被更新的请求顶掉时什么都不跑。重试、重译、截图翻译不带，在这里（主线程上、按调用顺序）登记新请求。
    ///
    /// 登记与取消（`cancelTranslation`）都在主线程上同步做：它们只是加锁改一张表。放进各自的后台任务就没有先后，
    /// Esc 之后立刻重试时，迟到的取消可能打掉新请求；连着两次重译，旧的一次也可能后登记而赢。
    func startTranslation(_ request: TranslateRequest, writeTarget: String? = nil, ticketId: UInt64? = nil,
                          completion: ((Result<Void, EngineError>) -> Void)? = nil) {
        guard let engine = app.engine else {
            showNotice(app.engineStatus, permission: nil)
            return
        }
        refreshAppearance()
        scheduleFit(immediate: true)
        let ticketId = ticketId ?? engine.beginRequest(surface: Self.surface)
        // 每条入口（重试、截图、引导练习、外部链接）都记下「等 Start」：否则 Start 到之前 Esc / ✕ 只收窗，请求照发照计费
        session.pendingStart = ticketId
        syncEscape()
        let (stream, continuation) = AsyncStream.makeStream(of: PanelStreamSink.Item.self)
        let sink = PanelStreamSink(continuation)
        Task {
            var outcome: Result<Void, EngineError>?
            for await item in stream {
                guard self.session.apply(route: item.route, event: item.event) else { continue }
                if self.session.state.status != .streaming {
                    self.scheduleFit(immediate: true)
                }
                guard completion != nil else { continue }
                switch item.event {
                case .done where !self.session.state.primaryText.isEmpty:
                    outcome = .success(())
                case .error:
                    if let message = self.session.errorText {
                        outcome = .failure(.Failed(message: message))
                    }
                default:
                    break
                }
            }
            if let completion {
                completion(outcome ?? .failure(.Failed(message: self.session.t("onboarding.practiceInterrupted"))))
            }
        }
        Task.detached {
            // 被顶掉了：收掉这个流，等事件的那个 Task 才会结束
            guard let handle = engine.translateWithTicket(request: request, ticketId: ticketId,
                                                          writeTarget: writeTarget, sink: sink)
            else { return sink.finish() }
            sink.attach(handle)
        }
    }

    /// 不经流水线的提示（取词失败、黑名单、缺权限、截图识别不到文字）：登记一次新请求（顶掉浮窗上还在流的旧翻译），
    /// 以这个 id 发一条错误，并把浮窗弹出来——用户按了快捷键就该在同一个地方看到结果。
    func showNotice(_ message: String, permission: PermissionKind?, actions: [SuggestedAction] = []) {
        guard let engine = app.engine else {
            session.apply(.error(PanelError(requestId: nil, message: message, actions: actions,
                                            needsPermission: permission != nil, permission: permission, source: nil)))
            showNearCursor()
            return
        }
        // 同步登记：与 `startTranslation` / `cancelTranslation` 保持按调用顺序
        let id = engine.beginRequest(surface: Self.surface)
        report(requestId: id, message: message, permission: permission, actions: actions)
        showNearCursor()
    }

    /// 以给定的请求 id 发一条错误（取词路径：id 是按快捷键时登记的那一次）。
    func report(requestId: UInt64, message: String, permission: PermissionKind?, actions: [SuggestedAction] = []) {
        session.apply(.error(PanelError(requestId: requestId, message: message, actions: actions,
                                        needsPermission: permission != nil, permission: permission, source: nil)))
        scheduleFit(immediate: true)
    }

    // MARK: - PanelBackend

    func translate(_ request: TranslateRequest) {
        guard !blockedByLicense() else { return }
        triggers.invalidate()
        startTranslation(request)
    }

    func abandonPendingTrigger() { triggers.invalidate() }

    func cancelTranslation() {
        guard let engine = app.engine else { return }
        // 同步取消：放进后台任务的话，Esc 后立刻重试，迟到的取消可能打掉新登记的请求
        engine.cancelSurface(surface: Self.surface)
    }

    func copy(_ text: String) async -> String? {
        // 拿剪贴板互斥锁：⌘C 取词降级的事务可能正在另一个线程上跑（最长约 1 秒），不在主线程上等
        let t = session.t
        return await Task.detached { Pasteboard.copy(text) }.value.map { t($0) }
    }

    /// 语言由 Rust 从文本推断，不由界面传：同一段文本在浮窗与撰写窗必须用同一个发音人。
    func speak(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        app.speech.speak(trimmed, language: detectLanguage(text: trimmed))
    }

    func stopSpeaking() { app.speech.stop() }

    func replace(_ text: String, original: String, owner: String?, target: String) async -> String? {
        let t = session.t
        return await Task.detached {
            Self.replaceSource(text, original: original, owner: owner, t: t, target: target)
        }.value
    }

    func openCompose(text: String, translation: String?, owner: String?) {
        app.openCompose(ComposePrefill(text: text, translation: translation, sourceOwner: owner))
    }

    func openSettings() { app.openSettings() }

    func openSystemSettings(_ permission: PermissionKind) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(permission.settingsPane)") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - 替换原文

    /// 把译文写回源应用的选区（PRD §5.2「替换原文（若源 App 可写）」）。同步阻塞，后台调。
    ///
    /// 守卫用**显示浮窗时记下的那个应用**：与静默翻译同一套保护，用户切走了就不写回。
    /// 浮窗是真·非激活面板，点按钮不会激活 umuo，所以通常直接走 `.write`；前台恰好是 umuo 自己的别的窗口时，
    /// 先把源应用切回前台、等焦点回来再写（`.refocus`）。
    ///
    /// 显示浮窗时没取到源应用（应用无响应、安全输入）就拒绝：没有可比对的标识，此刻的前台可能早已是别的应用。
    ///
    /// 前台查询、切前台、AX 与受控粘贴可注入：测试换成假的，不碰真实系统。
    nonisolated static func replaceSource(
        _ text: String, original: String, owner: String?, t: Translate, target: String,
        frontmost: () -> String? = FrontmostApp.liveToken,
        refocus: (String) -> Void = ReplaceSelection.refocus,
        probe: FocusedTextProbing = AXTextProbe(), paster: ControlledPaste = ControlledPaste()
    ) -> String? {
        switch planReplace(owner: owner, current: frontmost(), own: ownToken) {
        case .noSource: return t("requestError.no_source")
        case .unknownSource: return t("panel.replaceUnknownSource")
        case .refocus: if let owner { refocus(owner) }
        case .write: break
        }
        // 焦点没回来时守卫会如实拒绝（目标已改变），不会写到别处
        if replaceTargetError(owner: owner, current: frontmost()) != nil { return t("requestError.write_target_changed") }
        guard let owner else { return t("panel.replaceUnknownSource") }
        do {
            try ReplaceSelection.replace(text, original: original, owner: owner, target: target, probe: probe, paster: paster,
                                         frontmost: frontmost)
        } catch {
            return t("requestError.write_back_failed", ["detail": t(error.text)])
        }
        return nil
    }
}

/// 一次浮窗翻译的 sink：在 Rust 工作线程上只 `yield`，不碰主线程。
/// 主译文结束（Done / Error）且每段已宣告的附加译文都收尾之后才关这个流：关流会取消这次请求，
/// 主译文先完成时附加译文还在流。主译文出错直接关（附加译文随之取消）。流被提前终止（消费方没了）时同样取消。
final class PanelStreamSink: TranslateSink, @unchecked Sendable {
    struct Item: Sendable {
        let route: Route
        let event: TranslateEvent
    }

    private let continuation: AsyncStream<Item>.Continuation
    /// 句柄在 `Engine.translate` 返回之后才有；那之前流就结束了的话，拿到句柄当场取消。
    private let handle = OSAllocatedUnfairLock<(handle: RequestHandle?, terminated: Bool)>(initialState: (nil, false))
    /// 主译文是否已完成、还有哪几段附加译文没收尾。
    private let progress = OSAllocatedUnfairLock<(mainDone: Bool, openExtras: Set<UInt32>)>(initialState: (false, []))

    init(_ continuation: AsyncStream<Item>.Continuation) {
        self.continuation = continuation
        continuation.onTermination = { [handle] _ in
            let current = handle.withLock { state -> RequestHandle? in
                state.terminated = true
                return state.handle
            }
            current?.cancel()
        }
    }

    func attach(_ request: RequestHandle) {
        let terminated = handle.withLock { state -> Bool in
            state.handle = request
            return state.terminated
        }
        // 已经收到结束事件时取消是空操作（幂等）；消费方提前没了才真的有用
        if terminated { request.cancel() }
    }

    /// 没有请求可等（凭据已被顶掉）时收尾。
    func finish() { continuation.finish() }

    func onEvent(route: Route, event: TranslateEvent) {
        continuation.yield(Item(route: route, event: event))
        let ended = progress.withLock { state -> Bool in
            switch event {
            case .error: return true
            case .done: state.mainDone = true
            case let .extra(index, _, _, finished, _, _, _):
                if finished { state.openExtras.remove(index) } else { state.openExtras.insert(index) }
            case .start, .delta, .card: return false
            }
            return state.mainDone && state.openExtras.isEmpty
        }
        if ended { continuation.finish() }
    }
}

/// 浮窗高度调整的节流器：流式翻译期间按 `streamingInterval`（70 ms）合并高频窗口缩放，
/// 避免向上生长的浮窗随每个增量 token 抖动；进入终态、显式立即调整或用户展开/编辑时取消延迟立即排程。
struct PanelFitThrottle: Sendable {
    static let streamingInterval: TimeInterval = 0.07

    enum Decision: Equatable, Sendable {
        /// 立刻排到下一轮主线程执行（同时取消未到期的延迟任务）。
        case immediate
        /// 延迟指定秒数后执行。
        case delay(TimeInterval)
        /// 已有待执行的调整任务，本次直接合并。
        case coalesce
    }

    let interval: TimeInterval
    private(set) var lastFitTime: TimeInterval?
    private(set) var pendingImmediate = false
    private(set) var pendingDelayed = false

    init(interval: TimeInterval = Self.streamingInterval) {
        self.interval = interval
    }

    mutating func request(streaming: Bool, immediate: Bool = false, now: TimeInterval) -> Decision {
        if immediate || !streaming {
            pendingDelayed = false
            guard !pendingImmediate else { return .coalesce }
            pendingImmediate = true
            return .immediate
        }
        if pendingImmediate || pendingDelayed {
            return .coalesce
        }
        if let last = lastFitTime {
            let remaining = interval - (now - last)
            if remaining > 0 {
                pendingDelayed = true
                return .delay(remaining)
            }
        }
        pendingImmediate = true
        return .immediate
    }

    mutating func didFire(now: TimeInterval, fitted: Bool) {
        pendingImmediate = false
        pendingDelayed = false
        if fitted {
            lastFitTime = now
        }
    }

    mutating func reset() {
        pendingImmediate = false
        pendingDelayed = false
        lastFitTime = nil
    }
}
