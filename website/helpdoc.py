"""help.md, split into its sections, for the documentation page (build.py) and the wiki (wiki.py)."""
import re
from pathlib import Path

HELP = Path(__file__).resolve().parent.parent / 'help.md'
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


def slug(title):
    """Heading id as GitHub makes it, so that the links inside help.md keep working."""
    return re.sub(r'[^\w\- ]', '', title.lower()).replace(' ', '-')


def load():
    """Return the sections {title: text} and the groups {group: [title, ...]} in reading order."""
    text = re.sub(r'(?s)^# .*?(?=^## )', '', HELP.read_text(), flags=re.M)
    parts = re.split(r'^## (.+)\n', text, flags=re.M)
    sections = dict(zip(parts[1::2], parts[2::2]))
    listed = [t for g in GROUPS.values() for t in g]
    groups = {g: [t for t in titles if t in sections] for g, titles in GROUPS.items()}
    if new := [t for t in sections if t not in listed]:
        groups['More'] = new
    if set(listed) != set(sections):
        print('help.md and GROUPS differ:', sorted(set(listed) ^ set(sections)))
    return sections, groups
