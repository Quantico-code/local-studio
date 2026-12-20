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
            "Strong free cloud models for agentic work: the cloud plans, reasons and reviews while weaker local LLMs execute. A connection sends chat requests off the Mac; the send and orchestrate tools stay blocked until you allow them.",
            [
                tool("describe_models", .read, allowed: true),
                tool("send_prompt", .execute),
                tool("orchestrate_task", .execute)
            ]
        ),
        connector(
            "FreeBuff",
            "cloud.fill",
            "Free and unlimited cloud assistant: Buffy for everyday tasks, a coding agent that writes, runs and tests code, and Chat that returns documents. A connection sends prompts off the Mac; the risky tools stay blocked until you allow them.",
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
