import Foundation
import SwiftUI

struct DemoMessage: Identifiable, Equatable {
    enum Role: String {
        case user
        case assistant
    }

    let id: UUID
    var role: Role
    var content: String
    var reasoning: String = ""
    var isStreaming = false
    var tokens: Int = 0
    var seconds: Double = 0
    /// True when `tokens` is a character-count estimate, so the transcript can
    /// say so instead of presenting a guess as a measurement.
    var tokensEstimated = false

    init(
        id: UUID = UUID(),
        role: Role,
        content: String,
        reasoning: String = "",
        isStreaming: Bool = false,
        tokens: Int = 0,
        seconds: Double = 0
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.reasoning = reasoning
        self.isStreaming = isStreaming
        self.tokens = tokens
        self.seconds = seconds
    }
}

struct DemoChat: Identifiable {
    let id: UUID
    var title: String
    var updated: Date
    var messages: [DemoMessage]
}

struct DemoRole: Identifiable {
    let id: String
    let name: String
    let title: String
    let symbol: String
    let color: DemoRoleColor
    let reportsTo: String?
    let mission: String
    let model: String
    let concurrency: Int
}

enum DemoRoleColor: String {
    case mint, cyan, violet, magenta, amber, blue, green, slate

    var color: Color {
        switch self {
        case .mint: return Brand.mint
        case .cyan: return Brand.cyan
        case .violet: return Brand.violet
        case .magenta: return Brand.magenta
        case .amber: return Color(studioHex: 0xF5B84C)
        case .blue: return Color(studioHex: 0x5B9CF6)
        case .green: return Color(studioHex: 0x64C97A)
        case .slate: return Color(studioHex: 0x9AA6B8)
        }
    }
}

struct DemoJob: Identifiable {
    enum Status: String {
        case queued
        case running
        case blocked
        case completed
        case failed

        var title: String {
            switch self {
            case .queued: return "Queued"
            case .running: return "Running"
            case .blocked: return "Blocked"
            case .completed: return "Done"
            case .failed: return "Needs attention"
            }
        }

        var isTerminal: Bool { self == .completed || self == .failed }
    }

    let id: String
    let title: String
    let roleID: String
    var status: Status
    var progress: Double
    var artifacts: Int
}

enum DemoData {
    static let greeting =
        "This is Quanti AI: a real harness UI for local models. Pick Ollama, Strata, pi, the DeepSeek Harness or an OpenAI-compatible server in Harnesses. Until you do, replies are clearly labelled samples."

    static let replies: [String] = [
        """
        I'd keep the first pass small and legible:

        - **One focal point.** A low horizon, one cold key light, and the title set left of centre.
        - **Two type sizes.** A display line for the title and one caption. Anything else is chrome.
        - **Motion that explains.** Slow parallax on the far ridge, nothing on the foreground.

        ```swift
        let key = LinearGradient(
            colors: [Theme.glacier.accent, Theme.glacier.background],
            startPoint: .top,
            endPoint: .bottom
        )
        ```

        If you want, I can turn that into a shot list with timings.
        """,
        """
        Cold light reads best when the palette keeps one warm note for contrast. Try this:

        1. Shift the surfaces toward blue-black, but leave the accent at cyan rather than violet.
        2. Keep the type weight at medium; colder colour already adds distance.
        3. Give the selected row a thin accent edge instead of a filled block.

        The shell you're looking at applies exactly that idea through `Theme.Character`: `glow`, `grid` and `bloom` change the finish and the tempo, while the palette still owns every colour.
        """,
        """
        For a 64 GB profile I'd separate three numbers instead of quoting one:

        | Figure | Meaning |
        | --- | --- |
        | Download | what lands on SSD |
        | Resident | what must be in memory while running |
        | Headroom | what is left for the rest of the app |

        On this machine the memory card reports the measured total; the model numbers here are sample data from the catalog entry, not a benchmark. A fit is a calculation, not a promise.
        """
    ]

    static let initialMessages: [DemoMessage] = [
        DemoMessage(
            role: .user,
            content: "Can you sketch a plan for the title screen of a small exploration game?"
        ),
        DemoMessage(
            role: .assistant,
            content: """
            Start with the feeling, then spend the budget on one image:

            - **Horizon first.** One wide ridge, one small figure, a lot of air.
            - **Type as architecture.** Title at 64–72 pt, tracking tight, sitting on the third line.
            - **One motion.** A slow drift on the background layer; the UI itself stays still.

            That gives you a screen you can ship in a week and still iterate on.
            """,
            reasoning: "Considered three directions; picked the one that needs a single illustration and no 3D scene.",
            tokens: 96,
            seconds: 1.8
        ),
        DemoMessage(
            role: .user,
            content: "Make the palette colder and keep the type calm."
        )
    ]

    static let chats: [DemoChat] = [
        DemoChat(
            id: UUID(),
            title: "Title screen · cold light",
            updated: Date().addingTimeInterval(-120),
            messages: initialMessages
        ),
        DemoChat(
            id: UUID(),
            title: "Agent handoff review",
            updated: Date().addingTimeInterval(-3_600),
            messages: [
                DemoMessage(role: .user, content: "Review the handoff between the concept artist and the 3D modeller."),
                DemoMessage(
                    role: .assistant,
                    content: "The concept brief names a silhouette, a material and a polygon budget, so the modeller has something checkable. I'd add one acceptance render before the job is marked done.",
                    tokens: 42,
                    seconds: 0.9
                )
            ]
        ),
        DemoChat(
            id: UUID(),
            title: "GGUF fit at 56 GB",
            updated: Date().addingTimeInterval(-7_200),
            messages: [
                DemoMessage(role: .user, content: "Does the 2.75 bpw variant fit in 56 GB?"),
                DemoMessage(
                    role: .assistant,
                    content: "Resident weights fit; the n-gram table is the part that wants SSD. Treat it as tight rather than comfortable until the engine is running.",
                    tokens: 38,
                    seconds: 0.8
                )
            ]
        ),
        DemoChat(
            id: UUID(),
            title: "Blender link notes",
            updated: Date().addingTimeInterval(-86_400),
            messages: [
                DemoMessage(role: .user, content: "What should the Blender link expose first?"),
                DemoMessage(
                    role: .assistant,
                    content: "Scene summary, selection and a safe import path. Anything that mutates the scene should require an explicit approval step.",
                    tokens: 30,
                    seconds: 0.7
                )
            ]
        )
    ]

    static let roles: [DemoRole] = [
        DemoRole(
            id: "director",
            name: "Mara",
            title: "Creative director",
            symbol: "crown.fill",
            color: .amber,
            reportsTo: nil,
            mission: "Hold the goal, decompose it into a dependency graph, and refuse work that cannot be checked.",
            model: "Qwen3.8-Flash-Next",
            concurrency: 2
        ),
        DemoRole(
            id: "art",
            name: "Iris",
            title: "Art director",
            symbol: "paintpalette.fill",
            color: .magenta,
            reportsTo: "director",
            mission: "Set palette, lighting and composition rules; review every visual artifact against them.",
            model: "Qwen3.8-Flash-Next",
            concurrency: 2
        ),
        DemoRole(
            id: "research",
            name: "Theo",
            title: "Reference researcher",
            symbol: "books.vertical.fill",
            color: .cyan,
            reportsTo: "art",
            mission: "Collect references with sources; never invent a citation or a measurement.",
            model: "Qwen3.8-Flash-Next",
            concurrency: 3
        ),
        DemoRole(
            id: "concept",
            name: "Sena",
            title: "Concept artist",
            symbol: "photo.artframe",
            color: .violet,
            reportsTo: "art",
            mission: "Turn references into concrete briefs: silhouette, material, palette and prompt.",
            model: "Qwen3.8-Flash-Next",
            concurrency: 2
        ),
        DemoRole(
            id: "model",
            name: "Rook",
            title: "3D modeller",
            symbol: "cube.transparent",
            color: .blue,
            reportsTo: "art",
            mission: "Produce geometry within the stated polygon budget and name every assumption.",
            model: "Qwen3.8-Flash-Next",
            concurrency: 1
        ),
        DemoRole(
            id: "tech",
            name: "Vale",
            title: "Technical artist",
            symbol: "wrench.and.screwdriver.fill",
            color: .mint,
            reportsTo: "director",
            mission: "Keep shaders, import settings and performance inside the target budget.",
            model: "Qwen3.8-Flash-Next",
            concurrency: 2
        ),
        DemoRole(
            id: "gameplay",
            name: "Juno",
            title: "Gameplay engineer",
            symbol: "hammer.fill",
            color: .green,
            reportsTo: "tech",
            mission: "Implement the smallest playable loop and attach a check to each behaviour.",
            model: "Qwen3.8-Flash-Next",
            concurrency: 2
        ),
        DemoRole(
            id: "qa",
            name: "Kit",
            title: "QA critic",
            symbol: "checkmark.seal.fill",
            color: .slate,
            reportsTo: "director",
            mission: "Try to break the result; report what was actually run and what was not.",
            model: "Qwen3.8-Flash-Next",
            concurrency: 2
        )
    ]

    static let jobs: [DemoJob] = [
        DemoJob(id: "brief", title: "Write the art direction brief", roleID: "art", status: .completed, progress: 1, artifacts: 2),
        DemoJob(id: "refs", title: "Collect 12 cold-light references", roleID: "research", status: .completed, progress: 1, artifacts: 1),
        DemoJob(id: "concept", title: "Concept the ridge and the figure", roleID: "concept", status: .running, progress: 0.55, artifacts: 1),
        DemoJob(id: "sky", title: "Build the sky shader", roleID: "tech", status: .running, progress: 0.30, artifacts: 0),
        DemoJob(id: "blockout", title: "Block out the ridge mesh", roleID: "model", status: .queued, progress: 0, artifacts: 0),
        DemoJob(id: "loop", title: "Wire the title-screen loop", roleID: "gameplay", status: .queued, progress: 0, artifacts: 0),
        DemoJob(id: "review", title: "Review the first playable", roleID: "qa", status: .blocked, progress: 0, artifacts: 0)
    ]

    static let activity: [(role: String, text: String, symbol: String)] = [
        ("Iris", "Locked the palette: glacial blue, one warm ember accent.", "paintpalette"),
        ("Theo", "Filed 12 references; two are unverified and marked as such.", "books.vertical"),
        ("Sena", "Concept v2 attached: lower horizon, figure at one-ninth frame height.", "photo"),
        ("Vale", "Sky shader compiles; the sweep is 30% cheaper than the first pass.", "wrench.and.screwdriver"),
        ("Mara", "Blockout waits on the concept approval. Nothing is running ahead of its dependency.", "crown")
    ]
}
