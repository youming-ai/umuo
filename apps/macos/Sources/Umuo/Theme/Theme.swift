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
    /// 浮动面板的底板：macOS 26 使用 Liquid Glass，更早系统由 `FloatingPanelChrome` 提供材质；
    /// 开启「增强对比度」或「降低透明度」时跳过玻璃效果，回落不透明底板与系统边框。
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
        let solid = contrast == .increased || reduceTransparency
        let paper = CoffeeColor.paper(in: scheme, contrast: contrast)
        let base = content.coffeeTint()
        if solid {
            // 增强对比度或降低透明度时跳过 Liquid Glass，使用不透明底板与系统语义边框
            base
                .background(paper)
                .overlay {
                    Rectangle()
                        .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 1)
                        .allowsHitTesting(false)
                }
        } else if #available(macOS 26.0, *) {
            base
                .background(paper.opacity(0.84))
                .glassEffect(.regular, in: Rectangle())
        } else {
            base.background(paper.opacity(0.84))
        }
    }
}

/// 官网的暖纸咖啡色：客户端唯一一组自定义颜色，全部定义在这里。
/// 增强对比度时回落系统色；其余地方仍用系统语义色。
///
/// 例外：App 级强调色（侧栏选中、焦点环、选中文字、复选框这些不认 `.tint` 的系统绘制处）只能放在
/// 资源目录里，见 `packaging/Assets.xcassets/AccentColor.colorset`：
/// - 标准浅色 `#7E5236` / 标准深色 `#9A6542` 与下面 `buttonTint` 一致（深色白字对比度 4.87:1 ≥ WCAG AA 4.5:1，
///   在深色底 `#29201B` / `#221B17` / `#282828` 上均 ≥ 3.0:1）；
/// - 增强对比度浅色 `#5A361E`（对白底 10.60:1、浅纸面 10.10:1，兼顾白字与浅色背景）与
///   增强对比度深色 `#D8A37C`（对深纸面 `#29201B` 7.18:1、系统深色窗 `#1E1E1E` 7.50:1、黑字 9.45:1，
///   遵循 macOS 深色增强对比度将焦点环与强调色提亮的惯例）。
/// 改色后用 Xcode 重编并提交 `packaging/Assets.car`：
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
    /// 浅色 `#7E5236`（白字 6.67:1），深色 `#9A6542`（白字 4.87:1，满足 WCAG AA 4.5:1）。
    static func buttonTint(in scheme: ColorScheme, contrast: ColorSchemeContrast) -> Color? {
        guard contrast != .increased else { return nil }
        return scheme == .dark
            ? Color(red: 154 / 255, green: 101 / 255, blue: 66 / 255)
            : Color(red: 126 / 255, green: 82 / 255, blue: 54 / 255)
    }

    /// 暖纸阅读区上的强调文字与链接色：浅色 `#7E5236`（对 `#FCF9F5` 6.36:1），深色 `#D09972`（对 `#29201B` 6.44:1）；
    /// 增强对比度时回落 `Color.accentColor`（由 `AccentColor.colorset` 的高对比度项承接）。
    static func accentText(in scheme: ColorScheme, contrast: ColorSchemeContrast) -> Color {
        guard contrast != .increased else { return .accentColor }
        return scheme == .dark
            ? Color(red: 208 / 255, green: 153 / 255, blue: 114 / 255)
            : Color(red: 126 / 255, green: 82 / 255, blue: 54 / 255)
    }

    static func secondaryText(in scheme: ColorScheme, contrast: ColorSchemeContrast) -> Color {
        guard contrast != .increased else { return .primary }
        return scheme == .dark
            ? Color(red: 160 / 255, green: 138 / 255, blue: 121 / 255)
            : Color(red: 125 / 255, green: 98 / 255, blue: 82 / 255)
    }
}
