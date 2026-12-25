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
SITE = "https://rafabitt.com.br/tabview/"
REPO = "https://github.com/rafabittt/tabview"
DEV = "https://github.com/rafabittt"
DOWNLOAD = REPO + "/releases/latest/download/TabView.dmg"
ALL_APPS = "https://rafabitt.com.br/"
LASTMOD = "2026-12-25"  # update when the page text changes
ALTS = (f'<xhtml:link rel="alternate" hreflang="en" href="{SITE}"/>'
        f'<xhtml:link rel="alternate" hreflang="pt-BR" href="{SITE}pt/"/>'
        f'<xhtml:link rel="alternate" hreflang="x-default" href="{SITE}"/>')

project = open(os.path.join(ROOT, "project.yml")).read()
VERSION = re.search(r'MARKETING_VERSION:\s*"([^"]+)"', project).group(1)
_dmg = os.path.join(ROOT, "dist", VERSION, "TabView.dmg")
SIZE_MB = os.path.getsize(_dmg) / 1e6 if os.path.exists(_dmg) else 2.8  # fallback: TabView.dmg of the latest release


def size_text(lang):
    if SIZE_MB is None:
        return ""
    n = f"{SIZE_MB:.1f}"
    return (n.replace(".", ",") if lang == "pt-BR" else n) + " MB"


EN = dict(
    lang="en", path="", other="pt/", other_label="Português", other_hreflang="pt-BR", og_locale="en_US",
    title="Mac Dock window previews, free and open source | TabView",
    desc="Window previews for the Mac Dock: hover an app, see each of its windows and click the one you want. Free, open source, no account. macOS 14 or later.",
    shot="assets/preview-en.png",
    shot_alt="TabView's panel above the Dock, showing four windows of a notes app, one of them minimized",
    eyebrow="Free and open source · macOS 14 or later",
    h1="See every window in the Mac Dock <em>before</em> you click.",
    lead="TabView is a free Mac app that adds window previews to the Dock. Point at an app to see a small picture of each of its windows, then click one to bring it to the front.",
    cta="Download for Mac", cta2="View on GitHub",
    meta="Version <span data-version>{v}</span>{size} · Apple silicon and Intel · Signed and notarized",
    what_h="What TabView adds to the Dock",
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
    install_h="Install TabView on your Mac",
    install=["Download TabView.dmg and open it.", "Drag TabView to the Applications folder.", "Open TabView and allow the permissions it asks for."],
    install_note="TabView is signed with a Developer ID and notarized, so macOS opens it normally.",
    facts_h="TabView at a glance",
    facts=[("What it is", "A menu-bar app that shows window previews when you point at an app in the Mac Dock"),
           ("Price", "Free. No trial, subscription or account"),
           ("Version", "{version}"),
           ("Works on", "macOS 14 Sonoma or later, Apple silicon and Intel"),
           ("Languages", "English and Brazilian Portuguese"),
           ("Data collected", "None"),
           ("License", "MIT, with the source code on GitHub")],
    faq_h="Questions about window previews in the Dock",
    faq=[("How do I see window previews in the Mac Dock?", "Install TabView and allow the Accessibility permission. Then rest the pointer on an app's icon in the Dock: a panel with a preview of each of its windows appears, and a click brings that window to the front."),
         ("Can I see all windows of an app without installing anything?", "Yes. In macOS, Control-click the app in the Dock and choose Show All Windows, or press Control-Down Arrow for the app you are using. The windows spread out across the screen. TabView is for doing it from the Dock: rest the pointer on the icon and the windows appear in a small panel next to it."),
         ("Is it like the taskbar previews in Windows?", "The idea is the same: point at an app, see its windows and click the one you want. TabView does it in the Mac Dock, and you can also minimize or close a window from its preview."),
         ("Is it really free?", "Yes. No trial, no subscription, no account. The code is on GitHub under the MIT License."),
         ("Does it send anything anywhere?", "No. TabView collects nothing. It only goes online once a day to check for a new version, and you can turn that off in Settings."),
         ("Does it show windows on other desktops (Spaces) and in full screen?", "Yes. They appear marked Other Desktop, with their picture, and a click takes you to that desktop."),
         ("Does it show minimized windows?", "Yes. They come after the open windows, dimmed and with a small badge. Click one to restore it."),
         ("Does it work with the Dock on the left or right, or on another display?", "Yes. The panel opens next to the Dock wherever it is, on whichever display shows it."),
         ("How do updates work?", "TabView checks for updates once a day and tells you in its menu-bar menu when there is a new version. You can also choose Check for Updates… at any time. Updates are the same signed and notarized releases published on GitHub."),
         ("Which Macs does it run on?", "macOS 14 Sonoma or later, on Apple silicon and Intel Macs."),
         ("How do I remove it?", "Choose Quit TabView from its menu-bar icon, then move TabView from Applications to the Trash.")],
    open_h="Free and open source (MIT)",
    open_p="Read the code, report a problem or suggest an idea on GitHub. If TabView helps you, a star on GitHub helps more people find it.",
    open_cta="Star on GitHub",
    made='Made by <a href="' + DEV + '">Rafael Bittencourt</a>',
    links=[("More free apps", ALL_APPS), ("GitHub", REPO), ("Releases", REPO + "/releases"), ("Issues", REPO + "/issues"), ("License", REPO + "/blob/main/LICENSE")],
    skip="Skip to content",
)

PT = dict(
    lang="pt-BR", path="pt/", other="", other_label="English", other_hreflang="en", og_locale="pt_BR",
    title="Prévia das janelas no Dock do Mac, app grátis | TabView",
    desc="Passe o mouse sobre um app no Dock do Mac, veja a prévia de cada janela e clique na que você quer. Grátis, open source e sem conta. macOS 14 ou superior.",
    shot="assets/preview-pt-BR.png",
    shot_alt="Painel do TabView acima do Dock, mostrando quatro janelas de um app de notas, uma delas minimizada",
    eyebrow="Grátis e open source · macOS 14 ou superior",
    h1="Veja todas as janelas no Dock do Mac <em>antes</em> de clicar.",
    lead="O TabView é um app grátis para Mac que mostra a prévia das janelas no Dock. Aponte para um app, veja uma miniatura de cada janela dele e clique em uma para trazê-la para a frente.",
    cta="Baixar para Mac", cta2="Ver no GitHub",
    meta="Versão <span data-version>{v}</span>{size} · Apple silicon e Intel · Assinado e notarizado",
    what_h="O que o TabView faz no Dock",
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
    install_h="Instalar o TabView no Mac",
    install=["Baixe o TabView.dmg e abra.", "Arraste o TabView para a pasta Aplicativos.", "Abra o TabView e dê as permissões que ele pede."],
    install_note="O TabView é assinado com Developer ID e notarizado, então o macOS abre normalmente.",
    facts_h="TabView em resumo",
    facts=[("O que é", "Um app da barra de menus que mostra a prévia das janelas quando você aponta para um app no Dock do Mac"),
           ("Preço", "Grátis. Sem período de teste, assinatura ou conta"),
           ("Versão", "{version}"),
           ("Funciona em", "macOS 14 Sonoma ou superior, Apple silicon e Intel"),
           ("Idiomas", "Português do Brasil e inglês"),
           ("Dados coletados", "Nenhum"),
           ("Licença", "MIT, com o código-fonte no GitHub")],
    faq_h="Perguntas sobre a prévia de janelas no Dock",
    faq=[("Como vejo prévias das janelas no Dock do Mac?", "Instale o TabView e dê a permissão de Acessibilidade. Depois deixe o ponteiro sobre o ícone de um app no Dock: aparece um painel com uma prévia de cada janela dele, e um clique traz essa janela para a frente."),
         ("Como ver todas as janelas abertas de um app no Mac sem instalar nada?", "No próprio macOS, mantenha a tecla Control pressionada, clique no ícone do app no Dock e escolha Mostrar Todas as Janelas. Para o app que você está usando, pressione Control e a seta para baixo. As janelas se espalham pela tela. O TabView serve para fazer isso pelo Dock: deixe o ponteiro sobre o ícone e as janelas aparecem num pequeno painel ao lado dele."),
         ("É como as miniaturas da barra de tarefas do Windows?", "A ideia é a mesma: apontar para um app, ver as janelas dele e clicar na que você quer. O TabView faz isso no Dock do Mac, e você também pode minimizar ou fechar uma janela pela prévia."),
         ("É grátis mesmo?", "Sim. Sem período de teste, sem assinatura, sem conta. O código está no GitHub com licença MIT."),
         ("Ele envia alguma coisa para algum lugar?", "Não. O TabView não coleta nada. Ele só usa a internet uma vez por dia para ver se há versão nova, e você pode desligar isso nos Ajustes."),
         ("Mostra janelas de outras mesas (Spaces) e em tela cheia?", "Sim. Elas aparecem com a marca Outra mesa e com a imagem, e um clique leva você até essa mesa."),
         ("Mostra janelas minimizadas?", "Sim. Elas vêm depois das janelas abertas, esmaecidas e com uma pequena etiqueta. Clique em uma para ela voltar ao normal."),
         ("Funciona com o Dock à esquerda, à direita ou em outra tela?", "Sim. O painel abre ao lado do Dock, onde ele estiver, na tela em que ele aparece."),
         ("Como funcionam as atualizações?", "O TabView procura atualizações uma vez por dia e avisa no menu da barra de menus quando há versão nova. Você também pode escolher Procurar Atualizações… quando quiser. As atualizações são as mesmas versões assinadas e notarizadas publicadas no GitHub."),
         ("Em quais Macs funciona?", "macOS 14 Sonoma ou superior, em Macs com Apple silicon e Intel."),
         ("Como eu removo?", "Escolha Encerrar o TabView no ícone da barra de menus e mova o TabView de Aplicativos para o Lixo.")],
    open_h="Grátis e open source (MIT)",
    open_p="Leia o código, relate um problema ou sugira uma ideia no GitHub. Se o TabView ajuda você, uma star no GitHub ajuda mais gente a encontrá-lo.",
    open_cta="Dar star no GitHub",
    made='Feito por <a href="' + DEV + '">Rafael Bittencourt</a>',
    links=[("Mais apps grátis", ALL_APPS), ("GitHub", REPO), ("Versões", REPO + "/releases"), ("Issues", REPO + "/issues"), ("Licença", REPO + "/blob/main/LICENSE")],
    skip="Pular para o conteúdo",
)

e = html.escape

# Pictures on the page (design). All drawn by `TabView --render-samples` with made-up windows.
ART = {
    "en": dict(welcome_alt="TabView's welcome window, explaining the Accessibility and Screen Recording permissions, both shown as allowed"),
    "pt-BR": dict(welcome_alt="Janela de boas-vindas do TabView, explicando as permissões de Acessibilidade e Gravação de Tela, as duas marcadas como permitidas"),
}


def asset_v(name):
    with open(os.path.join(OUT, "assets", name), "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()[:10]


def page(t):
    R = "../" if t["path"] else ""
    L = t["lang"]
    art = ART[L]
    og = f"assets/og-{L}.jpg"
    canonical = SITE + t["path"]
    size = size_text(t["lang"])
    meta = t["meta"].format(v=e(VERSION), size=f' · <span data-size>{size}</span>' if size else ' <span data-size hidden></span>')
    app = {
        "@type": "SoftwareApplication", "@id": SITE + "#app", "name": "TabView", "alternateName": "TabView for Mac",
        "softwareVersion": VERSION, "operatingSystem": "macOS 14 or later", "applicationCategory": "UtilitiesApplication",
        "isAccessibleForFree": True, "license": "https://opensource.org/licenses/MIT",
        "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"},
        "description": t["desc"], "url": canonical, "downloadUrl": DOWNLOAD, "inLanguage": ["en", "pt-BR"],
        "featureList": [f"{h}: {p}" for h, p in t["what"]], "releaseNotes": REPO + "/releases",
        "image": SITE + "assets/icon-512.png", "screenshot": SITE + t["shot"], "sameAs": REPO,
        "author": {"@type": "Person", "name": "Rafael Bittencourt", "alternateName": "rafabittt", "url": DEV},
    }
    faq_ld = {"@type": "FAQPage", "inLanguage": t["lang"], "mainEntity": [
        {"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a in t["faq"]]}
    ld = json.dumps({"@context": "https://schema.org", "@graph": [app, faq_ld]}, ensure_ascii=False)
    what = "\n".join(f'      <li><h3>{e(h)}</h3><p>{e(p)}</p></li>' for h, p in t["what"])
    perm = "\n".join(f'      <div class="perm"><h3>{e(h)}</h3><p>{e(p)}</p></div>' for h, p in t["perm"])
    install = "\n".join(f"      <li>{e(s)}</li>" for s in t["install"])
    faq = "\n".join(f'      <details><summary>{e(q)}</summary><p>{e(a)}</p></details>' for q, a in t["faq"])
    version = f'<span data-version>{e(VERSION)}</span>' + (f' (<span data-size>{size}</span>)' if size else "")
    facts = "\n".join(f'      <div><dt>{e(k)}</dt><dd>{version if v == "{version}" else e(v)}</dd></div>' for k, v in t["facts"])
    links = " · ".join(f'<a href="{u}">{e(n)}</a>' for n, u in t["links"])
    return f"""<!doctype html>
<html lang="{t['lang']}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light dark">
<meta name="theme-color" content="#fbfbfd" media="(prefers-color-scheme: light)">
<meta name="theme-color" content="#0f1117" media="(prefers-color-scheme: dark)">
<title>{e(t['title'])}</title>
<meta name="description" content="{e(t['desc'])}">
<meta name="robots" content="max-image-preview:large">
<link rel="canonical" href="{canonical}">
<link rel="alternate" hreflang="en" href="{SITE}">
<link rel="alternate" hreflang="pt-BR" href="{SITE}pt/">
<link rel="alternate" hreflang="x-default" href="{SITE}">
<meta property="og:type" content="website">
<meta property="og:site_name" content="TabView">
<meta property="og:title" content="{e(t['title'])}">
<meta property="og:description" content="{e(t['desc'])}">
<meta property="og:url" content="{canonical}">
<meta property="og:image" content="{SITE}{og}">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="{e(t['shot_alt'])}">
<meta property="og:locale" content="{t['og_locale']}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="{e(t['title'])}">
<meta name="twitter:description" content="{e(t['desc'])}">
<meta name="twitter:image" content="{SITE}{og}">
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
    <img class="icon" src="{R}assets/icon-336.webp" alt="" width="112" height="112">
    <p class="eyebrow">{e(t['eyebrow'])}</p>
    <h1>{t['h1']}</h1>
    <p class="lead">{e(t['lead'])}</p>
    <p class="ctas"><a class="btn primary" href="{DOWNLOAD}" data-dl>{e(t['cta'])}</a> <a class="btn" href="{REPO}">{e(t['cta2'])}</a></p>
    <p class="meta">{meta}</p>
    <figure class="shot"><picture>
      <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="{R}assets/hero-dark-narrow.webp" width="1120" height="788">
      <source media="(max-width: 600px)" srcset="{R}assets/hero-light-narrow.webp" width="1120" height="788">
      <source media="(prefers-color-scheme: dark)" srcset="{R}assets/hero-{L}-dark.webp" width="2240" height="788">
      <img src="{R}assets/hero-{L}-light.webp" alt="{e(t['shot_alt'])}" width="2240" height="788" fetchpriority="high">
    </picture></figure>
  </section>

  <section id="what">
    <h2>{e(t['what_h'])}</h2>
    <ul class="grid features">
{what}
    </ul>
  </section>

  <section id="permissions">
    <h2>{e(t['perm_h'])}</h2>
    <div class="perm-layout">
      <div>
        <div class="perms">
{perm}
        </div>
        <p class="note">{e(t['perm_note'])}</p>
      </div>
      <figure class="welcome"><img src="{R}assets/welcome-{L}.webp" alt="{e(art['welcome_alt'])}" width="1040" height="750" loading="lazy" decoding="async"></figure>
    </div>
  </section>

  <section id="install">
    <h2>{e(t['install_h'])}</h2>
    <ol class="steps">
{install}
    </ol>
    <p class="note">{e(t['install_note'])}</p>
    <p class="ctas"><a class="btn primary" href="{DOWNLOAD}" data-dl>{e(t['cta'])}</a></p>
  </section>

  <section id="facts">
    <h2>{e(t['facts_h'])}</h2>
    <dl class="facts">
{facts}
    </dl>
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


CSS = """:root{--bg:#fbfbfd;--fg:#16182a;--muted:#585d70;--card:#fff;--line:#e2e4ee;--accent:#3346b0;--accent-2:#2f8f97;--accent-fg:#fff;--glow:rgba(98,198,201,.28);--glow-2:rgba(60,79,174,.18);--ring:#3346b0}
@media (prefers-color-scheme:dark){:root{--bg:#0f1117;--fg:#eef0f7;--muted:#a3a8bb;--card:#181b25;--line:#2a2e3c;--accent:#93a3ff;--accent-2:#6fd2d6;--accent-fg:#0c1030;--glow:rgba(98,198,201,.16);--glow-2:rgba(80,98,214,.22);--ring:#93a3ff}}
*{box-sizing:border-box}
html{-webkit-text-size-adjust:100%;scroll-behavior:smooth}
@media (prefers-reduced-motion:reduce){html{scroll-behavior:auto}}
body{margin:0;background:var(--bg);color:var(--fg);font:17px/1.55 -apple-system,BlinkMacSystemFont,"SF Pro Text","Helvetica Neue",Arial,sans-serif;-webkit-font-smoothing:antialiased}
body::before{content:"";position:absolute;inset:0 0 auto 0;height:760px;z-index:-1;pointer-events:none;background:radial-gradient(52% 60% at 28% 8%,var(--glow),transparent 70%),radial-gradient(50% 60% at 74% 14%,var(--glow-2),transparent 70%)}
a{color:var(--accent);text-underline-offset:2px}
:focus-visible{outline:3px solid var(--ring);outline-offset:3px;border-radius:6px}
.skip{position:absolute;left:-999px}.skip:focus{left:12px;top:12px;background:var(--card);padding:8px 12px;border-radius:8px;z-index:9}
.top{display:flex;justify-content:space-between;align-items:center;max-width:1080px;margin:0 auto;padding:14px 24px}
.brand{display:flex;gap:10px;align-items:center;font-weight:650;color:var(--fg);text-decoration:none;min-height:44px}
.brand img{border-radius:7px}
.top nav{display:flex;gap:4px}
.top nav a{display:inline-flex;align-items:center;min-height:44px;padding:0 12px;border-radius:999px;color:var(--muted);text-decoration:none;font-size:15px}
.top nav a:hover{color:var(--fg);background:var(--card)}
main{max-width:1080px;margin:0 auto;padding:0 24px}
section{padding:72px 0;border-top:1px solid var(--line)}
section.hero{border-top:0;text-align:center;padding:36px 0 64px}
.icon{display:block;margin:0 auto 18px;filter:drop-shadow(0 12px 24px rgba(40,60,140,.25))}
.eyebrow{display:inline-block;color:var(--muted);font-size:14px;font-weight:500;margin:0 0 14px;padding:5px 12px;border:1px solid var(--line);border-radius:999px;background:var(--card)}
h1{font-size:clamp(36px,6.2vw,62px);line-height:1.05;letter-spacing:-.03em;margin:0 auto 18px;max-width:800px;text-wrap:balance}
h1 em{font-style:normal;color:var(--accent);background:linear-gradient(100deg,var(--accent-2),var(--accent) 70%);-webkit-background-clip:text;background-clip:text;-webkit-text-fill-color:transparent}
.lead{font-size:clamp(18px,2.2vw,21px);color:var(--muted);max-width:620px;margin:0 auto 28px;text-wrap:pretty}
h2{font-size:clamp(26px,3.4vw,34px);line-height:1.15;letter-spacing:-.02em;margin:0 0 28px}
h3{font-size:17px;margin:0 0 6px;letter-spacing:-.005em}
.ctas{display:flex;flex-wrap:wrap;justify-content:center;gap:10px;margin:0 0 14px}
#install .ctas{justify-content:flex-start}
.btn{display:inline-flex;align-items:center;justify-content:center;min-height:48px;padding:0 24px;border-radius:999px;border:1px solid var(--line);background:var(--card);color:var(--fg);text-decoration:none;font-weight:600;transition:transform .15s,box-shadow .15s}
.btn.primary{background:var(--accent);border-color:var(--accent);color:var(--accent-fg);box-shadow:0 8px 22px -8px var(--accent)}
.btn:hover{transform:translateY(-1px)}
@media (prefers-reduced-motion:reduce){.btn{transition:none}.btn:hover{transform:none}}
.meta{color:var(--muted);font-size:14px;margin:0}
.shot{margin:44px 0 0}
.shot img{display:block;width:100%;height:auto;border-radius:20px;box-shadow:0 0 0 1px var(--line),0 30px 70px -20px rgba(30,40,100,.35)}
.grid{list-style:none;padding:0;margin:0;display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:16px}
.grid li,.perm{background:var(--card);border:1px solid var(--line);border-radius:18px;padding:22px}
.features{counter-reset:f}
.features li{position:relative;padding-top:58px}
.features li::before{counter-increment:f;content:counter(f,decimal-leading-zero);position:absolute;top:20px;left:22px;font:600 13px/26px ui-monospace,"SF Mono",Menlo,monospace;color:var(--accent);background:color-mix(in srgb,var(--accent) 12%,transparent);border-radius:8px;padding:0 8px}
.grid p,.perm p{margin:0;color:var(--muted)}
.perm-layout{display:grid;gap:32px;align-items:center}
@media (min-width:900px){.perm-layout{grid-template-columns:1fr 1fr;gap:44px}}
.perms{display:grid;gap:16px}
.welcome{margin:0}
.welcome img{display:block;width:100%;height:auto;border-radius:16px;box-shadow:0 0 0 1px var(--line),0 24px 50px -24px rgba(30,40,100,.35)}
.note{color:var(--muted);font-size:15px;margin:16px 0 0}
.steps{list-style:none;padding:0;margin:0 0 8px;counter-reset:s;display:grid;gap:12px;max-width:640px}
.steps li{counter-increment:s;display:flex;gap:14px;align-items:center}
.steps li::before{content:counter(s);flex:none;width:34px;height:34px;border-radius:50%;display:grid;place-items:center;font-weight:700;font-size:15px;color:var(--accent);background:color-mix(in srgb,var(--accent) 12%,transparent)}
#install .note{margin-bottom:22px}
.facts{max-width:820px;margin:0}
.facts div{display:grid;grid-template-columns:180px 1fr;gap:16px;padding:14px 2px;border-bottom:1px solid var(--line)}
.facts dt{font-weight:600}
.facts dd{margin:0;color:var(--muted)}
.faq{max-width:820px}
.faq details{border-bottom:1px solid var(--line)}
.faq summary{cursor:pointer;font-weight:600;list-style:none;display:flex;justify-content:space-between;align-items:center;gap:16px;padding:18px 2px;min-height:44px}
.faq summary::-webkit-details-marker{display:none}
.faq summary::after{content:"+";flex:none;font-size:22px;font-weight:400;line-height:1;color:var(--muted);transition:transform .2s}
.faq details[open] summary::after{transform:rotate(45deg)}
.faq p{color:var(--muted);margin:0 0 18px;padding-right:32px}
.open{text-align:center}
.open h2{margin-bottom:12px}
.open p{color:var(--muted);max-width:620px;margin:0 auto 20px}
footer{max-width:1080px;margin:0 auto;padding:32px 24px 48px;border-top:1px solid var(--line);color:var(--muted);font-size:14px;text-align:center}
footer p{margin:6px 0}
footer a{display:inline-block;padding:4px 0;color:inherit}
@media (max-width:600px){
  body{font-size:16px}
  section{padding:56px 0}
  .top{padding:10px 16px}.top nav a{padding:0 10px}
  main{padding:0 18px}
  .icon{width:88px;height:88px}
  .ctas .btn{flex:1 1 100%}
  #install .ctas .btn{flex:0 1 auto}
  .shot{margin:32px -6px 0}
  .shot img{border-radius:16px}
  .facts div{grid-template-columns:1fr;gap:2px}
  .features li{padding:52px 18px 18px}.features li::before{top:16px;left:18px}
}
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
