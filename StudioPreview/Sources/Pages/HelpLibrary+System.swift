import SwiftUI

/// Skills, Harnesses, Performance, Debug, Settings and this guide.
extension HelpLibrary {
    static let systemTopics: [HelpTopic] = [
        HelpTopic(
            id: "skills",
            group: .system,
            title: "Skills",
            subtitle: "Reusable rules with a trigger, an owner and a use count.",
            icon: "sparkles",
            page: .skills,
            image: "skills",
            summary: "Skills is a small local library of reusable instructions. Each entry has a trigger, a scope and an enabled switch. The shell edits definitions; it does not execute them behind your back.",
            steps: [
                HelpStep(title: "Browse", detail: "The list shows each skill's scope and how often it has been used in the sample data."),
                HelpStep(title: "Edit", detail: "Select a skill to see its trigger and instructions. Save keeps changes; Revert restores the last saved copy."),
                HelpStep(title: "Enable or disable", detail: "The switch controls whether the skill would be offered. Delete removes the entry from the local library."),
                HelpStep(title: "Create", detail: "New skill starts a blank definition with the same trigger and instruction fields.")
            ],
            tip: "Use counts are sample values. The library is local; there is no skills marketplace or remote sync."
        ),
        HelpTopic(
            id: "harnesses",
            group: .system,
            title: "Harnesses",
            subtitle: "Choose the route Quanti AI sends chat through.",
            icon: "bolt.horizontal",
            page: .engines,
            image: "harnesses",
            summary: "Harnesses is the transport layer. Pick MLX, Ollama, Strata, the DeepSeek CLI or API, pi, oh-my-pi, llama.cpp, LM Studio, vLLM, a compatible server or the offline sample. Quanti AI supervises the runtime; it does not ship inference.",
            steps: [
                HelpStep(title: "Pick a route", detail: "The radio column selects the route used by every new chat message. The badge says NDJSON, SSE, JSONL, TEXT or SAMPLE."),
                HelpStep(title: "Check the install", detail: "Each row reports whether its binary or server was found. Launch is only offered when there is something to launch."),
                HelpStep(title: "Read the request", detail: "The lower card shows the shape Quanti AI builds for the selected model, with message bodies elided."),
                HelpStep(title: "Ollama settings", detail: "Context window Auto grows num_ctx in steps; Fixed reserves the chosen ceiling. The page shows the estimate and the model card's maximum."),
                HelpStep(title: "Keys", detail: "A cloud harness asks for its key once and stores it in the login Keychain. The key is never written to the project or a log.")
            ],
            tip: "An error is shown as an error, never replaced by a canned answer. The offline sample is the only route that needs no runtime."
        ),
        HelpTopic(
            id: "performance",
            group: .system,
            title: "Performance",
            subtitle: "Measured hardware and the live request pipeline.",
            icon: "speedometer",
            page: .performance,
            image: "performance",
            summary: "Performance reports what this Mac can actually measure: chip and OS, app memory, the active harness and the last request. Missing readings stay em dashes instead of turning into invented benchmarks.",
            steps: [
                HelpStep(title: "This Mac", detail: "Chip, cores, memory, OS and Metal limit come from the hardware profiler."),
                HelpStep(title: "This app", detail: "App memory, installed memory, startup and phase are live values for the running shell."),
                HelpStep(title: "Active harness", detail: "The route, model, prompt and completion tokens describe the last request the harness reported."),
                HelpStep(title: "Watch the sidebar", detail: "GPU, token rate and the context donut update while a request is in flight.")
            ],
            tip: "Estimated values carry their source glyph. Quanti AI does not run a synthetic benchmark to fill a number."
        ),
        HelpTopic(
            id: "debug",
            group: .system,
            title: "Debug",
            subtitle: "Hardware, startup and the shell's own diagnostics.",
            icon: "ladybug",
            page: .debug,
            image: "debug",
            summary: "Debug is the shell's diagnostics page: the hardware it measured, the startup state, the one preference it writes and the recent event log. It is not a model page, and it never uploads a report.",
            steps: [
                HelpStep(title: "Open it", detail: "The bug at the bottom of the sidebar, or Workspace > Debug."),
                HelpStep(title: "Read startup", detail: "State, app and bundle, the Application Support folder, the database line (not opened in this preview), counts and app memory, all measured on this Mac."),
                HelpStep(title: "Check storage", detail: "The preview writes one preference: the theme. It does not create a database, touch your models or copy a report unless you ask."),
                HelpStep(title: "Copy a report", detail: "Copy report puts the hardware and startup summary on the clipboard; Add event appends a timestamped line to Recent events.")
            ],
            tip: "Debug is for the shell, not a harness. A missing reading says so instead of inventing a benchmark."
        ),
        HelpTopic(
            id: "settings",
            group: .system,
            title: "Settings",
            subtitle: "Appearance, storage and diagnostics.",
            icon: "gearshape",
            image: "settings",
            imageCaption: "Settings · Appearance",
            summary: "The Settings window is the quieter control room: appearance and themes, storage details and diagnostics. It opens over the main window and closes with Command-W.",
            steps: [
                HelpStep(title: "Open it", detail: "Use the gear at the bottom of the sidebar or press Command-comma."),
                HelpStep(title: "Appearance", detail: "Choose one of the 17 palettes. Animated themes freeze when Reduce Motion is on."),
                HelpStep(title: "General and Advanced", detail: "General covers the default mode and reply behavior; Advanced shows storage and startup details."),
                HelpStep(title: "Close", detail: "Command-W closes Settings; the main window stays where it was.")
            ],
            tip: "The toolbar palette menu changes the theme without opening Settings."
        ),
        HelpTopic(
            id: "help",
            group: .start,
            title: "Using this guide",
            subtitle: "How to move around the tour.",
            icon: "questionmark.circle",
            image: "window",
            summary: "This page is the tour. The topic list groups the walkthroughs, each with a real screenshot and a short numbered path. The Open page button takes you to the workspace; the sidebar's Help row brings you back.",
            steps: [
                HelpStep(title: "Open Help", detail: "Use the last sidebar row, or Help > Quanti AI Help in the menu bar."),
                HelpStep(title: "Pick a topic", detail: "When the page has room, the topic list sits on the left; when it narrows, the same topics move into the Topic menu above the detail."),
                HelpStep(title: "Follow a walkthrough", detail: "Read the screenshot, then the numbered steps. Open page jumps to the workspace; Next topic moves through the tour."),
                HelpStep(title: "Capture context", detail: "Screenshots are the Quanti AI window at 1320 × 805. The Settings image is the Settings window itself.")
            ],
            tip: "If a page is not available in this build, its walkthrough says so. The guide never presents a sample as a finished model run."
        ),
    ]
}
