# Local Studio Shell (preview)

A standalone macOS app that runs the Local Studio UI against sample data, so the
whole window can be tried without Xcode or the macOS 14 build. It is a **shell**:
no engine, no database and no bundled model files. Generated image and video
results are labelled sample simulations and the illustrations ship in the app;
the Browser page is a real `WKWebView`, and the optional Xenon card can drive a
user-installed text-to-3D pipeline. Nothing else leaves the Mac.

Built for **macOS 12 or later** with whatever Swift toolchain is installed
(Command Line Tools are enough). On this machine: macOS 12.7.6, Swift 5.7.2,
SDK 13.1.

## Run

```bash
./build.sh          # compiles Sources into build/Local Studio Shell.app
./test.sh           # headless checks plus the Xenon bridge fixture
./install.sh        # builds, copies to ~/Applications and opens it
./install.sh --skip-build   # copies the existing build and opens it
```

`test.sh` compiles the same sources minus `App.swift` into a small command-line
harness and drives the state directly, so no window (or Screen Time allowance) is
needed. It covers indexed-only knowledge search, imported citations, URL scheme
refusal, image/video timer completion, mission approval and timer ownership,
connector grants, the shared blockout counts, the GPU parser and the Xenon
bridge output. The bridge test runs against a local stand-in module, so it needs
no GPU, model download or network.

The first build is slow on an older Mac (about 4–5 minutes at `-O`); later runs
reuse nothing because each build starts clean. `--page=image` (or any page raw
value) opens that page directly; it is how every screen is checked:

```bash
open -n "$HOME/Applications/Local Studio Shell.app" --args --page=image
```

## What actually works

- **All 17 themes**, still and animated, from the Settings window, the toolbar
  palette menu, the Theme menu, or `⌘,` → Appearance. The choice persists in
  `UserDefaults`.
- **Ten ambient renderers** on one 24 Hz `Canvas`: embers, snow, circuit, arcana,
  aurora, nebula, petals, rain with lightning, bubbles and a neon horizon. They
  draw behind chat *and* behind the rest of the shell for lit palettes. Reduce
  Motion freezes the frame and keeps the tint.
- **Theme character**: lit palettes change card borders, glows, selection edges,
  message entrance travel and animation tempo, not only colour.
- **Chat** with a real composer (`NSTextView`), streaming sample replies, phase
  transitions (engine → load → read → first token → write), stop, new chat and
  chat history. Nothing is generated; the reply text is canned and says so.
- **Inspector** with live phase, sample token counts and this Mac's measured
  memory.
- **Models**: fit calculator for the sample catalogue entry, variant picker, a
  real `NSOpenPanel` import that lists the chosen GGUF and its size, and the two
  Xenon-1 text-to-3D recipes with gated install/status controls. The GGUF file is
  not read or loaded.
- **Agents**: topology graph, role inspector, goal editor, and a simulated
  scheduler that moves jobs across the board when you press Run team.
- **Image**: prompt box, negative prompt, style chips, aspect, steps and seed.
  Generate runs a 2.2 s local simulation and adds one of four bundled
  illustrations to the gallery; results keep their seed and steps, and the
  selected still can be shown in the Preview panel.
- **Video**: storyboard player with a moving playhead (stills, not decoded
  frames), shot list, project queue and a simulated 3 s storyboard generation.
- **3D**: a live Canvas wireframe ridge with orbit/pitch/zoom, four material
  tints, triangle budget and a real Wavefront OBJ export of a generated blockout.
  A Xenon-1 card can run an installed Prime/Apex recipe, show its generated PNG,
  token count/speed when exposed, image and mesh stage times, and open the GLB.
  The sample viewport and the Xenon GLB are separate and labelled as such. The
  Blender button only changes a sample status; no socket is opened.
- **Live telemetry** in the left sidebar: GPU utilization from the accelerator's
  IOReport statistics, a live sample-stream token-rate sparkline, a context
  donut with prompt/completion counts, and image/mesh/Xenon timings. Missing
  values are em dashes; nothing is filled with fake samples.
- **Knowledge**: import a text, Markdown, CSV, JSON or Swift file (or any file by
  name), read its paragraphs locally, reindex sample documents and search only
  indexed chunks. Hand-authored documents cite real pages; imports are split
  into sections and honestly cite page 1 because the shell cannot know a page
  count.
- **Missions**: a sample mission plan with visible steps, token count, an
  approval gate, run/pause/approve/reset and a new-mission sheet. A timer
  advances the sample steps; no model is called.
- **Browser**: a real `WKWebView` with back/forward, reload, address bar, a
  bundled start page, session log, a non-persistent data store and a switch that
  cancels remote HTTP(S) navigation.
- **Preview** (toolbar eye): shows the still selected on the Image page. With
  both right panels open on a window under 1,700 pt they share one tabbed panel,
  so the page keeps a usable width; two-column pages switch to one column when
  the centre is narrower than 700 pt.
- **Connectors**: four sample MCP-style services with per-tool risk and allow
  switches; disconnecting clears write/execute grants. Add connector creates a
  local definition only.
- **Skills**: list and editor for name, trigger, instructions and enabled state,
  with add, save, revert and delete. Definitions are local; use counts are
  sample values.
- **Engines**: detection state and a real file picker for a `llama-server`
  binary; no process is started.
- **Performance / Debug**: measured chip, cores, memory, OS and the app's own
  footprint via `task_info`; every shell event is listed.
- Settings: General, Appearance and Advanced, with a live 104-pt theme preview.

## What is deliberately not here

- No llama.cpp, no built-in inference, no bundled model weights, no database, no
  project storage, no diffusion or video engine, no 3D renderer and no Blender
  socket. Xenon is an optional, user-installed external pipeline; the app ships
  only its installer and bridge, not the closed Xenon code or weights.
- Xenon's official setup supports Apple Silicon with 24 GB+ unified memory, or
  Linux with a 24 GB+ CUDA GPU. This preview app targets macOS 12 and does not
  run the pipeline on an Intel Mac; the UI explains that instead of faking a run.
- Image and video generation are local sample simulations over bundled
  illustrations; the pages say so, and every result is marked as a sample.
- Agent jobs and mission steps are timers over sample data; no model is called.
- The Browser is the only network surface. It uses the Mac's normal access and
  says which pages loaded or failed.
- The sample catalogue numbers are from the repo's catalogue entry, not measured
  on this Mac. Xenon timings only appear after a real run; the Prime/Apex model
  sizes and memory fit are deliberately not invented.
- Only the app's own theme preference is written to disk.
- The full app's macOS 14-only surfaces (Liquid Glass, `@Observable`, newer
  `NavigationSplitView`) are not used; this shell has its own window chrome.

## Layout

```
Resources/Samples  four bundled illustrations used by Image, Video and 3D
Resources/Xenon    setup script, Python bridge and Xenon integration notes
Sources/Design     theme tokens, 17 palettes, ambient descriptors, brand
Sources/Render     AmbientBackdrop + the ten Canvas effects
Sources/State      PreviewStore, FeatureStore, sample data, measured MachineInfo
Sources/Shell      window, sidebar, page router, right panel
Sources/Chat       chat view, message bubble, NSTextView composer
Sources/Pages      every page: agents, models, image, video, 3D, knowledge,
                   missions, browser, connectors, skills, engines, performance,
                   debug
Sources/Inspector  inspector panel, cards, hardware
Sources/Preview    Preview panel (shows the selected still on Image)
Sources/Settings   custom Settings window and Appearance
```

The design files are a copy of `LocalStudioCore/Sources/.../Design` with Swift 6
and `public` removed. If a token or palette changes there, copy it here too; the
renderer is likewise a copy of `LocalStudio/Shell/AmbientRenderer*`.
