import SwiftUI

/// 带数值显示的参数滑杆。
struct ParamSlider: View {
    let title: String
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...1
    var step: Double = 0.05

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%.2f", value))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.orange)
            }
            Slider(value: $value, in: range, step: step)
                .tint(.orange)
        }
    }
}

/// 带标签的数值步进器。
struct LabeledStepper: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double

    var body: some View {
        Stepper(value: $value, in: range, step: step) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%.2f", value))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.orange)
            }
        }
    }
}

/// 主操作按钮。
struct PrimaryButton: View {
    let title: String
    let icon: String
    var tint: Color = .orange
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.borderedProminent)
        .tint(tint)
    }
}

/// 设备不支持马达时的提示横幅。
struct SupportBanner: View {
    var body: some View {
        Label("当前设备不支持自定义马达振动（需 iPhone 8 及以上机型）。界面仍可浏览与编辑，但不会真正振动。",
              systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// 事件波形预览：横轴时间，圆点为瞬态，横条为连续。
struct PatternTimelineView: View {
    let events: [HapticEvent]
    var height: CGFloat = 72

    var body: some View {
        Canvas { context, size in
            let total = max(events.map { $0.time + $0.duration }.max() ?? 1, 0.1)
            let pad: CGFloat = 6
            let w = size.width - pad * 2

            let baseY = size.height - 12
            context.stroke(
                Path { p in
                    p.move(to: CGPoint(x: pad, y: baseY))
                    p.addLine(to: CGPoint(x: size.width - pad, y: baseY))
                },
                with: .color(.secondary.opacity(0.4)),
                lineWidth: 1)

            for ev in events {
                let x = pad + CGFloat(ev.time / total) * w
                let amp = CGFloat(max(ev.intensity, 0.06)) * (size.height - 26)
                let color = Color.orange.opacity(0.35 + 0.65 * ev.intensity)
                if ev.type == .continuous {
                    let cw = max(3, CGFloat(ev.duration / total) * w)
                    let rect = CGRect(x: x, y: baseY - amp, width: cw, height: amp)
                    context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(color))
                } else {
                    context.stroke(
                        Path { p in
                            p.move(to: CGPoint(x: x, y: baseY))
                            p.addLine(to: CGPoint(x: x, y: baseY - amp))
                        },
                        with: .color(color),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round))
                }
            }
        }
        .frame(height: height)
    }
}