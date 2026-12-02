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

- [x] `swiftc -parse` on all 62 Swift files (Swift 5.7 parser) — no syntax errors.
- [x] `swiftc -typecheck` on the Foundation/IOKit-only core (13 files: identity, paths, modes,
      metric source, byte/hardware formatting, chip table, snapshot, sysctl/GPU probes, profiler,
      app memory, events) — clean, Swift 5.7.
- [x] `xcodegen generate` (2.42.0) — succeeded; generated project has LocalStudio app, helper
      tool, LocalStudioTests and the LocalStudioCore local package; scheme and test host present.
- [x] `plutil -lint LocalStudio/Info.plist` — OK (usage strings, minimum macOS 14.0).
- [x] `catalog.json` valid JSON (schemaVersion 1, zero unverified entries); `project.yml` valid YAML.
- [x] All Swift files under 400 lines.
- [!] `xcodebuild build` / `xcodebuild test` — blocked: no Xcode on this host.
- [!] `swift test --package-path LocalStudioCore` — blocked: the installed Swift 5.7.1
      toolchain cannot build this Swift 6 package (`PackageDescription`/`XCTest` unavailable
      here); the GRDB layer is therefore not type-checked yet.
- [!] Launch, idle-memory measurement, Debug-page M2 Max check — require the target Mac.

Target development machine for acceptance: MacBook Pro, Apple M2 Max, 64 GB.

## Milestones

### M0 · Skeleton — code complete, verification pending

Build: XcodeGen project and targets, Theme, the window shell with placeholder sidebar, Inspector
and Preview, EventBus, GRDB with migrations, settings store, HardwareProfiler with a debug page.

- [x] `project.yml` with LocalStudio, LocalStudioCore package, LocalStudioHelper stub, LocalStudioTests
- [x] One scheme (`LocalStudio`) with build/test/run/archive actions
- [x] Theme tokens + brand gradient + mode accents + motion springs, dark/light/system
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

- [ ] llama.cpp adapter (install from official release, start, health, stop, logs)
- [ ] Import local GGUF; streaming chat; Markdown; stop button; per-message metrics
- [ ] First Inspector: phases, speed, tokens
- [ ] Done when: small GGUF chats end to end and TTFT/prompt/generation speeds match
      llama-server's own timings

### M2 · All text engines

- [ ] MLX, oMLX, TensorFold, Ollama, LM Studio, Splash, custom adapters
- [ ] Generated settings UI from each engine's schema; Engines page; Auto; hardware gating
- [ ] Done when: same chat runs on every installed engine; Splash greyed on M2 Max with exact
      reason; oMLX SSD cache resumes after server restart

### M3 · Models

- [ ] Verified catalog.json, Discover + filters, model page, QuantDial, MemoryPlanner,
      fit badges, HF/Ollama/LM Studio downloads, Install from link, Library, smoke tests
- [ ] Done when: HF GGUF link shows real quant files; download survives relaunch; smoke test
      passes; estimates within 10% of measured use for three models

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

## Known gaps in M0 (deliberate)

- No app icon/asset catalog yet (M12 polish).
- Liquid Glass and materials are not used yet: M0 uses opaque theme surfaces (see DECISIONS
  D-002). M12 adds the macOS 26 glass path.
- FTS5 search, KV-cache columns' behaviour, engine strip data and notification badges are
  schema/UI placeholders only; no feature pretends to work.
- `LocalStudioHelper` is a stub target; XPC lands in M5.
