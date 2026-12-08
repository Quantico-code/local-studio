# Local Studio — Progress

Status legend: `[x]` implemented and checked as far as this host allows · `[~]` **not verified**
(build or runtime) · `[ ]` not started · `[!]` blocked (reason given).

**Build environment note (2026-12-02).** The machine this turn ran on is an Intel MacBook Air
(MacBookAir7,2, 8 GB, macOS 12.7.6) with Command Line Tools only: no full Xcode and only the
older CLT SDK, so the Swift 6.1 toolchain and macOS 14 deployment target cannot be built here.
`xcodebuild build` / `xcodebuild test` **cannot run here**, so M0 cannot be compiled, launched or
memory-profiled on this host. The project itself generates: XcodeGen 2.42.0 (downloaded to a temp
folder, not installed system-wide) ran successfully against `project.yml` and produced the app,
helper, test and local-package wiring plus a valid Info.plist. Run `scripts/verify.sh` on a Mac
with Xcode 16.3+ (Swift 6.1; macOS 14 deployment target) to complete M0. `./scripts/verify.sh` exits 2 when it cannot
build; `./scripts/verify.sh --static-only` is the explicit static-only check.

### Checks actually run on this host (2026-12-02)

- [x] `swiftc -parse` on all 110 Swift files (Swift 5.7 parser) — no syntax errors.
- [x] `swiftc -typecheck` on the Foundation/IOKit-only core (13 files: identity, paths, modes,
      metric source, byte/hardware formatting, chip table, snapshot, sysctl/GPU probes, profiler,
      app memory, events) — clean, Swift 5.7.
- [x] `xcodegen generate` (2.42.0) — succeeded; generated project has LocalStudio app, helper
      tool, LocalStudioTests and the LocalStudioCore local package; scheme and test host present.
- [x] `plutil -lint LocalStudio/Info.plist` — OK (usage strings, minimum macOS 14.0).
- [x] `catalog.json` valid JSON (schemaVersion 1, zero unverified entries); `project.yml` valid YAML.
- [x] All Swift files under 400 lines.
- [x] Agent core (roles, jobs, teams, scheduler, output parser, worker, planner and follow-up
      planner) typechecked with Swift 5.7 against the shared engine types; no diagnostics.
- [x] `AgentStudio` typechecked with a stripped Observation/stub harness (the host SDK has no
      Observation macro); scheduler/parser/team and follow-up compiled harnesses passed all
      assertions.
- [!] `xcodebuild build` / `xcodebuild test` — blocked: no Xcode on this host.
- [!] `swift test --package-path LocalStudioCore` — blocked: the installed Swift 5.7.1
      toolchain cannot build this Swift 6 package (`PackageDescription`/`XCTest` unavailable
      here); the GRDB layer is therefore not type-checked yet.
- [!] Launch, idle-memory measurement, Debug-page M2 Max check — require the target Mac.

Target development machine for acceptance: MacBook Pro, Apple M2 Max, 64 GB.

### StudioPreview · every page implemented — 2026-12-03

The standalone macOS 12 preview shell no longer has placeholder pages. Image, video, 3D,
knowledge, missions, browser, connectors and skills are real views over one `FeatureStore`
with labelled sample data. `PlaceholderPage` is removed and `PageRouter` has no default.

- [x] Image: prompt composer, sampling controls, bundled gallery, selected still + metadata,
  a 2.2 s local generation simulation, and a Preview-panel still.
- [x] Video: storyboard player with a moving playhead (bundled stills, no decoder), shot list,
  project queue and a simulated storyboard build.
- [x] 3D: Canvas wireframe ridge (16 × 20 quads, 357 verts / 640 tris), orbit controls, four
  material tints, real Wavefront OBJ export. The Blender button is a labelled sample status.
- [x] Knowledge: local text import, chunking, reindex simulation, chunk search with page cites.
- [x] Missions: steps, token count, approval gate, run/pause/approve/reset, new-mission sheet.
- [x] Browser: real WKWebView, bundled start page, back/forward/reload, session log,
  non-persistent data store and a remote-loading switch that cancels navigation.
- [x] Connectors: per-tool risk and allow switches, connect/disconnect, add definition only.
- [x] Skills: grid, editor, add/save/revert/delete; local definitions only.
- [x] `--page=<rawValue>` launch argument opens any page for screenshots.
- [x] Optimized `swiftc` build: 66 preview files, no compiler diagnostics.
- [x] `./scripts/verify.sh --static-only`: 126 app/core files and 66 preview files parsed,
  every Swift file under 400 lines; catalog and project.yml valid.
- [x] Headless harness (`StudioPreview/test.sh`, same sources minus App.swift) run: 45 checks pass;
  covering indexed-only search, imported page citations, file/javascript URL refusal, image and
  video timer completion, mission gate/approve/pause/reset plus cross-mission timer ownership,
  connector grants, blockout counts, the GPU parser/live read and Xenon bridge arithmetic.
  The bridge test also runs the fixture with no sleeps to cover a fast exit.
- [x] Xenon-1 Prime/Apex metadata, gated install/copy commands, setup script, Python bridge and
  Models/3D UI. The bridge test runs against `Tests/Fixtures/xenon` and writes a PNG plus GLB.
  Real inference is not possible on this Intel Mac; the UI disables it and says why.
- [x] Live sidebar telemetry: GPU read from `ioreg` IOAccelerator `PerformanceStatistics`, a
  token-rate sparkline from the sample chat, a context donut and image/mesh/Xenon timings.
- [x] Fresh-eyes state fixes: idle `stop()` no longer commits a completed chat, assistant IDs
  clear after a stream, image durations are recorded, selecting a video stops the old playhead,
  and turning remote browsing off returns the web view to the bundled start page.
- [x] Live launch on the Intel host: sidebar GPU/token/context charts update, chat streams
  through the real composer, sidebar scrolls to the lower telemetry tiles, Models and both
  Xenon tiers render with a correctly disabled Run, and section switching works.
- [x] Markdown replies render paragraphs, bullets, ordered lists, fenced code and tables;
  the macOS 12-incompatible `flag.checkered` symbol was replaced with `flag.fill`.
- [x] Xenon process ownership: unique generation per launch, file-backed stdout/stderr read after
  exit (no reader race), final line always parsed, stale callbacks cannot touch new state, and
  cancel keeps the child owned until termination so a restart cannot overlap it.
- [!] Fresh screenshots of the final binary are blocked: macOS Screen Time now shows its
  "Time Limit" dialog for Local Studio Shell. Earlier screenshots of video, 3D, knowledge,
  missions, browser, connectors, chat, image and skills were inspected; clicks and the Preview
  panel were never exercised by a human or automated UI test.
- [x] Responsive layout: two-column pages switch to one column under a 700 pt page width, Browser
  hides its session sidebar under 720 pt, and both right panels share one tab under 1,700 pt.
- [x] 3D viewport, mesh counters and OBJ export share one `RidgeBlockout` height field and grid.
- [~] First painting of the image page takes ~15 s on this 2014 MacBook Air; other pages take
  ~6–8 s. This is startup layout time, not a deadlock or a timer.

### Forge · idea → build → capture → review — 2026-12-08

Forge is a new top-level page in the app and in Hearth. Freebuff sets a direction, a material
recipe and a form for each asset, then hands the brief to Qwen 4. Qwen builds a proxy mesh and
material sheet, prompts Flux for the frame and Trellis.2 for the mesh, captures five views and
returns them. Freebuff compares the hero view with the approved frame, writes exact patches, and
Qwen rebuilds. An asset is accepted at 0.90 with no major or blocking findings; the next asset
then starts, across two rounds.

- [x] `ForgeKit` (pipeline) and `ForgeUI` (page) are shared sources in the app target and in
      `StudioPreview`; the page is not copied.
- [x] Three authored directions (Frostfall, Ember, Signal) × four assets (reliquary, lantern,
      shard, plinth) × two rounds. Every first pass starts off the sheet: narrower form, fewer
      facets, drifted trim and finish.
- [x] Real work product: per asset an approved PNG, five captures (hero 3/4, front, side, detail,
      wireframe), a texture sheet and a Wavefront OBJ; per run a contact sheet.
- [x] Measured review, not canned text: 96×96 alpha coverage, silhouette coverage/IoU, bounding-box
      aspect, edge density, symmetric palette distance and material colour/finish distance.
      Findings carry `ForgeFormPatch` values; applying a review mutates the form and trim colour.
- [x] Live run: step log, asset rail with thumbnails/scores/verdicts, run board, capture strip,
      findings, notes to Qwen 4 while paused, accept override, retry asset or blocked step, new run.
- [x] Runs keep ticking off-page, pause/resume, and reload after relaunch from `run.json` plus the
      images and meshes on disk.
- [x] `scripts/forge-probe.swift`: three directions complete (12 assets, 60 captures); every asset
      accepted, scores never go backwards, no major findings at acceptance, every finished step is
      timestamped, OBJ faces exist, captures and the approved frame exist, reload keeps review
      history, and different assets do not compare as identical. `verify.sh --static-only` runs it.
- [x] Shell harness: the same loop through `ForgeRunner` (the store's engine) starts off-sheet,
      revises, accepts, writes a contact sheet, reloads, and pauses without advancing.
- [x] Store probe (`scripts/forge-store-probe.swift`): pause while the critique is running, edit
      and send notes, then pause during a later rebuild and send notes again. Both paths pass: no
      duplicate critique/revise, exactly one new attempt, held notes retired by the next review,
      and the run reloads.
- [x] Static gate: all Swift files parse; every file under 400 lines; shell copies match; the forge
      and forge-store probes pass.
- [~] The macOS 14 app is **not built or run** here (no Xcode). The shell compiles ForgeKit and
      ForgeUI under Swift 5.7, but that is not verification of the app build or XCTest.
- [~] Flux, Trellis.2 and Qwen 4 are **not called**: no process, network or weights. The frame,
      texture sheet, proxy mesh and captures are rendered locally from the same form the plan
      describes, so the loop and its numbers are real while the model handoffs are stood in for.
      The page marks both engines "local stand-in" and says this in its footer. The Xenon bridge on
      Models stays the real Qwen-Image/TRELLIS.2 path.
- [~] The three directions are authored catalogue data, not a live Freebuff planning call; picking
      one is how the brief is chosen.
- [~] UI: the page was rendered offscreen at 1,400 pt (two-column: queue and activity left, board,
      frames and review right) and 1,000 pt (stacked) and inspected. The notes editor follows the
      theme. No button was clicked, and the macOS 14 app was not built; the store path is covered
      by `scripts/forge-store-probe.swift` instead.

## Milestones

### Agent Studio · multi-agent orchestration — source complete, build/runtime unverified

Added a first-class Agent Studio on top of the existing local engine layer. It is not a
simulation: the orchestrator asks a local OpenAI-compatible model for a JSON plan, validates the
dependency graph, and the scheduler runs independent jobs concurrently through separate
llama-server sessions. Each worker writes real files under
`~/Library/Application Support/LocalStudio/agents/workspace/<team>/<job>/` and returns a JSON
summary, artifacts and optional handoff.

- [x] Editable role model (mission, kind, model override, tools, concurrency, reports-to, colour,
      temperature, enabled) and an editable team (goal, default model, concurrency, orchestrator).
- [x] Game Studio template: director/orchestrator, art director, reference researcher, concept
      artist, 3D modeller, technical artist, gameplay engineer and QA critic.
- [x] Dependency-aware scheduler with team and per-role concurrency limits, blocked propagation,
      retry recovery for blocked dependents, priority ordering and a live job board.
- [x] Orchestrator planner with a validated JSON contract (no cycles, known/enabled roles,
      bounded job count) and a worker contract with artifacts, summary and optional handoff.
- [x] Per-model `AgentEnginePool`, separate from the chat engine, so a role-specific GGUF does not
      evict the chat model. Agent servers use parallel slots when the model has at least 8K of
      context per slot; an 8K model falls back to one request at a time rather than starving jobs.
- [x] Visual topology with orchestrator crown, reports-to edges, live handoff edges, active state,
      role inspector/editor and activity feed.
- [x] Snapshot persistence in `agents/state.json`; running jobs stop and engines shut down on app
      termination.
- [x] Unit-test sources for scheduler gating/concurrency, template validation, output parsing,
      plan validation and bounded handoff/review jobs.
- [x] Pure agent core typechecked with Swift 5.7; `AgentStudio` typechecked with a stripped
      Observation/stub harness; a compiled scheduler/parser/team harness passed all assertions.
- [~] SwiftUI views, `@Observable`, XCTest, app launch and real model runs are **not verified** —
      no full Xcode/macOS 14 SDK and no installed llama-server/GGUF on this host.
- [!] Image, vision, 3D, browser and shell tools are labelled unavailable in the role editor and
      worker prompt. Media roles produce production specs/prompts; they do not claim renders.

### M0 · Skeleton — code complete, verification pending

Build: XcodeGen project and targets, Theme, the window shell with placeholder sidebar, Inspector
and Preview, EventBus, GRDB with migrations, settings store, HardwareProfiler with a debug page.

- [x] `project.yml` with LocalStudio, LocalStudioCore package, LocalStudioHelper stub, LocalStudioTests
- [x] One scheme (`LocalStudio`) with build/test/run/archive actions
- [x] Theme tokens + brand gradient + mode accents + motion springs, dark/light/system, plus
      fourteen named palettes: still Midnight, Ember, Paper, Terminal and animated Inferno,
      Glacier, Circuit, Arcana, Aurora, Nebula, Sakura, Tempest, Abyss and Neon, chosen from a
      Still/Animated menu in Settings → Appearance. Each animated palette also carries a
      `Theme.Character` (chrome finish, energy, tempo) so lit palettes change borders, glows,
      entrance travel and speed, not only colour. `AmbientBackdrop` draws a palette's backdrop in
      one 24 Hz Canvas and a single still frame under Reduce Motion; the renderer is split across
      `AmbientRenderer`, `AmbientRenderer+Signals` and `AmbientRenderer+Elements`.
- [x] `docs/settings-mock.html` transcribes Settings → Appearance at the real 540×420 size, with a
      working theme menu (Still/Animated), swatch and the 104 pt preview; its canvas uses the same
      ambient formulas as `AmbientBackdrop.swift`. `docs/chat-ui-mock.html` gained the five
      animated palettes and the ambient layer. Both are mocks for visual review, not the app.
- [~] Animated backdrops in the running app, the Settings menu rendering and Reduce Motion are
      **not verified** — blocked on the same missing Xcode/macOS 14 SDK; only the HTML mocks were
      viewed, and the Xcode build is still required.
- [x] The design layer and all ten ambient renderers typecheck against the installed macOS SDK
      (Swift 5.7): `Design/*.swift` with `App/ChatMode.swift`, then the four renderer files against
      an emitted `LocalStudioCore` module. `ThemeTests` were **not run** — the package needs Swift 6
      tools — so the full Swift 6.1/Xcode build and its test suite remain blocked on this host.
- [x] `StudioPreview/` (standalone macOS 12 UI shell) built with `swiftc` 5.7.2, installed to
      `~/Applications/Local Studio Shell.app` and launched: one on-screen 1320×805 window,
      ~47 MB RSS, ~14% of one core with Inferno embers at 24 Hz. Its views were not visually
      inspected; this host has no automated way to screenshot a native window here.
- [~] The app's own Settings menu, new palettes and motion character in the running macOS 14 app
      are **not verified** — same missing Xcode/macOS 14 SDK limitation.
- [x] Window shell: 260 pt sidebar, centre page, Inspector and Preview panels, tabbed when narrow
- [x] EventBus actor + `AppEvent` with every case required by section 4
- [x] GRDB `AppDatabase` (WAL) with `v1_initial` migration for project/chat/message
- [x] `SettingsStore` with atomic JSON persistence and debounce
- [x] `HardwareProfiler` + `ChipDatabase` + `AppMemoryProbe`
- [x] Debug page showing chip, cores, RAM, bandwidth, disk, Metal working set, GPU wired limit,
      macOS version, DB path and migrations, live app footprint
- [x] Unit-test sources: EventBus broadcast, chip lookup, byte/hardware formatting, settings
      round-trip, database migration/cascade, app paths, theme resolution
- [~] Unit tests executed — **not run** (SwiftPM and xcodebuild blocked on this host)
- [x] Settings window is a small verification surface for the store (General/Appearance/Advanced);
      the full Settings page from section 19.3 lands in M12
- [x] README, ARCHITECTURE, DECISIONS written
- [~] Zero-warning build — **not run** (no Xcode on this host)
- [~] Launches and idles under 100 MB — **not measured** (no build)
- [~] Debug page reports M2 Max / 64 GB — the profiler is machine-derived and never hard-coded;
      **only a run on the M2 Max can confirm the reported values**

### M1 · First chat on llama.cpp

- [x] llama.cpp adapter source: choose an existing binary, detect, start on loopback, health
      check, logs, stop (installation remains manual).
- [x] Import local GGUF; streaming chat; Markdown; stop button; per-request Inspector metrics.
- [x] First Inspector: phases, speed, tokens.
- [~] Done when: small GGUF chats end to end and TTFT/prompt/generation speeds match
      llama-server's own timings — **not run** (no Xcode/macOS 14 SDK or llama-server here).

### M4a · Durable chat history — source complete, build/runtime unverified

- [x] SQLite chat/message persistence while streaming, including partial replies stopped by the
      user and deletion of empty placeholders.
- [x] Automatic titles from the first prompt; Recent list with search, resume and delete.
- [x] The last opened chat reopens at launch; Recent rows, search results and scroll
      position follow the selected transcript rather than a stale list window.
- [x] Stored per-message usage JSON, request-scoped usage capture, and updated chat
      model/timestamp on each turn.
- [x] A stop-then-quit path flushes captured partial replies through an awaited controller
      flush in the termination handler.
- [x] Pure title tests, database round-trip tests (update/sort/delete/search/touch), a
      store-level create/resume/search/delete test, filtered-Recent and stale-commit tests,
      and a compiled title harness.
- [x] Controller-level lifecycle tests behind narrow engine/stream/model/persistence seams:
      stop before the first token and before the first save, a final reply and stopped partial
      surviving the termination flush, flush writing before a stuck engine returns, reopening
      a chat while its final write is in flight, a stop-then-send keeping the partial durable
      against a cancellation-aware store, an engine failure clearing its placeholder, and rapid
      switching keeping the last click while storing the partial. The request test
      sources are compiled and run here against in-memory fakes in a temporary harness that is
      not checked in; XCTest itself still needs a full Xcode.
- [x] `docs/chat-ui-mock.html` transcribes the chat, sidebar and Inspector surfaces from the
      real view code and theme tokens, with a 1280×820 capture for review. It is a mock, not
      the running app.
- [~] History UI, GRDB calls and the Xcode build are **not verified** on this host.
- [ ] Branches, pin/archive controls, FTS5 search, KV-cache resume and compaction remain.

### M2 · All text engines

- [ ] MLX, oMLX, TensorFold, Ollama, LM Studio, Splash, custom adapters
- [ ] Generated settings UI from each engine's schema; Engines page; Auto; hardware gating
- [ ] Done when: same chat runs on every installed engine; Splash greyed on M2 Max with exact
      reason; oMLX SSD cache resumes after server restart

### M3 · Models

- [x] Verified catalog.json and structural validation; model page, MemoryPlanner, fit badges
      and imported-GGUF library source.
- [ ] Discover + filters, QuantDial, HF/Ollama/LM Studio downloads, Install from link, smoke
      tests.
- [~] Done when: HF GGUF link shows real quant files; download survives relaunch; smoke test
      passes; estimates within 10% of measured use for three models — downloads are not built.

### M4 · History and resume

- [ ] Full chat store, history search, branches, auto titles, resume strip, KV save/restore,
      context ring, compaction
- [ ] Done when: relaunch + long chat continues; restoring cache is visibly faster than re-reading
      (both timings shown)

### M5 · Inspector, Performance, GPU override

- [ ] All section-8 metrics with source glyphs, Performance page, benchmarks, helper with
      30-second auto-revert
- [ ] Done when: helper sets/resets the wired limit safely; benchmarks export CSV; app idles
      under 150 MB with a chat open

### M6 · Composer, Preview, Pip

- [ ] Full composer, Preview viewers for every type, Pip states, all 30 micro-interactions
- [ ] Done when: every interaction ticked; Reduce Motion/Transparency verified; Pip matches
      real events

### M7 · Agent modes

- [ ] opencode, MCPHost, Plan/Build, approval cards, audit log, skills
- [ ] Done when: Plan → Preview → Build this edits a project and runs a build with approvals;
      nothing outside the folder is touched without asking

### M8 · Image and Video studios

- [ ] Runtimes, job queue, previews, history, background jobs, notifications
- [ ] Done when: image job shows step progress/previews; video job shows ETA and cancels cleanly

### M9 · 3D Studio and Blender

- [ ] 3D runtimes, pipelines, viewer, Blender MCP + Link add-on, scene context, revert
- [ ] Done when: text→3D lands in Blender; hand edits appear as "Changes by you"; model modifier
      reverts; tested on Blender 3.6 LTS + current

### M10 · Missions, computer control, browser

- [ ] Mission setup, always-on-top pill, global stop, computer-control and Playwright MCP,
      Browser/Missions pages with replay
- [ ] Done when: mission writes a TextEdit note (asks before saving outside project) and the
      global stop halts it mid-action

### M11 · Connectors and Knowledge

- [ ] Connector catalog, custom servers, config import, OAuth, Knowledge collections + citations
- [ ] Done when: filesystem and GitHub connectors honour per-tool permissions; PDF collection
      answers with citations that open in Preview

### M12 · Polish and ship

- [ ] Complete Settings, command palette, menu bar, notifications, onboarding, offline test,
      accessibility pass, Instruments pass, signing/notarisation, final README
- [ ] Done when: section 23 is true

## Open `// VERIFY:` items

These are facts that must be checked against the owning tool or OS before the code depends on
them. None are used to decide behaviour yet.

1. `ChipDatabase` memory-bandwidth values (M1–M4 families) are from Apple's published Mac tech
   specs; confirm each against apple.com/mac/compare for the exact chip variant before M3 uses
   them for speed estimates. M3 Max / M4 Max have two bandwidth tiers depending on CPU core
   count; the table currently stores the lower tier.
2. `iogpu.wired_limit_mb` sysctl name and units (MB) — verify on macOS 14/26 on the M2 Max.
3. `IOAccelerator` `gpu-core-count` property availability across M-series/Intel — verify on the
   M2 Max; UI already degrades to "—".
4. `AsyncStream.makeStream` availability floor is macOS 14 (deployment target is 14) — confirm
   with the Xcode 16.3+ SDK during the first build.
5. GRDB 7 API names used (`DatabasePool.read/write`, `TableDefinition.references(onDelete:)`,
   `db.create(index:on:columns:)`) — compile will confirm. GRDB is pinned exactly at 7.12.0;
   `Package.resolved` is committed after the first resolve.
6. FTS5 availability in the system SQLite on macOS 14 — probe before the M4 migration.
7. `opencode serve` HTTP API, config schema and agent mapping — read its docs at M7; nothing is
   assumed in code yet.
8. Every engine's flags/fields (llama.cpp, oMLX, TensorFold, Splash, media ports) — read each
   installed build's `--help`/README at M1/M2/M8/M9, record versions in DECISIONS.md.
9. Blender MCP server tool lists — read at connect time in M9; never hard-code.
10. Model repo IDs, file sizes, licences and capability fields — all catalog entries are empty
    until verified via HF API / GGUF headers / `/api/show` in M3.
11. llama-server's `--parallel` flag and its per-slot context accounting — verify against the
    installed llama.cpp build before claiming concurrent same-model jobs. The pool caps slots at
    one per 8K of configured context and omits the flag when only one slot fits.

## Known gaps in M0 (deliberate)

- No app icon/asset catalog yet (M12 polish).
- Liquid Glass and materials are not used yet: M0 uses opaque theme surfaces (see DECISIONS
  D-002). M12 adds the macOS 26 glass path.
- FTS5 search, KV-cache columns' behaviour, engine strip data and notification badges are
  schema/UI placeholders only; no feature pretends to work.
- `LocalStudioHelper` is a stub target; XPC lands in M5.
