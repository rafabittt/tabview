#!/usr/bin/env python3
"""Builds the TabView website into docs/ (served by GitHub Pages from main /docs).

    python3 tools/site/build.py

Writes docs/index.html (English) and docs/pt/index.html (Brazilian Portuguese),
plus sitemap.xml and robots.txt. Styles live in docs/assets/site.css and the small
script that reads the latest release from the GitHub API in docs/assets/site.js.
The version comes from project.yml; the DMG size from dist/<version>/TabView.dmg
when it exists. No dependencies.
"""
import hashlib
import html
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs")
SITE = "https://rafabittt.github.io/tabview/"
REPO = "https://github.com/rafabittt/tabview"
DEV = "https://github.com/rafabittt"
DOWNLOAD = REPO + "/releases/latest/download/TabView.dmg"
LASTMOD = "2026-12-16"  # update when the page text changes
ALTS = (f'<xhtml:link rel="alternate" hreflang="en" href="{SITE}"/>'
        f'<xhtml:link rel="alternate" hreflang="pt-BR" href="{SITE}pt/"/>'
        f'<xhtml:link rel="alternate" hreflang="x-default" href="{SITE}"/>')

project = open(os.path.join(ROOT, "project.yml")).read()
VERSION = re.search(r'MARKETING_VERSION:\s*"([^"]+)"', project).group(1)
_dmg = os.path.join(ROOT, "dist", VERSION, "TabView.dmg")
SIZE_MB = os.path.getsize(_dmg) / 1e6 if os.path.exists(_dmg) else 2.6  # fallback: TabView.dmg of the latest release


def size_text(lang):
    if SIZE_MB is None:
        return ""
    n = f"{SIZE_MB:.1f}"
    return (n.replace(".", ",") if lang == "pt-BR" else n) + " MB"


EN = dict(
    lang="en", path="", other="pt/", other_label="Português", other_hreflang="pt-BR", og_locale="en_US",
    title="TabView: free Dock window previews for Mac",
    desc="Free, open-source Mac app: hover an app in the Dock to see a preview of each of its windows, then click one to jump to it. For macOS 14 or later.",
    shot="assets/preview-en.png",
    shot_alt="TabView's panel above the Dock, showing four windows of a notes app, one of them minimized",
    eyebrow="Free and open source · macOS 14 or later",
    h1="See every window <em>before</em> you click.",
    lead="Point at an app in the Dock and TabView shows a small picture of each of its windows. Click one and that exact window comes to the front.",
    cta="Download for Mac", cta2="View on GitHub",
    meta="Version <span data-version>{v}</span>{size} · Apple silicon and Intel · Signed and notarized",
    what_h="What it does",
    what=[("Hover to see", "Rest the pointer on a Dock icon and a panel with that app's windows appears above it."),
          ("Click to switch", "Click a picture and that window comes to the front. Minimized windows are restored."),
          ("Tidy up from the panel", "Hover a picture to minimize or close the window. Middle-click closes it too."),
          ("Keyboard friendly", "Arrow keys move the highlight, Return opens, Esc closes. The app you were typing in keeps the focus."),
          ("Your choice of apps", "Set the hover delay and the thumbnail size, and list apps that should never get a preview."),
          ("Quiet", "TabView lives in the menu bar, has no Dock icon of its own and uses no network except a daily update check you can turn off.")],
    perm_h="Permissions, and why",
    perm=[("Accessibility (required)", "To notice which Dock icon you are pointing at, list that app's windows and raise, minimize or close the window you pick. It also lets the arrow keys work while the panel is open."),
          ("Screen Recording (optional)", "Only to take small pictures of windows for the panel. The pictures stay in memory and are never saved or sent anywhere. Without it you get a list of window titles instead.")],
    perm_note="TabView asks the first time it opens. You can change both later in System Settings › Privacy & Security.",
    install_h="Install",
    install=["Download TabView.dmg and open it.", "Drag TabView to the Applications folder.", "Open TabView and allow the permissions it asks for."],
    install_note="TabView is signed with a Developer ID and notarized, so macOS opens it normally.",
    faq_h="Questions",
    faq=[("How do I see window previews in the Mac Dock?", "Install TabView and allow the Accessibility permission. Then rest the pointer on an app's icon in the Dock: a panel with a preview of each of its windows appears, and a click brings that window to the front."),
         ("Is it really free?", "Yes. No trial, no subscription, no account. The code is on GitHub under the MIT License."),
         ("Does it send anything anywhere?", "No. TabView collects nothing. It only goes online once a day to check for a new version, and you can turn that off in Settings."),
         ("Does it show windows on other desktops (Spaces) and in full screen?", "Yes. They appear marked Other Desktop, with their picture, and a click takes you to that desktop. Minimized windows show their picture too."),
         ("Does it work with the Dock on the left or right, or on another display?", "Yes. The panel opens next to the Dock wherever it is, on whichever display shows it."),
         ("How do updates work?", "TabView checks for updates once a day and tells you in its menu-bar menu when there is a new version. You can also choose Check for Updates… at any time. Updates are the same signed and notarized releases published on GitHub."),
         ("Which Macs does it run on?", "macOS 14 Sonoma or later, on Apple silicon and Intel Macs."),
         ("How do I remove it?", "Choose Quit TabView from its menu-bar icon, then move TabView from Applications to the Trash.")],
    open_h="Free and open source (MIT)",
    open_p="Read the code, report a problem or suggest an idea on GitHub. If TabView helps you, a star on GitHub helps more people find it.",
    open_cta="Star on GitHub",
    made='Made by <a href="' + DEV + '">Rafael Bittencourt</a>',
    links=[("GitHub", REPO), ("Releases", REPO + "/releases"), ("Issues", REPO + "/issues"), ("License", REPO + "/blob/main/LICENSE")],
    skip="Skip to content",
)

PT = dict(
    lang="pt-BR", path="pt/", other="", other_label="English", other_hreflang="en", og_locale="pt_BR",
    title="TabView: prévias de janelas no Dock do Mac, grátis",
    desc="App grátis e open source para Mac: passe o mouse sobre um app no Dock, veja uma prévia de cada janela dele e clique para ir direto a ela. macOS 14 ou superior.",
    shot="assets/preview-pt-BR.png",
    shot_alt="Painel do TabView acima do Dock, mostrando quatro janelas de um app de notas, uma delas minimizada",
    eyebrow="Grátis e open source · macOS 14 ou superior",
    h1="Veja todas as janelas <em>antes</em> de clicar.",
    lead="Aponte para um app no Dock e o TabView mostra uma pequena imagem de cada janela dele. Clique em uma e exatamente essa janela vem para a frente.",
    cta="Baixar para Mac", cta2="Ver no GitHub",
    meta="Versão <span data-version>{v}</span>{size} · Apple silicon e Intel · Assinado e notarizado",
    what_h="O que ele faz",
    what=[("Passe o mouse e veja", "Deixe o ponteiro sobre um ícone do Dock e um painel com as janelas desse app aparece logo acima."),
          ("Clique e troque", "Clique numa imagem e essa janela vem para a frente. Janelas minimizadas voltam ao normal."),
          ("Arrume pelo painel", "Passe o mouse numa imagem para minimizar ou fechar a janela. O clique do meio também fecha."),
          ("Bom de teclado", "As setas mudam a seleção, Return abre e Esc fecha. O app em que você estava digitando continua com o foco."),
          ("Do seu jeito", "Ajuste a espera e o tamanho das miniaturas, e escolha apps que nunca devem ter prévia."),
          ("Discreto", "O TabView fica na barra de menus, não tem ícone próprio no Dock e só usa a internet para procurar atualizações uma vez por dia, o que você pode desligar.")],
    perm_h="Permissões, e por quê",
    perm=[("Acessibilidade (obrigatória)", "Para perceber em qual ícone do Dock o mouse está, listar as janelas desse app e trazer para a frente, minimizar ou fechar a janela que você escolher. Também faz as setas funcionarem com o painel aberto."),
          ("Gravação de Tela (opcional)", "Só para tirar pequenas imagens das janelas para o painel. As imagens ficam na memória e nunca são salvas nem enviadas para lugar nenhum. Sem ela, você vê uma lista com os títulos das janelas.")],
    perm_note="O TabView pede as permissões na primeira vez que abre. Você pode mudar as duas depois em Ajustes do Sistema › Privacidade e Segurança.",
    install_h="Instalar",
    install=["Baixe o TabView.dmg e abra.", "Arraste o TabView para a pasta Aplicativos.", "Abra o TabView e dê as permissões que ele pede."],
    install_note="O TabView é assinado com Developer ID e notarizado, então o macOS abre normalmente.",
    faq_h="Perguntas",
    faq=[("Como vejo prévias das janelas no Dock do Mac?", "Instale o TabView e dê a permissão de Acessibilidade. Depois deixe o ponteiro sobre o ícone de um app no Dock: aparece um painel com uma prévia de cada janela dele, e um clique traz essa janela para a frente."),
         ("É grátis mesmo?", "Sim. Sem período de teste, sem assinatura, sem conta. O código está no GitHub com licença MIT."),
         ("Ele envia alguma coisa para algum lugar?", "Não. O TabView não coleta nada. Ele só usa a internet uma vez por dia para ver se há versão nova, e você pode desligar isso nos Ajustes."),
         ("Mostra janelas de outras mesas (Spaces) e em tela cheia?", "Sim. Elas aparecem com a marca Outra mesa e com a imagem, e um clique leva você até essa mesa. Janelas minimizadas também mostram a imagem."),
         ("Funciona com o Dock à esquerda, à direita ou em outra tela?", "Sim. O painel abre ao lado do Dock, onde ele estiver, na tela em que ele aparece."),
         ("Como funcionam as atualizações?", "O TabView procura atualizações uma vez por dia e avisa no menu da barra de menus quando há versão nova. Você também pode escolher Procurar Atualizações… quando quiser. As atualizações são as mesmas versões assinadas e notarizadas publicadas no GitHub."),
         ("Em quais Macs funciona?", "macOS 14 Sonoma ou superior, em Macs com Apple silicon e Intel."),
         ("Como eu removo?", "Escolha Encerrar o TabView no ícone da barra de menus e mova o TabView de Aplicativos para o Lixo.")],
    open_h="Grátis e open source (MIT)",
    open_p="Leia o código, relate um problema ou sugira uma ideia no GitHub. Se o TabView ajuda você, uma star no GitHub ajuda mais gente a encontrá-lo.",
    open_cta="Dar star no GitHub",
    made='Feito por <a href="' + DEV + '">Rafael Bittencourt</a>',
    links=[("GitHub", REPO), ("Versões", REPO + "/releases"), ("Issues", REPO + "/issues"), ("Licença", REPO + "/blob/main/LICENSE")],
    skip="Pular para o conteúdo",
)

e = html.escape


def asset_v(name):
    with open(os.path.join(OUT, "assets", name), "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()[:10]


def page(t):
    R = "../" if t["path"] else ""
    canonical = SITE + t["path"]
    size = size_text(t["lang"])
    meta = t["meta"].format(v=e(VERSION), size=f' · <span data-size>{size}</span>' if size else ' <span data-size hidden></span>')
    app = {
        "@type": "SoftwareApplication", "name": "TabView",
        "softwareVersion": VERSION, "operatingSystem": "macOS 14 or later", "applicationCategory": "UtilitiesApplication",
        "isAccessibleForFree": True, "license": "https://opensource.org/licenses/MIT",
        "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"},
        "description": t["desc"], "url": canonical, "downloadUrl": DOWNLOAD, "inLanguage": t["lang"],
        "image": SITE + "assets/icon-512.png", "screenshot": SITE + t["shot"], "codeRepository": REPO,
        "author": {"@type": "Person", "name": "Rafael Bittencourt", "alternateName": "rafabittt", "url": DEV},
    }
    faq_ld = {"@type": "FAQPage", "inLanguage": t["lang"], "mainEntity": [
        {"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a in t["faq"]]}
    ld = json.dumps({"@context": "https://schema.org", "@graph": [app, faq_ld]}, ensure_ascii=False)
    what = "\n".join(f'      <li><h3>{e(h)}</h3><p>{e(p)}</p></li>' for h, p in t["what"])
    perm = "\n".join(f'      <div class="perm"><h3>{e(h)}</h3><p>{e(p)}</p></div>' for h, p in t["perm"])
    install = "\n".join(f"      <li>{e(s)}</li>" for s in t["install"])
    faq = "\n".join(f'      <details><summary>{e(q)}</summary><p>{e(a)}</p></details>' for q, a in t["faq"])
    links = " · ".join(f'<a href="{u}">{e(n)}</a>' for n, u in t["links"])
    return f"""<!doctype html>
<html lang="{t['lang']}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{e(t['title'])}</title>
<meta name="description" content="{e(t['desc'])}">
<link rel="canonical" href="{canonical}">
<link rel="alternate" hreflang="en" href="{SITE}">
<link rel="alternate" hreflang="pt-BR" href="{SITE}pt/">
<link rel="alternate" hreflang="x-default" href="{SITE}">
<meta property="og:type" content="website">
<meta property="og:site_name" content="TabView">
<meta property="og:title" content="{e(t['title'])}">
<meta property="og:description" content="{e(t['desc'])}">
<meta property="og:url" content="{canonical}">
<meta property="og:image" content="{SITE}{t['shot']}">
<meta property="og:image:alt" content="{e(t['shot_alt'])}">
<meta property="og:locale" content="{t['og_locale']}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="{e(t['title'])}">
<meta name="twitter:description" content="{e(t['desc'])}">
<meta name="twitter:image" content="{SITE}{t['shot']}">
<meta name="twitter:image:alt" content="{e(t['shot_alt'])}">
<link rel="icon" type="image/png" href="{R}assets/favicon.png">
<link rel="apple-touch-icon" href="{R}assets/icon-180.png">
<link rel="stylesheet" href="{R}assets/site.css?v={asset_v('site.css')}">
<script type="application/ld+json">{ld}</script>
</head>
<body>
<a class="skip" href="#main">{e(t['skip'])}</a>
<header class="top">
  <a class="brand" href="{R or './'}"><img src="{R}assets/icon-180.png" alt="" width="28" height="28"> TabView</a>
  <nav><a href="{R}{t['other']}" hreflang="{t['other_hreflang']}" lang="{t['other_hreflang']}">{e(t['other_label'])}</a> <a href="{REPO}">GitHub</a></nav>
</header>
<main id="main">
  <section class="hero">
    <img class="icon" src="{R}assets/icon-512.png" alt="" width="112" height="112">
    <p class="eyebrow">{e(t['eyebrow'])}</p>
    <h1>{t['h1']}</h1>
    <p class="lead">{e(t['lead'])}</p>
    <p class="ctas"><a class="btn primary" href="{DOWNLOAD}" data-dl>{e(t['cta'])}</a> <a class="btn" href="{REPO}">{e(t['cta2'])}</a></p>
    <p class="meta">{meta}</p>
    <figure class="shot"><img src="{R}{t['shot']}" alt="{e(t['shot_alt'])}" width="2240" height="788"></figure>
  </section>

  <section id="what">
    <h2>{e(t['what_h'])}</h2>
    <ul class="grid">
{what}
    </ul>
  </section>

  <section id="permissions">
    <h2>{e(t['perm_h'])}</h2>
    <div class="perms">
{perm}
    </div>
    <p class="note">{e(t['perm_note'])}</p>
  </section>

  <section id="install">
    <h2>{e(t['install_h'])}</h2>
    <ol class="steps">
{install}
    </ol>
    <p class="note">{e(t['install_note'])}</p>
    <p class="ctas"><a class="btn primary" href="{DOWNLOAD}" data-dl>{e(t['cta'])}</a></p>
  </section>

  <section id="faq">
    <h2>{e(t['faq_h'])}</h2>
    <div class="faq">
{faq}
    </div>
  </section>

  <section id="open-source" class="open">
    <h2>{e(t['open_h'])}</h2>
    <p>{e(t['open_p'])}</p>
    <p class="ctas"><a class="btn" href="{REPO}">★ {e(t['open_cta'])}</a></p>
  </section>
</main>
<footer>
  <p>{t['made']} · TabView · by <a href="{DEV}">rafabittt</a></p>
  <p>{links}</p>
</footer>
<script src="{R}assets/site.js?v={asset_v('site.js')}" defer></script>
</body>
</html>
"""


CSS = """:root{--bg:#fbfbfd;--fg:#1d1d1f;--muted:#5f6368;--card:#fff;--line:#e3e3e8;--accent:#0a66d8;--accent-fg:#fff}
@media (prefers-color-scheme:dark){:root{--bg:#111214;--fg:#f2f2f4;--muted:#a1a1aa;--card:#1b1c1f;--line:#2c2d31;--accent:#3b8cff;--accent-fg:#fff}}
*{box-sizing:border-box}
html{-webkit-text-size-adjust:100%}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.55 -apple-system,BlinkMacSystemFont,"SF Pro Text","Helvetica Neue",Arial,sans-serif}
a{color:var(--accent)}
.skip{position:absolute;left:-999px}.skip:focus{left:12px;top:12px;background:var(--card);padding:8px 12px;border-radius:8px;z-index:9}
.top{display:flex;justify-content:space-between;align-items:center;max-width:1080px;margin:0 auto;padding:16px 24px}
.brand{display:flex;gap:8px;align-items:center;font-weight:600;color:var(--fg);text-decoration:none}
.top nav a{margin-left:18px;color:var(--muted);text-decoration:none}.top nav a:hover{color:var(--fg)}
main{max-width:1080px;margin:0 auto;padding:0 24px}
section{padding:56px 0;border-top:1px solid var(--line)}
section.hero{border-top:0;text-align:center;padding-top:40px}
.icon{display:block;margin:0 auto 12px}
.eyebrow{color:var(--muted);font-size:15px;margin:0 0 8px}
h1{font-size:clamp(34px,6vw,56px);line-height:1.08;letter-spacing:-.02em;margin:0 auto 16px;max-width:780px}
h1 em{font-style:normal;color:var(--accent)}
.lead{font-size:20px;color:var(--muted);max-width:640px;margin:0 auto 24px}
h2{font-size:30px;letter-spacing:-.01em;margin:0 0 24px}
h3{font-size:17px;margin:0 0 6px}
.ctas{margin:0 0 12px}
.btn{display:inline-block;padding:12px 22px;border-radius:999px;border:1px solid var(--line);background:var(--card);color:var(--fg);text-decoration:none;font-weight:600;margin:4px}
.btn.primary{background:var(--accent);border-color:var(--accent);color:var(--accent-fg)}
.btn:hover{filter:brightness(1.06)}
.meta{color:var(--muted);font-size:14px}
.shot{margin:32px 0 0}.shot img{width:100%;height:auto;border-radius:18px;box-shadow:0 20px 60px rgba(0,0,0,.12)}
.grid{list-style:none;padding:0;margin:0;display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:16px}
.grid li,.perm{background:var(--card);border:1px solid var(--line);border-radius:16px;padding:20px}
.grid p,.perm p{margin:0;color:var(--muted)}
.perms{display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:16px}
.note{color:var(--muted);font-size:15px;margin-top:16px}
.steps{padding-left:22px}.steps li{margin:6px 0}
.faq details{border-bottom:1px solid var(--line);padding:14px 0}
.faq summary{cursor:pointer;font-weight:600}
.faq p{color:var(--muted);margin:10px 0 0}
.open{text-align:center}.open p{color:var(--muted);max-width:620px;margin:0 auto 16px}
footer{max-width:1080px;margin:0 auto;padding:32px 24px 48px;border-top:1px solid var(--line);color:var(--muted);font-size:14px;text-align:center}
footer p{margin:6px 0}
"""

JS = """// Reads the latest release from the GitHub API to show its version and size and link
// its DMG. Without JavaScript (or if the API is unreachable) the page keeps the version
// it was built with and the /releases/latest/download/TabView.dmg link.
(function () {
  var REPO = "rafabittt/tabview";
  var lang = document.documentElement.lang;
  fetch("https://api.github.com/repos/" + REPO + "/releases/latest", { headers: { Accept: "application/vnd.github+json" } })
    .then(function (r) { if (!r.ok) throw new Error(r.status); return r.json(); })
    .then(function (j) {
      var dmg = (j.assets || []).filter(function (a) { return /\\.dmg$/.test(a.name); })[0];
      var v = (j.tag_name || "").replace(/^v/, "");
      if (v) document.querySelectorAll("[data-version]").forEach(function (el) { el.textContent = v; });
      if (!dmg) return;
      document.querySelectorAll("[data-dl]").forEach(function (a) { a.href = dmg.browser_download_url; });
      var mb = (dmg.size / 1e6).toLocaleString(lang, { maximumFractionDigits: 1 }) + " MB";
      document.querySelectorAll("[data-size]").forEach(function (el) {
        el.textContent = mb;
        if (el.hidden) { el.hidden = false; el.textContent = " · " + mb; }
      });
    })
    .catch(function () {});
})();
"""


def main():
    os.makedirs(os.path.join(OUT, "assets"), exist_ok=True)
    os.makedirs(os.path.join(OUT, "pt"), exist_ok=True)
    open(os.path.join(OUT, "assets", "site.css"), "w").write(CSS)
    open(os.path.join(OUT, "assets", "site.js"), "w").write(JS)
    open(os.path.join(OUT, "index.html"), "w").write(page(EN))
    open(os.path.join(OUT, "pt", "index.html"), "w").write(page(PT))
    open(os.path.join(OUT, "robots.txt"), "w").write(f"User-agent: *\nAllow: /\nSitemap: {SITE}sitemap.xml\n")
    open(os.path.join(OUT, "sitemap.xml"), "w").write(
        '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
        + "".join(f'  <url><loc>{SITE}{p}</loc><lastmod>{LASTMOD}</lastmod>{ALTS}</url>\n' for p in ("", "pt/"))
        + "</urlset>\n")
    print(f"✓ docs/ built for TabView {VERSION}" + (f" ({SIZE_MB:.1f} MB)" if SIZE_MB else " (no DMG size yet)"))


if __name__ == "__main__":
    main()
