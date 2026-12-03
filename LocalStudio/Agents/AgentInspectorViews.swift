import Foundation
import LocalStudioCore
import SwiftUI

struct AgentActivityCard: View {
    @Environment(\.studioTheme) private var theme
    let team: AgentTeam
    let messages: [AgentMessage]

    private var recent: [AgentMessage] {
        Array(messages.filter { $0.teamID == team.id }.suffix(24).reversed())
    }

    var body: some View {
        InspectorCard("Activity") {
            if recent.isEmpty {
                Text("No handoffs or status messages yet. Plan a goal, then run the team.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textTertiary)
            } else {
                ForEach(recent) { message in
                    HStack(alignment: .top, spacing: 7) {
                        Image(systemName: message.kind.symbol)
                            .font(.system(size: 10))
                            .foregroundStyle(color(for: message.kind))
                            .frame(width: 14)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 5) {
                                Text(roleName(message.fromRoleID))
                                    .font(theme.fonts.captionMedium)
                                    .foregroundStyle(theme.textPrimary)
                                Text(message.kind.title)
                                    .font(theme.fonts.caption)
                                    .foregroundStyle(theme.textTertiary)
                                Spacer(minLength: 0)
                                Text(message.createdAt.formatted(date: .omitted, time: .shortened))
                                    .font(theme.fonts.captionMono)
                                    .foregroundStyle(theme.textTertiary)
                            }
                            Text(message.content)
                                .font(theme.fonts.body)
                                .foregroundStyle(theme.textSecondary)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 3)
                }
            }
        }
    }

    private func roleName(_ id: String) -> String {
        team.role(id: id)?.name ?? id
    }

    private func color(for kind: AgentMessageKind) -> Color {
        switch kind {
        case .error: return theme.critical
        case .handoff: return Brand.magenta
        case .reviewRequest, .review: return theme.warning
        case .decision: return Color(studioHex: 0xF5B84C)
        case .question: return Brand.cyan
        case .answer: return Brand.mint
        case .status: return theme.textTertiary
        }
    }
}

struct AgentRoleInspectorCard: View {
    @Environment(\.studioTheme) private var theme
    let team: AgentTeam
    let role: AgentRole?
    let modelName: (AgentRole) -> String
    let isLocked: Bool
    let onEdit: (AgentRole) -> Void
    let onMakeOrchestrator: (AgentRole) -> Void
    let onDelete: (AgentRole) -> Void

    var body: some View {
        InspectorCard("Role inspector") {
            if let role {
                HStack(spacing: 7) {
                    Image(systemName: role.symbol)
                        .font(.system(size: 14))
                        .foregroundStyle(role.color.color)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(role.name)
                            .font(theme.fonts.bodyMedium)
                            .foregroundStyle(theme.textPrimary)
                        Text(role.title)
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    }
                    Spacer()
                    if role.id == team.orchestratorRoleID {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(Color(studioHex: 0xF5B84C))
                    }
                }
                Text(role.mission)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(6)
                    .fixedSize(horizontal: false, vertical: true)
                MetricRow(label: "Model", value: modelName(role))
                MetricRow(label: "Concurrency", value: "\(role.maxConcurrentJobs)")
                MetricRow(label: "Tools", value: "\(role.availableToolCount)/\(role.tools.count) available")
                HStack(spacing: 6) {
                    Button("Edit role") { onEdit(role) }
                        .controlSize(.small)
                        .disabled(isLocked)
                    if role.id != team.orchestratorRoleID {
                        Button("Make orchestrator") { onMakeOrchestrator(role) }
                            .controlSize(.small)
                            .disabled(isLocked)
                    }
                    Spacer()
                    if role.id != team.orchestratorRoleID {
                        Button {
                            onDelete(role)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(theme.textTertiary)
                        .help("Delete role")
                        .disabled(isLocked)
                    }
                }
                if isLocked {
                    Text("Stop the team before editing roles or scheduling.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                }
            } else {
                Text("Select an agent in the topology to inspect its mission, model, concurrency and tools.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textTertiary)
            }
        }
    }

}
