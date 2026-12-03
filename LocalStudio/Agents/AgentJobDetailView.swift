import AppKit
import LocalStudioCore
import SwiftUI

struct AgentJobDetailView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss
    @Environment(\.studioTheme) private var theme
    let jobID: UUID

    private var job: AgentJob? { environment.agents.job(id: jobID) }
    private var team: AgentTeam? { environment.agents.selectedTeam }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(job?.title ?? "Job")
                        .font(theme.fonts.pageTitle)
                        .foregroundStyle(theme.textPrimary)
                    if let job, let role = team?.role(id: job.roleID) {
                        HStack(spacing: 5) {
                            Image(systemName: role.symbol)
                            Text(role.name)
                            Text("·")
                            Text(job.status.title)
                            Text("·")
                            Text(job.origin.title)
                            if job.attempt > 0 {
                                Text("·")
                                Text("attempt \(job.attempt)")
                            }
                        }
                        .font(theme.fonts.caption)
                        .foregroundStyle(role.color.color)
                    }
                }
                Spacer()
                if let job, job.status == .failed || job.status == .cancelled {
                    Button("Retry job") {
                        environment.agents.retry(jobID: job.id)
                    }
                    .buttonStyle(.borderedProminent)
                }
                Button("Close") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(theme.spacing.lg)

            Divider().overlay(theme.hairline)

            if let job {
                ScrollView {
                    VStack(alignment: .leading, spacing: theme.spacing.md) {
                        InspectorCard("Brief") {
                            Text(job.brief)
                                .font(theme.fonts.body)
                                .foregroundStyle(theme.textSecondary)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if let summary = job.summary, !summary.isEmpty {
                            InspectorCard("Result") {
                                Text(summary)
                                    .font(theme.fonts.body)
                                    .foregroundStyle(theme.textPrimary)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        if let error = job.error, !error.isEmpty {
                            InspectorCard("Error") {
                                Text(error)
                                    .font(theme.fonts.captionMono)
                                    .foregroundStyle(theme.critical)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        if !job.dependsOn.isEmpty {
                            InspectorCard("Dependencies") {
                                ForEach(job.dependsOn, id: \.self) { dependency in
                                    if let dependencyJob = environment.agents.job(id: dependency) {
                                        HStack {
                                            Image(systemName: dependencyJob.status == .completed ? "checkmark.circle" : "circle")
                                                .foregroundStyle(dependencyJob.status == .completed ? theme.positive : theme.textTertiary)
                                            Text(dependencyJob.title)
                                                .font(theme.fonts.body)
                                                .foregroundStyle(theme.textSecondary)
                                            Spacer()
                                            Text(dependencyJob.status.title)
                                                .font(theme.fonts.caption)
                                                .foregroundStyle(theme.textTertiary)
                                        }
                                    }
                                }
                            }
                        }

                        InspectorCard("Artifacts") {
                            if job.artifacts.isEmpty {
                                Text("No artifact was written for this job.")
                                    .font(theme.fonts.body)
                                    .foregroundStyle(theme.textTertiary)
                            } else {
                                ForEach(job.artifacts) { artifact in
                                    artifactRow(artifact)
                                }
                            }
                        }
                    }
                    .padding(theme.spacing.lg)
                }
            } else {
                Text("This job is no longer in the current team snapshot.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
                    .padding(theme.spacing.lg)
            }
        }
        .frame(width: 640, height: 640)
        .background(theme.background)
    }

    private func artifactRow(_ artifact: AgentArtifact) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: artifact.kind == .code ? "chevron.left.forwardslash.chevron.right" : "doc.text")
                .foregroundStyle(theme.textTertiary)
            VStack(alignment: .leading, spacing: 2) {
                Text(artifact.name)
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                Text(artifact.path)
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text("\(artifact.kind.title) · \(artifact.bytes) bytes")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer()
            Button("Reveal") {
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: artifact.path)])
            }
            .controlSize(.small)
        }
        .padding(.vertical, 3)
    }
}
