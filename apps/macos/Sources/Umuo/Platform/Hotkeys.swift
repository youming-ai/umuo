import Foundation
import os
import UmuoCore

/// 四个快捷键对应的功能，按下后由 `AppModel.perform` 交给对应的窗口。
enum HotkeyAction: String, CaseIterable, Sendable {
    case selection, silentReplace, compose, ocr
}

/// 全局快捷键的注册、重注册、暂停与录键；修饰键手势由 `ModifierShortcutRouter` 接到同一个事件监听。
///
/// 每条设置先经 Rust 的 `parseHotkey` 分流：连按两下修饰键（⌃⌃）**必须先分流出去**——交给组合键解析
/// 会失败、然后悄悄回落到默认组合键，用户设了 ⌃⌃，实际生效的却是 ⌥D。
@MainActor
final class HotkeyCenter {
    /// 一行快捷键配置：设置字段名（`settings.json` 的 camelCase 键，也是失败清单里记的名字）、
    /// 回落的组合键、要触发的功能。回落只用于缺字段、或「既不是连按、又解析不了」的值；
    /// 清空了的不回落、不注册；连按监听起不来时也不回落，而是标成失败。连按默认的两行写旧版默认 ⌥D / ⌥⇧T 占位。
    nonisolated static let table: [(field: String, fallback: String, action: HotkeyAction)] = [
        ("selectionHotkey", "Alt+D", .selection),
        ("silentReplaceHotkey", "Alt+Shift+T", .silentReplace),
        ("composeHotkey", "Alt+Cmd+A", .compose),
        ("ocrHotkey", "Alt+Cmd+O", .ocr),
    ]

    nonisolated static let voiceField = "voiceHotkey"
    nonisolated static let voiceTranslateField = "voiceTranslateHotkey"

    /// 两个语音键的字段、默认手势、旧版组合键回落与任务。
    nonisolated static let voiceTable: [(field: String, defaultKey: VoiceModifier, fallback: String, task: VoiceTask)] = [
        (voiceField, .function, "Alt+Cmd+V", .tidy),
        (voiceTranslateField, .rightCommand, "Ctrl+Cmd+V", .translate),
    ]

    /// 录快捷键最长持续多久。超过就当作被放弃，自动恢复全局快捷键。
    nonisolated static let recordingLimit: TimeInterval = 30

    /// 一行解析之后要做什么。
    enum Plan: Equatable {
        case combo(HotkeyCombo.Parsed)
        case doubleTap(DoubleTap)
    }

    /// 用户清空了这个快捷键（修剪后为空）：不注册，也不算失败——划词、原地替换、撰写、截图在菜单栏还有入口，
    /// 划词另有 PopClip；语音的按住说话只能靠快捷键，清空即关掉这个入口。
    /// 与注册同一个修剪规则（Rust 的 `parseHotkey`），不在 Swift 里另判一次空白。
    nonisolated static func isCleared(_ value: String) -> Bool {
        if case .combo(value: "") = parseHotkey(value: value) { true } else { false }
    }

    /// 一个设置值 → 计划；清空了返回 nil（不注册）。缺字段（`nil`）回落到兜底键 `fallback`，与清空区分开。
    /// Rust 按 `Settings::default` 补齐缺的键再交给 Swift，缺字段只出现在手写的部分 JSON（测试、内核打开前的占位）里；
    /// 划词、原地替换的兜底键是 ⌥D / ⌥⇧T，不是 Rust 的默认值 ⌃⌃ / ⌥⌥（连按不能当组合键回落）。
    nonisolated static func plan(_ value: String?, fallback: String) -> Plan? {
        let value = value ?? fallback
        if isCleared(value) { return nil }
        return switch parseHotkey(value: value) {
        case let .doubleTap(tap): .doubleTap(tap)
        // 兜底键都是合法组合键，回落一定解析得出来
        case let .combo(combo): .combo(HotkeyCombo.parse(combo) ?? HotkeyCombo.parse(fallback)!)
        }
    }

    /// 设置 → 要注册的每行计划，清空了的行不在里面。纯函数：选回落、分流连按都在这里，selftest 不用真的注册就能验。
    nonisolated static func plan(_ values: [String: String]) -> [(field: String, plan: Plan, action: HotkeyAction)] {
        table.compactMap { row in
            plan(values[row.field], fallback: row.fallback).map { (row.field, $0, row.action) }
        }
    }

    /// 从 `Engine.settingsJson()` 里只取快捷键字段（四个入口 + 两个语音键；不用 Codable 解整份设置，见迁移文档「必须守住的兼容性」）。
    nonisolated static func values(settingsJson: String) -> [String: String] {
        let object = (try? JSONSerialization.jsonObject(with: Data(settingsJson.utf8))) as? [String: Any] ?? [:]
        let fields = table.map(\.field) + voiceTable.map(\.field)
        return fields.reduce(into: [:]) { values, field in values[field] = object[field] as? String }
    }

    /// 语音键当前生效值的显示名（「⌥⌘V」），浮层提示用。解析不出的值实际注册的是默认键，显示也用默认键；
    /// 不注册的键（清空了、设成了连按）没有显示名。
    nonisolated static func voiceLabels(_ values: [String: String]) -> [VoiceTask: String] {
        voiceTable.reduce(into: [:]) { labels, row in
            let value = values[row.field] ?? row.defaultKey.rawValue
            if let key = VoiceModifier(value: value) {
                labels[row.task] = HotkeyFormat.parts(key.rawValue).joined()
                return
            }
            guard case .combo? = plan(values[row.field], fallback: row.fallback) else { return }
            let effective = if case .combo? = HotkeyCombo.resolve(value) {
                value
            } else {
                row.fallback
            }
            labels[row.task] = HotkeyFormat.parts(effective).joined()
        }
    }

    private let perform: @MainActor (HotkeyAction) -> Void
    private let combos = GlobalHotkeys()
    private let modifierShortcuts = ModifierShortcutRouter()
    private var pendingFn: Task<Void, Never>?
    private var activeFnTask: VoiceTask?
    nonisolated static let fnHoldDelay: Duration = .milliseconds(180)

    /// 最近一次生效的设置，录键结束或超时后按它重注册。
    private var values: [String: String] = [:]

    /// 注册失败的设置字段名（界面按它把失败标在对应那一行上）。
    private(set) var failures: [String] = []
    /// 用户点了「暂停」。暂停期间连组合键也注销：只在回调里拦的话，系统照样把按键截给 umuo，
    /// 用户想借暂停把冲突的键让给别的应用也让不出去。连按是只读监听，靠 `suspended` 拦即可。
    var paused = false {
        didSet {
            guard paused != oldValue, hasRegistered, recordingUntil == nil else { return }
            if paused {
                unregisterCombos("暂停时注销全局快捷键失败")
            } else {
                register(values)
                onRegistered?()
            }
        }
    }
    /// 注册过（正式包启动时）：开发构建与测试进程从不注册，取消暂停时也不能凭空注册默认键。
    private var hasRegistered = false
    /// 录键截止时刻（单调时钟秒，同 Rust 的 Instant，不受改系统时间影响）。
    private var recordingUntil: TimeInterval?
    /// 重注册完成（失败清单可以读了）、或补启动连按监听之后调用（设置窗据此刷新失败提示）。
    var onRegistered: (@MainActor () -> Void)?
    /// 语音快捷键的按下与松开都带任务，供 `VoiceController` 核对录音属于哪个键。没接上就不注册语音键。
    /// `interrupt`：组合键要被注销时调用——按住期间注销，松开事件就再也收不到了，由它取消还按着的那次录音。
    var voice: (press: @MainActor (VoiceTask) -> Void, release: @MainActor (VoiceTask) -> Void,
                toggle: @MainActor (VoiceTask) -> Void, cancel: @MainActor (VoiceTask) -> Void,
                interrupt: @MainActor () -> Void)?

    init(perform: @escaping @MainActor (HotkeyAction) -> Void) {
        self.perform = perform
    }

    /// 已注册的组合键个数（selftest 用）。
    var registeredCombos: Int { combos.count }
    var doubleTapListening: Bool { modifierShortcuts.started }

    /// 全局快捷键此刻是否应当不响应：用户点了「暂停」，或设置窗正在录快捷键。
    /// 组合键与连按两下共用这一个判断，加新的快捷键类型时不必记得再判断一遍。
    var suspended: Bool {
        paused || recordingUntil.map { Self.now() < $0 } ?? false
    }

    /// 清掉全部旧注册、按新设置重注册，**不用重启**。只在快捷键真的变了时调（`SettingsUpdate.hotkeysChanged`）：
    /// 每拨一个开关都重注册一遍会白白清空又重建失败记录。
    func reregister(_ values: [String: String]) {
        // 正在录快捷键或已暂停：组合键此刻是故意注销的。只记下新设置，录键结束 / 取消暂停后再按它注册
        guard recordingUntil == nil, !paused else {
            self.values = values
            return
        }
        unregisterCombos()
        register(values)
        // 通知设置窗：重注册已完成，可以读新的失败清单了（比猜一个延时可靠）。
        onRegistered?()
    }

    /// 注销全部组合键。语音键可能正被按住：注销后系统不再送来松开事件，先取消那次录音（不交付）。
    private func unregisterCombos(_ context: String = "清除旧快捷键失败") {
        cancelModifierVoice()
        voice?.interrupt()
        for status in combos.unregisterAll() {
            print("umuo: \(context)：OSStatus \(status)")
        }
    }

    /// 注册全局快捷键。注册失败**不让启动失败**：一个被别的 App 占用的组合键不该把整个客户端拖垮（PRD §12.1）。
    /// 失败记进 `failures`，而不只是打日志（PRD §7.2 的冲突提示）。
    func register(_ values: [String: String]) {
        self.values = values
        hasRegistered = true
        // 每次注册前清空：旧的失败记录已经过期。
        failures = []
        var taps: [ModifierShortcutRouter.Binding] = []
        for row in Self.plan(values) {
            switch row.plan {
            case let .doubleTap(tap):
                taps.append(.init(tap: tap, field: row.field, action: row.action))
            case let .combo(parsed):
                let action = row.action
                do {
                    try combos.register(parsed) { [weak self] in
                        // 暂停与录键检查放在**这一处**而不是四个处理函数里
                        guard let self, !self.suspended else { return }
                        self.perform(action)
                    }
                } catch {
                    print("umuo: \(row.field) 快捷键注册失败（可能已被其它应用占用）：\(error)")
                    failures.append(row.field)
                }
            }
        }
        let gestures = registerVoice(values, taps: taps)
        do {
            try modifierShortcuts.set(taps, voice: gestures, dispatch: dispatcher(), dispatchVoice: voiceDispatcher())
        } catch {
            print("umuo: 修饰键快捷键不可用：\(error)")
            failures += modifierShortcuts.fields
        }
    }

    /// 语音的按住说话：按下受暂停与录键拦截，松开**不拦**——按下已经开了录音，
    /// 松开被吞掉的话录音就停不下来（状态机会忽略没有录音时的松开）。
    private func registerVoice(_ values: [String: String], taps: [ModifierShortcutRouter.Binding]) -> [ModifierShortcutRouter.VoiceBinding] {
        guard let voice else { return [] }
        var gestures: [ModifierShortcutRouter.VoiceBinding] = []
        var rows: [(field: String, task: VoiceTask, parsed: HotkeyCombo.Parsed)] = []
        for row in Self.voiceTable {
            let value = values[row.field] ?? row.defaultKey.rawValue
            if let key = VoiceModifier(value: value) {
                let overlapsTap = key == .rightCommand && taps.contains { HotkeyConflict.overlapsRightCommand($0.tap) }
                guard !overlapsTap, !gestures.contains(where: { $0.key == key }) else {
                    failures.append(row.field)
                    continue
                }
                gestures.append(.init(key: key, field: row.field, task: row.task))
                continue
            }
            switch Self.plan(value, fallback: row.fallback) {
            // 清空了：不注册，也不算失败
            case nil: continue
            case .doubleTap?:
                print("umuo: \(row.field) 设成了连按两下修饰键，按住说话只能用组合键")
                failures.append(row.field)
            case let .combo(parsed)?: rows.append((row.field, row.task, parsed))
            }
        }
        for row in rows {
            let task = row.task
            let released = Self.releasedVoiceTasks(row.parsed, among: rows.map { ($0.task, $0.parsed) })
            do {
                try combos.register(row.parsed, action: { [weak self] in
                    guard let self, !self.suspended else { return }
                    voice.press(task)
                }, onRelease: { released.forEach(voice.release) })
            } catch {
                print("umuo: \(row.field) 快捷键注册失败（可能已被其它应用占用）：\(error)")
                failures.append(row.field)
            }
        }
        return gestures
    }

    private func cancelModifierVoice() {
        pendingFn?.cancel()
        pendingFn = nil
        activeFnTask = nil
        modifierShortcuts.resetVoice()
    }

    private func handleVoiceModifier(_ action: VoiceModifier.Action, task: VoiceTask) {
        guard let voice, !suspended else { return }
        switch action {
        case .hold:
            pendingFn?.cancel()
            pendingFn = Task { [weak self] in
                try? await Task.sleep(for: Self.fnHoldDelay)
                guard let self, !Task.isCancelled, !self.suspended else { return }
                self.pendingFn = nil
                self.activeFnTask = task
                voice.press(task)
            }
        case .release, .cancel:
            pendingFn?.cancel()
            pendingFn = nil
            guard activeFnTask == task else { return }
            activeFnTask = nil
            if action == .release { voice.release(task) } else { voice.cancel(task) }
        case .toggle:
            voice.toggle(task)
        }
    }

    /// 一个语音键松开时，算作松开的任务：主键相同的语音键一并算上。
    /// 两个旧版语音组合键同为 V（⌥⌘V / ⌃⌘V），按住时换修饰键再松开，Carbon 可能把松开记在另一个键上；
    /// 主键已经抬起，用它的组合键都不再按着，不能因此让录音一直录到上限。
    nonisolated static func releasedVoiceTasks(_ parsed: HotkeyCombo.Parsed,
                                               among rows: [(task: VoiceTask, parsed: HotkeyCombo.Parsed)]) -> [VoiceTask] {
        guard case let .combo(combo) = parsed else { return [] }
        return rows.compactMap { row in
            if case let .combo(other) = row.parsed, other.keyCode == combo.keyCode { row.task } else { nil }
        }
    }

    /// 注销全部组合键（退出、或 selftest 收尾）。连按绑定一并清空，监听线程留着但不再触发任何功能。
    func unregisterAll() {
        cancelModifierVoice()
        voice?.interrupt()
        combos.unregisterAll()
        modifierShortcuts.replaceBindings([])
        modifierShortcuts.replaceVoiceBindings([])
    }

    /// 之前因缺权限没启动起来、现在用户授了权：补启动监听，并把连按那几行的失败标记清掉。
    ///
    /// 新装用户的默认划词键就是 ⌃⌃——启动时多半还没授「输入监控」，监听起不来；授完权不补这一下，
    /// 就得改一次快捷键或重启客户端才能用。由设置窗与首次引导「检查权限」时调用。
    func retryStart() {
        let fields = modifierShortcuts.fields
        guard !fields.isEmpty, !modifierShortcuts.started else { return }
        guard (try? modifierShortcuts.start(dispatch: dispatcher(), dispatchVoice: voiceDispatcher())) != nil else { return }
        failures.removeAll { fields.contains($0) }
        onRegistered?()
    }

    /// 连按修饰键或语音手势需要「输入监控」。
    var usesModifierTap: Bool { !modifierShortcuts.fields.isEmpty }

    /// 设置窗开始 / 结束「录快捷键」。
    ///
    /// 开始时**注销全部组合键**：系统会把已注册的组合键直接截走，录键器收不到——不注销的话，
    /// 想重录当前这个键（或任何已占用的键）时什么也录不到。连按不注销，靠 `suspended` 挡住。
    /// 结束时按当前设置重新注册。录到一半窗口被关掉、来不及说「结束」，由定时器在截止后自动恢复。
    func setRecording(_ active: Bool) {
        let wasRecording = recordingUntil != nil
        recordingUntil = active ? Self.now() + Self.recordingLimit : nil
        if active {
            // 注销失败时，已占用的组合仍会被系统截走、录键器收不到——至少留下记录便于排查。
            unregisterCombos("录快捷键前注销全局快捷键失败")
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.recordingLimit + 0.2) { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, let until = self.recordingUntil, Self.now() >= until else { return }
                    self.recordingUntil = nil
                    self.reregister(self.values)
                }
            }
        } else if wasRecording {
            reregister(values)
        }
    }

    private nonisolated static func now() -> TimeInterval { ProcessInfo.processInfo.systemUptime }

    private func voiceDispatcher() -> @Sendable (VoiceModifier.Action, VoiceTask, UInt64) -> Void {
        { [weak self] action, task, revision in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self, self.modifierShortcuts.isCurrentVoice(revision) else { return }
                    self.handleVoiceModifier(action, task: task)
                }
            }
        }
    }

    /// 监听线程凑成连按之后：回主线程，不在暂停或录键时才执行。
    private func dispatcher() -> @Sendable (HotkeyAction) -> Void {
        { [weak self] action in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self, !self.suspended else { return }
                    self.perform(action)
                }
            }
        }
    }
}

/// 在同一个只读监听分发连按与语音手势。全用普通组合键时无需键盘监听或「输入监控」。
final class ModifierShortcutRouter: @unchecked Sendable {
    struct Binding: Sendable {
        let tap: DoubleTap
        /// 设置字段名（启动失败时按它标到设置页对应那一行）。
        let field: String
        let action: HotkeyAction
    }

    struct VoiceBinding: Sendable {
        let key: VoiceModifier
        let field: String
        let task: VoiceTask
    }

    private struct VoiceState {
        var bindings: [VoiceBinding] = []
        var detector = VoiceModifier.Detector()
        var revision: UInt64 = 0
    }

    private let voice = OSAllocatedUnfairLock(initialState: VoiceState())

    /// 当前生效的绑定。改快捷键时整体替换；监听本身不重建。监听线程上读，所以加锁。
    private let bindings = OSAllocatedUnfairLock<[Binding]>(initialState: [])
    /// 监听是否已经启动成功。**只记成功**：缺权限导致的失败要允许在用户授权后重试——
    /// 把失败也缓存住的话，授完权再改快捷键也启用不了，只能重启客户端。只在主线程上读写。
    private(set) var started = false
    private let detector = DoubleTapDetector()

    var fields: [String] { bindings.withLock { $0.map(\.field) } + voice.withLock { $0.bindings.map(\.field) } }

    func set(_ new: [Binding], voice: [VoiceBinding], dispatch: @escaping @Sendable (HotkeyAction) -> Void,
             dispatchVoice: @escaping @Sendable (VoiceModifier.Action, VoiceTask, UInt64) -> Void) throws(ModifierTap.Failure) {
        replaceBindings(new)
        replaceVoiceBindings(voice)
        guard !new.isEmpty || !voice.isEmpty else { return }
        try start(dispatch: dispatch, dispatchVoice: dispatchVoice)
    }

    func start(dispatch: @escaping @Sendable (HotkeyAction) -> Void,
               dispatchVoice: @escaping @Sendable (VoiceModifier.Action, VoiceTask, UInt64) -> Void) throws(ModifierTap.Failure) {
        guard !started else { return }
        try ModifierTap.start(onEvent: { [self] input in
            if let action = route(input, nowMs: Self.nowMs()) { dispatch(action) }
        }, onVoiceEvent: { [self] input in
            let result = voice.withLock { state -> (VoiceModifier.Action, VoiceTask, UInt64)? in
                guard !state.bindings.isEmpty, let (key, action) = state.detector.feed(input),
                      let binding = state.bindings.first(where: { $0.key == key }) else { return nil }
                return (action, binding.task, state.revision)
            }
            if let (action, task, revision) = result { dispatchVoice(action, task, revision) }
        })
        started = true
    }

    func replaceVoiceBindings(_ new: [VoiceBinding]) {
        voice.withLock {
            $0.bindings = new
            $0.detector = .init()
            $0.revision &+= 1
        }
    }

    func resetVoice() {
        voice.withLock {
            $0.detector = .init()
            $0.revision &+= 1
        }
    }

    func isCurrentVoice(_ revision: UInt64) -> Bool { voice.withLock { $0.revision == revision } }

    /// 喂给判定器，凑成连按就返回绑定的功能。纯同步，selftest 直接喂事件验它。
    func route(_ input: TapInput, nowMs: UInt64) -> HotkeyAction? {
        guard let key = detector.feed(input: input, nowMs: nowMs) else { return nil }
        return bindings.withLock { $0.first { doubleTapMatches(tap: $0.tap, key: key) }?.action }
    }

    /// 单调时钟（毫秒），不受改系统时间影响。
    static func nowMs() -> UInt64 { DispatchTime.now().uptimeNanoseconds / 1_000_000 }

    /// 换绑定但不启动监听（清空绑定、selftest）。
    func replaceBindings(_ new: [Binding]) { bindings.withLock { $0 = new } }
}
