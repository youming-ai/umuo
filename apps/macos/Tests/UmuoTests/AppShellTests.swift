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
            // 读不到设置：按内核的默认键位注册。划词、原地替换默认是连按 ⌃⌃ / ⌥⌥，
            // 不能回落成 ⌥D / ⌥⇧T 这类组合键——它们在部分键盘布局下用来输入字符，注册了就打不出来。
            #expect(registered.count == 1)
            #expect(registered.first?["selectionHotkey"] == "Ctrl Ctrl")
            #expect(registered.first?["silentReplaceHotkey"] == "Alt Alt")
            #expect(registered.first?["composeHotkey"] == "")
            #expect(registered.first?["ocrHotkey"] == "Alt+Cmd+O")
            #expect(model.engine == nil)
            #expect(model.engineStatus != model.t("app.engineStarting"))
        }
    }

    @Test func 旧退役键位不进入全局注册计划() {
        let values = HotkeyCenter.values(settingsJson: #"{"selectionHotkey":"Ctrl Ctrl","silentReplaceHotkey":"Alt Alt","composeHotkey":"Alt+Cmd+A","ocrHotkey":"Alt+Cmd+O","compareHotkey":"Alt+Cmd+O","ocrSilentHotkey":"Ctrl Ctrl","speakHotkey":"Alt Alt"}"#)
        let plan = HotkeyCenter.plan(values)
        #expect(plan.map(\.action) == [.selection, .silentReplace, .compose, .ocr])
        #expect(values["compareHotkey"] == nil)
        #expect(values["ocrSilentHotkey"] == nil)
        #expect(values["speakHotkey"] == nil)
    }

    @Test func 语音键主键相同_松开任一个都算松开两个任务() {
        let tidy = HotkeyCombo.parse("Alt+Cmd+V")!, translate = HotkeyCombo.parse("Ctrl+Cmd+V")!
        let other = HotkeyCombo.parse("Ctrl+Cmd+B")!
        let same: [(task: VoiceTask, parsed: HotkeyCombo.Parsed)] = [(.tidy, tidy), (.translate, translate)]
        #expect(HotkeyCenter.releasedVoiceTasks(translate, among: same) == [.tidy, .translate], "旧组合键同为 V：按住时换修饰键再松开也要停")
        let distinct: [(task: VoiceTask, parsed: HotkeyCombo.Parsed)] = [(.tidy, tidy), (.translate, other)]
        #expect(HotkeyCenter.releasedVoiceTasks(other, among: distinct) == [.translate], "主键不同：只松开自己")
        #expect(HotkeyCenter.releasedVoiceTasks(.unsupported("F24"), among: distinct).isEmpty)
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
}
