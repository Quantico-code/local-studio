# Local Studio — Architecture

Working name: **Local Studio** (single constant: `AppIdentity.displayName` in `LocalStudioCore`).
Status: **M0 code written; verification blocked on the current host** (see PROGRESS.md).
Last updated: 2026-12-02.

## 1. What this app is

A native SwiftUI macOS app that discovers, downloads, runs, inspects and tunes local models for
text, images, video, documents and 3D. The app is an **orchestrator**: UI, context management,
process supervision, metrics and storage. It never implements inference, tokenisation, sampling,
an agent loop, MCP or diffusion itself. Every model runs in an existing runtime process.

Hard constraints (from the spec):

- Swift 6, strict concurrency, SwiftUI + AppKit bridges, Observation for UI state.
- macOS 14+ on Apple Silicon (Intel: llama.cpp/Ollama chat only).
- Offline-first after install; loopback-only servers; no telemetry.
- App process lean: target < 150 MB resident idle. Models live in child processes.
- Existing runtimes only. No embedded MLX, no Python in the app process, no web-view shell.

## 2. Process model

```
┌────────────────────────────── Local Studio.app (one Swift process) ─────────────────────────────┐
│  SwiftUI views ──► AppEnvironment (@Observable) ──► services (actors in LocalStudioCore)        │
│                                                        │                                       │
│                                          EventBus (typed AppEvent, AsyncStream broadcast)       │
└────────────────────────────────────────────────────────┼───────────────────────────────────────┘
                                                         │
        ┌────────────────────────────┬───────────────────┼────────────────────┬─────────────────┐
        │                            │                   │                    │                 │
  Engine processes            opencode serve        MCP servers          Media CLIs        Blender
  llama-server, mlx_lm,       (agent loop for       stdio / HTTP         mflux, mlx-gen,   + Link add-on
  oMLX, TensorFold,           Plan/Build/Mission)   (files, browser,      TRELLIS, whisper)  (TCP 127.0.0.1)
  Ollama, LM Studio,                               computer control)
  Splash, custom
        │                            │                                         │
   HTTP/SSE 127.0.0.1          HTTP/SSE 127.0.0.1                        progress on stdout
        └──────────────── model files / SSD KV cache / streamed experts ────┘
```

Rules:

- Every managed server binds `127.0.0.1` on an app-chosen free port. Per-session API key wherever
  the engine supports one (`llama-server --api-key`, oMLX `--api-key`, TensorFold always).
- Child processes get a minimal, explicit environment. Offline mode sets `HF_HUB_OFFLINE=1` etc.
- Engine stdout/stderr is captured into a bounded ring buffer (2,000 lines) and full logs on disk.
- The privileged helper is the only elevated component. Three XPC calls: read/set/reset the GPU
  wired limit. Signature-checked, clamped, never general root execution.

## 3. Targets and repository layout

```
project.yml                     XcodeGen source of truth (never hand-edit .pbxproj)
LocalStudioCore/                Local Swift package: all services, pure logic, unit tests
  Package.swift                 GRDB 7 only (approved dependency)
  Sources/LocalStudioCore/
    App/                        AppIdentity, AppPaths, AppEnvironment (composition root)
    Design/                     Theme tokens, brand gradient, mode accents, motion
    Database/                   GRDB actor, migrations, records
    Events/                     AppEvent, EventBus
    Hardware/                   HardwareProfiler, ChipDatabase, system probes, app memory
    Settings/                   AppSettings model, SettingsStore (@Observable, JSON file)
    Formatting/                 deterministic byte/number formatting
  Tests/LocalStudioCoreTests/   full unit suite (SPM)
LocalStudio/                    app target
  LocalStudioApp.swift          scenes (main window + Settings), termination flush
  Shell/                        WindowShell, page router, right-panel host, sidebar
  Chat/                         chat home placeholder (real chat lands in M1)
  Inspector/                    Inspector panel and metric cards
  Preview/                      Preview panel empty state (viewers land in M6)
  Debug/                        M0 hardware/storage/settings/event-log diagnostics
  Resources/catalog.json        bundled catalog (schema only until M3 verification)
LocalStudioHelper/              launchd daemon stub (XPC implemented in M5)
LocalStudioTests/               app-level XCTest bundle (run by xcodebuild test)
scripts/verify.sh               static checks + build/test when a full Xcode is present
```

Feature folders, not layer folders, inside the app target. Files target < 400 lines, one type per
view/service file.

## 4. Core services

M0's long-lived services are `EventBus`, `HardwareProfiler` and `AppDatabase` (actors) and
`SettingsStore` (an `@MainActor` `@Observable` class). Protocols are introduced when an adapter
needs a test double (M1+), not speculatively. The remaining services are designed here and land
in the milestone named.

| Service | Job | Milestone |
|---|---|---|
| `HardwareProfiler` | Chip, cores, RAM, bandwidth lookup, macOS, disk, Metal working set, GPU wired limit | M0 |
| `EventBus` | Typed broadcast of every phase/progress/metric event | M0 |
| `AppDatabase` | GRDB (SQLite WAL) chats, messages, projects, migrations | M0 |
| `SettingsStore` | Typed app settings, debounced atomic JSON persistence | M0 |
| `EngineManager` + adapters | Detect/install/start/stop/health/restart/idle-unload engines | M1–M2 |
| `ModelStore` | Bundled + refreshed catalog, library index, GGUF/MLX metadata | M3 |
| `DownloadManager` | Resumable HF downloads, SHA-256, `ollama pull`, `lms get` | M3 |
| `MemoryPlanner` | Pure RAM/fit estimates; measured-load corrections | M3 |
| `ChatStore` | Chat/message persistence, branches, FTS5 search, KV handles | M4 |
| `ContextBuilder` | Mode prompt + skills + tools + scene + docs + history within budget | M4/M7 |
| `GenerationService` | Streaming OpenAI/Ollama/Anthropic-compatible requests → typed events | M1 |
| `MetricsHub` | Live metrics, source attribution, sampling only while visible | M1/M5 |
| `MCPHost` | Server lifecycle, tool schemas, permission gate, audit log | M7 |
| `AgentBridge` | `opencode serve` provider config, agent mapping, session streaming | M7 |
| `MediaService` | One-heavy-job queue, CLI progress parsing, outputs in `media/` | M8/M9 |
| `BlenderBridge` | Link add-on socket, scene cache, attributed diffs, screenshots | M9 |
| `HelperClient` | XPC to privileged helper | M5 |
| `PermissionsManager` | Accessibility, Screen Recording, Automation, mic, FDA status | M7/M12 |
| `OfflineGuard` | Reachability, offline switch, child-process env | M2 |

## 5. Event flow (contract for every progress surface)

```
service ──publish(AppEvent)──► EventBus actor ──AsyncStream──► subscribers
                                                              ├─ Inspector timeline
                                                              ├─ sidebar engine strip
                                                              ├─ Pip phase state machine
                                                              ├─ menu bar item
                                                              └─ Logs / metrics history
```

`AppEvent` (M0 definition, extended never repurposed):

- `engineState`, `downloadProgress`, `modelLoadProgress`, `promptProgress`
- `firstToken`, `token(kind: content|reasoning)`, `toolCall(started|finished)`
- `usage`, `jobProgress`, `blenderSceneChanged`, `error`
- `hardwareScanned` (M0; also useful to the onboarding/debug UI)

Every subscriber sees the same ordered stream per publisher; the bus uses a bounded buffer
(newest 1,024) so a stalled UI can never grow memory without limit. It also keeps the last 200
events for an optional replay to a late diagnostics subscriber; this is a bounded debug
convenience, not authoritative state. Progress bars, the Inspector, Pip and the menu bar all
derive from this one source, so they cannot disagree.

Numbers in the UI carry a source glyph: **engine-reported**, **app-measured**, **estimated**.
M0 ships the `MetricSource` enum and uses it on hardware/app-memory values.

## 6. Storage

```
~/Library/Application Support/LocalStudio/
  db.sqlite          GRDB, WAL (DatabasePool)
  settings.json      AppSettings (atomic write, debounced)
  models/            user-movable via Settings in M3 (no symlinks)
  runtimes/          native binaries + uv envs + managed node
  media/{images,videos,3d}/  outputs + JSON sidecars
  kv-cache/          saved prompt caches, LRU budget
  logs/              full engine/app logs
  skills/            SKILL.md folders
  connectors/        MCP server configs (secrets only in Keychain)
```

M0 schema (`v1_initial` migration): `project`, `chat`, `message`. Messages carry parent IDs for
branching, JSON columns for attachments/tool calls/metrics, and a per-message model ID because a
chat may change models mid-conversation. Foreign keys are on; deleting a chat cascades messages.
FTS5 search is a separate migration in M4 after an `isFTS5Available` probe, so a system SQLite
without FTS5 degrades to `LIKE` search instead of failing to launch.

## 7. Memory governance

The app never embeds a model. `MemoryPlanner` (M3) will compute, as pure functions:

```
weights (real file bytes, or params × bits/weight)
+ KV cache (2 × layers × kvHeads × headDim × context × elementBytes × slots)
+ vision projector + draft model weights/KV + engine buffers
≤ GPU working set (Metal recommended, or user override) − loaded models − macOS reserve
```

Fit badges (`Runs great / Tight / Runs from SSD / Won't fit / Needs …`) are derived from that
calculation, not from a curated table. Estimated speed is labelled `≈ est.` and replaced by the
measured value after the first real run. The GPU override is a separate privileged helper with a
30-second auto-revert; no engine is ever given permission to wire all memory.

The app's own footprint is measured with `task_info(TASK_VM_INFO).phys_footprint` and displayed
next to engine memory. M0's debug page is the first place this is visible.

## 8. Engine layer

`EngineAdapter` actor (defined in M1 in `LocalStudioCore/Engines/`):

```swift
protocol EngineAdapter: Actor {
    var id: EngineID { get }
    var capabilities: EngineCapabilities { get }
    func requirements() -> EngineRequirements
    func detect() async -> EngineInstallState
    func install(progress: @Sendable (InstallProgress) -> Void) async throws
    func start(model: LocalModel, config: EngineConfig) async throws -> EngineSession
    func stop() async
    func settingsSchema(version: String) -> [SettingDescriptor]
}
```

Each adapter wraps a trusted runtime (llama.cpp, MLX, oMLX, TensorFold, Ollama, LM Studio, Splash,
custom). Settings UIs are generated from `SettingDescriptor` built from the installed version's
`--help`/docs, plus an "Extra arguments" escape hatch. No adapter re-implements tokenisation or
sampling; `/tokenize`, `/props`, `/slots`, `/metrics`, `/health` and the engines' own timings are
the sources of truth.

Auto engine order (until benchmarks exist): Splash (if model+hardware qualify) → oMLX for MLX →
llama.cpp for GGUF → Ollama for tags. After "Benchmark on this Mac", Auto uses the measured
fastest engine for that model. Users override per model and per chat.

## 9. Agent, tools and Blender

- Plan/Build/Mission run through `opencode serve`; its provider points at the active local
  engine's OpenAI-compatible endpoint. Modes map to opencode agents with permissions and prompts.
- All tools reach models as MCP tools (MCPHost or opencode's MCP config), so approvals, the audit
  log and the global stop have one implementation.
- Blender: existing MCP server (official or community) for actions, plus the bundled "Local Studio
  Link" Python add-on for push events. Diffs are debounced, hashed per object and rendered into a
  ~1,500-token `{{blender_scene}}` block, attributed "You" vs "Model". Model edits take an undo
  checkpoint first.

## 10. Security, offline and privacy

- Loopback only; random ports; per-session keys; minimal child environments.
- Secrets in Keychain only, redacted from logs and the raw request viewer.
- Untrusted content (web pages, files, tool output) is wrapped and labelled as data; system
  prompts state that such text never issues instructions.
- Destructive file actions go to the Trash. Folder scopes are enforced in the tool gate.
- Offline mode: UI disables network tools with an exact reason, child processes get
  `HF_HUB_OFFLINE=1`, and every installed feature keeps working.
- No telemetry, analytics or remote crash reporting. Crash logs stay on disk.

## 11. Distribution

Developer ID signed, notarized, hardened runtime, **not sandboxed** (it must spawn engines, a
launchd daemon and control other apps). Therefore not Mac App Store. Signing/notarisation script
and hardened runtime are M12; M0 builds ad-hoc locally.

## 12. Current implementation state (M0)

Implemented in source:

- XcodeGen project with app, core package, helper stub and test bundle; one scheme.
- `AppIdentity`, `AppPaths`, `EventBus`/`AppEvent`, `AppSettings`/`SettingsStore`.
- GRDB `AppDatabase` with v1 migration and chat/message/project records.
- `HardwareProfiler` (sysctl + Metal + IOKit + disk), chip bandwidth lookup, byte formatting,
  `AppMemoryProbe`.
- Theme tokens (dark/light/system), brand gradient, mode accents, motion springs.
- Shell: sidebar, page router, right-panel host (Inspector + Preview, tabbed when narrow),
  chat home placeholder, Inspector cards with real hardware/app-memory values, Debug page.
- Initial Settings scene (General, Appearance, Advanced) bound to the real settings store;
  a verification surface for M0, with the full Settings page landing in M12.

Not yet: engines, chat, catalog entries, models, downloads, metrics streams, MCP, media, Blender.
See PROGRESS.md for milestone checkboxes and unresolved `// VERIFY:` items.
