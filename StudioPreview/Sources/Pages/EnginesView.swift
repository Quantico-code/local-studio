import AppKit
import SwiftUI

/// The harness picker. Quanti AI never embeds inference: it selects an installed
/// harness and submits each request in that harness's documented format.
struct EnginesView: View {
    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var harness: HarnessStore
    @Environment(\.studioTheme) private var theme

    @State private var baseURL = ""
    @State private var model = ""
    @State private var executablePath = ""
    @State private var workingDirectory = ""
    @State private var apiKey = ""
    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                ShopEngineStrip()
                routeCard
                if harness.isSample {
                    sampleCard
                } else {
                    configurationCard
                    ContextCard()
                    formatCard
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
        .onAppear {
            harness.start()
            syncFields()
        }
        .onChange(of: harness.activeID) { _ in syncFields() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Harnesses")
                .font(theme.fonts.pageTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Pick the engine and Quanti AI sends chat through it in its own format — MLX, Ollama, llama.cpp or another OpenAI-compatible server, or a CLI harness in the background. The Model Shop downloads models for MLX, Ollama and llama.cpp; Use in the library opens Chat on the right route.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var routeCard: some View {
        InspectorCard("Chat route") {
            Text("The selected row is used for every new chat message. MLX, Ollama and llama.cpp are the three engines the Model Shop installs into. Switching routes never rewrites history.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)

            sampleRow

            ForEach(HarnessPreset.all) { preset in
                presetRow(preset)
            }
        }
    }

    private var sampleRow: some View {
        Button {
            harness.select("sample")
        } label: {
            HStack(spacing: 9) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.warning)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Offline sample")
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    Text("Canned replies · no network · no model")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                }
                Spacer()
                Text("SAMPLE")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(theme.warning)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(theme.warning.opacity(0.12), in: Capsule())
                selectionMark(harness.isSample)
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func presetRow(_ preset: HarnessPreset) -> some View {
        let status = harness.status(for: preset)
        let selected = harness.activeID == preset.id
        return Button {
            harness.select(preset.id)
        } label: {
            HStack(spacing: 9) {
                Image(systemName: preset.symbol)
                    .font(.system(size: 12))
                    .foregroundStyle(Color(studioHex: preset.accentHex))
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(preset.name)
                            .font(theme.fonts.bodyMedium)
                            .foregroundStyle(theme.textPrimary)
                        if preset.isCloud {
                            Text("CLOUD")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(theme.warning)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(theme.warning.opacity(0.12), in: Capsule())
                        }
                    }
                    Text("\(preset.maker) · \(status.label)")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Text(preset.format.badge)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(theme.textSecondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(theme.fieldBackground, in: Capsule())
                Circle()
                    .fill(statusColor(status))
                    .frame(width: 6, height: 6)
                selectionMark(selected)
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func selectionMark(_ selected: Bool) -> some View {
        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 12))
            .foregroundStyle(selected ? theme.positive : theme.textTertiary)
    }

    private var configurationCard: some View {
        guard let preset = harness.activePreset else { return AnyView(EmptyView()) }
        return AnyView(InspectorCard("\(preset.name) settings") {
            Text(preset.summary)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if preset.transport == .http {
                field("Base URL", text: $baseURL, hint: "e.g. \(preset.defaultBaseURL)")
            }

            if preset.acceptsPromptModel {
                field("Model", text: $model, hint: preset.modelHint)
                if preset.id == "ollama" && !harness.ollamaModels.isEmpty {
                    HStack(spacing: 6) {
                        Text("Installed")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                        ForEach(harness.ollamaModels.prefix(4)) { installed in
                            Button(installed.name) {
                                model = installed.name
                            }
                            .buttonStyle(.borderless)
                            .font(theme.fonts.caption)
                        }
                        Spacer()
                    }
                }
            } else {
                Text("\(preset.name) selects its own model from its own configuration. Quanti AI does not pass a model name here.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if preset.isCLI {
                HStack(spacing: 8) {
                    field("Executable", text: $executablePath, hint: preset.executable ?? "path to executable")
                    Button("Choose…") { chooseExecutable() }
                        .controlSize(.small)
                }
                HStack(spacing: 8) {
                    field("Working folder", text: $workingDirectory, hint: NSHomeDirectory())
                    Button("Choose…") { chooseFolder() }
                        .controlSize(.small)
                }
            }

            if preset.needsKey {
                VStack(alignment: .leading, spacing: 4) {
                    Text("API key")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                    HStack(spacing: 8) {
                        SecureField(harness.hasKey(for: preset) ? "Saved in Keychain — paste to replace" : "Paste key", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                        Button("Save") {
                            harness.saveKey(apiKey, for: preset)
                            apiKey = ""
                        }
                        .disabled(apiKey.trimmingCharacters(in: .whitespaces).isEmpty)
                        if harness.hasKey(for: preset) {
                            Button("Clear") {
                                harness.clearKey(for: preset)
                                apiKey = ""
                            }
                        }
                    }
                    Text("Stored in the login Keychain under uk.pagevo.quanti.harness. It is never written to the project or UserDefaults.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                }
            }

            HStack(spacing: 8) {
                Button("Save & detect") { saveFields() }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.accent)
                Button("Detect") { harness.detect(preset) }
                if preset.id == "ollama" {
                    Button("Refresh models") { harness.refreshOllama() }
                }
                Spacer()
                Link("Official docs", destination: preset.docs)
                    .font(theme.fonts.captionMedium)
            }

            HStack(spacing: 7) {
                Circle()
                    .fill(statusColor(harness.status(for: preset)))
                    .frame(width: 6, height: 6)
                Text(harness.status(for: preset).label)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                if harness.isRunning {
                    Text("Streaming")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.positive)
                }
            }

            Divider().overlay(theme.hairline)
            installRow(preset)
        })
    }

    private func installRow(_ preset: HarnessPreset) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("Install / start")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Button(copied ? "Copied" : "Copy") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(preset.install, forType: .string)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { copied = false }
                }
                .buttonStyle(.borderless)
                .font(theme.fonts.caption)
            }
            Text(preset.install)
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textSecondary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            if preset.isCLI {
                Text("Quanti AI launches the executable per prompt and streams its output. It never uses a shell.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
        }
    }

    private var formatCard: some View {
        guard let preset = harness.activePreset else { return AnyView(EmptyView()) }
        let config = harness.config(for: preset)
        return AnyView(InspectorCard("Wire format") {
            Text("This is the exact request Quanti AI builds for \(preset.name). There is no shared adapter layer pretending every harness is the same.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Text(HarnessFormats.requestPreview(
                preset: preset,
                config: config,
                numContext: HarnessStore.ownsContext(preset) ? harness.contextLimit : nil
            ))
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textSecondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(9)
                .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
            MetricRow(label: "Transport", value: preset.isCLI ? "Process · stdout" : "HTTP · loopback or cloud")
            MetricRow(label: "Streaming", value: preset.format == .plainText ? "stdout chunks" : preset.format.rawValue)
            MetricRow(label: "Chat route", value: harness.activeName)
        })
    }

    private var sampleCard: some View {
        InspectorCard("Offline sample") {
            Text("The sample route uses the canned replies that shipped with the preview. It never opens a socket, so it is the safe choice when no harness is running. Select any row above to go live.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Switch to a real harness when you want actual tokens, token speeds, memory loading and context counts.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }

    private func field(_ label: String, text: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
            TextField(hint, text: text)
                .textFieldStyle(.roundedBorder)
                .font(theme.fonts.bodyMedium)
        }
    }

    private func syncFields() {
        guard let preset = harness.activePreset else { return }
        let config = harness.config(for: preset)
        baseURL = config.baseURL
        model = config.model
        executablePath = config.executablePath
        workingDirectory = config.workingDirectory
        apiKey = ""
    }

    private func saveFields() {
        guard let preset = harness.activePreset else { return }
        let config = HarnessConfig(
            baseURL: baseURL,
            model: model,
            executablePath: executablePath,
            workingDirectory: workingDirectory
        )
        harness.update(config, for: preset)
    }

    private func chooseExecutable() {
        let panel = NSOpenPanel()
        panel.title = "Choose executable"
        panel.prompt = "Choose"
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        executablePath = url.path
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = "Choose working folder"
        panel.prompt = "Choose"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        workingDirectory = url.path
    }

    private func statusColor(_ status: HarnessStatus) -> Color {
        switch status.tone {
        case "ok": return theme.positive
        case "warn": return theme.warning
        case "bad": return theme.critical
        default: return theme.textTertiary
        }
    }
}
