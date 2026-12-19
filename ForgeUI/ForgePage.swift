import SwiftUI

#if canImport(LocalStudioCore)
import LocalStudioCore
#endif

/// The Forge page: Freebuff's direction at the top, the live run in the middle,
/// and every capture that came back from the build. The page never starts work by
/// itself; you press Run.
struct ForgePage: View {
    @EnvironmentObject private var forge: ForgeRunStore
    @Environment(\.studioTheme) private var theme

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: theme.spacing.md) {
                    header
                    ForgeIdeaCard(forge: forge)
                    if proxy.size.width >= 1_060 {
                        HStack(alignment: .top, spacing: theme.spacing.md) {
                            VStack(spacing: theme.spacing.md) {
                                ForgeAssetRail(forge: forge)
                                ForgeActivityFeed(forge: forge)
                            }
                            .frame(width: 294)

                            VStack(spacing: theme.spacing.md) {
                                ForgeRunBoard(forge: forge)
                                ForgeCaptureStrip(forge: forge)
                                ForgeReviewPanel(forge: forge)
                            }
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                        }
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                    } else {
                        VStack(spacing: theme.spacing.md) {
                            ForgeRunBoard(forge: forge)
                            ForgeCaptureStrip(forge: forge)
                            ForgeReviewPanel(forge: forge)
                            ForgeAssetRail(forge: forge)
                            ForgeActivityFeed(forge: forge)
                        }
                    }
                    footnote
                }
                .padding(theme.spacing.lg)
                .frame(maxWidth: 1_200, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.background)
        }
        .environment(\.colorScheme, theme.isDark ? .dark : .light)
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Forge")
                        .font(theme.fonts.pageTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("Freebuff writes the direction and the review. Qwen 4, Flux and Trellis.2 are local stand-ins in this build; every capture comes back before the next asset.")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 12)
                phasePill
            }

            HStack(spacing: 6) {
                ForgeEngineChip(name: "Freebuff", state: "local director", accent: theme.accent)
                ForgeEngineChip(name: "Qwen 4", state: "local builder", accent: Brand.violet)
                ForgeEngineChip(name: "Flux", state: "local stand-in", accent: Brand.magenta)
                ForgeEngineChip(name: "Trellis.2", state: "local stand-in", accent: Brand.cyan)
                ForgeEngineChip(name: "Capture", state: "local render", accent: theme.positive)
                Spacer(minLength: 4)
                Text(forge.progressText)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }

            Text("Local run. The briefs are prepared, and the Freebuff, Qwen 4, Flux and Trellis.2 handoffs are local logic; every PNG, OBJ, score and review is real.")
                .font(.system(size: 10))
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button {
                    primaryAction()
                } label: {
                    Label(primaryTitle, systemImage: primarySymbol)
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
                .disabled(forge.run.phase == .running && forge.run.assets.allSatisfy { $0.status.isTerminal })

                Button {
                    forge.stepOnce()
                } label: {
                    Label("Step", systemImage: "arrow.right.to.line")
                }
                .buttonStyle(.bordered)
                .disabled(forge.isRunning)

                Menu {
                    Section("Direction") {
                        ForEach(ForgeCatalogue.directions) { direction in
                            Button {
                                forge.newRun(directionID: direction.id)
                            } label: {
                                if direction.id == forge.run.direction.id {
                                    Label(direction.title, systemImage: "checkmark")
                                } else {
                                    Text(direction.title)
                                }
                            }
                        }
                    }
                } label: {
                    Label("New direction", systemImage: "sparkles")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .disabled(forge.isRunning)
                .help(forge.isRunning ? "Pause the run before starting a new direction" : "Start a fresh run from one of the authored directions")

                Spacer()

                if forge.isTicking {
                    HStack(spacing: 5) {
                        ProgressView().controlSize(.small)
                        Text("Advancing every step")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    }
                }
                Button("Follow active") {
                    forge.followActiveAsset()
                }
                .buttonStyle(.plain)
                .font(theme.fonts.caption)
                .foregroundStyle(forge.followActive ? theme.textTertiary : theme.accent)
                .disabled(forge.followActive)
            }
        }
    }

    private var phasePill: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(phaseColor)
                .frame(width: 6, height: 6)
                .shadow(color: forge.isRunning ? phaseColor.opacity(0.8) : .clear, radius: 4)
            Text(forge.run.phase.title)
                .font(theme.fonts.captionMedium)
                .foregroundStyle(theme.textSecondary)
            if let score = forge.run.averageScore, forge.run.phase == .complete {
                Text("· \(forgePercent(score))% mean")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(theme.cardBackground, in: Capsule())
        .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
    }

    private var phaseColor: Color {
        switch forge.run.phase {
        case .idle, .paused: return theme.textTertiary
        case .running: return theme.accent
        case .complete: return theme.positive
        case .blocked: return theme.critical
        }
    }

    private var primaryTitle: String {
        switch forge.run.phase {
        case .running: return "Pause"
        case .paused, .blocked: return "Resume"
        case .idle: return "Run pipeline"
        case .complete: return "Run it again"
        }
    }

    private var primarySymbol: String {
        switch forge.run.phase {
        case .running: return "pause.fill"
        case .complete: return "arrow.clockwise"
        default: return "play.fill"
        }
    }

    private func primaryAction() {
        switch forge.run.phase {
        case .running:
            forge.pause()
        case .idle, .paused:
            forge.start()
        case .blocked:
            forge.retryBlocked()
        case .complete:
            forge.newRun(directionID: forge.run.direction.id)
            forge.start()
        }
    }

    private var footnote: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Simulation boundary")
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.7)
                .foregroundStyle(theme.textTertiary)
            Text("Flux and Trellis.2 are not installed in this build. The approved frame, material sheet, proxy mesh and captures are rendered locally from the same form the plan describes, then compared pixel by pixel. That makes the loop and its numbers real, while the model calls are stood in for. The three briefs are prepared art directions; the director, builder, Flux and Trellis.2 handoffs are local logic. The Xenon bridge in Models is the real Qwen-Image and TRELLIS.2 path.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 2)
    }
}
