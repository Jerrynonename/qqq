import SwiftUI

struct PresetsView: View {
    @EnvironmentObject private var engine: HapticEngine
    @EnvironmentObject private var store: PatternStore
    @State private var activeID: UUID?
    @State private var saveName = ""
    @State private var saveTarget: PatternLibrary.Preset?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !engine.supportsHaptics {
                        SupportBanner()
                    }
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(PatternLibrary.presets) { preset in
                            card(preset)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("玩法")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        engine.stopAll()
                        activeID = nil
                    } label: {
                        Image(systemName: "stop.circle")
                    }
                }
            }
            .alert("保存为我的玩法", isPresented: Binding(
                get: { saveTarget != nil },
                set: { if !$0 { saveTarget = nil } }
            )) {
                TextField("玩法名称", text: $saveName)
                Button("保存") {
                    if let preset = saveTarget {
                        store.save(HapticPattern(
                            name: saveName.isEmpty ? preset.name : saveName,
                            events: preset.events,
                            loop: preset.loop,
                            loopLength: preset.loopLength))
                    }
                    saveTarget = nil
                }
                Button("取消", role: .cancel) { saveTarget = nil }
            }
        }
    }

    private func card(_ preset: PatternLibrary.Preset) -> some View {
        let isActive = activeID == preset.id
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: preset.icon)
                    .font(.title3)
                    .foregroundStyle(.orange)
                Spacer()
                if preset.loop {
                    Image(systemName: "repeat")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Text(preset.name)
                .font(.headline)
            Text(preset.desc)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            PatternTimelineView(events: preset.events, height: 44)
            HStack(spacing: 10) {
                Button {
                    if isActive {
                        engine.stopAll()
                        activeID = nil
                    } else {
                        engine.play(events: preset.events,
                                    loop: preset.loop,
                                    loopEnd: preset.loopLength > 0 ? preset.loopLength : nil)
                        activeID = preset.id
                    }
                } label: {
                    Label(isActive ? "停止" : "播放",
                          systemImage: isActive ? "stop.fill" : "play.fill")
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(isActive ? .red : .orange)

                Button {
                    saveName = preset.name
                    saveTarget = preset
                } label: {
                    Image(systemName: "square.and.arrow.down")
                        .font(.footnote)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isActive ? Color.orange : Color.clear, lineWidth: 2)
        )
    }
}