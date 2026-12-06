import SwiftUI

struct VideoStudioView: View {
    @EnvironmentObject private var features: FeatureStore
    @Environment(\.studioTheme) private var theme
    @State private var promptHeight = ComposerMetrics.minTextHeight
    @State private var pageWidth: CGFloat = 900

    private var selected: VideoProject? { features.selectedVideo }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                if pageWidth < 700 {
                    VStack(spacing: theme.spacing.md) {
                        playerCard
                        storyboardCard
                    }
                } else {
                    HStack(alignment: .top, spacing: theme.spacing.md) {
                        playerCard
                        storyboardCard.frame(width: 268)
                    }
                }
                generateCard
                queue
                Text("The player is a timed storyboard preview: bundled stills, a moving playhead and a slow scale. The shell has no video decoder and does not pretend to render frames.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1_000, alignment: .leading)
            .measurePageWidth(into: $pageWidth)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Video")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("\(features.videos.count) projects · storyboard preview")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.cardBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
            }
            Text("Plan a shot, keep its board and play the timing back. Generation is simulated; the stills are the same bundled illustrations as Image.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var playerCard: some View {
        InspectorCard(selected?.title ?? "Preview") {
            ZStack {
                if let frame = selected?.frames.first {
                    SampleImageView(name: frame.asset, height: 300, corner: theme.corners.card)
                        .scaleEffect(1 + 0.035 * playFraction)
                        .animation(.easeInOut(duration: 0.2), value: features.playhead)
                } else {
                    RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                        .fill(theme.fieldBackground)
                        .frame(height: 300)
                        .overlay(Image(systemName: "film").font(.system(size: 26)).foregroundStyle(theme.textTertiary))
                }
                Button {
                    features.togglePlayback()
                } label: {
                    Image(systemName: features.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 46))
                        .foregroundStyle(theme.textPrimary.opacity(0.92))
                        .shadow(color: .black.opacity(0.45), radius: 10)
                }
                .buttonStyle(.plain)
                .disabled(selected == nil)
                .help(features.isPlaying ? "Pause storyboard" : "Play storyboard")
            }
            .clipShape(RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous))

            HStack(spacing: 8) {
                Text(timecode(features.playhead))
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textSecondary)
                Slider(
                    value: Binding(
                        get: { features.playhead },
                        set: { features.seek(to: $0) }
                    ),
                    in: 0...max(0.1, selected?.duration ?? 6)
                )
                .tint(theme.accent)
                Text(timecode(selected?.duration ?? 6))
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
            }

            if let selected {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(selected.prompt)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(2)
                    Spacer(minLength: 8)
                    Text("\(selected.fps) fps · \(Int(selected.duration)) s")
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textTertiary)
                }
            }
        }
    }

    private var playFraction: Double {
        guard let selected, selected.duration > 0 else { return 0 }
        return features.playhead / selected.duration
    }

    private var storyboardCard: some View {
        InspectorCard("Storyboard") {
            if let selected {
                ForEach(Array(selected.frames.enumerated()), id: \.element.id) { index, frame in
                    HStack(spacing: 8) {
                        SampleImageView(name: frame.asset, height: 44, corner: 6)
                            .frame(width: 72)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(frame.caption)
                                .font(theme.fonts.captionMedium)
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(1)
                            Text("shot \(index + 1) · \(timecode(frame.seconds))")
                                .font(theme.fonts.captionMono)
                                .foregroundStyle(theme.textTertiary)
                        }
                        Spacer(minLength: 0)
                    }
                }
                Text("\(selected.frames.count) frames · staged for review")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            } else {
                Text("Select a project to see its board.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textTertiary)
            }
        }
    }

    private var generateCard: some View {
        InspectorCard("New shot") {
            ZStack(alignment: .topLeading) {
                if features.videoPrompt.isEmpty {
                    Text("Describe the shot and its camera move")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textTertiary)
                        .padding(ComposerMetrics.placeholderPadding)
                }
                ComposerField(text: $features.videoPrompt, height: $promptHeight, theme: theme)
                    .frame(height: promptHeight)
            }
            .padding(ComposerMetrics.outerPadding)
            .background(theme.fieldBackground)
            .clipShape(RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                    .strokeBorder(theme.chromeBorder, lineWidth: 1)
            )

            HStack(spacing: 14) {
                HStack(spacing: 6) {
                    Text("Length")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                    Slider(
                        value: Binding(
                            get: { features.videoDuration },
                            set: { features.videoDuration = ($0 / 2).rounded() * 2 }
                        ),
                        in: 2...12,
                        step: 1
                    )
                    .frame(maxWidth: 130)
                    Text("\(Int(features.videoDuration)) s")
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textPrimary)
                }
                Picker("FPS", selection: $features.videoFPS) {
                    Text("24").tag(24)
                    Text("30").tag(30)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 94)
                Spacer()
                if features.videoRunning {
                    ProgressView().controlSize(.small)
                    Text("Storyboarding \(Int(features.videoProgress * 100))%")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                    Button("Stop") { features.stopVideo() }
                        .controlSize(.small)
                } else {
                    Button {
                        features.generateVideo()
                    } label: {
                        Label("Generate board", systemImage: "film")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.accent)
                    .disabled(features.videoPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }

            if features.videoRunning {
                ProgressView(value: features.videoProgress)
                    .progressViewStyle(.linear)
                    .tint(theme.accent)
            }
        }
    }

    private var queue: some View {
        InspectorCard("Projects") {
            ForEach(features.videos) { video in
                Button {
                    features.selectVideo(video.id)
                    features.seek(to: 0)
                } label: {
                    HStack(spacing: 10) {
                        SampleImageView(name: video.frames.first?.asset ?? "image-ridge", height: 36, corner: 5)
                            .frame(width: 58)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(video.title)
                                .font(theme.fonts.bodyMedium)
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(1)
                            Text("\(video.frames.count) shots · \(video.fps) fps · \(Int(video.duration)) s")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                        }
                        Spacer()
                        if video.id == features.selectedVideoID {
                            Text("selected")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.accent)
                        }
                        Text("Ready")
                            .font(theme.fonts.captionMono)
                            .foregroundStyle(theme.textTertiary)
                    }
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func timecode(_ seconds: Double) -> String {
        let whole = Int(seconds)
        let frames = Int((seconds - Double(whole)) * Double(selected?.fps ?? 24))
        return String(format: "%02d:%02d", whole, frames)
    }
}
