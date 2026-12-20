import SwiftUI

/// 摩斯电码：输入文字，转成长短振动发送。
struct MorseView: View {
    @EnvironmentObject private var engine: HapticEngine
    @EnvironmentObject private var store: PatternStore

    @State private var text = "SOS"
    @State private var unit: Double = 0.12
    @State private var loop = false
    @State private var saveName = ""
    @State private var showSave = false

    private var code: String { Morse.encode(text) }
    private var events: [HapticEvent] { Morse.events(from: text, unit: unit) }
    private var totalDuration: Double { events.map { $0.time + $0.duration }.max() ?? 0 }

    var body: some View {
        NavigationStack {
            Form {
                if !engine.supportsHaptics {
                    Section { SupportBanner() }
                }
                Section("输入文字（A-Z、0-9，空格分隔单词）") {
                    TextField("例如 SOS", text: $text)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    Text(code.isEmpty ? "没有可转换的字符" : code)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.orange)
                        .textSelection(.enabled)
                }
                Section("参数") {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("点长").font(.subheadline).foregroundStyle(.secondary)
                            Spacer()
                            Text(String(format: "%.2f 秒", unit))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(.orange)
                        }
                        Slider(value: $unit, in: 0.06...0.3, step: 0.01).tint(.orange)
                    }
                    Toggle("循环播放", isOn: $loop)
                        .tint(.orange)
                    Text(String(format: "完整发送约 %.1f 秒", totalDuration))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("波形") {
                    PatternTimelineView(events: events, height: 60)
                    PrimaryButton(title: "发送振动", icon: "paperplane.fill") {
                        engine.play(events: events, loop: loop, loopEnd: totalDuration + unit * 7)
                    }
                    Button {
                        engine.stopAll()
                    } label: {
                        Label("停止", systemImage: "stop.fill")
                    }
                    Button {
                        saveName = "电码 \(text.uppercased())"
                        showSave = true
                    } label: {
                        Label("保存为我的玩法", systemImage: "square.and.arrow.down")
                    }
                    .disabled(events.isEmpty)
                }
            }
            .navigationTitle("摩斯电码")
            .onDisappear { engine.stopAll() }
            .alert("保存玩法", isPresented: $showSave) {
                TextField("玩法名称", text: $saveName)
                Button("保存") {
                    store.save(HapticPattern(name: saveName.isEmpty ? "摩斯电码" : saveName,
                                             events: events, loop: loop,
                                             loopLength: loop ? totalDuration + unit * 7 : 0))
                }
                Button("取消", role: .cancel) {}
            }
        }
    }
}