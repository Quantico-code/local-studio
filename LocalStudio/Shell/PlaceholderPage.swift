import LocalStudioCore
import SwiftUI

struct PlaceholderPage: View {
    @Environment(\.studioTheme) private var theme
    let page: WorkspacePage

    var body: some View {
        VStack(spacing: theme.spacing.sm) {
            Image(systemName: page.systemImage)
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(theme.textTertiary)
            Text(page.title)
                .font(theme.fonts.pageTitle)
                .foregroundStyle(theme.textPrimary)
            Text(page.arrivalNote)
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
    }
}
