import Foundation
import LocalStudioCore
import SwiftUI

/// Paints the backdrop a palette asks for: one Canvas at 24 Hz, with no timers,
/// state or retain cycles. Reduce Motion draws one representative frame, so an
/// animated theme keeps its tint but does not move.
struct AmbientBackdrop: View {
    let theme: Theme
    var intensity: Double = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let ambient = theme.ambient
        if ambient.isAnimated {
            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { timeline in
                Canvas(rendersAsynchronously: true) { context, size in
                    let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                    AmbientRenderer.draw(
                        ambient,
                        into: &context,
                        size: size,
                        time: time,
                        strength: intensity
                    )
                }
            }
            .background(theme.background)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        } else {
            theme.background
        }
    }
}

/// The drawings behind `AmbientBackdrop`. Every position is a pure function of a
/// seeded index and the timeline date, so a redraw or a resize never reshuffles
/// the picture. `docs/chat-ui-mock.html` uses the same formulas in JavaScript.
enum AmbientRenderer {
    static func draw(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        strength: Double
    ) {
        guard size.width > 8, size.height > 8 else { return }
        let power = min(1.4, max(0, ambient.intensity * strength))
        guard power > 0, ambient.isAnimated else { return }
        wash(ambient, into: &context, size: size, power: power)
        switch ambient.kind {
        case .none:
            break
        case .embers:
            embers(ambient, into: &context, size: size, time: time, power: power)
        case .snow:
            snow(ambient, into: &context, size: size, time: time, power: power)
        case .circuit:
            circuit(ambient, into: &context, size: size, time: time, power: power)
        case .arcana:
            arcana(ambient, into: &context, size: size, time: time, power: power)
        case .aurora:
            aurora(ambient, into: &context, size: size, time: time, power: power)
        }
    }

    // MARK: - Shared

    /// A seeded value in `0..<1`. Deterministic, so nothing flickers between frames.
    private static func unit(_ index: Int, _ salt: Int) -> Double {
        let value = sin(Double(index) * 12.9898 + Double(salt) * 78.233) * 43_758.5453
        return value - value.rounded(.down)
    }

    private static func wash(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        power: Double
    ) {
        let anchor: CGPoint
        switch ambient.kind {
        case .embers: anchor = CGPoint(x: size.width * 0.5, y: size.height * 0.96)
        case .snow: anchor = CGPoint(x: size.width * 0.24, y: size.height * 0.08)
        case .circuit: anchor = CGPoint(x: size.width * 0.5, y: size.height * 0.42)
        case .arcana: anchor = CGPoint(x: size.width * 0.72, y: size.height * 0.28)
        case .aurora: anchor = CGPoint(x: size.width * 0.5, y: size.height * 0.16)
        case .none: return
        }
        let gradient = Gradient(colors: [
            ambient.glow.opacity(min(1, 0.26 * power)),
            ambient.glow.opacity(min(1, 0.05 * power)),
            .clear
        ])
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .radialGradient(
                gradient,
                center: anchor,
                startRadius: 0,
                endRadius: max(size.width, size.height) * 0.9
            )
        )
    }

    // MARK: - Fire

    private static func embers(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        let count = max(10, Int(48 * power))
        context.blendMode = .plusLighter
        for index in 0..<count {
            let lane = CGFloat(unit(index, 11))
            let offset = unit(index, 12)
            let pace = ambient.speed * (0.018 + unit(index, 13) * 0.026)
            let rise = (offset + time * pace).truncatingRemainder(dividingBy: 1)
            let sway = sin(time * 0.5 + Double(index) * 1.7) * 0.018
            let x = size.width * (lane + CGFloat(sway))
            let y = size.height * CGFloat(1.04 - rise * 1.12)
            let radius = CGFloat(0.7 + unit(index, 14) * 2.2) * CGFloat(power)
            let fade = min(1, sin(rise * .pi) * (0.30 + unit(index, 15) * 0.5) * power)
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(ambient.tint.opacity(fade)))
        }
        context.blendMode = .normal
    }

    // MARK: - Ice

    private static func snow(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        let count = max(18, Int(78 * power))
        context.blendMode = .plusLighter
        for index in 0..<count {
            let lane = CGFloat(unit(index, 21))
            let offset = unit(index, 22)
            let pace = ambient.speed * (0.012 + unit(index, 23) * 0.020)
            let fall = (offset + time * pace).truncatingRemainder(dividingBy: 1)
            let sway = sin(time * 0.4 + Double(index) * 0.9) * 0.024
            let x = size.width * (lane + CGFloat(sway))
            let y = size.height * CGFloat(fall * 1.08 - 0.04)
            let radius = CGFloat(1.0 + unit(index, 24) * 2.4)
            let fade = min(1, (0.22 + unit(index, 25) * 0.5) * power * (0.45 + 0.55 * sin(fall * .pi)))
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(ambient.tint.opacity(fade)))
        }
        context.blendMode = .normal
    }

    // MARK: - Tech

    private static func circuit(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        let spacing = max(28, min(size.width, size.height) / 7)
        var grid = Path()
        var column = spacing * 0.5
        while column < size.width {
            grid.move(to: CGPoint(x: column, y: 0))
            grid.addLine(to: CGPoint(x: column, y: size.height))
            column += spacing
        }
        var row = spacing * 0.5
        while row < size.height {
            grid.move(to: CGPoint(x: 0, y: row))
            grid.addLine(to: CGPoint(x: size.width, y: row))
            row += spacing
        }
        context.stroke(grid, with: .color(ambient.tint.opacity(min(1, 0.05 * power))), lineWidth: 1)

        let columns = max(2, Int(size.width / spacing))
        let rows = max(2, Int(size.height / spacing))
        for index in 0..<8 {
            let vertical = index % 2 == 0
            let travel = (unit(index, 32) + time * ambient.speed * (0.05 + unit(index, 33) * 0.05))
                .truncatingRemainder(dividingBy: 1)
            let laneIndex = Int(unit(index, 31) * 1_000) % (vertical ? columns : rows)
            let lane = spacing * (CGFloat(laneIndex) + 0.5)
            let head: CGPoint
            let tail: CGPoint
            if vertical {
                head = CGPoint(x: lane, y: size.height * CGFloat(travel))
                tail = CGPoint(x: lane, y: head.y - 30)
            } else {
                head = CGPoint(x: size.width * CGFloat(travel), y: lane)
                tail = CGPoint(x: head.x - 30, y: lane)
            }
            var pulse = Path()
            pulse.move(to: tail)
            pulse.addLine(to: head)
            context.stroke(
                pulse,
                with: .linearGradient(
                    Gradient(colors: [ambient.tint.opacity(0), ambient.tint.opacity(min(1, 0.55 * power))]),
                    startPoint: tail,
                    endPoint: head
                ),
                lineWidth: 1.4
            )
            let headRect = CGRect(x: head.x - 2.4, y: head.y - 2.4, width: 4.8, height: 4.8)
            context.fill(Path(ellipseIn: headRect), with: .color(ambient.tint.opacity(min(1, 0.85 * power))))
        }

        let sweep = size.height * CGFloat((time * ambient.speed * 0.035).truncatingRemainder(dividingBy: 1))
        context.fill(
            Path(CGRect(x: 0, y: sweep - 50, width: size.width, height: 100)),
            with: .linearGradient(
                Gradient(colors: [.clear, ambient.glow.opacity(min(1, 0.09 * power)), .clear]),
                startPoint: CGPoint(x: 0, y: sweep - 50),
                endPoint: CGPoint(x: 0, y: sweep + 50)
            )
        )

        for index in 0..<10 {
            let x = spacing * (CGFloat(Int(unit(index, 41) * 1_000) % columns) + 0.5)
            let y = spacing * (CGFloat(Int(unit(index, 42) * 1_000) % rows) + 0.5)
            let blink = 0.25 + 0.55 * (0.5 + 0.5 * sin(time * 0.9 + Double(index) * 1.4))
            let nodeRect = CGRect(x: x - 1.5, y: y - 1.5, width: 3, height: 3)
            context.fill(Path(nodeRect), with: .color(ambient.tint.opacity(min(1, blink * power))))
        }
    }

    // MARK: - Magic

    private static func arcana(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        let centers = [
            CGPoint(x: size.width * 0.72, y: size.height * 0.30),
            CGPoint(x: size.width * 0.26, y: size.height * 0.72)
        ]
        for (ring, center) in centers.enumerated() {
            let radius = min(size.width, size.height) * (0.18 + CGFloat(ring) * 0.10)
            let ringRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            context.stroke(
                Path(ellipseIn: ringRect),
                with: .color(ambient.tint.opacity(min(1, 0.10 * power))),
                style: StrokeStyle(lineWidth: 1, dash: [1.5, 6])
            )
        }

        context.blendMode = .plusLighter
        let count = max(12, Int(32 * power))
        for index in 0..<count {
            let center = centers[index % centers.count]
            let orbit = min(size.width, size.height) * (0.14 + CGFloat(unit(index, 51)) * 0.28)
            let pace = ambient.speed * (0.10 + unit(index, 52) * 0.22)
            let direction = index % 2 == 0 ? 1.0 : -1.0
            let angle = unit(index, 53) * 2 * .pi + time * pace * direction
            let x = center.x + CGFloat(cos(angle)) * orbit
            let y = center.y + CGFloat(sin(angle)) * orbit * 0.72
            let twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(time * 1.1 + Double(index) * 2.3))
            let radius = CGFloat(0.8 + unit(index, 54) * 2.0) * CGFloat(0.7 + 0.3 * twinkle)
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(ambient.tint.opacity(min(1, twinkle * power))))
        }

        for index in 0..<6 {
            let center = centers[index % centers.count]
            let orbit = min(size.width, size.height) * (0.20 + CGFloat(unit(index, 55)) * 0.24)
            let pace = ambient.speed * (0.06 + unit(index, 56) * 0.10)
            let angle = unit(index, 57) * 2 * .pi - time * pace
            let point = CGPoint(
                x: center.x + CGFloat(cos(angle)) * orbit,
                y: center.y + CGFloat(sin(angle)) * orbit * 0.7
            )
            let twinkle = 0.30 + 0.55 * (0.5 + 0.5 * sin(time * 0.8 + Double(index) * 1.9))
            sparkle(&context, at: point, radius: CGFloat(3 + unit(index, 58) * 5) * CGFloat(power), color: ambient.glow.opacity(min(1, twinkle * power)))
        }
        context.blendMode = .normal
    }

    private static func sparkle(
        _ context: inout GraphicsContext,
        at point: CGPoint,
        radius: CGFloat,
        color: Color
    ) {
        var path = Path()
        path.move(to: CGPoint(x: point.x - radius, y: point.y))
        path.addLine(to: CGPoint(x: point.x + radius, y: point.y))
        path.move(to: CGPoint(x: point.x, y: point.y - radius))
        path.addLine(to: CGPoint(x: point.x, y: point.y + radius))
        context.stroke(path, with: .color(color), lineWidth: 1)
    }

    // MARK: - Sky

    private static func aurora(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        context.blendMode = .plusLighter
        for index in 0..<36 {
            let x = size.width * CGFloat(unit(index, 71))
            let y = size.height * CGFloat(unit(index, 72)) * 0.7
            let twinkle = 0.25 + 0.35 * (0.5 + 0.5 * sin(time * 0.7 + Double(index)))
            let radius = CGFloat(0.4 + unit(index, 73) * 0.9)
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(ambient.tint.opacity(min(1, twinkle * power))))
        }
        context.blendMode = .screen

        let bands = max(2, Int(5 * power))
        for band in 0..<bands {
            let base = size.height * CGFloat(0.10 + Double(band) * 0.075)
            let amplitude = size.height * CGFloat(0.05 + unit(band, 61) * 0.05)
            let frequency = 1.1 + unit(band, 62) * 1.6
            let drift = time * ambient.speed * (0.12 + unit(band, 63) * 0.10) + unit(band, 64) * 6
            let steps = 24
            var points: [CGPoint] = []
            points.reserveCapacity(steps + 1)
            for step in 0...steps {
                let progress = Double(step) / Double(steps)
                let wave = sin(progress * frequency * 2 * .pi + drift) * amplitude
                let ripple = sin(progress * 8 + drift * 1.7) * amplitude * 0.25
                points.append(CGPoint(x: size.width * CGFloat(progress), y: base + CGFloat(wave + ripple)))
            }
            guard let first = points.first, let last = points.last else { continue }
            var ribbon = Path()
            ribbon.move(to: first)
            for point in points.dropFirst() { ribbon.addLine(to: point) }
            let height = size.height * 0.16
            ribbon.addLine(to: CGPoint(x: last.x, y: last.y + height))
            for point in points.reversed() {
                ribbon.addLine(to: CGPoint(x: point.x, y: point.y + height))
            }
            ribbon.closeSubpath()
            context.fill(
                ribbon,
                with: .linearGradient(
                    // Transparent at the top so a ribbon never reads as a hard
                    // silhouette; it glows through the middle and fades down.
                    Gradient(colors: [
                        ambient.tint.opacity(0),
                        ambient.tint.opacity(min(1, 0.16 * power)),
                        ambient.glow.opacity(min(1, 0.07 * power)),
                        ambient.glow.opacity(0)
                    ]),
                    startPoint: first,
                    endPoint: CGPoint(x: first.x, y: first.y + height)
                )
            )
        }
        context.blendMode = .normal
    }
}
