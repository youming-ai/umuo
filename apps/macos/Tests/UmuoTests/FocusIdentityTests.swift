import AppKit
import ApplicationServices
import Testing
@testable import Umuo

/// 跑一次会抛 `Refused` 的写回，返回拒绝理由的文案键；没拒绝为 nil。
private func refusalKey(_ body: () throws(AXWriteBack.Refused) -> Void) -> String? {
    do {
        try body()
        return nil
    } catch { return error.text.key }
}

// 身份表是进程级的，测试并行跑：每个测试用自己独有的 pid 造元素，互不干扰。
@Suite("写回目标身份")
struct FocusIdentityTests {
    @Test func 不同元素不能共用身份() {
        let first = AXUIElementCreateApplication(111_111)
        let second = AXUIElementCreateApplication(222_222)
        let token = FrontmostApp.focusToken(first)
        #expect(token != nil)
        #expect(FrontmostApp.focusToken(first) == token)
        #expect(FrontmostApp.focusToken(second) != token)
        #expect(FrontmostApp.focusToken(nil) == nil)
    }

    @Test func 中途查过别的元素_回到原来的输入框身份不变() {
        // 只记「上一个元素」时这里会换新令牌，写回被误拒
        let field = AXUIElementCreateApplication(333_333)
        let other = AXUIElementCreateApplication(444_444)
        let token = FrontmostApp.focusToken(field)
        _ = FrontmostApp.focusToken(other)
        #expect(FrontmostApp.focusToken(field) == token)
    }

    @Test func 最后核对没过_不按键也不动剪贴板_如实上报理由() {
        let board = FakePasteboard("原剪贴板")
        let before = board.changeCount
        let paster = ControlledPaste(pasteboard: board, paste: {
            Issue.record("目标改变后不应发送粘贴")
        }, restoreDelay: 0)
        let key = refusalKey { () throws(AXWriteBack.Refused) in
            try ReplaceSelection.pasteFallback("译文", owner: "1", paster: paster,
                                               frontmost: { "1" }, validate: { UserText("error.secureInput") })
        }
        #expect(key == "error.secureInput")
        #expect(board.string(forType: .string) == "原剪贴板")
        #expect(board.changeCount == before, "核对没过时剪贴板一次都不该写")
    }

    @Test func 最后核对_焦点换了元素() {
        let probe = FakeTextProbe() // 现在聚焦的是 pid 42 的元素
        let earlier = AXUIElementCreateApplication(555_555)
        #expect(ReplaceSelection.finalCheck(earlier, original: "原文", probe: probe)?.key == "error.selectionChanged")
    }

    @Test func 最后核对_进了密码框() {
        let probe = FakeTextProbe()
        probe.isSecure = true
        #expect(ReplaceSelection.finalCheck(probe.focusedElement()!, original: "原文", probe: probe)?.key
            == "error.secureInput")
    }

    @Test func 最后核对_选区变了() {
        let probe = FakeTextProbe()
        probe.strings["AXSelectedText"] = "别的段落"
        #expect(ReplaceSelection.finalCheck(probe.focusedElement()!, original: "原文", probe: probe)?.key
            == "error.selectionChanged")
    }

    @Test func 最后核对_选区读不出_算变了() {
        let probe = FakeTextProbe()
        #expect(ReplaceSelection.finalCheck(probe.focusedElement()!, original: "原文", probe: probe)?.key
            == "error.selectionChanged")
    }

    @Test func 最后核对_同一个元素且选区未变_放行() {
        let probe = FakeTextProbe()
        probe.strings["AXSelectedText"] = "原文"
        #expect(ReplaceSelection.finalCheck(probe.focusedElement()!, original: "原文", probe: probe) == nil)
    }
}
