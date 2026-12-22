#!/bin/bash
# SiCE - random FEN lines for robustness tests: both kings, any other pieces, mostly illegal positions.
# Usage: generate_random_fen.sh [count, 1000]
exec python3 - "${1:-1000}" <<'P'
import random, sys
for _ in range(int(sys.argv[1])):
    b = [random.choice("QRBNPqrbnp") if random.random() < 0.35 else "1" for _ in range(64)]
    w, k = random.sample(range(64), 2); b[w], b[k] = "K", "k"
    rows = "/".join("".join(b[i:i + 8]) for i in range(0, 64, 8))
    for n in range(8, 1, -1): rows = rows.replace("1" * n, str(n))
    print(rows, random.choice("wb"), random.choice(["-", "-", "-", "KQkq"]), "-", random.randrange(100), random.randrange(1, 51))
P
