"""Acceptance tests of the spectator page (SPEC WATCH-01 to WATCH-10), from outside: a made-up test
folder, the server as a program, its answers over HTTP. Prints one PASS or FAIL line per check.

usage: python3 watch_page_test.py <project folder> <work folder> [--serve]
--serve only builds the folder, starts the server, prints its address and waits (for the browser test)."""

import json
import os
import plistlib
import shutil
import signal
import socket
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request

# Everything that is specific to this project, so that the tests can be carried elsewhere.
SERVER = os.path.join("tools", "watch", "server.py")
NEW, BASE = "new", "base"  # the names tools/sprt/sprt.py gives the two programs
OTHER = ("Engine A 1.0", "Engine B")  # names of a hand-written match may hold spaces
BOT, BOT_ID = "Silitho", "silitho"
ACCEPTED, REJECTED, PLANNED, FINISHED = "angenommen", "abgelehnt", "geplant", "erledigt"

# Four games, two pairs: the new program wins two, draws one, loses one.
MOVES = "1. e4 {+0.30/12 0.100s} e5 {+0.50/12 0.200s, nps=1000000} 2. Nf3 {+0.40/14 0.100s} Nc6 {+0.10/12 0.200s} "
GAMES = [("1", NEW, BASE, "1-0"), ("1", BASE, NEW, "0-1"), ("2", NEW, BASE, "1/2-1/2"), ("2", BASE, NEW, "1-0")]


def pgn(games):
    out = ""
    for i, (rnd, white, black, result) in enumerate(games):
        out += ('[White "%s"]\n[Black "%s"]\n[Result "%s"]\n[Round "%s"]\n[Opening "Open Game"]\n'
                '[GameStartTime "2026-12-26T10:%02d:00 +0100"]\n[GameEndTime "2026-12-26T10:%02d:30 +0100"]\n\n'
                '%s%s\n\n' % (white, black, result, rnd, 3 * i, 3 * i + 2, MOVES, result))
    return out


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def config(rounds=50):
    return {"engines": [{"name": n, "limit": {"tc": {"time": 6000, "increment": 60}},
                         "options": [["Hash", "16"], ["Threads", "1"]]} for n in (NEW, BASE)],
            "rounds": rounds, "concurrency": 2, "opening": {"file": "/somewhere/openings.epd"},
            "draw": {"enabled": True}, "sprt": {"enabled": True, "elo0": 0, "elo1": 10, "alpha": 0.05, "beta": 0.05}}


def match(root, name, llr, title, games=GAMES, how="White wins by adjudication"):
    folder = os.path.join(root, "sprt", name)
    write(os.path.join(folder, "games.pgn"), pgn(games))
    log = "Indexing opening suite...\n"
    for i, (_, white, black, result) in enumerate(games):
        log += "Started game %d of 100 (%s vs %s)\n" % (i + 1, white, black)
        log += "Finished game %d (%s vs %s): %s {%s}\n" % (i + 1, white, black, result,
                                                           how if i == 0 else "Draw by adjudication")
    log += "Games: %d, Wins: 2, Losses: 1, Draws: 1\nLLR: %.2f (-101.0%%) (-2.94, 2.94)\n" % (len(games), llr)
    write(os.path.join(folder, "output.txt"), log)
    write(os.path.join(folder, "run.json"), json.dumps({"new": NEW, "base": BASE, "title": title, "text": title + " text"}))
    write(os.path.join(folder, "state.json"), json.dumps(config()))
    return folder


def build(work):
    root = os.path.join(work, "root")
    match(root, "good_1", 3.10, "Good change")
    match(root, "bad_1", -3.10, "Bad change", how="White loses on time")
    old = os.path.join(root, "old")  # the layout of a hand-written match script
    write(os.path.join(old, "match.pgn"), pgn([("1", OTHER[0], OTHER[1], "0-1"), ("1", OTHER[1], OTHER[0], "0-1")]))
    write(os.path.join(old, "match.log"), "Started game 1 of 2 (%s vs %s)\n"
          "Finished game 1 (%s vs %s): 0-1 {White loses on time}\n" % (OTHER + OTHER))
    prepared = os.path.join(root, "sprt", "next_1")  # as "sprt.py start --dry-run" leaves it
    write(os.path.join(prepared, "run.json"), json.dumps({"new": NEW, "base": BASE, "title": "Next change"}))
    write(os.path.join(prepared, "state.json"), json.dumps(config()))
    write(os.path.join(root, "tune", "spsa.log"),
          "".join("iteration %d/100: score +0.5  Margin=%s Depth=%d\n" % (i, v, i + 2)
                  for i, v in ((1, "90.0"), (2, "95.5"), (3, "101.0"))))
    start = {"id": "abcd1234", "initialFen": "startpos", "speed": "blitz", "rated": True,
             "clock": {"initial": 300000, "increment": 3000},
             "white": {"id": "alice", "name": "Alice", "rating": 2500},
             "black": {"id": BOT_ID, "name": BOT, "rating": 2600},
             "state": {"moves": "e2e4 e7e5", "wtime": 250000, "btime": 240000, "status": "started"}}
    stamp = time.strftime("%Y-%m-%d %H:%M:%S,000")
    info = "%s engine_wrapper (engine_wrapper.py:10) INFO %%s\n" % stamp
    write(os.path.join(root, "lichess", "lichess-bot", "lichess_bot_auto_logs", "lichess-bot.log"),
          "%s game DEBUG Initial state: %r\n" % (stamp, start)
          + info % "Source: Engine" + info % "Evaluation: 1.00" + info % "Depth: 20" + info % "Pv: 1... e5 2. Nf3")
    queue = os.path.join(work, "queue.json")
    write(queue, json.dumps({"items": [{"title": "By hand", "text": "No folder", "plan": {"minutes": 30}}]}))
    ordo = os.path.join(work, "ordo")  # stands in for Ordo: writes the list it is asked for with -c
    write(ordo, '#!/bin/sh\nwhile [ $# -gt 0 ]; do [ "$1" = "-c" ] && out="$2"; shift; done\n'
                'printf \'"PLAYER","RATING","ERROR","PLAYED","(%%)"\\n"A",0.0,"-",4,50.0\\n"B",-12.0,30.0,4,45.0\\n\' > "$out"\n')
    os.chmod(ordo, 0o755)
    for name in ("good_1", "bad_1"):
        folder = os.path.join(root, "sprt", name)
        info_ = json.load(open(os.path.join(folder, "run.json")))
        info_.update(new_rev={"commit": name[:1] * 7}, base_rev={"commit": "0" * 7})
        write(os.path.join(folder, "run.json"), json.dumps(info_))
    return root, queue, ordo


def snapshot(root):
    return sorted((os.path.relpath(os.path.join(d, f), root), os.path.getsize(os.path.join(d, f)),
                   os.path.getmtime(os.path.join(d, f))) for d, _, files in os.walk(root) for f in files)


def serve(project, root, queue, ordo):
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        port = s.getsockname()[1]
    args = [sys.executable, "-B", os.path.join(project, SERVER), "--root", root, "--port", str(port),
            "--queue", queue]
    if ordo:
        args += ["--ordo", ordo]
    process = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    base = "http://127.0.0.1:%d/" % port
    for _ in range(100):
        try:
            urllib.request.urlopen(base, timeout=2)
            return process, base
        except OSError:
            time.sleep(0.1)
    process.kill()
    raise SystemExit("FAIL WATCH-01 server does not answer: %s" % process.stdout.read().decode())


def check(name, condition, detail=""):
    print(("PASS " if condition else "FAIL ") + name + ("" if condition else " | " + str(detail)[:250]))


def get(base, path):
    try:
        with urllib.request.urlopen(base + path, timeout=20) as r:
            return r.status, dict(r.headers), r.read().decode()
    except urllib.error.HTTPError as e:
        return e.code, {}, ""


def state(base):
    return json.loads(get(base, "api/state")[2])


def more(project, work):
    """WATCH-12 to WATCH-15, each on its own small test folder."""
    root = os.path.join(work, "root2")
    match(root, "good_1", 3.10, "Good change")
    for name, result, fen in (("drawn", "1/2-1/2", "rnbqkbnr/pp1p1ppp/2p5/8/2P1p3/7P/PP1PPPP1/RNBQKBNR w KQkq - 0 5"),
                              ("onesided", "1-0", "r1bqkb1r/pp1npppp/2pp1n2/8/4P3/2N5/PPPP1PPP/R1BQKBNR w KQkq - 2 5")):
        folder = os.path.join(root, "sprt", name)
        write(os.path.join(folder, "games.pgn"), "".join(
            '[White "%s"]\n[Black "%s"]\n[Result "%s"]\n[FEN "%s"]\n[Round "%d"]\n\n%s\n\n'
            % (NEW, BASE, result, fen, i // 2, result) for i in range(4)))
        write(os.path.join(folder, "output.txt"), "")
    process, base = serve(project, root, os.path.join(work, "none.json"), None)
    try:
        balance = None
        for _ in range(60):
            balance = state(base).get("balance")
            if balance:
                break
            time.sleep(1)
        run = json.loads(get(base, "api/run?id=sprt/good_1")[2])
        use = run.get("clock_use", {})
        check("WATCH-12 time per move by move number", {e["engine"]: e["seconds"] for e in use.get("engines", [])}
              == {NEW: [0.15] + [None] * 5, BASE: [0.15] + [None] * 5} and use.get("phases", [""])[0] == "1–10", use)
        pairs = dict(run.get("breakdown", {}).get("pairs", []))
        check("WATCH-13 how the pairs ended", pairs == {"ein Programm gewann beide": 1, "ein Sieg, ein Remis": 1}, pairs)
        check("WATCH-13 almost only draws", [(r["draws"], r["games"]) for r in (balance or {}).get("drawish", [])]
              == [(4, 4)], balance)
        check("WATCH-13 one-sided", [(r["white"], r["games"]) for r in (balance or {}).get("onesided", [])]
              == [(4, 4)], balance)
        check("WATCH-13 every position has a name", balance and all(f["name"] for f in balance["families"]), balance)
    finally:
        process.kill()

    sys.path.insert(0, os.path.join(project, os.path.dirname(SERVER)))
    import events
    import sources
    import tuning
    root = os.path.realpath(os.path.join(work, "root3"))
    folder = match(root, "a", 0.5, "Watched change", how="Black disconnects")
    kept = os.path.join(work, "events.json")

    def watcher():
        return events.Events(sources.Matches(root), tuning.Tunings(root), kept)

    ps = "01:00 /x/fastchess -config file=%s\n" % os.path.join(folder, "state.json")
    w = watcher()
    first, again, gone_once = w.check(ps), w.check(ps), w.check("")
    w = watcher()  # the server was restarted
    gone, later = w.check(""), w.check("")
    check("WATCH-14 a crash is told once", len(first) == 1 and "Abstürze" in first[0] and again == [], [first, again])
    check("WATCH-14 not at the first look", gone_once == [], gone_once)
    check("WATCH-14 the end is told once, with the title",
          len(gone) == 1 and "Watched change" in gone[0] and later == [], [gone, later])
    check("WATCH-14 kept for the page", len(watcher().messages()) == 2, watcher().messages())
    import i18n
    said = [m["text"] for m in i18n.translate(watcher().messages(), "en")]
    check("WATCH-16 messages in English, also after a restart", len(said) == 2 and "no longer running" in said[0]
          and "Watched change" in said[0] and "crashes" in said[1], said)

    script = os.path.join(project, os.path.dirname(SERVER), "autostart.py")
    shown = subprocess.run([sys.executable, "-B", script, "show", "--root", root], capture_output=True)
    try:
        agent = plistlib.loads(shown.stdout)
    except Exception:
        agent = {}
    arguments = agent.get("ProgramArguments", [])
    check("WATCH-15 agent file", shown.returncode == 0 and agent.get("RunAtLoad") is True and len(arguments) == 4
          and arguments[1].endswith("server.py") and arguments[2:] == ["--root", root], agent)
    check("WATCH-15 needs the test folder",
          subprocess.run([sys.executable, "-B", script, "show"], capture_output=True).returncode == 2)


def tests(project, work):
    root, queue, ordo = build(work)
    before = snapshot(root)
    process, base = serve(project, root, queue, ordo)
    fake = None
    try:
        status, headers, page = get(base, "")
        check("WATCH-01 the page", status == 200 and "<html" in page)
        check("WATCH-01 nothing from other computers",
              "default-src 'self'" in headers.get("Content-Security-Policy", "") and "http://" not in page.replace(
                  "http://www.w3.org", "") and "https://" not in page)
        check("WATCH-01 unknown address", get(base, "nothing")[0] == 404)
        check("WATCH-01 no other files", get(base, "../server.py")[0] == 404)
        english = json.loads(get(base, "api/state?lang=en")[2])
        labels = {row[0] for r in english["runs"] for row in r["conditions"]}
        check("WATCH-16 conditions in English", "Time control" in labels and "Bedenkzeit" not in labels, labels)
        bases = [i.get("basis") for i in english["queue"]["items"]]
        check("WATCH-16 queue in English", "duration not fixed, set by hand" in bases, bases)
        for path in ("api/state", "api/state?lang=fr"):
            rows = {row[0] for r in json.loads(get(base, path)[2])["runs"] for row in r["conditions"]}
            check("WATCH-16 German otherwise: " + path, "Bedenkzeit" in rows and "Time control" not in rows, rows)
        kept = json.loads(get(base, "api/run?id=sprt/bad_1&lang=en")[2])["breakdown"]["how"]
        check("WATCH-16 endings in English", "Time forfeit" in [k for k, _ in kept], kept)
        sys.path.insert(0, os.path.join(project, os.path.dirname(SERVER)))
        import server
        check("WATCH-01 private addresses", all(server.local(a) for a in
              ("127.0.0.1", "192.168.1.5", "10.0.0.7", "172.16.3.4", "::1", "fe80::1%en0", "::ffff:192.168.1.5")))
        check("WATCH-01 public addresses", not any(server.local(a) for a in
              ("8.8.8.8", "93.184.216.34", "2606:4700::1111", "::ffff:8.8.8.8")))

        s = state(base)
        runs = {r["id"]: r for r in s["runs"]}
        check("WATCH-02 matches found", set(runs) == {"sprt/good_1", "sprt/bad_1", "old"}, list(runs))
        good = runs.get("sprt/good_1", {})
        st = good.get("stats", {})
        check("WATCH-02 games, wins, draws, losses",
              [st.get(k) for k in ("games", "wins", "draws", "losses")] == [4, 2, 1, 1], st)
        check("WATCH-02 pairs and draw ratio", st.get("pairs") == 2 and st.get("draw_ratio") == 25.0, st)
        # pair scores 1.0 and 0.25: mean 0.625 is 88.7 Elo
        check("WATCH-02 Elo from the pairs", st.get("elo") == 88.7 and st.get("error", 0) > 0 and "nelo" in st, st)
        sprt = good.get("sprt") or {}
        check("WATCH-02 SPRT bounds and LLR",
              [sprt.get(k) for k in ("elo0", "elo1", "lower", "upper", "llr")] == [0, 10, -2.94, 2.94, 3.1], sprt)
        cond = dict(good.get("conditions", []))
        check("WATCH-02 conditions", cond.get("Bedenkzeit") == "6 s + 0.06 s" and cond.get("Hash") == "16"
              and cond.get("Eröffnungen") == "openings.epd" and cond.get("Gleichzeitige Partien") == "2", cond)
        down = good.get("breakdown", {})
        check("WATCH-02 by colour and opening", sum(down.get("color", {}).get("white", [])) == 2
              and sum(down.get("color", {}).get("black", [])) == 2
              and (down.get("openings") or [{}])[0].get("name") == "Open Game", down)
        check("WATCH-02 game length", (down.get("length") or {}).get("mean") == 2, down.get("length"))
        check("WATCH-02 how games ended", sum(n for _, n in down.get("how", [])) == 4, down.get("how"))
        search = {e["engine"]: e for e in good.get("search", [])}
        check("WATCH-02 depth and speed per program",
              set(search) == {NEW, BASE} and all(e.get("depth") for e in search.values()), search)

        bad = runs.get("sprt/bad_1", {})
        problems = (bad.get("problems") or {}).get("list", [])
        check("WATCH-03 time forfeit counted for White",
              problems == [{"kind": "time", "engine": NEW, "count": 1}], problems)
        other = (runs.get("old", {}).get("problems") or {}).get("list", [])
        check("WATCH-03 program names with spaces", other == [{"kind": "time", "engine": OTHER[0], "count": 1}], other)
        check("WATCH-03 no warning without one", (good.get("problems") or {}).get("list") == [])

        game = json.loads(get(base, "api/game?run=sprt/good_1&n=0")[2])
        plies = game.get("plies", [])
        check("WATCH-04 replay", [p.get("san") for p in plies[1:]] == ["e4", "e5", "Nf3", "Nc6"], plies)
        check("WATCH-04 score from White's view, depth",
              len(plies) == 5 and plies[1].get("score") == 0.3 and plies[2].get("score") == -0.5
              and plies[2].get("depth") == 12, plies)
        status, headers, text = get(base, "api/pgn?run=sprt/good_1")
        check("WATCH-04 all games as PGN", status == 200 and "attachment" in headers.get("Content-Disposition", "")
              and text.count("[Result ") == 4)
        status, headers, text = get(base, "api/pgn?run=sprt/good_1&n=1")
        check("WATCH-04 one game as PGN", status == 200 and text.count("[Result ") == 1 and '[Result "0-1"]' in text, text)
        check("WATCH-04 unknown match or game", [get(base, p)[0] for p in
              ("api/pgn?run=no", "api/game?run=no&n=0", "api/game?run=sprt/good_1&n=9")] == [404, 404, 404])

        items = {i["title"]: i for i in (s.get("queue") or {}).get("items", [])}
        check("WATCH-06 prepared run is planned", items.get("Next change", {}).get("state") == PLANNED, items)
        check("WATCH-06 finished run is done", items.get("Good change", {}).get("state") == FINISHED, list(items))
        check("WATCH-06 text of the run", items.get("Good change", {}).get("text") == "Good change text")
        check("WATCH-06 entry from the JSON file", items.get("By hand", {}).get("total_minutes") == 30, items.get("By hand"))
        check("WATCH-06 estimate is marked", items.get("Next change", {}).get("remaining_minutes") is not None
              and items.get("Next change", {}).get("estimate") is True, items.get("Next change"))

        tuning = (s.get("tuning") or [{}])[0]
        params = {p["name"]: (p["start"], p["now"]) for p in tuning.get("params", [])}
        check("WATCH-07 iteration", (tuning.get("iteration"), tuning.get("total")) == (3, 100), tuning)
        check("WATCH-07 parameters", params == {"Margin": (90.0, 101.0), "Depth": (3.0, 5.0)}, params)

        verdicts = {r["id"]: r.get("verdict") for r in s.get("progress", [])}
        check("WATCH-08 accepted and rejected",
              verdicts == {"sprt/good_1": ACCEPTED, "sprt/bad_1": REJECTED}, verdicts)
        archive = [r["id"] for r in json.loads(get(base, "api/archive")[2])["runs"]]
        check("WATCH-08 archive holds every match", sorted(archive) == ["old", "sprt/bad_1", "sprt/good_1"], archive)

        rated = None
        for _ in range(20):
            rated = state(base).get("ratings")
            if rated:
                break
            time.sleep(1)
        check("WATCH-09 rating list from Ordo", rated and [(p["name"], p["rating"]) for p in rated["players"]]
              == [("A", 0.0), ("B", -12.0)], rated)

        bot = s.get("bot") or {}
        check("WATCH-10 current game", [p.get("san") for p in bot.get("plies", [])[1:]] == ["e4", "e5"], bot)
        check("WATCH-10 side and clocks", bot.get("sice") == "black" and (bot.get("clock") or {}).get("w") == 250
              and (bot.get("clock") or {}).get("b") == 240 and bot.get("over") is False, bot.get("clock"))
        check("WATCH-10 score from White's view", bot.get("curve") == [{"score": -1.0, "ply": 2}], bot.get("curve"))
        check("WATCH-01 test folder unchanged", snapshot(root) == before)

        import socket
        real, socket.getfqdn = socket.getfqdn, lambda *a: sys.exit("FAIL WATCH-01 name of the computer looked up")
        try:
            server.Server(("127.0.0.1", 0), server.BaseHTTPRequestHandler).server_close()
            check("WATCH-01 starts without looking up the computer's name", True)
        finally:
            socket.getfqdn = real
        import ratings
        one_sided = {("new", "old", "1-0"): 3, ("old", "new", "0-1"): 3}
        both = {("a", "b", "1-0"): 2, ("b", "a", "1-0"): 2}
        check("WATCH-09 only wins of one side give no list", len(ratings.largest_group(one_sided)) < 2)
        check("WATCH-09 a program without a finite rating is left out",
              ratings.largest_group({**both, ("a", "weak", "1-0"): 9}) == {"a", "b"})
        check("WATCH-09 draws count for both", ratings.largest_group({("a", "b", "1/2-1/2"): 1}) == {"a", "b"})

        hang = os.path.join(work, "hang")
        write(hang, "#!/bin/sh\nexec sleep 60\n")
        os.chmod(hang, 0o755)
        runner = ratings.Ratings(hang)
        worker = threading.Thread(target=lambda: runner.compute([os.path.join(root, "sprt", "good_1")]))
        worker.start()
        for _ in range(50):
            if runner.child:
                break
            time.sleep(0.1)
        runner.stop()
        worker.join(5)
        check("WATCH-09 Ordo ends with the server", runner.child is not None and runner.child.poll() is not None)

        # WATCH-05: a match that is being played. A stand-in process looks like fastchess to ps.
        live = match(root, "live_1", 0.5, "Running change", games=GAMES[:2])
        clock = time.strftime("%H:%M:%S.000")
        log = "[TRACE] [%s] <aa> fastchess --- Game 3 between %s and %s starting\n" % (clock, NEW, BASE)
        engine = "[Engine] [%s] <aa> %%s %%s %%s\n" % clock
        log += engine % (NEW, "<---", "position startpos moves e2e4 e7e5")
        log += engine % (NEW, "<---", "go wtime 5000 btime 4000 winc 60 binc 60")
        log += engine % (NEW, "--->", "info depth 9 score cp 25 nodes 5000 nps 900000 pv g1f3 b8c6")
        write(os.path.join(live, "fastchess.log"), log)
        with open(os.path.join(live, "output.txt"), "a", encoding="utf-8") as f:
            f.write("Started game 3 of 100 (%s vs %s)\n" % (NEW, BASE))
        fake = subprocess.Popen(["bash", "-c", 'exec -a fastchess bash -c "sleep 120; true" fastchess -config "file=$1"',
                                 "x", os.path.join(os.path.realpath(live), "state.json")],
                                start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        process.kill()
        process, base = serve(project, root, queue, None)
        time.sleep(0.5)
        s = state(base)
        run = next((r for r in s["runs"] if r["id"] == "sprt/live_1"), {})
        game = (run.get("live") or [{}])[0]
        check("WATCH-05 running match", run.get("running") is True and game.get("number") == 3, run.get("live"))
        check("WATCH-05 position and last move", str(game.get("fen", "")).startswith(
            "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w") and game.get("san") == "e5", game)
        check("WATCH-05 clocks", (game.get("clock") or {}).get("w") == 5 and (game.get("clock") or {}).get("b") == 4, game)
        white = (game.get("search") or {}).get("w", {})
        check("WATCH-05 score, depth, speed, variation", white.get("score") == 0.25 and white.get("depth") == 9
              and white.get("nps") == 900000 and white.get("pv") == "2. Nf3 Nc6", white)
        check("WATCH-06 running match in the queue", any(
            i["title"] == "Running change" and i["state"] == "läuft" for i in s["queue"]["items"]))
        check("WATCH-09 without Ordo no list, the rest stays",
              (s.get("ratings") is None or shutil.which("ordo") is not None) and len(s["runs"]) >= 3)
        os.remove(os.path.join(live, "fastchess.log"))
        process.kill()
        process, base = serve(project, root, queue, None)
        time.sleep(0.5)
        run = next((r for r in state(base)["runs"] if r["id"] == "sprt/live_1"), {})
        game = (run.get("live") or [{}])[0]
        check("WATCH-05 without a log only the games",
              (game.get("number"), game.get("white"), "fen" in game) == (3, NEW, False), run.get("live"))
    finally:
        process.kill()
        if fake:
            os.killpg(fake.pid, signal.SIGKILL)  # the shell and its sleep


if __name__ == "__main__":
    project, work = sys.argv[1], sys.argv[2]
    if "--serve" in sys.argv:
        process, base = serve(project, *build(work))
        print(base, flush=True)
        try:
            sys.stdin.read()  # until the caller closes it
        finally:
            process.kill()
    else:
        tests(project, work)
        more(project, work)
