import SwiftUI

#if canImport(LocalStudioCore)
import LocalStudioCore
#endif

/// The approved frame plus every view that came back from the render. Selecting a
/// capture changes the right-hand side of the review comparison, not the reference.
struct ForgeCaptureStrip: View {
    @ObservedObject var forge: ForgeRunStore
    @Environment(\.studioTheme) private var theme

    var body: some View {
        InspectorCard("Frames") {
            HStack(spacing: 6) {
                ForgeSectionLabel("Approved & captured")
                Spacer()
                Text("\(forge.captures.count) capture\(forge.captures.count == 1 ? "" : "s") · hero drives the review")
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textTertiary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 7) {
                    ForgeThumbnail(
                        store: forge,
                        path: forge.referencePath,
                        height: 126,
                        caption: "Approved frame"
                    )
                    .frame(width: 158)

                    ForEach(forge.captures) { artifact in
                        ForgeThumbnail(
                            store: forge,
                            path: artifact.path,
                            height: 126,
                            caption: artifact.label,
                            selected: artifact.path == forge.selectedCapture?.path,
                            onTap: {
                                if let path = artifact.path {
                                    forge.selectCapture(path: path)
                                }
                            }
                        )
                        .frame(width: 158)
                    }
                }
                .padding(.vertical, 1)
            }

            if let capture = forge.selectedCapture {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("\(capture.label) ·")
                        .font(theme.fonts.captionMedium)
                        .foregroundStyle(theme.textSecondary)
                    Text(capture.caption)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if let path = capture.path {
                        Text(URL(fileURLWithPath: path).lastPathComponent)
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(theme.textTertiary)
                            .lineLimit(1)
                    }
                }
            } else {
                Text("The first capture lands after the mesh step. Until then the approved frame is the only image.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
