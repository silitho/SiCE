"""What this computer is busy with. One `ps` call, nothing else is run against it."""

import os
import re
import subprocess
import time
from i18n import Msg


def _sysctl(name):
    try:
        return int(subprocess.run(["sysctl", "-n", name], capture_output=True, text=True, timeout=5).stdout)
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return None


FAST, SLOW = _sysctl("hw.perflevel0.physicalcpu"), _sysctl("hw.perflevel1.physicalcpu")
MEMORY = _sysctl("hw.memsize")


def memory_used():
    """Bytes in use: active, wired and compressed pages (macOS)."""
    try:
        out = subprocess.run(["vm_stat"], capture_output=True, text=True, timeout=5).stdout
        size = int(re.search(r"page size of (\d+)", out).group(1))
        return size * sum(int(re.search(r"%s:\s+(\d+)" % key, out).group(1))
                          for key in ("Pages active", "Pages wired down", "Pages occupied by compressor"))
    except (OSError, AttributeError, subprocess.TimeoutExpired):
        return None


def processes():
    """[(process id, CPU seconds used so far, command line)]"""
    out = subprocess.run(["ps", "-axww", "-o", "pid=,time=,command="], capture_output=True, text=True).stdout
    found = []
    for line in out.splitlines():
        parts = line.split(None, 2)
        if len(parts) == 3:
            try:
                clock = [float(x.replace(",", ".")) for x in re.split("[-:]", parts[1])]
                seconds = sum(v * f for v, f in zip(reversed(clock), (1, 60, 3600, 86400)))
                found.append((int(parts[0]), seconds, parts[2]))
            except ValueError:
                pass
    return found


class Load:
    """CPU share since the last look, from the used CPU time. The %cpu of ps misses search threads."""

    def __init__(self):
        self.last, self.shares, self.span = None, {}, None

    def update(self, found):
        now = time.monotonic()
        current = {pid: seconds for pid, seconds, _ in found}
        if self.last is None:
            self.last = (now, current)
        elif now - self.last[0] >= 5:
            span, before = now - self.last[0], self.last[1]
            self.shares = {pid: max(0.0, s - before[pid]) * 100 / span for pid, s in current.items() if pid in before}
            self.span, self.last = span, (now, current)


def measuring(found):
    """A speed measurement we can recognise: SiCE started with the bench command."""
    return any(re.match(r"\S*sice\S* (\S+ )*bench\b", command) for _, _, command in found)


LOAD = Load()


def state(found):
    LOAD.update(found)
    groups = {Msg("Testpartien (Engines und fastchess)"): 0.0, Msg("Lichess-Bot"): 0.0, Msg("Zuschauerseite"): 0.0,
              Msg("Alles andere"): 0.0}
    for pid, _, command in found:
        cpu = LOAD.shares.get(pid, 0.0)
        program = command.split(" ")[0]
        if "/lichess/" in command:
            key = "Lichess-Bot"
        elif re.search(r"(fastchess|sice[\w.-]*)$", program):
            key = "Testpartien (Engines und fastchess)"
        elif "tools/watch/server.py" in command:
            key = "Zuschauerseite"
        else:
            key = "Alles andere"
        groups[key] += cpu
    load = os.getloadavg()
    return {"load": [round(x, 2) for x in load], "cores": {"fast": FAST, "slow": SLOW, "all": os.cpu_count()},
            "memory": {"total": MEMORY, "used": memory_used()},
            "cpu": [{"what": k, "percent": round(v)} for k, v in groups.items()] if LOAD.span else None,
            "cpu_seconds": round(LOAD.span) if LOAD.span else None,
            "measuring": measuring(found)}
