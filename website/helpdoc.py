"""help.md and its German version help_de.md, split into sections, for the documentation page (build.py)
and the wiki (wiki.py). Both files have the same headings in the same order; keep it that way."""
import re
from pathlib import Path

HELP = Path(__file__).resolve().parent.parent / 'help.md'
HELP_DE = HELP.with_name('help_de.md')
GROUPS_DE = {'First steps': 'Erste Schritte', 'Style and strength': 'Stil und Stärke', 'Options and protocols': 'Optionen und Protokolle',
             'Books, tablebases and memory': 'Bücher, Tablebases und Speicher', 'Analysis': 'Analyse',
             'For developers': 'Für Entwickler', 'More': 'Weiteres'}
# Sections of help.md in reading order; a section missing here goes to the end, under "More".
GROUPS = {
    'First steps': ['Starting SiCE', 'Console mode', 'Playing on Lichess (lichess-bot)'],
    'Style and strength': ['Playing strength and style', 'Personality profiles'],
    'Options and protocols': ['UCI options', 'UCI commands', 'XBoard protocol', 'Search output'],
    'Books, tablebases and memory': ['Opening book', 'Endgame tablebases (Syzygy)', 'Position learning', 'Persistent hash',
                                     'Online services (optional)', 'Large machines: large pages and NUMA'],
    'Analysis': ['Mate solver', 'Monte Carlo tree search', 'EPD test suites'],
    'For developers': ['Tests and tuning at a glance', 'Benchmark', 'Speed test', 'Evaluation parameters (Rodent IV names)', 'Tuner', 'Tuning the search (SPSA)',
                       'Testing a change (SPRT)'],
}


def slug(title):
    """Heading id as GitHub makes it, so that the links inside help.md keep working."""
    return re.sub(r'[^\w\- ]', '', title.lower()).replace(' ', '-')


def split(path):
    """The sections {title: text} of a help file."""
    text = re.sub(r'(?s)^# .*?(?=^## )', '', path.read_text(), flags=re.M)
    parts = re.split(r'^## (.+)\n', text, flags=re.M)
    return dict(zip(parts[1::2], parts[2::2]))


def subheadings(text):
    """The headings below level 2, without the lines in code blocks."""
    return re.findall(r'^###+ (.+)$', re.sub(r'(?ms)^ *```.*?^ *```', '', text), flags=re.M)


def load():
    """Return the sections {title: text} and the groups {group: [title, ...]} in reading order."""
    sections = split(HELP)
    listed = [t for g in GROUPS.values() for t in g]
    groups = {g: [t for t in titles if t in sections] for g, titles in GROUPS.items()}
    if new := [t for t in sections if t not in listed]:
        groups['More'] = new
    if set(listed) != set(sections):
        print('help.md and GROUPS differ:', sorted(set(listed) ^ set(sections)))
    return sections, groups


def german():
    """Return {English title: (German title, German text)} and {German anchor: English anchor}."""
    en, de = split(HELP), split(HELP_DE)
    titles, anchors = {}, {}
    pairs = list(zip(en.items(), de.items()))
    for (title, text), (title_de, text_de) in pairs:
        sub, sub_de = subheadings(text), subheadings(text_de)
        if len(sub) != len(sub_de):
            raise SystemExit(f'help.md and help_de.md: other headings below "{title}" and "{title_de}"')
        titles[title] = (title_de, text_de)
        anchors.update((slug(d), slug(e)) for d, e in zip([title_de] + sub_de, [title] + sub))
    if len(en) != len(de):
        raise SystemExit(f'help.md has {len(en)} sections, help_de.md {len(de)}')
    return titles, anchors
