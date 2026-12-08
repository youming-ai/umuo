import AppKit
import SwiftUI

/// 外观（PRD §7.3：浅色 / 深色 / 跟随系统）。通过 `NSAppearance` 统一系统控件和「增强对比度」。
///
/// 主题存在设置文件里（`settings.json` 的 `theme`），所有窗口看到的是同一套。旧版的 `highContrast` 与认不出的值按「跟随系统」处理。
enum ThemeChoice: String, CaseIterable, Sendable {
    case system, light, dark

    /// 设置页的选项名。
    var titleKey: String { "prefs.theme.\(rawValue)" }

    /// 设置值 → 应用外观；nil = 跟随系统。
    static func appearanceName(_ choice: String?) -> NSAppearance.Name? {
        switch ThemeChoice(rawValue: choice ?? "") {
        case .light: .aqua
        case .dark: .darkAqua
        case .system, nil: nil
        }
    }

    /// 按设置切换整个应用的外观。设置载入与每次保存后调用；各窗口不再单独指定配色。
    @MainActor
    static func apply(settingsJson: String?) {
        let choice = settingsJson.flatMap(JSONValue.object(json:))?["theme"]?.stringValue
        NSApp.appearance = appearanceName(choice).flatMap(NSAppearance.init(named:))
    }
}

extension View {
    /// 浮动面板的底板：macOS 26 使用 Liquid Glass，更早系统由 `FloatingPanelChrome` 提供材质。
    /// 内容铺满窗口，圆角与裁切交给系统窗口外壳，避免再叠一套不匹配的圆角。
    @ViewBuilder
    func floatingSurface() -> some View {
        modifier(FloatingSurface())
    }

    /// 窗口根视图统一用咖啡色作强调色（开关、选中、链接、按钮）；增强对比度时回落系统强调色。
    func coffeeTint() -> some View {
        modifier(CoffeeTint())
    }
}

private struct CoffeeTint: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        content.tint(CoffeeColor.buttonTint(in: scheme, contrast: contrast))
    }
}

private struct FloatingSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let paper = CoffeeColor.paper(in: scheme, contrast: contrast)
        let tinted = content
            .coffeeTint()
            .background(paper.opacity(contrast == .increased || reduceTransparency ? 1 : 0.92))
        if #available(macOS 26.0, *) {
            tinted.glassEffect(.regular, in: Rectangle())
        } else {
            tinted
        }
    }
}

/// 官网的暖纸咖啡色：客户端唯一一组自定义颜色，全部定义在这里。
/// 增强对比度时回落系统色；其余地方仍用系统语义色。
///
/// 例外：App 级强调色（侧栏选中、焦点环、选中文字、复选框这些不认 `.tint` 的系统绘制处）只能放在
/// 资源目录里，见 `packaging/Assets.xcassets/AccentColor.colorset`，色值与下面 `buttonTint` 保持一致
/// （深色 #B07852：白字与深色底的对比度都和系统深色蓝相当）。改色后用 Xcode 重编并提交 `packaging/Assets.car`：
/// `xcrun actool apps/macos/packaging/Assets.xcassets --compile apps/macos/packaging --platform macosx
///  --minimum-deployment-target 14.0 --output-partial-info-plist /dev/null`
enum CoffeeColor {
    /// 浮窗底色。
    static func paper(in scheme: ColorScheme, contrast: ColorSchemeContrast) -> Color {
        guard contrast != .increased else { return Color(nsColor: .windowBackgroundColor) }
        return scheme == .dark
            ? Color(red: 34 / 255, green: 27 / 255, blue: 23 / 255)
            : Color(red: 244 / 255, green: 236 / 255, blue: 225 / 255)
    }

    /// 浮窗内阅读区底色。
    static func readingSurface(in scheme: ColorScheme, contrast: ColorSchemeContrast) -> Color {
        guard contrast != .increased else { return Color(nsColor: .textBackgroundColor) }
        return scheme == .dark
            ? Color(red: 41 / 255, green: 32 / 255, blue: 27 / 255)
            : Color(red: 252 / 255, green: 249 / 255, blue: 245 / 255)
    }

    /// 强调色，与 App 级强调色（`Assets.xcassets/AccentColor`）取同一组值，系统绘制处和 SwiftUI 控件才是同一个咖啡色。
    static func buttonTint(in scheme: ColorScheme, contrast: ColorSchemeContrast) -> Color? {
        guard contrast != .increased else { return nil }
        return scheme == .dark
            ? Color(red: 176 / 255, green: 120 / 255, blue: 82 / 255)
            : Color(red: 126 / 255, green: 82 / 255, blue: 54 / 255)
    }

    static func secondaryText(in scheme: ColorScheme, contrast: ColorSchemeContrast) -> Color {
        guard contrast != .increased else { return .primary }
        return scheme == .dark
            ? Color(red: 160 / 255, green: 138 / 255, blue: 121 / 255)
            : Color(red: 125 / 255, green: 98 / 255, blue: 82 / 255)
    }
}
