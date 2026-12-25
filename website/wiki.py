#!/usr/bin/env python3
"""Build the pages of the GitHub wiki from help.md.

usage: python3 website/wiki.py <folder>

Writes one page per main section of help.md, plus Home, _Sidebar and _Footer, into <folder> (a
clone of SiCE.wiki.git). Pages of an earlier run that are no longer needed are removed; pages that
somebody else wrote stay. .github/workflows/wiki.yml publishes the result. Fails on a broken link.
"""
import re, sys
from pathlib import Path
import profiles
from helpdoc import load, slug

REPO = 'https://github.com/silitho/SiCE'
WIKI = f'{REPO}/wiki'
MARK = '<!-- Generated from help.md by website/wiki.py. Changes made here are overwritten. -->\n\n'
HOME = f'''# SiCE Help

SiCE is a classical UCI chess engine with around 40 playing styles, human-like levels and an
explainable evaluation. This wiki describes how to start it, all options and commands, and the
tools for training, analysis and tuning.

New here? [Download SiCE](https://silitho.github.io/SiCE/download.html), add it to your chess app
as a UCI engine, or read [Starting SiCE]({WIKI}/Starting-SiCE).
'''
FOOTER = f'''This wiki is built from [help.md]({REPO}/blob/main/help.md) and describes the current source code; \
a [download]({REPO}/releases) can be older. Found a mistake? \
[Report it]({REPO}/issues/new/choose) · [Website](https://silitho.github.io/SiCE/)
'''


PROFILES = [('Opponent profiles', 'Opponent-profiles'), ('Gegner-Steckbriefe (Deutsch)', 'Gegner-Steckbriefe')]


def page_name(title):
    """File name of a page; GitHub shows it as the title, with spaces for the hyphens."""
    return re.sub(r'[^\w\- ]', '', title).replace(' ', '-')


def split_code(text):
    """Yield (is_code, part) so that code blocks stay untouched."""
    for i, part in enumerate(re.split(r'(^```.*?^```[^\n]*$)', text, flags=re.M | re.S)):
        yield i % 2 == 1, part


sections, groups = load()
anchors = {}  # anchor in help.md -> (page, anchor on that page)
for title, text in sections.items():
    anchors[slug(title)] = (page_name(title), '')
    for code, part in split_code(text):
        if not code:
            for sub in re.findall(r'^###+ (.+)$', part, flags=re.M):
                anchors[slug(sub)] = (page_name(title), '#' + slug(sub))
broken = []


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


def contents(heading):
    out = []
    for g, titles in groups.items():
        links = [(t, page_name(t)) for t in titles]
        if 'Personality profiles' in titles:
            links[titles.index('Personality profiles') + 1:0] = PROFILES
        out.append(f'{heading.format(g)}\n\n' + ''.join(f'- [{t}]({WIKI}/{p})\n' for t, p in links))
    return '\n'.join(out)


pages = {page_name(t): convert(t, text) for t, text in sections.items()}
if len(pages) != len(sections):
    broken.append('two sections have the same page name')
# The opponent profiles are not part of help.md, they come in both languages from profiles.py.
for (_, page), lang in zip(PROFILES, ('en', 'de')):
    pages[page] = re.sub(r'^##(#+ )', r'#\1', profiles.text(lang), flags=re.M)
pages['Home'] = HOME + '\n' + contents('## {}')
pages['_Sidebar'] = f'**[Home]({WIKI})**\n\n' + contents('**{}**')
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
