import LocalStudioCore
import SwiftUI

struct PreviewPanel: View {
    @Environment(\.studioTheme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("Preview")
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                Spacer(minLength: 4)
                Text("Empty")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            Divider()

            ContentUnavailableView {
                Label("Nothing to preview", systemImage: "rectangle.on.rectangle")
            } description: {
                Text("Web pages, images, video, 3D models, PDFs, plans and code open here. Generated media and model-written pages arrive in M6–M9.")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(theme.panelBackground)
    }
}
