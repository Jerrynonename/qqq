import SwiftUI

/// 节奏工坊：BPM + 每拍细分 + 重音 + 摇摆 + 衰减，实时生成节拍振动。
struct StudioView: View {
    @EnvironmentObject private var engine: HapticEngine
    @EnvironmentObject private var store: PatternStore

    @State private var bpm: Double = 100
    @State private var subdivision: Int = 2
    @State private var accent: Double = 1.0
    @State private var subLevel: Double = 0.45
    @State private var swing: Double = 0
    @State private var decay: Double = 0
    @State private var sharpness: Double = 0.6
    @State private var bars: Int = 2
    @State private var isPlaying = false
    @State private var saveName = ""
    @State private var showSave = false

    private var events: [HapticEvent] {
        let beat = 60.0 / bpm
        let stepsPerBeat = Double(subdivision)
        let stepDur = beat / stepsPerBeat
        var evs: [HapticEvent] = []
        let totalSteps = bars * 4 * subdivision
        for n in 0..<totalSteps {
            let posInBeat = Double(n % subdivision)
            var t = Double(n) * stepDur
            if subdivision == 2 && n % 2 == 1 {
                t += swing * beat * 0.33
            }
            let beatIndex = Double(n) / stepsPerBeat
            let isDownbeat = n % subdivision == 0
            let base = isDownbeat ? accent : subLevel
            let decayFactor = pow(1.0 - decay * 0.8, beatIndex)
            let intensity = min(max(base * decayFactor, 0.05), 1.0)
            evs.append(HapticEvent(type: .transient, time: t, duration: 0,
                                   intensity: intensity, sharpness: sharpness))
        }
        return evs
    }

    private var loopLength: Double { Double(bars * 4) * 60.0 / bpm }

    var body: some View {
        NavigationStack {
            Form {
                if !engine.supportsHaptics {
                    Section { SupportBanner() }
                }
                Section("节拍") {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("速度").font(.subheadline).foregroundStyle(.secondary)
                            Spacer()
                            Text("\(Int(bpm)) BPM")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(.orange)
                        }
                        Slider(value: $bpm, in: 40...240, step: 1).tint(.orange)
                    }
                    Picker("每拍细分数", selection: $subdivision) {
                        Text("1").tag(1)
                        Text("2").tag(2)
                        Text("3").tag(3)
                        Text("4").tag(4)
                    }
                    .pickerStyle(.segmented)
                    Picker("循环小节数", selection: $bars) {
                        Text("1").tag(1)
                        Text("2").tag(2)
                        Text("4").tag(4)
                    }
                    .pickerStyle(.segmented)
                }
                Section("力度与手感") {
                    ParamSlider(title: "重拍强度", value: $accent)
                    ParamSlider(title: "细分强度", value: $subLevel)
                    ParamSlider(title: "摇摆感（二细分生效）", value: $swing)
                    ParamSlider(title: "衰减（越往后越轻）", value: $decay)
                    ParamSlider(title: "锐度（越高越脆）", value: $sharpness)
                }
                Section("预览") {
                    PatternTimelineView(events: events, height: 70)
                    Text(String(format: "循环周期 %.2f 秒 · 共 %d 个振动点", loopLength, events.count))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    PrimaryButton(title: isPlaying ? "停止" : "循环播放",
                                  icon: isPlaying ? "stop.fill" : "play.fill",
                                  tint: isPlaying ? .red : .orange) {
                        if isPlaying {
                            engine.stopAll()
                        } else {
                            engine.play(events: events, loop: true, loopEnd: loopLength)
                        }
                        isPlaying.toggle()
                    }
                }
                Section {
                    Button {
                        saveName = "节奏 \(Int(bpm))BPM"
                        showSave = true
                    } label: {
                        Label("保存为我的玩法", systemImage: "square.and.arrow.down")
                    }
                }
            }
            .navigationTitle("节奏工坊")
            .onDisappear {
                engine.stopAll()
                isPlaying = false
            }
            .alert("保存玩法", isPresented: $showSave) {
                TextField("玩法名称", text: $saveName)
                Button("保存") {
                    store.save(HapticPattern(name: saveName.isEmpty ? "自定义节奏" : saveName,
                                             events: events, loop: true, loopLength: loopLength))
                }
                Button("取消", role: .cancel) {}
            }
        }
    }
}