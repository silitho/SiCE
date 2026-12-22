#!/bin/bash
# EXT-78 command speedtest (FR-161). The value of Speedup depends on the load of the machine, NFR-08 has its own test.
. "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# check_run <text> <output> <threads> <Hash MB> <seconds> : all lines of one speedtest
check_run() {
    local what="$1" t="$3" o; o="$(printf '%s\n' "$2" | sed -n '/^Speedtest: /,/^NPS: /p')"
    has "$what: head line" "$(printf '%s\n' "$o" | head -1)" "^Speedtest: [0-9]+ positions, $5 s per run, Hash $4 MB\$"
    local n1 n2 row='^Threads [0-9]+: Nodes [0-9]+  Time [0-9]+  NPS [0-9]+$' want=1
    [ "$t" -gt 1 ] && want="1 $t"
    eq "$what: runs with threads" "$(printf '%s\n' "$o" | grep -E "$row" | sed -E 's/^Threads ([0-9]+):.*/\1/' | paste -sd' ' -)" "$want"
    n1="$(printf '%s\n' "$o" | sed -nE 's/^Threads 1: .*NPS ([0-9]+)$/\1/p')"; n2="$(printf '%s\n' "$o" | sed -nE "s/^Threads $t: .*NPS ([0-9]+)\$/\1/p")"
    ok "$what: NPS = nodes / time, each run about $5 s" awk -v s="$5" '
        /^Threads [0-9]+: /{n = $4; t = $6; v = $8; k++; if (t < 800 * s || t > 1300 * s || v < 0.99 * n * 1000 / t || v > 1.01 * n * 1000 / t) bad = 1}
        END {exit bad || !k}' <(printf '%s\n' "$o")
    if [ "$t" -gt 1 ]; then
        local s; s="$(printf '%s\n' "$o" | sed -nE 's/^Speedup: ([0-9]+\.[0-9]{2})$/\1/p')"
        ok "$what: Speedup $s = $n2 / $n1" awk "BEGIN {d = \"$s\" - $n2 / $n1; exit !(\"$s\" != \"\" && d < 0.011 && d > -0.011)}"
        hasnt "$what: no note" "$o" '^Note:'
    else
        has "$what: note instead of Speedup" "$o" '^Note: Threads = 1'; hasnt "$what: no Speedup" "$o" '^Speedup:'
    fi
    eq "$what: last line" "$(printf '%s\n' "$o" | tail -1)" "NPS: $n2"
    ok "$what: NPS > 0" test "${n2:-0}" -gt 0
}

section "EXT-78  command line"
out="$(sice --threads 2 speedtest 1 2>&1)"; eq "exit code" "$?" 0; check_run "2 threads" "$out" 2 256 1
eq "NPS is the last line of the output" "$(printf '%s\n' "$out" | tail -1 | cut -d' ' -f1)" "NPS:"
out="$(sice speedtest 1 2>&1)"; eq "exit code" "$?" 0; check_run "1 thread" "$out" 1 256 1; full="$(printf '%s\n' "$out" | sed -n 's/^NPS: //p')"
eq "as many positions as bench" "$(printf '%s\n' "$out" | sed -nE 's/^Speedtest: ([0-9]+) .*/\1/p')" "$(sice bench 2>&1 | grep -c '^Position ')"
has "Hash 512" "$(sice --hash 512 speedtest 1 2>&1)" '^Speedtest: .*, Hash 512 MB$'
has "seconds per run" "$(sice speedtest 2 2>&1)" '^Speedtest: .*, 2 s per run, '
for a in 0 abc "5 5" 3601 -1; do
    # shellcheck disable=SC2086
    out="$(sice speedtest $a 2>&1)"; eq "speedtest $a: exit code" "$?" 2; has "speedtest $a: message" "$out" '^info string error: usage: speedtest '
done

section "EXT-78  UCI and console"
out="$(uci "setoption name Threads value 2" "speedtest 1" bench)"; check_run "UCI" "$out" 2 256 1
eq "bench afterwards in the same session" "$(nodes "$out")" "$BENCH_NODES"
out="$(con "speedtest 1" bench)"; check_run "console" "$out" 1 256 1; eq "bench afterwards in the console" "$(nodes "$out")" "$BENCH_NODES"
has "UCI: speedtest 0" "$(uci "speedtest 0")" '^info string error: usage: speedtest '
# UCI_Elo 1200 plays with a few dozen nodes per second.
weak="$(uci "setoption name UCI_LimitStrength value true" "setoption name UCI_Elo value 1200" "speedtest 1" | sed -n 's/^NPS: //p')"
ok "full strength also with UCI_LimitStrength (NPS $weak, without $full)" test "${weak:-0}" -gt $((full / 3))
has "bench with 2 threads names speedtest" "$(uci "setoption name Threads value 2" bench)" '^Note: bench always searches with 1 thread.*speedtest'
finish
