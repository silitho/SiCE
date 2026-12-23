#!/usr/bin/env python3
"""Draws the charts of TEST_STATUS.md and TEST_COVERAGE_MATRIX.md from the tables in these files.

  python3 tests/tools/status_charts.py          writes tests/charts/*.svg
  python3 tests/tools/status_charts.py --check  writes nothing, exit code 1 if a chart is out of date
"""
import os
import re
import sys
from html import escape

TESTS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WIDTH = 800
MARKS = ["✅", "⚠️", "⏭️", "❌", "⏳", "⬜", "—"]
NAMES = {"✅": "voll belegt", "⚠️": "teilweise belegt", "⏭️": "Ziel nicht bestätigt", "❌": "Test schlägt fehl",
         "⏳": "Lauf steht aus", "⬜": "kein Test", "—": "nicht prüfbar"}
COLORS = {"✅": "good", "⚠️": "warning", "⏭️": "serious", "❌": "critical", "⏳": "blue", "⬜": "muted", "—": "muted"}
STYLE = """
.surface{fill:#fff;stroke:#e2e2e2}.grid{stroke:#e8e8e8}.axis{stroke:#b4b4b4}.target{stroke:#666;stroke-width:1.5;stroke-dasharray:6 4}
.good{fill:#0aac23}.warning{fill:#fbb315}.serious{fill:#f18a59}.critical{fill:#dc3c3d}.blue{fill:#257de0}.muted{fill:#a0a0a0}
.line-blue{stroke:#257de0;stroke-width:2}.line-muted{stroke:#a0a0a0;stroke-width:2}.ring{stroke:#fff;stroke-width:2}
text{font-family:system-ui,-apple-system,"Segoe UI",Roboto,"Helvetica Neue",Arial,sans-serif;font-size:13px;fill:#191919}
.soft{fill:#666}.small{font-size:12px}.title{font-size:16px;font-weight:600}.hero{font-size:44px;font-weight:600}
@media (prefers-color-scheme:dark){.surface{fill:#191919;stroke:#383838}.grid{stroke:#2e2e2e}.axis{stroke:#666}.target{stroke:#9c9c9c}
.blue{fill:#338ced}.line-blue{stroke:#338ced}.muted{fill:#7d7d7d}.line-muted{stroke:#7d7d7d}.ring{stroke:#191919}text{fill:#efefef}.soft{fill:#9c9c9c}}
""".strip()


class Svg:
    """Collects the elements of one chart."""

    def __init__(self, title, subtitle):
        self.title = title
        self.parts = []
        self.text(24, 34, title, "title")
        self.text(24, 54, subtitle, "soft")

    def text(self, x, y, text, css="", anchor="start"):
        self.parts.append(f'<text x="{x:.1f}" y="{y:.1f}" class="{css}" text-anchor="{anchor}">{escape(text)}</text>')

    def line(self, x1, y1, x2, y2, css):
        self.parts.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" class="{css}"/>')

    def rect(self, x, y, width, height, css, radius=0.0):
        self.parts.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{width:.1f}" height="{height:.1f}" rx="{radius}" class="{css}"/>')

    def bar(self, x, y, width, height, css):
        """Bar that is square at the baseline and rounded at the end."""
        r = min(4, width / 2)
        self.parts.append(f'<path d="M{x:.1f} {y:.1f}h{width - r:.1f}a{r:.1f} {r:.1f} 0 0 1 {r:.1f} {r:.1f}v{height - 2 * r:.1f}'
                          f'a{r:.1f} {r:.1f} 0 0 1 {-r:.1f} {r:.1f}h{r - width:.1f}z" class="{css}"/>')

    def dot(self, x, y, css):
        self.parts.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="5" class="{css} ring"/>')

    def legend(self, x, y, entries):
        for css, text, width in entries:
            self.rect(x, y - 10, 11, 11, css, 2)
            self.text(x + 17, y, text)
            x += width

    def render(self, height):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {height}" width="{WIDTH}" height="{height}" role="img">\n'
                f"<title>{escape(self.title)}</title>\n<style>{STYLE}</style>\n"
                f'<rect x="0.5" y="0.5" width="{WIDTH - 1}" height="{height - 1}" rx="8" class="surface"/>\n'
                + "\n".join(self.parts) + "\n</svg>\n")


def find(pattern, text, what):
    m = re.search(pattern, text, re.M)
    if not m:
        sys.exit(f"status_charts.py: {what} not found, has the table changed?")
    return m


def number(text):
    return float(text.replace("−", "-").replace("+", "").replace(",", "."))


def german(value, digits=0):
    return f"{value:.{digits}f}".replace(".", ",").replace("-", "−")


def segments(svg, x, y, width, height, counts):
    """One whole, split into parts with a gap of 2 px. Every part is drawn to scale."""
    total, done = sum(counts.values()), 0
    for mark in MARKS:
        if counts[mark]:
            left = x + width * done / total
            done += counts[mark]
            right = x + width * done / total - (2 if done < total else 0)
            svg.rect(left, y, right - left, height, COLORS[mark], min(4, (right - left) / 2))


def read_matrix(text):
    """Counts and IDs per category, from the rows of the matrix itself."""
    counts, ids, category = {}, {}, None
    for line in text.split("\n"):
        m = re.match(r"### (.*?) \(.*\)$", line)
        if m:
            category = m[1]
        m = re.match(r"\| ([A-Z0-9]+-\d+) \| .*? \| (" + "|".join(MARKS) + r") \| ", line)
        if m:
            counts.setdefault(category, dict.fromkeys(MARKS, 0))[m[2]] += 1
            ids.setdefault(m[2], []).append(m[1])
    if not counts:
        sys.exit("status_charts.py: no rows found in the matrix")
    return counts, ids


def chart_requirements(counts, ids, version):
    total = {m: sum(c[m] for c in counts.values()) for m in MARKS}
    svg = Svg("Anforderungen der SPEC", f"SiCE {version}, belegt heißt: Ein Test prüft das Akzeptanzkriterium und ist bestanden")
    svg.text(24, 108, str(total["✅"]), "hero")
    svg.text(118, 108, f"von {sum(total.values())} voll belegt")
    segments(svg, 24, 126, WIDTH - 48, 28, total)
    y = 182
    for mark in MARKS:
        if total[mark] or mark == "❌":
            svg.rect(24, y - 10, 11, 11, COLORS[mark], 2)
            svg.text(41, y, NAMES[mark])
            svg.text(220, y, str(total[mark]), anchor="end")
            if mark != "✅":
                names = ids.get(mark, [])
                svg.text(236, y, ", ".join(names[:8]) + (" …" if len(names) > 8 else ""), "soft")
            y += 22
    return svg.render(y)


def chart_targets(status, version):
    svg = Svg("Ziel und Messwert", "gestrichelte Linie: Ziel der SPEC")
    m = find(r"^\| NFR-09 .*?(\d{4}) \((\d{4}) bis (\d{4})\)", status.split("## Lange Matches")[-1], "the NFR-09 match")
    elo, low, high = map(int, m.groups())
    left, right = 250, WIDTH - 100
    first, last = min(2950, low - 10), max(3050, high + 10)
    at = lambda v: left + (right - left) * (v - first) / (last - first)
    svg.text(24, 88, "Spielstärke in Elo (NFR-09)", "soft small")
    svg.text(24, 118, "gegen Stockfish 19")
    for v in range(-(-first // 25) * 25, last + 1, 25):
        svg.line(at(v), 98, at(v), 132, "grid")
        svg.text(at(v), 148, str(v), "soft small", "middle")
    svg.line(at(3000), 92, at(3000), 132, "target")
    css = "good" if low >= 3000 else "serious"
    svg.rect(at(low), 111, at(high) - at(low), 5, css, 2.5)
    svg.dot(at(elo), 113.5, css)
    svg.text(right + 12, 118, str(elo))
    svg.text(24, 172, f"Der ganze Bereich ({low} bis {high}) muss rechts der Linie liegen.", "soft small")

    slow = number(find(r"NFR-07 .*?iMac.*?([\d,]+) Mio", status, "the speed of NFR-07")[1])
    fast = number(find(r"`bench`, 1 Thread \| ([\d,]+) Mio", status, "the bench speed")[1])
    threads = number(find(r"4 Threads gegen 1 Thread \| ([\d,]+)-fach", status, "the thread speedup")[1])
    wac, positions = map(int, find(r"WAC, .*?\| (\d+) von (\d+)", status, "the WAC result").groups())
    m = find(r"Speicher bei `Hash` (\d+) / (\d+) / (\d+) \| (\d+) / (\d+) / (\d+) MB \| .*?(\d+) / (\d+) / (\d+) MB", status, "the memory")
    memory = list(map(int, m.groups()))
    least = [("Tempo iMac, 1 Thread", "3 Mio./s", slow / 3, german(slow, 2) + " Mio."),
             ("Tempo Mac mini, 1 Thread", "1 Mio./s", fast, german(fast, 2) + " Mio."),
             ("Tempo mit 4 Threads", "1,5-fach", threads / 1.5, german(threads, 1) + "-fach"),
             ("Taktiktest WAC", "80 %", wac / positions / 0.8, german(100 * wac / positions) + " %")]
    most = [(f"Speicher, Hash {h} MB", f"{limit} MB", used / limit, f"{used} MB") for h, used, limit in zip(memory[:3], memory[3:6], memory[6:])]
    y = 206
    for heading, rows, good in (("Mindestens so viel: Der Balken muss die Linie erreichen.", least, lambda r: r >= 1),
                                ("Höchstens so viel: Der Balken muss vor der Linie enden.", most, lambda r: r <= 1)):
        svg.text(24, y, heading, "soft small")
        scale = (right - left) / max(1.25, max(r[2] for r in rows))
        top = y + 12
        for name, goal, ratio, value in rows:
            y += 28
            svg.text(24, y + 4, name)
            svg.text(left - 12, y + 4, goal, "soft small", "end")
            svg.bar(left, y - 7, ratio * scale, 14, "good" if good(ratio) else "serious")
            x, goal_x = left + ratio * scale + 8, left + scale
            if x < goal_x < x + 9 * len(value):  # the target line would cross the value
                x = goal_x + 8
            svg.text(x, y + 4, value)
        svg.line(left, top, left, y + 14, "axis")
        svg.line(left + scale, top, left + scale, y + 14, "target")
        y += 42
    svg.legend(24, y - 4, [("good", "Ziel erreicht", 130), ("serious", "Ziel nicht erreicht oder nicht bestätigt", 0)])
    return svg.render(y + 16)


def chart_features(status):
    rows = []
    for m in re.finditer(r"^\| (EXT-\d+) \| (`.*?) \| .*? \| \**([+−][\d,]+) \(([+−][\d,]+) bis ([+−][\d,]+)\)\** \|$", status, re.M):
        names = re.findall(r"`(\w+)`", m[2])
        more = f" + {len(names) - 1} weitere" if len(names) > 1 else ""
        rows.append((number(m[3]), number(m[4]), number(m[5]), names[0] + more, m[1]))
    if not rows:
        sys.exit("status_charts.py: the self-play table was not found")
    rows.sort(reverse=True)
    svg = Svg("Was bringt ein Merkmal?", "Elo-Gewinn im Selbstspiel mit gegen ohne das Merkmal, Linie: Bereich mit 95 % Sicherheit")
    left, right, top = 284, WIDTH - 80, 78
    first = 20 * int(min(r[1] for r in rows) // 20)
    last = 20 * int(-(-max(r[2] for r in rows) // 20))
    at = lambda v: left + (right - left) * (v - first) / (last - first)
    bottom = top + 24 * len(rows)
    for v in range(first, last + 1, 20):
        svg.line(at(v), top, at(v), bottom, "axis" if v == 0 else "grid")
        svg.text(at(v), bottom + 18, ("+" if v > 0 else "") + german(v), "soft small", "middle")
    for i, (elo, low, high, name, ext) in enumerate(rows):
        y = top + 24 * i + 12
        css = "blue" if low > 0 else "muted"
        svg.text(24, y + 4, name)
        svg.text(left - 16, y + 4, ext, "soft small", "end")
        svg.line(at(low), y, at(high), y, "line-" + css)
        svg.dot(at(elo), y, css)
        svg.text(right + 14, y + 4, ("+" if elo > 0 else "") + german(elo, 1))
    svg.legend(24, bottom + 48, [("blue", "Gewinn nachgewiesen", 180), ("muted", "nicht nachgewiesen, der Bereich schließt 0 ein", 0)])
    return svg.render(bottom + 66)


def chart_categories(counts, order):
    svg = Svg("Abdeckung je Bereich", "Anteil der Anforderungen, in Klammern der Abschnitt der SPEC")
    left, right, y = 220, WIDTH - 110, 84
    for name, section in order:
        c = counts[name]
        svg.text(24, y + 4, name)
        svg.text(left - 12, y + 4, f"({section})", "soft small", "end")
        segments(svg, left, y - 7, right - left, 14, c)
        svg.text(right + 12, y + 4, f"{c['✅']} von {sum(c.values())}")
        y += 24
    used = [m for m in MARKS if any(c[m] for c in counts.values())]
    svg.legend(24, y + 14, [(COLORS[m], NAMES[m], 40 + 7.5 * len(NAMES[m])) for m in used])
    return svg.render(y + 32)


def main():
    def read(name):
        with open(os.path.join(TESTS, name), encoding="utf-8") as f:
            return f.read()
    status, matrix = read("TEST_STATUS.md"), read("TEST_COVERAGE_MATRIX.md")
    counts, ids = read_matrix(matrix)
    overview = re.findall(r"^\| ([^|*]+?) \| (§[^|]*?) \| (\d+) \| (\d*) *\|", matrix, re.M)
    order = [row[:2] for row in overview]
    if {name: (int(n), int(ok or 0)) for name, _, n, ok in overview} != {k: (sum(c.values()), c["✅"]) for k, c in counts.items()}:
        sys.exit("status_charts.py: the overview does not match the rows of the matrix")
    version = find(r"^## Stand: .*SiCE ([\d.]+)$", matrix, "the version of the matrix")[1]
    charts = {"requirements.svg": chart_requirements(counts, ids, version), "targets.svg": chart_targets(status, version),
              "features.svg": chart_features(status), "categories.svg": chart_categories(counts, order)}
    folder, old = os.path.join(TESTS, "charts"), []
    for name, text in charts.items():
        path = os.path.join(folder, name)
        if os.path.exists(path) and read(os.path.join("charts", name)) == text:
            continue
        old.append(name)
        if "--check" not in sys.argv:
            os.makedirs(folder, exist_ok=True)
            with open(path, "w", encoding="utf-8", newline="\n") as f:
                f.write(text)
    if "--check" in sys.argv:
        print("out of date: " + ", ".join(old) if old else "all charts are up to date")
        return 1 if old else 0
    print("written: " + (", ".join(old) or "nothing, all charts were up to date"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
