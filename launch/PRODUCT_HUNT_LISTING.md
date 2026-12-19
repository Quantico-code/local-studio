# Product Hunt listing — Quanti AI for macOS

Release day: **Sunday 20 December 2026** (launch day starts 12:01 AM PT =
08:01 UTC; the countdown on quanti-ai.pagevo.uk uses `2026-12-20T08:01:00Z`).
Product: Quanti AI 1.0.0, free, macOS 12+. Listing owner: Lucas Owen, founder
of Quanti AI.

Everything below is ready to paste into Product Hunt. Copy the tagline,
description and first comment exactly; upload the gallery files from
`launch/gallery/` in order.

---

## Listing fields

| Field | Value |
| --- | --- |
| Name | Quanti AI |
| Tagline (52/60 characters) | Run Rune, MLX, Ollama & llama.cpp models on your Mac |
| Website | https://github.com/Quantico-code/local-studio/releases/latest |
| Pricing | Free |
| Primary category / topics | Mac, Artificial Intelligence, Developer Tools, Open Source, GitHub, Software Engineering |
| Launch date | 20 December 2026, 12:01 AM PT (08:01 UTC) |
| GitHub | https://github.com/Quantico-code/local-studio |
| Company site | https://quanti-ai.pagevo.uk |
| Models | https://huggingface.co/quantilimited |
| Company launch page (after the site update) | https://quanti-ai.pagevo.uk/desktop.html |
| Maker profile | https://www.producthunt.com/@quantico_code |

**Short description (for the 260-character field, 197 characters):**

> Quanti AI is a free local model studio for macOS. Open a model shop, press Get on Rune 2, Rune 1 or any Hugging Face model, then press Use to chat on MLX, Ollama or llama.cpp. Fast. Smart. Offline.

**First Playbook / "What is it?" prompt (if Product Hunt asks):**

> A free local model studio for macOS with a built-in model shop. Get Rune 2, Rune 1 or any Hugging Face model in two clicks, then run it on MLX, Ollama or llama.cpp.

**Promo code / offer:** none. The app and the models are free.

---

## Description (paste into the long description field)

**Fast. Smart. Offline.** Quanti AI is a local model studio for macOS — a calm,
native window around the open models we publish and the engines that run them.

**A model shop, not a list of links.** The Model Shop is the front door of
Quanti AI. Rune 2, our 35B deep-coding specialist, and Rune 1 sit at the top.
Curated shelves hold the Paragraph writing family, the gated Xenon-1
text-to-3D tiers and 47 checked open-weight models from Qwen, Meta, Google,
Mistral, DeepSeek, OpenAI, Moonshot, Z.ai, MiniMax, Microsoft, IBM and NVIDIA.
The search field searches **all public repositories on Hugging Face** (the 24
most-downloaded matches for your query), not only the curated ones.

**Press Get. Press Use. That is the whole workflow.**
- **Get** reads the repository's real file list, picks the best default for
  your Mac and starts a real download with progress, speed and Cancel. Split
  GGUF shards are grouped. Q4_K_M is marked Recommended. If a download will not
  fit on your disk, the shop tells you before it starts.
- **Choose files and engine** opens a product page with every honest option:
  MLX snapshot, GGUF quants for llama.cpp, or an Ollama tag.
- **Use** puts the model into Chat. Ollama tags are selected at once. A GGUF
  file starts `llama-server` on port 8089, or is registered into Ollama when
  llama.cpp is not installed. An MLX snapshot starts `mlx_lm.server` on port
  8081 on Apple Silicon.

**Three engines, one window.** Quanti AI works with **MLX** (Apple's framework
for Apple Silicon), **Ollama** and **llama.cpp**. The Harnesses page also
connects Strata, LM Studio, vLLM, DeepSeek's API and any OpenAI-compatible
server, plus CLI agents pi, oh-my-pi and the DeepSeek Harness.

**A whole studio behind the shop.** Chat with live token metrics and an
automatic context window. Forge, a measured build → capture → review loop for
3D assets. Agents, Missions, Knowledge, Browser, Connectors, Skills and a
19-topic Help tour with screenshots, all in the same window. 17 themes are
included. Knowledge, Browser, Forge captures and hardware readings are real;
Image, Video, Agents and Missions are clearly labelled samples.

**Built in public, by Quanti AI.** Quanti AI is the studio of Lucas Owen. We
ship models, weights, datasets and tools in public on Hugging Face and GitHub.
Quanti AI for Mac is the missing front door: one place to get the models and
use them offline.

**Free to download from GitHub.** Quanti AI is open source, macOS 12 or later,
for Intel and Apple Silicon. No account, no telemetry, no subscription.
Weights come straight from huggingface.co.

---

## The Quanti Frontier section (use in the description or maker comment)

**Why open models matter: Quanti Frontier.** Quanti AI for Mac is a product,
not a research claim. Behind it sits **Quanti Frontier**, our long-term
research initiative working towards open-weight foundation models that can
compete with the frontier in reasoning, coding, mathematics and agentic work.

- **Where it stands.** Stage 1, Research Foundation, is under way. Rune 1 and
  Rune 2 are the first published systems: open weights, Apache-2.0, on Hugging
  Face, with a 400k-record deep-coding dataset and a repeatable single-node
  training and evaluation pipeline. Experiments run on small-scale A100-80GB
  slices. The large multi-node clusters (256+ GPUs) are a stated objective,
  not something that exists today.
- **Six research priorities.** Foundation model development, advanced
  reasoning, agentic intelligence, software engineering, efficient intelligence
  and open research. Rune's sparse Mixture-of-Experts design (35B total, 3.2B
  active) is the architecture the programme knows best.
- **Five stages, one under way.** Stage 1 is under way; architecture and
  training research, tool-use and agentic research, advanced model development,
  frontier research and open release are planned. Dates are not attached to
  stages because honesty matters more than a schedule.
- **How we work.** Open by default. Honest about scope: planned work is
  labelled planned. Measured, not claimed: public benchmarks before public
  capability statements.

Read the programme at **https://quanti-ai.pagevo.uk/frontier.html**.

---

## Gallery (upload in this order from `launch/gallery/`)

| # | File | Caption |
| --- | --- | --- |
| 1 | `01-shop.png` | **The Model Shop.** Rune 2 and Rune 1 at the top, MLX / Ollama / llama.cpp status, and shelves for every family. |
| 2 | `02-rune-2.png` | **Every file, honestly listed.** Rune 2's product page: 35B total, 3.2B active, 16-bit bf16, and the 104.26 GB MLX snapshot read live from Hugging Face, with a clear note that this disk is too small. |
| 3 | `03-rune-2-disk-check.png` | **No doomed downloads.** Get on Rune 2 on a small disk explains exactly how much space it needs and how much is free. |
| 4 | `04-installed-chat.png` | **Chat, ready for your model.** The model menu lists everything you installed, the Inspector shows live metrics, and the composer waits for your prompt. |
| 5 | `05-search-hugging-face.png` | **All of Hugging Face.** Search any repository, open Files, choose a GGUF quant or an MLX snapshot. |
| 6 | `06-help-tour.png` | **A 19-topic visual tour.** Every page is walked through inside the app, with real screenshots and Open page shortcuts. |
| 7 | `07-library.png` | **In your library.** What the shop downloaded sits beside your existing Ollama tags, each row with one Use button and a Remove control. |

The first image is the thumbnail: dark navy, mint/cyan hero cards, the Quanti
spiral logo. Do not add extra text to the screen captures; captions carry the
story.

---

## Maker's first comment (post immediately after launch goes live)

> Hey Product Hunt — I'm Lucas, the founder of Quanti AI. 👋
>
> I build open models in public: Rune 2, our 35B deep-coding specialist with
> 3.2B active parameters trained in full 16-bit bf16, and Rune 1, the original
> 35B / 3.2B model that runs 4-bit on a 24 GB GPU. Both are Apache-2.0 on
> Hugging Face. But every time someone wanted to actually *use* one, they hit
> the same wall: find the repo, pick a quant, download shards, work out which
> engine takes what, start a server, configure a client.
>
> **Quanti AI for Mac is the front door I wanted.** It is a native macOS app
> built around a model shop. Rune 2 and Rune 1 are on the top shelf. Press
> **Get** and it reads the real Hugging Face file list, chooses the right
> default for your Mac, checks your free disk space and downloads with real
> progress (file downloads only; Ollama pulls are handled by Ollama). Press **Use** and Chat opens on the right engine: MLX on Apple
> Silicon, Ollama for tags, llama.cpp for GGUF files (or Ollama automatically
> if llama.cpp isn't installed). You can also search all public repositories on
> Hugging Face, not only our curated shelves.
>
> Around the shop is the rest of the studio: Chat with real token metrics,
> Forge's measured 3D asset loop, Agents, Missions, Knowledge, Browser and a
> 19-topic Help tour that walks through every screen with screenshots.
>
> A few things I want to be straight about:
> - **Rune 1 and 2 are big.** Rune 2's MLX snapshot is about 104 GB (the full
>   repository is about 112 GB) and Rune 1's is about 64 GB. The shop refuses a
>   file download that won't fit and tells you why.
> - **MLX is Apple Silicon only.** On Intel Macs the app downloads MLX
>   snapshots but runs GGUF files through llama.cpp or Ollama.
> - **Xenon-1 is gated and non-commercial.** You request access on Hugging
>   Face; the shop links you there.
> - **Image, Video, Agents and Missions are labelled samples.** Forge's
>   captures, Knowledge search, the Browser and Hardware readings are real.
>   We never dress a sample up as a model run.
> - The first build is ad-hoc signed and not notarised, so right-click → Open
>   the first time.
>
> Underneath the product is **Quanti Frontier**, our research initiative.
> Stage 1 (Research Foundation) is under way: open-weight Rune 1 and Rune 2, a
> 400k-record deep-coding dataset, a repeatable single-node pipeline, and
> experiments on small A100-80GB slices. The later stages — reasoning, agents,
> efficient architectures, frontier-scale training — are planned, and we label
> them that way. More at quanti-ai.pagevo.uk/frontier.html.
>
> It's free, open source, and installs from GitHub Releases (macOS 12+, Intel
> and Apple Silicon). I'd love to hear which model you download first, which
> engine you use, and what's missing. I'll be here all day answering
> everything.
>
> — Lucas

**Pinned reply after launch (add when live):**

> Thank you all — we're live! Download: https://github.com/Quantico-code/local-studio/releases/latest
> New site page: https://quanti-ai.pagevo.uk/desktop.html
> And if you run Rune 2, tell me your hardware and what you build. 🚀

---

## Launch-day checklist (20 December 2026)

**The day before (19 December):**
- [ ] Publish the GitHub release: push tag `v1.0.0` (or run the "Release Quanti AI"
      workflow) and check the release has `QuantiAI-1.0.0.zip` and its
      `.sha256` file.
- [ ] Download the release zip on a clean Mac (or fresh user account), unzip,
      right-click → Open, launch Quanti AI and confirm the Model Shop loads.
- [ ] Publish `desktop.html` and the site edits from
      `docs/quanti-ai-desktop-website-prompt.md`.
- [ ] Upload the seven gallery images, set the thumbnail to `01-shop.png`,
      and schedule the listing for 12:01 AM PT.
- [ ] Copy the maker comment into a note so it can be pasted the second the
      listing goes live.
- [ ] Save the maker comment and a few replies as drafts; set a phone alarm for
      08:00 UTC.

**Launch day:**
- [ ] 08:01 UTC: listing goes live. Post the maker comment immediately.
- [ ] Reply to every comment within an hour for the first six hours.
- [ ] Post on X, LinkedIn, Bluesky and Mastodon with `01-shop.png` and the
      GitHub link (copy below).
- [ ] Post a short launch note on Hugging Face (on the `quantilimited` profile
      or the Rune 2 model card discussion).
- [ ] Ask friends one specific thing: "Could you try Get on a small model and
      tell me if Use opens Chat?" — not just an upvote.
- [ ] Share a progress update at midday PT and an "I'm still here" comment at
      6 PM PT.

**After launch:**
- [ ] Collect the top five feature requests from comments into a GitHub issue
      labelled `launch`.
- [ ] Fix any install snag the same day and upload a patch release.
- [ ] Thank the top commenters in a final comment with the download count and
      first-week numbers.

---

## Social posts

**X / Twitter**
> Rune 2 and Rune 1 in a model shop. Press Get. Press Use. Chat on MLX, Ollama
> or llama.cpp. And public repositories on Hugging Face are one search away.
> Quanti AI for Mac is free and open source. Fast. Smart. Offline.
> Live on Product Hunt today → [link]

**LinkedIn**
> Today we launched Quanti AI for Mac: a free local model studio with a model
> shop. Browse Rune 2, Rune 1 and every Hugging Face model, press Get, then
> Use to run it on MLX, Ollama or llama.cpp. It is part of our wider work at
> Quanti AI, alongside Quanti Frontier, our open-weight research programme
> (Stage 1 under way, later stages planned). Download from GitHub, and find us
> on Product Hunt today.

**Hugging Face community post**
> We built a Mac app for `quantilimited` models. Open the Model Shop, press
> Get on Rune 2, Rune 1 or any GGUF repo, then Use to chat through MLX, Ollama
> or llama.cpp. It's free and open source — feedback welcome on the release.

---

## FAQ (for comments and the website)

**Is it really free?** Yes. The app is open source under the Apache License
2.0 (see `LICENSE` in the repository), and the Quanti AI weights are free on
Hugging Face (Apache-2.0 for
Rune 1, Rune 2 and Paragraph-Ace; Xenon-1 is gated, non-commercial).

**Does it bundle models?** No. The shop downloads weights straight from
huggingface.co into `~/Library/Application Support/Quanti AI/Models`. Ollama
pulls use Ollama's own store.

**What engines does it use?** MLX (`mlx_lm.server`), Ollama and llama.cpp
(`llama-server`, or `ollama create` as a fallback for GGUF files). Strata,
LM Studio, vLLM, DeepSeek and any OpenAI-compatible server also work through
Harnesses.

**Does Rune 2 run on my Mac?** Rune 2's MLX snapshot is about 104 GB (about
112 GB for the full repository) and Rune 1's is about 64 GB. You need that
much free disk space, plus enough memory to load it. Before a file download
the shop shows the numbers and refuses a download that cannot fit. Ollama
pulls are managed and measured by Ollama.

**Which Macs are supported?** macOS 12 Monterey or later, Intel or Apple
Silicon. MLX needs Apple Silicon. Ollama and llama.cpp work on both.

**Is my data private?** Chat requests go only to the engine you choose on
loopback, unless you pick a cloud harness. No account, no analytics, no
telemetry. The optional Hugging Face token lives in the login Keychain.

**Why is the first launch blocked by macOS?** The build is ad-hoc signed but
not notarised. Right-click the app in Finder, choose Open, then confirm. The
install script clears the quarantine flag for you.

**Where does the name come from?** Quanti AI is the company behind this
studio, Crystal, Explication and PageVo (quanti-ai.pagevo.uk). The GitHub
repository keeps its original name, `local-studio`, because it also holds the
earlier Local Studio code.

---

## Launch assets

- `launch/gallery/01-shop.png` … `07-library.png` — seven real captures
  (1320 × 805 PNG) from the shipped QuantiAI.app: the Model Shop, the live
  Rune 2 product page, the Rune 2 disk-space notice, Chat, live Hugging Face
  search, the in-app Help tour and the downloaded-model library.
- `launch/RELEASE_NOTES.md` — GitHub release body.
- `launch/PRODUCT_HUNT_LISTING.md` — this file.
- `docs/quanti-ai-desktop-website-prompt.md` — the website brief that adds
  `desktop.html` and links GitHub and Product Hunt.
