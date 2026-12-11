import AppKit
import Testing
import UmuoCore
@testable import Umuo

@Suite("应用外壳")
@MainActor
struct AppShellTests {
    @Test func 只有正式客户端才注册全局快捷键() {
        let production = bundleId()
        // `.build/debug/Umuo` 没有 Info.plist：开发构建与正式安装版同开时不抢快捷键
        #expect(!HotkeyPolicy.shouldRegister(arguments: [], bundleIdentifier: nil, productionBundleId: production))
        #expect(!HotkeyPolicy.shouldRegister(arguments: [], bundleIdentifier: "com.example.other", productionBundleId: production))
        #expect(HotkeyPolicy.shouldRegister(arguments: [], bundleIdentifier: production, productionBundleId: production))
        #expect(HotkeyPolicy.shouldRegister(arguments: ["--hotkeys"], bundleIdentifier: nil, productionBundleId: production))
        #expect(!HotkeyPolicy.shouldRegister(arguments: ["--no-hotkeys"], bundleIdentifier: production,
                                             productionBundleId: production))
        #expect(!HotkeyPolicy.shouldRegister(arguments: ["--hotkeys", "--no-hotkeys"], bundleIdentifier: nil,
                                             productionBundleId: production))
    }

    @Test func 窗口还没建时核心功能与打开窗口都不崩() {
        // swift test 里的 AppModel 不调 start()：浮窗、撰写窗等都没建，快捷键与菜单进来只是什么都不做
        let model = AppModel(arguments: [], bundleIdentifier: nil)
        for action in HotkeyAction.allCases { model.perform(action) }
        model.openSettings()
        model.openHistory()
        model.openOnboarding()
        model.openCompose(ComposePrefill(text: "x", translation: nil, sourceOwner: nil))
        #expect(model.panel == nil && model.compose == nil)
    }

    @Test func 内核未就绪的提示按界面语言取() {
        let model = AppModel(arguments: [], bundleIdentifier: nil)
        #expect(model.engineStatus == model.t("app.engineStarting"))
        #expect(StringCatalog.main.entries["app.engineStarting"]?.values.count == AppLocale.allCases.count)
    }

    @Test func 测试进程里的AppModel不注册快捷键() {
        // swift test 的进程不是正式客户端：AppModel 默认就不该去抢用户的快捷键
        let model = AppModel(arguments: [], bundleIdentifier: nil)
        #expect(!model.registersHotkeys)
        #expect(model.hotkeys.registeredCombos == 0)
        model.settingsApplied(settingsJson: #"{"selectionHotkey":"Alt+D"}"#, hotkeysChanged: true)
        #expect(model.hotkeys.registeredCombos == 0)
    }

    @Test func 内核打不开也照样注册快捷键_按下时由各入口说明内核状态() {
        struct OpenFailed: Error, CustomStringConvertible { var description: String { "TLS 初始化失败" } }
        for result in [Result<Engine, Error>.failure(OpenFailed()), nil] {
            let model = AppModel(arguments: [], bundleIdentifier: nil)
            var registered: [[String: String]] = []
            model.registerHotkeys = { registered.append($0) }
            model.opened(result, settingsJson: nil)
            #expect(registered.count == 1)
            #expect(registered.first?["selectionHotkey"] == "Alt+D")
            #expect(registered.first?["silentReplaceHotkey"] == "Shift Shift")
            #expect(registered.first?["composeHotkey"] == "Alt+A")
            #expect(registered.first?["ocrHotkey"] == "Alt+S")
            #expect(registered.first?["voiceHotkey"] == "Fn")
            #expect(model.engine == nil)
            #expect(model.engineStatus != model.t("app.engineStarting"))
        }
    }

    @Test func 旧退役键位不进入全局注册计划() {
        let values = HotkeyCenter.values(settingsJson: #"{"selectionHotkey":"Ctrl Ctrl","silentReplaceHotkey":"Alt Alt","composeHotkey":"Alt+Cmd+A","ocrHotkey":"Alt+Cmd+O","compareHotkey":"Alt+Cmd+O","ocrSilentHotkey":"Ctrl Ctrl","speakHotkey":"Alt Alt","voiceTranslateHotkey":"RightCmd"}"#)
        let plan = HotkeyCenter.plan(values)
        #expect(plan.map(\.action) == [.selection, .silentReplace, .compose, .ocr])
        #expect(values["compareHotkey"] == nil)
        #expect(values["ocrSilentHotkey"] == nil)
        #expect(values["speakHotkey"] == nil)
        #expect(values["voiceTranslateHotkey"] == nil)
    }

    @Test func 清空的快捷键不进注册计划_缺字段回落兜底键() {
        let values = HotkeyCenter.values(settingsJson: #"{"selectionHotkey":"Ctrl Ctrl","silentReplaceHotkey":"","composeHotkey":"  ","ocrHotkey":"Alt+Cmd+O"}"#)
        // 不在计划里就不注册，`register` 也就不会把它记进失败清单
        #expect(HotkeyCenter.plan(values).map(\.field) == ["selectionHotkey", "ocrHotkey"])
        // 缺字段不等于清空
        #expect(HotkeyCenter.plan([:]).map(\.action) == [.selection, .silentReplace, .compose, .ocr])
        #expect(HotkeyCenter.isCleared(" ") && !HotkeyCenter.isCleared("Ctrl Ctrl") && !HotkeyCenter.isCleared("Ctrl+Foo"))
        #expect(HotkeyConflict.check("", others: [(label: "撰写", value: "")]) == nil, "两行都清空不算重复")
    }

    @Test func 设置JSON只取视图要的字段() {
        let object = JSONValue.object(json: #"{"theme":"dark","futureField":{"a":[1,true,null]}}"#)
        #expect(object?["theme"]?.stringValue == "dark")
        #expect(object.map(JSONValue.json).flatMap(JSONValue.object(json:)) == object)
        #expect(JSONValue.object(json: "[1]") == nil)
    }

    @Test func 暂停状态同步菜单栏按钮视觉与无障碍提示() {
        let zh = Translate(locale: .zhCN)
        let active = StatusButtonState.resolve(paused: false, t: zh)
        #expect(!active.appearsDisabled)
        #expect(active.toolTip == "umuo")
        #expect(active.accessibilityValue == nil && active.accessibilityHelp == nil)

        let pausedZh = StatusButtonState.resolve(paused: true, t: zh)
        #expect(pausedZh.appearsDisabled)
        #expect(pausedZh.toolTip == "umuo — \(zh("quick.pause"))")
        #expect(pausedZh.accessibilityValue == zh("quick.pause"))
        #expect(pausedZh.accessibilityHelp == zh("quick.pausedHint"))

        let en = Translate(locale: .en)
        let pausedEn = StatusButtonState.resolve(paused: true, t: en)
        #expect(pausedEn.appearsDisabled)
        #expect(pausedEn.toolTip == "umuo — \(en("quick.pause"))")
        #expect(pausedEn.accessibilityValue == en("quick.pause"))
        #expect(pausedEn.accessibilityHelp == en("quick.pausedHint"))

        let model = AppModel(arguments: [], bundleIdentifier: nil)
        model.setHotkeysPaused(true)
        #expect(model.hotkeys.paused)
        model.setHotkeysPaused(false)
        #expect(!model.hotkeys.paused)
    }

    @Test func 菜单栏动作项按当前配置生成快捷键提示与等效键() {
        let t = Translate(locale: .zhCN)
        let values = [
            "selectionHotkey": "Alt+D",
            "silentReplaceHotkey": "Shift Shift",
            "composeHotkey": "Cmd+Shift+K",
            "ocrHotkey": "  ",
        ]
        #expect(StatusBarController.hotkeyHint(for: .selection, values: values, t: t) == "⌥D")
        #expect(StatusBarController.hotkeyHint(for: .silentReplace, values: values, t: t) == "⇧ ⇧")
        #expect(StatusBarController.hotkeyHint(for: .compose, values: values, t: t) == "⌘⇧K")
        #expect(StatusBarController.hotkeyHint(for: .ocr, values: values, t: t) == nil)

        let selectionKey = StatusBarController.menuKeyEquivalent(for: "Alt+D")
        #expect(selectionKey?.key == "d" && selectionKey?.modifiers == [.option])
        let composeKey = StatusBarController.menuKeyEquivalent(for: "Cmd+Shift+K")
        #expect(composeKey?.key == "k" && composeKey?.modifiers == [.command, .shift])
        #expect(StatusBarController.menuKeyEquivalent(for: "Shift Shift") == nil)

        let model = AppModel(arguments: [], bundleIdentifier: nil)
        model.settingsApplied(settingsJson: #"{"composeHotkey":"Cmd+Shift+K"}"#, hotkeysChanged: true)
        #expect(model.hotkeyValues["composeHotkey"] == "Cmd+Shift+K")
    }
}
