#!/bin/bash
# EXT-24 book from PGN
. "$(dirname "${BASH_SOURCE[0]}")/../../../lib/common.sh"

section "EXT-24  10 games 1. e4 e5 1-0 and 5 games 1. d4 d5 1/2-1/2"
{ for i in 1 2 3 4 5 6 7 8 9 10; do printf '[Event "a"]\n[Result "1-0"]\n\n1. e4 e5 1-0\n\n'; done
  for i in 1 2 3 4 5; do printf '[Event "b"]\n[Result "1/2-1/2"]\n\n1. d4 d5 1/2-1/2\n\n'; done; } > "$TMP/t.pgn"
# entries as "key move weight learn", moves as in the Polyglot format
dump() { python3 -c '
import struct, sys
d = open(sys.argv[1], "rb").read()
f = "abcdefgh"
for i in range(0, len(d), 16):
    k, m, w, l = struct.unpack(">QHHI", d[i:i + 16])
    print("%016x %s%d%s%d %d %d" % (k, f[m >> 6 & 7], (m >> 9 & 7) + 1, f[m & 7], (m >> 3 & 7) + 1, w, l))' "$1"; }
key() { uci "position startpos moves $1" d | sed -n 's/^Key: //p'; }
START=463b96181691fc9c; D4="$(key d2d4)"
sice makebook "$TMP/t.pgn" "$TMP/t.bin" min 1 > /dev/null; eq "exit code" "$?" "0"
want="$(printf '%s\n' "$START e2e4 20 0" "$START d2d4 5 0" "$D4 d7d5 5 0" | sort -s -k1,1)"
eq "entries, sorted by key and weight" "$(dump "$TMP/t.bin")" "$want"
sice makebook "$TMP/t.pgn" "$TMP/b.bin" min 1 side black > /dev/null
eq "side black" "$(dump "$TMP/b.bin")" "$D4 d7d5 5 0"
sice makebook "$TMP/gibtsnicht.pgn" "$TMP/x.bin" > "$TMP/o" 2>&1; eq "missing PGN file: exit code" "$?" "1"
has "missing PGN file: message" "$(cat "$TMP/o")" '^info string error: makebook: '
sice makebook "$TMP/t.pgn" "$TMP/x.bin" side red > /dev/null 2>&1; eq "side red: exit code" "$?" "2"
finish
