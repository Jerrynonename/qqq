import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 我的玩法：保存的自定义玩法，支持播放、分享 AHAP、导入 AHAP、删除。
struct LibraryView: View {
    @EnvironmentObject private var engine: HapticEngine
    @EnvironmentObject private var store: PatternStore

    @State private var playingID: UUID?
    @State private var shareItem: ShareItem?
    @State private var showImporter = false
    @State private var importMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if store.patterns.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tray")
                            .font(.system(size: 44))
                            .foregroundStyle(.secondary)
                        Text("还没有保存的玩法")
                            .font(.headline)
                        Text("去「玩法 / 节奏 / 画板 / 电码」页创作并保存，或导入 .ahap 文件。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(store.patterns) { pattern in
                            row(pattern)
                        }
                        .onDelete { offsets in
                            engine.stopAll()
                            playingID = nil
                            store.delete(at: offsets)
                        }
                    }
                }
            }
            .navigationTitle("我的玩法")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showImporter = true
                    } label: {
                        Label("导入 AHAP", systemImage: "square.and.arrow.down.on.square")
                    }
                }
            }
            .sheet(item: $shareItem) { item in
                ActivityView(items: [item.url])
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.json, .data],
                          allowsMultipleSelection: false) { result in
                handleImport(result)
            }
            .alert("导入结果", isPresented: Binding(
                get: { importMessage != nil },
                set: { if !$0 { importMessage = nil } }
            )) {
                Button("好", role: .cancel) { importMessage = nil }
            } message: {
                Text(importMessage ?? "")
            }
        }
    }

    private func row(_ pattern: HapticPattern) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(pattern.name)
                    .font(.headline)
                Spacer()
                if pattern.loop {
                    Image(systemName: "repeat")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(hapticTimeStamp(pattern.createdAt))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            PatternTimelineView(events: pattern.events, height: 44)
            HStack(spacing: 10) {
                Button {
                    if playingID == pattern.id {
                        engine.stopAll()
                        playingID = nil
                    } else {
                        engine.play(events: pattern.events,
                                    loop: pattern.loop,
                                    loopEnd: pattern.loopLength > 0 ? pattern.loopLength : nil)
                        playingID = pattern.id
                    }
                } label: {
                    Label(playingID == pattern.id ? "停止" : "播放",
                          systemImage: playingID == pattern.id ? "stop.fill" : "play.fill")
                        .font(.footnote.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(playingID == pattern.id ? .red : .orange)

                Button {
                    if let url = store.exportFile(for: pattern) {
                        shareItem = ShareItem(url: url)
                    }
                } label: {
                    Label("分享 AHAP", systemImage: "square.and.arrow.up")
                        .font(.footnote)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(.vertical, 4)
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            importMessage = "导入失败：\(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            guard let data = try? Data(contentsOf: url),
                  let events = AHAPCodec.decode(data) else {
                importMessage = "无法解析该文件，请确认是 AHAP / JSON 格式的振动文件。"
                return
            }
            let name = url.deletingPathExtension().lastPathComponent
            store.save(HapticPattern(name: name, events: events))
            importMessage = "已导入「\(name)」，共 \(events.count) 个振动事件。"
        }
    }
}

private func hapticTimeStamp(_ date: Date) -> String {
    let f = DateFormatter()
    f.dateFormat = "MM-dd HH:mm"
    return f.string(from: date)
}

struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

/// 系统分享面板。
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}