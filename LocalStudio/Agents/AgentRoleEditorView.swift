import Foundation
import LocalStudioCore
import SwiftUI

struct AgentRoleEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.studioTheme) private var theme
    @State private var draft: AgentRole
    @State private var validation: String?

    let team: AgentTeam
    let models: [LocalModel]
    let onSave: (AgentRole) -> Bool

    init(role: AgentRole, team: AgentTeam, models: [LocalModel], onSave: @escaping (AgentRole) -> Bool) {
        _draft = State(initialValue: role)
        self.team = team
        self.models = models
        self.onSave = onSave
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Edit role")
                        .font(theme.fonts.pageTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("Role changes apply to the next job. A running job keeps the role it started with.")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(theme.spacing.lg)

            Divider().overlay(theme.hairline)

            ScrollView {
                VStack(alignment: .leading, spacing: theme.spacing.md) {
                    identityCard
                    modelCard
                    toolsCard
                    behaviourCard
                }
                .padding(theme.spacing.lg)
            }

            if let validation {
                Text(validation)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .padding(.horizontal, theme.spacing.lg)
            }

            Divider().overlay(theme.hairline)
            HStack {
                Button("Restore kind defaults") { restoreDefaults() }
                Spacer()
                Button("Save role") { save() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(theme.spacing.lg)
        }
        .frame(width: 560, height: 700)
        .background(theme.background)
    }

    private var identityCard: some View {
        InspectorCard("Identity") {
            TextField("Name", text: $draft.name)
                .textFieldStyle(.roundedBorder)
            TextField("Title", text: $draft.title)
                .textFieldStyle(.roundedBorder)
            Picker("Role kind", selection: $draft.kind) {
                ForEach(AgentRoleKind.allCases) { kind in
                    Text(kind.title).tag(kind)
                }
            }
            Picker("Reports to", selection: $draft.reportsTo) {
                Text("Orchestrator (default)").tag(String?.none)
                ForEach(team.roles.filter { $0.id != draft.id }) { role in
                    Text(role.name).tag(Optional(role.id))
                }
            }
            Picker("Colour", selection: $draft.color) {
                ForEach(AgentRoleColor.allCases, id: \.self) { color in
                    HStack {
                        Circle().fill(color.color).frame(width: 8, height: 8)
                        Text(color.rawValue.capitalized)
                    }
                    .tag(color)
                }
            }
            HStack(spacing: 6) {
                Image(systemName: draft.symbol)
                    .foregroundStyle(draft.color.color)
                TextField("SF Symbol", text: $draft.symbol)
                    .textFieldStyle(.roundedBorder)
            }
            Toggle("Enabled", isOn: $draft.enabled)
        }
    }

    private var modelCard: some View {
        InspectorCard("Model assignment") {
            Picker("Model", selection: $draft.modelID) {
                Text("Inherit team default").tag(String?.none)
                ForEach(models) { model in
                    Text(model.displayName).tag(Optional(model.id))
                }
            }
            .pickerStyle(.menu)
            Text("Each model gets its own llama-server, so assigning a small model to a role does not evict the chat model.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var toolsCard: some View {
        InspectorCard("Capabilities") {
            ForEach(AgentTool.allCases) { tool in
                Toggle(isOn: toolBinding(tool)) {
                    HStack(spacing: 6) {
                        Image(systemName: tool.symbol)
                            .foregroundStyle(tool.isAvailableNow ? theme.textSecondary : theme.textTertiary)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(tool.title)
                                .font(theme.fonts.body)
                            if let note = tool.availabilityNote {
                                Text(note)
                                    .font(theme.fonts.caption)
                                    .foregroundStyle(theme.warning)
                            }
                        }
                    }
                }
                .toggleStyle(.switch)
            }
            Text("Read, write, dependency listing and review are enforced by the worker: a role without writeFiles cannot store artifacts, and a role without readFiles receives dependency summaries only. Image, vision, 3D, browser and shell adapters are not implemented, so those capabilities are labelled instead of being simulated.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var behaviourCard: some View {
        InspectorCard("Scheduling and mission") {
            Stepper(
                "Max concurrent jobs: \(draft.maxConcurrentJobs)",
                value: $draft.maxConcurrentJobs,
                in: 1...8
            )
            HStack {
                Text("Temperature")
                    .font(theme.fonts.body)
                Slider(value: $draft.temperature, in: 0...1.5, step: 0.05)
                Text(String(format: "%.2f", draft.temperature))
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textSecondary)
                    .frame(width: 38, alignment: .trailing)
            }
            Text("Mission")
                .font(theme.fonts.captionMedium)
                .foregroundStyle(theme.textSecondary)
            TextEditor(text: $draft.mission)
                .font(theme.fonts.body)
                .frame(minHeight: 110)
                .scrollContentBackground(.hidden)
                .padding(6)
                .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.control))
        }
    }

    private func toolBinding(_ tool: AgentTool) -> Binding<Bool> {
        Binding(
            get: { draft.tools.contains(tool) },
            set: { enabled in
                if enabled {
                    if !draft.tools.contains(tool) { draft.tools.append(tool) }
                } else {
                    draft.tools.removeAll { $0 == tool }
                }
            }
        )
    }

    private func restoreDefaults() {
        let kind = draft.kind
        draft.title = kind.title
        draft.mission = kind.defaultMission
        draft.tools = kind.defaultTools
        draft.color = kind.defaultColor
        draft.symbol = kind.symbol
    }

    private func save() {
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            validation = "A role needs a name."
            return
        }
        guard draft.mission.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else {
            validation = "A role needs a mission so the model knows what it owns."
            return
        }
        draft.name = name
        guard onSave(draft) else {
            validation = "Role not saved. Keep an enabled orchestrator and a valid reporting line."
            return
        }
        dismiss()
    }
}
