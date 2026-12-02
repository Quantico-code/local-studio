import LocalStudioCore
import SwiftUI

/// One hardware presentation used by both the Inspector (compact) and the Debug page
/// (full). Every value carries its source, so the same number cannot be labelled two
/// different ways on two pages.
struct HardwareCard: View {
    enum Detail: Equatable {
        case compact
        case full
    }

    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme
    let detail: Detail

    var body: some View {
        InspectorCard("This Mac") {
            if let snapshot = environment.snapshot {
                Text(snapshot.displaySummary)
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                Divider().overlay(theme.hairline)
                ForEach(rows(for: snapshot)) { row in
                    MetricRow(label: row.label, value: row.value, source: row.source)
                }
            } else {
                Text("Scanning this Mac…")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private func rows(for snapshot: HardwareSnapshot) -> [HardwareRow] {
        var rows: [HardwareRow] = []

        if detail == .full {
            rows.append(HardwareRow(label: "Model", value: snapshot.modelIdentifier, source: .measured))
            rows.append(HardwareRow(label: "Chip", value: snapshot.chipName, source: .measured))
            rows.append(HardwareRow(label: "CPU cores", value: "\(snapshot.cpuCores)", source: .measured))
            rows.append(
                HardwareRow(
                    label: "GPU cores",
                    value: snapshot.gpuCores.map(String.init) ?? "—",
                    source: snapshot.gpuCores == nil ? nil : .measured
                )
            )
        }

        rows.append(
            HardwareRow(
                label: "Memory",
                value: ByteFormatting.string(bytes: snapshot.totalMemoryBytes),
                source: .measured
            )
        )
        rows.append(
            HardwareRow(
                label: "Bandwidth",
                value: HardwareFormatting.bandwidth(snapshot.memoryBandwidthGBps),
                source: .estimated
            )
        )
        rows.append(
            HardwareRow(
                label: "Metal limit",
                value: HardwareFormatting.bytes(snapshot.metalRecommendedWorkingSetBytes),
                source: .measured
            )
        )
        rows.append(
            HardwareRow(
                label: "GPU wired limit",
                value: snapshot.gpuWiredLimitIsCustom
                    ? HardwareFormatting.bytes(snapshot.gpuWiredLimitBytes)
                    : "macOS default",
                source: snapshot.gpuWiredLimitIsCustom ? .measured : nil
            )
        )

        if detail == .full {
            rows.append(HardwareRow(label: "OS", value: snapshot.macOSVersion, source: .measured))
            rows.append(
                HardwareRow(
                    label: "Apple silicon",
                    value: snapshot.isAppleSilicon ? "yes" : "no",
                    source: .measured
                )
            )
            rows.append(
                HardwareRow(
                    label: "Disk",
                    value: "\(ByteFormatting.string(bytes: snapshot.freeDiskBytes)) free of "
                        + ByteFormatting.string(bytes: snapshot.totalDiskBytes),
                    source: .measured
                )
            )
        }

        return rows
    }
}

private struct HardwareRow: Identifiable {
    var id: String { label }
    let label: String
    let value: String
    let source: MetricSource?
}
