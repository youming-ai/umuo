import AppKit
import UmuoCore

/// 菜单栏图标：一份模板图，交给系统按浅色 / 深色菜单栏着色。
/// 图标样式选择已退出（第五批精简）；旧配置里的 `trayIconStyle` 原样保留、不再读取。
enum TrayIcon {
    /// 资源包里那份 PNG。
    static var url: URL? {
        ResourceBundle.bundle.url(forResource: "tray", withExtension: "png", subdirectory: "Tray")
    }
}

/// 点菜单栏图标要做什么：左键开快捷面板，右键（或按住 ⌃ 点）出菜单。
enum StatusClick: Equatable {
    case quickPanel
    case menu

    /// 右键与 ⌃ 左键（触控板用户的右键）出菜单，其余开快捷面板。
    static func route(type: NSEvent.EventType?, modifiers: NSEvent.ModifierFlags) -> StatusClick {
        type == .rightMouseUp || type == .rightMouseDown || modifiers.contains(.control) ? .menu : .quickPanel
    }
}

/// 菜单栏按钮的视觉与无障碍状态：暂停全局快捷键时图标变暗、悬停提示与读屏值明确标出已暂停。
struct StatusButtonState: Equatable {
    let appearsDisabled: Bool
    let toolTip: String
    let accessibilityValue: String?
    let accessibilityHelp: String?

    static func resolve(paused: Bool, t: Translate) -> StatusButtonState {
        if paused {
            return StatusButtonState(
                appearsDisabled: true,
                toolTip: "umuo — \(t("quick.pause"))",
                accessibilityValue: t("quick.pause"),
                accessibilityHelp: t("quick.pausedHint")
            )
        }
        return StatusButtonState(
            appearsDisabled: false,
            toolTip: "umuo",
            accessibilityValue: nil,
            accessibilityHelp: nil
        )
    }
}

/// 菜单栏图标与菜单。用 `NSStatusItem` 而不是 SwiftUI 的 `MenuBarExtra`：
/// 后者分不出左右键，做不到「左键开快捷面板、右键出菜单」。
///
/// 菜单只列保留的翻译入口与应用操作；标题走字符串表，每次弹出时按当前界面语言重建。
/// **不要**把菜单常挂在 `statusItem.menu` 上：挂着的话左键也弹菜单，按钮的 action 根本不触发；右键时临时挂上、弹完摘掉。
@MainActor
final class StatusBarController: NSObject, NSMenuItemValidation {
    unowned let app: AppModel
    private let item: NSStatusItem

    /// 菜单的项：文案键、对应的动作。nil 是分隔线。
    enum Entry: Equatable {
        case action(HotkeyAction)
        case quick, history, settings, checkUpdates, quit
    }

    /// 「快捷面板」直接弹出、不再要求输入，按 HIG 不带省略号；设置、检查更新会打开窗口，带省略号。
    nonisolated static let entries: [(key: String, entry: Entry)?] = [
        ("menu.selection", .action(.selection)),
        ("menu.silentReplace", .action(.silentReplace)),
        ("menu.compose", .action(.compose)),
        ("menu.ocr", .action(.ocr)),
        nil,
        ("menu.quickPanel", .quick),
        ("menu.history", .history),
        ("menu.settings", .settings),
        ("menu.checkUpdates", .checkUpdates),
        ("menu.quit", .quit),
    ]

    private nonisolated static let specialMenuKeys: [String: String] = [
        "Space": " ", "Enter": "\r", "Tab": "\t", "Comma": ",", "Period": ".", "Slash": "/",
        "Semicolon": ";", "Quote": "'", "BracketLeft": "[", "BracketRight": "]", "Backslash": "\\",
        "Minus": "-", "Equal": "=", "Backquote": "`",
    ]

    /// 计算某个动作当前实际生效的快捷键字符串（与 `HotkeyCenter.plan` 同一回落与清空口径）。
    nonisolated static func effectiveHotkey(for action: HotkeyAction, values: [String: String]) -> String? {
        guard let row = HotkeyCenter.table.first(where: { $0.action == action }) else { return nil }
        if let raw = values[row.field] {
            if HotkeyCenter.isCleared(raw) { return nil }
            switch parseHotkey(value: raw) {
            case .doubleTap: return raw
            case let .combo(combo):
                if HotkeyCombo.parse(combo) != nil { return combo }
            }
        }
        return row.fallback
    }

    /// 菜单项可展示的快捷键提示文本（如 `⌥D`、`⇧ ⇧`）；用户清空该快捷键时返回 nil。
    nonisolated static func hotkeyHint(for action: HotkeyAction, values: [String: String], t: Translate) -> String? {
        guard let value = effectiveHotkey(for: action, values: values) else { return nil }
        let parts = HotkeyFormat.parts(value, rightLabel: t("prefs.hotkey.right"))
        guard !parts.isEmpty else { return nil }
        if case .doubleTap = parseHotkey(value: value) {
            return parts.joined(separator: " ")
        }
        return parts.joined()
    }

    /// 将标准单键组合（如 `Alt+D`）映射成 `NSMenuItem` 原生右对齐快捷键显示；连按或功能键返回 nil。
    nonisolated static func menuKeyEquivalent(for value: String) -> (key: String, modifiers: NSEvent.ModifierFlags)? {
        guard case let .combo(comboValue) = parseHotkey(value: value),
              let combo = parseCombo(value: comboValue) else { return nil }
        var flags: NSEvent.ModifierFlags = []
        if combo.ctrl { flags.insert(.control) }
        if combo.alt { flags.insert(.option) }
        if combo.shift { flags.insert(.shift) }
        if combo.cmd { flags.insert(.command) }
        guard !flags.isEmpty else { return nil }
        let key: String?
        if combo.code.count == 4, combo.code.hasPrefix("Key"), let ch = combo.code.last {
            key = String(ch).lowercased()
        } else if combo.code.count == 6, combo.code.hasPrefix("Digit"), let ch = combo.code.last {
            key = String(ch)
        } else {
            key = specialMenuKeys[combo.code]
        }
        guard let key else { return nil }
        return (key, flags)
    }

    init(app: AppModel) {
        self.app = app
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        // 显隐与位置按名字存：默认按序号（Item-0）存，会和隐藏的 MenuBarExtra、开发预览抢同一个键，
        // 曾因此把正式版的图标记成隐藏、看起来「打不开」
        item.autosaveName = "umuo.status"
        super.init()
        if let button = item.button {
            button.target = self
            button.action = #selector(clicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.setAccessibilityLabel("umuo")
        }
        let image = TrayIcon.url.flatMap(NSImage.init(contentsOf:))
            ?? NSImage(systemSymbolName: "character.bubble", accessibilityDescription: "umuo")
        image?.accessibilityDescription = "umuo"
        // 40 px 的 PNG 按 @2x 显示，避免 Retina 菜单栏再次缩放。
        image?.size = NSSize(width: 20, height: 20)
        image?.isTemplate = true
        item.button?.image = image
        syncPauseState()
    }

    /// 按当前暂停状态与界面语言同步菜单栏按钮的灰显、悬停提示与无障碍状态。
    func syncPauseState() {
        guard let button = item.button else { return }
        let state = StatusButtonState.resolve(paused: app.hotkeys.paused, t: app.t)
        button.appearsDisabled = state.appearsDisabled
        button.toolTip = state.toolTip
        button.setAccessibilityValue(state.accessibilityValue)
        button.setAccessibilityHelp(state.accessibilityHelp)
    }

    @objc private func clicked(_ sender: NSStatusBarButton) {
        syncPauseState()
        let event = NSApp.currentEvent
        switch StatusClick.route(type: event?.type, modifiers: event?.modifierFlags ?? []) {
        case .quickPanel:
            app.toggleQuickPanel()
        case .menu:
            app.hideQuickPanel()
            item.menu = makeMenu(t: app.t)
            sender.performClick(nil)
            item.menu = nil
        }
    }

    /// 「快捷面板…」从菜单里打开时也挂在图标下面。
    var anchor: NSView? { item.button }

    func makeMenu(t: Translate) -> NSMenu {
        let menu = NSMenu()
        let hotkeys = app.hotkeyValues
        let paused = app.hotkeys.paused
        for (index, entry) in Self.entries.enumerated() {
            guard let entry else {
                menu.addItem(.separator())
                let pauseItem = NSMenuItem(title: t("quick.pause"), action: #selector(togglePause), keyEquivalent: "")
                pauseItem.target = self
                pauseItem.state = paused ? .on : .off
                pauseItem.toolTip = paused ? t("quick.pausedHint") : nil
                menu.addItem(pauseItem)
                menu.addItem(.separator())
                continue
            }
            var title = t(entry.key)
            var keyEquivalent = ""
            var modifiers: NSEvent.ModifierFlags = [.command]
            var toolTip: String?
            switch entry.entry {
            case let .action(action):
                if let value = Self.effectiveHotkey(for: action, values: hotkeys),
                   let hint = Self.hotkeyHint(for: action, values: hotkeys, t: t)
                {
                    toolTip = hint
                    if let native = Self.menuKeyEquivalent(for: value) {
                        keyEquivalent = native.key
                        modifiers = native.modifiers
                    } else {
                        title = "\(title) (\(hint))"
                    }
                }
            case .settings:
                keyEquivalent = ","
            case .quit:
                keyEquivalent = "q"
            default:
                break
            }
            let menuItem = NSMenuItem(title: title, action: #selector(choose(_:)), keyEquivalent: keyEquivalent)
            if !keyEquivalent.isEmpty { menuItem.keyEquivalentModifierMask = modifiers }
            menuItem.toolTip = toolTip
            menuItem.target = self
            menuItem.representedObject = index
            menu.addItem(menuItem)
        }
        return menu
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(togglePause) {
            menuItem.state = app.hotkeys.paused ? .on : .off
            return true
        }
        guard let index = menuItem.representedObject as? Int,
              Self.entries[index]?.entry == .checkUpdates else { return true }
        return app.updater.canCheckForUpdates
    }

    @objc private func togglePause() {
        app.setHotkeysPaused(!app.hotkeys.paused)
    }

    @objc private func choose(_ sender: NSMenuItem) {
        guard let index = sender.representedObject as? Int, let entry = Self.entries[index]?.entry else { return }
        switch entry {
        case let .action(action): app.perform(action)
        // 菜单收起之后再弹：菜单还在跟踪鼠标时弹出的面板会被当成「点到外面」立刻收起
        case .quick: DispatchQueue.main.async { self.app.toggleQuickPanel() }
        case .history: app.openHistory()
        case .settings: app.openSettings()
        case .checkUpdates: app.checkForUpdates()
        case .quit: app.quit()
        }
    }
}
