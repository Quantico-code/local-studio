import Foundation
import LocalStudioCore
import SwiftUI

/// The five later backdrops: space, petals, rain, water and a synthwave horizon.
extension AmbientRenderer {
    // MARK: - Space

    static func nebula(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        context.blendMode = .plusLighter
        for index in 0..<70 {
            let x = size.width * CGFloat(unit(index, 81))
            let y = size.height * CGFloat(unit(index, 82))
            let twinkle = 0.16 + 0.55 * (0.5 + 0.5 * sin(time * 0.55 + Double(index) * 1.9))
            let radius = CGFloat(0.35 + unit(index, 83) * 1.1)
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .color(ambient.tint.opacity(min(1, twinkle * power))))
        }

        let cloudCount = max(2, Int(4 * power))
        for index in 0..<cloudCount {
            let drift = time * ambient.speed * 0.06
            let center = CGPoint(
                x: size.width * (0.18 + unit(index, 84) * 0.66)
                    + CGFloat(sin(drift + Double(index) * 1.7)) * size.width * 0.05,
                y: size.height * (0.18 + unit(index, 85) * 0.50)
                    + CGFloat(cos(drift * 0.8 + Double(index))) * size.height * 0.04
            )
            let radius = min(size.width, size.height) * (0.26 + unit(index, 86) * 0.22)
            let rect = CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            let tint = index % 2 == 0 ? ambient.tint : ambient.glow
            context.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(
                    Gradient(colors: [
                        tint.opacity(min(1, 0.10 * power)),
                        ambient.glow.opacity(min(1, 0.04 * power)),
                        .clear
                    ]),
                    center: center,
                    startRadius: 0,
                    endRadius: radius
                )
            )
        }
        context.blendMode = .normal
    }

    // MARK: - Petals

    static func petals(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        let count = max(10, Int(30 * power))
        for index in 0..<count {
            let lane = CGFloat(unit(index, 91))
            let offset = unit(index, 92)
            let pace = ambient.speed * (0.020 + unit(index, 93) * 0.026)
            let fall = (offset + time * pace).truncatingRemainder(dividingBy: 1)
            let sway = sin(time * 0.55 + Double(index) * 1.3) * 0.045
            let x = size.width * (lane + CGFloat(sway))
            let y = size.height * CGFloat(fall * 1.10 - 0.05)
            let width = CGFloat(2.6 + unit(index, 94) * 4.2) * CGFloat(power)
            let height = width * 1.7
            let spin = time * (0.35 + unit(index, 95) * 0.75) + Double(index)
            let path = Path(ellipseIn: CGRect(x: -width / 2, y: -height / 2, width: width, height: height))
                .applying(
                    CGAffineTransform(rotationAngle: CGFloat(spin))
                        .concatenating(CGAffineTransform(translationX: x, y: y))
                )
            let fade = min(1, (0.30 + unit(index, 96) * 0.45) * power * (0.45 + 0.55 * sin(fall * .pi)))
            context.fill(path, with: .color(ambient.tint.opacity(fade)))
            if index % 5 == 0 {
                context.stroke(path, with: .color(ambient.glow.opacity(fade * 0.5)), lineWidth: 0.7)
            }
        }
    }

    // MARK: - Storm

    static func rain(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        let count = max(30, Int(110 * power))
        for index in 0..<count {
            let lane = CGFloat(unit(index, 101))
            let offset = unit(index, 102)
            let pace = ambient.speed * (0.30 + unit(index, 103) * 0.34)
            let fall = (offset + time * pace).truncatingRemainder(dividingBy: 1)
            let x = size.width * (lane + CGFloat(fall) * 0.04)
            let y = size.height * CGFloat(fall * 1.12 - 0.06)
            let length = CGFloat(9 + unit(index, 104) * 24)
            var streak = Path()
            streak.move(to: CGPoint(x: x, y: y))
            streak.addLine(to: CGPoint(x: x - length * 0.16, y: y + length))
            context.stroke(
                streak,
                with: .color(ambient.tint.opacity(min(1, (0.10 + unit(index, 105) * 0.22) * power))),
                lineWidth: 0.8
            )
        }

        // A distant flash every few seconds: a narrow pulse, not a strobe.
        let pulse = pow(max(0, sin(time * 0.55 + 1.3)), 48)
        if pulse > 0.01 {
            context.blendMode = .plusLighter
            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .radialGradient(
                    Gradient(colors: [
                        ambient.glow.opacity(min(1, 0.42 * pulse * power)),
                        ambient.glow.opacity(min(1, 0.10 * pulse * power)),
                        .clear
                    ]),
                    center: CGPoint(x: size.width * 0.66, y: size.height * 0.10),
                    startRadius: 0,
                    endRadius: max(size.width, size.height) * 0.75
                )
            )
            context.blendMode = .normal
        }
    }

    // MARK: - Water

    static func bubbles(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        context.blendMode = .plusLighter
        for index in 0..<4 {
            let width = size.width * CGFloat(0.30 + unit(index, 111) * 0.35)
            let x = size.width * CGFloat(unit(index, 112)) - width * 0.2
            let y = size.height * CGFloat(0.45 + unit(index, 113) * 0.35)
            let rect = CGRect(x: x, y: y, width: width, height: width * 0.26)
            context.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(
                    Gradient(colors: [ambient.glow.opacity(min(1, 0.05 * power)), .clear]),
                    center: CGPoint(x: rect.midX, y: rect.midY),
                    startRadius: 0,
                    endRadius: width * 0.5
                )
            )
        }

        let count = max(8, Int(26 * power))
        for index in 0..<count {
            let lane = CGFloat(unit(index, 114))
            let offset = unit(index, 115)
            let pace = ambient.speed * (0.018 + unit(index, 116) * 0.024)
            let rise = (offset + time * pace).truncatingRemainder(dividingBy: 1)
            let sway = sin(time * 0.5 + Double(index) * 1.1) * 0.016
            let x = size.width * (lane + CGFloat(sway))
            let y = size.height * CGFloat(1.04 - rise * 1.10)
            let radius = CGFloat(2.0 + unit(index, 117) * 6.0) * CGFloat(power)
            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
            let fade = min(1, (0.16 + unit(index, 118) * 0.24) * power * (0.4 + 0.6 * sin(rise * .pi)))
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(ambient.tint.opacity(fade)),
                lineWidth: 0.9
            )
            let highlight = CGRect(
                x: x - radius * 0.36,
                y: y - radius * 0.40,
                width: max(1, radius * 0.30),
                height: max(1, radius * 0.30)
            )
            context.fill(
                Path(ellipseIn: highlight),
                with: .color(ambient.tint.opacity(min(1, fade * 1.4)))
            )
        }
        context.blendMode = .normal
    }

    // MARK: - Neon

    static func neon(
        _ ambient: Theme.Ambient,
        into context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        power: Double
    ) {
        let horizon = size.height * 0.56
        let sunRadius = min(size.width, size.height) * 0.24
        let sunCenter = CGPoint(x: size.width * 0.5, y: horizon - sunRadius * 0.28)
        let sunRect = CGRect(
            x: sunCenter.x - sunRadius,
            y: sunCenter.y - sunRadius,
            width: sunRadius * 2,
            height: sunRadius * 2
        )

        // Stripe the sun by cutting through its own layer, so each band shows
        // whatever sits behind the horizon instead of a painted-in colour.
        context.drawLayer { sun in
            sun.blendMode = .plusLighter
            sun.fill(
                Path(ellipseIn: sunRect),
                with: .linearGradient(
                    Gradient(colors: [
                        ambient.tint.opacity(min(1, 0.42 * power)),
                        ambient.glow.opacity(min(1, 0.22 * power))
                    ]),
                    startPoint: CGPoint(x: sunCenter.x, y: sunCenter.y - sunRadius),
                    endPoint: CGPoint(x: sunCenter.x, y: sunCenter.y + sunRadius)
                )
            )
            sun.blendMode = .destinationOut
            for index in 0..<7 {
                let y = sunCenter.y + sunRadius * CGFloat(0.02 + Double(index) * 0.13)
                let height = CGFloat(1.2 + Double(index) * 0.9)
                sun.fill(
                    Path(CGRect(x: sunRect.minX, y: y, width: sunRect.width, height: height)),
                    with: .color(.black)
                )
            }
        }

        context.blendMode = .plusLighter
        var grid = Path()
        let spread = size.width * 0.62
        for index in -9...9 {
            let bottomX = size.width * 0.5 + spread * CGFloat(index) / 9
            grid.move(to: CGPoint(x: size.width * 0.5, y: horizon))
            grid.addLine(to: CGPoint(x: bottomX, y: size.height))
        }
        for index in 0..<14 {
            let progress = (Double(index) / 14 + time * ambient.speed * 0.10)
                .truncatingRemainder(dividingBy: 1)
            let y = horizon + (size.height - horizon) * CGFloat(progress * progress)
            grid.move(to: CGPoint(x: 0, y: y))
            grid.addLine(to: CGPoint(x: size.width, y: y))
        }
        context.stroke(grid, with: .color(ambient.tint.opacity(min(1, 0.18 * power))), lineWidth: 1)

        var horizonLine = Path()
        horizonLine.move(to: CGPoint(x: 0, y: horizon))
        horizonLine.addLine(to: CGPoint(x: size.width, y: horizon))
        context.stroke(
            horizonLine,
            with: .linearGradient(
                Gradient(colors: [.clear, ambient.glow, ambient.tint, .clear]),
                startPoint: CGPoint(x: 0, y: horizon),
                endPoint: CGPoint(x: size.width, y: horizon)
            ),
            lineWidth: 1.4
        )

        let scanY = size.height * CGFloat((time * ambient.speed * 0.06).truncatingRemainder(dividingBy: 1))
        context.fill(
            Path(CGRect(x: 0, y: scanY - 30, width: size.width, height: 60)),
            with: .linearGradient(
                Gradient(colors: [.clear, ambient.glow.opacity(min(1, 0.07 * power)), .clear]),
                startPoint: CGPoint(x: 0, y: scanY - 30),
                endPoint: CGPoint(x: 0, y: scanY + 30)
            )
        )
        context.blendMode = .normal
    }
}
