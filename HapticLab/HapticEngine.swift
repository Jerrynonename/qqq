import Foundation
import CoreHaptics
import Combine

/// Core Haptics 引擎封装：生命周期管理、一次性/循环播放、强度曲线播放。
final class HapticEngine: ObservableObject {
    static let shared = HapticEngine()

    @Published var supportsHaptics = false
    @Published var isEngineRunning = false
    @Published var lastError: String?

    private var engine: CHHapticEngine?
    private var players: [CHHapticPatternPlayer] = []
    private var loopPlayer: CHHapticAdvancedPatternPlayer?

    private init() {
        supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        guard supportsHaptics else { return }
        do {
            let e = try CHHapticEngine()
            e.playsHapticsOnly = true
            e.stoppedHandler = { [weak self] _ in
                DispatchQueue.main.async {
                    self?.isEngineRunning = false
                    self?.players.removeAll()
                    self?.loopPlayer = nil
                }
            }
            e.resetHandler = { [weak self] in
                DispatchQueue.main.async {
                    self?.isEngineRunning = false
                    self?.start()
                }
            }
            engine = e
            start()
        } catch {
            lastError = "马达引擎创建失败：\(error.localizedDescription)"
        }
    }

    func start() {
        guard let engine = engine, !isEngineRunning else { return }
        do {
            try engine.start()
            isEngineRunning = true
            lastError = nil
        } catch {
            lastError = "马达引擎启动失败：\(error.localizedDescription)"
        }
    }

    func restart() {
        stopAll()
        isEngineRunning = false
        start()
    }

    func stopAll() {
        for p in players { try? p.stop(atTime: 0) }
        players.removeAll()
        if let lp = loopPlayer {
            try? lp.stop(atTime: 0)
            loopPlayer = nil
        }
    }

    /// 播放一组离散事件。loopEnd 为循环周期（秒），nil 时取最后一个事件结束时间。
    @discardableResult
    func play(events: [HapticEvent],
              loop: Bool = false,
              loopEnd: Double? = nil,
              intensityScale: Double = 1.0,
              sharpnessScale: Double = 1.0) -> Bool {
        guard supportsHaptics else {
            lastError = "当前设备不支持自定义马达振动"
            return false
        }
        guard !events.isEmpty else { return false }
        start()
        guard let engine = engine else { return false }
        stopAll()
        do {
            let chEvents: [CHHapticEvent] = events.map { ev in
                let params = [
                    CHHapticEventParameter(parameterID: .hapticIntensity,
                                           value: Float(Self.clamp(ev.intensity * intensityScale))),
                    CHHapticEventParameter(parameterID: .hapticSharpness,
                                           value: Float(Self.clamp(ev.sharpness * sharpnessScale)))
                ]
                if ev.type == .continuous {
                    return CHHapticEvent(eventType: .hapticContinuous,
                                         parameters: params,
                                         relativeTime: ev.time,
                                         duration: max(ev.duration, 0.02))
                }
                return CHHapticEvent(eventType: .hapticTransient,
                                     parameters: params,
                                     relativeTime: ev.time)
            }
            let pattern = try CHHapticPattern(events: chEvents, parameters: [])
            if loop {
                let p = try engine.makeAdvancedPlayer(with: pattern)
                p.loopEnabled = true
                let end = events.map { $0.time + $0.duration }.max() ?? 1.0
                p.loopEnd = max(loopEnd ?? end, 0.1)
                try p.start(atTime: 0)
                loopPlayer = p
            } else {
                let p = try engine.makePlayer(with: pattern)
                try p.start(atTime: 0)
                players.append(p)
            }
            return true
        } catch {
            lastError = "播放失败：\(error.localizedDescription)"
            return false
        }
    }

    /// 用强度曲线播放一段连续振动（触感画板）。points 为 (时间, 强度) 序列。
    @discardableResult
    func playCurve(duration: Double,
                   points: [(Double, Double)],
                   sharpness: Double,
                   loop: Bool) -> Bool {
        guard supportsHaptics else {
            lastError = "当前设备不支持自定义马达振动"
            return false
        }
        guard points.count >= 2, duration > 0 else { return false }
        start()
        guard let engine = engine else { return false }
        stopAll()
        do {
            let sorted = points.sorted { $0.0 < $1.0 }
            let controlPoints = sorted.map {
                CHHapticParameterCurve.ControlPoint(relativeTime: $0.0,
                                                    value: Float(Self.clamp($0.1)))
            }
            let curve = CHHapticParameterCurve(parameterID: .hapticIntensityControl,
                                               controlPoints: controlPoints,
                                               relativeTime: 0)
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness,
                                           value: Float(Self.clamp(sharpness)))
                ],
                relativeTime: 0,
                duration: duration)
            let pattern = try CHHapticPattern(events: [event], parameterCurves: [curve])
            if loop {
                let p = try engine.makeAdvancedPlayer(with: pattern)
                p.loopEnabled = true
                p.loopEnd = duration
                try p.start(atTime: 0)
                loopPlayer = p
            } else {
                let p = try engine.makePlayer(with: pattern)
                try p.start(atTime: 0)
                players.append(p)
            }
            return true
        } catch {
            lastError = "播放失败：\(error.localizedDescription)"
            return false
        }
    }

    /// 轻量按键反馈，不打断正在循环的播放。
    func tap(intensity: Double = 0.7, sharpness: Double = 0.6) {
        guard supportsHaptics, let engine = engine else { return }
        start()
        let ev = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity,
                                       value: Float(Self.clamp(intensity))),
                CHHapticEventParameter(parameterID: .hapticSharpness,
                                       value: Float(Self.clamp(sharpness)))
            ],
            relativeTime: 0)
        guard let pattern = try? CHHapticPattern(events: [ev], parameters: []),
              let p = try? engine.makePlayer(with: pattern) else { return }
        try? p.start(atTime: 0)
        players.append(p)
        if players.count > 12 { players.removeFirst(players.count - 12) }
    }

    private static func clamp(_ v: Double) -> Double { min(max(v, 0), 1) }
}