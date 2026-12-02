import CoreGraphics
import Foundation

/// macOS 语音手势。配置继续存字符串，已保存的普通组合键仍由 Carbon 处理。
enum VoiceModifier: String, CaseIterable, Sendable {
    case function = "Fn"
    case rightCommand = "RightCmd"

    init?(value: String) {
        let token = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let match = Self.allCases.first(where: { $0.rawValue.caseInsensitiveCompare(token) == .orderedSame })
        else { return nil }
        self = match
    }

    var keyCode: UInt16 {
        switch self {
        case .function: 0x3F
        case .rightCommand: 0x36
        }
    }

    var downMask: UInt64 {
        switch self {
        case .function: CGEventFlags.maskSecondaryFn.rawValue
        case .rightCommand: 0x0000_0010 // NX_DEVICERCMDKEYMASK
        }
    }

    /// 用设备位区分左右键，另认不带设备位的通用 Ctrl / Option / Shift。
    static func isAlone(_ key: Self, flags: UInt64) -> Bool {
        let otherDevices = ModifierTap.modifierKeys.reduce(UInt64(0)) { mask, modifier in
            modifier.keycode == key.keyCode ? mask : mask | modifier.bit
        }
        let generic: CGEventFlags = [.maskControl, .maskAlternate, .maskShift]
        let otherModifier = key == .rightCommand ? CGEventFlags.maskSecondaryFn : .maskCommand
        return flags & (otherDevices | generic.rawValue | otherModifier.rawValue) == 0
    }

    enum Input: Sendable {
        case flagsChanged(code: UInt16, flags: UInt64)
        case other
        case reset
    }

    enum Action: Equatable, Sendable {
        case hold
        case release
        case cancel
        case toggle
    }

    /// 只把单独使用的修饰键识别成语音手势；遇到组合键就放弃本次手势。
    struct Detector {
        private var candidate: VoiceModifier?

        mutating func feed(_ event: Input) -> (VoiceModifier, Action)? {
            switch event {
            case let .flagsChanged(code, flags):
                if let key = candidate {
                    candidate = nil
                    if code == key.keyCode, flags & key.downMask == 0, VoiceModifier.isAlone(key, flags: flags) {
                        return (key, key == .function ? .release : .toggle)
                    }
                    return key == .function ? (key, .cancel) : nil
                }
                guard let key = VoiceModifier.allCases.first(where: { $0.keyCode == code }),
                      flags & key.downMask != 0, VoiceModifier.isAlone(key, flags: flags)
                else { return nil }
                candidate = key
                return key == .function ? (key, .hold) : nil
            case .other, .reset:
                defer { candidate = nil }
                return candidate == .function ? (.function, .cancel) : nil
            }
        }
    }
}
