import Foundation

/// The connector catalogue shown on the Connectors page. Every entry is a
/// local definition of a service and the tools it would expose; connecting
/// one never launches a server or opens a socket, and write and command
/// tools stay blocked until you allow them. Descriptions name the real
/// bridge (an MCP server, an AppleScript surface, a CLI) so the page stays
/// honest about what a connection would do.
enum ConnectorCatalog {
    private static func tool(_ name: String, _ risk: ToolRisk, allowed: Bool = false) -> ConnectorTool {
        ConnectorTool(id: UUID(), name: name, risk: risk, allowed: allowed)
    }

    private static func connector(
        _ name: String,
        _ symbol: String,
        _ summary: String,
        connected: Bool = false,
        _ tools: [ConnectorTool]
    ) -> Connector {
        Connector(id: UUID(), name: name, symbol: symbol, summary: summary, connected: connected, tools: tools)
    }

    static let core: [Connector] = [
        connector(
            "Computer Use",
            "cursorarrow.rays",
            "Sees the screen and drives the mouse and keyboard through the macOS accessibility session. Screen reads are allowed; every click or keystroke needs approval.",
            [
                tool("read_screen", .read, allowed: true),
                tool("screenshot", .read, allowed: true),
                tool("click_and_type", .execute)
            ]
        ),
        connector(
            "Blender",
            "cube.transparent",
            "MCP bridge to the open Blender scene: read the scene graph, run vetted Python snippets and import reviewed meshes.",
            [
                tool("scene_summary", .read, allowed: true),
                tool("get_viewport", .read, allowed: true),
                tool("import_mesh", .write),
                tool("run_python", .execute)
            ]
        ),
        connector(
            "Unreal Engine 5",
            "gamecontroller",
            "MCP bridge to the Unreal editor: read actors and level data, run Blueprints and spawn or edit actors in the open level.",
            [
                tool("level_summary", .read, allowed: true),
                tool("run_blueprint", .execute),
                tool("spawn_actor", .write)
            ]
        ),
        connector(
            "Unity",
            "cube",
            "Editor bridge through the Unity MCP package: inspect the hierarchy, run play-mode utilities and edit components on request.",
            [
                tool("hierarchy_summary", .read, allowed: true),
                tool("run_menu", .execute),
                tool("set_component", .write)
            ]
        ),
        connector(
            "Godot",
            "wrench.and.screwdriver",
            "Scene-tree bridge to the Godot editor: read nodes, run the project headless and edit reviewed scenes.",
            [
                tool("scene_tree", .read, allowed: true),
                tool("edit_scene", .write),
                tool("run_project", .execute)
            ]
        ),
        connector(
            "VS Code",
            "chevron.left.forwardslash.chevron.right",
            "Talks to a running VS Code instance: open files, read diagnostics and apply reviewed diffs.",
            [
                tool("open_file", .read, allowed: true),
                tool("diagnostics", .read, allowed: true),
                tool("apply_diff", .write)
            ]
        ),
        connector(
            "Chrome",
            "globe",
            "Drives Chrome through AppleScript or the DevTools protocol: read the active tab and run page queries.",
            [
                tool("active_tab", .read, allowed: true),
                tool("query_page", .read, allowed: true),
                tool("click_page", .execute)
            ]
        ),
        connector(
            "Filesystem",
            "folder",
            "Read granted folders and write inside the agent workspace.",
            connected: true,
            [
                tool("list_folder", .read, allowed: true),
                tool("read_file", .read, allowed: true),
                tool("write_file", .write)
            ]
        ),
        connector(
            "Git",
            "arrow.triangle.branch",
            "Read status and diffs; commits always require approval.",
            connected: true,
            [
                tool("status", .read, allowed: true),
                tool("diff", .read, allowed: true),
                tool("commit", .write)
            ]
        ),
        connector(
            "Shell",
            "terminal",
            "Run an allow-listed command in the project sandbox.",
            [
                tool("run_command", .execute)
            ]
        ),
        connector(
            "SSH",
            "network",
            "Remote shells for hosts you store. Connect itself is a command, so nothing runs before you allow it.",
            [
                tool("connect", .execute),
                tool("run_command", .execute)
            ]
        ),
        connector(
            "Docker",
            "shippingbox",
            "Container management through the local Docker socket: list images and containers, run reviewed commands.",
            [
                tool("list_containers", .read, allowed: true),
                tool("inspect", .read, allowed: true),
                tool("run_container", .execute)
            ]
        ),
        connector(
            "Kubernetes",
            "server.rack",
            "kubectl against the current context: read deployments and pods; apply needs approval.",
            [
                tool("get", .read, allowed: true),
                tool("describe", .read, allowed: true),
                tool("apply", .write)
            ]
        ),
        connector(
            "GitHub",
            "curlybraces",
            "Repository work through gh: read issues and pull requests, open reviewed PRs.",
            [
                tool("read_issues", .read, allowed: true),
                tool("read_prs", .read, allowed: true),
                tool("open_pr", .write)
            ]
        ),
        connector(
            "Linear",
            "checklist",
            "Issue tracker: read issues and cycles; status changes and comments need approval.",
            [
                tool("read_issues", .read, allowed: true),
                tool("update_issue", .write)
            ]
        ),
        connector(
            "Notion",
            "doc.richtext",
            "Workspace pages and databases: search and read; writes are blocked by default.",
            [
                tool("search", .read, allowed: true),
                tool("read_page", .read, allowed: true),
                tool("write_page", .write)
            ]
        ),
        connector(
            "Obsidian",
            "diamond",
            "Vault notes: search and read; append only to reviewed notes.",
            [
                tool("search", .read, allowed: true),
                tool("read_note", .read, allowed: true),
                tool("write_note", .write)
            ]
        ),
        connector(
            "Slack",
            "bubble.left.and.bubble.right",
            "Workspace channels: read history; posting needs approval.",
            [
                tool("read_history", .read, allowed: true),
                tool("post_message", .write)
            ]
        ),
        connector(
            "Discord",
            "person.2",
            "Servers and channels: read messages; posting needs approval.",
            [
                tool("read_messages", .read, allowed: true),
                tool("post_message", .write)
            ]
        ),
        connector(
            "Figma",
            "pencil.and.outline",
            "Design files: read frames and export reviewed assets.",
            [
                tool("read_frames", .read, allowed: true),
                tool("export_asset", .write)
            ]
        ),
        connector(
            "Home Assistant",
            "house",
            "Local smart home: read sensor states; calling a service needs approval.",
            [
                tool("read_states", .read, allowed: true),
                tool("call_service", .execute)
            ]
        ),
        connector(
            "Spotify",
            "music.note",
            "Playback control: read the queue and now-playing; transport changes are writes.",
            [
                tool("now_playing", .read, allowed: true),
                tool("play_pause", .write)
            ]
        ),
        connector(
            "YouTube",
            "play.rectangle",
            "Search video metadata and read transcripts.",
            [
                tool("search", .read, allowed: true),
                tool("transcript", .read, allowed: true)
            ]
        ),
        connector(
            "Apple Notes",
            "note.text",
            "Read and search notes; creating one needs approval.",
            [
                tool("search", .read, allowed: true),
                tool("read_note", .read, allowed: true),
                tool("create_note", .write)
            ]
        ),
        connector(
            "Apple Reminders",
            "checkmark.circle",
            "Read lists; completing or creating a reminder needs approval.",
            [
                tool("read_lists", .read, allowed: true),
                tool("complete", .write),
                tool("create", .write)
            ]
        ),
        connector(
            "Apple Calendar",
            "calendar",
            "Read events; creating or moving one needs approval.",
            [
                tool("read_events", .read, allowed: true),
                tool("create_event", .write)
            ]
        ),
        connector(
            "Mail",
            "envelope",
            "Search and read recent messages; sending is blocked by default.",
            [
                tool("search", .read, allowed: true),
                tool("read_message", .read, allowed: true),
                tool("send", .write)
            ]
        ),
        connector(
            "Messages",
            "message",
            "Read conversations; sending needs approval.",
            [
                tool("read_conversations", .read, allowed: true),
                tool("send", .write)
            ]
        ),
        connector(
            "Excel & CSV",
            "tablecells",
            "Read spreadsheets and CSV folders, compute summaries, write reviewed sheets.",
            [
                tool("read_sheet", .read, allowed: true),
                tool("summarize", .read, allowed: true),
                tool("write_sheet", .write)
            ]
        ),
        connector(
            "Houdini",
            "sparkles",
            "Node-graph bridge: read the network and cook a reviewed node.",
            [
                tool("network_summary", .read, allowed: true),
                tool("cook_node", .execute)
            ]
        ),
        connector(
            "Maya",
            "slider.horizontal.3",
            "Scene bridge: read the DAG and run reviewed MEL or Python.",
            [
                tool("dag_summary", .read, allowed: true),
                tool("run_script", .execute)
            ]
        ),
        connector(
            "DaVinci Resolve",
            "film",
            "Edit bridge: read the timeline and render a reviewed range.",
            [
                tool("timeline_summary", .read, allowed: true),
                tool("render_range", .execute)
            ]
        ),
        connector(
            "Ableton Live",
            "waveform",
            "Session bridge: read the set and trigger reviewed clips.",
            [
                tool("set_summary", .read, allowed: true),
                tool("trigger_clip", .write)
            ]
        ),
        connector(
            "Web Search",
            "magnifyingglass",
            "The Browser's search bar looks for models first: a typed phrase goes to the Hugging Face model index; full addresses still load directly.",
            connected: true,
            [
                tool("model_search", .read, allowed: true),
                tool("open_url", .read, allowed: true)
            ]
        ),
        connector(
            "Hugging Face Hub",
            "arrow.down.circle",
            "Model and dataset metadata through the public hub API; the Model Shop uses the same client.",
            connected: true,
            [
                tool("model_info", .read, allowed: true),
                tool("list_files", .read, allowed: true),
                tool("dataset_search", .read, allowed: true)
            ]
        ),
        connector(
            "arXiv",
            "doc.text.magnifyingglass",
            "Paper search and abstracts for research runs.",
            [
                tool("search", .read, allowed: true),
                tool("abstract", .read, allowed: true)
            ]
        ),
        connector(
            "Wikipedia",
            "books.vertical",
            "Reference lookups from the built-in browser.",
            [
                tool("summary", .read, allowed: true)
            ]
        )
    ]
}
