import Foundation
import LocalStudioCore
import SwiftUI

struct AgentsView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme
    @State private var selectedRoleID: String?
    @State private var editingRole: AgentRole?
    @State private var selectedJob: AgentJob?
    @State private var deleteCandidate: AgentRole?
    @State private var confirmReplan = false
    @State private var planningTask: Task<Void, Never>?

    private var studio: AgentStudio { environment.agents }
    private var team: AgentTeam? { studio.selectedTeam }
    private var selectedRole: AgentRole? { studio.role(id: selectedRoleID) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                AgentHeaderView(
                    studio: studio,
                    selectedTeam: team,
                    onSelectTeam: { id in
                        studio.selectTeam(id: id)
                        selectedRoleID = studio.orchestrator?.id
                    },
                    onCreateTeam: {
                        studio.createGameStudioTeam()
                        selectedRoleID = studio.orchestrator?.id
                    },
                    onAddRole: { kind in
                        if let id = studio.addRole(kind: kind) {
                            selectedRoleID = id
                            editingRole = studio.role(id: id)
                        }
                    }
                )
                if let error = studio.lastError {
                    errorBanner(error)
                }
                if let team {
                    teamHeader(team)
                    AgentTopologyView(
                        team: team,
                        jobs: studio.selectedTeamJobs,
                        messages: studio.messages.filter { $0.teamID == team.id },
                        selectedRoleID: $selectedRoleID
                    )
                    HStack(alignment: .top, spacing: theme.spacing.md) {
                        goalCard(team)
                        teamSettings(team)
                            .frame(width: 286)
                    }
                    AgentJobBoardView(
                        team: team,
                        jobs: studio.selectedTeamJobs,
                        selectedJob: $selectedJob,
                        onClearFinished: { studio.clearFinishedJobs() }
                    )
                    HStack(alignment: .top, spacing: theme.spacing.md) {
                        AgentActivityCard(team: team, messages: studio.messages)
                        AgentRoleInspectorCard(
                            team: team,
                            role: selectedRole,
                            modelName: { studio.modelName(for: $0) },
                            isLocked: studio.isRunning || studio.isPlanning,
                            onEdit: { editingRole = $0 },
                            onMakeOrchestrator: { studio.setOrchestrator(roleID: $0.id) },
                            onDelete: { deleteCandidate = $0 }
                        )
                        .frame(width: 286)
                    }
                } else {
                    emptyTeam
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1080, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
        .onAppear { syncSelection() }
        .onChange(of: studio.selectedTeamID) { _, _ in syncSelection() }
        .sheet(item: $editingRole) { role in
            AgentRoleEditorView(
                role: role,
                team: team ?? AgentTeam.gameStudioTemplate(),
                models: studio.availableModels
            ) { updated in
                let saved = studio.updateRole(updated)
                if saved { selectedRoleID = updated.id }
                return saved
            }
        }
        .sheet(item: $selectedJob) { job in
            AgentJobDetailView(jobID: job.id)
        }
        .confirmationDialog(
            "Delete \(deleteCandidate?.name ?? "role")?",
            isPresented: Binding(
                get: { deleteCandidate != nil },
                set: { if !$0 { deleteCandidate = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete role", role: .destructive) {
                if let role = deleteCandidate {
                    studio.deleteRole(id: role.id)
                    selectedRoleID = studio.orchestrator?.id
                }
                deleteCandidate = nil
            }
            Button("Cancel", role: .cancel) { deleteCandidate = nil }
        } message: {
            Text("Jobs and messages already produced by this role stay in the workspace.")
        }
        .alert("Replace the current job board?", isPresented: $confirmReplan) {
            Button("Replace plan", role: .destructive) {
                startPlanning()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The current \(studio.selectedTeamJobs.count) jobs will be replaced. Artifacts already written to the agent workspace stay on disk.")
        }
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(theme.warning)
            Text(message)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(10)
        .background(theme.warning.opacity(0.08), in: RoundedRectangle(cornerRadius: theme.corners.control))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control)
                .strokeBorder(theme.warning.opacity(0.25), lineWidth: 1)
        )
    }

    private var emptyTeam: some View {
        InspectorCard("Build your studio") {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "person.3.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(Brand.cyan)
                    .frame(width: 42)
                VStack(alignment: .leading, spacing: 7) {
                    Text("Start with a real game-production team")
                        .font(theme.fonts.sectionTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("The Game Studio template ships a director, art director, reference researcher, concept artist, 3D modeller, technical artist, gameplay engineer and QA critic. Each role has its own mission, model, concurrency and tool permissions, and the orchestrator must return a validated dependency graph before any job runs.")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Image, vision, 3D, browser and shell adapters are not implemented in this build. Media roles produce concrete production briefs and prompts; they never claim a render or a build that did not happen.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Create Game Studio team") {
                        studio.createGameStudioTeam()
                        selectedRoleID = studio.orchestrator?.id
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 2)
                }
            }
        }
    }

    private func teamHeader(_ team: AgentTeam) -> some View {
        InspectorCard("Team") {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(team.name)
                        .font(theme.fonts.sectionTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("\(team.roles.count) roles · \(team.roles.filter(\.enabled).count) enabled · \(team.maxConcurrentJobs) jobs may run at once")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                }
                Spacer()
                if let orchestrator = team.orchestrator {
                    HStack(spacing: 5) {
                        Image(systemName: "crown.fill")
                            .foregroundStyle(Color(studioHex: 0xF5B84C))
                        Text("\(orchestrator.name) orchestrates")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                }
            }
        }
    }

    private func goalCard(_ team: AgentTeam) -> some View {
        InspectorCard("Goal and plan") {
            TextEditor(text: Binding(
                get: { studio.goalDraft },
                set: { studio.updateGoalDraft($0) }
            ))
            .font(theme.fonts.body)
            .frame(minHeight: 78)
            .scrollContentBackground(.hidden)
            .disabled(studio.isRunning || studio.isPlanning)
            .padding(7)
            .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.control))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.control)
                    .strokeBorder(theme.hairline, lineWidth: 1)
            )

            HStack(spacing: 8) {
                Button {
                    if studio.selectedTeamJobs.isEmpty {
                        startPlanning()
                    } else {
                        confirmReplan = true
                    }
                } label: {
                    Label(studio.isPlanning ? "Planning…" : "Plan with orchestrator", systemImage: "arrow.triangle.branch")
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    studio.isPlanning
                        || studio.isRunning
                        || studio.availableModels.isEmpty
                        || studio.goalDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )

                if studio.isPlanning {
                    Button {
                        planningTask?.cancel()
                    } label: {
                        Label("Cancel planning", systemImage: "xmark")
                    }
                    .buttonStyle(.bordered)
                } else if studio.isRunning {
                    Button {
                        studio.stop()
                    } label: {
                        Label("Stop", systemImage: "stop.fill")
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button {
                        studio.run()
                    } label: {
                        Label("Run team", systemImage: "play.fill")
                    }
                    .buttonStyle(.bordered)
                    .disabled(!studio.canRun || studio.availableModels.isEmpty)
                }

                Spacer()
                if !studio.selectedTeamJobs.isEmpty {
                    Text("\(studio.selectedTeamJobs.count) jobs")
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textTertiary)
                }
            }

            if studio.isPlanning {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("The orchestrator is decomposing the goal into a validated DAG.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                }
            }

            if studio.availableModels.isEmpty {
                Text("Add a GGUF in Models or Chat before planning. The orchestrator needs a local model; nothing is sent to a hosted service.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let summary = studio.lastPlanSummary, !summary.isEmpty {
                Text(summary)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }

            if team.goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("Tip: name the target engine, the core loop, the art direction and the acceptance check in the goal.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
        }
    }

    private func teamSettings(_ team: AgentTeam) -> some View {
        InspectorCard("Scheduling") {
            Picker("Team model", selection: Binding(
                get: { team.defaultModelID },
                set: { studio.setTeamModel($0) }
            )) {
                Text("Choose a model").tag(String?.none)
                ForEach(studio.availableModels) { model in
                    Text(model.displayName).tag(Optional(model.id))
                }
            }
            .pickerStyle(.menu)
            .disabled(studio.availableModels.isEmpty || studio.isRunning)

            Stepper(
                "Max concurrent jobs: \(team.maxConcurrentJobs)",
                value: Binding(
                    get: { team.maxConcurrentJobs },
                    set: { studio.setMaxConcurrentJobs($0) }
                ),
                in: 1...12
            )
            .disabled(studio.isRunning)

            Text("Concurrent jobs on one model share its context across parallel slots. An 8K model runs one at a time; lower the ceiling for very long jobs.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            Divider().overlay(theme.hairline)
            MetricRow(label: "Orchestrator", value: team.orchestrator?.name ?? "—")
            MetricRow(label: "Agent engines", value: "\(studio.enginePool.activeModelCount) running")
            if let error = studio.enginePool.lastError {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("Stop agent engines") {
                Task { await studio.stopEngines() }
            }
            .controlSize(.small)
            .disabled(studio.isRunning)
        }
    }

    private func startPlanning() {
        planningTask?.cancel()
        planningTask = Task { await studio.plan(goal: studio.goalDraft) }
    }

    private func syncSelection() {
        if let id = selectedRoleID, studio.role(id: id) != nil { return }
        selectedRoleID = studio.orchestrator?.id
    }
}
