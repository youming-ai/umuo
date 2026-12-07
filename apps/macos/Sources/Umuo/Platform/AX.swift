import AppKit
import ApplicationServices
import Carbon

/// Accessibility 的最小封装，取词（`Selection`）与写回（`AXWriteBack`）共用。
/// 封装 macOS Accessibility：全是线程安全的 C API，工作线程上直接调。
enum AX {
    /// 当前聚焦的 UI 元素（系统级 `AXFocusedUIElement`）。没有权限、没有焦点时为 nil。
    static func focusedElement(in application: AXUIElement = AXUIElementCreateSystemWide()) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(application,
                                            kAXFocusedUIElementAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID()
        else { return nil }
        return (value as! AXUIElement)
    }

    /// 选区在屏幕上的外框（AX 坐标：原点在主屏左上）。网页正文可能只提供文本标记范围。
    static func selectionBounds(_ element: AXUIElement, matching text: String) -> CGRect? {
        if var range = selectedRange(element), range.length > 0,
           let parameter = AXValueCreate(.cfRange, &range),
           let rect = bounds(element, kAXBoundsForRangeParameterizedAttribute, parameter: parameter)
        {
            return rect
        }

        var marker: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, "AXSelectedTextMarkerRange" as CFString, &marker) == .success,
              let marker else { return nil }

        // 网页可能仍保留上一次选择。只有标记范围的文字与本次取词相符，才用它定位。
        var value: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(
            element, "AXStringForTextMarkerRange" as CFString, marker, &value
        ) == .success, let value, CFGetTypeID(value) == CFStringGetTypeID() else { return nil }
        let whitespace = CharacterSet.whitespacesAndNewlines
        let selected = (value as! CFString) as String
        guard selected.trimmingCharacters(in: whitespace) == text.trimmingCharacters(in: whitespace)
        else { return nil }
        return bounds(element, "AXBoundsForTextMarkerRange", parameter: marker)
    }

    /// 浮窗的锚点：选区外框，读不到时退到不太高的输入框外框（`PanelRules.anchor`）。
    static func anchorBounds(_ element: AXUIElement, matching text: String) -> CGRect? {
        PanelRules.anchor(selection: selectionBounds(element, matching: text), field: frame(element))
    }

    private static func bounds(_ element: AXUIElement, _ attribute: String, parameter: CFTypeRef) -> CGRect? {
        var value: CFTypeRef?
        var rect = CGRect.zero
        guard AXUIElementCopyParameterizedAttributeValue(
            element, attribute as CFString, parameter, &value
        ) == .success, let value, CFGetTypeID(value) == AXValueGetTypeID(),
            AXValueGetValue(value as! AXValue, .cgRect, &rect),
            rect.origin.x.isFinite, rect.origin.y.isFinite,
            rect.width.isFinite, rect.height.isFinite, !rect.isEmpty else { return nil }
        return rect
    }

    /// 控件在屏幕上的外框（AX 坐标）。整框替换时拿它当锚点。
    static func frame(_ element: AXUIElement) -> CGRect? {
        var position = CGPoint.zero, size = CGSize.zero
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &value) == .success,
              let point = value, CFGetTypeID(point) == AXValueGetTypeID(),
              AXValueGetValue(point as! AXValue, .cgPoint, &position) else { return nil }
        value = nil
        guard AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &value) == .success,
              let extent = value, CFGetTypeID(extent) == AXValueGetTypeID(),
              AXValueGetValue(extent as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: position, size: size)
    }

    /// 当前聚焦的 UI 元素；问不到前台应用或焦点控件时，先请前台应用打开辅助功能再问。
    ///
    /// Electron / Chromium 系应用（Slack、VS Code、Discord…）默认不建无障碍树：系统级既问不到前台应用，也问不到
    /// 焦点控件，闪电替换只能拒绝。对 NSWorkspace 记录的前台应用设 `AXManualAccessibility`（Electron 认这个开关；
    /// 不认的应用直接返回错误，不多等），再在约 300 ms 内重问几次——它建树是异步的。
    /// 同步阻塞，工作线程上调。
    static func focusedElementWakingAccessibility() -> AXUIElement? {
        if FrontmostApp.liveToken() != nil, let element = focusedElement() { return element }
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier else { return focusedElement() }
        let application = AXUIElementCreateApplication(pid)
        guard AXUIElementSetAttributeValue(application, "AXManualAccessibility" as CFString, kCFBooleanTrue) == .success
        else { return focusedElement() }
        for _ in 0 ..< 8 {
            Thread.sleep(forTimeInterval: 0.04)
            if FrontmostApp.liveToken() != nil, let element = focusedElement() { return element }
        }
        return focusedElement()
    }

    static func selectedRange(_ element: AXUIElement) -> CFRange? {
        var value: CFTypeRef?
        var range = CFRange()
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXValueGetTypeID(),
              AXValueGetValue(value as! AXValue, .cfRange, &range)
        else { return nil }
        return range
    }

    /// nil = 问不出来（该 App 不支持这个属性），与「明确不可写」不同：Electron 一类常常问不出来却写得进去。
    static func isSettable(_ element: AXUIElement, _ name: CFString) -> Bool? {
        var settable: DarwinBoolean = false
        return AXUIElementIsAttributeSettable(element, name, &settable) == .success ? settable.boolValue : nil
    }

    /// 先验类型：多选场景下属性可能回数组或数字，当字符串解会出错而不是干脆失败。
    static func string(_ element: AXUIElement, _ name: CFString) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name, &value) == .success,
              let value, CFGetTypeID(value) == CFStringGetTypeID()
        else { return nil }
        return (value as! CFString) as String
    }

    /// 安全输入：聚焦的是密码框（角色或子角色），或有应用开启了安全键盘输入（`IsSecureEventInputEnabled`）。
    /// 取词、静默写回、浮窗替换与语音交付共用这一处判断：密码框里的内容不读、不发给供应商，也不往里写。
    /// 浏览器把密码框的 `AXValue` 暴露成掩码，整框翻译会把掩码发出去，再把译文写回覆盖密码。
    static func isSecureInput(_ element: AXUIElement?) -> Bool {
        if IsSecureEventInputEnabled() { return true }
        guard let element else { return false }
        return string(element, kAXRoleAttribute as CFString) == "AXSecureTextField"
            || string(element, kAXSubroleAttribute as CFString) == (kAXSecureTextFieldSubrole as String)
    }
}

/// 写回守卫眼里「此刻聚焦的文本目标」：权限、聚焦元素、属性的可写性与内容、写入。
/// 浮窗「替换原文」（`ReplaceSelection`）与静默翻译写回（`AXWriteBack`）共用；正式实现 `AXTextProbe`，
/// 测试换成假的（不碰真实 AX）。都在工作线程上调，不切主线程。
protocol FocusedTextProbing: Sendable {
    /// 有辅助功能权限。
    func trusted() -> Bool
    /// 现查聚焦元素；之后的读写都对着这一个，不再重新取焦点。
    func focusedElement() -> AXUIElement?
    /// nil = 问不出来（见 `AX.isSettable`）。
    func isSettable(_ element: AXUIElement, _ attribute: String) -> Bool?
    func string(_ element: AXUIElement, _ attribute: String) -> String?
    /// 密码框或安全输入（见 `AX.isSecureInput`）：是的话一律不写。
    func secureInput(_ element: AXUIElement?) -> Bool
    func selectedRange(_ element: AXUIElement) -> CFRange?
    /// 写入属性。返回是否成功。
    func write(_ text: String, to element: AXUIElement, _ attribute: String) -> Bool
}

extension FocusedTextProbing {
    func selectedRange(_ element: AXUIElement) -> CFRange? { nil }

    func targetToken(_ element: AXUIElement?, requiresRange: Bool = false) -> String? {
        guard let element, let identity = FrontmostApp.focusToken(element) else { return nil }
        if let range = selectedRange(element) { return "\(identity):\(range.location):\(range.length)" }
        return requiresRange ? nil : identity
    }

    /// 写入后读回确认。Chromium / Electron 的富文本框（Slack 等）对 AX 写入常回「成功」却不改内容，
    /// 只信返回值会误报「原文已替换」。整框写 `AXValue`：读回不再是原文才算；改选区：`AXValue` 读得到就要看到它变了，
    /// 读不到就看选区不再是原文。什么都读不出来时按写入结果算（与之前一致）。
    func writeConfirmed(_ text: String, to element: AXUIElement, _ attribute: String, original: String,
                        settle: TimeInterval = 0.05) -> Bool {
        let selection = attribute == kAXSelectedTextAttribute
        let valueBefore = selection ? string(element, kAXValueAttribute) : nil
        guard write(text, to: element, attribute) else { return false }
        if text == original { return true }
        // 有的应用异步应用改动：读不到变化时再等两拍
        for attempt in 0 ..< 3 {
            if attempt > 0 { Thread.sleep(forTimeInterval: settle) }
            if !selection {
                guard let after = string(element, kAXValueAttribute) else { return true }
                if after != original { return true }
            } else if let valueBefore, let after = string(element, kAXValueAttribute) {
                if after != valueBefore { return true }
            } else {
                guard let after = string(element, kAXSelectedTextAttribute) else { return true }
                if after != original { return true }
            }
        }
        return false
    }

    /// 重新取一次焦点：仍是 `token` 记下的那个控件（`requiresRange` 时连选区也相同）才算数。
    func focusStillMatches(_ token: String?, requiresRange: Bool = false) -> Bool {
        token != nil && token == targetToken(focusedElement(), requiresRange: requiresRange)
    }
}

/// 正式实现：线程安全的 AX C API。
struct AXTextProbe: FocusedTextProbing {
    func trusted() -> Bool { AXIsProcessTrusted() }
    func selectedRange(_ element: AXUIElement) -> CFRange? { AX.selectedRange(element) }
    func focusedElement() -> AXUIElement? { AX.focusedElement() }
    func isSettable(_ element: AXUIElement, _ attribute: String) -> Bool? {
        AX.isSettable(element, attribute as CFString)
    }

    func string(_ element: AXUIElement, _ attribute: String) -> String? { AX.string(element, attribute as CFString) }
    func secureInput(_ element: AXUIElement?) -> Bool { AX.isSecureInput(element) }
    func write(_ text: String, to element: AXUIElement, _ attribute: String) -> Bool {
        AXUIElementSetAttributeValue(element, attribute as CFString, text as CFString) == .success
    }
}
