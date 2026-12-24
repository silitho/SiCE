#!/usr/bin/env python3
"""SiCE – builds the trial page (ME-385): one HTML file with the engine inside.

Usage: web/page.py <build folder with sice.js> <output.html>"""
import pathlib
import sys

here = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(here.parent / "website/src"))
from pieces import pc  # noqa: E402  the piece drawings of the project website

engine = (pathlib.Path(sys.argv[1]) / "sice.js").read_text() + "\n" + (here / "worker.js").read_text()
assert "</script" not in engine.lower() and engine.isascii()
symbols = "".join(f'<symbol id="{k}" viewBox="0 0 100 100">{v}</symbol>' for k, v in pc.items())
page = (here / "page.html").read_text()
page = page.replace("{{pieces}}", symbols).replace("{{engine}}", engine)
pathlib.Path(sys.argv[2]).write_text(page)
print(sys.argv[2], len(page), "bytes")
