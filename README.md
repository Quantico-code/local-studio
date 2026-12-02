# Local Studio

A calm, native macOS app for running local AI models — chat, images, video, documents and 3D —
with every phase, metric and setting visible. Everything runs on your Mac; nothing leaves it
unless you turn on a feature that needs the internet.

> **Status: M0 (skeleton).** The shell, theme, event bus, hardware profiler, settings and chat
> database are in place. Engines, model downloads and chat arrive in M1–M3. See `PROGRESS.md`.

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

`project.yml` is the source of truth for the Xcode project. Never hand-edit
`LocalStudio.xcodeproj/project.pbxproj`; regenerate it instead. Generated project files are
gitignored; `Package.resolved` is committed after the first resolve (GRDB is pinned exactly at
7.12.0).

## What exists today (M0)

- Window shell: 260 pt sidebar, page router, Inspector (300 pt) and Preview (420 pt) panels.
  When both panels are open on a window under 1,500 pt they share one tabbed panel.
- Theme: dark/light/system, the mint→cyan→violet→magenta signature gradient reserved for live
  things, mode accents, 4 pt spacing grid, spring motion tokens.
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

Nothing simulates a feature that is not built: empty lists are empty, and the chat home shows a
non-interactive composer preview labelled M1.

## Data and privacy

Everything lives under `~/Library/Application Support/LocalStudio/` (`db.sqlite`, `settings.json`,
and later `models/`, `runtimes/`, `media/`, `kv-cache/`, `logs/`, `skills/`, `connectors/`).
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
