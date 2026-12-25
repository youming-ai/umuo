import Foundation
import os
import Testing
import UmuoCore
@testable import Umuo

@Suite("快捷键触发的先后")
struct TriggerGateTests {
    @Test func 先按的键后取完_不再显示() {
        var gate = TriggerGate()
        let slow = gate.begin()
        let fast = gate.begin()
        #expect(gate.isCurrent(fast))
        #expect(!gate.isCurrent(slow))
    }

    @Test func 按Esc或换成别的内容后_没取完的按键作废() {
        var gate = TriggerGate()
        let pending = gate.begin()
        gate.invalidate()
        #expect(!gate.isCurrent(pending))
        let next = gate.begin()
        #expect(gate.isCurrent(next))
    }
}

@Suite("截图翻译的触发")
@MainActor
struct OcrTriggerTests {
    @Test func 新请求使旧识别结果作废() async {
        let app = AppModel(arguments: [], bundleIdentifier: nil)
        let panel = PanelController(app: app)
        let release = DispatchSemaphore(value: 0)
        let job = panel.triggerOcr {
            release.wait()
            return .recognized("晚到的截图")
        }
        let newer = panel.triggers.begin()
        release.signal()
        await job?.value
        #expect(panel.triggers.isCurrent(newer))
        #expect(panel.session.owner == nil)
    }

    @Test func 框选进行中再按一次_不再起第二个框选() async {
        // 控制器只 unowned 引用应用：触发时要问许可证门控，应用得活到测试结束
        let app = AppModel(arguments: [], bundleIdentifier: nil)
        defer { withExtendedLifetime(app) {} }
        let panel = PanelController(app: app)
        let release = DispatchSemaphore(value: 0)
        let calls = OSAllocatedUnfairLock(initialState: 0)
        // 模拟 `screencapture -i`：一直等到用户松手（放行信号）；取消框选不碰窗口
        let capture: @Sendable () -> ScreenOCR.Outcome = {
            calls.withLock { $0 += 1 }
            release.wait()
            return .cancelled
        }
        let first = panel.triggerOcr(run: capture)
        let second = panel.triggerOcr(run: capture)
        #expect(first != nil)
        #expect(second == nil, "框选还没结束，第二次触发应当被忽略")
        // 放行两次：没守住时第二个框选也在等，不能把测试卡死
        release.signal()
        release.signal()
        await first?.value
        await second?.value
        #expect(calls.withLock { $0 } == 1)

        // 上一次结束（含取消）后可以再触发
        let third = panel.triggerOcr(run: { .cancelled })
        #expect(third != nil)
        await third?.value
    }
}

@MainActor
@Suite("浮窗按键作废")
struct PanelTriggerInvalidationTests {
    private static let route = Route(surface: "panel", requestId: 1)
    private static let cancelled = TranslateEvent.error(
        message: "请求已取消", details: .init(kind: "cancelled", params: [:]),
        actions: [], needsPermission: false, permission: nil, source: nil)

    /// `PanelController` 不持有 `AppModel`，由测试实例持有。
    private let app = AppModel(arguments: [], bundleIdentifier: nil)

    private func streamingPanel() -> PanelController {
        let panel = PanelController(app: app)
        panel.session.apply(route: Self.route, event: .start(
            text: "旧请求", provider: "OpenAI", model: "gpt-4o-mini", targetLang: "中文", wordMode: false, mode: "selection"))
        #expect(panel.session.state.status == .streaming)
        return panel
    }

    @Test func 旧请求取消后自动收起_不作废正在取词的新按键() {
        let panel = streamingPanel()
        let newer = panel.triggers.begin()
        #expect(panel.session.apply(route: Self.route, event: Self.cancelled))
        #expect(panel.session.state.status == .idle)
        #expect(panel.triggers.isCurrent(newer), "取词完成后还要照常弹出浮窗")
    }

    @Test func 用户收起_作废正在取词的按键() {
        let panel = streamingPanel()
        let pending = panel.triggers.begin()
        panel.session.close()
        #expect(!panel.triggers.isCurrent(pending))
    }
}

@Suite("浮窗规则")
struct PanelRulesTests {
    private let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
    private let size = PanelRules.initialSize

    @Test func 读不到选区外框时贴着不太高的输入框放_太高回到鼠标旁() {
        let selection = CGRect(x: 10, y: 10, width: 50, height: 16)
        let field = CGRect(x: 0, y: 0, width: 600, height: 80)
        #expect(PanelRules.anchor(selection: selection, field: field) == selection)
        #expect(PanelRules.anchor(selection: nil, field: field) == field)
        #expect(PanelRules.anchor(selection: nil, field: CGRect(x: 0, y: 0, width: 1200, height: 800)) == nil)
        #expect(PanelRules.anchor(selection: nil, field: nil) == nil)
    }

    @Test func 放在鼠标右下方() {
        // AppKit 坐标原点在左下：屏幕坐标里「向下 18」就是 y 减 18
        let frame = PanelRules.placement(mouse: CGPoint(x: 400, y: 600), size: size, visible: screen).frame
        #expect(frame.minX == 414 && frame.maxY == 582)
    }

    @Test func 贴着原文放_先下方_下方放不下翻到上方() {
        let words = CGRect(x: 300, y: 600, width: 200, height: 24)
        let below = PanelRules.placement(anchor: words, size: size, visible: screen).frame
        #expect(below.minX == 300 && below.maxY == 600 - PanelRules.anchorGap)
        let low = CGRect(x: 300, y: 120, width: 200, height: 24)
        let placement = PanelRules.placement(anchor: low, size: size, visible: screen)
        #expect(placement.growsUp && placement.frame.minY == 144 + PanelRules.anchorGap)
        // 浮窗不盖住原文
        #expect(!placement.frame.intersects(low))
    }

    @Test func 原文外框的坐标换算与取舍() {
        // AX 原点在主屏左上：y=100、高 20 的选区，在 900 高的主屏上底边是 900-120
        #expect(PanelRules.appKitRect(fromAX: CGRect(x: 10, y: 100, width: 50, height: 20), primaryHeight: 900)
            == CGRect(x: 10, y: 780, width: 50, height: 20))
        let screens = [screen]
        #expect(PanelRules.usableAnchor(CGRect(x: 10, y: 10, width: 50, height: 20), screens: screens) != nil)
        #expect(PanelRules.usableAnchor(CGRect(x: 10, y: 10, width: 50, height: 0), screens: screens) == nil)
        #expect(PanelRules.usableAnchor(CGRect(x: 5000, y: 5000, width: 50, height: 20), screens: screens) == nil)
        #expect(PanelRules.usableAnchor(nil, screens: screens) == nil)
    }

    @Test func 框选区域由按下与松开两点围成_点一下不算() {
        #expect(PanelRules.dragRegion(from: CGPoint(x: 400, y: 300), to: CGPoint(x: 100, y: 500))
            == CGRect(x: 100, y: 300, width: 300, height: 200))
        #expect(PanelRules.dragRegion(from: CGPoint(x: 10, y: 10), to: CGPoint(x: 11, y: 12)) == nil)
    }

    @Test func 右边放不下就贴着屏幕右边() {
        let frame = PanelRules.placement(mouse: CGPoint(x: 1300, y: 600), size: size, visible: screen).frame
        #expect(frame.minX == screen.maxX - size.width)
    }

    @Test func 下面放不下就翻到光标上方() {
        let frame = PanelRules.placement(mouse: CGPoint(x: 400, y: 100), size: size, visible: screen).frame
        #expect(frame.maxY == 100 + 18 + size.height)
        // 浮窗整个在光标上方，不盖住光标所在的那行
        #expect(frame.minY > 100)
    }

    @Test func 第二块屏幕上按那块屏幕收边() {
        let second = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
        let frame = PanelRules.placement(mouse: CGPoint(x: 3350, y: 500), size: size, visible: second).frame
        #expect(frame.minX == second.maxX - size.width)
        #expect(frame.minX >= second.minX)
    }

    @Test func 矮屏初始高度两边都放不下时缩短且避开光标() {
        let screen = CGRect(x: 0, y: 0, width: 1200, height: 600)
        let mouse = CGPoint(x: 1170, y: 330)
        let size = PanelRules.initialSize
        let placement = PanelRules.placement(mouse: mouse, size: size, visible: screen)
        #expect(!placement.growsUp)
        #expect(screen.contains(placement.frame))
        #expect(placement.frame.maxY == mouse.y - PanelRules.cursorOffset.height)

        let fitted = PanelRules.fittedFrame(current: placement.frame, width: size.width, contentHeight: 120,
                                           visible: screen, growsUp: placement.growsUp)
        #expect(screen.contains(fitted))
        #expect(!fitted.contains(mouse))
    }

    @Test func 按内容定高_在光标下方时固定顶边() {
        let current = CGRect(x: 100, y: 400, width: 680, height: 340)
        let short = PanelRules.fittedFrame(current: current, width: 680, contentHeight: 180, visible: screen, growsUp: false)
        #expect(short.height == 180)
        #expect(short.maxY == current.maxY)
        // 内容太长：高度封顶在顶边到屏幕底的空间与 70% 屏高中较小者，超出部分在窗口里滚动
        let long = PanelRules.fittedFrame(current: current, width: 680, contentHeight: 2000, visible: screen, growsUp: false)
        #expect(long.height == min(current.maxY - screen.minY, screen.height * PanelRules.maxHeightRatio))
        #expect(long.maxY == current.maxY)
    }

    /// 只有窗口到顶、放不下内容时才显示滚动条：还在跟着内容长高时显示，滚动条会挤窄文字区让译文来回重排。
    @Test func 只有封顶后内容才在窗口里滚动() {
        let current = CGRect(x: 100, y: 400, width: 680, height: 340)
        let short = PanelRules.fittedFrame(current: current, width: 680, contentHeight: 180, visible: screen, growsUp: false)
        #expect(!PanelRules.isCapped(frame: short, contentHeight: 180))
        // 小数高度向上取整后正好放下，不算封顶
        let exact = PanelRules.fittedFrame(current: current, width: 680, contentHeight: 300.4, visible: screen, growsUp: false)
        #expect(!PanelRules.isCapped(frame: exact, contentHeight: 300.4))
        let long = PanelRules.fittedFrame(current: current, width: 680, contentHeight: 2000, visible: screen, growsUp: false)
        #expect(PanelRules.isCapped(frame: long, contentHeight: 2000))
    }

    @Test func 按内容定高_在光标上方时固定底边() {
        let current = CGRect(x: 100, y: 120, width: 520, height: 340)
        let frame = PanelRules.fittedFrame(current: current, width: 520, contentHeight: 500, visible: screen, growsUp: true)
        #expect(frame.minY == current.minY)
        #expect(frame.height == 500)
        // 一行报错也缩下来，但不低于最小高度
        let tiny = PanelRules.fittedFrame(current: current, width: 520, contentHeight: 40, visible: screen, growsUp: true)
        #expect(tiny.height == PanelRules.minSize.height)
    }

    @Test func 按内容定宽_右边放不下整窗左移() {
        let current = CGRect(x: 1000, y: 400, width: 520, height: 340)
        let frame = PanelRules.fittedFrame(current: current, width: 680, contentHeight: 300, visible: screen, growsUp: false)
        #expect(frame.width == 680)
        #expect(frame.maxX == screen.maxX)
    }

    @Test func 界面语言跟设置走_读不到设置按系统() {
        #expect(AppLocale.resolve(settingsJson: #"{"theme":"light","locale":"ja"}"#, systemLanguages: ["en-US"]) == .ja)
        #expect(AppLocale.resolve(settingsJson: nil, systemLanguages: ["zh-Hant-TW"]) == .zhTW)
    }

    @Test func 只读拒绝按界面语言给出原因() {
        do {
            try AXWriteBack.checkWritable(.selection, false)
            Issue.record("应当拒绝")
        } catch {
            #expect(Translate(locale: .zhCN)(error.text) == "当前位置不可写入：选中的内容是只读的")
            #expect(Translate(locale: .en)(error.text) == "Can't write here: the selected text is read-only")
        }
    }

    // 看门狗与替换原文的判据在 Rust（umuo_app::panel，测试在那边）；这里确认 FFI 导出的语义没走样。
    @Test func 看门狗_切走才收起_钉住与前台是自己都不收起() {
        let own = PanelController.ownToken
        #expect(shouldAutoHide(pinned: false, anchor: "100", current: "200", own: own))
        #expect(!shouldAutoHide(pinned: true, anchor: "100", current: "200", own: own))
        #expect(!shouldAutoHide(pinned: false, anchor: "100", current: "100", own: own))
        #expect(!shouldAutoHide(pinned: false, anchor: "100", current: own, own: own))
        #expect(!shouldAutoHide(pinned: false, anchor: "100", current: nil, own: own))
        #expect(!shouldAutoHide(pinned: false, anchor: nil, current: "200", own: own))
        // 在本应用的窗口里唤起的浮窗，切到别的应用同样收起
        #expect(shouldAutoHide(pinned: false, anchor: own, current: "200", own: own))
    }

    @Test func 替换原文的计划与守卫() {
        let own = PanelController.ownToken
        #expect(planReplace(owner: own, current: "100", own: own) == .noSource)
        #expect(planReplace(owner: "100", current: own, own: own) == .refocus)
        #expect(planReplace(owner: "100", current: "100", own: own) == .write)
        // 不知道源应用：不管此刻前台是谁都不写回
        #expect(planReplace(owner: nil, current: "100", own: own) == .unknownSource)
        #expect(planReplace(owner: nil, current: nil, own: own) == .unknownSource)
        #expect(replaceTargetError(owner: nil, current: "100") != nil)
        let en = Translate(locale: .en)
        let board = Board("用户剪贴板")
        #expect(PanelController.replaceSource("译文", original: "原文", owner: nil, t: en, target: "t", frontmost: { "100" },
                                              probe: FakeTextProbe(), paster: board.paster()) == en("panel.replaceUnknownSource"))
        #expect(PanelController.replaceSource("译文", original: "原文", owner: own, t: en, target: "t", frontmost: { "100" },
                                              probe: FakeTextProbe(), paster: board.paster())
            == "This text did not come from another app. There is no original text to replace.")
        #expect(replaceTargetError(owner: "100", current: "100") == nil)
        #expect(replaceTargetError(owner: "100", current: "200") != nil)
    }

    @Test func 本应用的标识是进程号() {
        #expect(PanelController.ownToken == String(ProcessInfo.processInfo.processIdentifier))
    }
}

@Suite("语音胶囊")
struct VoiceCapsuleTests {
    @Test func 电平按分贝映射到零到一() {
        #expect(VoiceLevel.normalized(rms: 0) == 0)
        #expect(VoiceLevel.normalized(rms: 1) == 1)
        // -50 dB 及更小算安静
        #expect(VoiceLevel.normalized(rms: 0.001) == 0)
        // -20 dB 落在中段偏上
        #expect(abs(VoiceLevel.normalized(rms: 0.1) - 0.6) < 0.001)
    }

    @Test func 录音与处理中是胶囊_结果与出错展开成卡片() {
        #expect(VoicePanelController.isCapsule(.recording, preparingEngine: false))
        #expect(VoicePanelController.isCapsule(.transcribing, preparingEngine: false))
        // 首次加载引擎要说明为什么慢，用卡片
        #expect(!VoicePanelController.isCapsule(.transcribing, preparingEngine: true))
        #expect(!VoicePanelController.isCapsule(.needsModel, preparingEngine: false))
        #expect(!VoicePanelController.isCapsule(.done(text: "a", transcript: "a", truncated: false), preparingEngine: false))
    }
}
