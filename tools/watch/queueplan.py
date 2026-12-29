"""When will the queued tests be done? Recomputed from the files; guesses are marked as such."""

import json
import os
import re
import time
from i18n import Dec, Msg

MOVES = 70  # a typical game, for comparing time controls


def per_side(base, inc):
    """Seconds one side has in a typical game."""
    return base + inc * MOVES


def parse_tc(text):
    try:
        base, inc = text.split("+")
        return float(base), float(inc)
    except (AttributeError, ValueError):
        return None, None


def read_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def prepared(root, folder):
    """Settings of a run that is set up below `folder` but may not have played yet."""
    best = None
    for path, dirs, files in os.walk(os.path.join(root, folder)):
        dirs[:] = [d for d in dirs if d not in ("build", "src", "external", "tests", "web", "website", "docs")
                   and not d.startswith(".") and "fehlstart" not in d]
        for name in ("state.json", "config.json"):
            if name in files:
                cfg = read_json(os.path.join(path, name))
                if cfg and cfg.get("engines") and cfg.get("rounds"):
                    stamp = os.path.getmtime(os.path.join(path, name))
                    if not best or stamp > best[0]:
                        best = (stamp, cfg)
    if not best:
        return {}
    cfg = best[1]
    tc = cfg["engines"][0].get("limit", {}).get("tc", {})
    sprt = cfg.get("sprt") or {}
    out = {"games": 2 * cfg["rounds"], "concurrency": cfg.get("concurrency"),
           "adjudication": bool((cfg.get("draw") or {}).get("enabled")), "sprt": bool(sprt.get("enabled"))}
    if tc.get("time"):
        out["tc"] = "%g+%g" % (tc["time"] / 1000, tc.get("increment", 0) / 1000)
    return out


def estimate(spec, references):
    """(minutes, is it only an estimate, where it comes from) for a match that has not started."""
    games, conc = spec.get("games"), spec.get("concurrency")
    base, inc = parse_tc(spec.get("tc"))
    if not games or not conc or base is None:
        return None, True, Msg("Partienzahl, Bedenkzeit oder gleichzeitige Partien nicht bekannt")
    want = per_side(base, inc)
    usable = [r for r in references if r["timing"].get("seconds_per_game") and r["timing"].get("base")]
    if not usable:
        return None, True, Msg("kein früherer Lauf mit gemessenem Tempo")

    def distance(r):
        t = r["timing"]
        other = per_side(t["base"], t["inc"])
        return (abs(other / want - 1), t.get("adjudication") != spec.get("adjudication", True), -r["changed"])
    ref = min(usable, key=distance)
    t = ref["timing"]
    seconds = t["seconds_per_game"] * want / per_side(t["base"], t["inc"])
    same = abs(per_side(t["base"], t["inc"]) - want) < 0.01
    text = ("%d Partien, %s s + %s s, %d gleichzeitig; %s s je Partie gemessen in „%s“ (%s s + %s s)" if same else
            "%d Partien, %s s + %s s, %d gleichzeitig; %s s je Partie hochgerechnet aus „%s“ (%s s + %s s)")
    basis = Msg(text, games, Dec("%g", base), Dec("%g", inc), conc, Dec("%.1f", seconds), ref["id"].split("/")[-1],
                Dec("%g", t["base"]), Dec("%g", t["inc"]))
    return games * seconds / conc / 60, True, basis


def belongs(run_id, folder):
    return bool(folder) and (run_id == folder or run_id.startswith(folder + "/")) and "fehlstart" not in run_id


def decided(run):
    s = run.get("sprt")
    if s and s.get("llr") is not None and (s["llr"] >= s["upper"] or s["llr"] <= s["lower"]):
        return True
    return bool(run.get("total")) and run["stats"]["games"] >= run["total"]


def ticket(*texts):
    m = re.search(r"(?i)(?<![a-z])me-?(\d{2,4})", " ".join(t for t in texts if t))
    return m and m.group(1)


def automatic(entries, runs, waiting):
    """Puts matches on the list that nobody entered by hand (ME-458), and finds the folder of a
    hand entry without one by its ticket number."""
    entries = [dict(e) for e in entries]
    free = [r for r in list(runs.values()) + waiting
            if "fehlstart" not in r["id"] and not any(belongs(r["id"], e.get("folder")) for e in entries)]
    ids = set()
    free = [r for r in free if not (r["id"] in ids or ids.add(r["id"]))]
    for entry in entries:
        number = not entry.get("folder") and not entry.get("done") and ticket(entry.get("title"))
        for run in free:
            fresh = run.get("running") or "created" in run
            if number and fresh and ticket(run.get("title"), run["id"]) == number:
                entry["folder"] = run["id"]
                free.remove(run)
                break

    def entry(run):
        return {"folder": run["id"], "title": run.get("title") or run["id"].split("/")[-1],
                "text": run.get("text") or Msg("Automatisch aus dem Testordner erkannt.")}
    now = time.time()
    done = sorted((r for r in free if not r.get("running") and r.get("stats", {}).get("games")
                   and now - r.get("changed", 0) < 86400), key=lambda r: r["changed"])
    return ([entry(r) for r in done] + [entry(r) for r in free if r.get("running")] + entries
            + [entry(r) for r in free if "created" in r])


def plan(queue, root, live, history, measuring, waiting=(), tunings=()):
    """queue: the hand-written file or None; live: summaries of the shown runs; history: those of
    all runs; waiting: runs set up but not started; tunings: SPSA runs."""
    now = time.time()
    queue = queue or {"items": [], "changed": None}
    runs = {r["id"]: r for r in history if not r.get("pending")}
    runs.update({r["id"]: r for r in live})
    references = [r for r in runs.values() if r.get("timing") and "fehlstart" not in r["id"]]
    entries = automatic(queue.get("items", []), runs, list(waiting))
    items, matched = [], []
    for entry in entries:
        folder = entry.get("folder")
        own = [r for r in runs.values() if belongs(r["id"], folder)]
        own.sort(key=lambda r: (bool(r.get("running")), r["changed"]))
        matched.append(own[-1] if own else None)
    for i, (entry, run) in enumerate(zip(entries, matched)):
        item = {k: entry.get(k) for k in ("title", "text", "folder", "code", "note")}
        later = any(m and (m.get("running") or m["stats"]["games"]) for m in matched[i + 1:])
        spec = dict(entry.get("plan") or {})
        if entry.get("folder"):
            spec.update({k: v for k, v in prepared(root, entry["folder"]).items() if v is not None})
        if run and run["stats"]["games"] or run and run.get("running"):
            t = run.get("timing") or {}
            item.update(games=run["stats"]["games"], total_games=run.get("total"), start=t.get("started"),
                        at_latest=bool(run.get("sprt")))
            if run.get("running") or not (decided(run) or later):
                item["state"] = "läuft" if run.get("running") else "angehalten"
                pace = run.get("pace") or {}
                left = pace.get("remaining_minutes")
                # A rate from the first few games swings widely; until then earlier runs are the better guide.
                if (left is None or run["stats"]["games"] < 100) and run.get("total"):
                    minutes, _, basis = estimate(dict(spec, games=run["total"] - run["stats"]["games"]), references)
                    left, item["estimate"], item["basis"] = minutes, True, basis
                else:
                    item["basis"] = Msg("gemessenes Tempo: %s Partien je Minute (%s)",
                                        Dec("%s", pace.get("per_minute")), pace.get("basis"))
                item["remaining_minutes"] = left
            else:
                item.update(state="erledigt", remaining_minutes=0, at_latest=False, end=t.get("ended"))
                if t.get("started") and t.get("ended") and not t.get("resumed"):
                    item["total_minutes"] = (t["ended"] - t["started"]) / 60
                    item["basis"] = Msg("tatsächlich, aus dem Testordner")
                else:
                    item["basis"] = Msg("Dauer nicht erkennbar (unterbrochen oder ohne Zeitstempel)")
        elif entry.get("done"):
            item.update(state="erledigt", remaining_minutes=0, total_minutes=entry.get("actual_minutes"),
                        basis=Msg("von Hand als erledigt eingetragen"))
        elif later and not spec.get("games"):  # matches may change places; they leave a folder anyway
            item.update(state="vermutlich erledigt", remaining_minutes=0,
                        basis=Msg("ein späterer Test läuft schon; hier liegt kein Testordner vor"))
        else:
            item["state"] = "läuft" if measuring and spec.get("kind") == "bench" else "geplant"
            item["at_latest"] = bool(spec.get("sprt"))
            item["earliest"] = bool(entry.get("not_before"))
            item["total_games"] = spec.get("games")
            if spec.get("minutes"):
                minutes, guess, basis = spec["minutes"], True, Msg("Dauer nicht festgelegt, von Hand angesetzt")
            else:
                minutes, guess, basis = estimate(spec, references)
            item.update(total_minutes=minutes, remaining_minutes=minutes, estimate=guess,
                        basis=Msg("%s; %s", basis, entry["assumption"]) if entry.get("assumption") else basis)
        items.append(item)
    for t in tunings:
        if t["running"]:
            items.insert(0, {"title": Msg("Parameter-Abstimmung (SPSA) %s", t["id"].split("/")[-1]), "state": "läuft",
                             "text": Msg("Iteration %d von %d.", t["iteration"], t["total"]),
                             "remaining_minutes": t["remaining_minutes"], "estimate": True,
                             "basis": Msg("bisheriges Tempo der Abstimmung")})
    if not items:
        return None

    cursor, unknown = now, False
    for item in sorted(items, key=lambda x: x["state"] != "läuft"):
        left = item.get("remaining_minutes")
        if item["state"] in ("erledigt", "vermutlich erledigt"):
            continue
        if left is None:
            unknown = True
            continue
        if item["state"] == "geplant":
            item["start"] = None if unknown else round(cursor)
        cursor += 60 * left
        item["end"] = None if unknown else round(cursor)
        if item["state"] != "geplant" and item.get("start"):
            item["total_minutes"] = (cursor - item["start"]) / 60
    for item in items:
        for key in ("total_minutes", "remaining_minutes"):
            if item.get(key) is not None:
                item[key] = round(item[key])
    open_items = [x for x in items if x["state"] not in ("erledigt", "vermutlich erledigt")]
    total = {"items": len(open_items), "unknown": sum(x.get("remaining_minutes") is None for x in open_items),
             "remaining_minutes": sum(x.get("remaining_minutes") or 0 for x in open_items),
             "total_minutes": sum(x.get("total_minutes") or 0 for x in open_items),
             "end": None if unknown or not open_items else round(cursor),
             "at_latest": any(x.get("at_latest") for x in open_items),
             "estimate": any(x.get("estimate") for x in open_items)}
    return {"items": items, "total": total, "changed": queue.get("changed")}
