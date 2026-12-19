# Quanti AI (app shell)

**Quanti AI** is a free local model studio for macOS 12+: a **Model Shop** that
downloads Rune 2, Rune 1 and any Hugging Face model and runs it through
**MLX**, **Ollama** or **llama.cpp**, plus Chat, Forge, Agents, Knowledge,
Browser, Missions and a 19-topic Help tour in one window.

This folder is the shipped app. It builds with Command Line Tools alone; no
Xcode, package manager or dependency is needed.

## Install and run

Download `QuantiAI-<version>.zip` from the
[latest release](https://github.com/Quantico-code/local-studio/releases/latest),
unzip it and move `QuantiAI.app` to Applications. Right-click → **Open** on
first launch (ad-hoc signed, not notarised). Or build it yourself:

```bash
./build.sh                  # compiles Sources into build/QuantiAI.app
./test.sh                   # headless checks: shop, engines, Forge, Xenon bridge
./live_harness.sh           # optional: real Ollama load + chat, needs a running server
./live_cli_harness.sh       # optional: one real prompt through pi, dsh and omp
./install.sh                # builds, copies to ~/Applications/QuantiAI.app, opens it
./install.sh --skip-build   # copies the existing build and opens it
```

`QUANTI_ARCHS="arm64 x86_64" ./build.sh` builds a universal app; the release
workflow uses `scripts/package-release.sh` to zip it for GitHub Releases.

`test.sh` compiles the same sources minus `App.swift` into a command-line
harness and drives the state directly, so no window is needed. It covers the
Model Shop (paths, catalog, Hugging Face parsing, GGUF grouping, defaults,
Ollama pull progress), the feature simulations, Markdown, the Xenon bridge,
every harness request encoder, the NDJSON/SSE/JSONL parsers, Ollama model
decoding, and Forge's build → capture → measure → revise loop.

The build is slow on an older Mac (about 10–20 minutes at `-O` on the 2014
MacBook Air used for development). Quit Quanti AI first, then `--page` (or any
page raw value) opens that page directly:

```bash
open -n "$HOME/Applications/QuantiAI.app" --args --page=models
open -n "$HOME/Applications/QuantiAI.app" --args --page=help
open -n "$HOME/Applications/QuantiAI.app" --args --page=forge
```

[FORGE.md](../FORGE.md) covers installing Quanti AI and using the Forge asset
loop step by step.

## Model Shop

The **Model Shop** (sidebar → Model Shop) is the storefront in front of Hugging
Face:

- **Hero products**: Rune 2 (35B total / 3.2B active, 16-bit bf16, 3 shards,
  about 104 GB as the MLX snapshot, about 112 GB in the full repository,
  Apache-2.0) and Rune 1 (4-bit about 64 GB, 16-bit about
  114 GB, Apache-2.0).
- **Shelves**: the Quanti AI family (Rune, Paragraph ×5, Xenon-1 ×4 gated) and
  47 curated open-weight models, plus live search over Hugging Face's public
  repository index (the 24 most-downloaded matches for your query).
- **Get**: fetches the real file list, picks the default engine
  (recommended GGUF → Ollama tag if reachable → MLX snapshot → Ollama tag),
  checks free disk space for file downloads (required + 64 MB) and starts one
  transfer at a time
  with progress, speed and Cancel. Transfers are `URLSession` file downloads
  or `ollama pull` with layer progress.
- **Choose files and engine**: the product page lists MLX snapshot, Ollama
  tags and GGUF quants (split shards grouped; Q4_K_M marked Recommended) with
  real sizes and free disk space.
- **Use**: Ollama tags are selected at once. GGUF files start `llama-server`
  on port 8089, or fall back to `ollama create quanti/<slug>` + Ollama when
  llama.cpp is not installed. MLX snapshots start `mlx_lm.server` on port
  8081 and need Apple Silicon; on Intel the shop shows a clear notice.
- **Remove** deletes only what the shop installed: files under
  `~/Library/Application Support/Quanti AI/Models/<org>__<repo>/`, or an
  Ollama model pulled by the shop.
- **HF token**: optional read token in the login Keychain (account
  `huggingface-token`) for gated repositories. Xenon-1 tiers link to the
  Hugging Face access request.

## Harnesses that actually run

The **Harnesses** page selects the chat route. Each card states its transport
and wire format; the page shows the request shape Quanti AI builds for the
selected model, with message bodies elided.

| Harness | How Quanti AI talks to it |
| --- | --- |
| **MLX** | `mlx_lm.server` on `127.0.0.1:8081`, OpenAI-compatible SSE. Apple Silicon. |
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
outside Quanti AI. It also needs `pnpm` on `PATH` for its plugin manager, and the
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
ignores whatever value it holds. Quanti AI exports the key from the harness row
as both `DEEPSEEK_API_KEY` and `OLLAMA_API_KEY`, so either name works without
`launchctl`; with no key stored, export the name in the shell that launches
Quanti AI. Pick a tag whose Ollama template supports tools — `dsh` always sends
tool definitions, so a model without them answers `400 … does not support
tools`. Errors are shown in the transcript as errors, never replaced with a fake
answer. Token counts and speeds come from the harness's usage data — pi's
settled message and dsh's finished step both report theirs, while oh-my-pi
exposes only wall time, so its reply is labelled `est.` instead of reading as
measured.

### oh-my-pi against Ollama

`omp` finds Ollama on `127.0.0.1:11434` and needs no key, but its built-in
`ollama/` provider speaks the OpenAI **Responses** API (`POST /v1/responses`),
which Ollama only serves from **0.13.3**. On an older server every prompt ends in
`404 404 page not found`; Quanti AI's error text names this workaround. Declare
a chat-completions provider in `~/.omp/agent/models.yml` instead:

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

**Load into RAM**: installed Ollama tags (and models added by the shop) appear in
the model menus. `Load` sends `keep_alive: -1` through `/api/generate`; `Unload`
sends `0`. A plain prompt also loads the model with a 15-minute keep-alive, so
the first request is simply slower. The resident size comes from `/api/ps`.

**Context window**: Ollama allocates its KV cache from `num_ctx`, so reserving
one large window for a short chat wastes memory that could hold weights. Quanti
AI's **Auto** mode estimates the conversation it is about to send and grows
`num_ctx` in coarse steps (2k, 3k, 4k, 6k, 8k … up to a 32k ceiling by default),
keeping 1.25× plus 768 tokens of headroom for the reply. Steps matter: changing
`num_ctx` reloads the model, so the window only moves when a chat crosses a
step. The estimate is a character heuristic and is calibrated from the
`prompt_eval_count` Ollama reports, so it converges on the real tokenizer.
**Fixed** always reserves the chosen ceiling. The Harnesses page shows the last
prompt's estimate, the reserved window, the model-card maximum and a warning
when a chat reaches the ceiling. Only Ollama takes a per-request window; MLX,
Strata, llama.cpp, LM Studio, vLLM and custom servers allocate theirs at launch,
and Quanti AI says so instead of pretending to resize it.

## What else works

- **17 themes**, still and animated, persisted in `UserDefaults`; ten ambient
  Canvas renderers; reduce-motion support. The default theme is the Quanti navy
  **Dark** palette with the mint → cyan → blue gradient.
- **Chat** with a real composer, Markdown blocks (paragraphs, lists, tables,
  fenced code, inline code), sample streaming, history, Stop and new chat.
- **Help**: a 19-topic in-app tour of every workspace, with screenshots,
  numbered steps and Open page shortcuts.
- **Live sidebar telemetry**: GPU utilization, token rate, context donut and
  image/Xenon timings. Missing readings stay em dashes.
- **Model Shop**: hero Rune cards, engine status, shelves, live search over
  Hugging Face, transfers with progress, your library with Use and Remove.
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

- The Model Shop connects to `huggingface.co` only when you search, open a
  product or press Get, and downloads weights straight from the repository's
  `resolve` URLs. Ollama pulls go through the local Ollama server.
- Chat uses whichever harness you select. Local harnesses are addressed on
  loopback; DeepSeek API and any custom HTTP endpoint receive only the requests
  you send through them. MLX and llama-server are started on loopback.
- The Browser is the other network surface, using the Mac's normal access.
- Keys and tokens are stored in the login Keychain
  (`uk.pagevo.quanti.harness`; Hugging Face token under `huggingface-token`),
  not in `UserDefaults`, the project, logs or chat.
- No telemetry, account or database.

## Deliberately not here

No embedded inference engine, no bundled weights, no database, no project
storage, no diffusion or video engine and no 3D engine. Image, video, agent and
mission results are samples and say so. Forge's captures are CPU renders of a
proxy mesh, not Flux or Trellis.2 output, and the page labels both engines
"local stand-in". The full app's macOS 14-only surfaces are not used. MLX needs
Apple Silicon and a `mlx_lm.server` install; the shop explains that on Intel
instead of hiding the option.

## Layout

```
Resources/AppIcon.icns   Quanti AI app icon
Resources/QuantiLogo.png Quanti spiral logo used in the sidebar
Resources/Samples        four bundled illustrations used by Image, Video and 3D
Resources/Xenon          setup script, Python bridge and Xenon integration notes
Resources/Help           screenshots for the in-app Help tour
../ForgeKit              shared Forge pipeline: catalogue, geometry, software
                         renderer, critic, builder, runner, store
../ForgeUI               shared Forge page: idea cards, queue, run board, captures,
                         review panel, components
Sources/Design           theme tokens, 17 palettes, ambient descriptors, brand
Sources/Render           AmbientBackdrop + the ten Canvas effects
Sources/State            PreviewStore, HarnessStore/Client/Formats, Shop* (models,
                         catalog, Hugging Face client, transfers, servers, store),
                         FeatureStore, sample data, measured MachineInfo
Sources/Shell            window, sidebar, page router, right panel
Sources/Chat             chat view, message bubble, Markdown, NSTextView composer
Sources/Pages            every page, including Shop* (Model Shop, product sheet,
                         shelves, engine strip, search) and Help
Sources/Inspector        inspector panel, cards, hardware
Sources/Preview          Preview panel (shows the selected still on Image)
Sources/Settings         custom Settings window and Appearance
```

The design files are a copy of `LocalStudioCore/Sources/.../Design` with Swift 6
and `public` removed. If a token or palette changes there, copy it here too; the
renderer is likewise a copy of `LocalStudio/Shell/AmbientRenderer*`.
