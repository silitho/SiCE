#!/bin/bash
# NFR-06 memory
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

section "NFR-06  at most Hash + 64 MB"
py <<'P'
import subprocess
from uciclient import *
# On macOS the memory of a freed hash table can stay with the process and counts here.
for mb in (16, 64, 256):
    e = Engine({"Hash": mb}); top = 0
    e.send("position startpos"); e.send("go movetime 4000")
    for _ in range(7):
        time.sleep(0.5)
        top = max(top, int(subprocess.run(["ps", "-o", "rss=", "-p", str(e.p.pid)], capture_output=True, text=True).stdout or 0) // 1024)
    e.wait("^bestmove", 10); e.quit()
    check(f"Hash {mb}: at most {mb + 64} MB", 0 < top <= mb + 64, f"{top} MB")
P
finish
