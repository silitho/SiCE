#!/usr/bin/env python3
"""Build the SiCE website.

usage: python3 website/build.py [--release 0.3.23 --date 2026-12-21]

Writes the site for GitHub Pages to website/site/ (English at the root, German in de/). The
documentation page comes from help.md. --release and --date name the release that the download
buttons point to; .github/workflows/pages.yml passes the latest one. Needs the Python package
"markdown".
"""
import argparse, html, re, shutil
from pathlib import Path
import markdown

HERE = Path(__file__).resolve().parent
SRC, SICE = HERE / 'src', HERE.parent
VERSION = re.search(r'project\(SiCE VERSION ([\d.]+)', (SICE / 'CMakeLists.txt').read_text()).group(1)
cli = argparse.ArgumentParser()
cli.add_argument('--release', default='0.3.23')
cli.add_argument('--date', default='2026-12-21')
args = cli.parse_args()
RELEASE = args.release.removeprefix('v')
REPO = 'https://github.com/silitho/SiCE'
REL = f'{REPO}/releases/download/v{RELEASE}/sice-'
MONTHS = ('Januar Februar März April Mai Juni Juli August September Oktober November Dezember'.split(),
          'January February March April May June July August September October November December'.split())
PAGES = {'home': ('SiCE', 'SiCE'), 'download': ('SiCE herunterladen', 'Download SiCE'),
         'news': ('SiCE: Neuigkeiten', 'SiCE news'), 'docs': ('SiCE-Dokumentation', 'SiCE documentation'),
         'about': ('Über SiCE', 'About SiCE')}
DESC = ('Klassische UCI-Schach-Engine mit rund 40 Spielstilen, menschlichen Spielstufen und einer erklärbaren Bewertung. Kostenlos und quelloffen.',
        'Classical UCI chess engine with around 40 playing styles, human-like levels and an explainable evaluation. Free and open source.')
# Sections of help.md in reading order; a section missing here goes to the end, under "More".
GROUPS = {
    'First steps': ['Starting SiCE', 'Console mode', 'Playing on Lichess (lichess-bot)'],
    'Style and strength': ['Playing strength and style', 'Personality profiles'],
    'Options and protocols': ['UCI options', 'UCI commands', 'XBoard protocol', 'Search output'],
    'Books, tablebases and memory': ['Opening book', 'Endgame tablebases (Syzygy)', 'Position learning', 'Persistent hash',
                                     'Online services (optional)', 'Large machines: large pages and NUMA'],
    'Analysis': ['Mate solver', 'Monte Carlo tree search', 'EPD test suites'],
    'For developers': ['Benchmark', 'Speed test', 'Evaluation parameters (Rodent IV names)', 'Tuner', 'Tuning the search (SPSA)',
                       'Testing a change (SPRT)'],
}
pieces = {}
exec((SRC / 'pieces.py').read_text(), pieces)


def two(de, en):
    return f'[[{de}||{en}]]'


def md(text):
    return markdown.markdown(text, extensions=['tables', 'fenced_code', 'sane_lists'])


def slug(title):
    """Heading id as GitHub makes it, so that the links inside help.md keep working."""
    return re.sub(r'[^\w\- ]', '', title.lower()).replace(' ', '-')


def day(iso):
    y, m, d = map(int, iso.split('-'))
    return two(f'{d}. {MONTHS[0][m-1]} {y}', f'{d} {MONTHS[1][m-1]} {y}')


def news():
    posts = []
    for f in sorted((SRC / 'news').glob('*.md'), reverse=True):
        head, body = f.read_text().split('\n\n', 1)
        meta = dict(line.split(': ', 1) for line in head.splitlines())
        de, en = body.split('\n---\n')
        posts.append((f.stem, meta, day(f.stem), md(de), md(en)))
    return posts


def docs():
    text = (SICE / 'help.md').read_text()
    parts = re.split(r'^## (.+)\n', re.sub(r'(?s)^# .*?(?=^## )', '', text, flags=re.M), flags=re.M)
    sections = dict(zip(parts[1::2], parts[2::2]))
    listed = [t for g in GROUPS.values() for t in g]
    groups = {g: [t for t in titles if t in sections] for g, titles in GROUPS.items()}
    if new := [t for t in sections if t not in listed]:
        groups['More'] = new
    if set(listed) != set(sections):
        print('help.md and GROUPS differ:', sorted(set(listed) ^ set(sections)))
    toc, out = '', ''
    for group, titles in groups.items():
        toc += f'<b>{group}</b>'
        for i, title in enumerate(titles):
            toc += f'<a href="#{slug(title)}">{html.escape(title)}</a>'
            out += (f'<p class="grp">{group}</p>' if i == 0 else '') + f'<h2 id="{slug(title)}">{html.escape(title)}</h2>'
            body = re.sub(r'^### (.+)$', lambda m: f'<h3 id="{slug(m[1])}">{markdown.markdown(m[1])[3:-4]}</h3>\n', sections[title], flags=re.M)
            out += md(body)
    out = out.replace('<table>', '<div class="scroll"><table>').replace('</table>', '</table></div>').replace('<pre>', '<pre tabindex="0">')
    return toc, out


def fragments():
    posts = news()
    icon = lambda k: re.sub(r'<path class="l"[^>]*>', '', pieces['pc'][k])
    cards = [('n', 'Stil', 'Style', 'Rund 40 Persönlichkeiten und ein Regler von ruhig bis aktiv.', 'Around 40 personalities and one dial from quiet to active.'),
             ('p', 'Menschliche Stufen', 'Human-like levels', 'Natürliche Bedenkzeit und auf Wunsch Fehler, in Zeitnot mehr davon.', 'Natural thinking time and, if you like, mistakes, with more of them in time trouble.'),
             ('r', 'Training', 'Training', 'Gestufte Tipps, Endspiele zum Üben und Aufgaben aus deinen eigenen Partien.', 'Hints in stages, endgames to practise and puzzles from your own games.'),
             ('b', 'Erklärbar', 'Explainable', 'Kein neuronales Netz. SiCE sagt in Worten, wer besser steht und warum.', 'No neural network. SiCE says in words who is better and why.'),
             ('q', 'Analyse', 'Analysis', 'Kommentiert Partien, beweist Matts und liest Syzygy-Tabellen bis 7 Steine.', 'Annotates games, proves mates and reads Syzygy tables up to 7 pieces.'),
             ('k', 'Frei', 'Free', 'Kostenlos unter der GPL-3, mit offenem Quellcode.', 'Free of charge under GPL-3, with open source code.')]
    shots = [('en-croissant', 'En Croissant', 'En Croissant', 1280, 800, 'SiCE bewertet die Stellung und zeigt den besten Zug als Pfeil.', 'SiCE scores the position and shows its best move as an arrow.'),
             ('fast', 'Fast', 'Fast', 1280, 778, 'Partie, Zugliste und die laufende Analyse von SiCE nebeneinander.', 'The game, the move list and SiCE’s live analysis side by side.'),
             ('banksiagui', 'BanksiaGUI', 'BanksiaGUI', 1400, 900, 'Jede Rechentiefe von SiCE als eigene Zeile, der beste Zug als Pfeil auf dem Brett.', 'Every search depth from SiCE on its own line, the best move as an arrow on the board.'),
             ('chessx', 'ChessX', 'ChessX', 1280, 790, 'Partien sammeln und mit SiCE auswerten.', 'Collect games and analyse them with SiCE.'),
             ('xboard', 'XBoard', 'XBoard', 1268, 742, 'SiCE analysiert eine Partie und zeigt Tiefe, Bewertung und Varianten.', 'SiCE analyses a game and shows depth, score and lines.'),
             ('console', 'Konsole', 'Console', 1062, 797, 'Ganz ohne Oberfläche: Tipps in Stufen und eine Erklärung in Worten.', 'No app needed: hints in stages and an explanation in words.')]
    toc, doc = docs()
    return {
        'cards': ''.join(f'<div><svg viewBox="12 6 76 84" fill="#f4a825" aria-hidden="true">{icon(k)}</svg><h3>{two(a, b)}</h3><p>{two(c, d)}</p></div>' for k, a, b, c, d in cards),
        'bars': ''.join(f'<div class="bar" title="{w}"><span>Stockfish {e}</span><span><i style="width:{p*.72:.1f}%"></i><b>{two(f"{p:.1f} %".replace(".", ","), f"{p:.1f}%")}</b></span></div>'
                        for e, p, w in [(2700, 84.5, '+79 =11 −10'), (2900, 64.5, '+51 =27 −22'), (3100, 40, '+19 =42 −39')]),
        'dl': ''.join(f'<a href="{REL}{f}.zip"><b>{n}</b><span>{c} · Version {RELEASE}</span></a>'
                      for n, c, f in [('macOS', 'Apple Silicon', 'macos-apple-silicon'), ('Windows', 'x86-64', 'windows-x86-64'), ('Linux', 'x86-64', 'linux-x86-64')]),
        'news3': ''.join(f'<li><time datetime="{s}">{t}</time><h3><a href="{{{{u:news}}}}{{{{at:{s}}}}}">{two(m["de"], m["en"])}</a></h3><p>{two(m["kurz"], m["short"])}</p></li>' for s, m, t, _, _ in posts[:3]),
        'news': ''.join(f'<article id="n{s}"><time datetime="{s}">{t}</time><h2>{two(m["de"], m["en"])}</h2>{{{{de}}}}{d}{{{{/de}}}}{{{{en}}}}{e}{{{{/en}}}}</article>' for s, m, t, d, e in posts),
        'gallery': '<div class="gal" id="gal"><div class="who tabs">' + ''.join(f'<button type="button" aria-pressed="{str(i == 0).lower()}">{two(s[1], s[2])}</button>' for i, s in enumerate(shots))
                   + '</div><div class="reel" id="reel" tabindex="0" role="region" aria-label="Screenshots">'
                   + ''.join(f'<figure><div><img src="{{{{img}}}}{f}.webp" width="{w}" height="{h}" alt="SiCE: {e}"{" loading=lazy" if i else ""}></div><figcaption>{two(c, d)}</figcaption></figure>' for i, (f, _, e, w, h, c, d) in enumerate(shots))
                   + '</div><button class="arr" id="prev" type="button" aria-label="←">‹</button><button class="arr" id="next" type="button" aria-label="→">›</button></div>',
        'toc': toc, 'docs': doc, 'ver': VERSION, 'rel': REL, 'release': RELEASE,
        'date_de': pick(day(args.date), 'de'), 'date_en': pick(day(args.date), 'en'),
        'behind': '' if VERSION == RELEASE else two(f' Einige Funktionen fehlen in {RELEASE} noch.', f' Some features are not yet in the {RELEASE} download.'),
    }


def nav(page, switch):
    logo = ('<svg viewBox="0 0 48 48" aria-hidden="true"><rect width="48" height="48" rx="5" fill="#f4a825"/><path d="M0 24h24v24H5a5 5 0 0 1-5-5zM24 0h19a5 5 0 0 1 5 5v19H24z" fill="#ffc65c"/>'
            '<text x="24" y="35" text-anchor="middle" font-size="30" font-weight="800" font-family="system-ui,sans-serif" fill="#20282d">Si</text></svg>')
    items = [('download', 'Download', 'Download'), ('news', 'Neuigkeiten', 'News'), ('docs', 'Doku', 'Docs'), ('about', 'Über', 'About')]
    links = ''.join(f'<a href="{{{{u:{k}}}}}"{" aria-current=page" if k == page else ""}>{two(a, b)}</a>' for k, a, b in items)
    return f'<nav><a class="logo" href="{{{{u:home}}}}">{logo}SiCE</a>{links}<a href="{REPO}">GitHub</a>{switch}</nav>'


def fill(name, frag, switch):
    text = (SRC / f'{name}.html').read_text().replace('{{nav}}', nav(name, switch))
    return re.sub(r'\{\{(\w+)\}\}', lambda m: frag.get(m[1], m[0]), text)


def pick(text, lang):
    """Keep one language ('de' or 'en') of a page."""
    other = 'en' if lang == 'de' else 'de'
    text = re.sub(r'(?s)\[\[(.*?)\|\|(.*?)\]\]', r'\1' if lang == 'de' else r'\2', text)
    text = re.sub(r'(?s)\{\{%s\}\}.*?\{\{/%s\}\}' % (other, other), '', text).replace('{{%s}}' % lang, '').replace('{{/%s}}' % lang, '')
    text = re.sub(r'(?s)<span lang="%s">.*?</span>' % other, '', text)
    return re.sub(r'(?s)<span lang="%s">(.*?)</span>' % lang, r'\1', text)


def site(frag):
    out = HERE / 'site'
    shutil.rmtree(out, ignore_errors=True)
    (out / 'de').mkdir(parents=True, exist_ok=True)
    for f in ('style.css', 'board.js', 'gallery.js', 'favicon.svg'):
        shutil.copy(SRC / f, out / f)
    (out / '.nojekyll').touch()
    fname = lambda p: 'index.html' if p == 'home' else p + '.html'
    shutil.copytree(SRC / 'img', out / 'img', dirs_exist_ok=True)
    for i, lang in enumerate(('de', 'en')):
        up = '../' if lang == 'de' else ''
        for page, titles in PAGES.items():
            if page == 'docs' and lang == 'de':
                continue  # help.md is English only
            target = fname('home' if page == 'docs' else page)
            switch = f'<a id="sw" lang="en" href="../{target}">English</a>' if lang == 'de' else f'<a id="sw" lang="de" href="de/{target}">Deutsch</a>'
            body = pick(fill(page, frag, switch) + (SRC / 'footer.html').read_text(), lang)
            body = re.sub(r'\{\{u:(\w+)\}\}', lambda m: (up if m[1] == 'docs' else '') + fname(m[1]), body)
            body = re.sub(r'\{\{at:(.*?)\}\}', r'#n\1', body)
            body = body.replace('{{img}}', up + 'img/')
            script = f'<script src="{up}board.js"></script><script src="{up}gallery.js"></script>' if page == 'home' else ''
            alt = '' if page == 'docs' else f'<link rel="alternate" hreflang="{"en" if lang == "de" else "de"}" href="{"../" if lang == "de" else "de/"}{target}">'
            (out / ('de' if lang == 'de' else '') / fname(page)).write_text(
                f'<!DOCTYPE html>\n<html lang="{lang}"><head><meta charset="utf-8"><title>{titles[i]}</title>\n'
                f'<meta name="viewport" content="width=device-width,initial-scale=1"><meta name="description" content="{html.escape(DESC[i])}">{alt}\n'
                f'<link rel="icon" type="image/svg+xml" href="{up}favicon.svg"><link rel="stylesheet" href="{up}style.css"></head><body>\n{body}{script}</body></html>\n')


frag = fragments()
site(frag)
print('built', VERSION)
