import Combine
import Foundation

/// The selected real harness. Hearth sends each request in the harness's own
/// format and shows exactly which one is live; "Offline sample" never networks.
final class HarnessStore: ObservableObject {
    static let shared = HarnessStore()

    @Published private(set) var activeID: String
    @Published private(set) var configs: [String: HarnessConfig]
    @Published var statuses: [String: HarnessStatus] = [:]
    @Published var ollamaModels: [OllamaModel] = []
    @Published var loadedModels: [OllamaLoadedModel] = []
    @Published var keyPresence: [String: Bool] = [:]
    @Published var loadingModel: String?
    @Published var isRunning = false
    @Published var lastError: String?
    /// The window Hearth will ask for on the next request.
    @Published private(set) var contextLimit = ContextBudget.minimum
    /// Tokens the next prompt is expected to occupy, before sending it.
    @Published private(set) var contextEstimate = 0
    /// Learned ratio between the estimate and the prompt tokens a server reports.
    @Published private(set) var contextCalibration = 1.0
    /// The window the loaded model reports for itself, when it says.
    @Published private(set) var residentContext: Int?
    @Published var contextMode: ContextMode = .auto {
        didSet {
            defaults.set(contextMode.rawValue, forKey: Self.contextModeKey)
            if let preset = activePreset { resetContext(for: preset) }
        }
    }
    @Published var contextCeiling = 32_768 {
        didSet {
            defaults.set(contextCeiling, forKey: Self.contextCeilingKey)
            if let preset = activePreset { resetContext(for: preset) }
        }
    }

    private let defaults = UserDefaults.standard
    var run: HarnessRun?
    var generation = UUID()
    var started = false

    private static let activeKey = "hearth.harness.active"
    private static let configKey = "hearth.harness.configs"
    private static let contextModeKey = "hearth.context.mode"
    private static let contextCeilingKey = "hearth.context.ceiling"

    init() {
        let stored = defaults.string(forKey: Self.activeKey) ?? "ollama"
        activeID = stored == "sample" || HarnessPreset.find(stored) != nil ? stored : "ollama"
        contextMode = ContextMode(rawValue: defaults.string(forKey: Self.contextModeKey) ?? "") ?? .auto
        let savedCeiling = defaults.integer(forKey: Self.contextCeilingKey)
        contextCeiling = savedCeiling >= ContextBudget.minimum ? savedCeiling : 32_768

        var loaded: [String: HarnessConfig] = [:]
        if let data = defaults.data(forKey: Self.configKey),
           let decoded = try? JSONDecoder().decode([String: HarnessConfig].self, from: data) {
            loaded = decoded
        }
        for preset in HarnessPreset.all where loaded[preset.id] == nil {
            loaded[preset.id] = HarnessConfig(preset: preset)
        }
        configs = loaded

        var presence: [String: Bool] = [:]
        for preset in HarnessPreset.all {
            guard let account = preset.keychainAccount else { continue }
            presence[preset.id] = Keychain.read(account) != nil
        }
        keyPresence = presence
    }

    // MARK: - Selection

    var isSample: Bool { activeID == "sample" }

    var activeReady: Bool {
        guard let preset = activePreset else { return false }
        return status(for: preset).isReady
    }

    var activePreset: HarnessPreset? {
        HarnessPreset.find(activeID)
    }

    var activeName: String {
        if isSample { return "Offline sample" }
        return activePreset?.name ?? "Harness"
    }

    var activeModel: String {
        guard let preset = activePreset else { return "Canned replies" }
        if !preset.acceptsPromptModel { return "harness default" }
        let configured = config(for: preset).model
        if preset.id == "ollama" {
            if !configured.isEmpty { return configured }
            return ollamaModels.first?.name ?? "No model installed"
        }
        if !configured.isEmpty { return configured }
        return preset.defaultModel.isEmpty ? "default model" : preset.defaultModel
    }

    var summaryLine: String {
        if isSample { return "Offline sample · canned replies, no request sent" }
        guard let preset = activePreset else { return "Sample" }
        switch status(for: preset) {
        case .ready:
            return "\(preset.name) · \(activeModel) · live"
        case .checking:
            return "\(preset.name) · checking…"
        case .unknown:
            return "\(preset.name) · not checked"
        case .missing(let detail), .failed(let detail):
            return "\(preset.name) · \(detail)"
        }
    }

    var footerStatus: String {
        if isSample { return "Offline sample" }
        guard let preset = activePreset else { return "No harness" }
        switch status(for: preset) {
        case .ready: return "\(preset.name) ready"
        case .checking: return "Checking \(preset.name)"
        case .missing: return "\(preset.name) not connected"
        case .failed: return "\(preset.name) unavailable"
        case .unknown: return "\(preset.name) not checked"
        }
    }

    var routeStatusLine: String {
        if isSample { return "Offline sample" }
        guard let preset = activePreset else { return "No harness" }
        switch status(for: preset) {
        case .ready: return "\(preset.name) · ready"
        case .checking: return "\(preset.name) · checking"
        case .unknown: return "\(preset.name) · not checked"
        case .missing, .failed: return "\(preset.name) · offline"
        }
    }

    var settingsHint: String {
        if isSample { return "Replies are canned until you pick a harness." }
        guard let preset = activePreset else { return "" }
        if preset.requiresKey && !hasKey(for: preset) {
            return "Add a \(preset.name) API key in Harnesses."
        }
        if preset.isCLI { return "Runs \(preset.executable ?? preset.id) in the background." }
        return "Requests go to \(config(for: preset).baseURL)."
    }

    func status(for preset: HarnessPreset) -> HarnessStatus {
        statuses[preset.id] ?? .unknown
    }

    func config(for preset: HarnessPreset) -> HarnessConfig {
        configs[preset.id] ?? HarnessConfig(preset: preset)
    }

    func hasKey(for preset: HarnessPreset) -> Bool {
        guard let account = preset.keychainAccount else { return false }
        return keyPresence[preset.id] == true || Keychain.read(account) != nil
    }

    func select(_ id: String) {
        guard id == "sample" || HarnessPreset.find(id) != nil else { return }
        activeID = id
        defaults.set(id, forKey: Self.activeKey)
        if let preset = HarnessPreset.find(id) {
            resetContext(for: preset)
            detect(preset)
        }
    }

    func selectModel(_ model: String, harnessID: String? = nil) {
        if let harnessID, harnessID != activeID { select(harnessID) }
        guard let preset = activePreset, !isSample else { return }
        var value = config(for: preset)
        value.model = model
        update(value, for: preset, detectAfter: false)
    }

    func update(_ config: HarnessConfig, for preset: HarnessPreset, detectAfter: Bool = true) {
        configs[preset.id] = config
        if let data = try? JSONEncoder().encode(configs) {
            defaults.set(data, forKey: Self.configKey)
        }
        if detectAfter { detect(preset) }
    }

    func saveKey(_ value: String, for preset: HarnessPreset) {
        guard let account = preset.keychainAccount else { return }
        if value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Keychain.delete(account)
        } else {
            Keychain.write(value, account: account)
        }
        keyPresence[preset.id] = Keychain.read(account) != nil
        detect(preset)
    }

    func clearKey(for preset: HarnessPreset) {
        saveKey("", for: preset)
    }

    func apiKey(for preset: HarnessPreset) -> String? {
        guard let account = preset.keychainAccount else { return nil }
        return Keychain.read(account)
    }

    // MARK: - Context

    /// Only Ollama accepts a window per request (`num_ctx`). Every other server
    /// allocates its window when it launches, so Hearth reports that one instead
    /// of pretending it can resize it.
    static func ownsContext(_ preset: HarnessPreset) -> Bool { preset.id == "ollama" }

    /// Zero means Hearth has no window to size for this route: every other
    /// server allocates one at launch and never reports it back, so the app
    /// shows nothing rather than a number it invented.
    func contextCeiling(for preset: HarnessPreset) -> Int {
        Self.ownsContext(preset) ? max(ContextBudget.minimum, contextCeiling) : 0
    }

    /// Chooses the window for the messages about to be sent and publishes it.
    @discardableResult
    func planContext(for messages: [ChatTurn], preset: HarnessPreset) -> Int {
        let estimate = ContextBudget.estimate(messages: messages, calibration: contextCalibration)
        contextEstimate = estimate
        let ceiling = contextCeiling(for: preset)
        let window = Self.ownsContext(preset)
            ? (contextMode == .auto ? ContextBudget.window(required: estimate, ceiling: ceiling) : ceiling)
            : 0
        contextLimit = window
        return window
    }

    /// Clears the measurement for a fresh chat or a new route.
    func resetContext(for preset: HarnessPreset) {
        contextEstimate = 0
        let ceiling = contextCeiling(for: preset)
        contextLimit = Self.ownsContext(preset)
            ? (contextMode == .auto ? ContextBudget.window(required: 0, ceiling: ceiling) : ceiling)
            : 0
    }

    /// Records the window the loaded model reports for itself, when it says.
    func updateResidentContext(_ value: Int?) {
        residentContext = value
    }

    /// Uses the prompt-token count a server reported to correct the next guess.
    func recordPromptUsage(actual: Int?, estimated: Int) {
        guard let actual, actual > 0, estimated > 0 else { return }
        contextCalibration = ContextBudget.calibrate(contextCalibration, actual: actual, estimated: estimated)
    }

    /// The window the model card advertises for the model in use, when the
    /// catalogue knows it. Shown so the ceiling can be set with evidence.
    var catalogMasterContext: Int? {
        guard let preset = activePreset, Self.ownsContext(preset) else { return nil }
        return ModelCatalog.advertisedContext(ollamaTag: activeModel)
    }

    var contextOverflows: Bool {
        guard let preset = activePreset, Self.ownsContext(preset) else { return false }
        return ContextBudget.overflows(required: contextEstimate, window: contextLimit)
    }

    var contextSummary: String {
        guard let preset = activePreset, !isSample else { return "—" }
        if !Self.ownsContext(preset) {
            return "not sized here"
        }
        if contextMode == .fixed {
            return ContextBudget.label(contextLimit) + " · fixed"
        }
        return ContextBudget.summary(required: contextEstimate, window: contextLimit)
    }

    // MARK: - Helpers

    func activeModelForRequest(preset: HarnessPreset, config: HarnessConfig) -> String {
        if !config.model.isEmpty { return config.model }
        if preset.id == "ollama" { return ollamaModels.first?.name ?? "" }
        return preset.defaultModel
    }

    func parser(for preset: HarnessPreset) -> (String) -> [HarnessEvent] {
        switch preset.format {
        case .ollama: return HarnessFormats.parseOllamaLine
        case .openAI: return HarnessFormats.parseOpenAILine
        case .piJSONL: return HarnessFormats.parsePiLine
        case .dshNDJSON: return HarnessFormats.parseDshLine
        case .plainText: return { _ in [] }
        }
    }

    func finishWithError(_ message: String) {
        lastError = message
        isRunning = false
        run = nil
    }

    func friendly(_ message: String, preset: HarnessPreset) -> String {
        if message.contains("Could not connect") || message.contains("connection") {
            return "\(preset.name) is not reachable at \(config(for: preset).baseURL). \(preset.install)"
        }
        if let hint = Self.explain(message, preset: preset) { return hint }
        return message
    }

    /// Turns a harness's opaque exit text into the one thing that explains it.
    /// oh-my-pi routes its built-in `ollama/` provider through the OpenAI
    /// Responses API, which Ollama only serves from 0.13.3; older servers answer
    /// with a bare `404 page not found`, which reads like a wrong address rather
    /// than a version gap. Returns nil when the message needs no translation.
    static func explain(_ message: String, preset: HarnessPreset) -> String? {
        guard preset.id == "omp", message.contains("404") else { return nil }
        return "\(preset.name) got a 404 from Ollama. Its built-in ollama/ route "
            + "uses the OpenAI Responses API, which needs Ollama 0.13.3 or newer. "
            + "On an older server, add a provider with api: openai-completions and "
            + "baseUrl: http://127.0.0.1:11434/v1 to ~/.omp/agent/models.yml, then "
            + "choose that provider here (e.g. ollama-chat/qwen3:4b)."
    }

    /// Extra environment a CLI harness needs. dsh reads its provider credential
    /// from the variable its own settings name, and a local Ollama route there
    /// conventionally uses OLLAMA_API_KEY, so the key Hearth holds is exported
    /// under both names.
    static func cliEnvironment(preset: HarnessPreset, apiKey: String?) -> [String: String] {
        guard let key = apiKey?.trimmingCharacters(in: .whitespacesAndNewlines), !key.isEmpty else {
            return [:]
        }
        switch preset.id {
        case "deepseek-harness": return ["DEEPSEEK_API_KEY": key, "OLLAMA_API_KEY": key]
        default: return [:]
        }
    }

    /// Where Hearth looks for harness executables, user-managed runtimes first.
    /// The same list becomes a CLI harness's PATH, so an npm shim finds the
    /// Node.js it was installed with even when the app was opened from Finder
    /// with launchd's minimal environment.
    static let executableFolders: [String] = {
        let home = NSHomeDirectory()
        // Node.js runtimes a user unpacked under ~/.local/opt, newest name
        // first. Pi's installer and dsh's Node.js requirement both land there,
        // and a versioned name cannot go stale the way a literal can.
        let opt = home + "/.local/opt"
        let runtimes = ((try? FileManager.default.contentsOfDirectory(atPath: opt)) ?? [])
            .sorted(by: >)
            .map { opt + "/" + $0 + "/bin" }
            .filter { FileManager.default.isExecutableFile(atPath: $0 + "/node") }
        return runtimes + [
            home + "/.local/share/pi-node/current/bin",
            home + "/.local/bin",
            home + "/.pi/agent/bin",
            home + "/.npm-global/bin",
            home + "/.bun/bin",
            home + "/.volta/bin",
            home + "/bin",
            "/opt/homebrew/bin",
            "/usr/local/bin",
            "/usr/bin",
            "/bin"
        ]
    }()

    static func cliPath(existing: String?) -> String {
        let folders = executableFolders.filter { FileManager.default.fileExists(atPath: $0) }
        return (folders + [existing ?? "/usr/bin:/bin:/usr/sbin:/sbin"]).joined(separator: ":")
    }

    func resolvedExecutable(for preset: HarnessPreset) -> String? {
        let configured = config(for: preset).executablePath
        if !configured.isEmpty, FileManager.default.isExecutableFile(atPath: configured) {
            return configured
        }
        guard let name = preset.executable, !name.isEmpty else { return nil }
        for folder in Self.executableFolders {
            let path = folder + "/" + name
            if FileManager.default.isExecutableFile(atPath: path) { return path }
        }
        return nil
    }
}
