# tests/data

Test data for the acceptance tests (SPEC section 12, Anhang C).

| File | Content |
| :-- | :-- |
| `book_e4.bin` | Polyglot book with one entry: start position → `e2e4` (weight 1). For BOK-02, BOK-06, BOK-07. |
| `book_e4_a3.bin` | Polyglot book: start position → `e2e4` (weight 90) and `a2a3` (weight 10). For BOK-03 to BOK-05. |
| `wac.epd` | Win At Chess (WAC) tactic suite with 300 positions in EPD format with best move (bm) annotations. For SRC-04, NFR-04. |

Both books were written with python-chess (`chess.polyglot.zobrist_hash`, Polyglot move encoding,
entries sorted by key, learn field 0). Start position key: `0x463b96181691fc9c`.

wac.epd source: [Win At Chess](https://www.winthor.net/WAC/), SHA256: `9bfb7b42cf5bbc7f3d60ff767ca3be460e0ae4d9110ef9a71ddf0bd7071d4d46`
