# Forge — install and user guide

Forge is the asset pipeline in Local Studio and its runnable preview, **Quanti AI**. Freebuff sets a
direction, a material recipe and a form for each asset. In this build the Qwen 4, Flux and
Trellis.2 handoffs are local stand-ins (see the table below): they produce the build proxy,
approved frame and five captures, and Freebuff compares the hero capture with the approved frame,
then either accepts the asset and starts the next one or writes a critique and rebuilds. Every
run is visible while it happens and stays on disk afterwards; the capture files and their
measurements are real.

This guide covers installing the app and using Forge. For the rest of the app, see
[README.md](README.md) and [StudioPreview/README.md](StudioPreview/README.md).

## What is real, and what is stood in

Forge is a working loop, not a canned animation, but the named models are not installed or called.

| Part | What happens |
| --- | --- |
| Brief and materials | Three authored directions in `ForgeKit/ForgeCatalogue.swift`. Freebuff's choices are prepared data, not a live planner call. |
| Qwen 4 build | Local `ForgeBuilder`/`ForgeGeometry` logic writes the prompts, builds a proxy mesh and writes the OBJ. |
| Flux / Trellis.2 | Not called. The approved frame, texture sheet and captures are rendered on this Mac by `ForgeRender`; the proxy mesh is built by `ForgeGeometry`. The page labels both engines **local stand-in**. |
| Captures | Five real PNGs from the local software renderer: hero (3/4), front, side, detail and wireframe. |
| Review | Real measured comparison against the approved frame: 96×96 alpha coverage, silhouette match, aspect, edge density, palette distance and trim distance. |
| Critique and revision | Findings carry exact `ForgeFormPatch` values; the rebuild applies them. Your notes replace the critique text, but the measured patch is what changes the form. |
| Final model | A real Wavefront OBJ per attempt, in the run folder. The folder button reveals it in Finder; there is no in-app 3D viewer for arbitrary OBJs. |

The Xenon bridge on the **Models** page remains the real Qwen-Image/TRELLIS.2 path. Nothing here
downloads weights or opens a network connection.

## Install the runnable app (Quanti AI, macOS 12+)

Quanti AI is a standalone SwiftUI shell that compiles with Command Line Tools alone. You can also download it from the [latest release](https://github.com/Quantico-code/local-studio/releases/latest) instead of building it. It needs no
Xcode, package manager, Python or model files.

**Requirements:** macOS 12 Monterey or later, and the Xcode Command Line Tools.

```bash
xcode-select --install          # only if swiftc is not already available
git clone https://github.com/Quantico-code/local-studio.git
cd local-studio/StudioPreview
./install.sh
```

`install.sh` builds `build/QuantiAI.app`, copies it to `~/Applications/QuantiAI.app` and opens it. Quit
Quanti AI before reinstalling: the script replaces the installed bundle. The first build is the slow part (about ten minutes on this 2014 MacBook Air; faster on newer
hardware); later builds recompile everything, so expect a similar wait. To build without
installing:

```bash
./build.sh
open build/QuantiAI.app
```

To open straight to Forge, quit Quanti AI first (two running copies would share the same run file),
then:

```bash
open -n "$HOME/Applications/QuantiAI.app" --args --page=forge
```

`--page` accepts any page raw value in `StudioPreview/Sources/Shell/WorkspacePage.swift`, for
example `chat`, `models`, `image`, `threeD` or `forge`.

### Install the full Local Studio app (macOS 14+, Xcode 16.3+)

The full app shares the same `ForgeKit` and `ForgeUI` sources, alongside the database, engines and
Agent Studio. It needs macOS 14 Sonoma or later, Xcode 16.3+ and
[XcodeGen](https://github.com/yonaskolb/XcodeGen). Run these from the repository root; if you are
still in `StudioPreview` from the Quanti AI steps, `cd ..` first.

```bash
brew install xcodegen            # or download a release binary
xcodegen generate
xcodebuild -scheme LocalStudio -destination 'platform=macOS' -derivedDataPath build build
open build/Build/Products/Debug/LocalStudio.app
```

This host has only Command Line Tools, so the macOS 14 app has **not** been built or run here. The
Quanti AI shell is the path that was compiled and tested. See `PROGRESS.md` for the verification
boundary.

## Use Forge

1. Open **Forge** in the sidebar (or launch with `--args --page=forge`).
2. The **Direction** card is the brief: pitch, art direction, rounds, budget and the materials with
   their colours, finishes and texture recipes. **New direction** loads one of the three authored
   briefs (Frostfall reliquary, Ember forge shrine, Deep-signal array); press **Run pipeline** to
   start it.
3. Press **Run pipeline**. The run advances on its own. **Pause** stops it; **Step** advances one
   handoff at a time; **Follow active** keeps the board on whichever asset is being worked.
4. Watch the **Run board**. Every row is a handoff (Freebuff brief → Qwen plan → Flux frame and
   material sheet → Trellis.2 mesh → captures → review → critique/revise → lock). Expand a row for
   the detail, the exact prompt that was sent, and its artifacts.
5. **Frames** shows the approved frame plus five captures — hero (3/4), front, side, detail and
   wireframe. Click any capture to compare it in the review panel.
6. **Review** compares the approved frame with the selected capture and shows the measured metrics,
   the findings with their exact fixes, and the attempt history. An asset is accepted at **90 %**
   with no major or blocking finding; otherwise the loop revises, up to three attempts, then holds
   the asset for you.
7. While paused at a critique, edit **Notes to Qwen 4** and press **Send notes**, or **Accept
   anyway** to lock the current capture. Notes sent while a rebuild is already in flight are held
   for the next critique; they never rewrite history.
8. When a run finishes, the board shows the **contact sheet** and a **Reveal run folder** button.
   The folder button beside the OBJ reveals the final mesh in Finder. **Run it again** repeats the
   direction; **New direction** loads a fresh brief (press **Run pipeline** to start it).

Each direction has four assets across two rounds. A normal run is paced to take roughly half a
minute in Quanti AI, plus the local render time.

### Where the files live

- Quanti AI: `~/Library/Application Support/Quanti AI/Forge/runs/<run-id>/`
- Local Studio: `~/Library/Application Support/LocalStudio/Forge/runs/<run-id>/`

A run writes the approved frame, the material sheet and a contact sheet at the end. Each attempt
writes its five captures and the OBJ; revisions rebuild the mesh from the same approved frame, so
the sheet does not move between attempts. `run.json` in the Forge folder holds the step history,
reviews and scores, so the run reopens after a relaunch.

## Troubleshooting

- **`swiftc: command not found`** — install the Command Line Tools with
  `xcode-select --install`, then reopen the terminal.
- **`./install.sh` cannot replace Quanti AI** — quit Quanti AI first; the script replaces
  `~/Applications/QuantiAI.app`.
- **macOS says the app is damaged or from an unidentified developer** — this is a locally built,
  unsigned app. Right-click it and choose **Open**, or remove the quarantine flag:
  `xattr -dr com.apple.quarantine "$HOME/Applications/QuantiAI.app"`.
- **The first page takes a few seconds to paint** — SwiftUI layout on an older Mac; it is not a
  deadlock.
- **The Forge page is missing** — the installed copy predates Forge. Rebuild with
  `cd StudioPreview && ./install.sh`.
- **No model downloads are needed** — Forge's captures are local renders. The Model Shop is where
  real engines live.

## Development checks

From the repository root:

```bash
./scripts/verify.sh --static-only   # parse, 400-line gate, copy guard, both Forge probes
cd StudioPreview && ./test.sh       # headless harness, including the Forge runner loop
```

`scripts/forge-probe.swift` runs all three directions to completion (12 assets, 60 captures) and
checks the reviews, OBJ faces and reload. `scripts/forge-store-probe.swift` drives the UI-facing
store through the paused-notes paths. The full macOS 14 app still needs Xcode 16.3+; the shell is
not a substitute for that build.
