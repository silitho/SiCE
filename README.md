# SiCE

SiCE is a classical UCI chess engine written in C++17 for macOS, Linux and Windows.
Its evaluation is handwritten and uses no neural network. It plays at full strength by default and can be tuned
to a more human-like style with Rodent personality profiles.
It combines proven open-source building blocks with its
own search and evaluation.

**Strength:** 3003 on the `UCI_Elo` scale of Stockfish 19 (range 2986 to 3021, version 0.3.64, 1000 games at
10 s + 0.1 s). This is our own measurement, not a rating from a list such as CCRL.

**Website:** [silitho.github.io/SiCE](https://silitho.github.io/SiCE/)

**Play now:** [against SiCE in your browser](https://silitho.github.io/SiCE/play.html), with nothing to install,
with hints, an analysis of your game and your record against each opponent

**Watch:** [the current game of the SiCE bot](https://silitho.github.io/SiCE/live.html), live from Lichess

**Community:** [Discord](https://discord.gg/cTgZWJwtKd) · [Bluesky](https://bsky.app/profile/silitho-chess.bsky.social)

**Download:** programs for macOS, Linux and Windows are on the
[releases page](https://github.com/silitho/SiCE/releases). They can be older than the source code;
to get the current version, [compile SiCE](#compiling-sice) yourself.

**More:** [help with all commands and options](help.md)
([in German](help_de.md)), also as a
[wiki](https://github.com/silitho/SiCE/wiki)
([in German](https://github.com/silitho/SiCE/wiki/Startseite)) ·
[changelog](https://github.com/silitho/SiCE/blob/main/docs/CHANGELOG.md) (German) · [specification](https://github.com/silitho/SiCE/blob/main/docs/SPEC.md) (German) ·
[report a problem or suggest a feature](https://github.com/silitho/SiCE/issues/new/choose)

*Deutsche Fassung: [README_de.md](README_de.md)*

## Architecture

| Layer | Component | Basis | Purpose |
| :-- | :-- | :-- | :-- |
| 1. Control | `main.cpp`, `uci.cpp`, `xboard.cpp`, `cli.cpp`, `pgngame.cpp`, `profile_parser.cpp` | own code | UCI and XBoard protocol, console mode, opening book probe, iterative deepening, Lazy SMP, Rodent personality profiles |
| 2. Board | `chess-library` | open source (MIT), C++17 | 64-bit bitboards, Zobrist hashing, make/unmake, Chess960 |
| 3. Move generation | `chess-library` + own move ordering | open source | Legal moves only; staged move picker: TT move, good captures (SEE, capture history), killer moves, counter move, quiet moves by history and continuation history, bad captures |
| 4. Search | `search.cpp`, `mcts.cpp`, `matesolver.cpp` | own code | Principal Variation Search, shared lock-free transposition table, LMR, null move pruning with verification, futility pruning, razoring, extra extensions, singular extensions with multi-cut, ProbCut, internal iterative reduction, correction histories (pawn structure, pieces of each colour, minor pieces, last moves), upcoming-repetition detection (cuckoo tables), ttPv, thread voting in Lazy SMP, Syzygy DTZ at the root |
| 5. Evaluation | `evaluate.cpp` | own code | Syzygy WDL, quiescence search, material, piece-square tables, mobility, king safety, pawn structure, passed pawns, rook endgames, threats, space, outposts, open files, piece patterns, endgame complexity and draw scaling with Rodent-compatible names; pawn, material and evaluation caches per thread |
| Tools | `book.cpp`, `bookmaker.cpp`, `annotate.cpp`, `openings.cpp`, `bitbase.cpp`, `datagen.cpp`, `tuner.cpp`, `tools/spsa/spsa.py`, `tools/elo-calibration/`, `tools/sprt/` | Polyglot, `Fathom` | Opening book reader and builder, PGN annotation, opening names, Syzygy bridge, built-in bitbases (up to 4 pieces), offline Texel tuning (local search or Adagrad) with self-play data (`datagen`), SPSA tuning of the search constants, Elo calibration of the `UCI_Elo` levels, SPRT matches between two builds |

## Features

- UCI engine for GUIs such as Arena or Cute Chess
- Chess960 (UCI option `UCI_Chess960`; in console mode `new 960` draws a start position)
- Polyglot opening books (`.bin`): guide book, then main book, weighted random choice;
  `makebook` builds your own book from PGN games, on request only from the moves of one player
- Playing style of a player from PGN games (`playerstyle`): style numbers and the most similar personality profiles
- PGN annotation (`annotate`): evaluation per move, mistakes with a better line, summary per side (average loss, `?` and `??`), the same per phase of the game, thinking times if the PGN has clock times, estimated performance of a player from 10 games on
- Opening names with ECO code in console mode (`opening`), in saved games and in annotated games
- Puzzle export (`puzzles`): training positions with a single good move from your own games, as EPD
- Endgame training in console mode (`new endgame KBNK`): random won positions, SiCE defends
- Position in words (`explain`): who is better and why, from king safety to the worst piece
- Hints in stages (`hint 1`, `hint 2`, `hint 3`): first the theme, then the piece, then the move
- Explanations and hints in English or German (`Language`)
- Mate solver (`go mate <n>`): proof-number search that proves the mate against every defence, or that there is none in n moves
- Multi-threaded search (Lazy SMP)
- Syzygy endgame tablebases up to 7 pieces (via `SyzygyPath`), probes controlled by
  `SyzygyProbeDepth` (fewer accesses on slow drives), `SyzygyProbeLimit` and `Syzygy50MoveRule`
- Built-in bitbases for all endgames with up to 4 pieces, computed in memory without files (`Bitbases`)
- Rodent personality profiles (`PersonalityFile`, `Personality` drop-down list with Rodent's personality sets from `basic.ini`); existing Rodent IV profiles work unchanged; [a portrait of each of the 40 profiles](https://silitho.github.io/SiCE/docs.html#opponent-profiles)
- Style control `Dynamism`: one weight for the dynamic part of the evaluation (mobility, king safety, threats, space), from calm to active play
- Further Rodent options: `UseBook`, `VerboseBook`, `PrintPv`, `CastleNotation`, `Taunting`, plus `BookDepth`
- Rodent IV compatible evaluation: all evaluation parameters are UCI options with their Rodent names, the defaults are Rodent's values Texel-tuned on SiCE self-play games and fitted to Stockfish scores; `eval` shows the score per term (see `help.md`)
- Analysis switches as UCI options: `Tactical Mode`, `Tactical Threads`, `Use LMR`, `Null Move Pruning`, `Reduction`
- Limited playing strength (`UCI_LimitStrength`, `UCI_Elo`, levels measured against Stockfish) with human-like thinking time, quick for easy moves and longer for difficult ones (`SimulateThinkingTime`), and optional human-like errors, more of them in time trouble (`HumanErrors`, `MoveError`, `BlunderError`, `BlunderPercent`)
- Adaptive strength during the game (`Adaptive Strength`: weaker when clearly ahead, stronger when behind) and from game to game (`Adapt Between Games`: weaker after a win, stronger after a loss)
- Variety at full strength (`Variety`: random choice among nearly equal moves)
- Weakening by choosing among several lines (`Skill Level`)
- Book learning (`BookLearning`): openings that went well are played more often
- Position learning (`PositionLearning`): positions where SiCE's score fell are remembered and avoided in later games
- Armageddon mode (`Armageddon`: a draw counts as a loss for White or Black)
- Opponent-dependent contempt (`UCI_Opponent`, `UCI_RatingAdv`)
- Analysis mode without book and contempt (`UCI_AnalyseMode`), win/draw/loss rates in the output (`UCI_ShowWDL`), calibrated scores (`NormalizeEval`: +1.00 = 50 % win chance), analysis options `MultiPV_cp`, `FiftyMoveDistance` and `White Contempt`, hint at a possible fortress (`Detect Fortress`), lines without moving to and fro in won positions (`Avoid Repetitions`)
- Version, author, license and project page for the GUI (`UCI_EngineAbout`)
- Time management with a bullet reserve for very short time controls
- Large pages for the hash table and NUMA binding of the search threads on large machines (`Large Pages`, `NumaPolicy`)
- Persistent hash: save and load the hash table (`Hash File`, `Save Hash to File`, `Load Hash from File`, `Never Clear Hash`)
- Reproducible timed tests with `nodestime` (nodes instead of real time); `Minimum Thinking Time`
- XBoard/CECP protocol (version 2) in addition to UCI, for WinBoard, XBoard and older GUIs
- Reduced search output for slow GUIs (`Minimal Reporting`)
- Optional Monte Carlo tree search (`Use MCTS`, `MCTS Explore`, `MCTS Hash`) as an alternative search mode
- Optional online services (build option `SICE_ONLINE`, off by default): opening moves from chessdb.cn and 7-piece tablebase moves from the Lichess tablebase API

## Compiling SiCE

Requirements: a C++17 compiler and CMake 3.16 or newer. All third-party code
(chess-library, Fathom) is included in the source tree; nothing is downloaded during the build.

| System | Install the tools |
| :-- | :-- |
| macOS | `xcode-select --install` (Clang), then `brew install cmake` ([Homebrew](https://brew.sh)) |
| Linux (Debian/Ubuntu) | `sudo apt install build-essential cmake` |
| Linux (Fedora) | `sudo dnf install gcc-c++ cmake make` |
| Windows | Visual Studio 2022 with "Desktop development with C++" (contains MSVC and CMake), or MSYS2/MinGW with `pacman -S mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-cmake` |

Build in the SiCE folder:

```sh
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release
```

The program is `build/sice` (Windows with Visual Studio: `build\Release\sice.exe`).
The separate tuning tool `tuner` is built next to it, and the build copies the
personality profiles to `build/profiles/`, so the drop-down option `Personality` works at once. Check the build with
`build/sice bench`: it ends with `Nodes: <n>`, the same number on every computer.

By default SiCE is optimised for the machine it is built on (`-march=native`).
Such a binary may not run on other computers. For a portable build, choose a
CPU target with `-DSICE_ARCH=<value>`:

| Value | Runs on |
| :-- | :-- |
| `native` (default) | the build machine only (fastest) |
| `apple-silicon` | all Macs with Apple Silicon |
| `x86-64-avx2` | x86-64 computers with AVX2 (Intel Haswell or newer, AMD Zen or newer) |
| `generic` | any 64-bit computer (slowest) |

Example: `cmake -B build-generic -DCMAKE_BUILD_TYPE=Release -DSICE_ARCH=generic`.

**One program for all x86-64 processors** (Linux, and Windows with MinGW-w64):

```sh
tools/universal-build.sh      # builds build-universal/sice
```

The program holds the engine twice, for `x86-64-avx2` and for `generic`, and picks the right one
at start. Both are as fast as the separately built programs and give the same `bench` node count.
`sice --cpu` shows which one runs; the environment variable `SICE_CPU=generic` selects the slower
one on newer processors too. It needs GCC 12 or newer and GNU binutils, and a computer with AVX2
for the training run (`PGO=0` builds without training).

**One program for Apple Silicon and Intel Macs:** `tools/macos-universal-build.sh` builds
`build-universal/sice` as a macOS universal binary. It needs a Mac with Apple Silicon and Rosetta.

Release builds use link-time optimisation where the compiler supports it (about +4 % nodes
per second on Apple Silicon, same `bench` node count). `-DSICE_LTO=OFF` switches it off;
sanitizer builds never use it.

### Profile-guided build (PGO)

A profile-guided build is a little faster. `bench` serves as the training run. GCC and
Clang/AppleClang only (not MSVC); Clang needs `llvm-profdata`, which comes with Xcode on macOS.

```sh
tools/pgo-build.sh            # builds build-pgo/sice
```

With an existing build folder, `cmake --build build --target profile-build` (or
`make profile-build` in the SiCE folder) does the same in `<build>/build-pgo`. Extra CMake
arguments are passed on, e.g. `tools/pgo-build.sh build-pgo -DSICE_ARCH=apple-silicon`. The
steps can also be run by hand with `-DSICE_PGO=GENERATE`, `sice bench` and `-DSICE_PGO=USE`
(profile folder `-DSICE_PGO_DIR`, default `<build>/pgo`). The gain depends on compiler and
CPU; `bench` shows the same `Nodes` as the normal build. Measured: Apple Clang 21 on an iMac
about +9 % nodes per second, GCC on Linux about +1 % to +6 %. The release packages for Linux
and macOS are built this way, the Windows package without a training run.

### Tuning build

`-DSICE_TUNE=ON` lists the tunable search constants as UCI options, for SPSA tuning with
OpenBench or `tools/spsa/spsa.py` (see `help.md`, *Tuning the search*). Play with the normal
build.

### Comparing two builds

`python3 tools/sprt/sprt.py start --new build/sice --base <old build>/sice` plays the new build
against the old one with fastchess until a statistical test (SPRT) says whether the change is a
gain (see `help.md`, *Testing a change*).

A page for the home network shows the running tests with live boards: see
[`tools/watch/README.md`](tools/watch/README.md) (in German).

### Sanitizer build

`-DSICE_SANITIZE=address,undefined` builds SiCE with AddressSanitizer and
UndefinedBehaviorSanitizer (any `-fsanitize=` list works, e.g. `thread`). The switches
`USE_ADDRESS_SANITIZER`, `USE_UNDEFINED_SANITIZER`, `USE_THREAD_SANITIZER` and
`USE_MEMORY_SANITIZER` (`=ON`) do the same. All engine code is instrumented (core library,
Fathom and the program). MemorySanitizer needs clang on Linux; elsewhere CMake stops with a
clear message (Apple clang has no MemorySanitizer). Use a separate build folder and configure it from the
project root:

```sh
cmake -B build-asan -DCMAKE_BUILD_TYPE=Debug -DSICE_ARCH=generic -DSICE_SANITIZE=address,undefined
cmake --build build-asan -j
```

### Move ordering self-check

`-DSICE_CHECK_MOVEPICKER=ON` makes every node of the search compare the moves it gets from the
move ordering with the legal moves: none may be illegal, delivered twice or missing. An error is
reported with the position and the move and ends the program with exit code 1. `bench` shows the
same `Nodes` as the normal build and ends with a summary line. For testing only, about 30 % slower.

### Static analysis

For static analysis with clang-tidy, `cmake -DCMAKE_EXPORT_COMPILE_COMMANDS=ON` writes
`compile_commands.json`. On macOS clang-tidy comes with `brew install llvm`. Homebrew does
not link it into `/opt/homebrew/bin` (llvm is "keg-only"), so add
`/opt/homebrew/opt/llvm/bin` to `PATH`. Put the line
`export PATH="/opt/homebrew/opt/llvm/bin:$PATH"` into `~/.zshenv` rather than `~/.zshrc`, so
that scripts and tools started without an interactive shell find it too. Alternatively, link
it once: `ln -s /opt/homebrew/opt/llvm/bin/clang-tidy /opt/homebrew/bin/clang-tidy`.

### Optional online services

`-DSICE_ONLINE=ON` adds the UCI options `OnlineBook`, `OnlineBookLimit` and `OnlineSyzygy`
(opening database chessdb.cn and Lichess tablebase API, all off by default; see `help.md`).
This build needs libcurl with TLS: on macOS it is part of the system, on Debian/Ubuntu install
`libcurl4-openssl-dev`. The standard build (`SICE_ONLINE=OFF`) contains no network code.

```sh
cmake -B build-online -DCMAKE_BUILD_TYPE=Release -DSICE_ONLINE=ON
cmake --build build-online -j
```

## Installing SiCE

SiCE needs no installer. Put the program and its data folders into one folder, for example:

```
SiCE/
  sice            (Windows: sice.exe)
  sice.ini        optional: your own defaults, see "Startup file"
  profiles/       Rodent personality profiles (*.txt) and basic.ini
  books/          Polyglot opening books (*.bin)
```

- **Profiles:** a file name given in `PersonalityFile` is looked up as given, then relative to
  the working directory, then in `profiles/` next to the program. Rodent IV profiles work unchanged.
  All `*.txt` files in `profiles/` also appear in the drop-down option `Personality`.
  Besides the Rodent IV profiles, `antihuman.txt` is SiCE's own profile for games against
  people (open, tactical positions, few early trades and draws). `endgame.txt` seeks trades and
  simplification, `swindler.txt` speculative complications.
- **Books:** `MainBookFile` and `GuideBookFile` are looked up as given, then in `books/` and
  next to the program. Set `OwnBook` to true to use them.
- **Endgame tablebases:** keep the Syzygy files (`*.rtbw`, `*.rtbz`) in any folder and set
  `SyzygyPath` to it (several folders separated by `:`, on Windows by `;`).

### First start after downloading

The download packages are not signed, so your computer may warn you once:

- **macOS** blocks the downloaded program ("sice" Not Opened, or a start that just hangs). Start
  `sice` once, close the message with **Done**, then open **System Settings → Privacy & Security** and
  click **Open Anyway** further down. Or lift the block in Terminal: type `cd ` (with the space), drag
  the unpacked folder into the window, press Return and run `xattr -d com.apple.quarantine sice` once.
- **Windows** may show "Windows protected your PC" when you start `sice.exe` by double-click.
  Choose **More info**, then **Run anyway**.

A window of `sice` that shows nothing is normal: SiCE waits for a chess GUI, or for a command such as `new`.

### Add SiCE to a chess GUI

Add SiCE to a chess GUI as a UCI engine:

- **Arena:** Engines → Install New Engine → choose `sice`, type UCI.
- **Cute Chess:** Tools → Settings → Engines → `+`, command `sice`, protocol UCI.
- **BanksiaGUI:** Engines → Add engine → choose `sice`.
- **WinBoard / XBoard:** add `sice` as an engine with protocol version 2 (XBoard protocol); in XBoard e.g. `xboard -fcp sice`.

Then set the UCI options in the GUI's engine settings (`Hash`, `Threads`, `PersonalityFile`,
`OwnBook`, `MainBookFile`, `SyzygyPath`, …). On macOS a self-built program runs without
further steps; a copied one may need `xattr -d com.apple.quarantine sice`.

## Usage

Add the `sice` binary as a UCI engine in your chess GUI. Started without arguments,
SiCE waits silently for input: `uci` starts the UCI protocol, `xboard` the XBoard protocol
(WinBoard, XBoard), any other command
(e.g. `new`) starts the console mode for playing without a GUI, with moves in SAN or UCI,
move hints (`hint`, or in stages `hint 1` to `hint 3`), the opponent's threat (`threat`), the book moves of the position (`book`), the name of the opening (`opening`), the position in words (`explain`), an endless analysis (`analyze`),
Chess960 games (`new 960`), odds games (`new odds queen`), endgame training (`new endgame KRK`), a training mode that reports weak moves (`train on`) and `why`, which explains which evaluation
terms make the best move better than another one. Games can be saved to and loaded from PGN
(`savegame`, `loadgame`, `autosave`); SiCE can offer, accept and decline draws and, with
`Can resign`, resign lost games (also in XBoard mode, which ponders after `hard`).
See [help.md](help.md) for UCI options and details. To play public games on Lichess with a
chosen profile and Elo level, run SiCE through lichess-bot (see help.md, *Playing on Lichess*).

### Command line

```
sice [options] [command [arguments]]
```

| Option | Effect |
| :-- | :-- |
| `-h`, `--help` | Show the usage and exit. |
| `-v`, `--version` | Show `SiCE <version>` and exit. |
| `--hash <MB>` | Transposition table size (`Hash`). |
| `--threads <n>` | Search threads (`Threads`). |
| `--profile <file>` | Load a personality profile (`PersonalityFile`). |
| `--book <file>` | Opening book (`MainBookFile`, sets `OwnBook` = true). |
| `--syzygy <path>` | Syzygy tablebase folder(s) (`SyzygyPath`). |
| `--option "<name>=<value>"` | Set any UCI option; repeatable. |
| `--config <file>` | Read this startup file instead of `sice.ini` / `~/.sice.ini`; exit code 2 if it cannot be read. |
| `--no-ini` | Do not read the startup file `sice.ini` (next to the program) or `~/.sice.ini`. |

| Command | Effect |
| :-- | :-- |
| `bench [depth]` | Benchmark (default depth 13), ends with `Nodes:`, `NPS:`, `Time:`. |
| `speedtest [seconds]` | Nodes per second with 1 thread and with all threads (`Threads`), and the speedup; default 10 s per run. |
| `perft <depth> [FEN]`, `divide <depth> [FEN]` | Move generator check. |
| `eval [FEN]` | Static evaluation by term (default: start position). |
| `explain [FEN]` | The position in words, from the evaluation, checked by a short search (default: start position). |
| `epd <file> [ms]` | EPD test suite (`bm`/`am`), `ms` per position (default 1000), ends with `Solved: <n>/<total>`. |
| `makebook <pgn> <bin> [plies n] [min n] [side white\|black\|both] [player name]` | Build a Polyglot book from PGN games, weighted by result; with `player` only from the moves of that player. |
| `annotate <pgn> <out> [time ms] [margin cp]` | Annotate PGN games: evaluation per move, mistakes marked `?`/`??` with a better line, summary per side at the end, also per phase and with thinking times, opening name, estimated performance (Elo) of players with at least 10 games. |
| `puzzles <pgn> <out> [time ms] [margin cp]` | Training positions from PGN games as EPD with `bm`: turning points where one move is clearly better than all others. |
| `datagen <out> <games> [depth n] [random n] [seed n] [threads n]` | Self-play training data for the tuner (EPD with result and search score). `threads` plays several games at the same time; endgames are scored by Syzygy or the built-in bitbases. |
| `tune` | Tunable search constants in the OpenBench SPSA format. |
| `checkprofile <file>` | Check a personality profile without loading it: unknown options (with the closest valid name), values out of range, duplicates, unreadable lines. |
| `fingerprint <profile> [games n] [depth n] [seed n]` | Style fingerprint: self-play numbers of a profile (game length, draws, exchanges, checks, pawn storms, sacrifices, castling) and aggressiveness values after the EAS tool (sacrifice wins, early sacrifices, short wins, bad draws, length of won games) next to the defaults. |
| `playerstyle <pgn> <player> [positions n] [depth n]` | Playing style of a player from PGN games: style numbers next to those of the opponents, and the personality profiles that choose the same moves most often. |

Options are applied from left to right, then the command runs and SiCE exits. Without a
command SiCE starts normally with these settings, so a GUI can pass them as engine arguments,
e.g. `sice --hash 256 --threads 4 --profile aggressive.txt`. Exit codes: 0 success,
1 command failed, 2 invalid arguments.

`montecarlo [games n] [depth n] [seed n]` works only in the console and in UCI mode, not as a direct
command: it plays many fast self-play games from the current position and shows the win/draw/loss
rates and the most frequent continuations.

## Startup file (sice.ini)

SiCE can read its settings from a text file when it starts. This is useful without a GUI, or to
give every GUI the same defaults. [sice.example.ini](sice.example.ini) is a template with all
options, each with a short explanation, its default and its range. Every setting in it is commented
out, so the file changes nothing until you edit it, and SiCE never loads it under this name.

1. Copy `sice.example.ini` to `sice.ini` in the folder of the SiCE program (for a self-built SiCE
   that is `build/`), or to `~/.sice.ini` (Windows: `%USERPROFILE%\sice.ini`). SiCE reads only
   the first of these files that exists.
2. Remove the `;` in front of a setting and change the value:

   ```ini
   Hash = 256
   Threads = 4
   SyzygyPath = /path/to/syzygy
   ;Contempt = 0
   ```

3. Restart SiCE. `uci` now shows your values as the defaults.

The template is divided into these sections:

| Section | Contents |
| :-- | :-- |
| Personality profile | `Personality`, `PersonalityFile`. Keep it first, because loading a profile resets other options. |
| Memory, processor, saved hash table | `Hash`, `Threads`, large pages, saving and loading the hash table |
| Time management | `Move Overhead`, `SlowMover`, `Ponder` and others |
| Playing strength and style | `UCI_Elo`, `Skill Level`, human errors, `Contempt`, `Dynamism`, `Variety` and others |
| Opponent, opening book, position learning | opponent data, book files and book choice, learning files |
| Endgame tablebases, online services | `SyzygyPath` and probing, built-in bitbases, online queries (only with `SICE_ONLINE`) |
| Analysis, protocol and output | `MultiPV`, `Detect Fortress`, `Avoid Repetitions`, Chess960, output format, log file |
| Search | reductions, null move, Monte Carlo tree search |
| Evaluation parameters | piece values, weights and pawn terms with the Rodent IV names |
| For developers | internal evaluation values and search constants for tuning |

- **Format:** `<Name> = <Value>` or `setoption name <Name> value <Value>`, one per line. Lines
  starting with `;` or `#` are ignored. A comment behind a value is not possible.
- **Order:** later lines win. Command line parameters win over the file, and settings sent by the
  GUI win over both.
- **Several setups:** `sice --config analysis.ini` reads the given file instead.
- **Matches and tests:** `sice --no-ini` ignores every startup file, so that a personal `sice.ini`
  cannot influence the result.

## Tests and tuning

What is already there to check SiCE and to tune it. All commands run from the project folder
after building; details are in the [help](help.md#tests-and-tuning-at-a-glance) and in
[`tests/README.md`](tests/README.md) (in German). SiCE is tested with [BenchLab](https://silitho.github.io/BenchLab/), free test
tools for UCI engines.

| What | What it checks or does | How to run |
| :-- | :-- | :-- |
| Perft | Move generator: node counts against reference values, including the Kiwipete position | `build/sice perft 5`, `tests/core/perft/run_perft_tests.sh` |
| `bench` | Fingerprint of the search (`Nodes`) and speed (`NPS`) | `build/sice bench` |
| Fuzzing | 10,000 random, partly invalid input lines must not crash SiCE | `tests/tools/fuzz/fuzz_test.sh` |
| Time tests | `go` parameters, time limits, move overhead, very short clocks | `tests/core/timing/run_all_timing_tests.sh` |
| Mate tests | Mate scores and the mate solver (`go mate <n>`) | `tests/core/search/test_src_05_mate_values.sh`, `test_ext_83_mate_solver.sh` |
| SPRT | Is a changed SiCE stronger than the old one? | `python3 tools/sprt/sprt.py start …` |
| SPSA | Tunes the search constants (build with `-DSICE_TUNE=ON`) | `python3 tools/spsa/spsa.py …` |
| Texel tuning | Tunes the evaluation parameters on positions with known results | `tuner`, training data from `build/sice datagen …` |
| Win at Chess | 300 tactical positions; last run 289 solved at 1 s each ([test status](tests/TEST_STATUS.md)) | `build/sice epd tests/data/wac.epd 1000` |

## Automatic builds

The GitHub Actions workflow `.github/workflows/ci.yml` runs for every pull request, for every
push to `main`, for tags `v*` and every night. It builds SiCE for
Linux and Windows (one program each for all x86-64 processors), for Linux on ARM64 (statically
linked, for example Raspberry Pi 4 and 5) and for macOS (one program for Apple Silicon and Intel), runs
`perft 5` and `bench` and checks that the bench signature is the same on all platforms. Each build
is kept as a download (program, profiles, documentation and licenses). For a tag `v*` the four packages
are attached to a GitHub release as zip files. The same workflow then runs the test suites from
`tests/` against the built programs.

The job *All checks passed* sums up the result. A pull request can be merged into `main` when it is
green. You can also start the workflow by hand on GitHub under *Actions*, *SiCE CI*,
*Run workflow*; the switches there choose the additional tests. If GitHub has no free computer for a
job, `.github/workflows/rerun.yml` starts it again. Its stages:

1. **Build** of the four programs (pull requests: without macOS), each with the `perft 5` check (4,865,609 nodes) and `bench`.
2. **Signature:** the `bench` node count must be the same on all platforms.
3. **Functional tests** on Linux and macOS: perft, UCI, search, evaluation, book, Syzygy,
   command line, profiles and timing.
4. **Security and Windows tests.**
5. **Additional tests**, every night or on request: EXT features, fuzzing, Valgrind, performance
   (NPS, determinism, memory) and long-running tests.
6. **Release:** only for a `v*` tag, the packages are published as zip files.
   `.github/workflows/bluesky.yml` then announces the release on
   [Bluesky](https://bsky.app/profile/silitho-chess.bsky.social), and `.github/workflows/discord.yml`
   copies every Bluesky post to the Discord server of SiCE.

Locally, `make -f Makefile.qa help` lists shortcuts for building and for the test suites
(for example `make -f Makefile.qa test`).

## License

GPL-3, see [LICENSE](LICENSE). Third-party code: chess-library and Fathom (both MIT, pinned commits) and evaluation tables and parameters from Rodent IV (GPL-3); details in [THIRD_PARTY.md](THIRD_PARTY.md).
