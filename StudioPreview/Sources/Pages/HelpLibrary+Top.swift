import SwiftUI

/// The first five topics: orientation, Chat, Agents and Forge.
extension HelpLibrary {
    static let startTopics: [HelpTopic] = [
        HelpTopic(
            id: "start",
            group: .start,
            title: "Start here",
            subtitle: "A quick map of Quanti AI, and how to use this guide.",
            icon: "sparkles",
            page: .chat,
            image: "start",
            imageCaption: "Help · the topic list and the selected walkthrough",
            summary: "Quanti AI is a local model studio for your Mac. The Model Shop gets Rune 2, Rune 1 and any model on Hugging Face for MLX, Ollama or llama.cpp; Use puts the model into Chat. The image, video, agent and mission views use bundled samples, while Knowledge, Browser, Forge captures and the hardware readings are real. Nothing is uploaded unless you use the Browser, a cloud harness or the Model Shop.",
            steps: [
                HelpStep(title: "Start in the Model Shop", detail: "The sidebar's Model Shop opens the storefront. Press Get on Rune 2 or Rune 1, or search every repository on Hugging Face, then choose a file and press Use in your library."),
                HelpStep(title: "Pick a workspace", detail: "The left rail is the map: Chat, Agents, Forge, Model Shop, Image, Video, 3D, Knowledge, Missions, Browser, Connectors, Skills, Harnesses and Performance. Help is the last row; the bug at the bottom opens Debug, and the gear opens Settings."),
                HelpStep(title: "Read the badges", detail: "LIVE means an engine is reachable; SAMPLE means the offline route. Page banners call out simulated work, and the Inspector always shows the active route."),
                HelpStep(title: "Keep the tour open", detail: "Each topic below has a screenshot and numbered steps. Use Open page to jump to the real page, then come back to Help from the sidebar."),
                HelpStep(title: "Try the safe route", detail: "Open Chat, pick Offline sample in the harness menu, and send a message. It needs no model, no download and no network.")
            ],
            tip: "The guide is part of the app, not a web page. Every screenshot was captured from the Quanti AI window."
        ),
        HelpTopic(
            id: "window",
            group: .start,
            title: "Window & panels",
            subtitle: "Sidebar, page, Inspector, Preview and themes.",
            icon: "macwindow",
            image: "window",
            summary: "The window has three layers: the navigation sidebar, the page you are working in, and one or two right-hand panels. On narrower windows the page stacks and the panels share space, so the important content keeps the room.",
            steps: [
                HelpStep(title: "Navigate", detail: "Use the sidebar rows or the Search field under Recent. New chat starts a fresh conversation from anywhere."),
                HelpStep(title: "Open the Inspector", detail: "Option-Command-I, or the right-half rectangle in the toolbar. NOW shows the harness and request phases; LAST REQUEST, THIS MAC and APP are underneath."),
                HelpStep(title: "Open the Preview", detail: "Option-Command-P, or the eye in the toolbar. On Image it shows the selected still; on other pages it keeps the preview area close."),
                HelpStep(title: "Choose a theme", detail: "Use the palette menu in the toolbar or Settings. There are 17 palettes; animated themes respect Reduce Motion."),
                HelpStep(title: "Find Settings", detail: "The gear at the bottom of the sidebar, or Command-comma, opens the Settings window.")
            ],
            tip: "At 960 pt the window is at its minimum. Close the Inspector to give a wide page its full width."
        ),
        HelpTopic(
            id: "chat",
            group: .studio,
            title: "Chat",
            subtitle: "Ask a harness and watch the request as it happens.",
            icon: "bubble.left.and.bubble.right",
            page: .chat,
            image: "chat",
            summary: "Chat is the live surface. Pick a harness and model, write in the composer, and read the reply as it streams. The Offline sample route is the safe tour: it is labelled SAMPLE and never opens a socket.",
            steps: [
                HelpStep(title: "Choose a route", detail: "The two menus at the top select the engine and model. Models installed from the Model Shop appear in the library there and in the Ollama model list. A LIVE or SAMPLE badge sits beside the chat header."),
                HelpStep(title: "Write and send", detail: "Type in the composer and press Command-Return, or the arrow button. Stop cancels a streaming reply."),
                HelpStep(title: "Use a mode", detail: "The mode menu offers Chat, Plan, Build and Mission. Chat is live in this shell; the others explain their staging instead of pretending to run."),
                HelpStep(title: "Keep the context", detail: "The Inspector shows prompt tokens, the reserved context window and the last request. New chat and the Recent list keep the transcripts organized.")
            ],
            tip: "If a harness is not installed, the error names the missing runtime. Quanti AI never replaces a failed request with a fake answer."
        ),
        HelpTopic(
            id: "agents",
            group: .studio,
            title: "Agents",
            subtitle: "Roles, a plan and a scheduler on one board.",
            icon: "person.3.fill",
            page: .agents,
            image: "agents",
            summary: "Agents is the local studio team. Inspect the roles, ask the orchestrator for a dependency-aware plan, then run the team and follow the topology. The shell shows the workflow with a sample team; no model is called.",
            steps: [
                HelpStep(title: "Meet the team", detail: "The topology shows the orchestrator and each role. Click a role card to inspect its assignment and context."),
                HelpStep(title: "Make a plan", detail: "Plan with orchestrator turns the goal into ordered jobs and shows what depends on what."),
                HelpStep(title: "Run the team", detail: "Run team starts the sample schedule. Team model and Max concurrent set the shape; the feed reports each handoff."),
                HelpStep(title: "Start fresh", detail: "New Game Studio resets the example team so you can try a different plan.")
            ],
            tip: "The badge on this page says Sample team — no model is called. It is a design surface, not a hidden inference bill."
        ),
        HelpTopic(
            id: "forge",
            group: .studio,
            title: "Forge",
            subtitle: "Brief, build, capture, measure, accept.",
            icon: "hammer",
            page: .forge,
            image: "forge",
            imageCaption: "Forge · direction and run board",
            secondaryImage: "forge-run",
            secondaryCaption: "The run board, asset queue and contact sheet",
            summary: "Forge is the asset loop. Freebuff writes the direction and the review; the Qwen 4, Flux and Trellis.2 handoffs are local stand-ins. The page builds a proxy mesh, renders five captures, measures them against the approved frame, and either asks for notes or accepts the asset.",
            steps: [
                HelpStep(title: "Set the direction", detail: "Pick a directed idea card, read the materials and form, then use New direction or Run it again. The top tags name every handoff."),
                HelpStep(title: "Control the run", detail: "Run, Pause, Resume and Step live above the board. Pausing or stepping writes the run to disk; it survives leaving the page or quitting the window."),
                HelpStep(title: "Watch the queue", detail: "Follow active keeps the running asset in view. The contact sheet fills as captures land, and the asset rail shows accepted, review and queued states."),
                HelpStep(title: "Review an asset", detail: "A first review usually needs work. Write notes and Send notes, or Accept anyway to lock the current score. Accepting skips the critique and revise steps."),
                HelpStep(title: "Keep the files", detail: "Reveal run folder opens the run's captures and contact sheet in Finder; reveal an artifact to select the exact OBJ or PNG.")
            ],
            tip: "The Qwen, Flux and Trellis labels are local stand-ins in this build. Every PNG, OBJ and score is real and generated here."
        ),
    ]
}
