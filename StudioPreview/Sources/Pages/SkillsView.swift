import SwiftUI

struct SkillsView: View {
    @EnvironmentObject private var features: FeatureStore
    @Environment(\.studioTheme) private var theme
    @State private var name = ""
    @State private var trigger = ""
    @State private var instructions = ""
    @State private var enabled = true

    private var selected: Skill? { features.selectedSkill }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                list
                if let skill = selected {
                    editor(for: skill)
                } else {
                    InspectorCard("Skill") {
                        Text("Select a skill, or add one.")
                            .font(theme.fonts.body)
                            .foregroundStyle(theme.textTertiary)
                    }
                }
                Text("A skill is a short, checkable instruction that loads on a trigger. The shell edits local definitions only; it does not call a model to test them.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1_020, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Skills")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("\(features.skills.filter(\.enabled).count) on · \(features.skills.count) total")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.cardBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
                Button("New skill") {
                    features.addSkill()
                    load()
                }
            }
            Text("Reusable rules with a trigger, an owner and a use count. Load one when its trigger fires, not all the time.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var list: some View {
        InspectorCard("Library") {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 240), spacing: 8)],
                spacing: 8
            ) {
                ForEach(features.skills) { skill in
                    Button {
                        features.selectedSkillID = skill.id
                        load()
                    } label: {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: skill.symbol)
                                .font(.system(size: 11))
                                .foregroundStyle(skill.enabled ? theme.accent : theme.textTertiary)
                                .frame(width: 15)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(skill.name)
                                    .font(theme.fonts.captionMedium)
                                    .foregroundStyle(theme.textPrimary)
                                    .lineLimit(1)
                                    .multilineTextAlignment(.leading)
                                Text("\(skill.uses) uses · \(skill.enabled ? "enabled" : "off")")
                                    .font(theme.fonts.caption)
                                    .foregroundStyle(theme.textTertiary)
                            }
                            Spacer(minLength: 0)
                            Circle()
                                .fill(skill.enabled ? theme.positive : theme.textTertiary)
                                .frame(width: 5, height: 5)
                                .padding(.top, 4)
                        }
                        .padding(7)
                        .background(
                            features.selectedSkillID == skill.id ? theme.selectedBackground : Color.clear,
                            in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func editor(for skill: Skill) -> some View {
        InspectorCard("Editor") {
            HStack(spacing: 8) {
                Image(systemName: skill.symbol)
                    .foregroundStyle(theme.accent)
                TextField("Skill name", text: $name)
                    .textFieldStyle(.plain)
                    .font(theme.fonts.sectionTitle)
                    .foregroundStyle(theme.textPrimary)
                Toggle("Enabled", isOn: $enabled)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .font(theme.fonts.caption)
            }

            Text("TRIGGER")
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.7)
                .foregroundStyle(theme.textTertiary)
            TextField("When should this skill load?", text: $trigger)
                .textFieldStyle(.plain)
                .font(theme.fonts.body)
                .padding(8)
                .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.badge))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.badge)
                        .strokeBorder(theme.hairline, lineWidth: 1)
                )

            HStack {
                Text("INSTRUCTIONS")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(0.7)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Text("\(instructions.count) characters · \(skill.uses) uses")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            TextEditor(text: $instructions)
                .font(theme.fonts.code)
                .foregroundStyle(theme.textPrimary)
                .frame(height: 190)
                .padding(6)
                .background(theme.fieldBackground)
                .clipShape(RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                        .strokeBorder(theme.hairline, lineWidth: 1)
                )

            HStack(spacing: 8) {
                Button {
                    features.updateSkill(
                        id: skill.id,
                        name: name,
                        trigger: trigger,
                        instructions: instructions,
                        enabled: enabled
                    )
                } label: {
                    Label("Save skill", systemImage: "checkmark")
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button("Revert") { load() }
                    .controlSize(.small)
                Spacer()
                Button("Delete") {
                    features.deleteSkill(skill.id)
                    load()
                }
                .controlSize(.small)
                .foregroundStyle(theme.critical)
            }

            Text("Saved locally with the other sample skills. Use counts are sample values; nothing here is executed.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .id(skill.id)
        .onAppear { load() }
        .onChange(of: features.selectedSkillID) { _ in load() }
    }

    private func load() {
        guard let skill = features.selectedSkill else { return }
        name = skill.name
        trigger = skill.trigger
        instructions = skill.instructions
        enabled = skill.enabled
    }
}
