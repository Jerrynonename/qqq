import SwiftUI

/// 触感画板：在画布上画一条强度曲线（横轴时间、纵轴强度），播放为连续振动。
struct PadView: View {
    @EnvironmentObject private var engine: HapticEngine
    @EnvironmentObject private var store: PatternStore

    @State private var points: [(Double, Double)] = []
    @State private var duration: Double = 3.0
    @State private var sharpness: Double = 0.5
    @State private var loop = false
    @State private var isPlaying = false
    @State private var lastTickTime: Double = -1
    @State private var lastTickValue: Double = -1
    @State private var saveName = ""
    @State private var showSave = false

    var body: some View {
        NavigationStack {
            Form {
                if !engine.supportsHaptics {
                    Section { SupportBanner() }
                }
                Section {
                    canvas
                        .frame(height: 220)
                        .listRowInsets(EdgeInsets())
                    Text("在画布上按住并拖动：从左到右是时间，从下到上是强度。播放时马达会跟随你画的曲线变化。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section("参数") {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("时长").font(.subheadline).foregroundStyle(.secondary)
                            Spacer()
                            Text(String(format: "%.1f 秒", duration))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(.orange)
                        }
                        Slider(value: $duration, in: 1...10, step: 0.5).tint(.orange)
                    }
                    ParamSlider(title: "锐度（越高越脆）", value: $sharpness)
                    Toggle("循环播放", isOn: $loop)
                        .tint(.orange)
                }
                Section {
                    PrimaryButton(title: isPlaying ? "停止" : "播放画板",
                                  icon: isPlaying ? "stop.fill" : "play.fill",
                                  tint: isPlaying ? .red : .orange) {
                        if isPlaying {
                            engine.stopAll()
                        } else {
                            play()
                        }
                        isPlaying.toggle()
                    }
                    HStack(spacing: 12) {
                        Button {
                            points.removeAll()
                            lastTickTime = -1
                            lastTickValue = -1
                        } label: {
                            Label("清空", systemImage: "trash")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(points.isEmpty)

                        Button {
                            saveName = "画板 \(hapticTimeStamp())"
                            showSave = true
                        } label: {
                            Label("保存玩法", systemImage: "square.and.arrow.down")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(points.count < 2)
                    }
                }
            }
            .navigationTitle("触感画板")
            .onDisappear {
                engine.stopAll()
                isPlaying = false
            }
            .alert("保存玩法", isPresented: $showSave) {
                TextField("玩法名称", text: $saveName)
                Button("保存") { saveCurve() }
                Button("取消", role: .cancel) {}
            }
        }
    }

    private var canvas: some View {
        Canvas { context, size in
            for i in 1..<4 {
                let y = size.height * CGFloat(i) / 4
                context.stroke(
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: size.width, y: y))
                    },
                    with: .color(.secondary.opacity(0.15)),
                    lineWidth: 1)
            }
            guard points.count >= 2 else { return }
            var path = Path()
            for (idx, pt) in points.enumerated() {
                let cg = CGPoint(x: pt.0 * size.width, y: (1 - pt.1) * size.height)
                if idx == 0 {
                    path.move(to: cg)
                } else {
                    path.addLine(to: cg)
                }
            }
            context.stroke(path, with: .color(.orange),
                           style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        }
        .background(Color(.secondarySystemGroupedBackground))
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard let size = canvasSize else { return }
                    let x = min(max(value.location.x / size.width, 0), 1)
                    let y = min(max(1 - value.location.y / size.height, 0), 1)
                    addPoint(t: Double(x), v: Double(y))
                }
        )
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { canvasSize = geo.size }
                    .onChange(of: geo.size) { _, newSize in canvasSize = newSize }
            }
        )
    }

    @State private var canvasSize: CGSize?

    private func addPoint(t: Double, v: Double) {
        if let last = points.last, t < last.0 - 0.005 {
            points.removeAll()
        }
        if t - lastTickTime > 0.05 || abs(v - lastTickValue) > 0.1 {
            engine.tap(intensity: max(v, 0.08), sharpness: sharpness)
            lastTickTime = t
            lastTickValue = v
        }
        if let last = points.last, abs(t - last.0) < 0.002 {
            points[points.count - 1] = (t, v)
        } else {
            points.append((t, v))
        }
        if points.count > 500 {
            points = stride(from: 0, to: points.count, by: 2).map { points[$0] }
        }
    }

    private func play() {
        guard points.count >= 2 else { return }
        let mapped = points.map { ($0.0 * duration, $0.1) }
        engine.playCurve(duration: duration, points: mapped, sharpness: sharpness, loop: loop)
    }

    private func saveCurve() {
        guard points.count >= 2 else { return }
        let sampled = stride(from: 0.0, through: 1.0, by: 0.05).map { t -> (Double, Double) in
            (t * duration, valueAt(t))
        }
        let events = sampled.map {
            HapticEvent(type: .continuous, time: $0.0, duration: 0.05,
                        intensity: $0.1, sharpness: sharpness)
        }
        store.save(HapticPattern(name: saveName.isEmpty ? "画板玩法" : saveName,
                                 events: events, loop: loop,
                                 loopLength: loop ? duration : 0))
    }

    private func valueAt(_ t: Double) -> Double {
        guard let first = points.first else { return 0 }
        if t <= first.0 { return first.1 }
        for i in 1..<points.count {
            if points[i].0 >= t {
                let a = points[i - 1]
                let b = points[i]
                let span = b.0 - a.0
                if span <= 0 { return b.1 }
                let k = (t - a.0) / span
                return a.1 + (b.1 - a.1) * k
            }
        }
        return points.last?.1 ?? 0
    }
}