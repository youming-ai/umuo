import CoreGraphics
import Foundation

/// 浮窗的几何与外观规则。纯函数：坐标、屏幕、系统外观都由调用方读好传进来，才能测。
enum PanelRules {
    /// 弹出时的初始尺寸（随后按内容调高度）；最小 320×150，防止被拖成一条缝。
    static let initialSize = CGSize(width: 520, height: 340)
    static let minSize = CGSize(width: 320, height: 150)
    /// 左右布局的窗口宽度：两栏各约 300pt，正文一行能放下十几个汉字。
    static let sideBySideWidth: CGFloat = 680
    /// 窗口窄于这个宽度时，左右布局也改成上下排：每栏太窄，一行只剩几个字。
    static let sideBySideMinWidth: CGFloat = 560
    /// 按内容长高的上限：屏幕可见高度的这个比例，再多就在窗口里滚动。
    static let maxHeightRatio: CGFloat = 0.7

    /// 按内容调整后的窗口位置与大小（AppKit 屏幕坐标）。
    /// - `contentHeight`：窗口要完整放下内容所需的高度（视图同一轮布局里的整体高 − 滚动区可见高 + 内容高）。
    /// - `growsUp`：浮窗在光标上方时固定底边向上长，不盖住选区；否则固定顶边向下长。
    /// 高度夹在下限与「固定边到屏幕边缘的空间、可见高度 × `maxHeightRatio`」之间；宽度放不下时整窗左移。
    static func fittedFrame(current: CGRect, width: CGFloat, contentHeight: CGFloat, visible: CGRect,
                            growsUp: Bool) -> CGRect
    {
        let room = growsUp ? visible.maxY - current.minY : current.maxY - visible.minY
        let ceiling = min(visible.height, max(minSize.height, min(room, visible.height * maxHeightRatio)))
        let height = min(max(contentHeight.rounded(.up), minSize.height), ceiling)
        let width = min(max(width, minSize.width), visible.width)
        var frame = CGRect(x: current.minX, y: growsUp ? current.minY : current.maxY - height,
                           width: width, height: height)
        if frame.maxX > visible.maxX { frame.origin.x = visible.maxX - width }
        frame.origin.x = max(frame.origin.x, visible.minX)
        frame.origin.y = min(max(frame.origin.y, visible.minY), max(visible.minY, visible.maxY - height))
        return frame
    }
    /// 浮窗左上角相对鼠标的偏移（14, 18），屏幕坐标向下为正。
    static let cursorOffset = CGSize(width: 14, height: 18)

    /// 先选光标一侧；两边都放不下初始尺寸时，使用较宽裕的一侧并缩短窗口。
    static func placement(mouse: CGPoint, size: CGSize, visible: CGRect) -> (frame: CGRect, growsUp: Bool) {
        let belowAnchor = min(max(mouse.y - cursorOffset.height, visible.minY), visible.maxY)
        let aboveAnchor = min(max(mouse.y + cursorOffset.height, visible.minY), visible.maxY)
        let below = belowAnchor - visible.minY
        let above = visible.maxY - aboveAnchor
        let growsUp = below < size.height && above > below
        let available = growsUp ? above : below
        let height = min(visible.height, max(minSize.height, min(size.height, available)))
        let width = min(size.width, visible.width)
        let x = min(max(mouse.x + cursorOffset.width, visible.minX), visible.maxX - width)
        let anchorY = growsUp ? aboveAnchor : belowAnchor - height
        let y = min(max(anchorY, visible.minY), visible.maxY - height)
        return (CGRect(x: x, y: y, width: width, height: height), growsUp)
    }
}

/// 快捷键触发的先后：取词是阻塞的（⌘C 降级最长约 1 秒），先按的键可能后取完。
///
/// 每次按键 `begin` 拿一个序号；取完时只有仍是最新的那次才显示浮窗、开始翻译。
/// 更新的浮窗内容（截图翻译、引导翻译）或用户按 Esc 时 `invalidate`：还没取完的旧按键一律作废——
/// 否则它会把浮窗挪走、把归属换成此刻的前台应用（「替换原文」就可能写进第三个应用），或把刚收起的浮窗又弹出来。
struct TriggerGate {
    private(set) var latest = 0

    mutating func begin() -> Int {
        latest += 1
        return latest
    }

    mutating func invalidate() { latest += 1 }

    func isCurrent(_ sequence: Int) -> Bool { sequence == latest }
}

/// 翻译浮窗的布局（设置 `panelLayout`）。认不出来的值（手改配置、旧版本没有这一项）按左右布局。
enum PanelLayout: String, CaseIterable, Sendable {
    case sideBySide
    case stacked

    init(raw: String?) { self = raw.flatMap(Self.init(rawValue:)) ?? .sideBySide }

    init(settingsJson: String?) {
        let object = settingsJson?.data(using: .utf8)
            .flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        self.init(raw: object?["panelLayout"] as? String)
    }

    var titleKey: String { "prefs.general.panelLayout.\(rawValue)" }

    /// 这一次是否真的左右排：有原文、不是查词、窗口够宽才排两栏，否则上下排。
    static func showsSideBySide(_ layout: PanelLayout, hasSource: Bool, wordMode: Bool, width: CGFloat) -> Bool {
        layout == .sideBySide && hasSource && !wordMode && width >= PanelRules.sideBySideMinWidth
    }

    /// 这一次弹出的窗口宽度：要排两栏时用左右布局的宽度，否则用默认宽度。
    static func width(_ layout: PanelLayout, hasSource: Bool, wordMode: Bool) -> CGFloat {
        layout == .sideBySide && hasSource && !wordMode ? PanelRules.sideBySideWidth : PanelRules.initialSize.width
    }
}
