import AppKit
import SwiftUI

struct HelpView: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme
    @State private var zoomed: HelpZoom?

    private var selectedID: String { store.helpTopic }

    private var topic: HelpTopic {
        HelpLibrary.topics.first(where: { $0.id == selectedID }) ?? HelpLibrary.topics[0]
    }

    private var nextTopic: HelpTopic? {
        guard let index = HelpLibrary.topics.firstIndex(where: { $0.id == topic.id }),
              index + 1 < HelpLibrary.topics.count else { return nil }
        return HelpLibrary.topics[index + 1]
    }

    private var topicNumber: Int {
        (HelpLibrary.topics.firstIndex(where: { $0.id == topic.id }) ?? 0) + 1
    }

    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: theme.spacing.lg) {
                header
                if proxy.size.width >= 720 {
                    HStack(alignment: .top, spacing: theme.spacing.lg) {
                        topicIndex
                        detail
                    }
                } else {
                    compactPicker
                    detail
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1_200, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .sheet(item: $zoomed) { shot in
            VStack(spacing: 0) {
                HStack {
                    Text(shot.caption)
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    Button("Close") { zoomed = nil }
                        .keyboardShortcut(.cancelAction)
                }
                .padding(theme.spacing.md)
                Divider()
                if let image = HelpAssets.image(shot.name) {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(theme.spacing.md)
                }
            }
            .frame(minWidth: 900, minHeight: 620)
            .background(theme.contentBackground)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text("Help")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("\(HelpLibrary.topics.count) topics · \(HelpLibrary.topics.reduce(0) { $0 + $1.steps.count }) steps")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
            }
            Text("A visual tour of every page in Quanti AI. Pick a topic, then use Open page to try it.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var topicIndex: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                ForEach(HelpGroup.allCases) { group in
                    groupBlock(group)
                }
            }
            .padding(.bottom, theme.spacing.sm)
        }
        .frame(width: 236, alignment: .leading)
    }

    @ViewBuilder
    private func groupBlock(_ group: HelpGroup) -> some View {
        let items = HelpLibrary.topics.filter { $0.group == group }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text(group.rawValue.uppercased())
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 2)
                ForEach(items) { item in
                    topicRow(item)
                }
            }
        }
    }

    private func topicRow(_ item: HelpTopic) -> some View {
        Button {
            store.helpTopic = item.id
        } label: {
            HStack(spacing: 8) {
                Image(systemName: item.icon)
                    .font(.system(size: 11, weight: .medium))
                    .frame(width: 16)
                    .foregroundStyle(item.id == topic.id ? theme.accent : theme.textTertiary)
                Text(item.title)
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(item.id == topic.id ? theme.textPrimary : theme.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                item.id == topic.id ? theme.selectedBackground : Color.clear,
                in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var compactPicker: some View {
        HStack(spacing: 8) {
            Text("TOPIC")
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(theme.textTertiary)
            Menu {
                ForEach(HelpGroup.allCases) { group in
                    menuGroup(group)
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: topic.icon)
                        .font(.system(size: 11, weight: .medium))
                    Text(topic.title)
                        .font(theme.fonts.bodyMedium)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                }
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                        .strokeBorder(theme.chromeBorder, lineWidth: 1)
                )
            }
            .menuStyle(.borderlessButton)
            Spacer()
            Text("\(topicNumber) of \(HelpLibrary.topics.count)")
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textTertiary)
        }
    }

    @ViewBuilder
    private func menuGroup(_ group: HelpGroup) -> some View {
        let items = HelpLibrary.topics.filter { $0.group == group }
        if !items.isEmpty {
            Section(group.rawValue) {
                ForEach(items) { item in
                    Button(item.title) { store.helpTopic = item.id }
                }
            }
        }
    }

    private var detail: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                HStack {
                    Text(topic.group.rawValue.uppercased())
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(theme.accent)
                    Spacer()
                    Text("\(topicNumber) of \(HelpLibrary.topics.count)")
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textTertiary)
                }
                Text(topic.title)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                Text(topic.subtitle)
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let image = topic.image {
                    screenshot(image, caption: topic.imageCaption ?? "Quanti AI · 1320 × 805")
                }
                if let secondary = topic.secondaryImage {
                    screenshot(secondary, caption: topic.secondaryCaption ?? "Quanti AI")
                }
                Text(topic.summary)
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                actions

                Text("Walkthrough")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(topic.steps.enumerated()), id: \.offset) { index, step in
                        stepRow(index + 1, step)
                    }
                }

                tipView
            }
            .padding(.bottom, theme.spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .id(topic.id)
    }

    private func stepRow(_ number: Int, _ step: HelpStep) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(theme.accent)
                .frame(width: 20, height: 20)
                .background(theme.accent.opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(step.title)
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                Text(step.detail)
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func screenshot(_ name: String, caption: String) -> some View {
        Button {
            zoomed = HelpZoom(name: name, caption: caption)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                Group {
                    if let image = HelpAssets.image(name) {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: topic.icon)
                                .font(.system(size: 26, weight: .light))
                                .foregroundStyle(theme.textTertiary)
                            Text("Screenshot unavailable")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 180)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: 400)
                .background(theme.fieldBackground)
                .clipShape(RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                        .strokeBorder(theme.chromeBorder, lineWidth: 1)
                )
                Text(caption + " · click to enlarge")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
        }
        .buttonStyle(.plain)
        .help("Click to enlarge")
    }

    private var tipView: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lightbulb")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(theme.accent)
            Text(topic.tip)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .background(
            theme.accent.opacity(0.07),
            in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.accent.opacity(0.18), lineWidth: 1)
        )
    }

    private var actions: some View {
        HStack(spacing: 8) {
            if let page = topic.page {
                Button {
                    store.page = page
                } label: {
                    Label("Open \(page.title)", systemImage: "arrow.up.right")
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
            }
            if topic.id == "settings" {
                Button {
                    openSettings()
                } label: {
                    Label("Open Settings", systemImage: "gear")
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
            }
            if let next = nextTopic {
                Button {
                    store.helpTopic = next.id
                } label: {
                    Label("Next: \(next.title)", systemImage: "arrow.right")
                }
                .buttonStyle(.bordered)
            }
            Spacer()
        }
        .padding(.top, 2)
    }

    private func openSettings() {
        if NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil) { return }
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }
}

private struct HelpZoom: Identifiable {
    let id = UUID()
    let name: String
    let caption: String
}

private enum HelpAssets {
    static var cache: [String: NSImage] = [:]

    static func image(_ name: String) -> NSImage? {
        if let cached = cache[name] { return cached }
        guard let url = Bundle.main.url(forResource: name, withExtension: "jpg", subdirectory: "Help"),
              let image = NSImage(contentsOf: url) else { return nil }
        cache[name] = image
        return image
    }
}
