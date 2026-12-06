import AppKit
import SwiftUI

/// Loads a bundled sample image once and keeps it. These are illustrations made
/// for the preview shell, not model output; the feature pages label them as such.
enum SampleImage {
    private static var cache: [String: NSImage] = [:]

    static func named(_ name: String) -> NSImage? {
        if let cached = cache[name] { return cached }
        guard let url = Bundle.main.url(
            forResource: name,
            withExtension: "jpg",
            subdirectory: "Samples"
        ), let image = NSImage(contentsOf: url) else {
            return nil
        }
        cache[name] = image
        return image
    }
}

struct SampleImageView: View {
    @Environment(\.studioTheme) private var theme
    let name: String
    var height: CGFloat
    var corner: CGFloat = 8

    var body: some View {
        Group {
            if let image = SampleImage.named(name) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    LinearGradient(
                        colors: [theme.fieldBackground, theme.panelBackground],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "photo")
                        .font(.system(size: 18, weight: .light))
                        .foregroundStyle(theme.textTertiary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }
}
