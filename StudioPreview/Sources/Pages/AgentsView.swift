import SwiftUI

struct AgentsView: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme
    @State private var maxConcurrent = 4
    @State private var goalFieldHeight = ComposerMetrics.minTextHeight

    private var selectedRole: DemoRole? {
        DemoData.roles.first(where: { $0.id == store.selectedRoleID })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                AgentTopologyView(
                    roles: DemoData.roles,
                    jobs: store.jobs,
                    selectedRoleID: $store.selectedRoleID
                )
                HStack(alignment: .top, spacing: theme.spacing.md) {
                    goalCard
                    schedulingCard.frame(width: 286)
                }
                jobBoard
                HStack(alignment: .top, spacing: theme.spacing.md) {
                    activityCard
                    roleCard.frame(width: 286)
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1080, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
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
                Button {
                    store.jobs = DemoData.jobs
                    store.log("agents · Game Studio template reset")
                } label: {
                    Label("New Game Studio", systemImage: "plus")
                }
                .buttonStyle(.bordered)
                .disabled(store.teamRunning)

                Button {
                    store.toggleTeam()
                } label: {
                    Label(store.teamRunning ? "Stop" : "Run team", systemImage: store.teamRunning ? "stop.fill" : "play.fill")
                }
                .buttonStyle(.borderedProminent)

                Spacer()
                Text("8 roles · 4 jobs may run at once")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Text("Sample team — no model is called")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(theme.fieldBackground, in: Capsule())
            }
        }
    }

    private var statusChip: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(store.teamRunning ? theme.positive : theme.textTertiary)
                .frame(width: 6, height: 6)
                .shadow(color: store.teamRunning ? theme.positive.opacity(0.9) : .clear, radius: 4)
            Text(store.teamRunning ? "\(store.jobs.filter { $0.status == .running }.count) agents working" : "Ready")
                .font(theme.fonts.captionMedium)
                .foregroundStyle(theme.textSecondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(theme.cardBackground, in: Capsule())
        .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
    }

    private var goalCard: some View {
        InspectorCard("Goal and plan") {
            ComposerField(text: $store.goalDraft, height: $goalFieldHeight, theme: theme)
                .frame(height: goalFieldHeight)
                .padding(7)
                .background(theme.fieldBackground)
                .clipShape(RoundedRectangle(cornerRadius: theme.corners.control))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.control)
                        .strokeBorder(theme.chromeBorder, lineWidth: 1)
                )

            HStack(spacing: 8) {
                Button {
                    store.jobs = DemoData.jobs
                    store.log("agents · orchestrator replanned the goal")
                } label: {
                    Label("Plan with orchestrator", systemImage: "arrow.triangle.branch")
                }
                .buttonStyle(.bordered)
                .disabled(store.teamRunning)

                Button {
                    store.toggleTeam()
                } label: {
                    Label(store.teamRunning ? "Stop" : "Run team", systemImage: store.teamRunning ? "stop.fill" : "play.fill")
                }
                .buttonStyle(.bordered)

                Spacer()
                Text("\(store.jobs.count) jobs")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
            }

            Text("Tip: name the target engine, the core loop, the art direction and the acceptance check in the goal. The preview scheduler moves sample jobs; the real one validates a DAG first.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var schedulingCard: some View {
        InspectorCard("Scheduling") {
            Picker("Team model", selection: $store.modelName) {
                Text("Qwen3.8-Flash-Next").tag("Qwen3.8-Flash-Next")
                Text("Llama 3.3 8B Instruct").tag("Llama 3.3 8B Instruct")
            }
            .pickerStyle(.menu)
            .disabled(store.teamRunning)

            Stepper("Max concurrent jobs: \(maxConcurrent)", value: $maxConcurrent, in: 1...12)
                .disabled(store.teamRunning)

            Text("Concurrent jobs on one model share its context across parallel slots. An 8K model runs one at a time; lower the ceiling for very long jobs.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            Divider().overlay(theme.hairline)
            MetricRow(label: "Orchestrator", value: "Mara")
            MetricRow(label: "Agent engines", value: store.teamRunning ? "1 simulated" : "0 running")
            MetricRow(label: "Open jobs", value: "\(store.jobs.filter { !$0.status.isTerminal }.count)")
        }
    }

    private var jobBoard: some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            HStack {
                Text("JOB BOARD")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Text("\(store.jobs.filter { !$0.status.isTerminal }.count) open · \(store.jobs.count) total")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(boardColumns, id: \.id) { column in
                        jobColumn(column)
                    }
                }
                .padding(.bottom, 2)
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

    private struct BoardColumn {
        let id: String
        let title: String
        let statuses: [DemoJob.Status]
        let color: Color
    }

    private var boardColumns: [BoardColumn] {
        [
            BoardColumn(id: "queued", title: "Queued", statuses: [.queued], color: theme.textTertiary),
            BoardColumn(id: "running", title: "Running", statuses: [.running], color: theme.positive),
            BoardColumn(id: "blocked", title: "Blocked", statuses: [.blocked], color: theme.warning),
            BoardColumn(id: "done", title: "Done", statuses: [.completed], color: Brand.mint),
            BoardColumn(id: "failed", title: "Needs attention", statuses: [.failed], color: theme.critical)
        ]
    }

    private func jobColumn(_ column: BoardColumn) -> some View {
        let matching = store.jobs.filter { column.statuses.contains($0.status) }
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 5) {
                Circle()
                    .fill(column.color)
                    .frame(width: 6, height: 6)
                Text(column.title)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("\(matching.count)")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
            }
            if matching.isEmpty {
                Text("—")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
            } else {
                ForEach(matching) { job in
                    jobCard(job)
                }
            }
        }
        .padding(9)
        .frame(width: 190, alignment: .topLeading)
        .background(theme.panelBackground.opacity(0.62), in: RoundedRectangle(cornerRadius: 10))
    }

    private func jobCard(_ job: DemoJob) -> some View {
        let role = DemoData.roles.first(where: { $0.id == job.roleID })
        return VStack(alignment: .leading, spacing: 5) {
            Text(job.title)
                .font(theme.fonts.bodyMedium)
                .foregroundStyle(theme.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            if let role {
                HStack(spacing: 4) {
                    Image(systemName: role.symbol)
                        .font(.system(size: 9))
                    Text(role.name)
                }
                .font(theme.fonts.caption)
                .foregroundStyle(role.color.color)
            }
            if job.status == .running {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(theme.fieldBackground)
                        Capsule()
                            .fill(theme.accent)
                            .frame(width: max(4, proxy.size.width * job.progress))
                    }
                }
                .frame(height: 3)
            }
            HStack(spacing: 7) {
                if job.artifacts > 0 {
                    Label("\(job.artifacts)", systemImage: "doc")
                }
                Spacer()
                Text(job.status == .running ? "\(Int(job.progress * 100))%" : job.status.title)
                    .foregroundStyle(job.status == .failed ? theme.critical : theme.textTertiary)
            }
            .font(theme.fonts.caption)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(role?.color.color.opacity(0.35) ?? theme.hairline, lineWidth: 1)
        )
    }

    private var activityCard: some View {
        InspectorCard("Activity") {
            ForEach(Array(DemoData.activity.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: item.symbol)
                        .font(.system(size: 10))
                        .foregroundStyle(theme.textTertiary)
                        .frame(width: 14)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.role)
                            .font(theme.fonts.captionMedium)
                            .foregroundStyle(theme.textPrimary)
                        Text(item.text)
                            .font(theme.fonts.body)
                            .foregroundStyle(theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var roleCard: some View {
        InspectorCard("Role inspector") {
            if let role = selectedRole {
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
                    if role.reportsTo == nil {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(Color(studioHex: 0xF5B84C))
                    }
                }
                Text(role.mission)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                MetricRow(label: "Model", value: role.model)
                MetricRow(label: "Concurrency", value: "\(role.concurrency)")
                MetricRow(label: "Tools", value: "3/5 available")
                Text("Role editing lives in the full app; this shell shows the inspector.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            } else {
                Text("Select an agent in the topology to inspect its mission, model, concurrency and tools.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textTertiary)
            }
        }
    }
}
