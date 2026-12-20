import Foundation

/// Cloud connectors for agentic work: strong free cloud models that can plan
/// and review while weaker local models execute. These are the one kind of
/// connector whose requests leave the Mac, so their summaries say so plainly
/// and every send/orchestrate tool is an execute tool that stays blocked until
/// you allow it. The list stays in a second file to keep the core catalogue
/// under the repository's 400-line gate.
extension ConnectorCatalog {
    static let cloud: [Connector] = [
        connector(
            "FreeMilk",
            "point.3.connected.trianglepath.dotted",
            "Strong free cloud models for agentic work: the cloud plans, reasons and reviews while weaker local LLMs execute. The Mac app is not scriptable yet — no public CLI or API — so this stays a definition until FreeMilk publishes one. The send and orchestrate tools stay blocked until you allow them.",
            [
                tool("describe_models", .read, allowed: true),
                tool("send_prompt", .execute),
                tool("orchestrate_task", .execute)
            ]
        ),
        connector(
            "FreeBuff",
            "cloud.fill",
            "Free and unlimited cloud coding agent, wired to the real freebuff CLI: install it in Harnesses, sign in once from the terminal, and its free models chat like any other engine. A connection sends prompts off the Mac; the execute tools stay blocked until you allow them.",
            [
                tool("read_account", .read, allowed: true),
                tool("send_prompt", .execute),
                tool("read_result", .read, allowed: true)
            ]
        )
    ]

    /// The full Connectors page list: the local core plus the cloud harnesses.
    static let all: [Connector] = core + cloud
}
