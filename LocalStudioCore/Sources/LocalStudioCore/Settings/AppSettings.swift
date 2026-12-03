import Foundation

/// Typed application settings. Stored as JSON by `SettingsStore`, never in SQLite.
/// Each section falls back to its defaults independently, so adding a section or field
/// in a later version cannot discard the user's other choices.
public struct AppSettings: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var appearance: AppearanceSettings
    public var general: GeneralSettings

    public init(
        schemaVersion: Int = AppSettings.currentSchemaVersion,
        appearance: AppearanceSettings = .defaults,
        general: GeneralSettings = .defaults
    ) {
        self.schemaVersion = schemaVersion
        self.appearance = appearance
        self.general = general
    }

    public static let defaults = AppSettings()

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? Self.currentSchemaVersion
        self.appearance = (try? container.decode(AppearanceSettings.self, forKey: .appearance)) ?? .defaults
        self.general = (try? container.decode(GeneralSettings.self, forKey: .general)) ?? .defaults
    }
}

public struct AppearanceSettings: Codable, Equatable, Sendable {
    public var theme: ThemeMode

    public init(theme: ThemeMode = .dark) {
        self.theme = theme
    }

    public static let defaults = AppearanceSettings()
}

/// Defaults that are saved now and consumed when chat and engine loading land in M1.
/// Nothing here pretends to affect M0 behaviour; the Settings UI says so.
public struct GeneralSettings: Codable, Equatable, Sendable {
    public var defaultMode: ChatMode
    /// 0 means "never". Default 15 minutes, per spec.
    public var idleUnloadMinutes: Int
    public var sendKey: SendKey
    /// The chat the user last opened or created, so relaunch resumes it rather than
    /// whichever chat was updated most recently (pinned order can differ).
    public var lastOpenedChatID: String?

    public init(
        defaultMode: ChatMode = .chat,
        idleUnloadMinutes: Int = 15,
        sendKey: SendKey = .returnKey,
        lastOpenedChatID: String? = nil
    ) {
        self.defaultMode = defaultMode
        self.idleUnloadMinutes = idleUnloadMinutes
        self.sendKey = sendKey
        self.lastOpenedChatID = lastOpenedChatID
    }

    public static let defaults = GeneralSettings()
}

public enum SendKey: String, Codable, Sendable, CaseIterable, Identifiable {
    case returnKey
    case commandReturn

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .returnKey: return "Return"
        case .commandReturn: return "Command-Return"
        }
    }
}
