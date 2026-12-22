#!/bin/bash
# SiCE - all long matches of the SPEC in one run: STR-07, NFR-05, NFR-10. About 8.5 hours with 4 games at a time.
#
# Usage: ./run_long_matches.sh [games at the same time, 4]
#        nohup caffeinate -i ./run_long_matches.sh > long.log 2>&1 &       (macOS, goes on without the terminal)
#
# The games are played in blocks of 200, each block starts from 100 other random openings of the set.
# Finished blocks are remembered in results/long/, a second start plays only what is missing.
# NFR-05 plays only against Arasan: the 1000 games of TIM-09 against Stockfish with UCI_Elo 2900 count for Stockfish.
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
C="${1:-4}"; L="$DIR/results/long"; BLOCK="${BLOCK:-200}"; BLOCKS="${BLOCKS:-5}"
mkdir -p "$L"

# block <name> <match> [run_match options] : BLOCKS times BLOCK games
block() {
    local name="$1" match="$2" i out; shift 2
    for i in $(seq 1 "$BLOCKS"); do
        [ -f "$L/$name.$i" ] && continue
        echo "$(date '+%H:%M') $name, block $i of $BLOCKS"
        out="$(python3 "$DIR/tools/run_match.py" "$match" --manager fastchess --tc 10+0.1 --games "$BLOCK" --concurrency "$C" \
            ${SICE_ENGINE:+--sice "$SICE_ENGINE"} "$@" 2>&1)"
        printf '%s\n' "$out" | sed -n '/^SiCE vs/p;/NOT USABLE/p;/ERROR/p;/exit code/p;/on time/p'
        printf '%s\n' "$out" | grep -q '^SiCE vs' && ! printf '%s\n' "$out" | grep -q 'NOT USABLE\|exit code' \
            && printf '%s\n' "$out" | sed -n 's/^Folder: //p' > "$L/$name.$i"
    done
}

echo "$(date '+%H:%M') STR-07"
SICE_STR07_DIR="$L/str07" bash "$DIR/../../features/strength/test_str07_elo_calibration.sh" "${STR07_GAMES:-200}" "$C"
block nfr05_arasan sice_vs_arasan --opponent-elo 2000
block nfr10_stockfish sice_vs_stockfish
block nfr10_arasan sice_vs_arasan

echo; echo "$(date '+%H:%M') Sums"
python3 - "$DIR" "$L" <<'P'
import glob, os, sys
sys.path.insert(0, sys.argv[1] + "/tools"); sys.dont_write_bytecode = True
from run_match import read_games, evaluate
for name, elo in (("nfr05_arasan", 2000), ("nfr10_stockfish", None), ("nfr10_arasan", None)):
    w = d = l = lost = 0
    for m in glob.glob(f"{sys.argv[2]}/{name}.[0-9]*"):
        for g in read_games(os.path.join(sys.argv[1], open(m).read().strip(), "games.pgn")):
            t = "time" in g.get("Termination", "").lower()
            if g["Result"] == "1/2-1/2": d += 1
            elif (g["Result"] == "1-0") == (g["White"] == "SiCE"): w += 1
            else: l += 1; lost += t
    n = w + d + l
    if not n: print(name, "no games"); continue
    s, x, lo, hi = evaluate(w, d, l)
    print(f"{name}: {n} games, +{w} ={d} -{l}, {100 * s:.1f} %, Elo {x:+.0f} (95 %: {lo:+.0f} to {hi:+.0f}), SiCE lost on time: {lost}"
          + (f", lower bound {elo + lo:.0f}, target {elo}: {'PASS' if n >= 1000 and elo + lo >= elo else 'FAIL' if n >= 1000 else 'too few games'}" if elo else ""))
P
