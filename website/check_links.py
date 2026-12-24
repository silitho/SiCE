#!/usr/bin/env python3
"""Check the built website: internal links and anchors, duplicate ids, leftover placeholders."""
import re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent / 'site'
pages = {p: p.read_text() for p in ROOT.rglob('*.html')}
errors = []
for page, text in pages.items():
    name = page.relative_to(ROOT)
    ids = re.findall(r' id="([^"]+)"', text)
    errors += [f'{name}: duplicate id {i}' for i in sorted(set(ids)) if ids.count(i) > 1]
    errors += [f'{name}: placeholder {x}' for x in re.findall(r'\[\[[^\]]*\|\||\{\{\w*\}\}', text)]
    for link in re.findall(r'(?:href|src)="([^"]+)"', text):
        if link.startswith(('http', 'mailto:')):
            continue
        path, _, anchor = link.partition('#')
        path = path.partition('?')[0]
        target = (page.parent / path).resolve() if path else page
        if not target.exists() or (anchor and f' id="{anchor}"' not in pages[target]):
            errors.append(f'{name}: broken link {link}')
print('\n'.join(errors) or f'{len(pages)} pages, no errors')
sys.exit(bool(errors) or not pages)
