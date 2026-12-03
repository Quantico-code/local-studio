import Foundation
import LocalStudioCore
import SwiftUI

struct AgentTopologyView: View {
    @Environment(\.studioTheme) private var theme
    let team: AgentTeam
    let jobs: [AgentJob]
    let messages: [AgentMessage]
    @Binding var selectedRoleID: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { proxy in
                let layout = AgentTopologyLayout(team: team, size: proxy.size)
                ZStack(alignment: .topLeading) {
                    Canvas { context, _ in
                        for edge in layout.edges(jobs: jobs, messages: messages) {
                            var path = Path()
                            path.move(to: edge.from)
                            let midY = (edge.from.y + edge.to.y) / 2
                            path.addCurve(
                                to: edge.to,
                                control1: CGPoint(x: edge.from.x, y: midY),
                                control2: CGPoint(x: edge.to.x, y: midY)
                            )
                            context.stroke(
                                path,
                                with: .color(edge.color),
                                style: StrokeStyle(
                                    lineWidth: edge.width,
                                    lineCap: .round,
                                    dash: edge.dashed ? [4, 4] : []
                                )
                            )
                        }
                    }

                    ForEach(team.roles) { role in
                        AgentNodeView(
                            role: role,
                            activeJobs: activeJobs(for: role.id),
                            queuedJobs: queuedJobs(for: role.id),
                            isOrchestrator: role.id == team.orchestratorRoleID,
                            isSelected: selectedRoleID == role.id
                        )
                        .frame(width: 154)
                        .position(layout.position(for: role.id))
                        .onTapGesture {
                            selectedRoleID = role.id
                        }
                        .accessibilityAddTraits(selectedRoleID == role.id ? .isSelected : [])
                    }
                }
            }
            .frame(height: 500)

            HStack(spacing: 14) {
                legend(color: theme.textTertiary, label: "Reports to", dashed: false)
                legend(color: Brand.magenta.opacity(0.55), label: "Handoff", dashed: true)
                Spacer()
                Text("Click an agent to inspect or edit its role")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
        }
        .padding(12)
        .background(
            theme.cardBackground,
            in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
    }

    private func activeJobs(for roleID: String) -> Int {
        jobs.filter { $0.roleID == roleID && $0.status == .running }.count
    }

    private func queuedJobs(for roleID: String) -> Int {
        jobs.filter { $0.roleID == roleID && $0.status == .queued }.count
    }

    private func legend(color: Color, label: String, dashed: Bool) -> some View {
        HStack(spacing: 5) {
            Rectangle()
                .fill(color)
                .frame(width: 18, height: 1)
                .overlay(
                    Rectangle()
                        .stroke(style: StrokeStyle(lineWidth: 1, dash: dashed ? [3, 3] : []))
                        .foregroundStyle(color)
                )
            Text(label)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }
}

private struct AgentNodeView: View {
    @Environment(\.studioTheme) private var theme
    let role: AgentRole
    let activeJobs: Int
    let queuedJobs: Int
    let isOrchestrator: Bool
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Image(systemName: role.symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(role.color.color)
                Text(role.name)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 2)
                if isOrchestrator {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(Color(studioHex: 0xF5B84C))
                        .help("Orchestrator")
                }
            }
            Text(role.title)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .lineLimit(1)
            HStack(spacing: 6) {
                Circle()
                    .fill(activeJobs > 0 ? theme.positive : theme.textTertiary)
                    .frame(width: 5, height: 5)
                Text(activeJobs > 0 ? "\(activeJobs) working" : "Idle")
                    .font(theme.fonts.caption)
                    .foregroundStyle(activeJobs > 0 ? theme.positive : theme.textTertiary)
                Spacer(minLength: 0)
                if queuedJobs > 0 {
                    Text("\(queuedJobs) queued")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                }
            }
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            theme.panelBackground,
            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(
                    isSelected ? role.color.color.opacity(0.8) : role.color.color.opacity(0.28),
                    lineWidth: isSelected ? 1.5 : 1
                )
        )
        .contentShape(Rectangle())
        .help("\(role.name) — \(role.title)")
    }
}

private struct AgentTopologyLayout {
    struct Edge {
        var from: CGPoint
        var to: CGPoint
        var color: Color
        var width: CGFloat
        var dashed: Bool
    }

    let team: AgentTeam
    let size: CGSize

    func position(for roleID: String) -> CGPoint {
        if roleID == team.orchestratorRoleID {
            return CGPoint(x: size.width / 2, y: 60)
        }
        let members = team.roles.filter { $0.id != team.orchestratorRoleID }
        guard let index = members.firstIndex(where: { $0.id == roleID }) else {
            return CGPoint(x: size.width / 2, y: 60)
        }
        let columns = max(1, min(4, Int((size.width - 24) / 170)))
        let row = index / columns
        let column = index % columns
        let cellWidth = max(160, (size.width - 40) / CGFloat(columns))
        let x = 20 + cellWidth * (CGFloat(column) + 0.5)
        let y = 175 + CGFloat(row) * 90
        return CGPoint(x: x, y: y)
    }

    func edges(jobs: [AgentJob], messages: [AgentMessage]) -> [Edge] {
        var edges: [Edge] = []

        for role in team.roles where role.id != team.orchestratorRoleID {
            let parentID = role.reportsTo ?? team.orchestratorRoleID
            let parent = position(for: parentID)
            let child = position(for: role.id)
            let roleActive = jobs.contains { $0.roleID == role.id && $0.status == .running }
            edges.append(
                Edge(
                    from: parent,
                    to: child,
                    color: role.color.color.opacity(roleActive ? 0.82 : 0.25),
                    width: roleActive ? 1.6 : 1,
                    dashed: false
                )
            )
        }

        for message in messages.suffix(40) where message.kind == .handoff {
            guard let to = message.toRoleID,
                  team.roles.contains(where: { $0.id == message.fromRoleID }),
                  team.roles.contains(where: { $0.id == to }) else {
                continue
            }
            let fromPoint = position(for: message.fromRoleID)
            let toPoint = position(for: to)
            edges.append(
                Edge(
                    from: fromPoint,
                    to: toPoint,
                    color: Brand.magenta.opacity(0.35),
                    width: 1,
                    dashed: true
                )
            )
        }
        return edges
    }
}
