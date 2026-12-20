import Foundation
import Combine

/// 自定义玩法的本地持久化与 AHAP 导出。
final class PatternStore: ObservableObject {
    static let shared = PatternStore()

    @Published var patterns: [HapticPattern] = []

    private let key = "hapticlab.savedPatterns.v1"

    private init() {
        load()
    }

    func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let list = try? JSONDecoder().decode([HapticPattern].self, from: data) {
            patterns = list
        }
    }

    func save(_ pattern: HapticPattern) {
        patterns.insert(pattern, at: 0)
        persist()
    }

    func delete(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            patterns.remove(at: index)
        }
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(patterns) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    /// 导出为临时目录下的 .ahap 文件，供系统分享面板使用。
    func exportFile(for pattern: HapticPattern) -> URL? {
        guard let data = AHAPCodec.encode(pattern) else { return nil }
        let safe = pattern.name
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(safe).ahap")
        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}