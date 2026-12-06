import LocalStudioCore
import SwiftUI

/// Paints the backdrop a palette asks for: one Canvas at 24 Hz, with no timers,
/// state or retain cycles. Reduce Motion draws one representative frame, so an
/// animated theme keeps its tint but does not move. The drawings themselves live
/// in `AmbientRenderer` and its two extension files.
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
