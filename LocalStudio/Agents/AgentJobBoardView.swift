import Foundation
import LocalStudioCore
import SwiftUI

struct AgentJobBoardView: View {
    @Environment(\.studioTheme) private var theme
    let team: AgentTeam
    let jobs: [AgentJob]
    @Binding var selectedJob: AgentJob?
    var onClearFinished: (() -> Void)? = nil

    private var columns: [BoardColumn] {
        [
            BoardColumn(id: "queued", title: "Queued", statuses: [.queued], color: theme.textTertiary),
            BoardColumn(id: "running", title: "Running", statuses: [.running], color: theme.positive),
            BoardColumn(id: "blocked", title: "Blocked", statuses: [.blocked], color: theme.warning),
            BoardColumn(id: "done", title: "Done", statuses: [.completed], color: Brand.mint),
            BoardColumn(id: "failed", title: "Needs attention", statuses: [.failed, .cancelled], color: theme.critical)
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            HStack {
                Text("JOB BOARD")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Text("\(jobs.filter { !$0.status.isTerminal }.count) open · \(jobs.count) total")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                if let onClearFinished, jobs.contains(where: { $0.status.isTerminal }) {
                    Button("Clear finished", action: onClearFinished)
                        .controlSize(.small)
                        .help("Removes finished jobs that no open job depends on.")
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(columns) { column in
                        jobColumn(column)
                    }
                }
                .padding(.bottom, 2)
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

    private func jobColumn(_ column: BoardColumn) -> some View {
        let matching = jobs
            .filter { column.statuses.contains($0.status) }
            .sorted { $0.createdAt < $1.createdAt }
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
                    AgentJobCard(
                        job: job,
                        role: team.role(id: job.roleID),
                        isSelected: selectedJob?.id == job.id
                    )
                    .onTapGesture { selectedJob = job }
                }
            }
        }
        .padding(9)
        .frame(width: 196, alignment: .topLeading)
        .background(theme.panelBackground.opacity(0.62), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct BoardColumn: Identifiable {
    let id: String
    let title: String
    let statuses: [AgentJobStatus]
    let color: Color
}

private struct AgentJobCard: View {
    @Environment(\.studioTheme) private var theme
    let job: AgentJob
    let role: AgentRole?
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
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
                        .lineLimit(1)
                }
                .font(theme.fonts.caption)
                .foregroundStyle(role.color.color)
            }
            HStack(spacing: 7) {
                if !job.dependsOn.isEmpty {
                    Label("\(job.dependsOn.count)", systemImage: "arrow.triangle.branch")
                }
                if !job.artifacts.isEmpty {
                    Label("\(job.artifacts.count)", systemImage: "doc")
                }
                Spacer()
                Text(job.origin.title)
                if job.priority != 0 {
                    Text("P\(job.priority)")
                }
            }
            .font(theme.fonts.caption)
            .foregroundStyle(theme.textTertiary)

            if let error = job.error, !error.isEmpty {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .lineLimit(2)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(
                    isSelected ? (role?.color.color ?? Brand.cyan).opacity(0.8) : theme.hairline,
                    lineWidth: isSelected ? 1.5 : 1
                )
        )
        .contentShape(Rectangle())
    }
}
