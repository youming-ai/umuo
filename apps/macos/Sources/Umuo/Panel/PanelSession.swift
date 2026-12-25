import Foundation
import Observation
import UmuoCore

/// 浮窗往外要做的事：Engine、剪贴板、朗读、写回、别的窗口。正式实现是 `PanelController`（Engine 与 AX 一律在后台调），
/// 测试换成只记调用的假实现——浮窗的交互规则因此不用真窗口、真 Engine 就能测。
@MainActor
protocol PanelBackend: AnyObject {
    /// 开始一次翻译（重试、OCR 改原文重译）。事件经 sink 回到 `PanelSession.apply`。
    func translate(_ request: TranslateRequest)
    /// Esc：取消浮窗当前这次请求（只是浮窗，别的窗口不受影响）。
    func cancelTranslation()
    /// 按当前钉住与请求状态同步全局 Esc 热键（钉住且空闲时释放全局 Esc，免得吞掉别的应用的按键）。
    func syncEscape()
    /// 用户收起（Esc、✕）：还在取词的按键一并作废。
    func hidePanel()
    /// 自动收起：只收窗口，不作废按键。
    func autoHidePanel()
    /// 作废还在取词的按键：取完后不再弹出浮窗、不再开始翻译。
    func abandonPendingTrigger()
    /// 复制到剪贴板。失败返回给用户看的话。
    func copy(_ text: String) async -> String?
    func speak(_ text: String)
    func stopSpeaking()
    /// 替换原文。成功为 nil，失败返回原因（已是完整的一句，例如「写回原文失败：…」）。
    /// `original`：这次翻译的原文，写入前核对选区还是它。
    func replace(_ text: String, original: String, owner: String?, target: String) async -> String?
    /// 「在撰写窗打开」。`owner` 是浮窗归属的源应用：撰写窗 ⌘⇧Enter 要优先粘回那里（`ComposeRules.ownerForCaller`）。
    func openCompose(text: String, translation: String?, owner: String?)
    func openSettings()
    func openSystemSettings(_ permission: PermissionKind)
}

extension PanelBackend {
    func syncEscape() {}
    func abandonPendingTrigger() {}
}

/// 浮窗的视图模型：翻译状态（`PanelModel`）之外，窗口自己的那些一次性状态——钉住、提示、OCR 的可改原文、
/// 这次翻译属于哪个应用。收藏与临时换模型已退出（第四批精简）。
///
/// 只在 MainActor 上改；要等的操作（复制、替换）由 backend 在后台做完再回来。
@MainActor @Observable
final class PanelSession {
    let model = PanelModel()
    var state: PanelState { model.state }

    /// 钉住是**运行时窗口状态**，不是设置项：它描述「这一个浮窗现在要不要赖着不走」，重启后回到默认。
    var pinned = false
    /// 一次性提示（替换结果、操作失败的原因）。下一次 start 清掉。
    var actionNotice: String?
    /// 许可证门控拦下了刚才的操作：说明原因与去处，不动正在看的译文。下一次 start 或放行时清掉。
    var licenseBlock: LicenseBlock?
    /// 复制成功的那一次结果：按钮显示「已复制」；换了结果（新请求、重译）自然失效。
    var copiedRequestId: UInt64?
    /// 刚复制的是哪段译文：多目标语言时每段各有复制按钮，只给被复制的那段打勾。nil = 主译文。
    var copiedText: String?
    var copied: Bool { canCopy && copiedRequestId == state.requestId && (copiedText ?? state.primaryText) == state.primaryText }
    /// 某段译文是否刚被复制过（同一次请求里）。
    func isCopied(_ text: String) -> Bool { copiedRequestId == state.requestId && (copiedText ?? state.primaryText) == text }
    /// OCR 结果窗的原文可以改了再翻（PRD §5.5）。识别错字是常态，逼用户重新框选一次是最没必要的摩擦。
    var draft = ""
    /// 非 OCR 的原文默认只显示三行；长原文要能展开看全，才能和译文逐句对照。每次新的翻译开始时收回。
    var sourceExpanded = false
    /// 原文在三行内放不下（由视图实测后写回），只有这时才给「展开原文」。
    var sourceTruncated = false
    /// 这次翻译属于哪个前台应用（pid）。看门狗据此判断用户是否切走；「替换原文」写回它。
    /// 本应用自己的 pid = 没有源应用（截图 OCR）。nil = 还没取到，看门狗不收起。
    var owner: String?
    var writeTarget: String?
    var locale: AppLocale = .source
    /// 内容在窗口里滚动（窗口到了最大高度放不下，或用户调过大小），这时才显示滚动条。
    /// 窗口还在跟着内容长高时，新文字会先超出一瞬、再等窗口长高：这时显示滚动条，「始终显示滚动条」下
    /// 它会挤窄文字区，整段译文先重排变窄、窗口长高后又排回去，看起来就是文字在来回跳。由窗口宿主写回。
    var scrollsInPlace = false
    /// 滚动区的尺寸（视图量到后写回）：宽度决定排不排两栏，只在窗口宽度变了时才变，不会自激。
    private(set) var viewport: CGSize = .zero
    /// 内容高与整个浮窗内容的高：只交给窗口宿主，视图不读，所以不进观察。
    @ObservationIgnored private var contentHeight: CGFloat = 0
    @ObservationIgnored private var rootHeight: CGFloat = 0
    /// 量到新尺寸后回调窗口宿主：完整放下内容所需的高度（整体高 − 滚动区可见高 + 内容高）。
    /// 三个值都来自同一轮布局，不能拿它们去减窗口当前的高度：窗口刚改过、布局还没跟上时会越算越小。
    @ObservationIgnored var onNeededHeight: ((CGFloat) -> Void)?

    func measuredContent(_ height: CGFloat) {
        contentHeight = height
        reportNeededHeight()
    }

    func measuredViewport(_ size: CGSize) {
        if viewport != size { viewport = size }
        reportNeededHeight()
    }

    func measuredRoot(_ height: CGFloat) {
        rootHeight = height
        reportNeededHeight()
    }

    private func reportNeededHeight() {
        guard rootHeight > 0, viewport.height > 0 else { return }
        onNeededHeight?(rootHeight - viewport.height + contentHeight)
    }
    var t: Translate { Translate(locale: locale) }
    /// 「替换原文」正在后台写回：期间不让再点（双击会把译文插两遍）。
    private(set) var replacing = false
    /// 已经替换成功的那次请求：同一份译文只写回一次，再点就是重复插入。
    private(set) var replacedRequestId: UInt64?
    /// 划词 / 原地替换取完词、已开始翻译，还没等到它的 Start 的那次请求（按键时登记的 id）。
    /// 这期间浮窗挂着上一次的结果，归属却已换成这次的应用：不能拿旧译文去替换。
    var pendingStart: UInt64?

    weak var backend: PanelBackend?

    init(backend: PanelBackend? = nil) {
        self.backend = backend
    }

    // MARK: - 事件

    /// Engine 推来的事件。被当作过期事件丢掉时返回 false。
    @discardableResult
    func apply(route: Route, event: TranslateEvent) -> Bool {
        apply(PanelAction(route: route, event: event, t: t))
    }

    @discardableResult
    func apply(_ action: PanelAction) -> Bool {
        guard model.apply(action) else { return false }
        if let pending = pendingStart, state.requestId >= pending { pendingStart = nil }
        if case let .start(start) = action { started(start) }
        // 流式翻译被取消并重置回 idle（且没有等待新请求接棒）时自动收起浮窗，避免在屏幕上留一张空白卡片。
        // 取消它的可能正是新按键，此时还在取词：不能用 `hidePanel`，那会把新按键一起作废。
        if case .cancelled = action, state.status == .idle, !awaitingStart {
            backend?.autoHidePanel()
        }
        backend?.syncEscape()
        return true
    }

    /// 一次新的结果开始了：可改的原文换成这次的，上一次的提示清掉。
    private func started(_ start: PanelStart) {
        draft = start.text
        actionNotice = nil
        licenseBlock = nil
        sourceExpanded = false
        sourceTruncated = false
    }

    // MARK: - 能做什么（按钮的显示条件）

    /// 流式中途的半截译文不能拿去复制或替换（审查 M18）；出错时的译文可能是上一段的残留（审查 M15）。
    var canCopy: Bool { !state.primaryText.isEmpty && state.status != .streaming }
    /// 只写回一次：写回进行中、这次译文已替换过（包括静默替换已经自动写回的）都不再给。
    /// OCR 结果窗没有源应用（归属是本应用自己），没有原文可替换，也不给。
    var canReplace: Bool {
        writeTarget != nil && state.warning == nil && !awaitingStart
            && !state.primaryText.isEmpty && state.status == .done && state.mode != .ocr
            && !(state.mode == .silentReplace && state.replaced)
            && !replacing && replacedRequestId != state.requestId
    }
    /// 只有 OCR 结果窗的原文可编辑：划词路径里改原文没有意义（那段文字还在用户自己的文档里）。
    var editableSource: Bool { state.mode == .ocr }
    var canRetranslateDraft: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && draft != state.source
    }

    /// 有原文或主结果文本（译文或词卡）时才有朗读与相关操作。
    var hasContent: Bool { !state.source.isEmpty || !state.primaryText.isEmpty }

    /// 出错块里要不要给「打开模型设置」。
    var offersModelSettings: Bool {
        state.errorActions.contains(.openModelSettings)
    }

    var errorText: String? {
        guard state.status == .error else { return nil }
        if state.needsPermission, state.error?.isEmpty ?? true { return t("panel.noPermission") }
        return state.error
    }

    // MARK: - 操作

    /// 是否需要全局拦截 Esc：未钉住时按 Esc 收起浮窗，翻译中（含等 Start）按 Esc 取消请求；
    /// 已钉住且不在流式请求中时不抢全局 Esc，避免吞掉其他前台应用的 Esc 或误关已钉住的浮窗。
    var capturesGlobalEscape: Bool { !pinned || inFlight }

    /// 还有没出结果的请求：流式中，或已开始翻译、Start 还没到（这时状态仍是上一次的）。
    var inFlight: Bool { state.status == .streaming || awaitingStart }
    /// 只认比当前状态新的请求：中途插进来的提示（`showNotice`）已占了更新的请求号时，旧的等待不再算数，
    /// 否则它永远等不到自己的 Start，Esc 就只会「取消」而收不起浮窗。
    private var awaitingStart: Bool { pendingStart.map { $0 > state.requestId } ?? false }

    /// 翻译中按 Esc = 取消请求；空闲时按 Esc = 收起浮窗。
    func escape() {
        if inFlight { backend?.cancelTranslation() } else { backend?.hidePanel() }
    }

    /// ✕：收起浮窗，并放弃还没出结果的这一次（取词中、等 Start、流式中）：用户关掉了，原地替换就不该再写回。
    /// 自动收起（切走、点到浮窗外面）不走这里：之后按的新快捷键还要照常弹出。
    func close() {
        backend?.abandonPendingTrigger()
        if inFlight { backend?.cancelTranslation() }
        backend?.hidePanel()
    }

    func togglePin() {
        pinned.toggle()
        backend?.syncEscape()
    }

    func copy() {
        guard canCopy else { return }
        copy(state.primaryText)
    }

    /// 复制任意一段译文（多目标语言时每段自己的复制按钮）。
    func copy(_ text: String) {
        guard !text.isEmpty else { return }
        let requestId = state.requestId
        Task {
            if let failure = await backend?.copy(text) {
                // 等剪贴板锁期间可能已换成新的译文：旧的失败不挂到新结果下面
                guard state.requestId == requestId else { return }
                actionNotice = failure
                copiedRequestId = nil
            } else {
                copiedRequestId = requestId
                copiedText = text
            }
        }
    }

    func speak(_ text: String) { backend?.speak(text) }
    func stopSpeaking() { backend?.stopSpeaking() }

    func replace() {
        guard canReplace, let backend, let writeTarget else { return }
        let text = state.primaryText
        let original = state.source
        let owner = owner
        let requestId = state.requestId
        replacing = true
        Task {
            let reason = await backend.replace(text, original: original, owner: owner, target: writeTarget)
            replacing = false
            // 写回期间浮窗已经换成了新的一次翻译：这条结果说的是旧译文，不能落在新译文上
            guard state.requestId == requestId else { return }
            if let reason {
                actionNotice = t("panel.replaceFailed", ["reason": reason])
            } else {
                replacedRequestId = requestId
                actionNotice = t("panel.replaced")
            }
        }
    }

    func openCompose() {
        backend?.openCompose(text: state.source, translation: state.primaryText, owner: owner)
    }

    func openSettings() { backend?.openSettings() }

    func openSystemSettings() {
        // 屏幕录制与辅助功能是两个不同的面板。送去错的那个，用户照做之后功能仍然不可用——比不提示更糟。
        backend?.openSystemSettings(state.permission == .screenRecording ? .screenRecording : .accessibility)
    }

    /// 出错块的「重试」：OCR 结果窗要保住 ocr 模式（审查 L21），划词路径与首次翻译一致。
    func retry() {
        if state.retranslateMode == .ocr {
            retranslate(state.source, mode: .ocr)
        } else {
            // `translate_text`：只查空白，原文原样交给流水线
            guard !state.source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                actionNotice = t("common.nothingToTranslate")
                return
            }
            if let request = Self.request(state.source, mode: nil, trim: false) { backend?.translate(request) }
        }
    }

    /// OCR 结果窗改了原文之后重译。带上 ocr 模式：否则重译结果回来时原文又变回只读——这个功能就只能用一次。
    func retranslateDraft() {
        guard canRetranslateDraft else { return }
        retranslate(draft, mode: .ocr)
    }

    private func retranslate(_ text: String, mode: PanelMode?) {
        guard let request = Self.request(text, mode: mode) else {
            actionNotice = t("common.nothingToTranslate")
            return
        }
        backend?.translate(request)
    }

    /// 浮窗发起的翻译请求：改过原文后重译（OCR 结果窗）交 trim 过的原文，重试划词时原样交出。
    /// 原文只有空白返回 nil。模式只放行 ocr 与划词（`PanelState.retranslateMode`）：静默替换与撰写有自己的入口，不该从浮窗重放。
    static func request(_ text: String, mode: PanelMode?, trim: Bool = true) -> TranslateRequest? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        return TranslateRequest(text: trim ? trimmed : text, mode: mode == .ocr ? .ocr : .selection, targetOverride: nil,
                                sourceOverride: nil, focusSource: nil)
    }
}

/// Engine 方法的失败给用户看的那句话（`EngineError` 的文案本来就是中文，原样显示）。
func userMessage(_ error: Error) -> String {
    switch error {
    case let EngineError.Open(message), let EngineError.InvalidSetting(message), let EngineError.Failed(message):
        message
    default:
        "\(error)"
    }
}
