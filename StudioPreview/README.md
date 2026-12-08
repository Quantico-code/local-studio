# Hearth (preview)

A local AI studio for macOS 12+: chat, agents, models, image, video, 3D, Forge
and knowledge in one window, with a **real harness layer** underneath chat. Pick
Ollama, Strata, the DeepSeek Harness, pi, oh-my-pi, llama.cpp, LM Studio, vLLM
or any OpenAI-compatible server; Hearth submits each request in that harness's
own format and shows the live metrics it can actually observe. An offline sample
route keeps the tour working when no runtime is installed.

Hearth is a supervisor, not an inference engine. It bundles no weights and
reimplements no model runtime. Xenon-1 remains an optional, gated external
text-to-3D pipeline with its own installer and bridge.

Built for **macOS 12 or later** with whatever Swift toolchain is installed
(Command Line Tools are enough). On this machine: macOS 12.7.6, Swift 5.7.2,
SDK 13.1.

## Run

```bash
./build.sh                  # compiles Sources into build/Hearth.app
./test.sh                   # headless checks plus the Xenon and harness fixtures
./live_harness.sh           # optional: real Ollama load + chat, needs a running server
./live_cli_harness.sh       # optional: one real prompt through pi, dsh and omp
./install.sh                # builds, copies to ~/Applications/Hearth.app, opens it
./install.sh --skip-build   # copies the existing build and opens it
```

`test.sh` compiles the same sources minus `App.swift` into a command-line
harness and drives the state directly, so no window is needed. It covers the
feature simulations, Markdown, the Xenon bridge, every harness request encoder,
the NDJSON/SSE/JSONL parsers, Ollama model decoding, the download catalogue and
Forge's build → capture → measure → revise loop.
The bridge test runs against a local stand-in module, so it needs no GPU, model
download or network.

The first build is slow on an older Mac (about 5–10 minutes at `-O`; roughly ten on the 2014
MacBook Air used for development). Quit Hearth first, then `--page` (or any page raw value) opens
that page directly:

```bash
open -n "$HOME/Applications/Hearth.app" --args --page=image
open -n "$HOME/Applications/Hearth.app" --args --page=forge
```

[FORGE.md](../FORGE.md) covers installing Hearth and using the Forge asset loop step by step.

## Harnesses that actually run

The **Harnesses** page selects the chat route. Each card states its transport and
wire format; the page shows the request shape Hearth builds for the selected
model, with message bodies elided.

| Harness | How Hearth talks to it |
| --- | --- |
| **Ollama** | `POST /api/chat`, streaming NDJSON, `keep_alive` and final `eval_count` / `eval_duration` metrics. Installed tags come from `/api/tags`, resident models from `/api/ps`. |
| **Strata** | Strata's local OpenAI-compatible server on `127.0.0.1:8080`, `POST /v1/chat/completions` with SSE. Start it with `strata launch … --no-tui`. |
| **DeepSeek Harness** | The official `dsh` CLI in `--profile headless --json` mode; NDJSON `text` events are streamed into the transcript, with the `final` event as fallback. |
| **DeepSeek API** | `POST /chat/completions` at `api.deepseek.com`, current `deepseek-flash` / `deepseek-v4-pro` model IDs. The key lives in the login Keychain. |
| **pi** | `pi --mode json` in the background; `message_update.text_delta` events stream tokens and `message_end` is the fallback. |
| **oh-my-pi** | `omp --model <provider/model> -p` with stdout streamed as it arrives. Its built-in `ollama/` route speaks the OpenAI Responses API, so it needs Ollama 0.13.3+; older servers need a chat-completions provider in `~/.omp/agent/models.yml`. |
| **llama.cpp / LM Studio / vLLM / custom** | Their OpenAI-compatible `/v1/chat/completions` SSE endpoints, with a configurable base URL, model and optional bearer token. |
| **Offline sample** | The canned preview replies. Clearly labelled SAMPLE; no socket is opened. |

The chat header shows **LIVE** or **SAMPLE**, the active harness and model, and a
menu to switch either. Stop cancels the HTTP task or terminates the CLI process.

### DeepSeek Harness against a local server

`dsh` ships a DeepSeek route; pointing it at Ollama takes three settings, all
outside Hearth. It also needs `pnpm` on `PATH` for its plugin manager, and the
provider adapter has to come from the `next` tag so it matches the runtime:

```bash
npm install -g pnpm @deepseek-ai/dsh@latest
dsh plugin --profile headless add @deepseek-ai/dsh-llm-pi-ai@next
```

Then declare the route in `~/.dsh/settings.yaml` (the plugin's `latest` tag is a
stale pre-release that fails to load; `@next` matches `dsh` itself):

```yaml
llm-pi-ai:
  providers:
    ollama:
      apiKeyEnv: OLLAMA_API_KEY
      api: openai-completions
      baseURL: http://127.0.0.1:11434/v1
      compat: { supportsDeveloperRole: false, maxTokensField: max_tokens }
      models:
        - { id: qwen3:4b, contextWindow: 8192, maxTokens: 2048 }
agent-default-model: { provider: ollama, model: qwen3:4b }
```

`apiKeyEnv` is required even for loopback, and the variable has to exist: drop it
and pi-ai answers `No API key for provider: ollama`, while a loopback server
ignores whatever value it holds. Hearth exports the key from the harness row as
both `DEEPSEEK_API_KEY` and `OLLAMA_API_KEY`, so either name works without
`launchctl`; with no key stored, export the name in the shell that launches
Hearth. Pick a tag whose Ollama template supports tools — `dsh` always sends tool
definitions, so a model without them answers `400 … does not support tools`.
Errors are shown in the transcript as errors, never replaced with a fake answer.
Token counts and speeds come from the harness's usage data — pi's settled message
and dsh's finished step both report theirs, while oh-my-pi exposes only wall
time, so its reply is labelled `est.` instead of reading as measured.

### oh-my-pi against Ollama

`omp` finds Ollama on `127.0.0.1:11434` and needs no key, but its built-in
`ollama/` provider speaks the OpenAI **Responses** API (`POST /v1/responses`),
which Ollama only serves from **0.13.3**. On an older server every prompt ends in
`404 404 page not found`; Hearth's error text names this workaround. Declare a
chat-completions provider in `~/.omp/agent/models.yml` instead:

```yaml
providers:
  ollama-chat:
    baseUrl: http://127.0.0.1:11434/v1
    api: openai-completions
    auth: none
    compat: { maxTokensField: max_tokens, supportsToolChoice: false }
```

`omp models refresh ollama-chat` then lists the installed tags, and a selector
like `ollama-chat/qwen3:4b` works in the harness row.

**Load into RAM**: the Models page lists installed Ollama tags. `Load` sends
`keep_alive: -1` through `/api/generate`; `Unload` sends `0`. A plain prompt also
loads the model with a 15-minute keep-alive, so the first request is simply
slower. The resident size comes from `/api/ps`.

**Context window**: Ollama allocates its KV cache from `num_ctx`, so reserving one
large window for a short chat wastes memory that could hold weights. Hearth's
**Auto** mode estimates the conversation it is about to send and grows `num_ctx`
in coarse steps (2k, 3k, 4k, 6k, 8k … up to a 32k ceiling by default), keeping
1.25× plus 768 tokens of headroom for the reply. Steps matter: changing `num_ctx` reloads the model, so
the window only moves when a chat crosses a step. The estimate is a character
heuristic and is calibrated from the `prompt_eval_count` Ollama reports, so it
converges on the real tokenizer. **Fixed** always reserves the chosen ceiling.
The Harnesses page shows the last prompt's estimate, the reserved window, the
model-card maximum and a warning when a chat reaches the ceiling. Only Ollama
takes a per-request window; Strata, llama.cpp, LM Studio, vLLM and custom servers
allocate theirs at launch, and Hearth says so instead of pretending to resize it.

## Model downloads

The Models page carries a checked catalogue (**4 Dec 2026**) of official Hugging
Face repositories:

- **Qwen4-35B-A3B** (featured, Apache-2.0, 1M context, text/image/video) and its
  FP8 checkpoint.
- The Qwen3.8 line, Qwen3 dense 0.6B–32B, Qwen3-30B-A3B, Qwen3-Coder,
  Qwen3-VL, Qwen3-Omni, Qwen3-Embedding, Qwen2.5, Qwen2.5-Coder, Qwen2.5-VL,
  QwQ, Qwen-Image, Qwen3-TTS and Qwen3-ASR.
- Major open models: Llama 4 Scout/Maverick, Llama 3.3, DeepSeek V4.1 Flash and
  R1, Gemma 4, Mistral Small 4, Magistral, Devstral, GPT-OSS, Kimi K2.6, GLM-5,
  MiniMax M2.5, Phi-4, Granite 4.2 and Nemotron 3.

Each row opens the model card and copies the matching `ollama pull` command when
an official Ollama tag exists. Hearth itself does not download weights.

## What else works

- **17 themes**, still and animated, persisted in `UserDefaults`; ten ambient
  Canvas renderers; reduce-motion support.
- **Chat** with a real composer, Markdown blocks (paragraphs, lists, tables,
  fenced code, inline code), sample streaming, history, Stop and new chat.
- **Live sidebar telemetry**: GPU utilization, token rate, context donut and
  image/Xenon timings. Missing readings stay em dashes.
- **Models**: live Ollama inventory and loading, the 47-model download
  catalogue, and the two gated Xenon-1 Prime/Apex recipes.
- **Agents / Missions**: simulated topology, scheduler and approval gate. No
  model is called.
- **Image / Video**: local sample simulations over bundled stills, each labelled.
- **Forge**: Freebuff sets a direction, materials and a form; Qwen 4 builds a
  proxy mesh, Flux/Trellis.2 are stood in for by a local software render, five
  captures return, and Forge measures them against the approved frame, patches
  and revises until accepted. Runs keep ticking on other pages, pause/resume and
  reload. Every PNG, OBJ, texture sheet and score is real; the model handoffs are
  labelled local stand-ins.
- **3D**: orbitable sample blockout with a real OBJ export; Xenon runs a real
  user-installed pipeline and opens its PNG/GLB.
- **Knowledge**: local text/Markdown/CSV/JSON import and indexed-only search.
- **Browser**: a real `WKWebView` with a non-persistent store and a remote-URL
  switch.
- **Connectors / Skills / Performance / Debug**: local definitions and measured
  hardware, with no remote calls.

## Network and privacy

- Chat uses whichever harness you select. Local harnesses are addressed on
  loopback; DeepSeek API and any custom HTTP endpoint receive only the requests
  you send through them.
- The Browser is the other network surface, using the Mac's normal access.
- API keys are stored in the login Keychain (`com.hearth.harness`), not in
  `UserDefaults`, the project, logs or chat.
- No telemetry, account or database.
- Xenon's official setup supports Apple Silicon with 24 GB+ unified memory, or
  Linux with a 24 GB+ CUDA GPU. This Mac is Intel, so the UI explains that
  instead of faking a run.

## Deliberately not here

No embedded inference, no bundled weights, no database, no project storage, no
diffusion or video engine, no 3D engine and no Blender socket. Image, video,
agent and mission results are samples and say so. Forge's captures are CPU
renders of a proxy mesh, not Flux or Trellis.2 output, and the page labels both
engines "local stand-in". The full app's macOS 14-only surfaces are not used.

## Layout

```
Resources/AppIcon.icns  Hearth app icon
Resources/Samples       four bundled illustrations used by Image, Video and 3D
Resources/Xenon         setup script, Python bridge and Xenon integration notes
../ForgeKit             shared Forge pipeline: catalogue, geometry, software
                        renderer, critic, builder, runner, store
../ForgeUI              shared Forge page: idea cards, queue, run board, captures,
                        review panel, components
Sources/Design          theme tokens, 17 palettes, ambient descriptors, brand
Sources/Render          AmbientBackdrop + the ten Canvas effects
Sources/State           PreviewStore, HarnessStore/Client/Formats, ModelCatalog,
                        FeatureStore, sample data, measured MachineInfo
Sources/Shell           window, sidebar, page router, right panel
Sources/Chat            chat view, message bubble, Markdown, NSTextView composer
Sources/Pages           every page, including Harnesses, Models, the download
                        catalogue and installed-model loading
Sources/Inspector       inspector panel, cards, hardware
Sources/Preview         Preview panel (shows the selected still on Image)
Sources/Settings        custom Settings window and Appearance
```

The design files are a copy of `LocalStudioCore/Sources/.../Design` with Swift 6
and `public` removed. If a token or palette changes there, copy it here too; the
renderer is likewise a copy of `LocalStudio/Shell/AmbientRenderer*`.
