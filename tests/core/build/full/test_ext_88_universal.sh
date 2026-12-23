#!/bin/bash
# EXT-88 one program for all x86-64 processors: tools/universal-build.sh, choice of the engine at the start, SICE_CPU
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../lib/common.sh"
. "$TESTS_DIR/lib/build.sh"
B="$CHECKS/universal"; U="$B/sice"; Q="$(command -v qemu-x86_64 || command -v qemu-x86_64-static)"
CC="${CXX:-g++}"

section "EXT-88  normal build"
sice --cpu > "$TMP/o" 2>&1; ok "a normal build does not know --cpu (exit code $?)" test "$(grep -cE '^(x86-64-avx2|generic)$' "$TMP/o")" -eq 0

section "EXT-88  refused"
if command -v clang++ >/dev/null 2>&1; then
    out="$(CXX=clang++ sh "$PROJECT_DIR/tools/universal-build.sh" "$TMP/clang" 2>&1)"; eq "clang++: exit code" "$?" 1
    has "clang++: error message" "$out" '^error: '
else skip "clang++ is not installed"; fi

case "$OS $(uname -m)" in
    "Linux x86_64") ;;
    *) skip "EXT-88: the build needs Linux with x86-64"; finish ;;
esac
v="$("$CC" -dumpversion 2>/dev/null | cut -d. -f1)"
if "$CC" --version 2>/dev/null | grep -qi clang || [ "${v:-0}" -lt 12 ]; then skip "EXT-88: GCC 12 or newer is not installed"; finish; fi
AVX2=1; for f in avx2 bmi1 bmi2 fma f16c movbe; do grep -qw $f /proc/cpuinfo || AVX2=0; done
P=1; [ $AVX2 = 1 ] || { P=0; skip "training run (this processor has no AVX2)"; }

section "EXT-88  build"
if out="$(PGO=$P CHECK=$AVX2 JOBS=$JOBS CXX="$CC" sh "$PROJECT_DIR/tools/universal-build.sh" "$B" 2>&1)" && [ -x "$U" ]; then pass "tools/universal-build.sh"
else fail "tools/universal-build.sh" "$out"; finish; fi

section "EXT-88  choice at the start"
best=generic; [ $AVX2 = 1 ] && best=x86-64-avx2
out="$("$U" --cpu 2>&1)"; eq "--cpu: exit code" "$?" 0; eq "--cpu: exactly one line" "$out" "$best"
eq "SICE_CPU=generic" "$(SICE_CPU=generic "$U" --cpu)" generic
for x in x86-64-avx2 avx2 nonsense ""; do eq "SICE_CPU='$x' changes nothing" "$(SICE_CPU="$x" "$U" --cpu)" "$best"; done
eq "bench" "$(bench_of "$U")" "$BENCH_NODES"
eq "bench with SICE_CPU=generic" "$(SICE_CPU=generic bench_of "$U")" "$BENCH_NODES"
eq "same options as a normal build" "$(echo uci | "$U" --no-ini | grep '^option' | grep -v '^option name Personality ')" "$(echo uci | sice | grep '^option' | grep -v '^option name Personality ')"
eq "same version" "$("$U" --version | head -1)" "$(sice --version | head -1)"

section "EXT-88  other processors (qemu)"
if [ -z "$Q" ]; then skip "qemu-x86_64 is not installed"; else
    for c in "Nehalem generic" "SandyBridge generic" "Haswell x86-64-avx2"; do
        out="$("$Q" -cpu "${c% *}" "$U" --cpu 2>/dev/null)"; eq "${c% *}: --cpu" "$out" "${c#* }"
    done
    eq "Nehalem: perft 4" "$(nodes "$("$Q" -cpu Nehalem "$U" --no-ini perft 4 2>/dev/null)")" 197281
    eq "Nehalem with SICE_CPU=x86-64-avx2: still generic" "$(SICE_CPU=x86-64-avx2 "$Q" -cpu Nehalem "$U" --cpu 2>/dev/null)" generic
fi

section "EXT-88  speed"
# Compared with separate PGO builds. Best of five runs each in turn; other programs disturb this, hence a tolerance of 5 %.
if [ $P = 0 ]; then skip "speed compared with the separate builds (no training run)"; finish; fi
for a in x86-64-avx2 generic; do
    d="$CHECKS/universal-$a"
    if ! out="$(JOBS=$JOBS CXX="$CC" sh "$PROJECT_DIR/tools/pgo-build.sh" "$d" "-DSICE_ARCH=$a" 2>&1)"; then fail "tools/pgo-build.sh, $a" "$out"; continue; fi
    one=0; two=0; [ $a = generic ] && export SICE_CPU=generic
    for _ in 1 2 3 4 5; do
        n="$("$d/sice" --no-ini bench | awk '/^NPS:/ {print $2}')"; [ "${n:-0}" -gt "$one" ] && one=$n
        n="$("$U" --no-ini bench | awk '/^NPS:/ {print $2}')"; [ "${n:-0}" -gt "$two" ] && two=$n
    done
    unset SICE_CPU
    ok "$a: $two NPS, separate build $one NPS" test $((two * 100)) -ge $((one * 95))
done
finish
