import AppKit
import SwiftUI

/// QCIB's own report for one session: overall, categories, assignments and the
/// generated HTML report. Nothing on this card is computed by the app.
struct QCIBReportCard: View {
    let report: QCIBReport
    let htmlPath: String
    @Environment(\.studioTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            if report.isMock {
                ShopNoticeBanner(notice: .info("Mock self-test session", "This is a plumbing check, not a model evaluation.")) {}
            }
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Run report")
                        .font(theme.fonts.sectionTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("\(report.model) · \(report.harness)\(report.harnessVersion.isEmpty ? "" : " v\(report.harnessVersion)") · track \(report.track.uppercased()) · \(report.sessionID)")
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textTertiary)
                        .lineLimit(2)
                    Text("Pilot suite \(report.suite) · context \(report.context) · repetition \(report.repetitions)")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                }
                Spacer(minLength: 8)
                if let overall = report.overall {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(QCIBStore.score(overall))
                            .font(.system(size: 36, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(Brand.mint)
                        Text("/ 100 overall")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    }
                }
            }
            HStack(spacing: 8) {
                summaryCell("Assignments", "\(report.completed) / \(report.assignments.count)")
                summaryCell("Hidden tests", "\(report.hiddenPassed) / \(report.hiddenTotal)")
                summaryCell("Runtime", QCIBStore.clock(report.runtimeSeconds))
                summaryCell("Token usage", "Unavailable")
            }
            InspectorCard("Category breakdown") {
                ForEach(report.categories) { category in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(category.name)
                                .font(theme.fonts.bodyMedium)
                                .foregroundStyle(theme.textPrimary)
                            Text("\(Int(category.weight))% weight")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                            Spacer()
                            Text(QCIBStore.score(category.score))
                                .font(theme.fonts.metric)
                                .foregroundStyle(theme.textPrimary)
                        }
                        ShopProgressBar(fraction: category.score / 100)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(category.name), \(Int(category.score)) out of 100, \(Int(category.weight)) percent weight")
                }
                Text("The pilot suite covers nine of QCIB's ten categories. The overall is the weighted mean of the categories that have scores.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(report.suiteLabel.isEmpty
                 ? "Pilot suite — not a definitive ranking."
                 : report.suiteLabel.prefix(1).uppercased() + report.suiteLabel.dropFirst())
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            if !htmlPath.isEmpty {
                ShopGhostButton(title: "Open HTML report", systemImage: "doc.richtext") {
                    NSWorkspace.shared.open(URL(fileURLWithPath: htmlPath))
                }
            }
        }
    }

    private func summaryCell(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title.uppercased())
                .font(.system(size: 8.5, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(theme.textTertiary)
            Text(value)
                .font(theme.fonts.metric)
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }

}
