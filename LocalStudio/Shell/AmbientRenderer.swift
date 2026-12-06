import Foundation
import LocalStudioCore
import SwiftUI

/// The drawings behind `AmbientBackdrop`. Every position is a pure function of a
/// seeded index and the timeline date, so a redraw or a resize never reshuffles
/// the picture. `docs/chat-ui-mock.html` mirrors the first five kinds in
/// JavaScript; the later five exist here only (see DECISIONS D-019).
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
        case .nebula:
            nebula(ambient, into: &context, size: size, time: time, power: power)
        case .petals:
            petals(ambient, into: &context, size: size, time: time, power: power)
        case .rain:
            rain(ambient, into: &context, size: size, time: time, power: power)
        case .bubbles:
            bubbles(ambient, into: &context, size: size, time: time, power: power)
        case .neon:
            neon(ambient, into: &context, size: size, time: time, power: power)
        }
    }

    // MARK: - Shared

    /// A seeded value in `0..<1`. Deterministic, so nothing flickers between frames.
    static func unit(_ index: Int, _ salt: Int) -> Double {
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
        case .nebula: anchor = CGPoint(x: size.width * 0.5, y: size.height * 0.34)
        case .petals: anchor = CGPoint(x: size.width * 0.28, y: size.height * 0.18)
        case .rain: anchor = CGPoint(x: size.width * 0.5, y: size.height * 0.06)
        case .bubbles: anchor = CGPoint(x: size.width * 0.5, y: size.height * 0.92)
        case .neon: anchor = CGPoint(x: size.width * 0.5, y: size.height * 0.56)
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
}
