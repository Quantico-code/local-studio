import Foundation

/// The bundled start page. It is plain HTML with no scripts and no remote
/// assets, so the Browser page has something real to show before the network
/// is touched.
enum BrowserHome {
    static let html = """
    <!doctype html>
    <html lang="en">
    <head>
    <meta charset="utf-8">
    <title>Quanti AI · research</title>
    <style>
      :root { color-scheme: dark; }
      * { box-sizing: border-box; }
      body {
        margin: 0;
        min-height: 100vh;
        font: 15px/1.5 -apple-system, "SF Pro Text", Helvetica, Arial, sans-serif;
        color: #e8eef5;
        background: radial-gradient(1200px 600px at 20% -10%, #12303a 0%, #0b1118 55%, #080c11 100%);
      }
      main { max-width: 760px; margin: 0 auto; padding: 56px 28px 48px; }
      .eyebrow {
        font: 600 10px/1.4 -apple-system, sans-serif;
        letter-spacing: .18em;
        text-transform: uppercase;
        color: #6fd7c4;
      }
      h1 { font-size: 34px; line-height: 1.1; letter-spacing: -.02em; margin: 10px 0 8px; font-weight: 600; }
      p.lede { color: #9fb0c0; margin: 0 0 32px; max-width: 54ch; }
      .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(210px, 1fr)); gap: 12px; }
      a.card {
        display: block;
        padding: 16px;
        border: 1px solid rgba(255,255,255,.10);
        border-radius: 12px;
        background: rgba(255,255,255,.035);
        color: inherit;
        text-decoration: none;
        transition: border-color .15s ease, background .15s ease;
      }
      a.card:hover { border-color: rgba(111,215,196,.55); background: rgba(111,215,196,.06); }
      a.card strong { display: block; font-size: 14px; margin-bottom: 3px; }
      a.card span { color: #8fa2b3; font-size: 12px; }
      .note {
        margin-top: 30px;
        padding-top: 18px;
        border-top: 1px solid rgba(255,255,255,.08);
        color: #6f8294;
        font-size: 12px;
      }
      code { font-family: "SF Mono", Menlo, monospace; color: #b7c7d6; }
    </style>
    </head>
    <body>
    <main>
      <div class="eyebrow">Agent browser · local start page</div>
      <h1>Read the source, not the summary.</h1>
      <p class="lede">This page ships inside Quanti AI. Type an address above to load a real page;
      links below open in this view. Remote loading can be switched off in the side panel.</p>
      <div class="grid">
        <a class="card" href="https://huggingface.co/models">
          <strong>Hugging Face models</strong><span>Where the search bar takes a phrase</span>
        </a>
        <a class="card" href="https://huggingface.co/quantilimited">
          <strong>quantilimited</strong><span>Rune 2, Rune 1 and the family</span>
        </a>
        <a class="card" href="https://github.com/Quantico-code/local-studio">
          <strong>Local Studio</strong><span>The repository behind this app</span>
        </a>
        <a class="card" href="https://github.com">
          <strong>GitHub</strong><span>Read a repository before trusting it</span>
        </a>
      </div>
      <div class="note">
        Text without a dot searches the model index on Hugging Face — that is the
        web search this studio does first. Full addresses load directly. The
        address <code>quanti://home</code> always returns here. Pages load with the same
        network access as Safari; the shell does not proxy or rewrite them.
      </div>
    </main>
    </body>
    </html>
    """
}
