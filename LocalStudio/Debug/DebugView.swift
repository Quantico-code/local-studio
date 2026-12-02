import Foundation
import LocalStudioCore
import SwiftUI

struct DebugView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme
    @State private var model = DebugModel()

    var body: some View {
        let model = self.model
        let environment = self.environment

        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header(model: model, environment: environment)
                startupInfo
                HardwareCard(detail: .full)
                storageInfo
                recentEvents
                if let error = model.databaseError {
                    Text("Database error: \(error)")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.critical)
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 820, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
        .task {
            await model.refresh(environment: environment)
            await model.listen(to: environment.events)
        }
        .task {
            await environment.appMemory.run()
        }
    }

    private func header(model: DebugModel, environment: AppEnvironment) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hardware & startup")
                        .font(theme.fonts.pageTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("Everything on this page is measured on this Mac. Nothing here is simulated.")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
                Button(model.copied ? "Copied" : "Copy report") {
                    model.copyReport(environment: environment)
                }
                Button("Refresh") {
                    Task { await model.refresh(environment: environment) }
                }
            }
            if let snapshot = environment.snapshot {
                Text(snapshot.displaySummary)
                    .font(theme.fonts.sectionTitle)
                    .foregroundStyle(theme.textPrimary)
            }
        }
    }

    private var startupInfo: some View {
        InspectorCard("Startup") {
            MetricRow(label: "State", value: environment.startup.summary)
            MetricRow(label: "App", value: "\(AppIdentity.displayName) \(AppIdentity.versionDescription)")
            MetricRow(label: "Bundle", value: AppIdentity.bundleIdentifier)
            MetricRow(
                label: "Support folder",
                value: environment.paths.supportDirectory.path
            )
            MetricRow(
                label: "Database",
                value: environment.database == nil ? "not open" : "open"
            )
            MetricRow(
                label: "Counts",
                value: model.counts.map { "\($0.chats) chats · \($0.messages) messages · \($0.projects) projects" }
                    ?? "not loaded"
            )
            MetricRow(
                label: "App memory",
                value: HardwareFormatting.measuredBytes(environment.appMemory.footprintBytes),
                source: .measured
            )
            MetricRow(label: "Settings", value: environment.settings.lastError ?? "saved")
            if let warning = environment.pathWarning {
                Text(warning)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if case .failed = environment.startup {
                Text("Refresh retries startup.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private var storageInfo: some View {
        InspectorCard("Storage") {
            MetricRow(label: "Database file", value: environment.paths.databaseURL.path)
            MetricRow(
                label: "Migrations",
                value: model.migrations.isEmpty ? "not loaded" : model.migrations.joined(separator: ", ")
            )
            ForEach(environment.paths.managedDirectories, id: \.self) { path in
                pathRow(path)
            }
        }
    }

    private func pathRow(_ path: URL) -> some View {
        let exists = FileManager.default.fileExists(atPath: path.path)
        return HStack(spacing: 6) {
            Image(systemName: exists ? "checkmark.circle" : "circle.dashed")
                .font(.system(size: 10))
                .foregroundStyle(exists ? theme.positive : theme.textTertiary)
            Text(path.lastPathComponent)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
            Spacer(minLength: 8)
            Text(exists ? "exists" : "missing")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }

    private var recentEvents: some View {
        InspectorCard("Recent events") {
            if model.events.isEmpty {
                Text("No events yet. New events appear here live; the launch hardware scan may have finished before this page opened.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(model.events.suffix(40)) { event in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Image(systemName: event.symbol)
                            .font(.system(size: 10))
                            .foregroundStyle(theme.textTertiary)
                            .frame(width: 14)
                        Text(event.message)
                            .font(theme.fonts.captionMono)
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
        }
    }
}
