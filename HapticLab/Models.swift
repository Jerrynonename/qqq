import Foundation

/// 振动事件类型：瞬态（短促一击）或连续（持续一段时间）。
enum HapticEventType: String, Codable {
    case transient
    case continuous
}

/// 单个振动事件。intensity / sharpness 取值 0...1。
struct HapticEvent: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var type: HapticEventType = .transient
    var time: Double = 0
    var duration: Double = 0
    var intensity: Double = 1.0
    var sharpness: Double = 0.5
}

/// 一段可保存、可导出的振动玩法。
struct HapticPattern: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var events: [HapticEvent]
    var loop: Bool = false
    /// 循环周期（秒）。0 表示按最后一个事件的结束时间自动计算。
    var loopLength: Double = 0
    var createdAt: Date = Date()

    var totalDuration: Double {
        events.map { $0.time + $0.duration }.max() ?? 0
    }
}

/// AHAP（Apple Haptic Audio Pattern）编解码，兼容系统标准格式。
enum AHAPCodec {
    static func encode(_ pattern: HapticPattern) -> Data? {
        var events: [[String: Any]] = []
        for ev in pattern.events {
            var dict: [String: Any] = [
                "Time": ev.time,
                "EventType": ev.type == .continuous ? "HapticContinuous" : "HapticTransient",
                "EventParameters": [
                    ["ParameterID": "HapticIntensity", "ParameterValue": ev.intensity],
                    ["ParameterID": "HapticSharpness", "ParameterValue": ev.sharpness]
                ]
            ]
            if ev.type == .continuous {
                dict["EventDuration"] = max(ev.duration, 0.02)
            }
            events.append(dict)
        }
        let root: [String: Any] = ["Version": 1.0, "Pattern": events]
        return try? JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])
    }

    static func decode(_ data: Data) -> [HapticEvent]? {
        guard let obj = try? JSONSerialization.jsonObject(with: data),
              let root = obj as? [String: Any],
              let arr = root["Pattern"] as? [[String: Any]] else { return nil }
        var result: [HapticEvent] = []
        for item in arr {
            guard let t = item["Time"] as? Double else { continue }
            let typeStr = item["EventType"] as? String ?? "HapticTransient"
            var ev = HapticEvent()
            ev.time = max(0, t)
            ev.type = typeStr == "HapticContinuous" ? .continuous : .transient
            if ev.type == .continuous {
                ev.duration = max(0.02, item["EventDuration"] as? Double ?? 0.1)
            }
            if let params = item["EventParameters"] as? [[String: Any]] {
                for p in params {
                    guard let pid = p["ParameterID"] as? String,
                          let val = p["ParameterValue"] as? Double else { continue }
                    if pid == "HapticIntensity" { ev.intensity = min(max(val, 0), 1) }
                    if pid == "HapticSharpness" { ev.sharpness = min(max(val, 0), 1) }
                }
            }
            result.append(ev)
        }
        return result.isEmpty ? nil : result.sorted { $0.time < $1.time }
    }
}

/// 保存文件用的时间戳。
func hapticTimeStamp() -> String {
    let f = DateFormatter()
    f.dateFormat = "MM-dd HH:mm"
    return f.string(from: Date())
}