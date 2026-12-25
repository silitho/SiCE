# Third-party code

SiCE (GPL-3) vendors the following MIT-licensed libraries. Both are pinned to a fixed commit;
update only deliberately and record the new commit here and in `docs/CHANGELOG.md`.

| Library | Path | Upstream | Pinned commit | Commit date | License |
| :-- | :-- | :-- | :-- | :-- | :-- |
| chess-library (Disservin) | `include/chess-library/chess.hpp` | https://github.com/Disservin/chess-library | `e6ef6b7a54a38534864f4cdafe8354162cd3e23e` | 2026-11-25 | MIT (`include/chess-library/LICENSE`) |
| Fathom (Jon Dart) | `external/fathom/` (`tbprobe.c`, `tbprobe.h`, `tbchess.c`, `tbconfig.h`, `stdendian.h`) | https://github.com/jdart1/Fathom | `c9c6fef0dddc05d2e242c183acf5833149ab676d` | 2025-12-23 | MIT (`external/fathom/LICENSE`) |

Files are copied unchanged from the upstream commit. Fathom is compiled as C++ (supported upstream)
so that the same sources build with Clang, GCC and MSVC.

## Windows packages: MinGW-w64 runtime

The published Windows program is built with MinGW-w64 and statically linked against its runtime and
winpthreads. Their notices are in `external/mingw-w64/` (unchanged from
https://github.com/mingw-w64/mingw-w64) and must accompany the program. The GCC runtime libraries
(libstdc++, libgcc) are GPL-3 with the GCC Runtime Library Exception.

All release packages contain these license texts in the folder `licenses/`.

## Linux ARM64 package: static runtime

The published program for Linux on ARM64 is statically linked against the GNU C Library of Ubuntu
24.04 (LGPL 2.1 or later, source at https://sourceware.org/glibc/) and the GCC runtime libraries
(GPL-3 with the GCC Runtime Library Exception). The complete source code of SiCE is public, so the
program can be relinked with a changed library.

## Browser version: Emscripten

SiCE on the page https://silitho.github.io/SiCE/play.html is built with Emscripten 7.0.5 and contains
parts of its runtime, of musl (both MIT) and of the LLVM libraries libc++, libc++abi, libunwind and
compiler-rt (Apache 2.0 with LLVM exception). Their notices are in `external/emscripten/` (unchanged
from https://github.com/emscripten-core/emscripten). The website publishes all licenses of the browser
version in `engine/licenses.txt`.

## Optional: libcurl (system library)

Builds with `-DSICE_ONLINE=ON` link the system libcurl (curl license, MIT-style,
https://curl.se/docs/copyright.html) for the optional online services. libcurl is not vendored
and not part of the standard build.

## Online services (optional, not bundled)

The optional online services query chessdb.cn (https://www.chessdb.cn/cloudbookc_api_en.html) and
the Lichess tablebase API (https://tablebase.lichess.ovh, Lichess terms of service
https://lichess.org/terms-of-service). No data of these services is shipped with SiCE.

## Rodent IV (GPL-3)

SiCE takes evaluation data and personality files from Rodent IV. Rodent IV is licensed under the
GNU General Public License v3, the same license as SiCE (full text in [`LICENSE`](LICENSE)).

| Source | Used in | Upstream | Pinned commit | License |
| :-- | :-- | :-- | :-- | :-- |
| Rodent IV (Copyright (C) 2009-2011 Pablo Vazquez, 2011-2019 Pawel Koziol, 2020 Bernhard C. Maerz) | `src/rodent_tables.h` (tables from `sources/src/eval.h`), `src/params.h`/`src/params.cpp` (parameter names and ranges; the defaults are Rodent's values Texel-tuned on SiCE self-play games since 0.3.23 and fitted to Stockfish scores since 0.3.68), `src/evaluate.cpp` (evaluation terms from `eval.cpp`, `eval_pawn.cpp`, `eval_patterns.cpp` and `eval_draw.cpp`), `profiles/` (personality files from `personalities/`, unchanged; `basic.ini` without the alias `Classicist`, whose file is missing in Rodent IV) | https://github.com/nescitus/rodent-iv | `5760f47` | GPL-3 |

Deviations from the Rodent IV code are listed in `docs/CHANGELOG.md` (ME-13) and at the top of `src/evaluate.cpp`.

## Opening names (CC0)

| Data | Path | Upstream | Pinned commit | License |
| :-- | :-- | :-- | :-- | :-- |
| Chess opening names of Lichess, 3865 entries | `src/openings_data.h` (written by `tools/openings/make_openings.py`) | https://github.com/lichess-org/chess-openings | `48a8c0e733facfdc9a3723fe882e51ec28014074` | CC0 1.0 |

## Test data

| Data | Path | Upstream | Pinned commit | License |
| :-- | :-- | :-- | :-- | :-- |
| Win At Chess (Fred Reinfeld, 1958), revised EPD `wacnew.epd` | `tests/data/wac.epd` (unchanged, SHA-256 `9bfb7b42…7071d4d46`) | https://github.com/jdart1/arasan-chess (`tests/wacnew.epd`) | `376d4741e12bf292fe1fcedeac56986a867ba728` | MIT (Arasan, Jon Dart) |
