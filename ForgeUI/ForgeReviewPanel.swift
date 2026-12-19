import SwiftUI

#if canImport(LocalStudioCore)
import LocalStudioCore
#endif

/// Freebuff's verdict, measured against the approved frame. The guidance here is
/// editable only while the runner is paused; otherwise Qwen 4 is already applying it.
struct ForgeReviewPanel: View {
    @ObservedObject var forge: ForgeRunStore
    @Environment(\.studioTheme) private var theme
    /// Kept local so a keystroke redraws this panel, not the whole run page.
    @State private var draft = ""

    private var asset: ForgeAsset? { forge.selectedAsset }
    private var review: ForgeReview? { asset?.review }

    var body: some View {
        InspectorCard("Review") {
            if let asset, let review {
                content(asset, review)
            } else {
                emptyState
            }
        }
        .onAppear { draft = forge.guidanceDraft }
        .onChange(of: forge.guidanceDraft) { value in draft = value }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("The first review appears after the capture step.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
            if let step = forge.activeStep {
                Text("Now: \(step.kind.title)")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            Text("Freebuff measures silhouette coverage, proportions, palette, edge density and trim colour from the frames. Nothing is typed in as a score.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func content(_ asset: ForgeAsset, _ review: ForgeReview) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            header(asset, review)
            comparison(review)
            metrics(review.metrics)
            findings(review)
            attemptHistory
            notes(asset, review)
        }
    }

    private func header(_ asset: ForgeAsset, _ review: ForgeReview) -> some View {
        HStack(alignment: .center, spacing: 7) {
            Text("Attempt \(review.attempt)")
                .font(theme.fonts.sectionTitle)
                .foregroundStyle(theme.textPrimary)
            ForgePill(review.verdict.title, tone: forgeTone(review.verdict), filled: true)
            Spacer(minLength: 4)
            Text("\(forgePercent(review.score))")
                .font(theme.fonts.metricLarge)
                .foregroundStyle(scoreColor(review.score))
            Text("%")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .padding(.leading, -3)
        }
        .help("Measured against the approved frame, not against the previous attempt")
    }

    private func comparison(_ review: ForgeReview) -> some View {
        HStack(alignment: .top, spacing: 7) {
            ForgeThumbnail(
                store: forge,
                path: review.referencePath,
                height: 186,
                caption: "Approved frame"
            )
            .frame(maxWidth: .infinity)

            ForgeThumbnail(
                store: forge,
                path: review.capturePath,
                height: 186,
                caption: review.captureLabel
            )
            .frame(maxWidth: .infinity)
        }
    }

    private func metrics(_ metrics: ForgeMetrics) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                ForgeSectionLabel("Measured")
                Spacer()
                Text("target")
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textTertiary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 226), spacing: 12)], alignment: .leading, spacing: 7) {
                ForgeMetricBar(
                    label: "Silhouette",
                    value: String(format: "%.1f%% vs %.1f%%", metrics.coverage * 100, metrics.referenceCoverage * 100),
                    fraction: metrics.coverageMatch
                )
                ForgeMetricBar(
                    label: "Proportions",
                    value: String(format: "%.2f : 1 vs %.2f : 1", metrics.aspect, metrics.referenceAspect),
                    fraction: metrics.aspectMatch
                )
                ForgeMetricBar(
                    label: "Palette",
                    value: String(format: "Δ %.3f", metrics.paletteDistance),
                    fraction: metrics.paletteMatch
                )
                ForgeMetricBar(
                    label: "Edges",
                    value: String(format: "%.3f vs %.3f", metrics.edgeDensity, metrics.referenceEdgeDensity),
                    fraction: metrics.edgeMatch
                )
                ForgeMetricBar(
                    label: "Trim",
                    value: String(format: "Δ %.3f", metrics.materialDistance),
                    fraction: metrics.materialMatch
                )
            }
        }
    }

    private func findings(_ review: ForgeReview) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ForgeSectionLabel("Findings")
                Spacer()
                Text("\(review.findings.count)")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(theme.textTertiary)
            }
            if review.findings.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(theme.positive)
                    Text("The capture matched the sheet. No blocking or major notes.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                }
            } else {
                ForEach(review.findings) { finding in
                    findingRow(finding)
                }
            }
        }
    }

    private func findingRow(_ finding: ForgeFinding) -> some View {
        HStack(alignment: .top, spacing: 7) {
            RoundedRectangle(cornerRadius: 1)
                .fill(toneColor(forgeTone(finding.severity)))
                .frame(width: 2)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    ForgePill(finding.severity.title, tone: forgeTone(finding.severity))
                    Text(finding.title)
                        .font(theme.fonts.captionMedium)
                        .foregroundStyle(theme.textPrimary)
                }
                Text(finding.detail)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Fix · \(finding.fix)")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var attemptHistory: some View {
        if let asset = forge.selectedAsset, asset.reviews.count > 1 {
            VStack(alignment: .leading, spacing: 4) {
                ForgeSectionLabel("Attempt history")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(asset.reviews) { attempt in
                            ForgePill(
                                "a\(attempt.attempt) · \(forgePercent(attempt.score))%",
                                tone: forgeTone(attempt.verdict)
                            )
                        }
                    }
                }
            }
        }
    }

    private func notes(_ asset: ForgeAsset, _ review: ForgeReview) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ForgeSectionLabel("Notes to Qwen 4")
                Spacer()
                if forge.canSendNotes {
                    Text("editable while paused")
                        .font(.system(size: 9))
                        .foregroundStyle(theme.textTertiary)
                }
            }

            if let queued = asset.queuedNotes {
                Text("Held for Qwen 4's next critique: \(queued)")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if forge.canSendNotes {
                Text("Your notes replace the critique. The measured fixes above still drive the rebuild.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)

                ForgeNotesEditor(text: $draft, theme: theme)
                    .frame(minHeight: 92, maxHeight: 138)
                    .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                            .strokeBorder(theme.chromeBorder, lineWidth: 1)
                            .allowsHitTesting(false)
                    )

                HStack(spacing: 7) {
                    Button {
                        forge.sendNotes(draft)
                    } label: {
                        Label("Send notes", systemImage: "paperplane.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.accent)
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Button("Accept anyway") {
                        forge.acceptOverride()
                    }
                    .buttonStyle(.bordered)

                    Spacer()
                    Text("attempt \(asset.attempt) of \(asset.maxAttempts)")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(theme.textTertiary)
                }
            } else {
                Text(review.guidance)
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .padding(7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.fieldBackground.opacity(0.7), in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                            .strokeBorder(theme.hairline, lineWidth: 1)
                    )

                HStack(spacing: 7) {
                    if asset.queuedNotes != nil {
                        Text("Your notes are held for the next critique; this rebuild keeps the measured patch.")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    } else if forge.isRunning {
                        Text(review.verdict == .needsWork
                            ? "Qwen 4 has your notes; the measured fixes are being applied now."
                            : "The director is still reviewing.")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    } else if review.verdict == .needsWork {
                        Text(asset.id == forge.run.activeAsset?.id
                            ? "Paused. Resume to send this automatically, or pause-then-edit above."
                            : "Only the active build can take notes. Select its row in the queue.")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    } else if review.verdict == .blocked {
                        Text("Held for you. Retry this asset to send it back to Qwen 4.")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    }
                    Spacer()
                    if !forge.isRunning && asset.status != .accepted {
                        Button("Retry this asset") {
                            forge.retrySelected()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    if !forge.isRunning {
                        Button("Resume") {
                            forge.start()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(theme.accent)
                        .controlSize(.small)
                        .disabled(forge.run.phase == .complete)
                    }
                }
            }
        }
    }

    private func scoreColor(_ score: Double) -> Color {
        if score >= 0.90 { return theme.positive }
        if score >= 0.75 { return theme.warning }
        return theme.critical
    }

    private func toneColor(_ tone: ForgePillTone) -> Color {
        tone.color(theme)
    }
}
