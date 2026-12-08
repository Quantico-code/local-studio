# Local Studio

A calm, native macOS app for running local AI models — chat, images, video, documents and 3D —
with every phase, metric and setting visible. Everything runs on your Mac; nothing leaves it
unless you turn on a feature that needs the internet.

> **Status: early build.** M0 shell/storage is in place, the first llama.cpp chat and model pages
> are implemented, and a local multi-agent Agent Studio and a measured Forge asset loop now ship
> with the app. The views still need a real Xcode/macOS 14 build and runtime pass. See
> `PROGRESS.md`.

## Requirements

- macOS 14 Sonoma or later. Apple Silicon for the full feature set; Intel Macs are supported for
  llama.cpp/Ollama chat only (everything else is greyed out with the reason).
- Xcode 16.3 or later (Swift 6.1; macOS 14 deployment target) — the minimum for GRDB 7.12.0.
  The app targets macOS 26 Tahoe visually once built with a matching SDK.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) — `brew install xcodegen`, or download a
  release binary. Homebrew is never required to *use* the app, only to regenerate the project if
  you choose that route.

## Build and run

```bash
xcodegen generate
xcodebuild -scheme LocalStudio -destination 'platform=macOS' -derivedDataPath build build
open build/Build/Products/Debug/LocalStudio.app   # or run from Xcode
```

Tests:

```bash
xcodebuild test -scheme LocalStudio -destination 'platform=macOS' -derivedDataPath build
swift test --package-path LocalStudioCore
# or everything, when Xcode 16.3+ is installed:
./scripts/verify.sh
# static checks only (for a Command Line Tools-only host):
./scripts/verify.sh --static-only
```

Without a full Xcode, `verify.sh` exits 2 because no build ran; `--static-only` is the explicit
opt-out for checks that a CLT-only host can perform.

### Try the UI without Xcode

`StudioPreview/` is a standalone macOS 12 shell that runs this UI against sample data — window,
sidebar, chat, inspector, models, agents, image, video, 3D, Forge, knowledge, missions,
browser, connectors, skills, engines, settings and all 17 themes with their ambient renderers. Its image
and video results are labelled sample simulations; the browser is a real `WKWebView`. It compiles
with Command Line Tools alone and never touches an engine, database or model file:

```bash
cd StudioPreview
./install.sh        # build, copy to ~/Applications and open
```

See `StudioPreview/README.md` for what works and what is deliberately mocked. The app build below
still needs macOS 14 + Xcode 16.3; the shell does not replace that verification.

For the Forge asset workflow, [FORGE.md](FORGE.md) has installation steps and a walkthrough,
including opening the page directly (quit Hearth first):

```bash
open -n "$HOME/Applications/Hearth.app" --args --page=forge
```

`project.yml` is the source of truth for the Xcode project. Never hand-edit
`LocalStudio.xcodeproj/project.pbxproj`; regenerate it instead. Generated project files are
gitignored; `Package.resolved` is committed after the first resolve (GRDB is pinned exactly at
7.12.0).

## What exists today

- Window shell: 260 pt sidebar, page router, Inspector (300 pt) and Preview (420 pt) panels.
  When both panels are open on a window under 1,500 pt they share one tabbed panel.
- Theme: 17 palettes chosen from one Settings menu: Dark, Light, System, Midnight, Ember,
  Paper, Terminal and ten animated looks — Inferno (embers), Glacier (snow), Circuit (grid
  pulses), Arcana (motes and rings), Aurora (ribbons), Nebula (cloud and stars), Sakura
  (petals), Tempest (rain and lightning), Abyss (bubbles) and Neon (synthwave horizon).
  Animated palettes draw a slow Canvas backdrop and freeze under Reduce Motion; lit palettes
  also carry a motion character that changes chrome, entrance travel and tempo. Every palette
  shares the 4 pt spacing grid. The signature mint→cyan→violet→magenta gradient stays reserved
  for live things.
- `EventBus`: one typed `AsyncStream` broadcast of engine/model/prompt/token/tool/job/Blender
  events, ready for every progress surface to subscribe to.
- `HardwareProfiler`: chip, CPU/GPU cores, RAM, memory bandwidth, macOS, disk, Metal recommended
  working set, current GPU wired limit. Shown on the Debug page with the app's live memory
  footprint.
- GRDB (SQLite WAL) with migrations from day one: projects, chats, messages (branches, per-message
  model and metric JSON).
- Settings store with debounced atomic JSON persistence; a first Settings window (General,
  Appearance, Advanced) bound to it, with defaults written at startup and flushed on quit. This
  window is a small verification surface for the store; the full Settings page arrives in M12.
- Unit tests for the event bus, hardware lookup/formatting, settings, database migration and
  cascade deletes, paths and theme resolution.
- **Chat**: import a GGUF, start a loopback llama.cpp session, stream a reply with stop and
  per-request Inspector metrics, then keep the transcript. Chats get automatic titles and appear
  in Recent, where they can be searched, reopened or deleted. History is stored in the existing
  SQLite database and the last chat reopens at launch; nothing is uploaded.
- **Agents page**: editable Game Studio roles, a dependency-aware plan from the local
  orchestrator, concurrent jobs with per-role limits, bounded follow-up/review jobs, a live
  topology with handoffs and an activity feed. Retrying a failed source reopens its blocked
  dependents, and replanning gives the orchestrator the previous job summaries. Jobs write real
  files into the app-owned agent workspace; image, vision, 3D, browser and shell adapters are
  explicitly marked unavailable in this build.
- **Forge page**: Freebuff sets a direction, material recipe and form for each asset; Qwen 4
  builds it, Flux frames it and Trellis.2 meshes it, five captures come back, and Freebuff compares
  the hero shot with the approved frame, writes measured patches and either accepts or sends notes
  back before the next asset. Runs keep ticking off-page, pause/resume, and reload. The Flux and
  Trellis.2 handoffs are labelled local stand-ins (neither is installed); every PNG, OBJ and score
  is generated on this Mac by the shared `ForgeKit`/`ForgeUI` sources. See [FORGE.md](FORGE.md) for
  the install guide and a step-by-step walkthrough.

Apart from Forge's clearly labelled model stand-ins, nothing simulates a feature that is not
built: empty lists are empty, unreleased pages state their milestone, and a missing runtime
produces an explicit requirement rather than a fake result.

## Data and privacy

Everything lives under `~/Library/Application Support/LocalStudio/` (`db.sqlite`, `settings.json`,
and later `models/`, `runtimes/`, `media/`, `kv-cache/`, `logs/`, `skills/`, `connectors/`).
Agent teams, jobs and generated artifacts live under `agents/`.
Moving the models folder to an external drive arrives in M3. Secrets (Hugging Face token, search
keys, connector OAuth) go to the Keychain only. There is no telemetry, analytics or remote crash
reporting; servers bind to `127.0.0.1` on random ports.

## Distribution

Developer ID signed, notarized, hardened runtime, and **not sandboxed** — the app must spawn
engine processes, install a launchd helper and control other apps when you ask it to. This rules
out the Mac App Store, by design. The signing/notarisation script lands in M12.

## Documentation

- `ARCHITECTURE.md` — modules, processes, data flow, service contracts, storage.
- `PROGRESS.md` — milestone checkboxes, acceptance criteria, unresolved `// VERIFY:` facts.
- `DECISIONS.md` — every choice the spec left open, with its reason.
