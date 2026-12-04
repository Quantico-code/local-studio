import SwiftUI

/// A compact line chart with an area fill. Values are already in display units;
/// the caller supplies the colour so a theme change repaints it.
struct Sparkline: View {
    let values: [Double]
    let color: Color
    var height: CGFloat = 22

    var body: some View {
        Canvas { context, size in
            guard values.count > 1 else { return }
            let maximum = max(values.max() ?? 1, 0.001)
            let step = size.width / CGFloat(values.count - 1)
            var line = Path()
            var fill = Path()
            fill.move(to: CGPoint(x: 0, y: size.height))
            for (index, value) in values.enumerated() {
                let x = CGFloat(index) * step
                let y = size.height - CGFloat(max(0, value) / maximum) * (size.height - 2) - 1
                if index == 0 {
                    line.move(to: CGPoint(x: x, y: y))
                } else {
                    line.addLine(to: CGPoint(x: x, y: y))
                }
                fill.addLine(to: CGPoint(x: x, y: y))
            }
            fill.addLine(to: CGPoint(x: size.width, y: size.height))
            fill.closeSubpath()
            context.fill(fill, with: .color(color.opacity(0.10)))
            context.stroke(line, with: .color(color), lineWidth: 1.3)
            var baseline = Path()
            baseline.move(to: CGPoint(x: 0, y: size.height - 0.5))
            baseline.addLine(to: CGPoint(x: size.width, y: size.height - 0.5))
            context.stroke(baseline, with: .color(color.opacity(0.18)), lineWidth: 1)
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// A tiny donut used for context-window fill. It is a pie with a hole so the
/// percentage can sit in the middle without another card.
struct ContextDonut: View {
    let fraction: Double
    let color: Color
    var lineWidth: CGFloat = 6

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.14), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.015, min(1, fraction)))
                .stroke(
                    color,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            Text(String(format: "%.1f%%", min(1, fraction) * 100))
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundStyle(color)
                .minimumScaleFactor(0.7)
        }
        .accessibilityLabel("Context used")
        .accessibilityValue("\(Int(min(1, fraction) * 100)) percent")
    }
}

/// A short horizontal bar used for stage times where a sparkline would invent a
/// trend out of two or three runs.
struct StageBar: View {
    let label: String
    let value: String
    let fraction: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label)
                    .font(.system(size: 10))
                    .foregroundStyle(color.opacity(0.8))
                Spacer()
                Text(value)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(color)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(color.opacity(0.12))
                    Capsule()
                        .fill(color)
                        .frame(width: max(3, proxy.size.width * min(1, max(0, fraction))))
                }
            }
            .frame(height: 4)
        }
    }
}
