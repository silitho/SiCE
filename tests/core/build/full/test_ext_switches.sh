#!/bin/bash
# EXT-01, EXT-02, EXT-04, EXT-58, EXT-60, EXT-66, EXT-70, EXT-91, EXT-92, EXT-93, EXT-94, EXT-96 techniques that can be switched in the code
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

# the node counts of older versions need their parameters, too (EXT-96)
old_bench() { nodes "$("$1" --no-ini --option "PersonalityFile=$DATA/params_0_3_67.txt" bench 2>&1)"; }

section "bench is reproducible"
a="$(bench_of "$ENGINE")"; eq "first run" "$a" "$BENCH_NODES"; eq "second run" "$(bench_of "$ENGINE")" "$a"

# the history bonus before 0.3.81 (EXT-26, ME-817), for node counts and measurements from before
former_bonus='s/depth \* depth \* 52, 3188/depth * depth * 16, 1600/'

# toggle <id> <switch> <state in the SPEC> : the switch has this state, and the other state changes bench
toggle() {
    local other=false; n=""; [ "$3" = false ] && other=true
    eq "$1 $2: state" "$(state "$2")" "$3"
    if variant "$2" $other "$2"; then
        n="$(bench_of "$PROG")"; ok "$1 $2 = $other builds and searches differently ($n nodes)" test -n "$n" -a "$n" != "$BENCH_NODES"
    else fail "$1 $2 = $other: build" "$CMAKE_OUT"; fi
}
section "EXT-01"; toggle EXT-01 NullMoveVerification true
section "EXT-02"; for s in CastlingExtension PassedPawnExtension LastCaptureExtension; do toggle EXT-02 $s true; done
section "EXT-04"; toggle EXT-04 TtPv true

section "EXT-02, EXT-04  changelog"
C="$PROJECT_DIR/docs/CHANGELOG.md"
if [ ! -f "$C" ]; then skip "node counts in docs/CHANGELOG.md: the file is not versioned and not in this folder"
else
    for id in "EXT-02 FR-91 ME-27" "EXT-04 FR-93 ME-29"; do
        # shellcheck disable=SC2086
        set -- $id
        n="$(awk -v a="$2" -v b="$3" '/^## /{ if (hit && node) n++; hit=node=0 } { if ($0 ~ a"([^0-9]|$)" || $0 ~ b"([^0-9]|$)") hit=1; if (/[Bb]ench/ && /[0-9][0-9][0-9][ .,]?[0-9][0-9][0-9]/) node=1 } END { if (hit && node) n++; print n+0 }' "$C")"
        ok "$1: a version entry names $2 or $3 and a node count of bench" test "$n" -ge 1
    done
fi

section "EXT-60"
for s in DoubleExtension RootFailHighReduction DynamicContempt LazyEval; do toggle EXT-60 $s true; done
for s in HistoryExtension RecaptureExtension FiftyMoveDamping; do toggle EXT-60 $s false; done
# works on the clock only, bench has a fixed depth
eq "EXT-60 FallingEvalTime: state" "$(state FallingEvalTime)" true
if variant FallingEvalTime false FallingEvalTime; then eq "EXT-60 FallingEvalTime = false: bench" "$(bench_of "$PROG")" "$BENCH_NODES"; else fail "EXT-60 FallingEvalTime: build" "$CMAKE_OUT"; fi
# bench 4630384 was the node count of 0.3.22; needs the history of the repository
old="$(cd "$PROJECT_DIR" && for c in $(git log --format=%H -- CMakeLists.txt 2>/dev/null); do
    git show "$c:CMakeLists.txt" 2>/dev/null | grep -q 'VERSION 0\.3\.22 ' && { echo "$c"; break; }; done)"
if [ -z "$old" ]; then skip "EXT-60 version 0.3.22: not in this copy of the repository"
else
    d="$CHECKS/switches/0.3.22"; rm -rf "$d/source"; mkdir -p "$d/source"
    (cd "$PROJECT_DIR" && git archive "$old") | tar x -C "$d/source"
    CMAKE_OUT="$(cmake -S "$d/source" -B "$d/build" -DCMAKE_BUILD_TYPE=Release 2>&1 && cmake --build "$d/build" --parallel "$JOBS" --target sice 2>&1)"
    eq "EXT-60 version 0.3.22: bench" "$(bench_of "$d/build/sice")" 4630384
fi

section "EXT-58"
all="CheckExtensionSeeSafe CaptureLmr TtCaptureReduction HistoryPruning"
for s in $all; do eq "EXT-58 $s: state" "$(state $s)" false; done
# shellcheck disable=SC2086
if PATCH="$former_bonus" variant EXT-58-base false && base="$(old_bench "$PROG")" && PATCH="$former_bonus" variant EXT-58-old true $all; then
    # the 17 % were measured before 0.3.68, so this part takes the parameters and the history bonus from before
    n="$(old_bench "$PROG")"; p=$((100 - 100 * n / base))
    ok "all four switches, old parameters: about 17 % fewer nodes ($n, $p %)" test $p -ge 12 -a $p -le 22
else fail "EXT-58, former history bonus: build" "$CMAKE_OUT"; fi
# shellcheck disable=SC2086
if variant EXT-58 true $all; then
    n="$(bench_of "$PROG")"; ok "all four switches, standard parameters: other search ($n nodes)" test -n "$n" -a "$n" != "$BENCH_NODES"
    py "$PROG" <<'P'
import sys
from uciclient import *
def depths(program):
    os.environ["SICE_ENGINE"] = program; e = Engine(); d = []
    for f in fens:
        e.send("ucinewgame"); _, _, ls = e.go("fen " + f, "nodes 800000", 60)
        last = infos(ls)[-1]; d.append(None if " mate " in last else int(value(last, "depth")))
    e.quit(); return d
std = os.environ["SICE_ENGINE"]
fens = wac(300)[::7]
p = [x for x in zip(depths(std), depths(sys.argv[1])) if None not in x]         # a found mate ends the search early
a, b = (sum(x) / len(p) for x in zip(*p))
check("the same 800000 nodes: higher mean depth", len(p) >= 15 and b > a, f"{a:.2f} -> {b:.2f}, {len(p)} positions")
P
else fail "EXT-58: build" "$CMAKE_OUT"; fi
section "EXT-92"; for s in FailHighBlend TtCutoffHistory LowPlyHistory HindsightDepth; do toggle EXT-92 $s false; done

section "EXT-91  ClosednessTerm"
cat > "$TMP/closed.py" <<'P'
import sys
from uciclient import *
P4 = ("N_CLOSED_MG", "N_CLOSED_EG", "R_CLOSED_MG", "R_CLOSED_EG")
def terms(e, fen, v):                                                            # Mg and Eg of Pieces, whole output
    for n, x in zip(P4, v): e.option(n, x)
    out = evaluate(e, fen); return *out["Pieces"][:2], out
def closed(fen):                                                                 # the formula of the SPEC
    b = [[None] * 8 for _ in range(8)]
    for r, row in enumerate(fen.split()[0].split("/")):
        f = 0
        for c in row:
            if c.isdigit(): f += int(c)
            else: b[r][f] = c; f += 1
    pawns = sum(c in ("P", "p") for r in b for c in r)
    pairs = sum(b[r][f] == "P" and b[r - 1][f] == "p" for r in range(1, 8) for f in range(8))
    openf = sum(all(b[r][f] not in ("P", "p") for r in range(8)) for f in range(8))
    a = fen.split()[0]
    return max(0, min(8, int((pawns + 3 * pairs - 4 * openf) / 3))), a.count("N") - a.count("n"), a.count("R") - a.count("r")
fens = [x for x in wac(300)] + ["4k3/8/8/8/8/8/8/N3K2R w - - 0 1", "4k3/8/p1p1p1p1/PpPpPpPp/1P1P1P1P/8/8/R3K1N1 w - - 0 1"]
off, v = sys.argv[1] == "off", (50, -40, 30, -20)
e = Engine()
if off:
    same = sum(terms(e, f, v)[2] == terms(e, f, (0, 0, 0, 0))[2] for f in fens)
    check("switched off: eval stays the same", same == len(fens), f"{same} of {len(fens)}")
else:
    bad, seen = [], set()
    for f in fens:
        a, b = terms(e, f, (0, 0, 0, 0)), terms(e, f, v); g, n, r = closed(f)
        want = ((g - 1) * (n * v[0] + r * v[2]), (g - 1) * (n * v[1] + r * v[3]))
        if n or r: seen.add(g)
        if (b[0] - a[0], b[1] - a[1]) != want: bad.append((f, g, want, b[0] - a[0], b[1] - a[1]))
    check("switched on: Pieces changes by the formula", not bad, f"{len(fens) - len(bad)} of {len(fens)}, {bad[:2]}")
    check("open and closed positions are among them", 0 in seen and max(seen) >= 6, str(sorted(seen)))
e.quit()
P
eq "state" "$(state ClosednessTerm)" false
hasnt "uci does not list the parameters" "$(uci uci)" "_CLOSED_"
py off < "$TMP/closed.py"
if variant ClosednessTerm true ClosednessTerm; then
    n="$(bench_of "$PROG")"; ok "ClosednessTerm = true builds and evaluates differently ($n nodes)" test -n "$n" -a "$n" != "$BENCH_NODES"
    SICE_ENGINE="$PROG" py on < "$TMP/closed.py"
else fail "ClosednessTerm = true: build" "$CMAKE_OUT"; fi

section "EXT-94"; toggle EXT-94 RookEndgames true

section "EXT-101"; toggle EXT-101 RookDraws true
if [ -n "$n" ]; then
    eq "EXT-101 off: bench of this version without RookDraws" "$n" 4087069
fi

section "EXT-96"; toggle EXT-96 MoreThreats true
[ -n "$n" ] && hasnt "MoreThreats = false: the parameters have no effect" \
    "$(for v in -100 200; do nodes "$("$PROG" --no-ini --option TH_HANG_MG=$v --option TH_RESTR_EG=$v bench 2>&1)"; done | grep -v "^$n\$")" "."

section "EXT-70"
corr="NonPawnCorrection MinorCorrection ContinuationCorrection"
for s in $corr; do toggle EXT-70 $s true; done
# the old node counts are from versions without lazy evaluation (ME-446)
# before ME-442 castling, passed pawns and the last capture lowered a double extension (EXT-60) to 1
lowered="$former_bonus"'
s/^( *)if \(extension == 0\) \{$/\1if (true) {/
s/if \(feature::CheckExtension && givesCheck/if (extension == 0 \&\& feature::CheckExtension \&\& givesCheck/'
if PATCH="$lowered" variant EXT-66 false RookDraws LazyEval; then eq "EXT-66 old parameters: bench as in 0.3.65 to 0.3.67" "$(old_bench "$PROG")" 4271467; else fail "EXT-66: build" "$CMAKE_OUT"; fi
# shellcheck disable=SC2086
if PATCH="$lowered" variant EXT-70 false $corr RookDraws LazyEval; then eq "EXT-70 all three off, old parameters: bench as in 0.3.64" "$(old_bench "$PROG")" 4483101; else fail "EXT-70: build" "$CMAKE_OUT"; fi
# shellcheck disable=SC2086
if PATCH="$lowered" variant EXT-70-94 false $corr RookEndgames RookDraws LazyEval; then eq "EXT-94 also off, old parameters: bench as in 0.3.63" "$(old_bench "$PROG")" 4491014; else fail "EXT-70, EXT-94: build" "$CMAKE_OUT"; fi

section "EXT-93  Lazy SMP"
smp="Breadcrumbs HelpersAllDepths SharedInstability"
for s in $smp; do eq "EXT-93 $s: state" "$(state $s)" false; done
# they work with more than one thread only, bench has one
# shellcheck disable=SC2086
if variant EXT-93 true $smp; then
    eq "all three switches: bench with one thread" "$(bench_of "$PROG")" "$BENCH_NODES"
    SICE_ENGINE="$PROG" py <<'P'
from uciclient import *
e = Engine({"Threads": 4})
for f in wac(300)[::60]:
    t, m, _ = e.go("fen " + f, "wtime 20000 btime 20000", 25)
    check("all three switches: a move with 4 threads and a clock", re.match(r"^[a-h][1-8][a-h][1-8]", str(m)), f"{m}, {t:.0f} ms" if m else "no move")
e.quit()
P
else fail "EXT-93: build" "$CMAKE_OUT"; fi
finish
