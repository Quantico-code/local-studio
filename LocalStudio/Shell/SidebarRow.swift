import LocalStudioCore
import SwiftUI

struct SidebarRow: View {
    @Environment(\.studioTheme) private var theme
    let title: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 18)
                    .foregroundStyle(isSelected ? theme.textPrimary : theme.textSecondary)
                Text(title)
                    .font(theme.fonts.body)
                    .foregroundStyle(isSelected ? theme.textPrimary : theme.textSecondary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                    .fill(isSelected ? theme.selectedBackground : (hovering ? theme.hoverBackground : Color.clear))
            )
            .overlay(alignment: .leading) {
                if isSelected && theme.character.chrome != .plain {
                    Capsule()
                        .fill(theme.accent)
                        .frame(width: 2, height: 14)
                        .shadow(color: theme.chromeGlow, radius: 4)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
