import AVFoundation
import Foundation

/// 录音电平：音频线程每来一块采样写一次，语音胶囊每帧读最近几格画波形。
/// 同一时刻只有一路录音（`SystemVoiceRecorder` 开新会话前会拆掉旧的），所以全局一份。
final class VoiceLevel: @unchecked Sendable {
    static let shared = VoiceLevel()
    /// 波形保留的格数（胶囊里的竖条数）。
    static let capacity = 20

    private let lock = NSLock()
    private var history = [Float](repeating: 0, count: capacity)

    /// 一块采样切成四段各算一次电平：4096 帧在 48 kHz 下约 85 ms，切开后约 21 ms 一格，波形才跟得上说话。
    func push(_ buffer: AVAudioPCMBuffer) {
        guard let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return }
        let count = Int(buffer.frameLength)
        let slice = max(1, count / 4)
        var levels: [Float] = []
        var start = 0
        while start < count {
            let end = min(count, start + slice)
            var sum: Float = 0
            for index in start ..< end { sum += samples[index] * samples[index] }
            levels.append(Self.normalized(rms: (sum / Float(end - start)).squareRoot()))
            start = end
        }
        lock.withLock {
            history.append(contentsOf: levels)
            history.removeFirst(max(0, history.count - Self.capacity))
        }
    }

    /// 开新录音、录音结束时清零，下一次不会先画出上一句的尾巴。
    func reset() {
        lock.withLock { history = [Float](repeating: 0, count: Self.capacity) }
    }

    /// 静态预览用：直接给一组电平（截图里看得到波形的样子）。
    func show(_ levels: [Float]) {
        lock.withLock { history = Array((Array(repeating: 0, count: Self.capacity) + levels).suffix(Self.capacity)) }
    }

    /// 最近 `capacity` 格电平，旧的在前。
    func recent() -> [Float] { lock.withLock { history } }

    /// RMS 换成 0...1：按分贝取 -50 dB（安静房间）到 0 dB 线性映射，说话声大致落在中段。
    static func normalized(rms: Float) -> Float {
        guard rms > 0 else { return 0 }
        let decibels = 20 * log10(rms)
        return min(1, max(0, (decibels + 50) / 50))
    }
}
