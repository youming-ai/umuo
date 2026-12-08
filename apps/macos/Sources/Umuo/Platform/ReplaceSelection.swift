import AppKit
import ApplicationServices

/// 浮窗「替换原文」：确认源应用恢复后检查目标可写性，再执行写入。
///
/// 浮窗只有在取词时 AX 读得出选区（记下了 `writeTarget`）才给「替换原文」，所以这里总有可比对的控件与选区。
/// 首选 AX 改写选区；AX 回了成功却没改（Slack 等 Electron 富文本框）或被拒时，**有 ⌘V 兜底**。
/// 明确只读的文本控件（终端）直接拒绝，免得 ⌘V 把译文打进 shell。
///
/// **同步阻塞、不要在主线程调**：AX 往返、剪贴板互斥锁（⌘C 降级的事务可能正拿着它，最长约 1 秒）、合成按键都在这里。
enum ReplaceSelection {
    /// `original` 必须与取词时读到的逐字相同（浮窗的原文来自 Start 事件，Rust 原样回传请求里的文本）。
    /// `target` 是取词时记下的凭据（`Selection.selectionWriteTarget`）。
    /// AX、剪贴板、按键与前台查询可注入：测试换成假的，不碰真实系统。
    static func replace(_ text: String, original: String, owner: String, target: String,
                        probe: FocusedTextProbing = AXTextProbe(), paster: ControlledPaste = ControlledPaste(),
                        frontmost: () -> String? = FrontmostApp.liveToken) throws(AXWriteBack.Refused)
    {
        guard probe.trusted() else { throw AXWriteBack.Refused("error.accessibilityRequired") }
        let element = probe.focusedElement()
        // 取词后用户可能在同一应用里点进了密码框：前台 pid 守卫拦不住
        if probe.secureInput(element) { throw AXWriteBack.Refused("error.secureInput") }
        let name = kAXSelectedTextAttribute
        // 凭据与取词时同一口径：还是那个控件（报告选区位置的应用连位置一起比），选区也还读得出
        guard let element, let current = probe.string(element, name), probe.targetToken(element) == target else {
            throw AXWriteBack.Refused("error.selectionChanged")
        }
        try AXWriteBack.checkWritable(.selection, probe.isSettable(element, name))
        // 选区必须还是翻译的那段原文：塌成光标、换了一段都不写（否则译文插在光标处或盖掉新选区）
        try AXWriteBack.checkUnchanged(.selection, current, original)

        let valueBefore = probe.string(element, kAXValueAttribute)
        if probe.writeConfirmed(text, to: element, name, original: original) { return }

        try pasteFallback(text, owner: owner, paster: paster, frontmost: frontmost, validate: {
            finalCheck(element, original: original, target: target, probe: probe)
        }, landed: { writeLanded(text, in: element, valueBefore: valueBefore, probe: probe) })
    }

    /// AX 写入过了确认窗口才生效（有的应用异步应用改动）：整框内容变了、且含译文。这时不能再 ⌘V，否则译文出现两遍；
    /// 也不能按「选区变了」报失败——译文已经在里面了。
    static func writeLanded(_ text: String, in element: AXUIElement, valueBefore: String?,
                            probe: FocusedTextProbing) -> Bool {
        guard let valueBefore, let after = probe.string(element, kAXValueAttribute) else { return false }
        return after != valueBefore && after.contains(text)
    }

    /// 按 ⌘V 前的最后一道核对（拿着剪贴板锁、用户剪贴板还没动）：聚焦的还是开头查到的那个元素、
    /// 不是密码框、选区仍是原文（读不出也算变了）。返回拒绝理由，nil = 放行。
    static func finalCheck(_ element: AXUIElement, original: String, target: String? = nil,
                           probe: FocusedTextProbing) -> UserText? {
        let current = probe.focusedElement()
        if probe.secureInput(current) { return UserText("error.secureInput") }
        // 同一应用里换了控件或选区：如实说选区变了；「切换了应用」只留给前台应用真的变了的情形
        guard let current, CFEqual(element, current) else { return UserText("error.selectionChanged") }
        if let target, probe.targetToken(current) != target {
            return UserText("error.selectionChanged")
        }
        do {
            try AXWriteBack.checkUnchanged(.selection, probe.string(current, kAXSelectedTextAttribute), original)
        } catch { return error.text }
        return nil
    }

    /// 兜底：受控粘贴（`ControlledPaste`，与语音交付同一套）。只留给 AX 写不进的 App（Electron 等）。
    ///
    /// 快照用户剪贴板 → 写译文 → ⌘V → 等目标应用读完 → 剪贴板没被别人动过才恢复；整个事务拿着 `Pasteboard.exclusive`，
    /// 中间插不进 ⌘C 取词降级。剪贴板与按键可注入：测试换成私有剪贴板与假的粘贴。
    static func pasteFallback(_ text: String, owner: String, paster: ControlledPaste = ControlledPaste(),
                              frontmost: () -> String? = FrontmostApp.liveToken,
                              validate: () -> UserText? = { nil },
                              landed: () -> Bool = { false }) throws(AXWriteBack.Refused)
    {
        // 等剪贴板锁（最长约 1 秒）期间用户可能切走了：⌘V 发往前台，按下前最后核对一次。
        // 没过的理由如实上报（进了密码框、选区变了），不笼统说「目标已切换」。
        var refusal = UserText("error.targetChanged")
        var alreadyLanded = false
        let outcome = paster.run(text, proceed: {
            guard frontmost() == owner else { return false }
            if landed() {
                alreadyLanded = true
                return false
            }
            if let reason = validate() {
                refusal = reason
                return false
            }
            return true
        })
        switch outcome {
        case .pasted: return
        case .skipped where alreadyLanded: return
        case .skipped: throw AXWriteBack.Refused(refusal)
        case .clipboardTooLarge: throw AXWriteBack.Refused(Pasteboard.tooLarge)
        case .clipboardChanged: throw AXWriteBack.Refused(Pasteboard.changed)
        case let .failed(text): throw AXWriteBack.Refused(text)
        }
    }

    /// 把源应用切回前台（设应用的 `AXFrontmost`）。AX 调用，工作线程上调。
    static func activate(pid token: String) -> Bool {
        guard let pid = pid_t(token), pid > 0 else { return false }
        let application = AXUIElementCreateApplication(pid)
        return AXUIElementSetAttributeValue(application, "AXFrontmost" as CFString, kCFBooleanTrue) == .success
    }

    /// 把源应用切回前台，并等到前台确实是它（最多约 600 ms）；回来后再多等一拍，让它把输入框的焦点与选区恢复好
    /// 浮窗「替换原文」与撰写窗 ⌘⇧↩ 共用。同步阻塞，工作线程上调。
    ///
    /// 不保证回得来：调用方必须在写入 / 粘贴前用 `FrontmostApp.liveToken()` 再核对一次。
    static func refocus(_ owner: String) {
        guard activate(pid: owner) else { return }
        for _ in 0 ..< 24 {
            Thread.sleep(forTimeInterval: 0.025)
            if FrontmostApp.liveToken() == owner {
                Thread.sleep(forTimeInterval: 0.05)
                return
            }
        }
    }
}
