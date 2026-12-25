#!/usr/bin/env python3
"""Build the pages of the GitHub wiki from help.md and help_de.md.

usage: python3 website/wiki.py <folder>

Writes one page per main section of each file, plus the home pages in both languages, _Sidebar and
_Footer, into <folder> (a clone of SiCE.wiki.git). Every page is in one language. Pages of an earlier
run that are no longer needed are removed; pages that somebody else wrote stay.
.github/workflows/wiki.yml publishes the result. Fails on a broken link.
"""
import re, sys
from pathlib import Path
import profiles
from helpdoc import GROUPS_DE, german, load, slug, subheadings

REPO = 'https://github.com/silitho/SiCE'
WIKI = f'{REPO}/wiki'
MARK = '<!-- Generated from help.md by website/wiki.py. Changes made here are overwritten. -->\n\n'
HOME = f'''# SiCE Help

[Deutsche Übersetzung]({WIKI}/Startseite)

SiCE is a classical UCI chess engine with around 40 playing styles, human-like levels and an
explainable evaluation. This wiki describes how to start it, all options and commands, and the
tools for training, analysis and tuning.

New here? [Download SiCE](https://silitho.github.io/SiCE/download.html), add it to your chess app
as a UCI engine, or read [Starting SiCE]({WIKI}/Starting-SiCE).
'''
STARTSEITE = f'''# SiCE-Hilfe

[English original]({WIKI})

SiCE ist eine klassische UCI-Schachengine mit rund 40 Spielstilen, menschlichen Stufen und einer
erklärbaren Bewertung. Dieses Wiki beschreibt den Start, alle Optionen und Befehle und die
Werkzeuge für Training, Analyse und Tuning.

Neu hier? [Lade SiCE herunter](https://silitho.github.io/SiCE/de/download.html), trage es in deiner
Schach-App als UCI-Engine ein oder lies [SiCE starten]({WIKI}/SiCE-starten).
'''
# The footer stands below every page of both languages, so it has no sentences.
FOOTER = f'''[help.md]({REPO}/blob/main/help.md) · [help_de.md]({REPO}/blob/main/help_de.md) · \
[Releases]({REPO}/releases) · [GitHub Issues]({REPO}/issues/new/choose) · [Website](https://silitho.github.io/SiCE/)
'''
PROFILES = {'en': ('Opponent profiles', 'Opponent-profiles'), 'de': ('Gegner-Steckbriefe', 'Gegner-Steckbriefe')}


def page_name(title):
    """File name of a page; GitHub shows it as the title, with spaces for the hyphens."""
    return re.sub(r'[^\w\- ]', '', title).replace(' ', '-')


def split_code(text):
    """Yield (is_code, part) so that code blocks stay untouched."""
    for i, part in enumerate(re.split(r'(^ *```.*?^ *```[^\n]*$)', text, flags=re.M | re.S)):
        yield i % 2 == 1, part


sections, groups = load()
titles_de, _ = german()
english = {page_name(t) for t in sections}
broken = []


def name_de(title):
    """German page name; a title that is the same in both languages gets "DE"."""
    name = page_name(titles_de[title][0])
    return f'{name}-DE' if name in english else name


def language(texts, names):
    """The pages of one language from {English title: (title, text)} and {English title: page name}."""
    anchors = {}  # anchor in the help file -> (page, anchor on that page)
    for key, (title, text) in texts.items():
        anchors[slug(title)] = (names[key], '')
        for sub in subheadings(text):
            anchors[slug(sub)] = (names[key], '#' + slug(sub))

    def convert(title, text):
        def link(m):
            if m[1] not in anchors:
                broken.append(f'{title}: #{m[1]}')
                return m[0]
            page, anchor = anchors[m[1]]
            return f']({WIKI}/{page}{anchor})'
        out = ''
        for code, part in split_code(text):
            if not code:
                part = re.sub(r'^##(#+ )', r'#\1', part, flags=re.M)  # the page title is level 1
                part = re.sub(r'\]\(#([^)]+)\)', link, part)
            out += part
        return out.strip() + '\n'

    return {names[key]: convert(title, text) for key, (title, text) in texts.items()}


def contents(heading, lang):
    out = []
    for group, titles in groups.items():
        links = [(t, page_name(t)) if lang == 'en' else (titles_de[t][0], name_de(t)) for t in titles]
        if 'Personality profiles' in titles:
            links.insert(titles.index('Personality profiles') + 1, PROFILES[lang])
        name = group if lang == 'en' else GROUPS_DE[group]
        out.append(f'{heading.format(name)}\n\n' + ''.join(f'- [{t}]({WIKI}/{p})\n' for t, p in links))
    return '\n'.join(out)


pages = language({t: (t, text) for t, text in sections.items()}, {t: page_name(t) for t in sections})
pages.update(language(titles_de, {t: name_de(t) for t in sections}))
if len(pages) != 2 * len(sections):
    broken.append('two sections have the same page name')
# The opponent profiles are not part of the help files, they come from profiles.py.
for lang, (_, page) in PROFILES.items():
    pages[page] = re.sub(r'^##(#+ )', r'#\1', profiles.text(lang), flags=re.M)
# Every page links to its translation; German pages also link back to the German contents, because
# the sidebar is English.
for en, de in [*((page_name(t), name_de(t)) for t in sections), (PROFILES['en'][1], PROFILES['de'][1])]:
    pages[en] = f'[Deutsch]({WIKI}/{de})\n\n' + pages[en]
    pages[de] = f'[Startseite]({WIKI}/Startseite) · [English]({WIKI}/{en})\n\n' + pages[de]
pages['Home'] = HOME + '\n' + contents('## {}', 'en')
pages['Startseite'] = STARTSEITE + '\n' + contents('## {}', 'de')
# GitHub has one sidebar for the whole wiki: English, with a link to the German translation.
pages['_Sidebar'] = (f'**[Home]({WIKI})** · **[Deutsche Übersetzung]({WIKI}/Startseite)**\n\n'
                     + contents('**{}**', 'en'))
pages['_Footer'] = FOOTER
if broken:
    sys.exit('broken links:\n' + '\n'.join(broken))
out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
for old in out.glob('*.md'):
    if old.read_text().startswith(MARK):
        old.unlink()
for name, text in pages.items():
    (out / f'{name}.md').write_text(MARK + text)
print(len(pages), 'pages')
