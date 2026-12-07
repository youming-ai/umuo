import AppKit
import SwiftUI
import Testing
@testable import Umuo

// 快捷键冲突、外观与首次引导的纯规则。

private let t = Translate(locale: .zhCN)

@Suite("快捷键冲突")
struct HotkeyConflictTests {
    @Test func 修饰键别名与顺序不影响判定() {
        #expect(HotkeyConflict.normalize("Option+D") == "alt+keyd")
        #expect(HotkeyConflict.normalize("alt+d") == "alt+keyd")
        #expect(HotkeyConflict.normalize("Command+Shift+T") == "shift+cmd+keyt")
        #expect(HotkeyConflict.normalize("Shift+Cmd+T") == "shift+cmd+keyt")
        #expect(HotkeyConflict.normalize("  Option + D  ") == "alt+keyd")
        #expect(HotkeyConflict.normalize("ALT+SHIFT+C") == HotkeyConflict.normalize("alt + shift + c"))
        #expect(HotkeyConflict.normalize("") == "")
        #expect(HotkeyConflict.normalize("   ") == "")
    }

    @Test func 冲突检查与注册认同一套别名() {
        // 注册认 CommandOrControl（macOS 上即 ⌘），冲突检查也必须认：否则它占了 Spotlight 也不提示
        #expect(HotkeyConflict.check("CommandOrControl+Space", others: [])?.subject == "prefs.hotkey.sys.spotlight")
        // 注册不认的写法会回落默认键位：直接说认不出来，不当成 Cmd+D 的重复，也不报「缺修饰键」
        #expect(HotkeyConflict.check("Meta+D", others: [(label: "划词翻译", value: "Cmd+D")])?.kind == .unrecognized)
        #expect(HotkeyConflict.check("D+Alt", others: [])?.kind == .unrecognized)
        #expect(HotkeyConflict.check("Ctrl++D", others: [])?.kind == .unrecognized)
        // 首尾空白与注册一样先整体修剪：单键 F5 照样认得
        #expect(HotkeyConflict.check(" F5 ", others: [])?.kind != .unrecognized)
        // 解析得了但这台机器没有键码的键（F24）不算认不出来：那是注册失败，由 HotkeyCenter.failures 报
        #expect(HotkeyConflict.check("Alt+F24", others: [])?.kind != .unrecognized)
        let zh = Translate(locale: .zhCN)
        #expect(HotkeyEditor.warning(.init(kind: .unrecognized), zh)?.contains("默认快捷键") == true)
    }

    @Test func Alt与Option写法不同也认作同一个修饰键() {
        // 别名表要认 `alt`：否则 `Alt+Shift+T` 与 `Option+Shift+T` 归一化后不相等。
        #expect(HotkeyConflict.normalize("Alt+Shift+T") == HotkeyConflict.normalize("Option+Shift+T"))
    }

    private let others = [(label: "划词翻译", value: "Alt+D"), (label: "截图 OCR", value: "Alt+S")]

    @Test func 干净的组合与留空都没有冲突() {
        #expect(HotkeyConflict.check("Alt+R", others: others) == nil)
        #expect(HotkeyConflict.check("Cmd+Shift+J", others: others) == nil)
        #expect(HotkeyConflict.check("", others: others) == nil)
    }

    @Test func 与自己其它功能重复会被认出来且别名无关() {
        let conflict = HotkeyConflict.check("Option+D", others: others)
        #expect(conflict?.kind == .duplicate)
        #expect(conflict?.subject == "划词翻译")
    }

    @Test func 没有真正的修饰键会被拦下() {
        #expect(HotkeyConflict.check("D", others: others)?.kind == .noModifier)
        #expect(HotkeyConflict.check("Shift+D", others: others)?.kind == .noModifier)
    }

    @Test func 命中已知系统快捷键会说明那个功能是谁的() {
        let spotlight = HotkeyConflict.check("Cmd+Space", others: others)
        #expect(spotlight?.kind == .system)
        let zh = Translate(locale: .zhCN), en = Translate(locale: .en)
        #expect(HotkeyEditor.warning(spotlight, zh)?.contains("Spotlight 搜索") == true)
        #expect(HotkeyEditor.warning(spotlight, en)?.contains("Spotlight search") == true)
        let area = HotkeyConflict.check("Cmd+Shift+4", others: others)
        #expect(HotkeyEditor.warning(area, zh)?.contains("截取屏幕区域") == true)
    }

    @Test func 录键器录出的方向键组合也能认出系统快捷键() {
        // 录键器存的主键名是 `ArrowUp` 这类 W3C code，系统表写的是 `ctrl+up`：两边要归到同一个名字。
        let cases = [
            ("ArrowUp", "prefs.hotkey.sys.missionControl"), ("ArrowDown", "prefs.hotkey.sys.appWindows"),
            ("ArrowLeft", "prefs.hotkey.sys.spaceLeft"), ("ArrowRight", "prefs.hotkey.sys.spaceRight"),
        ]
        for (code, name) in cases {
            guard case let .combo(value) = HotkeyFormat.combo(from: .init(code: code, ctrl: true)) else {
                Issue.record("\(code) 录不出组合键")
                continue
            }
            #expect(HotkeyConflict.check(value, others: []) == .init(kind: .system, subject: name), "\(value)")
        }
    }

    @Test func 手写的键名别名与录键器的写法认作同一个键() {
        // settings.json 可以手写：`Up` / `Esc` 与 `ArrowUp` / `Escape` 解析成同一个键（Rust 的 normalizeCombo）
        #expect(HotkeyConflict.check("Ctrl+Up", others: [])?.subject == "prefs.hotkey.sys.missionControl")
        #expect(HotkeyConflict.check("Cmd+Alt+Escape", others: [])?.subject == "prefs.hotkey.sys.forceQuit")
        #expect(HotkeyConflict.check("Alt+Up", others: [(label: "划词翻译", value: "Alt+ArrowUp")])?.kind == .duplicate)
    }

    @Test func 系统表的每一条都是解析得了的键_且除强制退出外都录得出来() {
        let recordable = Set(HotkeyFormat.recordableKeys.map { HotkeyConflict.normalize("Ctrl+\($0)") })
            .map { $0.replacingOccurrences(of: "ctrl+", with: "") }
        for combo in HotkeyConflict.rawSystem.keys {
            #expect(HotkeyCombo.parse(combo) != nil, "\(combo) 解析不了")
            let main = HotkeyConflict.normalize(combo).split(separator: "+").last.map(String.init) ?? ""
            // 录键时 Esc 是结束录制，这一条只会来自手写的 settings.json
            if main == "escape" { continue }
            #expect(recordable.contains(main), "\(combo) 的主键录键器录不出来")
        }
    }

    @Test func 客户端自带的默认快捷键全部通过检查() {
        // 新增默认快捷键时如果撞了系统键或彼此重复，这里会亮。当前默认值取自 HotkeyCenter.table。
        let defaults = HotkeyCenter.table.map(\.fallback)
        for candidate in defaults {
            let rest = defaults.filter { $0 != candidate }.map { (label: $0, value: $0) }
            #expect(HotkeyConflict.check(candidate, others: rest) == nil, "\(candidate) 不该有冲突")
        }
    }

    @Test func 连按本身只有修饰键不报缺修饰键() {
        #expect(HotkeyConflict.check("Ctrl Ctrl", others: []) == nil)
    }

    @Test func 与别的功能的连按重叠时报重复() {
        #expect(HotkeyConflict.check("Ctrl Ctrl", others: [(label: "划词翻译", value: "RightCtrl RightCtrl")])
            == .init(kind: .duplicate, subject: "划词翻译"))
        #expect(HotkeyConflict.check("Alt Alt", others: [(label: "划词翻译", value: "Ctrl Ctrl")]) == nil)
    }
}

@Suite("外观（PRD §7.3）")
struct ThemeTests {
    /// App 级强调色在资源目录里，SwiftUI 的 tint 在 CoffeeColor：两边不一致时侧栏和开关会是两种咖啡色。
    @Test func 资源目录的强调色与CoffeeColor一致() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("packaging/Assets.xcassets/AccentColor.colorset/Contents.json")
        let json = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let colors = try #require(json["colors"] as? [[String: Any]])
        func hex(_ entry: [String: Any]) -> String {
            let c = (entry["color"] as? [String: Any])?["components"] as? [String: String] ?? [:]
            return ["red", "green", "blue"].map { (c[$0] ?? "").dropFirst(2) }.joined().uppercased()
        }
        func expected(_ scheme: ColorScheme) throws -> String {
            let color = try #require(CoffeeColor.buttonTint(in: scheme, contrast: .standard))
            let ns = try #require(NSColor(color).usingColorSpace(.sRGB))
            return [ns.redComponent, ns.greenComponent, ns.blueComponent]
                .map { String(format: "%02X", Int(($0 * 255).rounded())) }.joined()
        }
        let light = try #require(colors.first { $0["appearances"] == nil })
        let dark = try #require(colors.first { $0["appearances"] != nil })
        #expect(hex(light) == (try expected(.light)))
        #expect(hex(dark) == (try expected(.dark)))
    }

    @Test func 明选浅色深色_其余跟随系统() {
        #expect(ThemeChoice.appearanceName("light") == .aqua)
        #expect(ThemeChoice.appearanceName("dark") == .darkAqua)
        #expect(ThemeChoice.appearanceName("system") == nil)
    }

    @Test func 旧的高对比度与认不出来的值都跟随系统() {
        // 高对比度交给系统的「增强对比度」，不再有一套自己的配色
        for value in ["highContrast", "", "nonsense", nil] as [String?] {
            #expect(ThemeChoice.appearanceName(value) == nil)
        }
    }

    @Test func 选项只有三种且每个都有文案() {
        #expect(ThemeChoice.allCases.map(\.rawValue) == ["system", "light", "dark"])
        let en = Translate(locale: .en)
        for choice in ThemeChoice.allCases { #expect(en(choice.titleKey) != choice.titleKey) }
    }
}

private let fresh = OnboardingState()

@Suite("首次引导")
struct OnboardingTests {
    @Test func 五步与PRD一一对应() {
        #expect(OnboardingStep.allCases.map(\.rawValue) == ["welcome", "languages", "model", "permissions", "practice"])
    }

    @Test func 每一步的标题都走文案表() {
        let en = Translate(locale: .en)
        for step in OnboardingStep.allCases { #expect(en(step.titleKey) != step.titleKey) }
        #expect(en(OnboardingStep.welcome.titleKey) == "Welcome")
    }

    @Test func 前后步骤() {
        #expect(OnboardingStep.welcome.previous == nil)
        #expect(OnboardingStep.practice.next == nil)
        #expect(OnboardingStep.welcome.next == .languages)
        #expect(OnboardingStep.permissions.previous == .model)
        #expect(OnboardingStep.practice.index == 4)
    }

    @Test func 完成度() {
        #expect(OnboardingStep.welcome.isSatisfied(fresh))
        #expect(fresh.progress == (1, 5))
        var state = fresh
        state.targetLang = "zh-CN"
        #expect(OnboardingStep.languages.isSatisfied(state))
        state.targetLang = "   "
        #expect(!OnboardingStep.languages.isSatisfied(state))
        #expect(!OnboardingStep.model.isSatisfied(fresh))
        #expect(OnboardingStep.model.isSatisfied(OnboardingState(keyConfigured: true)))
        #expect(OnboardingStep.model.isSatisfied(OnboardingState(localModelFound: true)))
        // 屏幕录制只影响截图；因为用户暂时不想授权就卡住引导，是本末倒置。
        #expect(!OnboardingStep.permissions.isSatisfied(OnboardingState(screenRecordingGranted: true)))
        #expect(OnboardingStep.permissions.isSatisfied(OnboardingState(accessibilityTrusted: true)))
        // 配了连按键（默认 ⌃⌃）却缺输入监控：划词按了没反应，这一步不算完成
        #expect(!OnboardingStep.permissions.isSatisfied(OnboardingState(accessibilityTrusted: true, inputMonitoringReady: false)))
        #expect(OnboardingStep.practice.isSatisfied(OnboardingState(practiced: true)))
        let done = OnboardingState(targetLang: "zh-CN", keyConfigured: true, accessibilityTrusted: true,
                                   screenRecordingGranted: true, practiced: true)
        #expect(done.progress == (5, 5))
    }

    @Test func 有没有能用的引擎() {
        #expect(!fresh.hasUsableEngine)
        #expect(OnboardingState(keyConfigured: true).hasUsableEngine)
        #expect(OnboardingState(localModelFound: true).hasUsableEngine)
    }

    @Test func 引导写进设置的默认引擎() {
        #expect(Onboarding.engineForSavedKey(providerId: "anthropic", defaultModel: "claude-3-5-haiku-latest")
            == EngineChoice(providerId: "anthropic", model: "claude-3-5-haiku-latest"))
        #expect(Onboarding.engineForLocalModel("qwen2.5:7b", keyConfigured: false, requiresKey: true)
            == EngineChoice(providerId: "ollama", model: "qwen2.5:7b"))
        #expect(Onboarding.engineForLocalModel("qwen2.5:7b", keyConfigured: true, requiresKey: true) == nil)
        // 首选已是本机供应商时不覆盖用户挑的模型
        #expect(Onboarding.engineForLocalModel("qwen2.5:7b", keyConfigured: false, requiresKey: false) == nil)
    }
}
