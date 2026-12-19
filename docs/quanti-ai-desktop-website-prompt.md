# Prompt: add the Quanti AI desktop app to quanti-ai.pagevo.uk

Copy everything between the lines into your coding agent (Claude Code, Codex,
Cursor, or similar) with the website repository open. It is written to be
handed over as-is.

---

## Your role

You are a senior front-end designer and developer. You edit the existing
static website at **https://quanti-ai.pagevo.uk** (repository checked out
locally). Do not rebuild the site. Do not change its framework, fonts, colour
system or tone. You add one new page for the **Quanti AI desktop app**, link it
from every page, and make it look like the best page on the site.

## The product you are presenting

**Quanti AI for Mac** (version 1.0.0) is a free, open-source local model studio
for macOS, built by Quanti AI (Lucas Owen). It is a native window built around
a **Model Shop**, in the style of LM Studio and Ollama:

- **Get → Use → Chat.** Press Get on a model and it downloads from Hugging
  Face with real progress. Press Use in your library and Chat opens on the
  right engine.
- **Rune 2 and Rune 1** sit at the top of the shop. Rune 2: 35B total / 3.2B
  active parameters, full 16-bit bf16, Apache-2.0, 3 safetensors shards, about
  about 104 GB as the MLX snapshot (112 GB in the full repository), live on
  Hugging Face. Rune 1: 35B / 3.2B active, 4-bit build on a
  24 GB GPU, 2 shards about 64 GB; 16-bit build about 114 GB.
- **The whole Quanti AI family on the Quanti AI shelf:** Rune 2, Rune 1 and
  Rune 1 16-bit; Paragraph-Lite, Paragraph-Turbo, Paragraph-Novel and
  Paragraph-Ace writing models; the four Xenon-1 text-to-3D tiers (gated,
  non-commercial recipe repos, access requested on Hugging Face). Plus 47
  curated open-weight models and **search across public Hugging Face
  repositories** (the 24 most-downloaded matches for a query).
- **Three engines:** MLX (`mlx_lm.server`, Apple Silicon), Ollama (tags, pulls
  with live progress) and llama.cpp (GGUF quants, split shards grouped,
  `llama-server`, with `ollama create` fallback). Strata, LM Studio, vLLM,
  DeepSeek and any OpenAI-compatible server work through the Harnesses page.
- **The rest of the studio:** Chat with live token metrics and automatic
  context window; Forge (measured 3D build → capture → review loop); Agents,
  Missions, Knowledge, Browser, Connectors, Skills, Performance, Debug;
  Image, Video, 3D views (bundled samples, labelled as samples); a 19-topic
  Help tour with screenshots; 17 themes.
- **Honest facts you must keep true:**
  - Free and open source. macOS 12 Monterey or later, Intel and Apple Silicon.
    MLX needs Apple Silicon; Ollama and llama.cpp run on both.
  - Weights download straight from huggingface.co. No bundled models, no
    account, no telemetry.
  - Rune 2's MLX snapshot is about 104 GB (about 112 GB in the full
    repository) and Rune 1's about 64 GB. For file downloads the app checks
    free disk space before a transfer starts; Ollama pulls are managed by
    Ollama.
  - Xenon-1 is gated and non-commercial.
  - Image, Video, Agents and Missions are clearly labelled samples, not real
    model runs. Do not present them as shipped generation features.
  - The first build is ad-hoc signed and not notarised. Tell users to
    right-click → Open on first launch, or use the install script.
  - Quanti Frontier: Stage 1 (Research Foundation) is under way; later stages
    and a 256+ GPU cluster are stated goals, not available today.
- **Links (use these exact URLs):**
  - GitHub repository: `https://github.com/Quantico-code/local-studio`
  - Latest download: `https://github.com/Quantico-code/local-studio/releases/latest`
  - Releases page: `https://github.com/Quantico-code/local-studio/releases`
  - Product Hunt launch page: `https://www.producthunt.com/products/rune-2-3?launch=rune-2-3`
    (the app ships alongside the Rune 2 launch on **20 December 2026**; use
    this URL for the Product Hunt button, and add the Rune 2 page URL only if
    a separate app listing is created later)
  - Hugging Face: `https://huggingface.co/quantilimited`
  - Raw install script: `https://raw.githubusercontent.com/Quantico-code/local-studio/main/scripts/install-release.sh`
  - One-line install:
    `curl -fsSL https://raw.githubusercontent.com/Quantico-code/local-studio/main/scripts/install-release.sh | bash`

## The existing site: respect it

The site is plain static HTML with a shared `assets/site.css` (currently
`assets/site.css?v=7` — bump to `v=8` on every page after you edit it) and
vanilla JavaScript. It already has these pages, each with its own inline or
shared script for the ambient canvas background and scroll reveals:
`index.html`, `models.html`, `frontier.html`, `products.html`,
`about.html` (also `crystal.html`, `explication.html`, `pagevo.html`).
Read them first and copy their structure, class names and patterns.

Design tokens already in `site.css` (use these; do not invent a new palette):

- `--bg: #050a26` (navy base), plus the site's existing elevated surface,
  border and muted-text variables.
- Brand gradient `--grad`: mint `#1FE8C6` → cyan `#25C2F4` → blue `#2F6FF6`.
- Headings use the site's existing display font; body uses its system stack.
  Do not add a web font that is not already loaded.
- Cards are dark glass panels with a 1px light border, rounded corners and a
  soft gradient glow on hover. Buttons: primary uses the mint→blue gradient
  with navy text; secondary is a glass outline button.
- Motion: a slow animated background, reveal-on-scroll, and the launch
  countdown already on the home page for `2026-12-20T08:01:00Z` (12:01 AM PT,
  20 Dec 2026).
- The "Fast. Smart. Offline." slogan and the spiral mint→cyan→blue logo on
  navy are the brand anchors.

Do **not** change existing colours, fonts, header/footer layout or copy,
except for the small shared edits listed below. Keep all existing pages
working and visually unchanged apart from those edits.

## Deliverable 1 — new page `desktop.html`

Create `desktop.html` at the site root, reusing the header and footer markup
from `index.html` (update the year and links to match). Add the page's own
styles either in a new `assets/desktop.css` linked after `site.css`, or in a
clearly scoped `<style>` block; put interactions in a small inline script or
`assets/desktop.js`. No frameworks, no build step, no external dependencies.

Build the page in this exact section order. Every section has a short
eyebrow (uppercase, letter-spaced, mint), a large headline and a readable
lede. Alternate text-left / visual-right layouts so the page has rhythm.

### 1. Hero — "the shop"

- Eyebrow: `QUANTI AI FOR MAC · VERSION 1.0 · OUT NOW`
- H1: **Every model. One shop. Yours to run.**
- Lede: "Quanti AI is a free local model studio for macOS. Open the Model
  Shop, press Get on Rune 2, Rune 1 or any Hugging Face model, then press Use
  to chat on MLX, Ollama or llama.cpp."
- Slogan line under the lede: **Fast. Smart. Offline.**
- Primary button: **Download for macOS** → latest download URL.
- Secondary button: **See us on Product Hunt** → Product Hunt URL.
- Tertiary text link: **Star on GitHub** → repository URL.
- A row of small chips: `macOS 12+` · `Intel + Apple Silicon` · `MLX · Ollama
  · llama.cpp` · `Free & open source`.
- Visual: the app screenshot `assets/desktop/01-shop.png` inside a polished
  macOS-style window frame (traffic-light dots drawn in CSS, rounded corners,
  1px glass border, a wide mint→cyan→blue glow behind it, a faint floating
  animation disabled under `prefers-reduced-motion`). The screenshot is
  1320 × 805 (about 1.64:1); show it whole, never cropped.
- Under the hero, a small **launch strip**: "Launching on Product Hunt — 20
  December 2026 · 08:01 UTC" with a live countdown to `2026-12-20T08:01:00Z`.
  After that moment show "Live on Product Hunt now" with a link. Reuse the
  countdown approach from the home page; keep it accessible (no flashing, an
  `aria-live="off"` on the ticking numbers).

### 2. "Get. Use. Chat." — the three-step story

Three cards in a row (stack on mobile), each with a large gradient number:

1. **Get.** "Press Get on Rune 2, Rune 1 or any model in the shop. Quanti AI
   reads the real Hugging Face file list, picks the best default for your Mac
   and checks that the download fits on your disk."
2. **Use.** "Press Use in your library. Ollama tags are selected at once. GGUF
   files start llama-server or are added to Ollama. MLX snapshots start
   mlx_lm.server on Apple Silicon. Chat opens on the right engine."
3. **Chat.** "Talk to the model offline, with live token and speed metrics, an
   automatic context window, conversation search and a model menu that lists
   what you installed."

### 3. The Model Shop — feature block with screenshot

- Eyebrow `THE MODEL SHOP`, headline **A storefront, not a list of links.**
- Copy: two short paragraphs. Mention the Rune hero cards at the top, the
  Quanti AI shelf (Rune, Paragraph, Xenon-1), 47 curated models, and the
  search field that searches public Hugging Face repositories (top 24 matches
  by downloads). Mention the
  product page: MLX snapshot, Ollama tags and GGUF quants; split shards
  grouped; Q4_K_M marked Recommended; real sizes and free disk space; one
  transfer at a time with progress, speed and Cancel.
- Visual: `assets/desktop/05-search-hugging-face.png` or a second shop image
  in the same window frame, with a small floating caption chip such as
  "Real file list · real sizes".
- Four small feature bullets with mint check icons: "Gated repos: add a
  Hugging Face read token stored in the login Keychain", "Xenon-1 tiers link
  to the access request", "Remove deletes only what the shop installed",
  "Downloads live in `~/Library/Application Support/Quanti AI/Models`".

### 4. Rune 2 and Rune 1 — the models at the top of the shop

Two large spotlight cards side by side, Rune 2 first (accent gradient border)
and Rune 1 second (glass border). Each has the model name, a one-line
description, a compact spec grid, and two links: **View on Hugging Face** and
**Models page** (`models.html`).

- **Rune 2** — "Deep-coding specialist. 35B total, 3.2B active, trained in
  full 16-bit bf16." Specs: Parameters `35B total · 3.2B active`; Precision
  `16-bit bf16, 3 shards`; Download `about 104 GB (MLX snapshot) · 112 GB full
  repo`; Licence `Apache-2.0`;
  Status `Live on Hugging Face`. Tag: `Flagship`.
- **Rune 1** — "The original 35B / 3.2B open deep-coding model." Specs:
  Parameters `35B total · 3.2B active`; Precision `4-bit on a 24 GB GPU (2
  shards), 16-bit (33 shards)`; Download `about 64 GB · 16-bit about 114 GB`;
  Licence `Apache-2.0`; Status `Live on Hugging Face`. Tag: `Original`.
- Note line under the cards: "Large models need room. Quanti AI checks your
  free disk space before every file download and tells you when a model will
  not fit (Ollama pulls are managed by Ollama)."
- Below, a slim full-width banner for the **Quanti AI shelf**: "Paragraph for
  writing. Xenon-1 for text-to-3D (gated, non-commercial). Plus curated
  models from Qwen, Meta, Google, Mistral, DeepSeek, OpenAI, Moonshot, Z.ai,
  MiniMax, Microsoft, IBM and NVIDIA." Link **Browse the models →
  `models.html`**.

### 5. Three engines, one window

Eyebrow `ENGINES`, headline **Bring the engine you already trust.**
Three equal cards, each with an icon you draw in inline SVG, a short
explanation and a mono `chips` row:

- **MLX** — "Apple's framework for Apple Silicon. The Model Shop starts
  mlx_lm.server on port 8081 from MLX snapshots." Chips: `Apple Silicon`,
  `mlx_lm.server · :8081`, `Snapshot`.
- **Ollama** — "Select a tag, or pull a model from the shop with live layer
  progress. Uses Ollama's own model store." Chips: `Intel + Apple Silicon`,
  `:11434`, `Tags + pulls`.
- **llama.cpp** — "Pick a GGUF quant. Split shards are grouped automatically.
  Runs llama-server on port 8089, with ollama create as a fallback." Chips:
  `Intel + Apple Silicon`, `llama-server · :8089`, `GGUF`.
- Under the cards, one line: "Also in Harnesses: Strata, LM Studio, vLLM,
  DeepSeek API, any OpenAI-compatible server, pi, oh-my-pi and the DeepSeek
  Harness."

### 6. "More than a shop" — bento grid

Eyebrow `THE STUDIO`, headline **A full studio grows around the model.**
A bento grid (one wide tile, two medium, several small; CSS grid with
`grid-template-areas`, collapsing to one column below 760 px). Each tile is a
glass card with a small mint line icon, a title and 1–2 sentences:

- **Chat** (wide tile) — "Live token and speed metrics, an automatic context
  window, Markdown answers and a library of every model you installed."
  Include `assets/desktop/04-installed-chat.png` in this tile if it stays
  legible, otherwise skip the image here.
- **Forge** — "A measured 3D asset loop: describe an idea, build it, capture
  it and review it, with the run recorded step by step."
- **Agents & Missions** — "Plan work and follow a mission board. The bundled
  runs are labelled samples."
- **Knowledge** — "Add folders of your own documents and search them locally
  from Chat."
- **Browser & Connectors** — "A built-in browser and connectors for the tools
  you already use."
- **Skills & Harnesses** — "Reusable skills and a harness for every engine,
  from local servers to CLI agents."
- **Help tour** — "19 topics with real screenshots and an Open page shortcut
  on every one."
- **17 themes** — "From a calm Quanti navy to animated palettes, with a
  reduced-motion respectful renderer."
- Add a small honest footnote under the grid: "Image, Video, Agents and
  Missions are bundled samples in v1.0. Forge captures, Knowledge search, the
  Browser and hardware readings are real."

### 7. Quanti Frontier band

A full-width band with the brand gradient used as a thin top border, glass
panel, and two columns (stack on mobile).

- Left: eyebrow `QUANTI FRONTIER · OUR RESEARCH PROGRAMME`, headline **Built
  in public, stage by stage.** Copy: "Quanti AI for Mac is the front door.
  Quanti Frontier is the long-term research programme behind it: open-weight
  foundation models that compete on reasoning, coding, mathematics and
  agentic work."
- Right: a compact, honest status list styled as small steps:
  - `01 · Stage 1 — Research Foundation` — **Under way.** "Rune 1 and Rune 2
    open weights, a 400k-record deep-coding dataset, a repeatable single-node
    pipeline, small-scale A100-80GB experiments."
  - `02–05 · Later stages` — **Planned.** "Architecture and training
    research, tool-use and agentic research, advanced model development,
    frontier-scale training and open release."
  - A small pill: `256+ GPU cluster: long-term objective, not available`.
- Six priority tags as chips: "Foundation models · Advanced reasoning ·
  Agentic intelligence · Software engineering · Efficient intelligence · Open
  research".
- Button: **Explore Quanti Frontier** → `frontier.html`.
- Accuracy rule: nothing in this band may imply the later stages or the GPU
  cluster exist today. Keep the words "under way", "planned" and "objective".

### 8. Install and requirements

Eyebrow `DOWNLOAD`, headline **Free. Open source. Yours.**
Two-column layout: steps on the left, a requirements card on the right.

- Steps (numbered, with a vertical gradient line):
  1. "Download the latest release from GitHub." Button: **Download
     QuantiAI-1.0.0.zip** → latest download URL.
  2. "Unzip it and move QuantiAI.app to Applications."
  3. "First launch only: right-click the app in Finder and choose Open. The
     build is ad-hoc signed, not notarised."
- Or a terminal block with a copy button (monospace, glass panel, shows the
  command below, copies to clipboard, button text changes to "Copied" for two
  seconds, with an `aria-live="polite"` status):
  `curl -fsSL https://raw.githubusercontent.com/Quantico-code/local-studio/main/scripts/install-release.sh | bash`
  Caption: "Installs to ~/Applications and clears the macOS quarantine flag."
- Right card, title **System requirements**:
  - macOS 12 Monterey or later
  - Intel or Apple Silicon (universal build)
  - MLX needs Apple Silicon; Ollama and llama.cpp run on both
  - Free disk space equal to the model, plus 64 MB
  - Optional: Ollama, llama.cpp (`llama-server`) or `mlx-lm` for the engine
    you pick
  - Links: **GitHub repository**, **All releases**, **Hugging Face models**.

### 9. FAQ

Use native `<details>`/`<summary>` elements styled as glass rows (the first
one open, no JavaScript required). Questions:

1. **Is Quanti AI really free?** Yes. The app is open source and the Quanti AI
   weights are free on Hugging Face (Rune 1, Rune 2 and Paragraph-Ace are
   Apache-2.0; Xenon-1 is gated and non-commercial).
2. **Does the app include models?** No. The shop downloads them straight from
   huggingface.co. Ollama tags use Ollama's own store.
3. **Which engine should I pick?** MLX on Apple Silicon for speed, Ollama for
   the simplest one-click tags, llama.cpp for GGUF quants on any Mac
   (including Intel).
4. **Can my Mac run Rune 2?** Rune 2's MLX snapshot is about 104 GB (about
   112 GB in the full repository) and Rune 1's about 64 GB. You need that much
   free disk space, plus enough memory to load the model. Before a file
   download the shop shows the numbers and refuses anything that will not fit.
   Ollama pulls are managed by Ollama.
5. **Why does macOS warn me on first launch?** The build is ad-hoc signed and
   not notarised yet. Right-click → Open once, or use the install script.
6. **Does it send my data anywhere?** Chat requests go only to the engine you
   choose on your own Mac, unless you pick a cloud harness. No account, no
   analytics, no telemetry. An optional Hugging Face token is stored in the
   macOS Keychain.
7. **What is the difference between Quanti AI the company and Quanti AI the
   app?** Quanti AI builds the models, the Frontier research programme and
   this studio. The app is how you run the models locally.

### 10. Final call to action

A wide glass panel with the gradient glow, the Quanti spiral logo or wordmark,
headline **Fast. Smart. Offline.**, one line: "Download Quanti AI for Mac and
run Rune 2, Rune 1 or any Hugging Face model on your own machine." Buttons:
**Download for macOS** (primary → latest release), **Product Hunt** (secondary
→ Product Hunt URL), **GitHub** (outline → repository).

## Deliverable 2 — edits to existing pages

Keep these small and surgical.

1. **Navigation on every page** (identical markup and order everywhere):
   add **Desktop** to the header nav right after **Models** and before
   **Frontier**. On `desktop.html` mark it as the current page
   (`aria-current="page"`, active underline). If the mobile menu is a separate
   list, add it there too.
2. **Footer on every page:** add a "Desktop app" column/link group with:
   Quanti AI for Mac (`desktop.html`), Download
   (`.../local-studio/releases/latest`), GitHub
   (`https://github.com/Quantico-code/local-studio`), Product Hunt (Product
   Hunt URL). Keep the existing footer layout; slot the new links in beside
   the existing groups.
3. **`index.html`**
   - Hero: add a second, outline button **Get the Mac app** →
     `desktop.html` beside the existing primary button.
   - Add one card to the products grid (or the closest existing cards
     section): "Quanti AI for Mac — local model studio. Get, Use, Chat on MLX,
     Ollama or llama.cpp." Badge `Desktop app`, link `desktop.html`.
   - If there is a logo/wordmark marquee, add "Quanti AI for Mac" or keep it
     as is; do not change its speed.
   - In the launch/countdown area for 20 December, mention that the desktop
     app launches alongside Rune 2, linking to `desktop.html`.
4. **`models.html`**
   - On each Quanti AI model card (Rune 2, Rune 1, Rune 1 16-bit, Paragraph
     models, Xenon-1 tiers), add a small secondary link/button **Run it in
     Quanti AI** → `desktop.html#models` (add `id="models"` to the Rune
     section on `desktop.html`).
   - Under the models intro, add one line: "Every model here can be
     downloaded and run from the Quanti AI desktop app."
5. **`frontier.html`** — in the section that lists published systems or
   tools, add a row/card: "Quanti AI for Mac — the local studio for Rune and
   the wider open-weight ecosystem", link `desktop.html`. Do not change the
   stage labels or any research copy.
6. **`products.html`** (if it lists products) — add a Quanti AI for Mac card
   with the gradient badge `New · macOS`, one line, and a link to
   `desktop.html`.
7. **`about.html`** — in the projects/ventures list add Quanti AI for Mac with
   a link to `desktop.html`, matching the existing row format.
8. **Head metadata** on `desktop.html`:
   - `<title>Quanti AI for Mac — Local model studio for Rune, MLX, Ollama and llama.cpp</title>`
   - Meta description: "Quanti AI is a free local model studio for macOS.
     Browse a model shop for Rune 2, Rune 1 and any Hugging Face model, press
     Get, then chat on MLX, Ollama or llama.cpp. Fast. Smart. Offline."
   - Open Graph + Twitter card tags matching the existing pages, with
     `og:image` pointing to a new `assets/desktop/og-desktop.png` (1200×630;
     use the hero screenshot on the navy background with the wordmark and
     "Fast. Smart. Offline." — create it from the supplied gallery images,
     no new illustration style).
   - JSON-LD `SoftwareApplication`: name "Quanti AI", operatingSystem "macOS
     12+", applicationCategory "DeveloperApplication", offers price "0",
     license Apache-2.0 or the repository licence, downloadUrl to the latest
     release, sameAs GitHub and Product Hunt.
9. **All pages:** bump `assets/site.css?v=7` to `v=8` (and any versioned
   script/style query) so the new nav/footer styles are not cached.

## Visual direction (make it look amazing, not busy)

- Lead with navy `#050a26` and let the mint → cyan → blue gradient do the
  talking: thin 1px gradient borders on key cards, gradient numbers, gradient
  icon strokes, one strong glow behind the hero window. Never fill large
  areas with saturated gradient; keep text on navy or on an 8–12% tinted
  glass surface.
- Type: reuse the site's display font for headlines with tight tracking
  (-0.02em to -0.04em) and a fluid `clamp()` scale: hero H1 around
  `clamp(2.6rem, 6vw, 5rem)`, section H2 around `clamp(2rem, 4vw, 3.25rem)`,
  lede `clamp(1.05rem, 1.6vw, 1.3rem)`, body max-width 62ch.
- Spacing: generous section padding (`clamp(5rem, 10vw, 9rem)` vertical),
  content max-width 1180px, 24–32px gutters. Use CSS grid, not absolute
  positioning, for layout.
- Screenshots: always inside the CSS window frame, with a soft shadow
  (`0 40px 120px rgba(5, 10, 38, 0.65)`), a 1px `rgba(255,255,255,0.12)`
  border and rounded 18px corners. Hover lifts the frame by 4px over 300ms.
  Never stretch, crop or rotate them.
- Micro-interactions: reveal-on-scroll with IntersectionObserver (start
  `opacity: 0; translateY(18px)`, add a class when 12% visible, threshold
  0.12, unobserve after), 200–350ms ease-out. Card hover raises border
  brightness and shows the glow. Buttons brighten on hover and show a focus
  ring (`outline: 2px solid #1FE8C6; outline-offset: 3px`) for keyboard users.
  Everything motion-related must sit inside
  `@media (prefers-reduced-motion: no-preference)` or be disabled under
  `prefers-reduced-motion: reduce`.
- Responsive: design mobile-first; test 360px, 768px, 1024px, 1440px and
  1920px. No horizontal scroll at any width. Bento grid and two-column
  sections collapse to one column below 760px; comparison cards stack below
  900px. The hero window stays fully visible on mobile with no clipping.
- Accessibility: one `<h1>`, logical heading order (no skipped levels),
  landmarks (`header`, `main`, `footer`, `nav`), descriptive alt text on every
  screenshot (see asset list), 4.5:1 contrast for body text and 3:1 for large
  text and UI borders, visible `:focus-visible` states, 44px minimum touch
  targets, the countdown marked `aria-live="off"`, the copy button status
  marked `aria-live="polite"`. Never use colour alone to show state.

## Assets

Place the supplied gallery files in `assets/desktop/` with these names and
alt text (all are 1320 × 805 PNGs, about 1.64:1, captured from the shipped
app; generate a
1600px-wide WebP or compressed PNG for the site, keeping a PNG/JPEG fallback
if you prefer `<picture>`):

| File | Used in | Alt text |
| --- | --- | --- |
| `01-shop.png` | Hero window | "The Quanti AI Model Shop on macOS: Rune 2 and Rune 1 hero cards, engine status and model shelves." |
| `02-rune-2.png` | Optional model block | "The Rune 2 product page in Quanti AI showing the 104.26 GB MLX snapshot read live from Hugging Face and a note that this disk is too small." |
| `05-search-hugging-face.png` | Model Shop block | "Searching all of Hugging Face in the Quanti AI Model Shop: SmolLM2 results with Get and Files buttons." |
| `04-installed-chat.png` | Chat tile (optional) | "Quanti AI Chat with the model menu ready and live hardware readings in the Inspector." |
| `06-help-tour.png` | Help tile (optional) | "The Quanti AI Help page with the topic list and the Start here walkthrough." |

`launch/gallery/` in the app repository holds the source screenshots; copy the
ones you use into `assets/desktop/`. Set `width` and `height` attributes on
every image, `loading="lazy"` and `decoding="async"` on all images below the
hero, and `fetchpriority="high"` on the hero screenshot. Aim for under 350 KB
per gallery image; use PNG for UI text so it stays sharp.

## Copy rules

- Short, confident sentences. British spelling (colour, organise, licence as a
  noun, "notarised"). Use "Quanti AI" for the app, never "Quanti" alone in
  body text.
- Use the exact button labels above: "Download for macOS", "Download
  QuantiAI-1.0.0.zip", "See us on Product Hunt", "Star on GitHub", "Explore
  Quanti Frontier", "Run it in Quanti AI".
- Never claim: Rune 2 benchmarks or "beats GPT/Claude", a Windows or Linux
  build, a mobile app, bundled weights, notarisation, real image/video
  generation, or that Quanti Frontier stages 2–5 or the GPU cluster exist.
  Never promise a specific Rune 2 speed or memory number.
- Keep links opening in the same tab for internal pages, and add
  `target="_blank" rel="noopener"` for GitHub, Hugging Face and Product Hunt
  links.

## Quality checks before you finish

1. Open every page you touched. The existing pages must look identical except
   for the new nav item, footer links and the small content additions.
2. `desktop.html` at 360, 768, 1024, 1440 and 1920 px: no overflow, no
   clipping of the hero window, readable type, sane ordering.
3. Keyboard pass: Tab through the whole page. Focus is always visible. The
   FAQ opens with Enter/Space. The copy button works and announces "Copied".
4. Turn on "Reduce motion" in macOS System Settings → Accessibility → Display.
   The page must be calm: no floating, no countdown animation, no reveal
   transitions hiding content.
5. Check every link in the page against the list at the top of this prompt.
   Every GitHub link must resolve to the repository or its releases page.
6. Validate HTML (no unclosed tags, no duplicate IDs) and run a Lighthouse
   check on `desktop.html`: Performance ≥ 90, Accessibility ≥ 95, Best
   Practices ≥ 95, SEO ≥ 95 on a production-like local server.
7. Confirm the countdown target is `2026-12-20T08:01:00Z` and that after that
   timestamp the strip reads "Live on Product Hunt now" with the Product Hunt
   link.
8. Search the diff for the banned claims list. Remove any match.

Suggested commit message: `Add Quanti AI for Mac page and link downloads from
GitHub Releases and Product Hunt`.

---
