#!/bin/bash
# EXT-28 datagen and gradient tuning
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

T="${SICE_TUNER:-$(dirname "$ENGINE")/tuner}"
section "EXT-28  datagen"
sice datagen "$TMP/d.epd" 10 depth 5 > "$TMP/o" 2>&1; eq "exit code" "$?" "0"
has "message" "$(cat "$TMP/o")" '^info string datagen: wrote .* games 10 positions [0-9]+ time [0-9]+ ms'
n="$(wc -l < "$TMP/d.epd" | tr -d ' ')"
eq "all $n lines have the format of TUN-01 with ce" "$(grep -cE '^[^ ]+ [wb] [^ ]+ [^ ]+ [0-9]+ [0-9]+ c9 "(1-0|0-1|1/2-1/2)"; ce -?[0-9]+;$' "$TMP/d.epd")" "$n"
sice datagen "$TMP/d2.epd" 10 depth 5 > /dev/null 2>&1
ok "the same seed gives the same file" cmp -s "$TMP/d.epd" "$TMP/d2.epd"
sice datagen "$TMP/x.epd" x > /dev/null 2>&1; eq "datagen d.epd x: exit code" "$?" "2"
ok "scores of both signs" test "$(grep -c 'ce -' "$TMP/d.epd")" -gt 0 -a "$(grep -c 'ce [1-9]' "$TMP/d.epd")" -gt 0
section "EXT-28  datagen with threads and tablebases (FR-160)"
# gen <name> <programme options> -- <datagen arguments> : file $TMP/<name>.epd, messages $TMP/<name>.txt, RC
gen() { local f="$TMP/$1" o=(); shift; while [ "$1" != -- ]; do o+=("$1"); shift; done; shift
    LIMIT=300 sice ${o[@]+"${o[@]}"} datagen "$f.epd" "$@" > "$f.txt" 2>&1; RC=$?; }
tb() { sed -nE "s/^info string datagen: tablebase results ([0-9]+) \\(syzygy ([0-9]+), bitbases ([0-9]+)\\)\$/\\$2/p" "$TMP/$1.txt"; }
# few <file> <pieces> : positions with at most this many pieces, halfmove clock 0 and no castling right
few() { awk -v m="$2" '{b=$1; gsub(/[^A-Za-z]/, "", b)} length(b) <= m && $3 == "-" && $5 == 0 {n++} END {print n + 0}' "$TMP/$1.epd"; }
gen plain --option Bitbases=false -- 100 depth 3
eq "no tables: exit code" "$RC" 0; eq "no tables: tablebase results 0" "$(tb plain 1) $(tb plain 2) $(tb plain 3)" "0 0 0"
ok "the message comes directly before the last line" test "$(tail -2 "$TMP/plain.txt" | head -1 | cut -d' ' -f1-5)" = "info string datagen: tablebase results"
small="$(few plain 4)"; ok "no tables: positions with 4 pieces or fewer occur ($small)" test "$small" -gt 0
gen plain4 --option Bitbases=false -- 100 depth 3 threads 4; eq "threads 4: exit code" "$RC" 0
ok "threads 4: same file" cmp "$TMP/plain.epd" "$TMP/plain4.epd"
gen bad -- 1 depth 1 threads x; eq "threads x: exit code" "$RC" 2
gen bit -- 200 depth 3 threads 4; eq "bitbases: exit code" "$RC" 0
ok "bitbases: results ($(tb bit 3)), none by Syzygy" test "$(tb bit 3)" -gt 0 -a "$(tb bit 2)" = 0 -a "$(tb bit 1)" = "$(tb bit 3)"
# datagen does not use the bitbases for 4 pieces with pawns
eq "bitbases: no position with 3 pieces or 4 without pawns" "$(awk '{b=$1; gsub(/[^A-Za-z]/, "", b)} length(b) <= 3 || (length(b) == 4 && b !~ /[Pp]/) {n++} END {print n + 0}' "$TMP/bit.epd")" 0
if need_syzygy "datagen with Syzygy"; then
    max="$(ls "$SYZYGY" | sed -nE 's/^([KQRBNP]+)v([KQRBNP]+)\.rtbw$/\1\2/p' | awk '{if (length($1) > m) m = length($1)} END {print m}')"
    for t in 1 4; do gen syz$t --option Bitbases=false --option "SyzygyPath=$SYZYGY" -- 100 depth 3 threads $t; eq "Syzygy, threads $t: exit code" "$RC" 0; done
    ok "Syzygy: results ($(tb syz1 2)), none by bitbases" test "$(tb syz1 2)" -gt 0 -a "$(tb syz1 3)" = 0
    eq "Syzygy: no position with $max pieces or fewer, clock 0, no castling right" "$(few syz1 "$max")" 0
    ok "Syzygy: threads 4 gives the same file" cmp "$TMP/syz1.epd" "$TMP/syz4.epd"
    gen lim --option Bitbases=false --option "SyzygyPath=$SYZYGY" --option SyzygyProbeLimit=3 -- 100 depth 3 threads 4
    ok "SyzygyProbeLimit 3: positions with 4 pieces are back, none with 3" test "$(few lim 4)" -gt 0 -a "$(few lim 3)" = 0
    gen lim0 --option Bitbases=false --option "SyzygyPath=$SYZYGY" --option SyzygyProbeLimit=0 -- 100 depth 3 threads 4
    ok "SyzygyProbeLimit 0: same file as without tables" cmp "$TMP/lim0.epd" "$TMP/plain.epd"
fi

section "EXT-28  tuner --method adagrad"
if [ ! -x "$T" ]; then skip "no tuner next to SiCE (cmake --build build --target tuner)"; finish; fi
out="$("$T" --data "$TMP/d.epd" --out "$TMP/t.txt" --method adagrad --iterations 3 2>&1)"; eq "exit code" "$?" "0"
b="$(printf '%s\n' "$out" | sed -nE 's/^Error before[^0-9]*([0-9.]+).*/\1/p')"; a="$(printf '%s\n' "$out" | sed -nE 's/^Error after[^0-9]*([0-9.]+).*/\1/p')"
ok "error after ($a) <= before ($b)" awk "BEGIN{exit !(\"$a\" != \"\" && $a+0 <= $b+0)}"
hasnt "result loads without warning" "$(uci "$PF $TMP/t.txt" isready)" 'info string (warning|error)'
"$T" --data "$TMP/d.epd" --out "$TMP/x.txt" --method foo > /dev/null 2>&1; eq "--method foo: exit code" "$?" "2"

section "EXT-28  tuner --lambda"
# tune <out> [options] : OUT, RC, before and after
tune() {
    local f="$1"; shift
    OUT="$("$T" --data "${D:-$TMP/d.epd}" --out "$f" --method adagrad --iterations 3 "$@" 2>&1)"; RC=$?
    b="$(printf '%s\n' "$OUT" | sed -nE 's/^Error before[^0-9]*([0-9.]+).*/\1/p')"; a="$(printf '%s\n' "$OUT" | sed -nE 's/^Error after[^0-9]*([0-9.]+).*/\1/p')"
}
params() { grep -i '^setoption' "$1"; }
b0="$b"
tune "$TMP/l5.txt" --lambda 0.5; eq "0.5: exit code" "$RC" 0
ok "0.5: error after ($a) <= before ($b)" awk "BEGIN{exit !(\"$a\" != \"\" && $a+0 <= $b+0)}"
ok "0.5: the target is another one than the game result (error before $b, $b0 without)" test -n "$b" -a "$b" != "$b0"
has "0.5: message" "$OUT" "^Target: .* $n of $n positions with a search score"
tune "$TMP/l1.txt" --lambda 1; eq "1: exit code" "$RC" 0
ok "parameters found" test "$(params "$TMP/t.txt" | wc -l)" -gt 50
params "$TMP/t.txt" > "$TMP/p0"; params "$TMP/l1.txt" > "$TMP/p1"; ok "1: the same parameters as without --lambda" cmp -s "$TMP/p0" "$TMP/p1"
tune "$TMP/m.txt" --lambda 0.5 --method local --iterations 1 --params PawnValueMg; eq "0.5 with --method local: exit code" "$RC" 0
for x in 1.5 -0.1 abc; do tune "$TMP/x.txt" --lambda $x; eq "$x: exit code" "$RC" 2; done
sed -E 's/ ce -?[0-9]+;$//' "$TMP/d.epd" > "$TMP/noce.epd"
D="$TMP/noce.epd"; tune "$TMP/x.txt" --lambda 0.5; eq "0.5 with data without ce: exit code" "$RC" 1
tune "$TMP/x.txt"; eq "data without ce, no --lambda: exit code" "$RC" 0
# 4 invalid scores and the highest valid one
{ cat "$TMP/noce.epd"; i=0; for v in abc 12x "" 32768 32767; do i=$((i + 1)); sed -n "${i}p" "$TMP/noce.epd" | sed "s/\$/ ce $v;/"; done; } > "$TMP/bad.epd"
D="$TMP/bad.epd"; tune "$TMP/x.txt" --lambda 0.5
has "invalid ce: 4 lines are counted as invalid" "$OUT" '(^|[^0-9])4 (invalid|bad|skipped|lines)|(invalid|skipped)[^0-9]*4([^0-9]|$)'
has "only the valid ce counts" "$OUT" "^Target: .* 1 of $((n + 1)) positions with a search score"
finish
