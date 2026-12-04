import AppKit
import Foundation

/// Local simulations for the feature pages. Everything is driven by timers on the
/// main run loop, so a stopped app leaves nothing running and no work is sent
/// anywhere. Each completion writes a line to the shell's event log.
extension FeatureStore {
    // MARK: - Knowledge

    func reindex() {
        guard !knowledgeIndexing else { return }
        knowledgeIndexing = true
        knowledgeIndexProgress = 0
        let started = Date()
        knowledgeTimer?.invalidate()
        let timer = Timer(timeInterval: 0.06, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            let elapsed = Date().timeIntervalSince(started)
            self.knowledgeIndexProgress = min(1, elapsed / 1.8)
            if self.knowledgeIndexProgress >= 1 {
                timer.invalidate()
                self.knowledgeIndexing = false
                for index in self.documents.indices {
                    self.documents[index].indexed = true
                    self.documents[index].progress = 1
                }
                PreviewStore.shared.log("knowledge · reindexed \(self.documents.count) documents")
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        knowledgeTimer = timer
    }

    func importDocument(from url: URL) {
        let values = try? url.resourceValues(forKeys: [.fileSizeKey])
        let bytes = values?.fileSize ?? 0
        var text = ""
        if ["txt", "md", "markdown", "csv", "json", "swift"].contains(url.pathExtension.lowercased()),
           let contents = try? String(contentsOf: url, encoding: .utf8) {
            text = String(contents.prefix(40_000))
        }
        let chunks = Self.chunks(from: text, fallbackName: url.lastPathComponent)
        let document = KnowledgeDocument(
            id: UUID(),
            name: url.lastPathComponent,
            kind: url.pathExtension.isEmpty ? "File" : url.pathExtension.uppercased(),
            pages: 1,
            bytes: bytes,
            chunks: chunks,
            indexed: false,
            progress: 0
        )
        documents.insert(document, at: 0)
        selectedDocID = document.id
        knowledgeQuery = ""
        PreviewStore.shared.log("knowledge · imported \(url.lastPathComponent) (\(chunks.count) chunks)")
    }

    static func chunks(from text: String, fallbackName: String) -> [KnowledgeChunk] {
        guard !text.isEmpty else {
            return [
                KnowledgeChunk(
                    id: UUID(),
                    heading: "Imported file",
                    page: 1,
                    text: "This file was imported, but its text was not read by the shell. Supported text types are txt, md, csv, json and swift."
                )
            ]
        }
        let paragraphs = text
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let sections = paragraphs.isEmpty ? [text] : paragraphs
        return sections.prefix(12).enumerated().map { index, paragraph in
            KnowledgeChunk(
                id: UUID(),
                heading: Self.heading(from: paragraph, fallback: "Section \(index + 1)"),
                // The shell cannot read a real page count from a plain-text
                // file, so imports cite page 1 instead of inventing pages.
                page: 1,
                text: String(paragraph.prefix(1_200))
            )
        }
    }

    private static func heading(from paragraph: String, fallback: String) -> String {
        if let first = paragraph.components(separatedBy: .newlines).first {
            let trimmed = first.trimmingCharacters(in: CharacterSet(charactersIn: "# ").union(.whitespaces))
            if trimmed.count > 2, trimmed.count < 60 {
                return trimmed
            }
        }
        return fallback
    }

    /// Search results over indexed chunks; each carries its document and page.
    func knowledgeHits() -> [(document: KnowledgeDocument, chunk: KnowledgeChunk)] {
        let query = knowledgeQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        var hits: [(KnowledgeDocument, KnowledgeChunk)] = []
        for document in documents where document.indexed {
            for chunk in document.chunks {
                let haystack = chunk.heading + " " + chunk.text
                if haystack.localizedCaseInsensitiveContains(query) {
                    hits.append((document, chunk))
                }
            }
        }
        return hits
    }

    // MARK: - Missions

    func startMission() {
        guard let id = selectedMissionID, let index = missions.firstIndex(where: { $0.id == id }) else { return }
        if missions[index].state == .complete { return }
        if missions[index].steps.contains(where: { $0.status == .blocking }) {
            missions[index].state = .waiting
            return
        }
        if !missions[index].steps.contains(where: { $0.status == .running }),
           let next = missions[index].steps.firstIndex(where: { $0.status == .queued }) {
            missions[index].steps[next].status = .running
        }
        pauseActiveMission(except: missions[index].id)
        missions[index].state = .running
        missions[index].started = missions[index].started ?? Date()
        startMissionTimer(for: missions[index].id)
        PreviewStore.shared.log("missions · started \(missions[index].title)")
    }

    func pauseMission() {
        guard let id = selectedMissionID, let index = missions.firstIndex(where: { $0.id == id }) else { return }
        guard missionTimerID == nil || missionTimerID == id else { return }
        missionTimer?.invalidate()
        missionTimer = nil
        missionTimerID = nil
        if missions[index].state == .running {
            missions[index].state = .paused
        }
        PreviewStore.shared.log("missions · paused")
    }

    /// Selection is also where a running plan resumes: a plan can be running
    /// while another mission was the one on screen.
    func selectMission(_ id: UUID) {
        guard let mission = missions.first(where: { $0.id == id }) else { return }
        selectedMissionID = id
        guard mission.state == .running, missionTimerID != id else { return }
        pauseActiveMission(except: id)
        startMissionTimer(for: id)
    }

    /// One timer advances one mission. Starting or selecting another running
    /// plan pauses the previous one instead of leaving it labelled Running over
    /// a dead timer.
    private func pauseActiveMission(except id: UUID?) {
        guard let active = missionTimerID, active != id,
              let index = missions.firstIndex(where: { $0.id == active }) else { return }
        if missions[index].state == .running {
            missions[index].state = .paused
            PreviewStore.shared.log("missions · paused \(missions[index].title)")
        }
    }

    func approveMission() {
        guard let id = selectedMissionID, let index = missions.firstIndex(where: { $0.id == id }) else { return }
        pauseActiveMission(except: id)
        if let blocking = missions[index].steps.firstIndex(where: { $0.status == .blocking }) {
            missions[index].steps[blocking].status = .running
        }
        missions[index].state = .running
        startMissionTimer(for: missions[index].id)
        PreviewStore.shared.log("missions · approval recorded, work resumed")
    }

    /// Called when the Missions page appears: a plan already marked running
    /// should keep advancing even though the page was not visible at launch.
    func resumeRunningMission() {
        guard missionTimer == nil,
              let mission = selectedMission,
              mission.state == .running else { return }
        startMissionTimer(for: mission.id)
    }

    func resetMission() {
        guard let id = selectedMissionID, let index = missions.firstIndex(where: { $0.id == id }) else { return }
        // Only the reset mission's own timer belongs to this action; a different
        // running mission keeps advancing in the background.
        if missionTimerID == id {
            missionTimer?.invalidate()
            missionTimer = nil
            missionTimerID = nil
        }
        missions[index] = Self.freshCopy(of: missions[index])
        PreviewStore.shared.log("missions · reset to the sample plan")
    }

    private func startMissionTimer(for id: UUID) {
        missionTimer?.invalidate()
        missionTimerID = id
        let timer = Timer(timeInterval: 1.1, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            guard let index = self.missions.firstIndex(where: { $0.id == id }),
                  self.missions[index].state == .running else {
                timer.invalidate()
                self.missionTimerID = nil
                return
            }
            self.advanceMission(at: index)
            timer.invalidate()
            if self.missions[index].state == .running {
                self.startMissionTimer(for: id)
            } else {
                self.missionTimerID = nil
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        missionTimer = timer
    }

    private func advanceMission(at index: Int) {
        guard let running = missions[index].steps.firstIndex(where: { $0.status == .running }) else {
            missions[index].state = .complete
            PreviewStore.shared.log("missions · complete")
            return
        }
        missions[index].steps[running].status = .done
        missions[index].tokens += 640
        let next = running + 1
        guard next < missions[index].steps.count else {
            missions[index].state = .complete
            PreviewStore.shared.log("missions · complete after \(missions[index].tokens) tokens")
            return
        }
        if missions[index].steps[next].requiresApproval {
            missions[index].steps[next].status = .blocking
            missions[index].state = .waiting
            PreviewStore.shared.log("missions · waiting for approval: \(missions[index].steps[next].title)")
        } else {
            missions[index].steps[next].status = .running
        }
    }

    private static func freshCopy(of mission: Mission) -> Mission {
        var copy = mission
        copy.tokens = 0
        copy.started = nil
        copy.state = .ready
        copy.steps = mission.steps.enumerated().map { index, step in
            var fresh = step
            fresh.status = index == 0 ? .running : .queued
            return fresh
        }
        return copy
    }

    func addMission(title: String, goal: String) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }
        let steps = [
            "Read the brief",
            "Plan the work",
            "Produce a draft",
            "Review the draft",
            "Hand over"
        ].enumerated().map { index, name in
            MissionStep(
                id: UUID(),
                title: name,
                detail: index == 2 ? "The first artifact is written into the workspace." : "A step in the sample mission plan.",
                status: index == 0 ? .running : .queued,
                requiresApproval: index == 3
            )
        }
        let mission = Mission(
            id: UUID(),
            title: trimmedTitle,
            goal: goal.trimmingCharacters(in: .whitespacesAndNewlines),
            steps: steps,
            tokens: 0,
            started: Date(),
            state: .ready
        )
        missions.insert(mission, at: 0)
        selectedMissionID = mission.id
        // A mission already advancing keeps its timer; the new plan is simply
        // selected and ready to run.
        PreviewStore.shared.log("missions · created \(trimmedTitle)")
    }
}
