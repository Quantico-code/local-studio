import SwiftUI

struct MissionsView: View {
    @EnvironmentObject private var features: FeatureStore
    @Environment(\.studioTheme) private var theme
    @State private var showingNewMission = false
    @State private var newTitle = ""
    @State private var newGoal = ""
    @State private var pageWidth: CGFloat = 900

    private var selected: Mission? { features.selectedMission }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                if pageWidth < 700 {
                    VStack(spacing: theme.spacing.md) {
                        missionList
                        missionDetailOrEmpty
                    }
                } else {
                    HStack(alignment: .top, spacing: theme.spacing.md) {
                        missionList.frame(width: 280)
                        missionDetailOrEmpty
                    }
                }
                Text("A mission is a long-running plan with an approval gate. The shell advances the sample steps on a timer; no model is called and every step is labelled as sample work.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1_060, alignment: .leading)
            .measurePageWidth(into: $pageWidth)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
        .sheet(isPresented: $showingNewMission) {
            newMissionSheet
        }
        .onAppear { features.resumeRunningMission() }
    }

    @ViewBuilder
    private var missionDetailOrEmpty: some View {
        if let mission = selected {
            missionDetail(mission)
        } else {
            InspectorCard("Mission") {
                Text("Select a mission, or start a new one.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textTertiary)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Missions")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("\(features.missions.filter { $0.state != .complete }.count) open · \(features.missions.count) total")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.cardBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
                Button("New mission") {
                    newTitle = ""
                    newGoal = ""
                    showingNewMission = true
                }
            }
            Text("Long-running work with visible steps, a person at the gate, and a token count that never hides the cost.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var missionList: some View {
        InspectorCard("Missions") {
            ForEach(features.missions) { mission in
                Button {
                    features.selectMission(mission.id)
                } label: {
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(stateColor(mission.state))
                            .frame(width: 6, height: 6)
                            .padding(.top, 5)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(mission.title)
                                .font(theme.fonts.captionMedium)
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                            Text("\(mission.state.title) · \(doneCount(mission))/\(mission.steps.count) steps")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                            ProgressView(value: progress(mission))
                                .progressViewStyle(.linear)
                                .tint(stateColor(mission.state))
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(6)
                    .background(
                        features.selectedMissionID == mission.id ? theme.selectedBackground : Color.clear,
                        in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func missionDetail(_ mission: Mission) -> some View {
        InspectorCard("Active mission") {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(mission.title)
                        .font(theme.fonts.sectionTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text(mission.goal)
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Text(mission.state.title.uppercased())
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(0.6)
                    .foregroundStyle(stateColor(mission.state))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(stateColor(mission.state).opacity(0.12), in: Capsule())
            }

            HStack(spacing: 18) {
                stat("Tokens", "\(mission.tokens.formatted())")
                stat("Steps", "\(doneCount(mission))/\(mission.steps.count)")
                if let started = mission.started {
                    stat("Started", started.formatted(date: .omitted, time: .shortened))
                }
                Spacer()
            }

            ProgressView(value: progress(mission))
                .progressViewStyle(.linear)
                .tint(stateColor(mission.state))

            HStack(spacing: 8) {
                if mission.state == .waiting {
                    Button {
                        features.approveMission()
                    } label: {
                        Label("Approve next step", systemImage: "checkmark.seal")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.warning)
                } else if mission.state == .running {
                    Button {
                        features.pauseMission()
                    } label: {
                        Label("Pause", systemImage: "pause.fill")
                    }
                    .buttonStyle(.bordered)
                } else if mission.state != .complete {
                    Button {
                        features.startMission()
                    } label: {
                        Label("Run mission", systemImage: "play.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.accent)
                }
                Button("Reset plan") { features.resetMission() }
                    .controlSize(.small)
                Spacer()
                Text(mission.state == .complete ? "Every step finished" : "The next step starts when this one finishes")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }

            Divider().overlay(theme.hairline)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(mission.steps) { step in
                    HStack(alignment: .top, spacing: 9) {
                        stepIcon(step.status)
                            .frame(width: 16, height: 16)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.title)
                                .font(theme.fonts.captionMedium)
                                .foregroundStyle(step.status == .queued ? theme.textSecondary : theme.textPrimary)
                            Text(step.detail)
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 6)
                        if step.requiresApproval {
                            Text("approval gate")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.warning)
                        }
                        Text(step.status.title)
                            .font(theme.fonts.caption)
                            .foregroundStyle(statusColor(step.status))
                            .frame(width: 96, alignment: .trailing)
                    }
                    .padding(7)
                    .background(
                        step.status == .running || step.status == .blocking
                            ? theme.fieldBackground
                            : Color.clear,
                        in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                    )
                }
            }
            if features.missionApprovalPending {
                HStack(spacing: 7) {
                    Image(systemName: "hand.raised.fill")
                        .foregroundStyle(theme.warning)
                    Text("A person must approve the next step before the mission continues.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                }
                .padding(8)
                .background(theme.warning.opacity(0.08), in: RoundedRectangle(cornerRadius: theme.corners.badge))
            }
        }
    }

    private var newMissionSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("New mission")
                .font(theme.fonts.pageTitle)
                .foregroundStyle(theme.textPrimary)
            TextField("Title", text: $newTitle)
                .textFieldStyle(.plain)
                .padding(8)
                .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.badge))
            TextEditor(text: $newGoal)
                .font(theme.fonts.body)
                .frame(height: 90)
                .padding(6)
                .background(theme.fieldBackground)
            Text("The shell creates the same five sample steps, including one approval gate.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
            HStack {
                Spacer()
                Button("Cancel") { showingNewMission = false }
                Button("Create") {
                    features.addMission(title: newTitle, goal: newGoal)
                    showingNewMission = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 420)
        .background(theme.background)
        .environment(\.studioTheme, theme)
    }

    @ViewBuilder
    private func stepIcon(_ status: MissionStepStatus) -> some View {
        switch status {
        case .done:
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 13))
                .foregroundStyle(theme.positive)
        case .running:
            ProgressView()
                .controlSize(.mini)
        case .blocking:
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 12))
                .foregroundStyle(theme.warning)
        case .queued:
            Image(systemName: "circle")
                .font(.system(size: 12))
                .foregroundStyle(theme.textTertiary)
        }
    }

    private func statusColor(_ status: MissionStepStatus) -> Color {
        switch status {
        case .done: return theme.positive
        case .running: return theme.accent
        case .blocking: return theme.warning
        case .queued: return theme.textTertiary
        }
    }

    private func stateColor(_ state: MissionState) -> Color {
        switch state {
        case .running: return theme.positive
        case .waiting: return theme.warning
        case .complete: return Brand.mint
        case .ready, .paused: return theme.textTertiary
        }
    }

    private func doneCount(_ mission: Mission) -> Int {
        mission.steps.filter { $0.status == .done }.count
    }

    private func progress(_ mission: Mission) -> Double {
        guard !mission.steps.isEmpty else { return 0 }
        return Double(doneCount(mission)) / Double(mission.steps.count)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .medium))
                .tracking(0.6)
                .foregroundStyle(theme.textTertiary)
            Text(value)
                .font(theme.fonts.metric)
                .foregroundStyle(theme.textPrimary)
        }
    }
}
