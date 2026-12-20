# Quanti AI — Fast. Smart. Offline.

**Quanti AI** is a free, local model studio for macOS: a native window built
around a **Model Shop**. Press **Get** on Rune 2, Rune 1 or any Hugging Face
model, then press **Use** and chat on **MLX**, **Ollama** or **llama.cpp**.

<p align="center">
  <img src="launch/gallery/01-shop.png" alt="Quanti AI Model Shop on macOS: Rune 2 and Rune 1 hero cards, engine status and shelves of models" width="880">
</p>

## Download

**[Download the latest release →](https://github.com/Quantico-code/local-studio/releases/latest)**

1. Download `QuantiAI-<version>.zip` from the latest release.
2. Unzip it and move `QuantiAI.app` to Applications.
3. First launch only: right-click the app in Finder and choose **Open** (the
   build is ad-hoc signed, not notarised yet).

Or install from a terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/Quantico-code/local-studio/main/scripts/install-release.sh | bash
```

The script downloads the latest release, installs it to `~/Applications`, clears
the macOS quarantine flag and opens it.

**Requirements:** macOS 12 Monterey or later; Intel or Apple Silicon (the
release zip is universal). MLX needs Apple Silicon. Ollama and llama.cpp run on
both.

- GitHub repository: <https://github.com/Quantico-code/local-studio>
- Product Hunt launch (20 December 2026): <https://www.producthunt.com/products/rune-2-3?launch=rune-2-3>
- Website: <https://quanti-ai.pagevo.uk>
- Models on Hugging Face: <https://huggingface.co/quantilimited>

## The Model Shop

<p align="center">
  <img src="launch/gallery/02-rune-2.png" alt="The Rune 2 product page in Quanti AI with the 104.26 GB MLX snapshot read live from Hugging Face and a note that this disk is too small" width="880">
</p>

- **Rune 2 and Rune 1** sit at the top of the shop. Rune 2 is a 35B
  deep-coding model with 3.2B active parameters, trained in full 16-bit bf16
  (3 safetensors shards, Apache-2.0; about 104 GB as the MLX snapshot the app downloads, about 112 GB for the full repository). Rune 1 is the original 35B
  / 3.2B model (4-bit build about 64 GB on a 24 GB GPU; 16-bit build about
  114 GB).
- **The Quanti AI shelf** adds the Paragraph writing models and the four
  gated, non-commercial Xenon-1 text-to-3D tiers, plus 47 curated open-weight
  models from Qwen, Meta, Google, Mistral, DeepSeek, OpenAI, Moonshot, Z.ai,
  MiniMax, Microsoft, IBM and NVIDIA.
- **Search Hugging Face's public repository index.** The 24 most-downloaded
  matches for your query appear with Get and Files. Each product loads the real
  file list from `huggingface.co` and offers the engine choices the repository
  actually supports.
- **Get** picks the best default for your Mac and starts a real download:
  `URLSession` transfers with byte progress, speed and Cancel for files and
  snapshots, or `ollama pull` with live layer progress for Ollama tags. One
  transfer runs at a time.
- **Choose files and engine** opens a product page: MLX snapshot, Ollama tag,
  or a GGUF quant for llama.cpp. Split GGUF shards are grouped, Q4_K_M is
  marked Recommended, and the footer shows the real size against your free
  disk space. If a model will not fit, the shop says so before downloading.
  Ollama pull sizes and storage are managed by Ollama.
- **Use** puts the model into Chat:
  - an **Ollama** tag is selected at once;
  - a **GGUF** file starts `llama-server` on port 8089, or — when llama.cpp
    is not installed — is registered into Ollama with `ollama create`;
  - an **MLX** snapshot starts `mlx_lm.server` on port 8081 on Apple Silicon.
- **Remove** deletes only what the shop installed. Downloads live in
  `~/Library/Application Support/Quanti AI/Models/<org>__<repo>/`; Ollama
  tags stay in Ollama's own store. Gated repositories can use a Hugging Face
  read token, stored in the login Keychain.

## Engines

| Engine | How Quanti AI uses it |
| --- | --- |
| **MLX** | `mlx_lm.server` on `127.0.0.1:8081` (OpenAI-compatible SSE). Apple Silicon only. |
| **Ollama** | Native `/api/chat` with streaming NDJSON and real token metrics; `/api/tags` inventory; tags from the shop. |
| **llama.cpp** | GGUF quants from the shop; `llama-server` on `127.0.0.1:8089`; Ollama fallback through `ollama create`. |
| **Strata** | Local OpenAI-compatible server on `127.0.0.1:8080`. |
| **LM Studio / vLLM / custom** | Any OpenAI-compatible `/v1/chat/completions` SSE endpoint. |
| **DeepSeek API** | `api.deepseek.com`, key in the login Keychain. |
| **FreeBuff** | The free unlimited coding agent CLI, run headlessly per prompt (`freebuff -p`). Free models funded by ads; sign in once from the terminal with your FreeBuff account. |
| **DeepSeek Harness, pi, oh-my-pi** | CLI agents on `PATH`; NDJSON/plain-text streaming. |
| **Offline sample** | Canned replies for the tour; no socket is opened. |

## The studio around the shop

- **Chat** with a real composer, Markdown, live token and speed metrics, an
  automatic context window for Ollama, model menu and Stop.
- **Forge**: a measured 3D asset loop — brief, build a proxy mesh, five real
  captures, review, measured critique, revise. Runs tick off-page, pause and
  reload. Every PNG, OBJ and score is real; the model handoffs are labelled
  local stand-ins. See [FORGE.md](FORGE.md).
- **Agents, Missions, Image, Video, 3D**: bundled sample runs, each labelled
  as a sample where no model is called.
- **Knowledge**: local import of text, Markdown, CSV and JSON with indexed-only
  search.
- **Browser**: a real `WKWebView` with a non-persistent store.
- **Connectors**: a 38-service integration catalogue — computer use through the
  macOS accessibility session, Blender and Unreal Engine 5 MCP, Unity, Godot,
  VS Code, Chrome, Docker, Kubernetes, GitHub, Notion, Obsidian, Slack,
  Discord, Figma, Home Assistant, Apple Notes/Reminders/Calendar, Mail,
  Messages, Excel & CSV, Houdini, Maya, DaVinci Resolve, Ableton Live and
  more — each a least-privilege definition of the tools it would expose, with
  write and command tools blocked until you allow them. FreeMilk and FreeBuff
  sit alongside them as cloud harnesses for agentic work: strong free cloud
  models that plan and review while weaker local models execute. A cloud
  connection sends requests off the Mac, and its send/orchestrate tools are
  blocked by default.
- **Skills, Harnesses, Performance, Debug**: local definitions and
  measured hardware.
- **Help**: a 19-topic in-app tour with real screenshots and Open page
  shortcuts.
- **17 themes**, ten of them animated, with Reduce Motion support.

<p align="center">
  <img src="launch/gallery/04-installed-chat.png" alt="Quanti AI Chat with an installed model selected" width="880">
</p>

## Quanti Frontier

Quanti AI for Mac is the front door to work we publish in public. **Quanti
Frontier** is Quanti AI's long-term research programme towards open-weight
foundation models that compete on reasoning, coding, mathematics and agentic
work.

- **Stage 1 — Research Foundation: under way.** Rune 1 and Rune 2 open
  weights (Apache-2.0), a 400k-record deep-coding dataset, a repeatable
  single-node training and evaluation pipeline, experiments on small
  A100-80GB slices.
- **Later stages: planned.** Architecture and training research, tool-use and
  agentic research, advanced model development, frontier-scale training and
  open release. The 256+ GPU cluster is a long-term objective, not available
  today.
- Six priorities: foundation model development, advanced reasoning, agentic
  intelligence, software engineering, efficient intelligence and open
  research.

Read more at <https://quanti-ai.pagevo.uk/frontier.html>.

## Build from source

The shipped app is the `StudioPreview` shell. It needs only the Swift toolchain
(Command Line Tools are enough); there is no package manager and no dependency.

```bash
cd StudioPreview
./build.sh          # compiles Sources into build/QuantiAI.app
./test.sh           # headless harness tests (chat, engines, shop, Forge, Xenon bridge)
./install.sh        # builds, copies to ~/Applications/QuantiAI.app and opens it
```

A universal (Intel + Apple Silicon) build is one command:

```bash
QUANTI_ARCHS="arm64 x86_64" ./scripts/package-release.sh 1.0.0
# → dist/QuantiAI-1.0.0.zip and dist/QuantiAI-1.0.0.zip.sha256
```

The release workflow in `.github/workflows/release.yml` runs on every `v*` tag
(or by hand from the Actions tab): static checks, harness tests, universal
build, packaging and a GitHub release with the zip and checksum attached.

Forge and launch material:

- [FORGE.md](FORGE.md) — Forge install steps and walkthrough.
- [StudioPreview/README.md](StudioPreview/README.md) — what works and what is
  deliberately a sample.
- [launch/PRODUCT_HUNT_LISTING.md](launch/PRODUCT_HUNT_LISTING.md) — the full
  Product Hunt listing, gallery captions, maker comment, Frontier section,
  launch checklist and social copy.
- [docs/quanti-ai-desktop-website-prompt.md](docs/quanti-ai-desktop-website-prompt.md)
  — the brief for adding the desktop app page to quanti-ai.pagevo.uk.

### Repository layout

```
StudioPreview/          the shipped Quanti AI.app (macOS 12+, SwiftUI, CLT only)
  Sources/State/Shop*   model shop: catalog, Hugging Face client, transfers, servers
  Sources/Pages/Shop*   model shop views and product sheet
ForgeKit/, ForgeUI/     shared Forge pipeline and page (also used by the Xcode app)
LocalStudio/            earlier Local Studio macOS 14 Xcode app (needs full Xcode)
LocalStudioCore/        its Swift package (local store, engines, design tokens)
scripts/                verify.sh, forge probes, package-release.sh, install-release.sh
launch/                 Product Hunt kit, release notes, gallery images
docs/                   website edit prompt
```

### Checks

```bash
./scripts/verify.sh --static-only   # parse, 400-line gate, copy guard, Forge probes
cd StudioPreview && ./test.sh       # headless harness
```

The repository also contains the earlier **Local Studio** macOS 14 Xcode app
(`project.yml`, `LocalStudio/`, `LocalStudioCore/`, `ARCHITECTURE.md`,
`PROGRESS.md`, `DECISIONS.md`). It needs Xcode 16.3+ and has not been built on
this host; the Quanti AI app is built and tested from `StudioPreview/`.

## Privacy

Quanti AI has no account, no analytics and no telemetry. Chat requests go only
to the engine you choose — local engines on loopback, or a cloud harness you
configure. The Model Shop connects to `huggingface.co` only when you search,
open a product or press Get. The Browser uses the Mac's normal network access.
Keys and tokens live in the login Keychain.

## Licence

The Quanti AI app is open source under the [Apache License 2.0](LICENSE).
Quanti AI model weights on Hugging Face keep
their own licences: Rune 1, Rune 2 and Paragraph-Ace are Apache-2.0; Xenon-1 is
gated and non-commercial. See each model card on
<https://huggingface.co/quantilimited>.
