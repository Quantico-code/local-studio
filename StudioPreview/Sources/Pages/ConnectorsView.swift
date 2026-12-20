import SwiftUI

struct ConnectorsView: View {
    @EnvironmentObject private var features: FeatureStore
    @Environment(\.studioTheme) private var theme
    @State private var showingAdd = false
    @State private var newName = ""
    @State private var newSummary = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                policyCard
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 288), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(features.connectors) { connector in
                        connectorCard(connector)
                    }
                }
                Text("Connectors are described by the tools they expose, not by a logo. A tool's risk is fixed by the shell; connecting a service never quietly grants a write or a command.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1_080, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
        .sheet(isPresented: $showingAdd) {
            addSheet
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Connectors")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("\(connectedCount) connected · \(toolCount) tools")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.cardBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
                Button("Add connector…") {
                    newName = ""
                    newSummary = ""
                    showingAdd = true
                }
            }
            Text("Local services, MCP tools and cloud harnesses the agent may use. Each tool carries its risk, and the risky ones stay off until you allow them.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var connectedCount: Int {
        features.connectors.filter(\.connected).count
    }

    private var toolCount: Int {
        features.connectors.reduce(0) { $0 + $1.tools.count }
    }

    private var policyCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkerboard.shield")
                .font(.system(size: 14))
                .foregroundStyle(theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("Least privilege")
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textPrimary)
                Text("Read tools may run without a prompt. Write and execute tools are blocked by default and disconnect with their service. The shell shows the same rules the full app uses.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(11)
        .background(
            theme.accent.opacity(theme.isLit ? 0.07 : 0.05),
            in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.accent.opacity(0.18), lineWidth: 1)
        )
    }

    private func connectorCard(_ connector: Connector) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                        .fill(theme.fieldBackground)
                        .frame(width: 28, height: 28)
                    Image(systemName: connector.symbol)
                        .font(.system(size: 13))
                        .foregroundStyle(connector.connected ? theme.accent : theme.textTertiary)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(connector.name)
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    Text(connector.connected ? "connected" : "not connected")
                        .font(theme.fonts.caption)
                        .foregroundStyle(connector.connected ? theme.positive : theme.textTertiary)
                }
                Spacer()
                Button(connector.connected ? "Disconnect" : "Connect") {
                    features.toggleConnector(connector.id)
                }
                .controlSize(.small)
            }

            Text(connector.summary)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 28, alignment: .topLeading)

            Divider().overlay(theme.hairline)

            ForEach(connector.tools) { tool in
                HStack(spacing: 7) {
                    Button {
                        features.toggleTool(connectorID: connector.id, toolID: tool.id)
                    } label: {
                        Image(systemName: tool.allowed ? "checkmark.square.fill" : "square")
                            .font(.system(size: 12))
                            .foregroundStyle(tool.allowed ? theme.accent : theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .help(tool.allowed ? "Block this tool" : "Allow this tool")

                    Text(tool.name)
                        .font(theme.fonts.code)
                        .foregroundStyle(theme.textPrimary)
                    riskBadge(tool.risk)
                    Spacer()
                    Text(tool.allowed ? "allowed" : "blocked")
                        .font(theme.fonts.caption)
                        .foregroundStyle(tool.allowed ? theme.textSecondary : theme.textTertiary)
                }
                .opacity(connector.connected ? 1 : 0.55)
            }

            Text("\(connector.tools.filter(\.allowed).count)/\(connector.tools.count) tools allowed")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            theme.cardBackground.opacity(theme.isLit ? 0.82 : 1),
            in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }

    private func riskBadge(_ risk: ToolRisk) -> some View {
        Text(risk.title.lowercased())
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(color(for: risk))
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(color(for: risk).opacity(0.10), in: Capsule())
    }

    private func color(for risk: ToolRisk) -> Color {
        switch risk {
        case .read: return theme.textTertiary
        case .write: return theme.warning
        case .execute: return theme.critical
        }
    }

    private var addSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Add connector")
                .font(theme.fonts.pageTitle)
                .foregroundStyle(theme.textPrimary)
            TextField("Name", text: $newName)
                .textFieldStyle(.roundedBorder)
            TextField("What it can do (optional)", text: $newSummary)
                .textFieldStyle(.roundedBorder)
            Text("Adds a local definition with two tools: a read handshake and a blocked run_tool. It does not launch a server or open a socket.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Cancel") { showingAdd = false }
                Button("Add") {
                    features.addConnector(name: newName, summary: newSummary)
                    showingAdd = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 400)
        .background(theme.background)
    }
}
