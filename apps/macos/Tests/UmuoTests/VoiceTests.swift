import CoreGraphics
import CryptoKit
import Foundation
import os
import Testing
import UmuoCore
@testable import Umuo

// 语音输入（阶段 C）的宿主编排与模型下载。
// 录音器、转写器、浮层、取文件全部换成假实现：不碰真实麦克风、不加载模型、不访问网络。
// 会话规则本身（迟到结果、Esc 全链路取消、何时清理）在 Rust 的 voice_session 里测；这里验 Swift 是否照着执行。

/// 假录音器：开麦即成功，往临时文件写一段假音频；可以设成开麦失败或卡在权限框。
@MainActor
private final class FakeRecorder: VoiceRecording {
    var onFailure: ((UInt64, VoiceFault) -> Void)?
    var startFailure: VoiceFault?
    /// 设了就在 start 里等它（模拟停在系统权限框上）。
    var gate: CheckedContinuation<Void, Never>?
    var holdStart = false
    var durationMs: UInt64 = 1500
    private(set) var recording: UInt64?
    var waitingAtGate: Bool { gate != nil }
    private(set) var discarded: [UInt64] = []
    private var outputs: [UInt64: FileHandle] = [:]

    func start(session: UInt64, output: FileHandle) async throws {
        if holdStart { await withCheckedContinuation { gate = $0 } }
        if let startFailure { throw startFailure }
        let samples = [Float](repeating: 0.1, count: 1600)
        try samples.withUnsafeBufferPointer { try VoiceAudioFiles.append($0, to: output) }
        outputs[session] = output
        recording = session
    }

    func stop(session: UInt64) async throws -> UInt64 {
        guard recording == session else { throw VoiceFault(kind: .recording, detail: "没有进行中的录音") }
        try? outputs.removeValue(forKey: session)?.close()
        recording = nil
        return durationMs
    }

    func discard(session: UInt64) {
        discarded.append(session)
        try? outputs.removeValue(forKey: session)?.close()
        if recording == session { recording = nil }
    }

    func releaseGate() {
        gate?.resume()
        gate = nil
    }
}

/// 假转写器：按会话号返回预设文本；`hold` 时挂起，直到测试放行（模拟推理中）。
private final class FakeTranscriber: VoiceTranscribing, @unchecked Sendable {
    private let lock = NSLock()
    private var waiting: [UInt64: CheckedContinuation<String, Error>] = [:]
    private var _cancelled: [UInt64] = []
    private var _prepared = 0
    private var _audioSeen: [UInt64: Bool] = [:]
    var hold = false
    var result: Result<String, VoiceFault> = .success("今天下午三点开会")

    var cancelled: [UInt64] { lock.withLock { _cancelled } }
    var prepared: Int { lock.withLock { _prepared } }
    func audioSeen(_ session: UInt64) -> Bool? { lock.withLock { _audioSeen[session] } }
    func called(_ session: UInt64) -> Bool { audioSeen(session) != nil && (!hold || isWaiting(session)) }
    func isWaiting(_ session: UInt64) -> Bool { lock.withLock { waiting[session] != nil } }
    var pending: Int { lock.withLock { waiting.count } }

    var engineReady = true
    var isEngineReady: Bool { lock.withLock { engineReady } }

    func prepare() { lock.withLock { _prepared += 1 } }

    func transcribe(session: UInt64, audio: URL) async throws -> String {
        lock.withLock { _audioSeen[session] = FileManager.default.fileExists(atPath: audio.path) }
        if hold {
            return try await withCheckedThrowingContinuation { continuation in
                lock.withLock { waiting[session] = continuation }
            }
        }
        return try result.get()
    }

    func cancel(session: UInt64) { lock.withLock { _cancelled.append(session) } }

    /// 放行一个挂起的转写（迟到的结果）。
    func finish(_ session: UInt64, with text: String) {
        let continuation = lock.withLock { waiting.removeValue(forKey: session) }
        continuation?.resume(returning: text)
    }
}

/// 假后处理：返回预设结果；`hold` 时挂起，直到测试放行（模拟请求中）。
@MainActor
private final class FakePostProcessor: VoicePostProcessing {
    var hold = false
    var result: Result<VoicePostOutcome, VoiceFault> = .success(VoicePostOutcome(text: "今天下午三点开会。", truncated: false))
    private(set) var calls: [(session: UInt64, text: String)] = []
    private(set) var cancelled: [UInt64] = []
    private var waiting: [UInt64: CheckedContinuation<VoicePostOutcome, Error>] = [:]

    var pending: Int { waiting.count }

    func run(session: UInt64, text: String) async throws -> VoicePostOutcome {
        calls.append((session, text))
        if hold {
            return try await withCheckedThrowingContinuation { waiting[session] = $0 }
        }
        return try result.get()
    }

    func cancel(session: UInt64) { cancelled.append(session) }

    /// 放行一个挂起的请求（可能是迟到的结果）。
    func finish(_ session: UInt64, with outcome: VoicePostOutcome) {
        waiting.removeValue(forKey: session)?.resume(returning: outcome)
    }
}

/// 假交付：记下记目标与交付的会话；按设定返回成功或拒绝；`hold` 时挂起直到放行。
@MainActor
private final class FakeDeliverer: VoiceDelivering {
    var refusal: VoiceDeliveryRefusal?
    var hold = false
    private(set) var captured: [UInt64] = []
    private(set) var delivered: [(session: UInt64, text: String)] = []
    private(set) var cancelled: [UInt64] = []
    private var waiting: [UInt64: CheckedContinuation<VoiceDeliveryRefusal?, Never>] = [:]

    func capture(session: UInt64) { captured.append(session) }

    func deliver(session: UInt64, text: String) async -> VoiceDeliveryRefusal? {
        delivered.append((session, text))
        if hold { return await withCheckedContinuation { waiting[session] = $0 } }
        return refusal
    }

    func cancel(session: UInt64) { cancelled.append(session) }

    func finish(_ session: UInt64, _ refusal: VoiceDeliveryRefusal?) {
        waiting.removeValue(forKey: session)?.resume(returning: refusal)
    }
}

@MainActor
private final class FakePresenter: VoiceOverlayPresenting {
    var visible = false
    var shows = 0
    func show() {
        visible = true
        shows += 1
    }

    func hide() { visible = false }
}

/// 本地桩：按 Range 从内存里的字节回应；可以在某个位置断开、不认续传或回错误。
private final class StubFetcher: ModelFetching, @unchecked Sendable {
    private let lock = NSLock()
    let payload: Data
    var chunkSize = 7
    /// 第一次请求只发这么多就断开（模拟网络中断），之后正常。
    var dropAfter: Int?
    var ignoresRange = false
    var failWith: Error?
    private(set) var offsets: [Int64] = []

    init(payload: Data) { self.payload = payload }

    func fetch(_: URL, from offset: Int64) async throws -> ModelFetchResponse {
        let (drop, ignore, failure) = lock.withLock { () -> (Int?, Bool, Error?) in
            offsets.append(offset)
            defer { dropAfter = nil }
            return (dropAfter, ignoresRange, failWith)
        }
        if let failure { throw failure }
        let start = ignore ? 0 : Int(offset)
        let body = payload.subdata(in: start ..< payload.count)
        let size = chunkSize
        let chunks = AsyncThrowingStream<Data, Error> { continuation in
            var sent = 0
            while sent < body.count {
                if let drop, sent >= drop {
                    continuation.finish(throwing: URLError(.networkConnectionLost))
                    return
                }
                let end = min(sent + size, body.count)
                continuation.yield(body.subdata(in: sent ..< end))
                sent = end
            }
            continuation.finish()
        }
        return ModelFetchResponse(resumed: !ignore && offset > 0, chunks: chunks)
    }
}

private func scratch(_ name: String) -> URL {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("umuo-voice-tests-\(name)-\(UUID().uuidString)", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir
}

private func sha256(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}

private func makeSpec(in dir: URL, payload: Data, sha: String? = nil) -> VoiceModelStore.Spec {
    VoiceModelStore.Spec(url: URL(string: "https://example.invalid/model.gguf")!, sizeBytes: Int64(payload.count),
                         sha256: sha ?? sha256(payload), path: dir.appendingPathComponent("models/model.gguf"),
                         partialPath: dir.appendingPathComponent("models/model.gguf.partial"))
}

/// 等控制器里起的 Task 把事件喂回来。测试并行跑，固定让出几次不够稳，按条件等（最多 10 秒：CI runner 慢，2 秒曾不够）。
@MainActor
private func until(_ condition: @MainActor () -> Bool) async {
    for _ in 0 ..< 2000 {
        if condition() { return }
        try? await Task.sleep(for: .milliseconds(5))
    }
}

/// 只让出几次：用来确认「什么都不该发生」。
private func settle() async {
    for _ in 0 ..< 30 { await Task.yield() }
}

@MainActor
private struct Rig {
    let controller: VoiceController
    let recorder: FakeRecorder
    let transcriber: FakeTranscriber
    let presenter: FakePresenter
    let files: VoiceAudioFiles
    let models: VoiceModelStore

    init(modelReady: Bool = true, maxRecordingMs: UInt64 = 120_000) {
        let dir = scratch("rig")
        let payload = Data("fake-model".utf8)
        let spec = makeSpec(in: dir, payload: payload)
        if modelReady {
            try? FileManager.default.createDirectory(at: spec.path.deletingLastPathComponent(),
                                                     withIntermediateDirectories: true)
            FileManager.default.createFile(atPath: spec.path.path, contents: payload)
        }
        recorder = FakeRecorder()
        transcriber = FakeTranscriber()
        presenter = FakePresenter()
        files = VoiceAudioFiles(directory: dir.appendingPathComponent("audio"))
        models = VoiceModelStore(spec: spec, fetcher: StubFetcher(payload: payload))
        controller = VoiceController(recorder: recorder, transcriber: transcriber, models: models, files: files,
                                     maxRecordingMs: maxRecordingMs, copyText: { _ in nil })
        controller.presenter = presenter
    }

    var phase: VoicePhase { controller.overlay.phase }
    var session: UInt64 { controller.session.snapshot().session }

    /// 这一句还没走完。交付（`.delivering`）也算：交付在单独的 Task 里写回目标框，
    /// 漏掉它时 `until { !busy }` 会在交付前返回，交付相关的断言随调度时机偶发失败。
    var busy: Bool {
        switch phase {
        case .starting, .recording, .transcribing, .postProcessing, .delivering: true
        default: false
        }
    }

    var failure: VoiceErrorKind? {
        if case let .failed(failure, _) = phase { failure.kind } else { nil }
    }

    /// 按下 → 开麦 → 松开。转写器挂起时停在「已开始转写」，否则等到这一句结束。
    /// 后处理或交付被测试挂起时传 `toEnd: false`：这一句不会自己结束，由调用方按自己的条件等，
    /// 否则 `until { !busy }` 只能空等到超时。
    func speak(toEnd: Bool = true) async {
        controller.press()
        await until { phase == .recording }
        let session = session
        controller.release()
        await until { transcriber.called(session) || !busy }
        if toEnd, !transcriber.hold { await until { !busy } }
    }
}

@MainActor
struct VoiceControllerTests {
    @Test func 浮层提示只有一个语音键() {
        let overlay = Rig().controller.overlay
        overlay.setHotkeys([HotkeyCenter.voiceField: "Ctrl+Cmd+V"])
        #expect(overlay.hotkeyLabel == "⌃⌘V")
        overlay.setHotkeys([HotkeyCenter.voiceField: " "])
        #expect(overlay.hotkeyLabel == nil)
        overlay.setHotkeys([:])
        #expect(overlay.hotkeyLabel == "Fn")
    }

    @Test func 按住说话松开后转写并显示结果_音频随即删除() async {
        let rig = Rig()
        rig.controller.press()
        #expect(rig.presenter.visible)
        #expect(rig.transcriber.prepared >= 1, "开始录音就预热模型")
        await until { rig.phase == .recording }
        #expect(rig.recorder.recording == 1)
        #expect(rig.files.leftovers() == 1)
        rig.controller.release()
        await until { !rig.busy }
        #expect(rig.transcriber.audioSeen(1) == true, "转写时音频还在")
        #expect(rig.phase == .done(text: "今天下午三点开会", transcript: "今天下午三点开会", truncated: false))
        #expect(rig.files.leftovers() == 0, "转写完临时音频就删")
        #expect(rig.presenter.visible)
        // Esc 收起浮层
        rig.controller.cancel()
        #expect(rig.phase == .idle)
        #expect(!rig.presenter.visible)
    }

    @Test func 首次使用没有模型_只显示下载入口不开麦() async {
        let rig = Rig(modelReady: false)
        rig.controller.overlay.setHotkeys([:])
        rig.controller.press()
        await settle()
        #expect(rig.phase == .needsModel)
        #expect(rig.controller.overlay.hotkeyLabel == "Fn")
        #expect(rig.recorder.recording == nil)
        #expect(rig.presenter.visible)
        rig.controller.release()
        #expect(rig.phase == .needsModel)
        rig.controller.cancel()
        #expect(!rig.presenter.visible)
    }

    @Test func 录音中Esc_停麦并删除音频() async {
        let rig = Rig()
        rig.controller.press()
        await until { rig.phase == .recording }
        rig.controller.cancel()
        #expect(rig.phase == .cancelled)
        #expect(rig.recorder.recording == nil)
        #expect(rig.recorder.discarded == [1])
        #expect(rig.files.leftovers() == 0)
        #expect(!rig.presenter.visible)
        // 取消后的松开什么都不做
        rig.controller.release()
        await settle()
        #expect(rig.phase == .cancelled)
    }

    @Test func 按住期间快捷键被注销_取消录音什么都不交付() async {
        // 录快捷键或改快捷键设置会注销组合键，松开事件再也收不到：不取消就会录到上限再自动交付
        let rig = Rig()
        rig.controller.press()
        await until { rig.phase == .recording }
        rig.controller.cancelIfHolding()
        #expect(rig.phase == .cancelled)
        #expect(rig.recorder.recording == nil)
        #expect(rig.recorder.discarded == [1])
        await settle()
        #expect(rig.transcriber.audioSeen(1) == nil, "取消的录音不转写")
    }

    @Test func 已松开的会话不受快捷键注销影响() async {
        let rig = Rig()
        rig.transcriber.hold = true
        await rig.speak()
        #expect(rig.phase == .transcribing)
        rig.controller.cancelIfHolding()
        #expect(rig.phase == .transcribing)
        #expect(rig.transcriber.cancelled.isEmpty)
        rig.transcriber.finish(rig.session, with: "今天下午三点开会")
        await until { !rig.busy }
        #expect(rig.phase == .done(text: "今天下午三点开会", transcript: "今天下午三点开会", truncated: false))
    }

    @Test func 转写中Esc_中止引擎_迟到的结果不显示() async {
        let rig = Rig()
        rig.transcriber.hold = true
        await rig.speak()
        #expect(rig.phase == .transcribing)
        rig.controller.cancel()
        #expect(rig.transcriber.cancelled == [1])
        #expect(rig.files.leftovers() == 0)
        rig.transcriber.finish(1, with: "迟到的结果")
        await until { rig.transcriber.pending == 0 }
        await settle()
        #expect(rig.phase == .cancelled)
        #expect(!rig.presenter.visible)
    }

    @Test func 转写中再按下_开新会话_旧会话的结果不覆盖新会话() async {
        let rig = Rig()
        rig.transcriber.hold = true
        await rig.speak()
        rig.controller.press()
        await until { rig.recorder.recording == 2 }
        #expect(rig.transcriber.cancelled == [1])
        rig.transcriber.finish(1, with: "上一句")
        await until { rig.transcriber.pending == 0 }
        await settle()
        #expect(rig.phase == .recording, "旧会话的迟到结果不能把新会话改成完成")
        rig.controller.release()
        await until { rig.transcriber.called(2) }
        rig.transcriber.finish(2, with: "这一句")
        await until { !rig.busy }
        #expect(rig.phase == .done(text: "这一句", transcript: "这一句", truncated: false))
        #expect(rig.files.leftovers() == 0)
    }

    @Test func 迟到的开麦回调不重置当前录音时间() async {
        let rig = Rig()
        rig.controller.press()
        await until { rig.phase == .recording }
        rig.controller.cancel()
        rig.controller.press()
        await until { rig.phase == .recording && rig.session == 2 }
        let started = rig.controller.overlay.recordingSince
        rig.controller.feed(.recordingStarted(session: 1))
        #expect(started != nil)
        #expect(rig.controller.overlay.recordingSince == started)
    }

    @Test func 按住期间重复按下_不开新会话() async {
        let rig = Rig()
        rig.controller.press()
        await until { rig.phase == .recording }
        rig.controller.press()
        rig.controller.press()
        await settle()
        #expect(rig.session == 1)
        #expect(rig.recorder.recording == 1)
    }

    @Test func 停在权限框时松开_之后开麦也会被立即关掉() async {
        let rig = Rig()
        rig.recorder.holdStart = true
        rig.controller.press()
        await until { rig.recorder.waitingAtGate }
        rig.controller.release()
        #expect(rig.phase == .cancelled)
        rig.recorder.releaseGate()
        await until { rig.recorder.discarded.count >= 2 }
        #expect(rig.recorder.recording == nil, "迟到的开麦必须关掉")
        #expect(rig.files.leftovers() == 0)
    }

    @Test func 麦克风权限被拒_显示错误并清理() async {
        let rig = Rig()
        rig.recorder.startFailure = VoiceFault(kind: .micPermissionDenied, detail: "denied")
        rig.controller.press()
        await until { !rig.busy }
        #expect(rig.failure == .micPermissionDenied)
        if case let .failed(_, transcript) = rig.phase { #expect(transcript == nil) }
        #expect(rig.files.leftovers() == 0)
        #expect(rig.presenter.visible)
    }

    @Test func 录音中途设备断开_按失败处理() async {
        let rig = Rig()
        rig.controller.press()
        await until { rig.phase == .recording }
        rig.recorder.onFailure?(1, VoiceFault(kind: .noInputDevice, detail: "设备已断开"))
        #expect(rig.failure == .noInputDevice)
        #expect(rig.files.leftovers() == 0)
    }

    @Test func 按得太短_不转写() async {
        let rig = Rig()
        rig.recorder.durationMs = 120
        await rig.speak()
        #expect(rig.failure == .tooShort)
        #expect(!rig.transcriber.called(1), "太短的录音不送去转写")
        #expect(rig.files.leftovers() == 0)
    }

    @Test func 转写失败_报模型不可用并清理() async {
        let rig = Rig()
        rig.transcriber.result = .failure(VoiceFault(kind: .modelUnavailable, detail: "GGUF(4)"))
        await rig.speak()
        #expect(rig.failure == .modelUnavailable)
        #expect(rig.files.leftovers() == 0)
    }

    @Test func 录音到上限按松开处理() async {
        let rig = Rig(maxRecordingMs: 30)
        rig.controller.press()
        await until { rig.phase == .recording }
        await until { !rig.busy }
        #expect(rig.phase == .done(text: "今天下午三点开会", transcript: "今天下午三点开会", truncated: false))
    }

    @Test func 没接后处理时如实报失败并保留转写() async {
        let rig = Rig()
        await rig.speak()
        #expect(rig.phase == .done(text: "今天下午三点开会", transcript: "今天下午三点开会", truncated: false))
        // 打开后处理开关但没接实现：如实报失败、保留转写原文，不当作结果
        rig.controller.session.setPostProcess(enabled: true)
        await rig.speak()
        #expect(rig.failure == .postProcess)
        if case let .failed(_, transcript) = rig.phase { #expect(transcript == "今天下午三点开会") }
    }

    @Test func 接上后处理_转写后交给翻译() async {
        let rig = Rig()
        let post = FakePostProcessor()
        post.result = .success(VoicePostOutcome(text: "Meeting at 3 pm today.", truncated: false))
        rig.controller.postProcessor = post
        #expect(rig.controller.session.snapshot().phase == .idle)
        await rig.speak()
        await until { !rig.busy }
        #expect(post.calls.map(\.text) == ["今天下午三点开会"])
        #expect(rig.phase == .done(text: "Meeting at 3 pm today.", transcript: "今天下午三点开会", truncated: false))
    }

    @Test func 截断的结果标出来_可重试_重试沿用同一转写() async {
        let rig = Rig()
        let post = FakePostProcessor()
        post.result = .success(VoicePostOutcome(text: "Meeting at", truncated: true))
        rig.controller.postProcessor = post
        rig.controller.press()
        await until { rig.phase == .recording }
        rig.controller.release()
        await until { !rig.busy }
        #expect(rig.phase == .done(text: "Meeting at", transcript: "今天下午三点开会", truncated: true))
        #expect(rig.presenter.visible)
        post.result = .success(VoicePostOutcome(text: "Meeting at 3 pm today.", truncated: false))
        rig.controller.retry()
        await until { !rig.busy }
        #expect(post.calls.map(\.text) == ["今天下午三点开会", "今天下午三点开会"])
        #expect(post.calls.map(\.session) == [1, 1], "重试不开新会话")
        #expect(rig.phase == .done(text: "Meeting at 3 pm today.", transcript: "今天下午三点开会", truncated: false))
    }

    @Test func 后处理失败_保留转写和原因_可重试() async {
        let rig = Rig()
        let post = FakePostProcessor()
        post.result = .failure(VoiceFault(kind: .postProcess, detail: "请先配置 API Key"))
        rig.controller.postProcessor = post
        await rig.speak()
        await until { !rig.busy }
        #expect(rig.phase == .failed(failure: VoiceFailure(kind: .postProcess, detail: "请先配置 API Key"),
                                     transcript: "今天下午三点开会"))
        post.result = .success(VoicePostOutcome(text: "今天下午三点开会。", truncated: false))
        rig.controller.retry()
        await until { !rig.busy }
        #expect(rig.phase == .done(text: "今天下午三点开会。", transcript: "今天下午三点开会", truncated: false))
    }

    @Test func 后处理中Esc_取消请求_迟到的结果不显示() async {
        let rig = Rig()
        let post = FakePostProcessor()
        post.hold = true
        rig.controller.postProcessor = post
        await rig.speak(toEnd: false)
        await until { post.pending == 1 }
        #expect(rig.phase == .postProcessing(transcript: "今天下午三点开会"))
        rig.controller.cancel()
        #expect(post.cancelled == [1])
        #expect(rig.phase == .cancelled)
        post.finish(1, with: VoicePostOutcome(text: "迟到的结果", truncated: false))
        await settle()
        #expect(rig.phase == .cancelled)
        #expect(!rig.presenter.visible)
    }

    @Test func 引擎还没加载好时转写中显示正在准备() async {
        let rig = Rig()
        rig.transcriber.engineReady = false
        rig.transcriber.hold = true
        await rig.speak()
        #expect(rig.phase == .transcribing)
        #expect(rig.controller.overlay.preparingEngine)
        rig.transcriber.finish(1, with: "好")
        await until { !rig.busy }
        #expect(!rig.controller.overlay.preparingEngine)
        // 已加载时不提示
        rig.transcriber.engineReady = true
        rig.transcriber.hold = true
        await rig.speak()
        #expect(!rig.controller.overlay.preparingEngine)
    }

    @Test func 完整结果交付到录音开始时的目标_成功后收起浮层() async {
        let rig = Rig()
        let post = FakePostProcessor()
        let delivery = FakeDeliverer()
        rig.controller.postProcessor = post
        rig.controller.deliverer = delivery
        await rig.speak()
        await until { !rig.busy }
        #expect(delivery.captured == [1], "按下开麦时就记目标")
        #expect(delivery.delivered.map(\.text) == ["今天下午三点开会。"])
        #expect(rig.phase == .idle)
        #expect(!rig.presenter.visible, "交付成功即收起")
    }

    @Test func 交付被拒_保留结果与原因_不收起() async {
        let rig = Rig()
        let delivery = FakeDeliverer()
        delivery.refusal = .focusChanged
        rig.controller.postProcessor = FakePostProcessor()
        rig.controller.deliverer = delivery
        await rig.speak()
        await until { !rig.busy }
        #expect(rig.phase == .undelivered(text: "今天下午三点开会。", transcript: "今天下午三点开会", reason: .focusChanged))
        #expect(rig.presenter.visible)
    }

    @Test func 截断与失败的结果不交付() async {
        let rig = Rig()
        let post = FakePostProcessor()
        let delivery = FakeDeliverer()
        rig.controller.postProcessor = post
        rig.controller.deliverer = delivery
        post.result = .success(VoicePostOutcome(text: "今天下午", truncated: true))
        await rig.speak()
        await until { !rig.busy }
        #expect(rig.phase == .done(text: "今天下午", transcript: "今天下午三点开会", truncated: true))
        post.result = .failure(VoiceFault(kind: .postProcess, detail: "超时"))
        await rig.speak()
        await until { !rig.busy }
        #expect(rig.failure == .postProcess)
        #expect(delivery.delivered.isEmpty)
    }

    @Test func 取消或新会话之后迟到的结果不交付() async {
        let rig = Rig()
        let post = FakePostProcessor()
        post.hold = true
        let delivery = FakeDeliverer()
        rig.controller.postProcessor = post
        rig.controller.deliverer = delivery
        await rig.speak(toEnd: false)
        await until { post.pending == 1 }
        rig.controller.cancel()
        post.finish(1, with: VoicePostOutcome(text: "迟到的结果", truncated: false))
        await settle()
        #expect(delivery.delivered.isEmpty)

        // 交付中按 Esc：通知放弃，之后的「已交付」不改状态
        post.hold = false
        delivery.hold = true
        await rig.speak(toEnd: false)
        await until { delivery.delivered.count == 1 }
        rig.controller.cancel()
        #expect(delivery.cancelled == [2])
        delivery.finish(2, nil)
        await settle()
        #expect(rig.phase == .cancelled)
    }

    @Test func 下载完成后预热引擎() async {
        let rig = Rig(modelReady: false)
        let before = rig.transcriber.prepared
        rig.models.download()
        await rig.models.wait()
        #expect(rig.models.state == .ready)
        #expect(rig.transcriber.prepared == before + 1)
        rig.controller.press()
        await until { rig.phase == .recording }
        #expect(rig.phase == .recording)
    }
}

private actor ChecksumGate {
    private var continuation: CheckedContinuation<String, Never>?
    var waiting: Bool { continuation != nil }
    func checksum(_: URL) async -> String {
        await withCheckedContinuation { continuation = $0 }
    }
    func finish(_ digest: String) {
        continuation?.resume(returning: digest)
        continuation = nil
    }
}

@MainActor
struct VoiceModelStoreTests {
    let payload = Data((0 ..< 1000).map { UInt8($0 % 251) })

    @Test func 校验期间取消_保留完整断点且不安装或预热_之后可重试() async throws {
        let dir = scratch("cancel-verification")
        defer { try? FileManager.default.removeItem(at: dir) }
        let spec = makeSpec(in: dir, payload: payload)
        let fetcher = StubFetcher(payload: payload)
        let gate = ChecksumGate()
        let store = VoiceModelStore(spec: spec, fetcher: fetcher, checksum: { await gate.checksum($0) })
        var warmed = 0
        store.onReady = { warmed += 1 }
        store.download()
        for _ in 0 ..< 2000 {
            if await gate.waiting { break }
            await Task.yield()
        }
        try #require(await gate.waiting)
        #expect(store.state == .verifying)
        store.cancel()
        await gate.finish(spec.sha256)
        await store.wait()
        #expect(store.state == .missing)
        #expect(warmed == 0)
        #expect(!FileManager.default.fileExists(atPath: spec.path.path))
        #expect(FileManager.default.contents(atPath: spec.partialPath.path) == payload)

        store.download()
        for _ in 0 ..< 2000 {
            if await gate.waiting { break }
            await Task.yield()
        }
        try #require(await gate.waiting)
        await gate.finish(spec.sha256)
        await store.wait()
        #expect(store.state == .ready)
        #expect(warmed == 1)
        #expect(fetcher.offsets == [0], "完整断点只需重新校验")
    }

    @Test func 下载校验通过后才出现在最终路径() async {
        let dir = scratch("ok")
        let spec = makeSpec(in: dir, payload: payload)
        let store = VoiceModelStore(spec: spec, fetcher: StubFetcher(payload: payload))
        #expect(store.state == .missing)
        store.download()
        await store.wait()
        #expect(store.state == .ready)
        #expect(store.isReady)
        #expect(FileManager.default.contents(atPath: spec.path.path) == payload)
        #expect(!FileManager.default.fileExists(atPath: spec.partialPath.path))
        // 重新打开只看文件在不在、大小对不对
        #expect(VoiceModelStore(spec: spec, fetcher: StubFetcher(payload: payload)).state == .ready)
    }

    @Test func 中途断网_保留已下载部分_重试从断点续传() async {
        let dir = scratch("resume")
        let spec = makeSpec(in: dir, payload: payload)
        let fetcher = StubFetcher(payload: payload)
        fetcher.dropAfter = 420
        let store = VoiceModelStore(spec: spec, fetcher: fetcher)
        store.download()
        await store.wait()
        guard case .failed(.network) = store.state else {
            Issue.record("应当是网络失败：\(store.state)")
            return
        }
        let kept = VoiceModelStore.partialBytes(spec)
        #expect(kept >= 420 && kept < Int64(payload.count))
        store.download()
        await store.wait()
        #expect(store.state == .ready)
        #expect(fetcher.offsets == [0, kept], "重试带 Range 从已下载处继续")
        #expect(FileManager.default.contents(atPath: spec.path.path) == payload)
    }

    @Test func 服务器不认续传_从头重下() async {
        let dir = scratch("norange")
        let spec = makeSpec(in: dir, payload: payload)
        try? FileManager.default.createDirectory(at: spec.partialPath.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: spec.partialPath.path, contents: Data(repeating: 0xFF, count: 300))
        let fetcher = StubFetcher(payload: payload)
        fetcher.ignoresRange = true
        let store = VoiceModelStore(spec: spec, fetcher: fetcher)
        store.download()
        await store.wait()
        #expect(store.state == .ready)
        #expect(FileManager.default.contents(atPath: spec.path.path) == payload, "不能把旧的半截拼在前面")
    }

    @Test func 哈希不一致_删除文件并报校验失败() async {
        let dir = scratch("checksum")
        let spec = makeSpec(in: dir, payload: payload, sha: String(repeating: "0", count: 64))
        let store = VoiceModelStore(spec: spec, fetcher: StubFetcher(payload: payload))
        store.download()
        await store.wait()
        #expect(store.state == .failed(.checksum))
        #expect(!FileManager.default.fileExists(atPath: spec.partialPath.path))
        #expect(!FileManager.default.fileExists(atPath: spec.path.path))
        #expect(!store.isReady)
    }

    @Test func 比期望的大_立即失败并删除() async {
        let dir = scratch("toolarge")
        let bigger = payload + Data(repeating: 1, count: 50)
        let spec = makeSpec(in: dir, payload: payload)
        let store = VoiceModelStore(spec: spec, fetcher: StubFetcher(payload: bigger))
        store.download()
        await store.wait()
        #expect(store.state == .failed(.checksum))
        #expect(!FileManager.default.fileExists(atPath: spec.partialPath.path))
    }

    @Test func 服务器报错_可重试() async {
        let dir = scratch("error")
        let spec = makeSpec(in: dir, payload: payload)
        let fetcher = StubFetcher(payload: payload)
        fetcher.failWith = URLError(.badServerResponse)
        let store = VoiceModelStore(spec: spec, fetcher: fetcher)
        store.download()
        await store.wait()
        guard case .failed(.network) = store.state else {
            Issue.record("应当是网络失败：\(store.state)")
            return
        }
        fetcher.failWith = nil
        store.download()
        await store.wait()
        #expect(store.state == .ready)
    }

    @Test func 取消下载_回到未下载_保留断点() async {
        let dir = scratch("cancel")
        let spec = makeSpec(in: dir, payload: payload)
        let fetcher = StubFetcher(payload: payload)
        let store = VoiceModelStore(spec: spec, fetcher: fetcher)
        store.download()
        store.cancel()
        await store.wait()
        #expect(store.state == .missing)
        #expect(!store.isDownloading)
        store.download()
        await store.wait()
        #expect(store.state == .ready)
    }

    @Test func 模型在外面被删掉_按下时现查() {
        let dir = scratch("deleted")
        let spec = makeSpec(in: dir, payload: payload)
        try? FileManager.default.createDirectory(at: spec.path.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: spec.path.path, contents: payload)
        let store = VoiceModelStore(spec: spec, fetcher: StubFetcher(payload: payload))
        #expect(store.isReady)
        try? FileManager.default.removeItem(at: spec.path)
        #expect(!store.isReady)
        #expect(store.state == .missing)
    }

    @Test func 分块哈希与一次性哈希一致() throws {
        let dir = scratch("hash")
        let url = dir.appendingPathComponent("blob")
        let big = Data((0 ..< (5 << 20)).map { UInt8($0 & 0xFF) })
        try big.write(to: url)
        #expect(try VoiceModelStore.sha256(of: url) == sha256(big))
    }
}

struct VoiceRulesTests {
    @Test func 临时音频_写入读回与启动清扫() throws {
        let root = scratch("audio")
        let activeID = "\(ProcessInfo.processInfo.processIdentifier)-\(UUID().uuidString)"
        let files = VoiceAudioFiles(directory: root.appendingPathComponent(activeID))
        for session in [UInt64(1), 2, 3] {
            let handle = try files.create(session)
            let samples: [Float] = [0.5, -0.25]
            try samples.withUnsafeBufferPointer { try VoiceAudioFiles.append($0, to: handle) }
            try handle.close()
        }
        #expect(try VoiceAudioFiles.samples(at: files.url(for: 2)) == [0.5, -0.25])
        let mode = try FileManager.default.attributesOfItem(atPath: files.url(for: 1).path)[.posixPermissions] as? Int
        #expect(mode == 0o600, "录音只给自己读写")
        files.remove(1)
        files.remove(1)
        #expect(files.leftovers() == 2)
        let legacy = root.appendingPathComponent("session-1.f32")
        try Data().write(to: legacy)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 0)],
                                             ofItemAtPath: legacy.path)
        let liveHandle = try files.create(4)
        defer { try? liveHandle.close() }
        VoiceAudioFiles.sweepAbandoned(in: root)
        #expect(!FileManager.default.fileExists(atPath: legacy.path))
        try liveHandle.write(contentsOf: Data(repeating: 0, count: 4))
        #expect(try VoiceAudioFiles.samples(at: files.url(for: 4)) == [0])
        #expect(files.leftovers() == 3)
        #expect(VoiceAudioFiles.durationMs(samples: 16000) == 1000)
    }

    @Test func 取消可以早于转写开始() {
        let flag = AbortFlag()
        flag.cancel(3)
        #expect(!flag.begin(3), "先到的取消让转写直接放弃")
        flag.finish(3)
        #expect(flag.begin(4))
        #expect(!flag.shouldAbort)
        flag.cancel(4)
        #expect(flag.shouldAbort, "推理中收到取消")
        flag.finish(4)
        #expect(!flag.shouldAbort)
    }

    @Test func 默认语音手势与旧组合键均可显示() {
        #expect(HotkeyCenter.voiceLabel([:]) == "Fn")
        #expect(HotkeyCenter.voiceLabel([HotkeyCenter.voiceField: "Alt+Cmd+V"]) == "⌥⌘V")
        #expect(HotkeyConflict.check("Fn", others: []) == nil)
        #expect(HotkeyConflict.check("RightCmd", others: [(label: "划词", value: "Cmd Cmd")])?.kind == .duplicate)
        #expect(HotkeyConflict.check("RightCmd RightCmd", others: [(label: "语音", value: "RightCmd")])?.kind == .duplicate)
    }

    @Test func 语音键_读设置_连按不注册_非法值回落() {
        let values = HotkeyCenter.values(settingsJson: #"{"voiceHotkey":"Ctrl+Alt+Space","voiceTranslateHotkey":"Ctrl Ctrl","theme":"dark"}"#)
        #expect(values[HotkeyCenter.voiceField] == "Ctrl+Alt+Space")
        #expect(values["voiceTranslateHotkey"] == nil)
        #expect(values["theme"] == nil)
        #expect(HotkeyCenter.voiceLabel(values) == "⌃⌥Space")
        #expect(HotkeyCenter.voiceLabel([HotkeyCenter.voiceField: "Ctrl Ctrl"]) == nil)
        #expect(HotkeyCenter.voiceLabel([HotkeyCenter.voiceField: "Ctrl+Foo"]) == "Fn")
        #expect(HotkeyCenter.voiceLabel([HotkeyCenter.voiceField: " F5 "]) == "F5")
    }

    @Test func 语音键清空后旧设置不会恢复语音入口() {
        for blank in ["", "  ", "\t"] {
            #expect(HotkeyCenter.voiceLabel([HotkeyCenter.voiceField: blank]) == nil)
        }
        let values = HotkeyCenter.values(settingsJson: #"{"voiceHotkey":"","voiceTranslateHotkey":"Ctrl+Alt+T"}"#)
        #expect(HotkeyCenter.voiceLabel(values) == nil)
    }

    /// 与 Trancy Air 一致：按住右 ⌘ 说话、松开结束；按着它又按了别的键（⌘C 这类组合键）就取消，不会误录。
    @Test func 按住右Command说话_松开结束_组合键取消() {
        var detector = VoiceModifier.Detector()
        let down = VoiceModifier.Input.flagsChanged(code: 0x36, flags: 0x0010_0010)
        let up = VoiceModifier.Input.flagsChanged(code: 0x36, flags: 0)
        #expect(detector.feed(down)?.1 == .hold)
        #expect(detector.feed(up)?.1 == .release)
        #expect(detector.feed(down)?.1 == .hold)
        #expect(detector.feed(.other)?.1 == .cancel)
        #expect(detector.feed(up) == nil)
        // 右 ⌘ 与左 ⌘ 一起按：不是单独的右 ⌘，不起手势
        #expect(detector.feed(.flagsChanged(code: 0x36, flags: 0x0010_0018)) == nil)
        #expect(detector.feed(up) == nil)
    }

    @Test func Fn松开结束_组合键或监听中断取消() {
        var detector = VoiceModifier.Detector()
        let down = VoiceModifier.Input.flagsChanged(code: 0x3F, flags: 0x0080_0000)
        let up = VoiceModifier.Input.flagsChanged(code: 0x3F, flags: 0)
        #expect(detector.feed(down)?.1 == .hold)
        #expect(detector.feed(up)?.1 == .release)
        for interruption in [VoiceModifier.Input.other, .reset] {
            #expect(detector.feed(down)?.1 == .hold)
            #expect(detector.feed(interruption)?.1 == .cancel)
            #expect(detector.feed(up) == nil)
        }
    }

    @Test func 后处理结果换型_失败带说明() throws {
        let output = VoicePostOutput(text: "Hi", transcript: "你好", sourceLang: "zh-CN",
                                     outputLang: "en", provider: "OpenAI", providerId: "openai", model: "m",
                                     firstTokenMs: nil, totalMs: 1, truncated: true)
        let t = Translate(locale: .en)
        #expect(try EngineVoicePostProcessor.outcome(.done(output: output), t: t)
            == VoicePostOutcome(text: "Hi", truncated: true))
        let failure = VoicePostFailure(kind: .failed, message: "网络不可用",
                                       details: .init(kind: "network", params: ["detail": "DNS"]),
                                       transcript: "你好", retryable: true, cancelled: false)
        #expect(throws: VoiceFault(kind: .postProcess, detail: "Network connection failed: DNS")) {
            try EngineVoicePostProcessor.outcome(.failed(failure: failure), t: t)
        }
        let untranslated = VoicePostFailure(kind: .untranslated, message: "", details: nil, transcript: "你好",
                                            retryable: true, cancelled: false)
        #expect(throws: VoiceFault(kind: .postProcess, detail: "The model returned the original text without translating it.")) {
            try EngineVoicePostProcessor.outcome(.failed(failure: untranslated), t: t)
        }
    }

    @Test @MainActor func 后处理在登记句柄之前被取消_不再发请求() async {
        // 状态机发 cancelPostProcess 时，run 可能还排在 Task 里没开始：那时没有句柄可取消。
        // 取消要先记下，run 一开始就认出来，不去调 Engine.startVoice（否则请求照发、照计费）。
        var asked = 0
        let processor = EngineVoicePostProcessor(engine: {
            asked += 1
            return nil
        }, unavailable: { "内核还没有启动" }, locale: { .source })
        processor.cancel(session: 3)
        await #expect(throws: VoiceFault.self) {
            _ = try await processor.run(session: 3, text: "你好")
        }
        #expect(asked == 0, "已取消的会话不该再去拿 Engine 发请求")
        // 别的会话不受影响
        await #expect(throws: VoiceFault(kind: .postProcess, detail: "内核还没有启动")) {
            _ = try await processor.run(session: 4, text: "你好")
        }
        #expect(asked == 1)
    }

    @Test @MainActor func 后处理在后台调Engine的startVoice_不占主线程() async throws {
        // ARCHITECTURE §2.3：Engine 的同步方法一律放进 Task.detached（与浮窗的 translate 同一约定）
        let engine = ThreadRecordingEngine()
        let processor = EngineVoicePostProcessor(engine: { engine }, unavailable: { "" }, locale: { .source })
        let outcome = try await processor.run(session: 1, text: "你好")
        #expect(outcome == VoicePostOutcome(text: "Hi", truncated: false))
        #expect(engine.calledOnMain.withLock { $0 } == [false])
    }

    @Test @MainActor func 后台登记句柄前后到达的取消都会落到句柄上() async {
        // startVoice 在后台调：取消可能先于句柄登记到达，登记时要补上 cancel()，否则请求一直挂着
        let engine = CancelOnlyEngine()
        let processor = EngineVoicePostProcessor(engine: { engine }, unavailable: { "" }, locale: { .source })
        let run = Task { try await processor.run(session: 7, text: "你好") }
        while engine.started.withLock({ $0 }) == false { await Task.yield() }
        processor.cancel(session: 7)
        await #expect(throws: VoiceFault.self) { _ = try await run.value }
    }

    @Test(.serialized, arguments: [true, false]) @MainActor
    func 新会话开始前后取消旧会话_迟到的旧句柄仍被取消(cancelBeforeNext: Bool) async throws {
        let engine = DelayedHandleEngine()
        let processor = EngineVoicePostProcessor(engine: { engine }, unavailable: { "" }, locale: { .source })
        let first = Task { try await processor.run(session: 7, text: "旧转写") }
        await until { engine.pending.withLock { $0 != nil } }
        if cancelBeforeNext { processor.cancel(session: 7) }
        // 旧句柄卡在后台时，新会话已经完成；旧取消记录仍须留到句柄登记。
        _ = try await processor.run(session: 8, text: "新转写")
        if !cancelBeforeNext { processor.cancel(session: 7) }
        engine.release.signal()
        await until { engine.pending.withLock { $0?.wasCancelled.withLock { $0 } == true } }
        #expect(engine.pending.withLock { $0?.wasCancelled.withLock { $0 } == true })
        // 修复前也要结束旧 continuation，避免失败测试留下悬挂任务；sink 会防重复回调。
        engine.pending.withLock { $0 }?.cancel()
        await #expect(throws: VoiceFault.self) { _ = try await first.value }
    }

    @Test func 每种错误与下载失败都有各界面语言文案() {
        let catalog = StringCatalog.main
        let kinds: [VoiceErrorKind] = [.micPermissionDenied, .noInputDevice, .recording, .tooShort, .noSpeech,
                                       .modelUnavailable, .transcription, .postProcess]
        for kind in kinds {
            #expect(catalog.entries[VoiceOverlayView.messageKey(kind)]?.values.count == AppLocale.allCases.count, "\(kind)")
        }
        #expect(catalog.entries["voice.micUsage"]?.values.count == AppLocale.allCases.count)
        for key in ["voice.retry", "voice.truncated", "voice.preparingEngine", "voice.translating", "voice.escCancelHint",
                    "prefs.voice.translate", "prefs.voice.translateHint", "prefs.hotkey.comboOnly", "history.sceneVoice"] {
            #expect(catalog.entries[key]?.values.count == AppLocale.allCases.count, "\(key)")
        }
        #expect(VoiceOverlayView.elapsed(from: Date(timeIntervalSince1970: 0), to: Date(timeIntervalSince1970: 75))
            == "1:15")
    }
}

/// 只记 `startVoice` 在哪个线程上被调用的假 Engine：当场回一个成功结果，不碰 Rust。
private final class ThreadRecordingEngine: Engine, @unchecked Sendable {
    let calledOnMain = OSAllocatedUnfairLock<[Bool]>(initialState: [])

    init() { super.init(noHandle: NoHandle()) }

    required init(unsafeFromHandle handle: UInt64) { fatalError("测试用的假 Engine 不从句柄构造") }

    override func startVoice(session: UInt64, request: VoicePostRequest, sink: VoiceSink) -> RequestHandle {
        calledOnMain.withLock { $0.append(Thread.isMainThread) }
        let output = VoicePostOutput(text: "Hi", transcript: request.transcript, sourceLang: "zh-CN",
                                     outputLang: "en", provider: "OpenAI", providerId: "openai", model: "m",
                                     firstTokenMs: nil, totalMs: 1, truncated: false)
        sink.onResult(session: session, result: .done(output: output))
        return NoopHandle(noHandle: RequestHandle.NoHandle())
    }
}

/// 不主动回结果的假 Engine：句柄被 `cancel()` 时才回一个「已取消」的失败。
private final class CancelOnlyEngine: Engine, @unchecked Sendable {
    let started = OSAllocatedUnfairLock(initialState: false)

    init() { super.init(noHandle: NoHandle()) }

    required init(unsafeFromHandle handle: UInt64) { fatalError("测试用的假 Engine 不从句柄构造") }

    override func startVoice(session: UInt64, request: VoicePostRequest, sink: VoiceSink) -> RequestHandle {
        started.withLock { $0 = true }
        return CancellingHandle(session: session, transcript: request.transcript, sink: sink)
    }
}

/// 暂停旧会话的句柄返回，让新会话与取消都确定发生在登记之前。
private final class DelayedHandleEngine: Engine, @unchecked Sendable {
    let pending = OSAllocatedUnfairLock<CancellingHandle?>(initialState: nil)
    let release = DispatchSemaphore(value: 0)

    init() { super.init(noHandle: NoHandle()) }

    required init(unsafeFromHandle handle: UInt64) { fatalError("测试用的假 Engine 不从句柄构造") }

    override func startVoice(session: UInt64, request: VoicePostRequest, sink: VoiceSink) -> RequestHandle {
        guard session == 7 else {
            return ThreadRecordingEngine().startVoice(session: session, request: request, sink: sink)
        }
        let handle = CancellingHandle(session: session, transcript: request.transcript, sink: sink)
        pending.withLock { $0 = handle }
        // 参数用例串行运行，只占一个后台线程；异常时也不无限占用 CI 的线程池。
        #expect(release.wait(timeout: .now() + 10) == .success)
        return handle
    }
}

private final class CancellingHandle: RequestHandle, @unchecked Sendable {
    let wasCancelled = OSAllocatedUnfairLock(initialState: false)
    private let session: UInt64
    private let transcript: String
    private let sink: VoiceSink

    init(session: UInt64, transcript: String, sink: VoiceSink) {
        self.session = session
        self.transcript = transcript
        self.sink = sink
        super.init(noHandle: NoHandle())
    }

    required init(unsafeFromHandle handle: UInt64) { fatalError("测试用的假句柄不从句柄构造") }

    override func cancel() {
        wasCancelled.withLock { $0 = true }
        let failure = VoicePostFailure(kind: .failed, message: "", details: nil, transcript: transcript, retryable: false,
                                       cancelled: true)
        sink.onResult(session: session, result: .failed(failure: failure))
    }
}

/// 不碰 Rust 的请求句柄：`cancel()` 什么都不做。
private final class NoopHandle: RequestHandle, @unchecked Sendable {
    override func cancel() {}
}

/// 停在系统麦克风授权框上的「授权」：测试决定什么时候、以什么结果放行。
@MainActor
private final class AuthorizationGate {
    private var waiting: [CheckedContinuation<Bool, Never>] = []
    var pending: Int { waiting.count }

    func ask() async -> Bool { await withCheckedContinuation { waiting.append($0) } }

    func answer(_ granted: Bool) { waiting.removeFirst().resume(returning: granted) }
}

// 真正的录音器：只测授权回来之后的会话核对。授权一律答「拒绝」，走不到 AVAudioEngine，不碰真实麦克风。
@MainActor
struct SystemVoiceRecorderTests {
    private func output() throws -> FileHandle {
        let url = scratch("recorder").appendingPathComponent("a.f32")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: url.path, contents: nil)
        return try FileHandle(forWritingTo: url)
    }

    @Test func 授权框期间会话被丢弃_回来后什么都不做() async throws {
        let gate = AuthorizationGate()
        let recorder = SystemVoiceRecorder(authorize: { await gate.ask() })
        let handle = try output()
        let started = Task { try await recorder.start(session: 1, output: handle) }
        await until { gate.pending == 1 }
        recorder.discard(session: 1)
        gate.answer(false)
        // 过期的会话直接返回：既不报「没有麦克风权限」，也不去动（可能已属于新会话的）音频引擎
        await #expect(throws: Never.self) { try await started.value }
    }

    @Test func 授权框期间新会话开始_旧会话回来后不拆新会话() async throws {
        let gate = AuthorizationGate()
        let recorder = SystemVoiceRecorder(authorize: { await gate.ask() })
        let first = Task { try await recorder.start(session: 1, output: try output()) }
        await until { gate.pending == 1 }
        let second = Task { try await recorder.start(session: 2, output: try output()) }
        await until { gate.pending == 2 }
        gate.answer(false)
        await #expect(throws: Never.self) { try await first.value }
        gate.answer(false)
        await #expect(throws: VoiceFault.self, "当前会话照常报缺权限") { try await second.value }
    }

    @Test func 麦克风设置_没读到或没选时跟随系统() {
        #expect(AppModel.voiceInputDevice(settingsJson: nil) == "")
        #expect(AppModel.voiceInputDevice(settingsJson: #"{"theme":"dark"}"#) == "")
        #expect(AppModel.voiceInputDevice(settingsJson: #"{"voiceInputDevice":"BuiltInMicrophoneDevice"}"#)
            == "BuiltInMicrophoneDevice")
    }

    @Test func 复制失败记录错误提示_成功或关闭后清除() async {
        let dir = scratch("copy-error")
        let payload = Data("fake-model".utf8)
        let spec = makeSpec(in: dir, payload: payload)
        try? FileManager.default.createDirectory(at: spec.path.deletingLastPathComponent(), withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: spec.path.path, contents: payload)
        let recorder = FakeRecorder()
        let transcriber = FakeTranscriber()
        let presenter = FakePresenter()
        let files = VoiceAudioFiles(directory: dir.appendingPathComponent("audio"))
        let models = VoiceModelStore(spec: spec, fetcher: StubFetcher(payload: payload))
        var copyFailure: String? = "剪贴板不可用"
        let controller = VoiceController(recorder: recorder, transcriber: transcriber, models: models, files: files,
                                         maxRecordingMs: 120_000, copyText: { _ in copyFailure })
        controller.presenter = presenter

        controller.press()
        await until { controller.overlay.phase == .recording }
        controller.release()
        await until {
            if case .done = controller.overlay.phase { true } else { false }
        }

        controller.overlay.onCopy?("今天下午三点开会")
        await until { controller.overlay.copyError == "剪贴板不可用" }
        #expect(!controller.overlay.copied)

        copyFailure = nil
        controller.overlay.onCopy?("今天下午三点开会")
        await until { controller.overlay.copied }
        #expect(controller.overlay.copyError == nil)

        copyFailure = "再次失败"
        controller.overlay.onCopy?("今天下午三点开会")
        await until { controller.overlay.copyError == "再次失败" }
        controller.cancel()
        #expect(controller.overlay.copyError == nil)
    }

    @Test func 语音浮层高度按屏幕封顶且展开保持在屏幕内() {
        let visible = CGRect(x: 0, y: 40, width: 1280, height: 720)
        // 超高卡片按 min(visible.height - bottomInset - 24, visible.height * 0.7) 封顶
        let tall = VoicePanelController.fittedFrame(
            current: CGRect(x: 460, y: 136, width: 360, height: 120),
            width: VoicePanelController.width,
            contentHeight: 900,
            visible: visible,
            capsule: false,
            reposition: true
        )
        #expect(tall.height == min(visible.height - VoicePanelController.bottomInset - 24, visible.height * 0.7))
        #expect(tall.maxY <= visible.maxY && tall.minY >= visible.minY)

        // 胶囊靠右边界展开为卡片（reposition == false）时，水平位置夹在屏幕内
        let rightEdge = VoicePanelController.fittedFrame(
            current: CGRect(x: 1100, y: 136, width: VoicePanelController.capsuleSize.width,
                            height: VoicePanelController.capsuleSize.height),
            width: VoicePanelController.width,
            contentHeight: 240,
            visible: visible,
            capsule: false,
            reposition: false
        )
        #expect(rightEdge.maxX == visible.maxX)
        #expect(rightEdge.minX >= visible.minX)

        // 胶囊靠左边界展开为卡片时同样夹在左边界内
        let leftEdge = VoicePanelController.fittedFrame(
            current: CGRect(x: 10, y: 136, width: VoicePanelController.capsuleSize.width,
                            height: VoicePanelController.capsuleSize.height),
            width: VoicePanelController.width,
            contentHeight: 240,
            visible: visible,
            capsule: false,
            reposition: false
        )
        #expect(leftEdge.minX == visible.minX)
    }

    @Test func 语音浮层恢复回调可分别触发辅助功能与模型设置() {
        let overlay = Rig().controller.overlay
        var accessibilityOpened = 0
        var modelSettingsOpened = 0
        overlay.onOpenAccessibilitySettings = { accessibilityOpened += 1 }
        overlay.onOpenModelSettings = { modelSettingsOpened += 1 }
        overlay.onOpenAccessibilitySettings?()
        overlay.onOpenModelSettings?()
        #expect(accessibilityOpened == 1 && modelSettingsOpened == 1)
    }

    @Test func 波形Canvas计算居中竖条_减少动态效果时忽略实时跳动保持静止对称() {
        let size = CGSize(width: 90, height: 18)
        let quiet = [Float](repeating: 0, count: VoiceLevel.capacity)
        let loud = [Float](repeating: 1.5, count: VoiceLevel.capacity)

        let liveQuiet = VoiceWaveform.bars(levels: quiet, reduceMotion: false, in: size)
        let liveLoud = VoiceWaveform.bars(levels: loud, reduceMotion: false, in: size)
        #expect(liveQuiet.count == VoiceLevel.capacity)
        #expect(liveLoud.count == VoiceLevel.capacity)
        #expect(liveQuiet.allSatisfy { abs($0.rect.height - VoiceWaveform.minBarHeight) < 0.001 })
        #expect(liveLoud.allSatisfy { abs($0.rect.height - VoiceWaveform.maxBarHeight) < 0.001 })
        #expect(liveLoud.allSatisfy { abs($0.rect.midY - size.height / 2) < 0.001 })
        #expect(liveLoud[0].opacity < liveLoud[3].opacity, "两端保持渐隐")

        // 减少动态效果下，不同实时电平渲染结果完全一致（静止不跳动），且左右对称
        let reducedA = VoiceWaveform.bars(levels: quiet, reduceMotion: true, in: size)
        let reducedB = VoiceWaveform.bars(levels: loud, reduceMotion: true, in: size)
        #expect(reducedA == reducedB)
        #expect(reducedA.count == VoiceLevel.capacity)
        #expect(abs(reducedA[0].rect.height - reducedA[VoiceLevel.capacity - 1].rect.height) < 0.001)
        #expect(reducedA[VoiceLevel.capacity / 2].rect.height > reducedA[0].rect.height)
    }
}

@Suite("语音输入：许可证门控")
@MainActor
struct VoiceLicenseTests {
    private let block = LicenseBlock(message: "到期", purchase: {}, enterKey: {})

    @Test func 到期时按下不开麦_浮层说明原因_松开后不收走_Esc收起() async {
        let rig = Rig()
        rig.controller.licenseBlock = { block }
        rig.controller.press()
        rig.controller.release()
        await settle()
        #expect(rig.recorder.recording == nil)
        #expect(rig.phase == .idle)
        #expect(rig.controller.overlay.licenseBlock?.message == "到期")
        #expect(rig.presenter.visible)
        rig.controller.cancel()
        #expect(rig.controller.overlay.licenseBlock == nil)
        #expect(!rig.presenter.visible)
    }

    @Test func 录音途中到期_这一句照常完成() async {
        let rig = Rig()
        rig.controller.press()
        await until { rig.phase == .recording }
        rig.controller.licenseBlock = { block }
        rig.controller.press()
        #expect(rig.controller.overlay.licenseBlock == nil)
        rig.controller.release()
        await until { !rig.busy }
        #expect(rig.phase == .done(text: "今天下午三点开会", transcript: "今天下午三点开会", truncated: false))
    }

    @Test func 到期时浮层里的重试被拦下_已有结果留着() async {
        let rig = Rig()
        let post = FakePostProcessor()
        post.result = .failure(VoiceFault(kind: .postProcess, detail: "x"))
        rig.controller.postProcessor = post
        await rig.speak()
        let before = rig.phase
        rig.controller.licenseBlock = { block }
        rig.controller.retry()
        #expect(post.calls.count == 1)
        #expect(rig.phase == before)
        #expect(rig.controller.overlay.licenseBlock != nil)
    }
}
