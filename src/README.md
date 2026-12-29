# src/

Engine sources by layer (see README.md for the layer model).

| Layer | Files |
| :---- | :---- |
| 1 Control | `main.cpp`, `uci.cpp/.h`, `xboard.cpp`, `cli.cpp`, `pgngame.cpp`, `options.cpp/.h`, `output.cpp/.h`, `profile_parser.cpp/.h`, `timeman.cpp/.h`, `taunt.cpp/.h`, `textencoding.cpp/.h` (UTF-8 paths and input on Windows) |
| 2/3 Board and move generation | `position.cpp/.h` (wrapper around chess-library, incremental piece-square sums), `movepick.cpp/.h` (move ordering) |
| 4 Search | `search.cpp/.h`, `tt.cpp/.h`, `mcts.cpp`, `matesolver.cpp/.h`, `tune.h`, `nativethread.cpp/.h`, `sysmem.cpp/.h` |
| 5 Evaluation | `evaluate.cpp/.h`, `params.cpp/.h`, `rodent_tables.h`, `bitbase.cpp/.h`, `syzygy.cpp/.h`, `fathom.cpp` |
| Tools | `book.cpp/.h`, `booklearn.cpp/.h`, `bookmaker.cpp`, `poslearn.cpp/.h`, `annotate.cpp`, `datagen.cpp`, `endgame.cpp/.h`, `explain.cpp/.h`, `fingerprint.cpp`, `gamelevel.cpp`, `hint.cpp/.h`, `montecarlo.cpp`, `openings.cpp/.h`, `openings_data.h` (generated), `tools.cpp/.h`, `language.h`, `pgnplayer.cpp/.h`, `playerstyle.cpp`, `style.cpp/.h`, `online.cpp/.h` (optional, `SICE_ONLINE`) |

`windows/` holds the resource file and manifest of `sice.exe`.

The Texel tuner is a separate program in `tools/tuner/`.
