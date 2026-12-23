import AppKit
import SwiftUI

/// 设置窗的宿主：普通的可聚焦窗口（与浮窗不同，设置要打字、要成为 key），一个进程只有一个，关掉再开复用同一个窗口与模型。
///
/// - 设置窗打开期间切换为普通应用，在 Dock 显示图标。关闭后恢复打开前的激活策略。
/// - 关掉再打开时整份重新载入（`SettingsModel.reopen`：各页草稿清空、设置与 Key 状态重读、初始分区重算），并换一个新的
///   `NSHostingView`，视图里的残留（文本框草稿、滚动位置）也从头开始。
///   窗口开着、只是重新成为 key 时，只重查权限与设置（`windowFocused`）。
/// - 录快捷键：窗口上挂一个本地按键监听，录键时把按键交给 `HotkeyEditor` 并吞掉；窗口失去 key、关闭时结束录制，
///   全局快捷键随之恢复（`HotkeyCenter.setRecording`）。
@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    /// 详情区最小宽度（德语 / 法语等较长文案在 560pt 下右侧控件容易挤占左侧说明）。
    static let detailMinWidth: CGFloat = 640
    static let minContentSize = NSSize(width: 840, height: SettingsPaneController.paneSize.height)
    static let defaultContentSize = NSSize(width: 880, height: 600)

    unowned let app: AppModel
    private var window: NSWindow?
    private var model: SettingsModel?
    private var monitor: Any?
    private var previousActivationPolicy: NSApplication.ActivationPolicy?

    init(app: AppModel) {
        self.app = app
    }

    /// 打开并直接落在某一页。窗口开着（含最小化，`show` 不会重新载入）且已选好分区时当场切页，
    /// 否则等载入时用（`SettingsModel.preferredTab`）。
    func show(tab: SettingsTab) {
        let model = model ?? makeModel()
        let open = window.map { $0.isVisible || $0.isMiniaturized } ?? false
        if open, model.tab != nil { model.tab = tab } else { model.preferredTab = tab }
        show()
    }

    func show() {
        let activationPolicy = NSApp.activationPolicy()
        if activationPolicy != .regular, NSApp.setActivationPolicy(.regular) {
            previousActivationPolicy = activationPolicy
        }
        let model = model ?? makeModel()
        let fresh = window == nil
        let window = window ?? makeWindow(model)
        let reopening = !fresh && !window.isVisible && !window.isMiniaturized
        if reopening {
            // 换一套新的分区视图：文本框草稿、滚动位置都从头开始；窗口大小保持用户上次调的
            let frame = window.frame
            window.contentViewController = makePaneController(model)
            window.setFrame(frame, display: false)
        }
        NSApp.activate(ignoringOtherApps: true)
        if window.isMiniaturized { window.deminiaturize(nil) }
        window.makeKeyAndOrderFront(nil)
        if reopening {
            Task { await model.reopen() }
        } else if !model.isLoaded {
            // 窗口开着：成为 key 时的刷新（`windowDidBecomeKey`）就够了。上次载入失败的再试一次。
            Task { await model.load() }
        }
    }

    /// 内核刚打开：设置窗若在内核就绪前就开了（载入失败、停在「内核启动中」），现在重新载入。
    func engineReady() {
        guard let model, let window, window.isVisible, !model.isLoaded else { return }
        Task { await model.load() }
    }

    private func makeModel() -> SettingsModel {
        let model = SettingsModel(backend: EngineSettingsBackend(app: app), license: app.license)
        // 快捷键重注册完成后重新读失败清单（比猜一个延时可靠）
        app.hotkeys.onRegistered = { [weak model] in model?.hotkeysRegistered() }
        self.model = model
        return model
    }

    private func makePaneController(_ model: SettingsModel) -> SettingsPaneController {
        let controller = SettingsPaneController(model: model, updater: app.updater)
        _ = controller.view
        if controller.splitViewItems.count > 1 {
            controller.splitViewItems[1].minimumThickness = Self.detailMinWidth
        }
        return controller
    }

    private func makeWindow(_ model: SettingsModel) -> NSWindow {
        // 原生侧栏导航，窗口标题跟随当前分区。
        let window = NSWindow(contentViewController: makePaneController(model))
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.contentMinSize = Self.minContentSize
        window.setContentSize(Self.defaultContentSize)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        // 记住上次的位置与大小：系统窗口的习惯
        window.setFrameAutosaveName("Settings")
        self.window = window
        installKeyMonitor(window)
        return window
    }

    /// 录键：只在有一行在录、且事件发生在设置窗里时才接管；其余事件原样放行。
    private func installKeyMonitor(_ window: NSWindow) {
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown,
                                                              .otherMouseDown]) { [weak self, weak window] event in
            guard let window, event.window === window else { return event }
            // 本地监听在主线程上回调；NSEvent 不是 Sendable，只把要用的几个值带进 MainActor
            let input = RecorderInput(event)
            let consumed = MainActor.assumeIsolated { self?.route(input, in: window) ?? false }
            return consumed ? nil : event
        }
    }

    /// 一次按键事件里录键器要的部分。
    struct RecorderInput: Sendable {
        let type: NSEvent.EventType
        let keyCode: UInt16
        let flags: UInt
        let ms: UInt64

        init(_ event: NSEvent) {
            type = event.type
            keyCode = event.type == .keyDown || event.type == .flagsChanged ? event.keyCode : 0
            flags = event.modifierFlags.rawValue
            ms = UInt64(event.timestamp * 1000)
        }
    }

    /// 第一响应者是可编辑的文字（文本框的字段编辑器、多行文本）：按键属于用户正在输入的地方。
    /// 录制开始时键帽会把焦点从文字上收走（`HotkeyRecorderButton`），所以这里只会是录着键又点进了文字。
    static func yieldsToText(_ responder: NSResponder?) -> Bool {
        (responder as? NSTextView)?.isEditable == true
    }

    /// 交给录键器。返回 true = 吞掉这个事件。没有一行在录时什么都不做。
    private func route(_ input: RecorderInput, in window: NSWindow) -> Bool {
        guard let editor = model?.hotkeys, editor.recording != nil else { return false }
        switch input.type {
        case .keyDown:
            // 录着键点进了文本框：按键是给文本框的，结束录制并放行（否则 ⌘V 会被录成全局快捷键）
            if Self.yieldsToText(window.firstResponder) {
                editor.stop()
                return false
            }
            // 认不出的键交给录键器说「录不了」
            let code = HotkeyFormat.code(keyCode: input.keyCode) ?? "Unidentified"
            let flags = NSEvent.ModifierFlags(rawValue: input.flags)
            let key = HotkeyFormat.Key(code: code, ctrl: flags.contains(.control), alt: flags.contains(.option),
                                       shift: flags.contains(.shift), cmd: flags.contains(.command))
            return editor.keyDown(key, atMs: input.ms)
        case .flagsChanged:
            return editor.modifiersChanged(keyCode: input.keyCode, flags: UInt64(input.flags), atMs: input.ms)
        default:
            // 点鼠标打断连按，但点击照常生效（点别的键帽要能换一行录）
            editor.pointer(atMs: input.ms)
            return false
        }
    }

    // MARK: - NSWindowDelegate

    func windowDidBecomeKey(_: Notification) {
        guard let model else { return }
        Task { await model.windowFocused() }
    }

    func windowDidResignKey(_: Notification) {
        model?.hotkeys.stop()
    }

    func windowWillClose(_: Notification) {
        model?.windowClosed()
        if let previousActivationPolicy, NSApp.setActivationPolicy(previousActivationPolicy) {
            self.previousActivationPolicy = nil
        }
    }
}
