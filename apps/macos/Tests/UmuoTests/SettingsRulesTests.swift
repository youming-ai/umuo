import AppKit
import Foundation
import os
import Security
import Testing
import UmuoCore
@testable import Umuo

// 设置页与快捷键等保留能力的规则回归，
// 外加 Swift 版自己的规则：嵌套对象里的未知字段在编辑后保留、数字框的坏输入、开机自启的 LaunchAgent。

private let zh = Translate(locale: .zhCN)

@Suite("设置窗的分区")
struct SettingsTabsTests {
    private let ok = SettingsAttentionInput(keyConfigured: true, permissionMissing: false)

    @Test func 七个分区顺序固定且不重复() {
        #expect(SettingsTab.allCases.map(\.rawValue) == ["general", "translate", "engine", "permissions", "advanced", "license", "about"])
        for tab in SettingsTab.allCases { #expect(zh(tab.titleKey) != tab.titleKey) }
    }

    @Test func 没配Key点亮引擎缺权限点亮权限() {
        var input = ok
        input.keyConfigured = false
        #expect(SettingsTabs.attention(input) == [.engine])
        input = ok
        input.permissionMissing = true
        #expect(SettingsTabs.attention(input) == [.permissions])
    }

    @Test func 一切都好或状态还没读出来时不点灯() {
        #expect(SettingsTabs.attention(ok).isEmpty)
        #expect(SettingsTabs.attention(SettingsAttentionInput(keyConfigured: nil, permissionMissing: nil)).isEmpty)
    }

    @Test func 初始分区() {
        #expect(SettingsTabs.initial(SettingsAttentionInput(keyConfigured: false, permissionMissing: true)) == .engine)
        #expect(SettingsTabs.initial(SettingsAttentionInput(keyConfigured: true, permissionMissing: true)) == .permissions)
        #expect(SettingsTabs.initial(ok) == .general)
        #expect(SettingsTabs.initial(SettingsAttentionInput(keyConfigured: nil, permissionMissing: nil)) == .general)
    }

    @Test func 缺权限要确定没授权才算缺() {
        #expect(SettingsTabs.missingPermission(true, false) == true)
        #expect(SettingsTabs.missingPermission(nil, false) == true)
        #expect(SettingsTabs.missingPermission(true, true) == false)
        #expect(SettingsTabs.missingPermission(true, nil) == nil)
    }

    @Test func 输入监控只在配了连按键时算缺() {
        var status = PermissionStatus(accessibility: true, screenRecording: true, inputMonitoring: false)
        #expect(status.missing == false, "没配连按键：输入监控用不到")
        status.needsInputMonitoring = true
        #expect(status.missing == true)
        status.inputMonitoring = nil
        #expect(status.missing == nil)
        status.inputMonitoring = true
        #expect(status.missing == false)
    }
}

@Suite("录键：按键 → 快捷键字符串")
struct HotkeyFormatTests {
    private func key(_ code: String, ctrl: Bool = false, alt: Bool = false, shift: Bool = false, cmd: Bool = false)
        -> HotkeyFormat.Key
    {
        HotkeyFormat.Key(code: code, ctrl: ctrl, alt: alt, shift: shift, cmd: cmd)
    }

    @Test func 取物理键位不受组合出的字符影响() {
        #expect(HotkeyFormat.combo(from: key("KeyP", alt: true)) == .combo("Alt+P"))
        // 虚拟键码 0x23 就是 P 键：⌥P 打出来是「π」，录下来仍是 P
        #expect(HotkeyFormat.code(keyCode: 0x23) == "KeyP")
    }

    @Test func 修饰键按固定顺序写在前面() {
        #expect(HotkeyFormat.combo(from: key("Digit1", ctrl: true, alt: true, shift: true, cmd: true))
            == .combo("Ctrl+Alt+Shift+Cmd+1"))
    }

    @Test func 只按了修饰键时继续等主键() {
        #expect(HotkeyFormat.combo(from: key("AltLeft", alt: true)) == .waiting)
        #expect(HotkeyFormat.combo(from: key("MetaRight", cmd: true)) == .waiting)
        #expect(HotkeyFormat.code(keyCode: 0x36) == "MetaRight")
    }

    @Test func 只带Shift或没有修饰键的普通键不算快捷键() {
        #expect(HotkeyFormat.combo(from: key("KeyA")) == .waiting)
        #expect(HotkeyFormat.combo(from: key("KeyA", shift: true)) == .waiting)
    }

    @Test func 功能键可以单独作快捷键() {
        #expect(HotkeyFormat.combo(from: key("F5")) == .combo("F5"))
    }

    @Test func 录不了的键明确说出来() {
        #expect(HotkeyFormat.combo(from: key("NumpadEnter", alt: true)) == .unsupported)
        #expect(HotkeyFormat.combo(from: key("Unidentified", alt: true)) == .unsupported)
    }

    @Test func 录出来的每一种主键都能被全局快捷键解析() {
        // 录得出来却注册不了，等于静默回落到默认键位
        for main in HotkeyFormat.recordableKeys {
            guard case .combo? = HotkeyCombo.parse("Alt+\(main)") else {
                Issue.record("Alt+\(main) 解析不了")
                continue
            }
        }
    }

    @Test func 修饰键画成符号() {
        #expect(HotkeyFormat.parts("Alt+Shift+T") == ["⌥", "⇧", "T"])
        #expect(HotkeyFormat.parts("Ctrl+Cmd+Space") == ["⌃", "⌘", "Space"])
    }

    @Test func 兼容手写配置里的别名与大小写() {
        #expect(HotkeyFormat.parts("option+command+keyo") == ["⌥", "⌘", "O"])
        #expect(HotkeyFormat.parts("Alt+ArrowUp") == ["⌥", "↑"])
    }

    @Test func 连按显示成两个键帽右侧带前缀() {
        #expect(HotkeyFormat.parts("Ctrl Ctrl") == ["⌃", "⌃"])
        #expect(HotkeyFormat.parts("RightCmd RightCmd", rightLabel: "右") == ["右⌘", "右⌘"])
    }

    @Test @MainActor func 录键时焦点在可编辑文字里_按键让给文字() {
        // 录着键点进文本框按 ⌘V：不能被录成全局快捷键（会劫持系统粘贴）
        #expect(SettingsWindowController.yieldsToText(NSTextView()))
        let readOnly = NSTextView()
        readOnly.isEditable = false
        #expect(!SettingsWindowController.yieldsToText(readOnly))
        #expect(!SettingsWindowController.yieldsToText(NSView()))
        #expect(!SettingsWindowController.yieldsToText(nil))
    }
}

@Suite("录键：连按两下修饰键")
struct DoubleTapRecorderTests {
    // 左 ⌃ 0x3B（设备位 0x1）、右 ⌘ 0x36（0x10）、左 ⌥ 0x3A（0x20）
    private func tap(_ recorder: DoubleTapRecorder, _ keyCode: UInt16, bit: UInt64, down: UInt64, up: UInt64) -> String? {
        _ = recorder.modifierChanged(keyCode: keyCode, flags: bit, atMs: down)
        return recorder.modifierChanged(keyCode: keyCode, flags: 0, atMs: up)
    }

    @Test func 左Ctrl快按两下录成CtrlCtrl() {
        let recorder = DoubleTapRecorder()
        #expect(tap(recorder, 0x3B, bit: 0x1, down: 1000, up: 1060) == nil)
        #expect(tap(recorder, 0x3B, bit: 0x1, down: 1200, up: 1260) == "Ctrl Ctrl")
    }

    @Test func 右Cmd录成只认右侧() {
        let recorder = DoubleTapRecorder()
        _ = tap(recorder, 0x36, bit: 0x10, down: 1000, up: 1050)
        #expect(tap(recorder, 0x36, bit: 0x10, down: 1150, up: 1200) == "RightCmd RightCmd")
    }

    @Test func 中间按了别的键或按太久或太慢都不算() {
        let interrupted = DoubleTapRecorder()
        _ = tap(interrupted, 0x3A, bit: 0x20, down: 1000, up: 1050)
        interrupted.other(atMs: 1100)
        #expect(tap(interrupted, 0x3A, bit: 0x20, down: 1150, up: 1200) == nil)

        let held = DoubleTapRecorder()
        _ = tap(held, 0x3A, bit: 0x20, down: 1000, up: 1400)
        #expect(tap(held, 0x3A, bit: 0x20, down: 1450, up: 1500) == nil)

        let slow = DoubleTapRecorder()
        _ = tap(slow, 0x3A, bit: 0x20, down: 1000, up: 1050)
        #expect(tap(slow, 0x3A, bit: 0x20, down: 1800, up: 1850) == nil)
    }

    @Test func 录下来的连按能被解析回同一个连按() {
        for value in ["Ctrl Ctrl", "RightCmd RightCmd", "Alt Alt"] {
            guard case .doubleTap = parseHotkey(value: value) else {
                Issue.record("\(value) 不是连按")
                continue
            }
        }
    }
}

@Suite("设置页的输入规则")
struct SettingsRulesTests {
    @Test func 数字显示与JS一致() {
        #expect(SettingsRules.format(5) == "5")
        #expect(SettingsRules.format(0.85) == "0.85")
        #expect(SettingsRules.format(30) == "30")
    }

    @Test func 认不出的数字是坏输入空串不是() {
        #expect(SettingsRules.isBadNumber("10,5"))
        #expect(SettingsRules.isBadNumber("abc"))
        #expect(!SettingsRules.isBadNumber(""))
        #expect(!SettingsRules.isBadNumber(" 12.5 "))
        #expect(!SettingsRules.isBadNumber("-3"))
        #expect(!SettingsRules.isBadNumber("1e3"))
    }

    @Test func 保留天数负数与认不出的归零() {
        #expect(SettingsRules.retentionDays("30") == 30)
        #expect(SettingsRules.retentionDays("-5") == 0)
        #expect(SettingsRules.retentionDays("") == 0)
        #expect(SettingsRules.retentionDays("7.9") == 7)
    }

    @Test func 保留天数与数字框同一口径_指数不被截成开头的整数() {
        #expect(SettingsRules.retentionDays("1e3") == 1000, "取开头的 1 会把历史清到只剩一天")
        #expect(SettingsRules.retentionDays("+30") == 30)
        #expect(SettingsRules.retentionDays("7.") == 7)
        #expect(SettingsRules.retentionDays(".5") == 0)
        #expect(SettingsRules.retentionDays("1e300") == 36500, "超出 Int 的范围不能崩")
    }

    @Test func 黑名单去空白与空行() {
        #expect(SettingsRules.blacklist(" 1Password \n\n  Keychain Access\n ") == ["1Password", "Keychain Access"])
    }

    @Test func 代理选自定义但没存过地址时只展开地址栏() {
        #expect(SettingsRules.proxyChoice("custom", savedMode: "system", savedUrl: "") == .expandCustom)
        #expect(SettingsRules.proxyChoice("custom", savedMode: "system", savedUrl: "socks5://h:1") == .commit("custom"))
        #expect(SettingsRules.proxyChoice("none", savedMode: "system", savedUrl: "") == .commit("none"))
        #expect(SettingsRules.proxyChoice("system", savedMode: "system", savedUrl: "") == .unchanged)
    }

    @Test func 导入说明单独列出端点与黑名单的变化() {
        let result = summary(styles: 1, glossaries: 2,
                             endpoints: [EndpointChange(providerId: "custom", url: ""),
                                         EndpointChange(providerId: "custom-anonymous", url: "http://local.example/v1"),
                                         EndpointChange(providerId: "azure", url: "https://x")],
                             added: ["Slack"])
        let notice = SettingsRules.importNotice(result, zh)
        #expect(notice.contains("\(zh("prefs.engine.customBaseUrl")) (\(zh("prefs.engine.apiKey"))) → \(zh("prefs.general.importedEndpointDefault"))"))
        #expect(notice.contains("\(zh("prefs.engine.customBaseUrl")) (\(zh("prefs.engine.authNone"))) → http://local.example/v1"))
        #expect(notice.contains("azure → https://x"))
        #expect(notice.contains("Slack"))
        #expect(!notice.contains(zh("prefs.general.importedBlacklistRemoved", ["list": ""])))
        #expect(notice.contains(zh("prefs.general.importedStyles", ["count": "1"])))
        #expect(notice.contains(zh("prefs.general.importedGlossaries", ["count": "2"])))
    }

    @Test func 导入说明里旧风格与术语表为零时不提() {
        let result = summary(version: 2)
        #expect(SettingsRules.importNotice(result, zh) == zh("prefs.general.imported", ["version": "2"]))
    }

    @Test func 导入确认框列出会覆盖的和有副作用的改动() {
        let preview = SettingsRules.importPreview(
            summary(endpoints: [EndpointChange(providerId: "openai", url: "https://relay")], removed: ["1Password"],
                    replacedStyles: 1, replacedGlossaries: 3, retention: 7, proxy: "http://127.0.0.1:7890", hotkeys: true),
            zh
        )
        for line in [
            zh("prefs.general.importPreview", ["version": "1"]),
            zh("prefs.general.importEndpoints", ["list": "openai → https://relay"]),
            zh("prefs.general.importProxy", ["proxy": "http://127.0.0.1:7890"]),
            zh("prefs.general.importBlacklistRemoved", ["list": "1Password"]),
            zh("prefs.general.importRetention", ["days": "7"]),
            zh("prefs.general.importHotkeys"),
            zh("prefs.general.importReplacesStyles", ["count": "1"]),
            zh("prefs.general.importReplacesGlossaries", ["count": "3"]),
        ] {
            #expect(preview.contains(line), "\(line)")
        }
    }

    @Test func 代理改成跟随系统或不使用时不说成地址() {
        #expect(SettingsRules.importPreview(summary(proxy: "system"), zh).contains(zh("prefs.general.importProxySystem")))
        #expect(SettingsRules.importPreview(summary(proxy: "none"), zh).contains(zh("prefs.general.importProxyNone")))
        #expect(!SettingsRules.importPreview(summary(proxy: "none"), zh).contains(zh("prefs.general.importProxy", ["proxy": "none"])))
    }

    @Test func 什么都没变的导入确认框只有一句() {
        #expect(SettingsRules.importPreview(summary(), zh) == zh("prefs.general.importPreview", ["version": "1"]))
    }

    @Test func 错误只显示信息不带枚举名() {
        #expect(SettingsRules.message(EngineError.InvalidSetting(message: "代理地址不合法")) == "代理地址不合法")
    }

    @Test func 界面语言选项与语言表() {
        #expect(Languages.uiLocales.map(\.value) == ["system", "zh-CN", "zh-TW", "en", "ja", "ko", "fr", "de", "es", "vi"])
        #expect(Languages.label("ja") == "日本語")
        #expect(Languages.label("xx") == "xx")
    }
}

@Suite("开机自启（LaunchAgent）")
struct AutostartTests {
    private func home(_ tag: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("umuo-autostart-\(tag)-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    @Test func plist里有launchd真正要的键且不开KeepAlive() {
        let plist = Autostart.plist(program: "/Applications/umuo.app/Contents/MacOS/umuo")
        #expect(plist.contains("<string>app.umuo.desktop</string>"))
        #expect(plist.contains("<key>RunAtLoad</key>"))
        #expect(plist.contains("<true/>"))
        #expect(!plist.contains("KeepAlive"))
    }

    /// 可执行文件从 umuo-desktop 改名为 umuo：同一个 .app 里旧文件名的登录项改写到新路径，其余情况不碰。
    @Test func 改名后把同一个App里旧文件名的登录项改写到新路径() throws {
        let dir = try home("rename")
        defer { try? FileManager.default.removeItem(at: dir) }
        let macOS = dir.appendingPathComponent("umuo.app/Contents/MacOS")
        try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
        let current = macOS.appendingPathComponent("umuo")
        try Data().write(to: current)
        let url = Autostart.plistURL(home: dir)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Autostart.plist(program: macOS.appendingPathComponent("umuo-desktop").path).write(to: url, atomically: true, encoding: .utf8)
        #expect(!Autostart.isEnabled(home: dir, program: current.path), "改名前：登录项指向已不存在的旧文件名")
        #expect(Autostart.migrateRenamedExecutable(home: dir, program: current.path))
        #expect(Autostart.isEnabled(home: dir, program: current.path))
        #expect(!Autostart.migrateRenamedExecutable(home: dir, program: current.path), "已经是新路径：不再改写")

        // 指向别处的旧拷贝（如 ~/Downloads）：不碰，交给设置页提示重开
        let elsewhere = dir.appendingPathComponent("Downloads/umuo.app/Contents/MacOS/umuo-desktop").path
        try Autostart.plist(program: elsewhere).write(to: url, atomically: true, encoding: .utf8)
        #expect(!Autostart.migrateRenamedExecutable(home: dir, program: current.path))
        #expect(Autostart.program(inPlist: try String(contentsOf: url, encoding: .utf8)) == elsewhere)

        // 没开开机自启：什么都不写
        try FileManager.default.removeItem(at: url)
        #expect(!Autostart.migrateRenamedExecutable(home: dir, program: current.path))
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func 路径里的XML元字符被转义且能原样读回() {
        let program = "/Users/a&b/My <App>/umuo"
        let plist = Autostart.plist(program: program)
        #expect(plist.contains("a&amp;b"))
        #expect(plist.contains("My &lt;App&gt;"))
        #expect(Autostart.program(inPlist: plist) == program)
    }

    @Test func 打开写文件关掉删文件() throws {
        let dir = try home("cycle")
        defer { try? FileManager.default.removeItem(at: dir) }
        let exec = dir.appendingPathComponent("umuo")
        try Data().write(to: exec)
        #expect(!Autostart.isEnabled(home: dir))
        #expect(try Autostart.setEnabled(true, home: dir, program: exec.path))
        #expect(try String(contentsOf: Autostart.plistURL(home: dir), encoding: .utf8).contains(exec.path))
        #expect(try !Autostart.setEnabled(false, home: dir, program: exec.path))
        // 关掉一个本来就关着的不算错
        #expect(try !Autostart.setEnabled(false, home: dir, program: exec.path))
    }

    @Test func 指向已不存在的程序算关() throws {
        let dir = try home("stale")
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = Autostart.plistURL(home: dir)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Autostart.plist(program: dir.appendingPathComponent("gone/umuo").path).write(to: url, atomically: true, encoding: .utf8)
        #expect(!Autostart.isEnabled(home: dir))
    }

    @Test func 登录项指向别处的旧拷贝_对当前程序算关() throws {
        let dir = try home("other")
        defer { try? FileManager.default.removeItem(at: dir) }
        let old = dir.appendingPathComponent("Downloads/umuo"), current = dir.appendingPathComponent("Applications/umuo")
        for exec in [old, current] {
            try FileManager.default.createDirectory(at: exec.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: exec)
        }
        #expect(try Autostart.setEnabled(true, home: dir, program: old.path))
        #expect(Autostart.isEnabled(home: dir, program: old.path))
        #expect(!Autostart.isEnabled(home: dir, program: current.path))
        #expect(try Autostart.setEnabled(true, home: dir, program: current.path), "再打开一次改写成当前这份")
    }

    @Test func 临时位置被拒绝且不留文件() throws {
        let dir = try home("translocated")
        defer { try? FileManager.default.removeItem(at: dir) }
        for program in ["/Volumes/umuo/umuo.app/Contents/MacOS/Umuo",
                        "/private/var/folders/x/T/AppTranslocation/ABC/d/umuo.app/Contents/MacOS/Umuo"]
        {
            #expect(Autostart.checkLaunchPath(program) != nil)
            #expect(throws: Autostart.Failure.self) { try Autostart.setEnabled(true, home: dir, program: program) }
            #expect(!FileManager.default.fileExists(atPath: Autostart.plistURL(home: dir).path))
        }
        #expect(Autostart.checkLaunchPath("/Applications/umuo.app/Contents/MacOS/Umuo") == nil)
    }

    @Test func 与旧版客户端同一个文件() {
        #expect(Autostart.plistURL(home: URL(fileURLWithPath: "/Users/someone")).path
            == "/Users/someone/Library/LaunchAgents/app.umuo.desktop.plist")
    }
}

@Suite("Keychain 交互与写入", .serialized)
struct KeychainLockTests {
    private static func interactionAllowed() -> Bool {
        var allowed: DarwinBoolean = false
        _ = SecKeychainGetUserInteractionAllowed(&allowed)
        return allowed.boolValue
    }

    @Test func 用户授权期间静默读立即返回_授权后恢复静默读() throws {
        let reads = OSAllocatedUnfairLock<[Bool]>(initialState: [])
        var silent = Keychain(service: "app.umuo.tests")
        silent.calls.copyMatching = { _, item in
            reads.withLock { $0.append(Self.interactionAllowed()) }
            item.pointee = Data("sk-existing".utf8) as CFData
            return errSecSuccess
        }
        let reader = silent
        var authorizing = reader
        authorizing.calls.copyMatching = { _, item in
            #expect(Self.interactionAllowed())
            do throws(Keychain.Failure) {
                _ = try reader.read(account: "openai")
                Issue.record("授权期间不应读到 Key")
            } catch {
                #expect(error.interactionNotAllowed)
            }
            item.pointee = Data("sk-existing".utf8) as CFData
            return errSecSuccess
        }
        try authorizing.authorize(account: "openai")
        #expect(try reader.read(account: "openai") == "sk-existing")
        #expect(reads.withLock { $0 } == [false])
        #expect(Self.interactionAllowed())
    }

    @Test func 写与删期间允许系统交互_静默读立即返回() throws {
        var silent = Keychain(service: "app.umuo.tests")
        silent.calls.copyMatching = { _, _ in errSecItemNotFound }
        let reader = silent
        let seen = OSAllocatedUnfairLock<[String]>(initialState: [])
        let probe: @Sendable (String) -> Void = { name in
            #expect(Self.interactionAllowed())
            do throws(Keychain.Failure) {
                _ = try reader.read(account: "openai")
                Issue.record("静默读应报告交互中的状态")
            } catch {
                #expect(error.interactionNotAllowed)
            }
            seen.withLock { $0.append(name) }
        }
        var keychain = Keychain(service: "app.umuo.tests")
        keychain.calls.copyMatching = { _, _ in errSecItemNotFound }
        keychain.calls.add = { _ in probe("add"); return errSecDuplicateItem }
        keychain.calls.update = { _, _ in probe("update"); return errSecSuccess }
        keychain.calls.delete = { _ in probe("delete"); return errSecItemNotFound }
        try keychain.write(account: "openai", secret: "sk-test")
        try keychain.delete(account: "openai")
        #expect(seen.withLock { $0 } == ["add", "delete", "update", "delete"])
    }

    @Test func 已有条目时删掉重建_不原地更新() throws {
        // 原地 update 不动 ACL：旧版写的条目只信任旧版的 cdhash，重新保存后新版照样读不到（errSecAuthFailed）。
        let calls = OSAllocatedUnfairLock<[String]>(initialState: [])
        var keychain = Keychain(service: "app.umuo.tests")
        keychain.calls.copyMatching = { _, _ in errSecItemNotFound }
        keychain.calls.add = { _ in
            calls.withLock { $0.append("add") }
            return calls.withLock { $0.contains("delete") } ? errSecSuccess : errSecDuplicateItem
        }
        keychain.calls.update = { _, _ in calls.withLock { $0.append("update") }; return errSecSuccess }
        keychain.calls.delete = { _ in calls.withLock { $0.append("delete") }; return errSecSuccess }
        try keychain.write(account: "deepseek", secret: "sk-new")
        #expect(calls.withLock { $0 } == ["add", "delete", "add"])
    }

    /// 审查发现：删掉旧条目后重建被拒（钥匙串被锁、用户拒绝），旧 Key 不能跟着没了。
    @Test func 重建失败时写回旧值_用户不丢Key() {
        let stored = OSAllocatedUnfairLock<Data?>(initialState: Data("sk-old".utf8))
        var keychain = Keychain(service: "app.umuo.tests")
        keychain.calls.copyMatching = { _, item in
            guard let data = stored.withLock({ $0 }) else { return errSecItemNotFound }
            item.pointee = data as CFData
            return errSecSuccess
        }
        keychain.calls.delete = { _ in stored.withLock { $0 = nil }; return errSecSuccess }
        keychain.calls.add = { query in
            let dict = query as NSDictionary
            guard let data = dict[kSecValueData] as? Data else { return errSecParam }
            return stored.withLock { current -> OSStatus in
                if current != nil { return errSecDuplicateItem }
                // 新 Key 写不进去（用户拒绝），写回旧值放行
                if data == Data("sk-new".utf8) { return errSecAuthFailed }
                current = data
                return errSecSuccess
            }
        }
        #expect(throws: Keychain.Failure.self) { try keychain.write(account: "deepseek", secret: "sk-new") }
        #expect(stored.withLock { $0 } == Data("sk-old".utf8))
    }

    @Test func 删不掉时退回原地更新() throws {
        let calls = OSAllocatedUnfairLock<[String]>(initialState: [])
        var keychain = Keychain(service: "app.umuo.tests")
        keychain.calls.copyMatching = { _, _ in errSecItemNotFound }
        keychain.calls.add = { _ in calls.withLock { $0.append("add") }; return errSecDuplicateItem }
        keychain.calls.update = { _, _ in calls.withLock { $0.append("update") }; return errSecSuccess }
        keychain.calls.delete = { _ in calls.withLock { $0.append("delete") }; return errSecAuthFailed }
        try keychain.write(account: "deepseek", secret: "sk-new")
        #expect(calls.withLock { $0 } == ["add", "delete", "update"])
    }
}

@Suite("设置页多语言适配与录键提示")
struct SettingsAdaptivityTests {
    @Test func 语音快捷键使用专用录制提示键() {
        #expect(HotkeyRecorderButton.recordingHintKey(for: HotkeyCenter.voiceField) == "prefs.hotkey.recordingVoice")
        #expect(HotkeyRecorderButton.recordingHintKey(for: "selectionHotkey") == "prefs.hotkey.recording")
        #expect(HotkeyRecorderButton.recordingHintKey(for: "ocrHotkey") == "prefs.hotkey.recording")
    }

    @Test func 额外目标语言清单按界面语言拼接且非中日文不含中文顿号() {
        let items = ["English", "日本語", "한국어"]
        for locale in [AppLocale.en, .de, .fr, .es, .vi, .ko] {
            let formatted = ExtraLanguagesPicker.formatList(items, locale: locale)
            #expect(!formatted.contains("、"), "\(locale.rawValue) 不应出现中文顿号：\(formatted)")
            #expect(formatted.contains("English"))
            #expect(formatted.contains("日本語"))
            #expect(formatted.contains("한국어"))
        }
        #expect(ExtraLanguagesPicker.formatList([], locale: .en) == "")
        #expect(ExtraLanguagesPicker.summary(selected: ["en", "ja"], excluded: "en", none: "None", locale: .en)
            == Languages.label("ja"))
        #expect(ExtraLanguagesPicker.summary(selected: ["en"], excluded: "en", none: "None", locale: .en) == "None")
    }
}
