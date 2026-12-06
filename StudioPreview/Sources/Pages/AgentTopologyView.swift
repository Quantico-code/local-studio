import SwiftUI

/// The team graph: the orchestrator at the top, everyone else below, edges showing
/// who reports to whom. A running job lights its role's edge.
struct AgentTopologyView: View {
    @Environment(\.studioTheme) private var theme
    let roles: [DemoRole]
    let jobs: [DemoJob]
    @Binding var selectedRoleID: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { proxy in
                let layout = Layout(roles: roles, size: proxy.size)
                ZStack(alignment: .topLeading) {
                    Canvas { context, _ in
                        for edge in layout.edges(jobs: jobs) {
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
                                style: StrokeStyle(lineWidth: edge.width, lineCap: .round)
                            )
                        }
                    }

                    ForEach(roles) { role in
                        node(role, layout: layout)
                            .frame(width: 150)
                            .position(layout.position(for: role.id))
                            .onTapGesture { selectedRoleID = role.id }
                    }
                }
            }
            .frame(height: 410)

            HStack(spacing: 14) {
                legend(color: theme.textTertiary, label: "Reports to")
                legend(color: Brand.magenta.opacity(0.55), label: "Handoff")
                Spacer()
                Text("Click an agent to inspect its role")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
        }
        .padding(12)
        .background(
            theme.cardBackground.opacity(theme.isLit ? 0.80 : 1),
            in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }

    private func node(_ role: DemoRole, layout: Layout) -> some View {
        let running = jobs.filter { $0.roleID == role.id && $0.status == .running }.count
        let queued = jobs.filter { $0.roleID == role.id && $0.status == .queued }.count
        let selected = selectedRoleID == role.id
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Image(systemName: role.symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(role.color.color)
                Text(role.name)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 2)
                if role.reportsTo == nil {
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
                    .fill(running > 0 ? theme.positive : theme.textTertiary)
                    .frame(width: 5, height: 5)
                    .shadow(color: running > 0 ? theme.positive.opacity(0.8) : .clear, radius: 3)
                Text(running > 0 ? "\(running) working" : "Idle")
                    .font(theme.fonts.caption)
                    .foregroundStyle(running > 0 ? theme.positive : theme.textTertiary)
                Spacer(minLength: 0)
                if queued > 0 {
                    Text("\(queued) queued")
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
                    selected ? role.color.color.opacity(0.9) : role.color.color.opacity(0.28),
                    lineWidth: selected ? 1.6 : 1
                )
        )
        .shadow(color: selected ? role.color.color.opacity(0.25) : .clear, radius: 10)
        .contentShape(Rectangle())
    }

    private func legend(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Rectangle()
                .fill(color)
                .frame(width: 18, height: 1)
            Text(label)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }

    struct Layout {
        struct Edge {
            var from: CGPoint
            var to: CGPoint
            var color: Color
            var width: CGFloat
        }

        let roles: [DemoRole]
        let size: CGSize

        func position(for roleID: String) -> CGPoint {
            guard let role = roles.first(where: { $0.id == roleID }) else {
                return CGPoint(x: size.width / 2, y: 60)
            }
            if role.reportsTo == nil {
                return CGPoint(x: size.width / 2, y: 58)
            }
            let members = roles.filter { $0.reportsTo != nil }
            guard let index = members.firstIndex(where: { $0.id == roleID }) else {
                return CGPoint(x: size.width / 2, y: 200)
            }
            let columns = max(2, min(4, Int((size.width - 24) / 170)))
            let row = index / columns
            let column = index % columns
            let cell = max(150, (size.width - 30) / CGFloat(columns))
            let x = 15 + cell * (CGFloat(column) + 0.5)
            let y = 185 + CGFloat(row) * 100
            return CGPoint(x: x, y: y)
        }

        func edges(jobs: [DemoJob]) -> [Edge] {
            var result: [Edge] = []
            for role in roles {
                guard let parentID = role.reportsTo else { continue }
                let active = jobs.contains { $0.roleID == role.id && $0.status == .running }
                result.append(
                    Edge(
                        from: position(for: parentID),
                        to: position(for: role.id),
                        color: role.color.color.opacity(active ? 0.80 : 0.22),
                        width: active ? 1.6 : 1
                    )
                )
            }
            return result
        }
    }
}
