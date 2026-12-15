import AppKit
import SwiftUI

/// 浮窗本体：真正的非激活 NSPanel（点按钮不抢走源应用的焦点）。
///
/// - `.nonactivatingPanel`：点它不会激活 umuo，用户的编辑焦点与选区留在原来的应用里——
///   按 ⌥D 是想看译文，不是想把焦点从正在写的文档里挪走；「替换原文」也因此通常不用先切回源应用。
/// - `becomesKeyOnlyIfNeeded`：点按钮不拿键盘焦点，只有点进文本框（OCR 结果的可改原文）才成为 key。
///   所以 Esc 不靠窗口收：浮窗可见期间由 `PanelController.armEscape` 注册成系统级热键；这里的 keyDown 只是兜底。
/// - 浮动层级、出现在所有桌面空间与全屏应用之上；不靠 `hidesOnDeactivate` 收起（umuo 本来就不在前台），
///   切走或点到外面时由 `PanelController` 的自动收起负责。
/// - 外壳是系统的（`FloatingPanelChrome`）：圆角、阴影、拖边缩放都由窗口框架负责，不再自己画。
final class PanelWindow: NSPanel {
    /// Esc 的兜底（只有浮窗是 key 时才收得到；平时走 `PanelController.armEscape` 的系统级热键）。
    var onEscape: (() -> Void)?

    init(rootView: some View) {
        super.init(contentRect: NSRect(origin: .zero, size: PanelRules.initialSize),
                   styleMask: FloatingPanelChrome.styleMask, backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        isReleasedWhenClosed = false
        minSize = PanelRules.minSize
        animationBehavior = .utilityWindow
        // 高度由 `PanelController.fit` 按内容显式调整（有上限，超出滚动），不让 SwiftUI 反向撑窗口
        FloatingPanelChrome.apply(to: self, rootView: rootView)
    }

    // OCR 结果的原文要能打字，所以能成为 key；主窗口永远不当。
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_: Any?) { onEscape?() }

    override func keyDown(with event: NSEvent) {
        // kVK_Escape：没有第一响应者时 cancelOperation 不一定走得到
        if event.keyCode == 53 { onEscape?() } else { super.keyDown(with: event) }
    }
}

/// header 的拖动区（PRD §5.2「可拖动」）：按下就交给系统拖整窗。里面的按钮叠在它上面，照常可点。
/// 窗口不设「整窗可拖」：那样选译文里的字会变成拖窗口。
struct WindowDragHandle: NSViewRepresentable {
    final class View: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
        override var mouseDownCanMoveWindow: Bool { true }
    }

    func makeNSView(context _: Context) -> View { View() }
    func updateNSView(_: View, context _: Context) {}
}

/// 鼠标进出检测。SwiftUI 的 `.onHover` 只在 App 处于前台时生效，而浮窗是非激活面板、弹出时用户还在别的 App 里，
/// 所以用 `.activeAlways` 的跟踪区域。垫在视图底下、不参与点击，上面的文字与按钮照常可选可点。
struct HoverTracker: NSViewRepresentable {
    let onChange: (Bool) -> Void

    final class View: NSView {
        var onChange: ((Bool) -> Void)?
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            trackingAreas.forEach(removeTrackingArea)
            addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                           owner: self))
        }
        override func mouseEntered(with _: NSEvent) { onChange?(true) }
        override func mouseExited(with _: NSEvent) { onChange?(false) }
        override func hitTest(_: NSPoint) -> NSView? { nil }
    }

    func makeNSView(context _: Context) -> View { View() }
    func updateNSView(_ view: View, context _: Context) { view.onChange = onChange }
}

/// 浮窗与撰写窗共用的系统外壳：带标题栏的面板，但标题栏透明、不显示标题与红绿灯，内容铺满整窗
/// （`.fullSizeContentView`）。这样圆角、阴影、四边拖动缩放都是窗口框架自己的，与系统面板一致。
///
/// macOS 26 的底板使用 `floatingSurface` 的 Liquid Glass；更早系统回落到 `NSVisualEffectView`。
/// 回落材质固定为 `.active`：这两个面板都是非激活的，跟随窗口状态会一直显示成非活动样式。
@MainActor
enum FloatingPanelChrome {
    static let styleMask: NSWindow.StyleMask = [.titled, .fullSizeContentView, .nonactivatingPanel, .resizable]

    /// 返回承载 SwiftUI 内容的视图：按内容定高的面板（语音浮层）拿它的 `fittingSize` 调窗口大小。
    @discardableResult
    static func apply(to window: NSPanel, rootView: some View, sizesToContent: Bool = false) -> NSView {
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.titlebarSeparatorStyle = .none
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            window.standardWindowButton(button)?.isHidden = true
        }
        window.isMovableByWindowBackground = false

        let hosting = NSHostingView(rootView: rootView.floatingSurface())
        // 固定尺寸窗口不反向协商大小；语音浮层按内容定高，需要保留真实的 fittingSize。
        hosting.sizingOptions = sizesToContent ? [.intrinsicContentSize] : []
        // 标题栏是透明的、内容从窗口顶边开始：不要标题栏高度的安全区，否则顶上空出一条
        hosting.safeAreaRegions = []
        let surface: NSView
        if #available(macOS 26.0, *) {
            window.backgroundColor = .clear
            window.isOpaque = false
            surface = NSView()
        } else {
            let material = NSVisualEffectView()
            material.material = .popover
            material.blendingMode = .behindWindow
            material.state = .active
            surface = material
        }
        // 由 AppKit 容器持有窗口尺寸，SwiftUI 只跟随容器铺满。
        // 即使 sizingOptions 为空，NSHostingView 直接作为 contentView 时仍可能在
        // windowDidLayout 中更新窗口高度，形成「改窗口 → 重新布局 → 再改窗口」的循环。
        window.contentView = surface
        hosting.frame = surface.bounds
        hosting.autoresizingMask = [.width, .height]
        surface.addSubview(hosting)
        return hosting
    }
}

// MARK: - 三个浮窗共用的内容部件（划词/OCR 浮窗、输入翻译窗、语音浮层）

extension View {
    /// 玻璃外壳里的阅读区用官网的暖纸色。文字沿用系统语义色。
    func readingSurface() -> some View {
        modifier(ReadingSurface())
    }

    /// 标出一个浮窗控件，供窗口自检（`PanelLayoutSelfTest`）核验它在最小尺寸、各语言下都还在窗口内。
    func floatingControl(_ identifier: String) -> some View {
        accessibilityIdentifier(identifier)
            .transformAnchorPreference(key: FloatingControlBounds.self, value: .bounds) { value, anchor in
                value[identifier] = anchor
            }
    }
}

private struct ReadingSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let color = CoffeeColor.readingSurface(in: scheme, contrast: contrast)
        let shape = RoundedRectangle(cornerRadius: 12)
        content
            .background(color, in: shape)
            .clipShape(shape)
            .overlay {
                if contrast == .increased {
                    shape
                        .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 1)
                        .allowsHitTesting(false)
                }
            }
    }
}

/// `floatingControl` 收集的控件布局边界。
struct FloatingControlBounds: PreferenceKey {
    static var defaultValue: [String: Anchor<CGRect>] { [:] }

    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, next in next }
    }
}
