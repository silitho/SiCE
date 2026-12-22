#!/bin/bash
# EVL-02 list of terms, TOOL-03
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/common.sh"

section "EVL-02  exactly these terms"
out="$(sice eval)"
want="Material|Piece-square tables|Mobility|King safety|Pawn structure|Passed pawns|Tempo|Threats|Space|Pieces|Mating help|Complexity|Total"
got="$(printf '%s\n' "$out" | sed -n '2,/^Total/p' | sed -E 's/  +.*//' | tr '\n' '|')"
eq "terms" "${got%|}" "$want"
section "EVL-02  a position in which the term applies"
while IFS='|' read -r t fen; do
    out="$(sice eval "$fen")"
    ok "$t is not 0 ($(term "$out" "$t" mg)/$(term "$out" "$t" eg))" test "$(term "$out" "$t" mg)$(term "$out" "$t" eg)" != "00"
done <<'T'
Material|4k3/8/8/8/8/8/8/3RK3 w - - 0 1
Piece-square tables|rnbqkb1r/pppppppp/5n2/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1
Mobility|4k3/8/8/3N4/8/8/8/n3K3 w - - 0 1
King safety|r4rk1/5ppp/8/8/8/8/PP6/R3R1K1 w - - 0 1
Pawn structure|4k3/pp6/8/8/8/P7/P7/4K3 w - - 0 1
Passed pawns|4k3/8/3P4/8/8/8/8/4K3 w - - 0 1
Tempo|rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1
Threats|4k3/8/8/4n3/3Q4/8/8/4K3 w - - 0 1
Pieces|4k3/ppp5/8/8/8/8/8/3RK3 w - - 0 1
Mating help|8/8/8/4k3/8/8/8/3QK3 w - - 0 1
Complexity|4k3/pp6/8/8/8/P7/P7/4K3 w - - 0 1
T
finish
