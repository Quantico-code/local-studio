import LocalStudioCore
import SwiftUI

struct AgentHeaderView: View {
    @Environment(\.studioTheme) private var theme
    let studio: AgentStudio
    let selectedTeam: AgentTeam?
    let onSelectTeam: (String) -> Void
    let onCreateTeam: () -> Void
    let onAddRole: (AgentRoleKind) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Agents")
                        .font(theme.fonts.pageTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("A local studio of specialists. The orchestrator plans a dependency graph; the scheduler runs independent jobs at the same time and hands artifacts between roles.")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 12)
                statusChip
            }
            HStack(spacing: 8) {
                if studio.teams.count > 1, let selectedTeam {
                    Menu {
                        ForEach(studio.teams) { candidate in
                            Button(candidate.name) { onSelectTeam(candidate.id) }
                        }
                    } label: {
                        Label(selectedTeam.name, systemImage: "person.3")
                    }
                    .menuStyle(.borderlessButton)
                }
                Button(action: onCreateTeam) {
                    Label("New Game Studio", systemImage: "plus")
                }
                .buttonStyle(.bordered)
                if selectedTeam != nil {
                    Menu {
                        ForEach(AgentRoleKind.allCases.filter { $0 != .orchestrator }) { kind in
                            Button(kind.title) { onAddRole(kind) }
                        }
                    } label: {
                        Label("Add role", systemImage: "person.badge.plus")
                    }
                    .menuStyle(.borderlessButton)
                }
                Spacer()
                if !studio.availableModels.isEmpty {
                    Text("\(studio.availableModels.count) local model\(studio.availableModels.count == 1 ? "" : "s") available")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                }
            }
        }
    }

    private var statusChip: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(statusColor)
                .frame(width: 6, height: 6)
            Text(statusText)
                .font(theme.fonts.captionMedium)
                .foregroundStyle(theme.textSecondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(theme.cardBackground, in: Capsule())
        .overlay(Capsule().strokeBorder(theme.hairline, lineWidth: 1))
    }

    private var statusText: String {
        if studio.isPlanning { return "Orchestrator planning" }
        if studio.isRunning { return "\(studio.jobs(with: .running).count) agents working" }
        if selectedTeam == nil { return "No team" }
        return "Ready"
    }

    private var statusColor: Color {
        if studio.isPlanning || studio.isRunning { return theme.positive }
        if selectedTeam == nil { return theme.textTertiary }
        return Brand.cyan
    }
}
