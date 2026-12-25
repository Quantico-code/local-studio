import SwiftUI

extension MachineInfo {
    /// Byte label for the shop. Zero means "unknown", not "0 bytes".
    static func shopBytes(_ bytes: Int64) -> String {
        bytes > 0 ? Self.bytes(UInt64(bytes)) : "—"
    }
}

struct ShopBadge: View {
    let text: String
    var tint: Color?
    @Environment(\.studioTheme) private var theme

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 8.5, weight: .bold))
            .tracking(0.5)
            .foregroundStyle(tint ?? theme.textSecondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2.5)
            .background((tint ?? theme.textSecondary).opacity(0.12), in: Capsule())
            .lineLimit(1)
            .fixedSize()
    }
}

struct EnginePill: View {
    let engine: ShopEngine
    @Environment(\.studioTheme) private var theme

    var body: some View {
        let color = Color(studioHex: engine.accentHex)
        HStack(spacing: 4) {
            Image(systemName: engine.symbol)
                .font(.system(size: 8.5, weight: .bold))
            Text(engine.rawValue)
                .font(.system(size: 9.5, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2.5)
        .background(color.opacity(0.13), in: Capsule())
        .lineLimit(1)
        .fixedSize()
    }
}

/// The shop's Get call to action: the Quanti mint → cyan → blue gradient.
struct ShopGradientButton: View {
    let title: String
    var systemImage: String?
    var compact = false
    var enabled = true
    let action: () -> Void
    @Environment(\.studioTheme) private var theme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: compact ? 10 : 11, weight: .bold))
                }
                Text(title)
                    .font(.system(size: compact ? 11 : 12.5, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(enabled ? Brand.deepInk : theme.textTertiary)
            .padding(.horizontal, compact ? 10 : 14)
            .padding(.vertical, compact ? 5 : 7)
            .background(
                LinearGradient(
                    colors: enabled ? [Brand.mint, Brand.cyan, Brand.violet] : [theme.fieldBackground, theme.fieldBackground],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(Color.white.opacity(enabled ? 0.28 : 0), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .help(title)
    }
}

struct ShopGhostButton: View {
    let title: String
    var systemImage: String?
    var tint: Color?
    var compact = false
    var enabled = true
    let action: () -> Void
    @Environment(\.studioTheme) private var theme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: compact ? 9 : 10, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: compact ? 10.5 : 12, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(tint ?? theme.textSecondary)
            .padding(.horizontal, compact ? 8 : 11)
            .padding(.vertical, compact ? 4.5 : 6)
            .background(theme.fieldBackground.opacity(0.85), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(theme.chromeBorder, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.55)
        .help(title)
    }
}

struct ShopProgressBar: View {
    let fraction: Double
    @Environment(\.studioTheme) private var theme

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(theme.fieldBackground)
                Capsule()
                    .fill(LinearGradient(colors: [Brand.mint, Brand.cyan, Brand.violet], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(4, proxy.size.width * min(1, max(0, fraction))))
            }
        }
        .frame(height: 5)
    }
}

struct ShopSectionHeader: View {
    let title: String
    var subtitle: String?
    var trailing: String?
    @Environment(\.studioTheme) private var theme

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(theme.fonts.sectionTitle)
                    .foregroundStyle(theme.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            if let trailing {
                Text(trailing)
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
            }
        }
    }
}

struct ShopNoticeBanner: View {
    let notice: ShopNotice
    let onDismiss: () -> Void
    @Environment(\.studioTheme) private var theme

    var body: some View {
        let tint = notice.isError ? theme.critical : theme.positive
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: notice.isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 2) {
                Text(notice.title)
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                Text(notice.detail)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(theme.textTertiary)
                    .padding(4)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Dismiss")
        }
        .padding(10)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(tint.opacity(0.35), lineWidth: 1)
        )
    }
}

/// One transfer in the Transfers list, with a real progress bar and Cancel.
struct ShopTransferRow: View {
    let download: ShopDownload
    @ObservedObject private var shop = ShopStore.shared
    @Environment(\.studioTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                EnginePill(engine: download.engine)
                Text(download.name)
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                Text(download.variant.label)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if download.state.isActive {
                    Button("Cancel") { shop.cancelDownload(download) }
                        .buttonStyle(.borderless)
                        .font(theme.fonts.captionMedium)
                        .foregroundStyle(theme.critical)
                } else {
                    Button {
                        shop.dismissDownload(download)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(theme.textTertiary)
                            .padding(3)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Dismiss")
                }
            }
            if download.state.isActive, let fraction = download.fraction {
                ShopProgressBar(fraction: fraction)
            }
            HStack(spacing: 6) {
                if download.state.isActive, download.fraction == nil {
                    ProgressView().controlSize(.mini)
                }
                Text(download.status)
                    .font(theme.fonts.caption)
                    .foregroundStyle(download.state == .failed ? theme.critical : theme.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: 6)
                if download.state.isActive {
                    if download.engine == .ollama {
                        Text(download.fraction.map { "\(Int($0 * 100))%" } ?? "…")
                            .font(theme.fonts.captionMono)
                            .foregroundStyle(theme.textTertiary)
                    } else {
                        Text(byteSummary)
                            .font(theme.fonts.captionMono)
                            .foregroundStyle(theme.textTertiary)
                            .lineLimit(1)
                    }
                }
            }
            if let message = download.message, !message.isEmpty {
                Text(message)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(download.state == .failed ? theme.critical.opacity(0.4) : theme.chromeBorder, lineWidth: 1)
        )
    }

    private var byteSummary: String {
        var text = "\(MachineInfo.shopBytes(download.received)) of \(MachineInfo.shopBytes(download.total))"
        if download.speed > 0 { text += " · \(MachineInfo.shopBytes(Int64(download.speed)))/s" }
        return text
    }
}

/// The Get button plus live state for one product. Used on hero cards, shelf
/// cards, search rows and the product sheet.
struct ShopGetControl: View {
    let product: ShopProduct
    var compact = false
    var detailsTitle = "Details"
    var onOpen: (() -> Void)?

    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var harness: HarnessStore
    @ObservedObject private var shop = ShopStore.shared
    @Environment(\.studioTheme) private var theme

    var body: some View {
        Group {
            if product.gated {
                ShopGhostButton(title: "Request access", systemImage: "lock", compact: compact) { onOpen?() }
            } else if let model = shop.installedModel(for: product) {
                HStack(spacing: 6) {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Installed · \(String(model.variantLabel.prefix(18)))")
                            .lineLimit(1)
                    }
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.positive)
                    if let onOpen {
                        ShopGhostButton(title: detailsTitle, compact: compact, action: onOpen)
                    }
                }
            } else if let download = shop.activeDownload(for: product) {
                HStack(spacing: 5) {
                    ProgressView().controlSize(.small)
                    Text(download.fraction.map { "\(Int($0 * 100))%" } ?? "Downloading…")
                        .font(theme.fonts.captionMedium)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(1)
                }
            } else if shop.isPreparing(product) {
                HStack(spacing: 5) {
                    ProgressView().controlSize(.small)
                    Text("Checking files…")
                        .font(theme.fonts.captionMedium)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(1)
                }
            } else {
                HStack(spacing: 6) {
                    ShopGradientButton(title: "Get", systemImage: "arrow.down.circle.fill", compact: compact) {
                        shop.quickGet(product, harness: harness, store: store)
                    }
                    if let onOpen {
                        ShopGhostButton(title: detailsTitle, compact: compact, action: onOpen)
                    }
                }
            }
        }
    }
}
