import AppKit
import Foundation

/// Local state for connectors, skills and the browser. Timers live on the main
/// run loop; the Browser page is the one place that can touch the network, and
/// its navigation is logged like every other action here.
extension FeatureStore {
    // MARK: - Connectors

    func toggleConnector(_ id: UUID) {
        guard let index = connectors.firstIndex(where: { $0.id == id }) else { return }
        connectors[index].connected.toggle()
        if !connectors[index].connected {
            for tool in connectors[index].tools.indices where connectors[index].tools[tool].risk != .read {
                connectors[index].tools[tool].allowed = false
            }
        }
        PreviewStore.shared.log("connectors · \(connectors[index].name) \(connectors[index].connected ? "connected" : "disconnected")")
    }

    func toggleTool(connectorID: UUID, toolID: UUID) {
        guard let connector = connectors.firstIndex(where: { $0.id == connectorID }),
              let tool = connectors[connector].tools.firstIndex(where: { $0.id == toolID }) else { return }
        connectors[connector].tools[tool].allowed.toggle()
        let item = connectors[connector].tools[tool]
        PreviewStore.shared.log("connectors · \(item.name) \(item.allowed ? "allowed" : "blocked")")
    }

    func addConnector(name: String, summary: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        connectors.append(
            Connector(
                id: UUID(),
                name: trimmed,
                symbol: "puzzlepiece.extension",
                summary: summary.isEmpty ? "Custom MCP connector; only the read handshake is allowed." : summary,
                connected: false,
                tools: [
                    ConnectorTool(id: UUID(), name: "handshake", risk: .read, allowed: true),
                    ConnectorTool(id: UUID(), name: "run_tool", risk: .execute, allowed: false)
                ]
            )
        )
        PreviewStore.shared.log("connectors · added \(trimmed) (read handshake allowed, run_tool blocked)")
    }

    // MARK: - Skills

    func addSkill() {
        let skill = Skill(
            id: UUID(),
            name: "Untitled skill",
            trigger: "When should this skill load?",
            instructions: "Write the rule the model should follow. Keep it checkable.",
            symbol: "sparkles",
            enabled: true,
            uses: 0
        )
        skills.append(skill)
        selectedSkillID = skill.id
        PreviewStore.shared.log("skills · added a skill")
    }

    func updateSkill(id: UUID, name: String, trigger: String, instructions: String, enabled: Bool) {
        guard let index = skills.firstIndex(where: { $0.id == id }) else { return }
        skills[index].name = name
        skills[index].trigger = trigger
        skills[index].instructions = instructions
        skills[index].enabled = enabled
        PreviewStore.shared.log("skills · saved \(name)")
    }

    func deleteSkill(_ id: UUID) {
        skills.removeAll { $0.id == id }
        if selectedSkillID == id {
            selectedSkillID = skills.first?.id
        }
        PreviewStore.shared.log("skills · deleted a skill")
    }

    // MARK: - Browser

    func navigateBrowser(to raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if trimmed == "quanti://home" {
            browserAddress = trimmed
            browserTitle = "Quanti AI · research"
            browserLog.append("navigate · local research page")
            return
        }
        // A scheme can be written without `//` (javascript:, data:, mailto:),
        // so detect those explicitly before treating the input as a bare host.
        let lower = trimmed.lowercased()
        let explicitScheme = trimmed.contains("://") || ["javascript:", "data:", "file:", "mailto:", "about:"]
            .contains { lower.hasPrefix($0) }
        // A typed phrase, not an address: search the Hugging Face model index
        // first. Full hosts and host:port still load directly.
        if !explicitScheme, !looksLikeHost(trimmed) {
            searchModels(for: trimmed)
            return
        }
        let candidate = explicitScheme ? trimmed : "https://\(trimmed)"
        guard let url = URL(string: candidate),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            browserLog.append("blocked · \(trimmed); only http and https addresses can load")
            return
        }
        browserAddress = url.absoluteString
        browserLoading = true
        browserLog.append("navigate · \(url.host ?? candidate)")
    }

    /// The web search in the Browser looks for models: a phrase goes to the
    /// Hugging Face model index, sorted by downloads, where Get and Files are
    /// one click away through the Model Shop.
    func searchModels(for query: String) {
        var encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        encoded = encoded.replacingOccurrences(of: "+", with: "%2B")
        browserAddress = "https://huggingface.co/models?search=\(encoded)"
        browserLoading = true
        browserTitle = "Hugging Face · model search"
        browserLog.append("search · models for \"\(query)\"")
    }

    private func looksLikeHost(_ text: String) -> Bool {
        guard !text.contains(where: { $0.isWhitespace }) else { return false }
        return text.contains(".") || text.contains(":")
    }

    func browserDidLoad(title: String) {
        browserLoading = false
        browserTitle = title.isEmpty ? "Untitled page" : title
        browserLog.append("loaded · \(browserTitle)")
    }

    func browserFailed(_ message: String) {
        browserLoading = false
        browserLog.append("failed · \(message)")
    }
}
