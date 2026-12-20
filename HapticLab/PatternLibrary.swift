import Foundation

/// 内置玩法预设。
enum PatternLibrary {
    struct Preset: Identifiable {
        let id = UUID()
        let name: String
        let icon: String
        let desc: String
        let events: [HapticEvent]
        let loop: Bool
        let loopLength: Double
    }

    private static func tr(_ t: Double, _ i: Double, _ s: Double) -> HapticEvent {
        HapticEvent(type: .transient, time: t, duration: 0, intensity: i, sharpness: s)
    }

    private static func co(_ t: Double, _ d: Double, _ i: Double, _ s: Double) -> HapticEvent {
        HapticEvent(type: .continuous, time: t, duration: d, intensity: i, sharpness: s)
    }

    private static let sosEvents = Morse.events(from: "SOS", unit: 0.12)

    static let presets: [Preset] = [
        Preset(name: "心跳", icon: "heart.fill",
               desc: "扑通、扑通，安静的双击节律",
               events: [tr(0, 1.0, 0.55), tr(0.18, 0.65, 0.35)],
               loop: true, loopLength: 1.0),
        Preset(name: "紧张心跳", icon: "heart.circle.fill",
               desc: "加速版心跳，紧张感拉满",
               events: [tr(0, 1.0, 0.6), tr(0.14, 0.6, 0.4)],
               loop: true, loopLength: 0.5),
        Preset(name: "敲门", icon: "hand.raised.fill",
               desc: "笃笃笃，三声脆响",
               events: [tr(0, 1.0, 0.9), tr(0.16, 0.85, 0.8), tr(0.32, 0.95, 0.85)],
               loop: false, loopLength: 0),
        Preset(name: "雨滴", icon: "cloud.rain.fill",
               desc: "细雨落在掌心，轻重错落",
               events: [co(0, 2.0, 0.12, 0.2),
                        tr(0.05, 0.5, 0.45), tr(0.32, 0.35, 0.3), tr(0.58, 0.7, 0.55),
                        tr(0.91, 0.45, 0.35), tr(1.12, 0.6, 0.5), tr(1.47, 0.4, 0.3),
                        tr(1.66, 0.75, 0.6), tr(1.9, 0.5, 0.4)],
               loop: true, loopLength: 2.0),
        Preset(name: "引擎轰鸣", icon: "car.fill",
               desc: "低吼持续，转速一波一波",
               events: [co(0, 1.6, 0.5, 0.35)] + (0..<8).map { tr(Double($0) * 0.2, 0.55, 0.3) },
               loop: true, loopLength: 1.6),
        Preset(name: "猫咪呼噜", icon: "pawprint.fill",
               desc: "细密轻柔的呼噜声",
               events: (0..<27).map { tr(Double($0) * 0.045, 0.35, 0.25) },
               loop: true, loopLength: 1.25),
        Preset(name: "马蹄奔腾", icon: "hare.fill",
               desc: "哒哒哒哒，四拍奔跑",
               events: [tr(0, 0.9, 0.7), tr(0.12, 0.65, 0.6), tr(0.24, 0.85, 0.65), tr(0.42, 0.45, 0.5)],
               loop: true, loopLength: 0.7),
        Preset(name: "打字机", icon: "keyboard",
               desc: "噼里啪啦的清脆按键",
               events: [0, 0.09, 0.18, 0.31, 0.4, 0.52, 0.66, 0.75, 0.9, 1.05, 1.18, 1.3].map { tr($0, 0.85, 0.9) },
               loop: true, loopLength: 1.5),
        Preset(name: "地震", icon: "exclamationmark.triangle.fill",
               desc: "由弱到强再衰减的晃动",
               events: [co(0, 3.0, 0.35, 0.3), co(0.7, 1.6, 0.95, 0.45),
                        tr(0.75, 1.0, 0.6), tr(1.1, 0.9, 0.5), tr(1.6, 0.8, 0.55),
                        co(2.3, 0.7, 0.4, 0.35)],
               loop: false, loopLength: 0),
        Preset(name: "气泡上浮", icon: "drop.fill",
               desc: "一串小泡，越来越脆",
               events: (0..<6).map { tr(Double($0) * 0.16, 0.6, 0.2 + Double($0) * 0.15) },
               loop: false, loopLength: 0),
        Preset(name: "蜂鸣警报", icon: "bell.fill",
               desc: "高低交替的急促警报",
               events: (0..<6).map { tr(Double($0) * 0.22, 0.95, $0 % 2 == 0 ? 0.9 : 0.4) },
               loop: true, loopLength: 1.5),
        Preset(name: "摩斯 SOS", icon: "antenna.radiowaves.left.and.right",
               desc: "三短三长三短，经典求救码",
               events: sosEvents,
               loop: true,
               loopLength: (sosEvents.map { $0.time + $0.duration }.max() ?? 0) + 0.8)
    ]
}

/// 摩斯电码：文字 → 振动事件。
enum Morse {
    static let table: [Character: String] = [
        "A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.",
        "G": "--.", "H": "....", "I": "..", "J": ".---", "K": "-.-", "L": ".-..",
        "M": "--", "N": "-.", "O": "---", "P": ".--.", "Q": "--.-", "R": ".-.",
        "S": "...", "T": "-", "U": "..-", "V": "...-", "W": ".--", "X": "-..-",
        "Y": "-.--", "Z": "--..",
        "0": "-----", "1": ".----", "2": "..---", "3": "...--", "4": "....-",
        "5": ".....", "6": "-....", "7": "--...", "8": "---..", "9": "----."
    ]

    static func encode(_ text: String) -> String {
        text.uppercased().map { ch -> String in
            if ch == " " { return "/" }
            return table[ch] ?? ""
        }.filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// 点 = 短振，划 = 3 倍点长的连续振动；字符间隔 3 点长，单词间隔 7 点长。
    static func events(from text: String, unit: Double) -> [HapticEvent] {
        var t = 0.0
        var evs: [HapticEvent] = []
        for symbol in encode(text) {
            switch symbol {
            case ".":
                evs.append(HapticEvent(type: .transient, time: t, duration: 0,
                                       intensity: 1.0, sharpness: 0.8))
                t += unit * 2
            case "-":
                evs.append(HapticEvent(type: .continuous, time: t, duration: unit * 3,
                                       intensity: 1.0, sharpness: 0.6))
                t += unit * 4
            case " ":
                t += unit * 2
            case "/":
                t += unit * 4
            default:
                break
            }
        }
        return evs
    }
}