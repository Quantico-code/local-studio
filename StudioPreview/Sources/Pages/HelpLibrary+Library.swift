import SwiftUI

/// Knowledge, Missions, Browser and Connectors.
extension HelpLibrary {
    static let libraryTopics: [HelpTopic] = [
        HelpTopic(
            id: "knowledge",
            group: .library,
            title: "Knowledge",
            subtitle: "Local retrieval with page and section citations.",
            icon: "books.vertical",
            page: .knowledge,
            image: "knowledge",
            summary: "Knowledge stores local text, Markdown, CSV, JSON and Swift files, splits them into indexed chunks, and answers searches only from those chunks. A result always names the document it came from.",
            steps: [
                HelpStep(title: "Import", detail: "Use Import file to add a document. Markdown is split into sections; other text is indexed by name."),
                HelpStep(title: "Read the library", detail: "Pick a title to open its chunks with page and section citations."),
                HelpStep(title: "Search", detail: "The search field returns hits across indexed chunks only. Clear the field to return to the library."),
                HelpStep(title: "Reindex", detail: "Reindex all rebuilds the stored chunks. It never fetches a remote copy.")
            ],
            tip: "Search runs only over indexed chunks. Nothing leaves the Mac, and images are indexed by name because the shell cannot read a page count."
        ),
        HelpTopic(
            id: "missions",
            group: .library,
            title: "Missions",
            subtitle: "Queue long work behind a human approval gate.",
            icon: "flag.fill",
            page: .missions,
            image: "missions",
            summary: "Missions makes long-running work visible: a mission list, a step-by-step plan, a token count and an approval gate. The shell advances the sample steps on a timer; no model is called.",
            steps: [
                HelpStep(title: "Pick a mission", detail: "The Missions list shows the current mission and the completed one. A progress bar tracks each plan."),
                HelpStep(title: "Read the plan", detail: "Done, queued and approval-gated steps are marked. The active step names the person who must approve it."),
                HelpStep(title: "Approve", detail: "Approve next step unlocks the gate and moves the sample plan forward. Reset plan returns it to the start."),
                HelpStep(title: "Start another", detail: "New mission creates a fresh sample plan; the token and step counts stay visible.")
            ],
            tip: "The footer says it plainly: every step here is sample work and no model is called."
        ),
        HelpTopic(
            id: "browser",
            group: .system,
            title: "Browser",
            subtitle: "A real web view with a non-persistent session.",
            icon: "globe",
            page: .browser,
            image: "browser",
            summary: "Browser is a real WKWebView, not a mock. It starts on a bundled page, can load remote URLs when you allow them, and keeps its cookies and cache for the run rather than writing a profile.",
            steps: [
                HelpStep(title: "Go somewhere", detail: "Type an address and press Go, or use the Back, Forward, Reload and Home controls."),
                HelpStep(title: "Search for a model", detail: "A phrase without a dot searches the Hugging Face model index instead of guessing a web address; full URLs load directly."),
                HelpStep(title: "Allow remote pages", detail: "The remote switch controls whether addresses outside the bundled start page can load."),
                HelpStep(title: "Inspect the session", detail: "The page reports its policy, cookie count and JavaScript state so you know what the web view is doing."),
                HelpStep(title: "Open outside", detail: "Open in browser hands the current address to your default browser when the built-in view is not what you want.")
            ],
            tip: "The web view uses the Mac's normal network access. It is the network surface to watch, alongside a cloud chat harness."
        ),
        HelpTopic(
            id: "connectors",
            group: .system,
            title: "Connectors",
            subtitle: "Local services and MCP tools with per-tool permissions.",
            icon: "puzzlepiece.extension",
            page: .connectors,
            image: "connectors",
            summary: "Connectors lists local services and MCP tools. Every tool has its own read, write and command permissions; connecting a service does not quietly grant more access than you tick.",
            steps: [
                HelpStep(title: "Read the list", detail: "Each connector shows whether it is connected and which tools it exposes."),
                HelpStep(title: "Set permissions", detail: "Use the checkboxes to allow individual tools. Write and command access stay separate from read access."),
                HelpStep(title: "Connect or disconnect", detail: "The toggle changes the example state. The counts at the top follow your choices."),
                HelpStep(title: "Add one", detail: "Add connector describes the manifest a local connector needs; the shell does not fetch a remote registry.")
            ],
            tip: "The page is deliberately explicit: a connection is not a blanket permission slip."
        ),
    ]
}
