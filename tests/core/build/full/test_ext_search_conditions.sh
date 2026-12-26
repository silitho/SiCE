#!/bin/bash
# EXT-58, EXT-60, EXT-65 conditions of search techniques that bench alone does not show
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"

# condition <id> <switch> <condition in the code> <words of the SPEC>
# With the switch on, the search must be the same whether or not the condition of the SPEC is asked for once more.
last=""; a=""
condition() {
    section "$1  $2: $4"
    local b
    if [ "$last" != "$2" ]; then
        if variant "$2" true "$2"; then last="$2"; a="$(bench_of "$PROG")"; else fail "$2 = true: build" "$CMAKE_OUT"; return; fi
        ok "$2 = true searches differently ($a nodes)" test -n "$a" -a "$a" != "$BENCH_NODES"
    fi
    if PATCH="s/feature::$2 /feature::$2 \&\& ($3) /" variant "$2-condition" true "$2"; then b="$(bench_of "$PROG")"
    else fail "$2 with the condition: build" "$CMAKE_OUT"; return; fi
    eq "$2: the condition \"$4\" changes nothing" "$b" "$a"
}
condition EXT-58 HistoryPruning "!inCheck" "nicht im Schach"
condition EXT-65 CounterMovePruning "!inCheck" "nicht im Schach"
condition EXT-65 CounterMovePruning "!PV" "außerhalb der PV"

section "EXT-60  DoubleExtension: a singular move extended by 2 keeps the 2"
# The copy sets the 2 once more after all other extensions, which must change nothing.
if PATCH='s/^( *)int extension = 0;/\1int extension = 0; bool twice = false;/
s/extension = 2;/{ extension = 2; twice = true; }/
s/^( *)const int newDepth = depth - 1 \+ extension;/\1if (twice) extension = 2;\
&/' variant DoubleExtension-kept true DoubleExtension; then
    ok "the copy has all three changes" test "$(grep -cE "bool twice|twice = true|if .twice" "$CHECKS/switches/DoubleExtension-kept/source/src/search.cpp")" = 3
    eq "bench" "$(bench_of "$PROG")" "$(bench_of "$ENGINE")"
else fail "DoubleExtension: build" "$CMAKE_OUT"; fi
finish
