#!/usr/bin/env python3
"""Build the SiCE website.

usage: python3 website/build.py [--release 0.3.65 --date 2026-12-23] [--engine build-web]

Writes the site for GitHub Pages to website/site/ (English at the root, German in de/). The
documentation page comes from help.md. --release and --date name the release that the download
buttons point to; .github/workflows/pages.yml passes the latest one. Needs the Python package
"markdown". --engine is the folder that web/build.sh made. Without it nobody can play on play.html.
"""
import argparse, hashlib, html, re, shutil
from datetime import datetime
from email.utils import format_datetime
from pathlib import Path
import markdown
import profiles
from helpdoc import GROUPS_DE, german, load, slug, subheadings

HERE = Path(__file__).resolve().parent
SRC, SICE = HERE / 'src', HERE.parent
VERSION = re.search(r'project\(SiCE VERSION ([\d.]+)', (SICE / 'CMakeLists.txt').read_text()).group(1)
cli = argparse.ArgumentParser()
cli.add_argument('--release', default='0.3.65')
cli.add_argument('--date', default='2026-12-23')
cli.add_argument('--engine', type=Path)
args = cli.parse_args()
RELEASE = args.release.removeprefix('v')
REPO = 'https://github.com/silitho/SiCE'
SITE = 'https://silitho.github.io/SiCE/'
BLUESKY = 'https://bsky.app/profile/silitho-chess.bsky.social'
DISCORD = 'https://discord.gg/cTgZWJwtKd'
REL = f'{REPO}/releases/download/v{RELEASE}/sice-'
MONTHS = ('Januar Februar März April Mai Juni Juli August September Oktober November Dezember'.split(),
          'January February March April May June July August September October November December'.split())
PAGES = {'home': ('SiCE', 'SiCE'), 'play': ('Gegen SiCE spielen', 'Play against SiCE'), 'live': ('SiCE live', 'SiCE live'), 'download': ('SiCE herunterladen', 'Download SiCE'),
         'news': ('SiCE: Neuigkeiten', 'SiCE news'), 'opponents': ('Die 40 Gegner von SiCE', 'The 40 opponents of SiCE'),
         'features': ('SiCE: Funktionen', 'SiCE features'),
         'docs': ('SiCE-Dokumentation', 'SiCE documentation'),
         'contribute': ('Bei SiCE mitmachen', 'Contribute to SiCE'),
         'about': ('Über SiCE', 'About SiCE')}
DESC = ('Spiel Schach gegen Tal, Petrosian und rund 40 andere Charaktere, auf deiner Stufe. SiCE erklärt in Worten, wer besser steht und warum. Kostenlos und quelloffen.',
        'Play chess against Tal, Petrosian and around 40 other characters, at your level. SiCE explains in words who is better and why. Free and open source.')
# Icons from simple-icons.org (CC0)
SOCIAL = '<span class="social">' + ''.join(
    f'<a href="{url}" aria-label="{name}" title="{name}"><svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="{path}"/></svg></a>' for name, url, path in [
        ('GitHub', REPO, 'M12 .297c-6.63 0-12 5.373-12 12 0 5.303 3.438 9.8 8.205 11.385.6.113.82-.258.82-.577 0-.285-.01-1.04-.015-2.04-3.338.724-4.042-1.61-4.042-1.61C4.422 18.07 3.633 17.7 3.633 17.7c-1.087-.744.084-.729.084-.729 1.205.084 1.838 1.236 1.838 1.236 1.07 1.835 2.809 1.305 3.495.998.108-.776.417-1.305.76-1.605-2.665-.3-5.466-1.332-5.466-5.93 0-1.31.465-2.38 1.235-3.22-.135-.303-.54-1.523.105-3.176 0 0 1.005-.322 3.3 1.23.96-.267 1.98-.399 3-.405 1.02.006 2.04.138 3 .405 2.28-1.552 3.285-1.23 3.285-1.23.645 1.653.24 2.873.12 3.176.765.84 1.23 1.91 1.23 3.22 0 4.61-2.805 5.625-5.475 5.92.42.36.81 1.096.81 2.22 0 1.606-.015 2.896-.015 3.286 0 .315.21.69.825.57C20.565 22.092 24 17.592 24 12.297c0-6.627-5.373-12-12-12'),
        ('Bluesky', BLUESKY, 'M5.202 2.857C7.954 4.922 10.913 9.11 12 11.358c1.087-2.247 4.046-6.436 6.798-8.501C20.783 1.366 24 .213 24 3.883c0 .732-.42 6.156-.667 7.037-.856 3.061-3.978 3.842-6.755 3.37 4.854.826 6.089 3.562 3.422 6.299-5.065 5.196-7.28-1.304-7.847-2.97-.104-.305-.152-.448-.153-.327 0-.121-.05.022-.153.327-.568 1.666-2.782 8.166-7.847 2.97-2.667-2.737-1.432-5.473 3.422-6.3-2.777.473-5.899-.308-6.755-3.369C.42 10.04 0 4.615 0 3.883c0-3.67 3.217-2.517 5.202-1.026'),
        ('Discord', DISCORD, 'M20.317 4.3698a19.7913 19.7913 0 00-4.8851-1.5152.0741.0741 0 00-.0785.0371c-.211.3753-.4447.8648-.6083 1.2495-1.8447-.2762-3.68-.2762-5.4868 0-.1636-.3933-.4058-.8742-.6177-1.2495a.077.077 0 00-.0785-.037 19.7363 19.7363 0 00-4.8852 1.515.0699.0699 0 00-.0321.0277C.5334 9.0458-.319 13.5799.0992 18.0578a.0824.0824 0 00.0312.0561c2.0528 1.5076 4.0413 2.4228 5.9929 3.0294a.0777.0777 0 00.0842-.0276c.4616-.6304.8731-1.2952 1.226-1.9942a.076.076 0 00-.0416-.1057c-.6528-.2476-1.2743-.5495-1.8722-.8923a.077.077 0 01-.0076-.1277c.1258-.0943.2517-.1923.3718-.2914a.0743.0743 0 01.0776-.0105c3.9278 1.7933 8.18 1.7933 12.0614 0a.0739.0739 0 01.0785.0095c.1202.099.246.1981.3728.2924a.077.077 0 01-.0066.1276 12.2986 12.2986 0 01-1.873.8914.0766.0766 0 00-.0407.1067c.3604.698.7719 1.3628 1.225 1.9932a.076.076 0 00.0842.0286c1.961-.6067 3.9495-1.5219 6.0023-3.0294a.077.077 0 00.0313-.0552c.5004-5.177-.8382-9.6739-3.5485-13.6604a.061.061 0 00-.0312-.0286zM8.02 15.3312c-1.1825 0-2.1569-1.0857-2.1569-2.419 0-1.3332.9555-2.4189 2.157-2.4189 1.2108 0 2.1757 1.0952 2.1568 2.419 0 1.3332-.9555 2.4189-2.1569 2.4189zm7.9748 0c-1.1825 0-2.1569-1.0857-2.1569-2.419 0-1.3332.9554-2.4189 2.1569-2.4189 1.2108 0 2.1757 1.0952 2.1568 2.419 0 1.3332-.946 2.4189-2.1568 2.4189Z'),
        ('RSS', '{{feed}}', 'M3 3v3.5C11 6.5 17.5 13 17.5 21H21C21 11 13 3 3 3zM3 9.5V13c4.4 0 8 3.6 8 8h3.5C14.5 14.6 9.4 9.5 3 9.5zM5.5 16a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z')]) + '</span>'
pieces = {}
exec((SRC / 'pieces.py').read_text(), pieces)


def two(de, en):
    return f'[[{de}||{en}]]'


def md(text):
    return markdown.markdown(text, extensions=['tables', 'fenced_code', 'sane_lists'])


def day(iso):
    y, m, d = map(int, iso.split('-'))
    return two(f'{d}. {MONTHS[0][m-1]} {y}', f'{d} {MONTHS[1][m-1]} {y}')


def news():
    posts = []
    for f in sorted((SRC / 'news').glob('*.md'), key=lambda f: f.stem, reverse=True):
        head, body = f.read_text().split('\n\n', 1)
        meta = dict(line.split(': ', 1) for line in head.splitlines())
        de, en = body.split('\n---\n')
        posts.append((f.stem, meta, day(f.stem[:10]), md(de), md(en)))
    return posts


def docs(lang):
    """Contents and text of the documentation page. The German page comes from help_de.md and uses the
    anchors of help.md, so that a link works in both languages."""
    sections, groups = load()
    titles_de, anchors = german()
    de = lang == 'de'
    toc, out = '', ''
    for group, titles in groups.items():
        name = GROUPS_DE[group] if de else group
        toc += f'<b>{name}</b>'
        for i, title in enumerate(titles):
            head, text = titles_de[title] if de else (title, sections[title])
            toc += f'<a href="#{slug(title)}">{html.escape(head)}</a>'
            out += (f'<p class="grp">{name}</p>' if i == 0 else '') + f'<h2 id="{slug(title)}">{html.escape(head)}</h2>'
            ids = iter(slug(t) for t in subheadings(sections[title]))
            code = re.split(r'(?ms)(^ *```.*?^ *```[^\n]*$)', text)
            code[::2] = [re.sub(r'^### (.+)$', lambda m: f'<h3 id="{next(ids)}">{markdown.markdown(m[1])[3:-4]}</h3>\n', part, flags=re.M)
                         for part in code[::2]]
            body = ''.join(code)
            if de:
                body = re.sub(r'\]\(#([^)]+)\)', lambda m: f'](#{anchors[m[1]]})', body)
            out += md(body)
            if title == 'Personality profiles':
                head = 'Die Gegner im Steckbrief' if de else 'Opponent profiles'
                toc += f'<a href="#opponent-profiles">{head}</a>'
                # An id for every profile, so that the other pages can link to it
                out += f'<h2 id="opponent-profiles">{head}</h2>' + re.sub(
                    r'<h4>(\w+)', lambda m: f'<h4 id="profile-{m[1].lower()}">{m[1]}', md(profiles.text(lang)))
    out = out.replace('<table>', '<div class="scroll"><table>').replace('</table>', '</table></div>').replace('<pre>', '<pre tabindex="0">')
    return toc, row_anchors(out)


def row_anchors(page):
    """An id for every table row that starts with a command or option, so that the features page can
    link to the row itself and not only to the long section around it."""
    seen = set()

    def anchor(m):
        i = 'cmd-' + slug(html.unescape(m[2]))
        if i in seen:
            return m[0]
        seen.add(i)
        return f'<tr id="{i}">{m[1]}<code>{m[2]}</code>'

    page = page.replace('\\|', '|')  # a pipe in a table cell is escaped in the Markdown source
    return re.sub(r'<tr>(\s*<td[^>]*>)<code>(.*?)</code>', anchor, page)


def opponents(lang):
    """The article about the opponents: the profiles of the documentation, with links back to it."""
    de = lang == 'de'
    intro = ('<p>Die Beschreibung der Profile steht auch in der Doku unter <a href="{{u:docs}}#opponent-profiles">Die Gegner im Steckbrief</a>. '
             'Wie du Stil und Stärke einstellst, steht unter <a href="{{u:docs}}#personality-profiles">Persönlichkeitsprofile</a>.</p>' if de else
             '<p>The profiles are also described in the docs under <a href="{{u:docs}}#opponent-profiles">Opponent profiles</a>. '
             'How to set style and strength is explained under <a href="{{u:docs}}#personality-profiles">Personality profiles</a>.</p>')
    body = md(re.sub(r'^#(##+ )', r'\1', profiles.text(lang), flags=re.M))
    ids = [f'group{i}' for i in range(1, len(profiles.GROUPS) + 1)]
    heads = re.findall(r'<h2>(.*?)</h2>', body)
    jump = '<p>' + ' · '.join(f'<a href="#{i}">{h}</a>' for i, h in zip(ids, heads)) + '</p>'
    it = iter(ids)
    return intro + jump + re.sub('<h2>', lambda m: f'<h2 id="{next(it)}">', body)


def fragments():
    posts = news()
    icon = lambda k: re.sub(r'<path class="l"[^>]*>', '', pieces['pc'][k])
    cards = [('n', 'Stil', 'Style', 'Rund <a href="{{u:docs}}#opponent-profiles">40 Persönlichkeiten</a> und ein Regler von ruhig bis aktiv.', 'Around <a href="{{u:docs}}#opponent-profiles">40 personalities</a> and one dial from quiet to active.'),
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
    (toc_de, doc_de), (toc, doc) = docs('de'), docs('en')
    number = lambda v: tuple(map(int, v.split('.')))
    # From 0.3.77 on the macOS package is universal and there is one for Linux on ARM.
    arm = number(RELEASE) >= (0, 3, 77)
    packages = [('macOS', 'Apple Silicon & Intel', 'macos-universal') if arm else ('macOS', 'Apple Silicon', 'macos-apple-silicon'),
                ('Windows', 'x86-64', 'windows-x86-64'), ('Linux', 'x86-64', 'linux-x86-64')] + ([('Linux', 'ARM64', 'linux-arm64')] if arm else [])
    return {
        'cards': ''.join(f'<div><svg viewBox="12 6 76 84" fill="#f4a825" aria-hidden="true">{icon(k)}</svg><h3>{two(a, b)}</h3><p>{two(c, d)}</p></div>' for k, a, b, c, d in cards),
        'dl': ''.join(f'<a href="{REL}{f}.zip"><b>{n}</b><span>{c} · Version {RELEASE}</span></a>'
                      for n, c, f in packages),
        'news3': ''.join(f'<li><time datetime="{s[:10]}">{t}</time><h3><a href="{{{{u:news}}}}{{{{at:{s}}}}}">{two(m["de"], m["en"])}</a></h3><p>{two(m["kurz"], m["short"])}</p></li>' for s, m, t, _, _ in posts[:3]),
        'news': ''.join(f'<article id="n{s}"><time datetime="{s[:10]}">{t}</time><h2>{two(m["de"], m["en"])}</h2>{{{{de}}}}{d}{{{{/de}}}}{{{{en}}}}{e}{{{{/en}}}}</article>' for s, m, t, d, e in posts),
        'gallery': '<div class="gal" id="gal"><div class="who tabs">' + ''.join(f'<button type="button" aria-pressed="{str(i == 0).lower()}">{two(s[1], s[2])}</button>' for i, s in enumerate(shots))
                   + '</div><div class="reel" id="reel" tabindex="0" role="region" aria-label="Screenshots">'
                   + ''.join(f'<figure><div><img src="{{{{img}}}}{f}.webp" width="{w}" height="{h}" alt="SiCE: {e}"{" loading=lazy" if i else ""}></div><figcaption>{two(c, d)}</figcaption></figure>' for i, (f, _, e, w, h, c, d) in enumerate(shots))
                   + '</div><button class="arr" id="prev" type="button" aria-label="←">‹</button><button class="arr" id="next" type="button" aria-label="→">›</button></div>',
        'symbols': ''.join(f'<symbol id="{k}" viewBox="0 0 100 100">{v}</symbol>' for k, v in pieces['pc'].items()),
        'levels': ''.join(f'<option value="{e}"{" selected" if e == 1600 else ""}>Elo {e}</option>' for e in range(2600, 799, -200)),
        'mac_req': two('Mac mit Apple Silicon oder Intel-Prozessor, ab macOS 13.', 'a Mac with Apple Silicon or an Intel processor and macOS 13 or newer.') if arm else
                   two('Mac mit Apple Silicon, ab macOS 13. Für Intel-Macs lässt sich SiCE <a href="#build">selbst bauen</a>.', 'a Mac with Apple Silicon and macOS 13 or newer. For Intel Macs you can <a href="#build">build SiCE yourself</a>.'),
        'arm_req': two(' Für ARM64, zum Beispiel Raspberry Pi 4 und 5 mit 64-Bit-System, gibt es ein eigenes Paket.', ' There is a separate package for ARM64, for example Raspberry Pi 4 and 5 with a 64-bit system.') if arm else '',
        'opponents': f'{{{{de}}}}{opponents("de")}{{{{/de}}}}{{{{en}}}}{opponents("en")}{{{{/en}}}}',
        'toc': f'{{{{de}}}}{toc_de}{{{{/de}}}}{{{{en}}}}{toc}{{{{/en}}}}',
        'docs': f'{{{{de}}}}{doc_de}{{{{/de}}}}{{{{en}}}}{doc}{{{{/en}}}}', 'ver': VERSION, 'rel': REL, 'release': RELEASE,
        'date_de': pick(day(args.date), 'de'), 'date_en': pick(day(args.date), 'en'),
        'bluesky': BLUESKY, 'discord': DISCORD, 'feed': '{{feed}}',
        # The home page shows features up to 0.3.65. The note goes away once the release has them.
        'soon': '' if number(RELEASE) >= (0, 3, 65) else two(f'<p class="tiny">Erklärungen, Aufgaben aus deinen Partien, die menschliche Bedenkzeit und der Swindler sind in {RELEASE} noch nicht enthalten. Sie kommen mit dem nächsten Release.</p>', f'<p class="tiny">Explanations, puzzles from your games, human-like thinking time and the Swindler are not yet in {RELEASE}. They come with the next release.</p>'),
        'behind': '' if VERSION == RELEASE else two(f' Einige Funktionen fehlen in {RELEASE} noch.', f' Some features are not yet in the {RELEASE} download.'),
    }


def nav(page, switch):
    logo = ('<svg viewBox="0 0 48 48" aria-hidden="true"><rect width="48" height="48" rx="5" fill="#f4a825"/><path d="M0 24h24v24H5a5 5 0 0 1-5-5zM24 0h19a5 5 0 0 1 5 5v19H24z" fill="#ffc65c"/>'
            '<text x="24" y="35" text-anchor="middle" font-size="30" font-weight="800" font-family="system-ui,sans-serif" fill="#20282d">Si</text></svg>')
    items = [('play', 'Spielen', 'Play'), ('live', 'Live', 'Live'), ('download', 'Download', 'Download'), ('news', 'Neuigkeiten', 'News'), ('features', 'Funktionen', 'Features'), ('docs', 'Doku', 'Docs'), ('contribute', 'Mitmachen', 'Contribute'), ('about', 'Über', 'About')]
    links = ''.join(f'<a href="{{{{u:{k}}}}}"{" aria-current=page" if k == page else ""}>{two(a, b)}</a>' for k, a, b in items)
    return f'<nav><a class="logo" href="{{{{u:home}}}}">{logo}SiCE</a>{links}{switch}</nav>'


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


def feed(lang):
    """RSS feed of the news."""
    base, i = SITE + ('de/' if lang == 'de' else ''), 0 if lang == 'de' else 1
    items = ''
    for iso, meta, _, *body in news():
        link = f'{base}news.html#n{iso}'
        date = format_datetime(datetime.fromisoformat(iso[:10] + 'T12:00:00+00:00'))
        items += (f'<item><title>{html.escape(meta[lang])}</title><link>{link}</link><guid>{link}</guid><pubDate>{date}</pubDate>'
                  f'<description>{html.escape(body[i])}</description></item>\n')
    return ('<?xml version="1.0" encoding="UTF-8"?>\n<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom"><channel>'
            f'<title>{PAGES["news"][i]}</title><link>{base}news.html</link><description>{html.escape(DESC[i])}</description><language>{lang}</language>'
            f'<atom:link href="{base}feed.xml" rel="self" type="application/rss+xml"/>\n{items}</channel></rss>\n')


def site(frag):
    out = HERE / 'site'
    shutil.rmtree(out, ignore_errors=True)
    (out / 'de').mkdir(parents=True, exist_ok=True)
    for f in ('style.css', 'board.js', 'gallery.js', 'favicon.svg', 'play.js', 'play.css', 'live.js', 'live.css'):
        shutil.copy(SRC / f, out / f)
    # SiCE as WebAssembly for the page "play", with the licences of everything inside
    engine, stamp = out / 'engine', hashlib.sha256((SRC / 'play.js').read_bytes() + (SRC / 'play.css').read_bytes())
    engine.mkdir()
    for f in ('worker.js', 'sice.js', 'sice.wasm') if args.engine else ():
        shutil.copy(args.engine / f, engine / f)
        stamp.update((engine / f).read_bytes())
    stamp = stamp.hexdigest()[:10]
    live = hashlib.sha256((SRC / 'live.js').read_bytes() + (SRC / 'live.css').read_bytes()).hexdigest()[:10]
    (engine / 'licenses.txt').write_text('\n\n'.join(f'==== {name} ====\n\n{(SICE / f).read_text()}' for name, f in [
        ('chess-library', 'include/chess-library/LICENSE'), ('Fathom', 'external/fathom/LICENSE'), ('Emscripten', 'external/emscripten/emscripten.txt'),
        ('musl', 'external/emscripten/musl.txt'), ('LLVM: libc++, libc++abi, libunwind, compiler-rt', 'external/emscripten/llvm.txt'),
        ('SiCE and Rodent IV', 'LICENSE')]))
    (out / '.nojekyll').touch()
    fname = lambda p: 'index.html' if p == 'home' else p + '.html'
    shutil.copytree(SRC / 'img', out / 'img', dirs_exist_ok=True)
    for i, lang in enumerate(('de', 'en')):
        (out / ('de' if lang == 'de' else '') / 'feed.xml').write_text(feed(lang))
        up = '../' if lang == 'de' else ''
        for page, titles in PAGES.items():
            target = fname(page)
            switch = f'<a id="sw" lang="en" href="../{target}">English</a>' if lang == 'de' else f'<a id="sw" lang="de" href="de/{target}">Deutsch</a>'
            body = pick(fill(page, frag, switch) + (SRC / 'footer.html').read_text().replace('{{social}}', SOCIAL), lang)
            body = re.sub(r'\{\{u:(\w+)\}\}', lambda m: fname(m[1]), body)
            body = re.sub(r'\{\{at:(.*?)\}\}', r'#n\1', body)
            body = body.replace('{{img}}', up + 'img/').replace('{{feed}}', 'feed.xml').replace('{{up}}', up)
            url = SITE + ('de/' if lang == 'de' else '') + ('' if page == 'home' else fname(page))
            share = ''.join(f'<meta property="og:{k}" content="{html.escape(v)}">' for k, v in {
                'type': 'website', 'site_name': 'SiCE', 'title': titles[i], 'description': DESC[i], 'url': url, 'locale': ('de_DE', 'en_GB')[i],
                'image': f'{SITE}img/share-{lang}.png', 'image:width': '1200', 'image:height': '630',
                'image:alt': ('SiCE, ein Schachgegner mit eigenem Stil, der dir erklärt, warum', 'SiCE, a chess opponent with a style of its own that tells you why')[i]}.items())
            script = f'<script src="{up}board.js"></script><script src="{up}gallery.js"></script>' if page == 'home' else ''
            extra = ''
            if page == 'play':
                script = f'<script src="{up}play.js?v={stamp}" data-engine="{up}engine/worker.js?v={stamp}"></script>'
                extra = f'<link rel="stylesheet" href="{up}play.css?v={stamp}">'
            if page == 'live':
                script = f'<script src="{up}live.js?v={live}"' + (f' data-engine="{up}engine/worker.js?v={stamp}"' if args.engine else '') + '></script>'
                extra = f'<link rel="stylesheet" href="{up}live.css?v={live}">'
            alt = f'<link rel="alternate" hreflang="{"en" if lang == "de" else "de"}" href="{"../" if lang == "de" else "de/"}{target}">'
            (out / ('de' if lang == 'de' else '') / fname(page)).write_text(
                f'<!DOCTYPE html>\n<html lang="{lang}"><head><meta charset="utf-8"><title>{titles[i]}</title>\n'
                f'<meta name="viewport" content="width=device-width,initial-scale=1"><meta name="description" content="{html.escape(DESC[i])}">{alt}\n'
                f'{share}<meta name="twitter:card" content="summary_large_image"><link rel="alternate" type="application/rss+xml" title="{PAGES["news"][i]}" href="feed.xml">\n'
                f'<link rel="icon" type="image/svg+xml" href="{up}favicon.svg"><link rel="stylesheet" href="{up}style.css">{extra}</head><body>\n{body}{script}</body></html>\n')


frag = fragments()
site(frag)
print('built', VERSION, '' if args.engine else 'without the engine for play.html')
