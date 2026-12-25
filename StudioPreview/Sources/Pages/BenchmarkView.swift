import AppKit
import SwiftUI

/// QCIB inside the studio: choose an installed model, press Run, and watch the
/// official QCIB runner work. Every result shown is read from QCIB's own
/// session report; the app never estimates a score.
struct BenchmarkView: View {
    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var harness: HarnessStore
    @ObservedObject private var shop = ShopStore.shared
    @ObservedObject private var qcib = QCIBStore.shared
    @Environment(\.studioTheme) private var theme

    @State private var selectedID: String?

    private var choices: [QCIBModelChoice] {
        let installed = qcib.choices(shop: shop, harness: harness)
        return installed + qcib.importedChoices().filter { item in
            !installed.contains { $0.installed.path == item.installed.path }
        }
    }

    private var selected: QCIBModelChoice? {
        choices.first { $0.id == selectedID } ?? choices.first
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.lg) {
                header
                if let error = qcib.error {
                    ShopNoticeBanner(notice: .error("QCIB run", error)) { qcib.error = nil }
                }
                environmentCard
                runCard
                if !qcib.assignments.isEmpty { assignmentsCard }
                if let report = qcib.report { QCIBReportCard(report: report, htmlPath: qcib.reportHTMLPath) }
                if !qcib.log.isEmpty { logCard }
                footerNote
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1_040, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(theme.contentBackground)
        .onAppear { qcib.refresh(); harness.start() }
        .onDisappear { shop.dismissNotice() }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("QCIB Benchmark")
                    .font(.system(size: 27, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                ShopBadge(text: "v0.1.1 pilot", tint: Brand.cyan)
            }
            Text("Quanti Code Intelligence Benchmark. A real repository task, hidden tests and a weighted score — run locally on a model installed in this studio. No leaderboard exists for the pilot, and a pilot score is not a definitive ranking.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Environment

    private var environmentCard: some View {
        InspectorCard("Benchmark environment") {
            HStack(alignment: .center, spacing: 10) {
                statusDot(qcib.install.isReady ? theme.positive : theme.warning)
                VStack(alignment: .leading, spacing: 2) {
                    Text("QCIB runner")
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    Text(qcib.install.label)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(2)
                        .textSelection(.enabled)
                }
                Spacer(minLength: 8)
                if !qcib.install.isReady {
                    if case .installing = qcib.install {
                        ProgressView().controlSize(.small)
                    } else {
                        ShopGradientButton(title: "Install QCIB", systemImage: "arrow.down.circle.fill", compact: true) {
                            qcib.installQCIB()
                        }
                    }
                }
            }
            Divider().overlay(theme.hairline)
            HStack(alignment: .center, spacing: 10) {
                statusDot(dockerTint)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Docker sandbox")
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    Text(dockerDetail)
                        .font(theme.fonts.caption)
                        .foregroundStyle(dockerTint == theme.positive ? theme.textSecondary : (dockerTint == theme.critical ? theme.critical : theme.warning))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                dockerControl
            }
        }
    }

    private func statusDot(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .frame(width: 8, height: 8)
            .shadow(color: color.opacity(0.8), radius: 3)
    }

    private var dockerTint: Color {
        switch qcib.dockerState {
        case .ready: return theme.positive
        case .failed, .noRuntime: return theme.critical
        case .checking, .stopped, .starting: return theme.warning
        }
    }

    private var dockerDetail: String {
        switch qcib.dockerState {
        case .ready:
            return "QCIB runs every model command and hidden test in a no-network container (1 GB RAM, 1 CPU)."
        case .noRuntime:
            return "No Docker engine is installed. Install OrbStack or Docker Desktop once, then press Check again. QCIB refuses to run without its sandbox."
        case .stopped:
            return "The engine is installed but stopped. Run starts it automatically, or press Start now."
        case .starting(let step):
            return step
        case .failed(let detail):
            return detail
        case .checking:
            return "Looking for a Docker engine on this Mac."
        }
    }

    @ViewBuilder
    private var dockerControl: some View {
        switch qcib.dockerState {
        case .starting:
            ProgressView().controlSize(.small)
        case .stopped, .failed:
            HStack(spacing: 6) {
                ShopGradientButton(title: "Start Docker", systemImage: "play.fill", compact: true) {
                    qcib.startDocker()
                }
                ShopGhostButton(title: "Check again", systemImage: "arrow.clockwise", compact: true) { qcib.refresh() }
            }
        case .noRuntime:
            Link("Get OrbStack", destination: URL(string: "https://orbstack.dev/download")!)
                .font(theme.fonts.captionMedium)
                .foregroundStyle(theme.textSecondary)
        case .ready, .checking:
            ShopGhostButton(title: "Check again", systemImage: "arrow.clockwise", compact: true) { qcib.refresh() }
        }
    }

    // MARK: - Run

    private var runCard: some View {
        InspectorCard("Run the pilot") {
            if choices.isEmpty {
                Text("No installed model is ready to benchmark.")
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                Text("Open the Model Shop, install a runnable GGUF or MLX model, then return here. An incomplete download or an MTP draft head cannot be benchmarked.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                ShopGhostButton(title: "Open Model Shop", systemImage: "bag.fill") { store.page = .models }
            } else {
                HStack(spacing: 8) {
                    Picker("Model", selection: Binding(get: { selected?.id ?? "" }, set: { selectedID = $0 })) {
                        ForEach(choices) { choice in
                            Text("\(choice.name) · \(choice.detail)").tag(choice.id)
                        }
                    }
                    .labelsHidden()
                    .disabled(qcib.phase.isActive)
                    Spacer(minLength: 8)
                    if qcib.phase.isActive {
                        ShopGhostButton(title: "Stop", systemImage: "stop.fill", tint: theme.critical, compact: true) { qcib.cancel() }
                    } else {
                        ShopGradientButton(
                            title: "Run QCIB",
                            systemImage: "play.fill",
                            enabled: qcib.install.isReady
                                && qcib.dockerState.canStartRun && selected != nil
                        ) {
                            if let selected { qcib.start(choice: selected) }
                        }
                    }
                }
                HStack(spacing: 8) {
                    ShopGhostButton(title: "No-model self-test", systemImage: "checkmark.seal", compact: true,
                                    enabled: qcib.install.isReady && qcib.dockerState.canStartRun && !qcib.phase.isActive) {
                        qcib.startSelfTest()
                    }
                    Text("Applies the reference solutions to check the sandbox and scoring. Not a model result.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let selected {
                    HStack(spacing: 6) {
                        Text("Track A · openai-agent harness")
                        Text("·")
                        Text(selected.installed.repo)
                    }
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
                }
            }

            Divider().overlay(theme.hairline)
            HStack(spacing: 9) {
                if qcib.phase.isActive { ProgressView().controlSize(.small) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(qcib.phase == .idle ? "Ready to run" : qcib.phase.title)
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    Text(qcib.statusLine)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                if qcib.phase != .idle {
                    Text(QCIBStore.clock(qcib.elapsed))
                        .font(theme.fonts.metric)
                        .foregroundStyle(theme.textSecondary)
                }
            }
            if !qcib.runningModel.isEmpty {
                Text("Model · \(qcib.runningModel)")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }
            if !qcib.endpointNote.isEmpty {
                Text("Local endpoint · \(qcib.endpointNote) · no key required")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            Text("Each assignment has a 30-minute limit. QCIB sends a real agentic loop to the local model with list, read, write, run and finish tools. Token and cost metrics are unavailable in this pilot.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Assignments

    private var assignmentsCard: some View {
        InspectorCard("Assignments") {
            ForEach(qcib.assignments) { item in
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: icon(for: item.status))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(statusColor(item.status))
                        .frame(width: 18)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(item.id)
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                .foregroundStyle(theme.textPrimary)
                            ShopBadge(text: item.difficulty,
                                      tint: item.difficulty == "Hard" ? theme.warning : Brand.cyan)
                            if item.repetition > 1 { ShopBadge(text: "rep \(item.repetition)") }
                        }
                        Text(item.title)
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(1)
                        if let error = item.error, !error.isEmpty {
                            Text(error)
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.critical)
                                .lineLimit(2)
                        }
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        if let score = item.score {
                            Text(QCIBStore.score(score))
                                .font(theme.fonts.metric)
                                .foregroundStyle(theme.textPrimary)
                            Text("/ 100")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                        }
                        Text(item.status.capitalized)
                            .font(theme.fonts.caption)
                            .foregroundStyle(statusColor(item.status))
                    }
                }
                if item.id != qcib.assignments.last?.id {
                    Divider().overlay(theme.hairline)
                }
            }
        }
    }

    private func icon(for status: String) -> String {
        switch status {
        case "completed": return "checkmark.circle.fill"
        case "failed": return "exclamationmark.triangle.fill"
        case "running": return "play.circle.fill"
        default: return "circle"
        }
    }

    private func statusColor(_ status: String) -> Color {
        switch status {
        case "completed": return theme.positive
        case "failed": return theme.critical
        case "running": return Brand.cyan
        default: return theme.textTertiary
        }
    }

    // MARK: - Log and footer

    private var logCard: some View {
        InspectorCard("Runner output") {
            ScrollView {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(qcib.log.suffix(80).enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(theme.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                }
            }
            .frame(maxHeight: 190)
        }
    }

    private var footerNote: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 10))
                .foregroundStyle(theme.textTertiary)
            Text("QCIB is an open-source Python benchmark by Quanti AI. This page is a front end to the official qcib command: it writes only QCIB's non-secret configuration and reads QCIB's own reports. No API key is stored or sent.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
