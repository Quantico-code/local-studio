# Quanti AI 1.0.0 — Fast. Smart. Offline.

Quanti AI is a free local model studio for macOS, built around Quanti AI's open
models. It brings an LM Studio-style workflow to one native window: browse a
model shop, press **Get**, then press **Use** to chat on MLX, Ollama or
llama.cpp.

## Model Shop

- **Rune 2 and Rune 1** featured at the top of the shop, with the Paragraph
  family and the gated Xenon-1 tiers on the Quanti AI shelf.
- **Every model on Hugging Face** is one search away. The shop reads the real
  repository file list, groups split GGUF shards, marks a recommended quant
  (Q4_K_M first), and offers MLX snapshots where a full safetensors checkpoint
  exists.
- **Get downloads for real**: `URLSession` transfers with byte progress, speed
  and Cancel, or `ollama pull` with live layer progress. Downloads are stored in
  `~/Library/Application Support/Quanti AI/Models`; Ollama tags stay in
  Ollama's own store.
- **Use opens Chat on the right engine**: Ollama tags are selected at once;
  GGUF files start `llama-server` on port 8089 or are added to Ollama with
  `ollama create` when llama.cpp is not installed; MLX snapshots start
  `mlx_lm.server` on port 8081 on Apple Silicon.
- Disk-space check before a download starts, optional Hugging Face read token in
  the login Keychain for gated repositories, and Remove that deletes only what
  the shop installed.

## Engines

- **MLX** — new first-class harness preset for `mlx_lm.server` (Apple Silicon).
- **Ollama** — native `/api/chat`, pull, load/unload, auto context window.
- **llama.cpp** — GGUF files managed from the shop.
- Plus the existing harnesses: Strata, DeepSeek Harness and API, pi, oh-my-pi,
  LM Studio, vLLM, any OpenAI-compatible server, and the offline sample.

## The studio around it

- Chat, Agents, Forge, Image, Video, 3D, Knowledge, Missions, Browser,
  Connectors, Skills, Harnesses, Performance, Debug and a 19-topic Help tour
  with screenshots.
- 17 themes, including ten animated palettes. The new Quanti AI palette
  (mint → cyan → blue) replaces the old Hearth branding, icon and copy.
- Forge's real build → capture → review loop is unchanged.

## Install

1. Download `QuantiAI-1.0.0.zip` from this release.
2. Unzip it and move `QuantiAI.app` to Applications.
3. The build is ad-hoc signed and not notarised: on first launch, right-click the
   app and choose **Open**.

Or run the installer:

```bash
curl -fsSL https://raw.githubusercontent.com/Quantico-code/local-studio/main/scripts/install-release.sh | bash
```

Requires macOS 12 Monterey or later. MLX needs Apple Silicon; Ollama and
llama.cpp run on Intel and Apple Silicon.

## About the models

Rune 2 is a 35B open-weights deep-coding model with 3.2B active parameters,
trained in full 16-bit bf16 (Apache-2.0). Rune 1 is the original 35B / 3.2B
active model, 4-bit on a 24 GB GPU (Apache-2.0). Both live on Hugging Face:
<https://huggingface.co/quantilimited>. Rune weights are large (about 104 GB
for Rune 2's MLX snapshot, 112 GB for the full repository; about 64 GB for
Rune 1 4-bit), so the shop checks free disk space before a file transfer
starts. Ollama pull sizes are measured by Ollama.

Quanti AI is developed in public. Quanti Frontier is the company's long-term
open-weight research programme; Stage 1 (Research Foundation) is under way and
later stages are planned. Read more at <https://quanti-ai.pagevo.uk/frontier.html>.

**Fast. Smart. Offline.**
