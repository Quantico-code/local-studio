import AppKit
import Foundation
import SwiftUI

struct DebugView: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme
    @State private var copied = false

    private var supportFolder: String {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/LocalStudioPreview")
            .path
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                startupInfo
                HardwareCard(detail: .full)
                storageInfo
                recentEvents
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 860, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hardware & startup")
                        .font(theme.fonts.pageTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("Measured on this Mac. The shell has no database or engine; only the Browser page uses the network.")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
                Button(copied ? "Copied" : "Copy report") { copyReport() }
                Button("Add event") {
                    store.log("debug · manual event at \(Date().formatted(date: .omitted, time: .standard))")
                }
            }
            Text("\(MachineInfo.model) · \(MachineInfo.chip)")
                .font(theme.fonts.sectionTitle)
                .foregroundStyle(theme.textPrimary)
        }
    }

    private var startupInfo: some View {
        InspectorCard("Startup") {
            MetricRow(label: "State", value: "ready")
            MetricRow(label: "App", value: "Local Studio Shell 0.1 preview")
            MetricRow(label: "Bundle", value: "com.localstudio.shell.preview")
            MetricRow(label: "Support folder", value: supportFolder)
            MetricRow(label: "Database", value: "not opened (preview)")
            MetricRow(label: "Counts", value: "\(store.chats.count) chats · \(store.messages.count) messages · 0 projects")
            MetricRow(label: "App memory", value: MachineInfo.bytes(MachineInfo.footprintBytes), source: .measured)
            MetricRow(label: "Settings", value: "theme persisted in UserDefaults")
        }
    }

    private var storageInfo: some View {
        InspectorCard("Storage") {
            Text("The preview shell writes one preference: the chosen theme. It never creates a database or touches your models.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            pathRow("Application Support", exists: FileManager.default.fileExists(atPath: supportFolder))
            pathRow("Theme preference", exists: true)
            MetricRow(label: "Models on disk", value: "\(store.library.filter(\.exists).count) in library")
        }
    }

    private func pathRow(_ name: String, exists: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: exists ? "checkmark.circle" : "circle.dashed")
                .font(.system(size: 10))
                .foregroundStyle(exists ? theme.positive : theme.textTertiary)
            Text(name)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
            Spacer(minLength: 8)
            Text(exists ? "exists" : "missing — not created")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }

    private var recentEvents: some View {
        InspectorCard("Recent events") {
            if store.eventLog.isEmpty {
                Text("No events yet.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            } else {
                ForEach(Array(store.eventLog.suffix(40).enumerated()), id: \.offset) { _, event in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 4))
                            .foregroundStyle(theme.accent)
                            .frame(width: 10)
                        Text(event)
                            .font(theme.fonts.captionMono)
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
        }
    }

    private func copyReport() {
        let text = """
        Local Studio Shell preview
        Model: \(MachineInfo.model)
        Chip: \(MachineInfo.chip)
        Cores: \(MachineInfo.cores)
        Memory: \(MachineInfo.bytes(MachineInfo.memoryBytes))
        macOS: \(MachineInfo.os)
        App memory: \(MachineInfo.bytes(MachineInfo.footprintBytes))
        Theme: \(store.themeMode.title)
        """
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
    }
}
