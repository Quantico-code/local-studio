import AppKit
import Foundation

/// Local simulations for the feature pages. Everything is driven by timers on the
/// main run loop, so a stopped app leaves nothing running and no work is sent
/// anywhere. Each completion writes a line to the shell's event log.
extension FeatureStore {
    // MARK: - Image

    func generateImage() {
        let prompt = imagePrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !imageRunning else { return }
        imageRunning = true
        imageProgress = 0
        imageTimer?.invalidate()
        let started = Date()
        let timer = Timer(timeInterval: 0.04, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            let elapsed = Date().timeIntervalSince(started)
            self.imageProgress = min(1, elapsed / 2.2)
            if self.imageProgress >= 1 {
                timer.invalidate()
                self.finishImageGeneration(prompt: prompt, seconds: elapsed)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        imageTimer = timer
        PreviewStore.shared.log("image · sampling \(imageStyle.lowercased()) at \(imageSteps) steps")
    }

    func stopImage() {
        imageTimer?.invalidate()
        imageTimer = nil
        imageRunning = false
        imageProgress = 0
        PreviewStore.shared.log("image · stopped")
    }

    private func finishImageGeneration(prompt: String, seconds: Double) {
        let asset = FeaturedSamples.assets[images.count % FeaturedSamples.assets.count]
        let image = GalleryImage(
            id: UUID(),
            prompt: prompt,
            seed: imageSeed,
            steps: imageSteps,
            aspect: imageAspect,
            style: imageStyle,
            negative: imageNegative.trimmingCharacters(in: .whitespacesAndNewlines),
            asset: asset,
            createdAt: Date()
        )
        images.insert(image, at: 0)
        selectedImageID = image.id
        imageSeed += 37
        imageRunning = false
        imageProgress = 1
        imageGenerationSeconds.append(seconds)
        if imageGenerationSeconds.count > 20 { imageGenerationSeconds.removeFirst(imageGenerationSeconds.count - 20) }
        PreviewStore.shared.log("image · finished \(imageAspect) sample in 2.2 s (1024 long edge)")
    }

    // MARK: - Video

    func generateVideo() {
        let prompt = videoPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !videoRunning else { return }
        videoRunning = true
        videoProgress = 0
        videoTimer?.invalidate()
        let started = Date()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            let elapsed = Date().timeIntervalSince(started)
            self.videoProgress = min(1, elapsed / 3.0)
            if self.videoProgress >= 1 {
                timer.invalidate()
                self.finishVideoGeneration(prompt: prompt)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        videoTimer = timer
        PreviewStore.shared.log("video · storyboarding \(Int(videoDuration)) s at \(videoFPS) fps")
    }

    func stopVideo() {
        videoTimer?.invalidate()
        videoTimer = nil
        videoRunning = false
        videoProgress = 0
        PreviewStore.shared.log("video · stopped")
    }

    private func finishVideoGeneration(prompt: String) {
        let count = FeaturedSamples.assets.count
        let offset = videos.count % count
        let frames = (0..<4).map { index in
            VideoFrame(
                id: UUID(),
                asset: FeaturedSamples.assets[(index + offset) % count],
                caption: ["Establish the scene", "Introduce the figure", "Hold the mood", "Cut away"][index],
                seconds: videoDuration * Double(index) / 3
            )
        }
        let project = VideoProject(
            id: UUID(),
            title: String(prompt.prefix(42)),
            prompt: prompt,
            duration: videoDuration,
            fps: videoFPS,
            frames: frames
        )
        videos.insert(project, at: 0)
        selectedVideoID = project.id
        playhead = 0
        videoRunning = false
        videoProgress = 1
        PreviewStore.shared.log("video · storyboard ready (no video decoder in the shell)")
    }

    func selectVideo(_ id: UUID) {
        if isPlaying {
            playbackTimer?.invalidate()
            playbackTimer = nil
            isPlaying = false
        }
        selectedVideoID = id
        playhead = 0
    }

    func togglePlayback() {
        guard let video = selectedVideo else { return }
        if isPlaying {
            playbackTimer?.invalidate()
            playbackTimer = nil
            isPlaying = false
            return
        }
        isPlaying = true
        if playhead >= video.duration { playhead = 0 }
        let timer = Timer(timeInterval: 0.08, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            guard let current = self.selectedVideo else {
                timer.invalidate()
                self.isPlaying = false
                return
            }
            self.playhead += 0.08
            if self.playhead >= current.duration {
                self.playhead = current.duration
                self.isPlaying = false
                timer.invalidate()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        playbackTimer = timer
    }

    func seek(to value: Double) {
        guard let video = selectedVideo else { return }
        playhead = min(max(0, value), video.duration)
    }
}
