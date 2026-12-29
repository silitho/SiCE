"""Messages when a test ends or goes wrong: shown on the page and on this computer.

A thread of the server looks once a minute. It reads what the page reads anyway and starts no engine."""

import json
import os
import subprocess
import sys
import threading
import time

import analysis
import sources
from i18n import Both, Msg

# AppleScript gets the text as an argument, so nothing in it is run as a script.
NOTIFY = ('on run argv', 'display notification (item 1 of argv) with title "SiCE-Tests"', 'end run')


def show(text):
    """A notification on this computer's screen; elsewhere than on macOS only the page shows the message."""
    if sys.platform != "darwin":
        return
    command = ["osascript"]
    for line in NOTIFY:
        command += ["-e", line]
    try:
        subprocess.run(command + [text], capture_output=True, timeout=60)
    except (OSError, subprocess.SubprocessError):
        pass


class Events:
    def __init__(self, matches, tunings, state_file=None):
        self.matches, self.tunings = matches, tunings
        self.state_file = state_file
        self.lock = threading.Lock()
        self.data = {"running": {}, "missing": [], "told": [], "messages": []}
        if state_file:
            try:
                with open(state_file, encoding="utf-8") as f:
                    self.data.update(json.load(f))
            except (OSError, ValueError):
                pass

    def messages(self):
        with self.lock:
            return [{"time": m["time"], "text": Both(m["text"], m.get("en", m["text"]))}
                    for m in self.data["messages"]]

    def title(self, key, folder):
        try:
            with open(os.path.join(folder, "run.json"), encoding="utf-8") as f:
                return json.load(f).get("title") or key
        except (OSError, ValueError):
            return key

    def outcome(self, folder):
        """What became of a match that no longer runs."""
        run = self.matches.make(folder, True)
        if not run:
            return Msg("läuft nicht mehr, ohne eine gespielte Partie (Absturz oder angehalten).")
        run.update()
        data = run.summary(None)
        s, p = data["stats"], data["sprt"] or {}
        figures = Msg(" %d %s%s.", s["games"], Msg("Partie") if s["games"] == 1 else Msg("Partien"),
                      "" if s.get("elo") is None else Msg(", %+.1f ± %.1f Elo", s["elo"], s["error"]))
        if p.get("llr") is not None and p["llr"] >= p["upper"]:
            return Msg("%s%s", Msg("ist beendet: angenommen."), figures)
        if p.get("llr") is not None and p["llr"] <= p["lower"]:
            return Msg("%s%s", Msg("ist beendet: abgelehnt."), figures)
        if data["total"] and s["games"] >= data["total"]:
            return Msg("%s%s", Msg("ist beendet: alle Partien gespielt."), figures)
        return Msg("%s%s", Msg("läuft nicht mehr, ohne Ergebnis (abgestürzt oder angehalten)."), figures)

    def problems(self, folder):
        """Kinds of games that ended badly, from the console output of a running match."""
        found = set()
        for name in ("output.txt", "match.log"):
            try:
                with open(os.path.join(folder, name), encoding="utf-8", errors="replace") as f:
                    for line in f:
                        m = sources.FINISHED.match(line.rstrip("\n"))
                        bad = m and analysis.problem(m.group(5))
                        if bad:
                            found.add(bad[0])
            except OSError:
                pass
        return found

    def check(self, processes):
        """One round; returns the new messages."""
        root = self.matches.root
        now = {os.path.relpath(f, root): f for f in sources.fastchess_processes(processes)
               if f.startswith(root + os.sep)}
        for t in self.tunings.state():
            if t["running"]:
                now["spsa:" + t["id"]] = None
        out = []
        before = self.data["running"]
        missing = []
        for key, folder in before.items():
            if key in now:
                continue
            if key not in self.data["missing"]:  # once more in a minute: a resume takes a moment
                now[key] = folder
                missing.append(key)
            elif folder:
                out.append(Msg("„%s“ %s", self.title(key, folder), self.outcome(folder)))
            else:
                out.append(Msg("Die Parameter-Abstimmung (%s) läuft nicht mehr.", key[5:]))
        words = {"crash": Msg("Abstürze"), "stall": Msg("Hänger"), "illegal": Msg("illegale Züge"),
                 "time": Msg("Zeitüberschreitungen")}
        for key, folder in now.items():
            if folder:
                for kind in sorted(self.problems(folder)):
                    if [key, kind] not in self.data["told"]:
                        self.data["told"].append([key, kind])
                        out.append(Msg("Achtung, „%s“ meldet %s.", self.title(key, folder), words[kind]))
        with self.lock:
            self.data["running"], self.data["missing"] = now, missing
            self.data["told"] = self.data["told"][-100:]
            self.data["messages"] = ([{"time": time.time(), "text": t, "en": t.english()} for t in out]
                                     + self.data["messages"])[:10]
        if self.state_file:
            try:
                with open(self.state_file, "w", encoding="utf-8") as f:
                    json.dump(self.data, f)
            except OSError:
                pass
        return out

    def watch(self, every=60):
        while True:
            try:
                processes = subprocess.run(["ps", "-axww", "-o", "etime=,command="], capture_output=True,
                                           text=True).stdout
                for text in self.check(processes):
                    show(text)
            except Exception as error:  # the page must live on
                print("Meldungen: %r" % error, file=sys.stderr, flush=True)
            time.sleep(every)

    def start(self):
        threading.Thread(target=self.watch, daemon=True).start()
