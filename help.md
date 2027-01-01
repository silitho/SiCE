# SiCE – Help

SiCE is a UCI chess engine. Add the `sice` binary as a UCI engine in your chess GUI
(Arena, Cute Chess, BanksiaGUI, …). This file describes how to start SiCE, the UCI
options, the extra commands and the command line tools. This help is also available
[in German](help_de.md).

To try SiCE without installing it, [play in your browser](https://silitho.github.io/SiCE/play.html). The page also explains positions, checks your moves and gives hints in stages.
You can resign a game there, and it keeps your record of wins, draws and losses against each opponent in your browser.
Its button "Analyse" shows the evaluation and the three best lines, steps through the game and takes a position as FEN.
There it uses one thread and no bitbases, and the Elo levels are only a guide.

## Starting SiCE

**First start after downloading.** The download packages are not signed, so your computer may warn you once:

- **macOS** blocks the downloaded program ("sice" Not Opened, or a start that just hangs). Start
  `sice` once, close the message with **Done**, then open **System Settings → Privacy & Security** and
  click **Open Anyway** further down. Or lift the block in Terminal: type `cd ` (with the space), drag
  the unpacked folder into the window, press Return and run `xattr -d com.apple.quarantine sice` once.
- **Windows** may show "Windows protected your PC" when you start `sice.exe` by double-click.
  Choose **More info**, then **Run anyway**.

A window of `sice` that shows nothing is normal: SiCE waits for a chess GUI, or for a command such as `new`.

```
sice [options] [command [arguments]]
```

Without a command SiCE waits silently for the first input line: `uci` starts the UCI protocol
(for GUIs), `xboard` the XBoard protocol (see [XBoard protocol](#xboard-protocol)); any other
command starts the console mode.

| Option | Effect |
| :-- | :-- |
| `-h`, `--help` | Prints the usage and exits (code 0). |
| `-v`, `--version` | Prints `SiCE <version>` and exits (code 0). |
| `--hash <MB>` | Sets `Hash`. |
| `--threads <n>` | Sets `Threads`. |
| `--profile <file>` | Loads a personality profile, like `PersonalityFile`. |
| `--book <file>` | Sets `MainBookFile` and `OwnBook` = true. |
| `--syzygy <path>` | Sets `SyzygyPath`. |
| `--option "<name>=<value>"` | Sets any UCI option (name case-insensitive, may contain spaces, e.g. `--option "Move Overhead=100"`). Repeatable. For a button: `--option "Clear Hash"`. |
| `--config <file>` | Reads this startup file instead of `sice.ini` / `~/.sice.ini` (see [Startup file](#startup-file-siceini)). If it cannot be read, SiCE exits with code 2. |
| `--no-ini` | Does not read the startup file (see [Startup file](#startup-file-siceini)). |

| Command | Effect |
| :-- | :-- |
| `sice bench [depth]` | Benchmark: searches 34 fixed positions to the given depth (default 13), prints `Nodes:`, `NPS:`, `Time:` and exits. |
| `sice speedtest [seconds]` | Nodes per second with 1 thread and with all threads, see [Speed test](#speed-test). Exit code 2 for wrong arguments. |
| `sice perft <depth> [FEN]` | Counts the leaf nodes of the legal move tree (move generator check). Ends with `Nodes: <n>`. |
| `sice divide <depth> [FEN]` | Like `perft`, plus one line `<move>: <n>` per root move. |
| `sice eval [FEN]` | Static evaluation by term (see [The `eval` command](#the-eval-command)); without FEN the start position. |
| `sice explain [FEN]` | The position in words (see [The `explain` command](#the-explain-command)); without FEN the start position. |
| `sice makebook <pgn> <bin> [plies <n>] [min <n>] [side white\|black\|both] [player <name>]` | Builds a Polyglot book from PGN games, see [Building a book from PGN](#building-a-book-from-pgn). Exit code 1 if nothing could be built, 2 for invalid arguments. |
| `sice annotate <pgn> <out> [time <ms>] [margin <cp>]` | Comments the games of a PGN file, see [Analysis and annotation](#analysis-and-annotation). Exit code 1 if nothing could be annotated, 2 for invalid arguments. |
| `sice puzzles <pgn> <out> [time <ms>] [margin <cp>]` | Writes training positions from the games of a PGN file as EPD, see [Puzzles from your games](#puzzles-from-your-games). Exit code 1 if no game could be used, 2 for invalid arguments. |
| `sice datagen <out> <games> [depth <n>] [random <plies>] [seed <n>] [threads <n>]` | Self-play training data for the tuner, see [Training data from self-play](#training-data-from-self-play). |
| `sice checkprofile <file>` | Checks a personality profile without loading it, see [Personality profiles](#personality-profiles). Exit code 0 if it has no problems, 1 otherwise. |
| `sice fingerprint <profile> [games <n>] [depth <n>] [seed <n>]` | Style fingerprint of a profile from self-play, see [Personality profiles](#personality-profiles). Exit code 0, 1 if the profile is missing, 2 for wrong arguments. |
| `sice playerstyle <pgn> <player> [positions <n>] [depth <n>]` | Playing style of a player and the most similar profiles, see [Style of a player](#style-of-a-player). Exit code 0, 1 if the file or a game of the player is missing, 2 for wrong arguments. |
| `sice tune` | Prints the tunable search constants in the OpenBench SPSA format, see [Tuning the search](#tuning-the-search-spsa). |
| `sice epd <file> [ms]` | EPD test suite: searches every position for `ms` milliseconds (default 1000), prints one line per position and `Solved: <n>/<total> (<p> %)`, see [EPD test suites](#epd-test-suites). Exit code 1 if the file cannot be read or has no usable position. |

Rules:

- Options are applied from left to right; a later value overrides an earlier one. Then the
  command runs and SiCE exits.
- Values set with `--hash`, `--threads`, `--book`, `--syzygy` and `--option` become the defaults
  that `uci` reports. A GUI that sends its own `setoption` still overrides them.
- Problems with a value (unknown option, file not found, value clamped) are reported like
  `setoption` does (`info string …`) and SiCE goes on.
- A FEN may be given as one quoted argument or as several arguments:
  `sice eval "8/8/8/8/8/8/k7/4K2Q w - - 0 1"`.
- Exit codes: 0 success, 1 command failed (e.g. `info string error: invalid FEN`), 2 invalid call.
  An invalid call (unknown argument, missing value, number expected, unknown command) prints
  `error: <reason>` and `try 'sice --help'` on stderr and reads no input.

Examples:

```sh
sice --hash 256 --threads 4 --profile aggressive.txt          # start for a GUI with these settings
sice --book books/performance.bin --syzygy /data/syzygy       # with book and tablebases
sice --profile aggressive.txt eval "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
sice bench 10
```

A FEN whose castling field uses file letters (Shredder-FEN, e.g. `HFhf`) is read as Chess960.

### Startup file sice.ini

When SiCE starts it reads the first file it finds of `sice.ini` next to the program and
`~/.sice.ini` (Windows: `%USERPROFILE%\sice.ini`). Each line is `<Name> = <Value>` or
`setoption name <Name> value <Value>`; empty lines and lines starting with `;` or `#` are
ignored. Example:

```ini
; my SiCE defaults
Hash = 256
Threads = 4
SyzygyPath = /Users/me/syzygy
MainBookFile = books/main.bin
```

`sice.example.ini` in the main folder is a template with all options, their defaults and ranges.
Every setting in it is commented out and SiCE does not load it under this name: copy it to
`sice.ini` and remove the `;` in front of the settings you want to change. If `sice.ini` exists next
to the program, `~/.sice.ini` is not read, even if every line in `sice.ini` is commented out.

The values become the defaults that `uci` reports, like command line parameters. Command line
parameters are applied afterwards and win, and a `setoption` from the GUI wins over both.
Unknown options and unreadable lines give `info string warning: <file> line <n>: …`.
`--no-ini` skips the file (useful for tests and benchmarks); `--help` and `--version` never read it.

`--config <file>` reads the given file instead, for example to keep several setups side by side
(`sice --config tal.ini`, `sice --config analysis.ini`). The automatic search is then skipped. If
the file cannot be read, SiCE prints `error: cannot read config file <file>` and exits with code 2.

## Console mode

If the first input line is not `uci`, SiCE starts in console mode for playing without a GUI.
After every move the board is shown; SiCE answers automatically (it plays Black after `new`).

| Command | Effect |
| :-- | :-- |
| `new` | New game from the start position, SiCE plays Black. |
| `new odds queen\|rook\|knight\|pawn` | Odds game: SiCE plays Black without its queen, the rook on a8, the knight on b8 or the pawn on f7 (short forms `q`, `r`, `n`, `p`). It plays for a win with extra contempt (+150, +100, +60, +20 cp) for this game; a plain `new` ends it. |
| `new 960 [<number>]` | New Chess960 game, SiCE plays Black. Without a number the start position is drawn (a `RandomSeed` other than 0 fixes the draw); with a number from 0 to 959 (the usual numbering, 518 is the normal position) you get that one. `UCI_Chess960` stays as it is: a plain `new` starts the normal game again. |
| `new endgame <pieces>` | Endgame training from a random position, e.g. `new endgame KRK`. You play White, SiCE defends; see [Endgame training](#endgame-training). |
| `train on\|off [ms <n>] [margin <cp>]` | Training mode: after each of your moves SiCE checks it at full strength (`ms` search time, default 1000) and, if it is at least `margin` cp (default 100) worse than the best move, reports `Training: this move loses about 1.25 pawns …` without telling the better move. Then `undo` takes the move back and `continue` lets SiCE answer. `train` alone shows the settings. |
| `why [<move>]` | Explains a move: SiCE searches the position before the move (the last played move if none is given, otherwise `<move>` in the current position), compares it with its best move and lists the evaluation terms that differ most at the end of both lines, e.g. `Best: Nc6 +0.71, Nf6: +0.10 (side to move's view)` and `Difference at the end of both lines: Material +1.02, Piece-square tables -0.64, …` (positive values favour the best move). Search depth or time as set with `level` (half the time). If no term differs by 0.05 or more, the difference comes from tactics. If one of the moves leads to mate, SiCE shows that line instead, e.g. `After Ke8 comes mate in 2: Qg8+ Rf8 Bg6#`. If SiCE rates your move at least as high as its own choice, it says `SiCE finds nothing better than <move>.` |
| `<move>` | Your move in SAN (`Nf3`, `exd5`, `O-O`, `e8=Q`) or UCI (`g1f3`). An illegal move is rejected with `Illegal move: <input>`. |
| `undo` | Takes back the last half move (twice to take back your move and SiCE's answer). |
| `fen [<FEN>]` | Shows the current FEN or sets a new position. |
| `go` | SiCE plays the side to move and keeps playing that side. |
| `level <seconds>` / `level depth <n>` | Thinking time per move (default 3 s) or fixed depth. |
| `d` / `print` | Board, `Fen: …`, `Key: …` (Polyglot key) and side to move. |
| `flip` | Shows the board from the other side (rank 1 on top). |
| `unicode on` / `unicode off` | Unicode chess symbols instead of letters. |
| `profile <file>` | Loads a Rodent personality profile (like `PersonalityFile`). |
| `force` | SiCE stops moving automatically; you enter the moves of both sides. `go` ends it. |
| `hint` | Move suggestion for the side to move, e.g. `Hint: Nf3 (g1f3), score +0.35, depth 15` (from the book: `Hint: e4 (e2e4, book)`). Uses the current `level`; the move is not played. |
| `hint 1`, `hint 2`, `hint 3` | The same hint in stages: the theme, the piece, the move, see [Hints in stages](#hints-in-stages). |
| `book` | Book moves of the current position from both books with weight and share, see [Opening book](#opening-book). No search, no move is played. |
| `opening` | ECO code and name of the opening of this game, e.g. `Opening: C65 Ruy Lopez: Berlin Defense`. SiCE also shows this line below the board whenever the opening changes. The position counts, so transpositions are recognised. No names in Chess960. |
| `explain` | Describes the current position in short sentences: who is better and why, see [The `explain` command](#the-explain-command). |
| `threat` | What the opponent would play if it were their turn, e.g. `Threat: Qxf7# (h5f7), score #1, line Qxf7#`. The score is from the opponent's view (`+` is good for them), the line has up to 8 half-moves. Uses the current `level` and full strength, even with `UCI_LimitStrength`; the game does not change. If you are in check, there is no search, because you must answer the check first. |
| `savegame <file>` | Appends the game to a PGN file, with the tags `Event`, `Site`, `Date`, `Round`, `White`, `Black`, `Result`, with a loaded profile `SiCEProfile` (its file name), with `UCI_LimitStrength` `SiCEElo` for odds games or games from a FEN `SetUp` and `FEN`, and `ECO` and `Opening` if the opening has a name. After a resignation or an agreed draw the PGN has that result; a running game is saved with result `*`. |
| `loadgame <file> [n]` | Sets up game `n` (default 1) of a PGN file with all its moves, to continue playing or to step back with `undo`. SiCE is in `force` mode afterwards; `go` lets it play the side to move. |
| `autosave <file>` / `autosave off` | Appends every finished game to the PGN file, also after a resignation or an agreed draw. `autosave` alone shows the setting. |
| `draw` | Offers a draw. SiCE accepts if its last score is not better than a draw for it (−`Contempt`), or if it has offered a draw itself just before. |
| `analyze` | Endless search with one line per iteration, see [Analysis and annotation](#analysis-and-annotation). |
| `annotate <pgn> <out> [time <ms>] [margin <cp>]` | Comments the games of a PGN file, see [Analysis and annotation](#analysis-and-annotation). |
| `puzzles <pgn> <out> [time <ms>] [margin <cp>]` | Training positions from the games of a PGN file as EPD, see [Puzzles from your games](#puzzles-from-your-games). |
| `eval`, `perft`, `divide`, `bench`, `speedtest`, `epd`, `makebook`, `annotate`, `puzzles`, `datagen`, `checkprofile`, `fingerprint`, `playerstyle`, `montecarlo` | Tools, as in UCI mode. |
| `uci` | Switches to the UCI protocol. |
| `help` | Lists all commands. |
| `quit` | Exits. |

The board uses `KQRBNP` for White, `kqrbnp` for Black and `.` for empty squares, ranks 8 to 1
from top to bottom. The end of the game is reported as `Result: 1-0`, `0-1` or `1/2-1/2`
with the reason (mate, stalemate, 50-move rule, insufficient material, threefold repetition).
With `Can resign` SiCE resigns lost games (`SiCE resigns. Result: 0-1`). It offers a draw
(`SiCE offers a draw (type draw to accept)`) when the tablebases show a draw, or from move 40
when its last five scores were all within ±0.10; at most once every 20 half moves.

### Endgame training

**`new endgame <pieces>`** starts a new game from a random legal position. Name White's pieces
first, then Black's, both with the king: `KQK`, `KRK`, `KBBK`, `KBNK`, `KPK`, `KQKR`, `KRPKR`,
with 3 to 7 pieces in all (upper or lower case). You play White and move first, SiCE defends:

```
new endgame KBNK
Endgame KBNK: you play White, SiCE defends. White wins with best play.
```

- White wins every position that SiCE can look up: in the Syzygy tables (`SyzygyPath`) or else in
  the [built-in bitbases](#built-in-bitbases) for up to 4 pieces. The bitbases for 4 pieces without
  pawns take a few seconds the first time.
- Otherwise SiCE says `Result unknown: no table for this material.`, and the position may be a
  draw. This applies to 5 and more pieces without Syzygy. With 4 pieces and pawns (e.g. `KPKP`) the
  bitbases are computed in the background, which can take more than a minute; repeat the command
  later to get a won position.
- No side is in check, and White cannot capture, promote or give mate with the first move.
- For a material that White cannot win, such as `KNNK`, SiCE reports
  `No position found that White wins with KNNK` and the current game goes on.
- SiCE plays on to the end, even with `Can resign`. It uses the current `level` and strength; for
  the toughest defence leave `UCI_LimitStrength` off.
- `train on` works here as well: SiCE then reports a move that gives the win away, and `undo` takes
  it back. `hint` shows a good move, `hint 1` only its theme.
- With a fixed `RandomSeed` the same material always gives the same position.

### Hints in stages

`hint 1` to `hint 3` help you find the move yourself. Ask for the next stage only if you need it:

```
fen 1rbq1rk1/p1p1bppp/2p2n2/8/Q1BP4/2N5/PP3PPP/R1B2RK1 b - - 0 1
hint 1
Theme: a double attack
hint 2
Piece: rook on b8
hint 3
Hint: Rb4 (b8b4), score +3.66, depth 8
```

- All three stages speak about the same move. SiCE searches once, at the current `level`; the next
  stages answer at once. After a move, a new position or a new level SiCE searches again.
- `hint` without a number works as before: it searches every time and shows the move. The stages
  asked for afterwards belong to that move.
- Only the first theme that fits is named, for example `mate in 2`, `win material`, `threaten mate`,
  `a sacrifice`, `a double attack`, `a discovered attack`, `pin a piece`,
  `meet a threat to your material`, `a pawn break` or `develop a piece`. If nothing special is
  behind the move, SiCE says `improve your position`.
- The theme never names a square. Some themes imply the piece, such as `advance a passed pawn`.
- This fits well with `train on`: after a reported mistake type `undo`, then `hint 1`.

### Analysis and annotation

**`analyze`** searches the current position without end and prints one line per iteration:
depth, score, time, nodes and the best line in SAN, e.g.
`14  +0.34  0.2s  335560  e4 e5 Nf3 Nc6 Bc4`. The score is from the view of the side to
move, in pawns; `#3` means mate in 3, `-#2` mated in 2. While the analysis runs, a move,
`undo` or `new` (without arguments) changes the position and the analysis goes on there. `exit` (or `analyze`
again) ends it; any other command ends it as well and is then carried out.

**`annotate <pgn> <out> [time <ms>] [margin <cp>]`** (console mode, UCI mode or
`sice annotate …` on the command line) searches every main-line move of every game in the
PGN file and writes the games to `<out>`:

- after each move its evaluation from White's view with the depth, e.g. `{+0.35/14}`
  (mates without depth: `{#3}`);
- if the move was worse than SiCE's choice by at least `margin` centipawns (default 50), the
  mark `$2` (`?`), from three times the margin `$4` (`??`), and SiCE's better line (up to 8
  half-moves) as a variation with its evaluation;
- at the end of the game a summary for each side, e.g.
  `{White: avg loss 17 cp, 7 ?, 5 ?? | Black: avg loss 14 cp, 6 ?, 3 ??}`: the average loss
  per move against SiCE's choice in centipawns and the number of moves marked `?` and `??`;
- before it the same figures for each phase of the game, e.g.
  `{Phase middlegame: White: avg loss 31 cp, 5 ?, 3 ?? | Black: avg loss 12 cp, 2 ?, 1 ??}`;
- if the PGN has clock times (`%clk`, as in games from Lichess and Chess.com), the thinking times:
  `{Time: White: good moves 8.2 s, marked moves 15.3 s, longest 62.0 s (17. Nf3) | Black: …}`
  with the average for moves without and with a mark and the longest think;
- the original headers, plus `[Annotator "SiCE <version>"]` and, where they are missing, `ECO` and
  `Opening`. Original comments and variations are not copied.

The endgame begins when both sides together have at most 6 queens, rooks, bishops and knights. The
middlegame begins at 10, or earlier when a side has fewer than 4 of its own pieces left on its back
rank. The increment for the thinking times comes from the tag `TimeControl`; the first move of each
side has no time.

`time` is the search time per move in milliseconds (default 1000). Numbers outside the allowed
ranges (`time` 1–3600000, `margin` 1–10000), negative ones included, are set to the nearest
allowed value. A move that is not the
best one is searched a second time on its own, so a game of 80 half-moves takes up to about
`2 × 80 × time`. Chess960 games (`Variant "Chess960"`) are supported; games with another
variant or an invalid FEN are skipped. An illegal move ends the game there with a comment. Every
game needs at least one tag such as `[Event "?"]`; games without tags are not read.
For the average loss, evaluations count as at most ±10 pawns, mates included, so one missed
mate does not decide the whole figure. The figure depends on `time`: compare only games
annotated with the same setting.

If the file holds at least 10 games of the same player (same name in `White` or `Black`), SiCE
also estimates that player's performance from all these games together, e.g.
`info string annotate: player Miller games 12 avg loss 45 cp, performance about 1750 Elo (+-270)`:

- The scale is that of Lichess ratings in blitz and rapid games. The estimate is calibrated with
  games of human players from 800 to 2400; outside this range SiCE says `below 800 Elo` or
  `above 2400 Elo`. It is not meant for games of engines.
- It is rough: about two out of three players are within the range in brackets (±270 for 10 to 19
  games, ±230 from 20 games on). `time` hardly matters from 50 ms on; much shorter times give
  figures that are too low. A single game says far too little, so there is no figure for it.
- A line `info string annotate: phases Miller games 12 opening avg loss 21 cp, middlegame avg loss 58 cp, endgame avg loss 40 cp`
  shows in which phase the player loses most.
- Games from a set-up position, Chess960 games and games of fewer than 20 half-moves do not count,
  and there is no estimate while SiCE's playing strength is reduced.

SiCE reports `info string annotate: game <n> plies <n> marked <n>` the opening and the summaries for every game and finally
`info string annotate: wrote <out> games <n> marked <n> time <ms> ms`. An existing file is
overwritten.

```
sice annotate mygames.pgn mygames-annotated.pgn time 2000 margin 70
```

### Puzzles from your games

**`puzzles <pgn> <out> [time <ms>] [margin <cp>]`** (console mode, UCI mode or `sice puzzles …`
on the command line) looks for turning points in the games of a PGN file and writes them to
`<out>` as EPD, one position per line:

```
r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - bm Qxf7#; dm 1; pv Qxf7#; id "Smith - Jones, 2026.12.20, move 4";
```

`bm` is the solution, `pv` the line that follows (up to 8 half-moves) and `id` names the game
and the move. `ce` is the evaluation in centipawns for the side to move; for a mate `dm` gives
the number of moves instead. A position becomes a puzzle when

- the opponent's last move lost at least `margin` centipawns (default 200), or the player missed
  the best move; the position after the last move of the game counts as well;
- the best move is at least `margin` better than every other move (evaluations count as at most
  ±10 pawns, mates included);
- the second-best move does not win anyway (below +3.00), and the best move does not leave a
  lost position (at least −1.00);
- the player missed it, or it is more than simply taking back on the square where the opponent
  just captured.

`time` is the time per search in milliseconds (default 1000). `time` and `margin` have the same
ranges as in `annotate`, and numbers outside them are set to the nearest allowed value. Every position is searched once and
the turning points a second time, so a game of 80 half-moves takes about 80 to 160 times `time`.
SiCE always searches at full strength. The same position is written only once. Chess960 games,
other variants and games without tags are treated as in `annotate`; an illegal move ends the game,
and the position before it still counts. An existing file is overwritten.
SiCE reports `info string puzzles: game <n> plies <n> found <n>` for every game and finally
`info string puzzles: wrote <out> games <n> puzzles <n> time <ms> ms`.

The file works with [`epd`](#epd-test-suites), which checks how many of the puzzles an engine
setting solves:

```
sice puzzles mygames.pgn puzzles.epd time 2000
sice --option UCI_LimitStrength=true --option UCI_Elo=1500 epd puzzles.epd 1000
```

## UCI commands

SiCE implements the UCI protocol (April 2006): `uci`, `isready`, `ucinewgame`,
`position startpos|fen <FEN> [moves …]`, `go`, `stop`, `ponderhit`, `setoption`, `quit`.

`go` understands `wtime`, `btime`, `winc`, `binc`, `movestogo`, `movetime`, `depth`, `nodes`,
`mate`, `infinite`, `ponder` and `searchmoves`. `go mate <n>` starts the [mate solver](#mate-solver).

When the input ends (end of file on stdin, e.g. `printf "uci\nposition startpos\ngo depth 5\n" | sice`),
a running search with a natural end (`depth`, `nodes`, `mate`, `movetime`, clock) is finished and
its `bestmove` printed before SiCE exits; a trailing `quit` is not needed. `go infinite` and
`go ponder` are stopped at end of input.

Extra commands, also in UCI mode:

| Command | Effect |
| :-- | :-- |
| `d` / `print` | Board, `Fen: …`, `Key: …` (Polyglot key, 16 hex digits), side to move. |
| `eval` | Static evaluation of the current position, broken down by term (see below). |
| `explain` | The current position in words, see [The `explain` command](#the-explain-command). |
| `perft <depth> [FEN]`, `divide <depth> [FEN]` | Move generator check on the current (or given) position. |
| `bench [depth]` | Benchmark, see [Benchmark](#benchmark). |
| `speedtest [seconds]` | Nodes per second with 1 thread and with all threads, see [Speed test](#speed-test). |
| `epd <file> [ms]` | EPD test suite, see [EPD test suites](#epd-test-suites). |
| `makebook <pgn> <bin> […]` | Builds a Polyglot book from PGN games, see [Building a book from PGN](#building-a-book-from-pgn). |
| `annotate <pgn> <out> […]` | Comments the games of a PGN file, see [Analysis and annotation](#analysis-and-annotation). |
| `puzzles <pgn> <out> […]` | Training positions from the games of a PGN file as EPD, see [Puzzles from your games](#puzzles-from-your-games). |
| `datagen <out> <games> […]` | Self-play training data for the tuner, see [Training data from self-play](#training-data-from-self-play). |
| `checkprofile <file>` | Checks a personality profile without loading it, see [Personality profiles](#personality-profiles). |
| `fingerprint <profile> [games <n>] [depth <n>] [seed <n>]` | Style fingerprint of a profile from self-play, see [Personality profiles](#personality-profiles). |
| `playerstyle <pgn> <player> […]` | Playing style of a player and the most similar profiles, see [Style of a player](#style-of-a-player). |
| `montecarlo [games <n>] [depth <n>] [seed <n>]` | Monte Carlo analysis of the current position: SiCE plays `games` fast self-play games (default 100) at fixed `depth` (default 6) from it, choosing at random among moves within 0.25 pawns of the best one during the first 16 plies, and reports the win, draw and loss rates for the side to move and the eight most frequent continuations (three plies) with their results, e.g. `3...Nf6 4.Nc3 Bc5  5 games  +1 =3 -1  score 50.0 %`. Full strength, no book; `seed` (default 1) makes runs repeatable. A second opinion for unclear positions and opening lines, not a search mode (compare the option `Use MCTS`). |

Errors are reported as `info string …` and never stop the engine: unknown commands
(`info string unknown command: …`), unknown options (`info string unknown option: …`),
invalid values (`info string error: invalid value for …`), invalid FEN
(`info string error: invalid FEN`, the previous position stays; this includes FENs longer than
128 characters, a halfmove clock above 150, castling rights that do not match the position and an
en passant square on the wrong rank) and illegal moves in
`position … moves` (`info string error: illegal move …`, the moves before it are played).

## UCI options

Option names are case-insensitive. Spin values outside the range, however large, are clamped to the
nearest valid value (with an `info string warning`). `<empty>` means an empty string.

| Option | Type | Default | Range | Effect |
| :-- | :-- | :-- | :-- | :-- |
| `Hash` | spin | 64 | 1–65536 MB | Size of the transposition table. |
| `Threads` | spin | 1 | 1–256 | Number of search threads (Lazy SMP). |
| `NumaPolicy` | combo | `auto` | auto, none | `auto` binds the search threads to the NUMA nodes of large multi-processor machines (only with more than one node); `none` leaves it to the system (see *Large machines*). |
| `Large Pages` | check | true | – | Hash table in large pages where the system offers them (see *Large machines*). |
| `Clear Hash` | button | – | – | Clears the transposition table. |
| `Hash File` | string | `sice.hash` | path | File for `Save Hash to File` and `Load Hash from File`. |
| `Save Hash to File` | button | – | – | Writes the whole hash table to `Hash File` (not during a search). |
| `Load Hash from File` | button | – | – | Reads the hash table from `Hash File`; the table takes the size stored in the file. |
| `Never Clear Hash` | check | false | – | `ucinewgame` keeps the hash table (for long analyses). |
| `MultiPV` | spin | 1 | 1–256 | Number of principal variations shown. |
| `MultiPV_cp` | spin | 0 | 0–10000 | With `MultiPV` > 1: lines more than this many centipawns worse than the best line are not shown. 0 = show all. |
| `FiftyMoveDistance` | spin | 50 | 5–50 | For analysis: the search treats a position as drawn after this many moves without capture or pawn move (50 = the normal rule). Shows early which advantages cannot be converted. |
| `White Contempt` | check | false | – | `Contempt` counts from White's point of view instead of SiCE's side, so the evaluation does not jump between the moves of an analysis. It then also applies with `UCI_AnalyseMode`. |
| `Detect Fortress` | check | false | – | For analysis: reports when an advantage can probably not be won because the defender has a fortress (see *Search output*). Search and evaluation stay the same. |
| `Avoid Repetitions` | check | false | – | For analysis: in a won position the winning side does not move its pieces to and fro in the lines (see *Search output*). Can miss triangulation, so do not use it for pawn endings. |
| `Ponder` | check | false | – | Tells the GUI that SiCE can ponder. |
| `Can resign` | check | false | – | In console and XBoard mode SiCE resigns when its last three searches all scored at or below −`Resign threshold`. In UCI mode the GUI decides. |
| `Resign threshold` | spin | 700 | 100–10000 cp | Score for `Can resign`. |
| `Move Overhead` | spin | 50 | 0–5000 ms | Safety margin per move for GUI and network delays. |
| `Minimum Thinking Time` | spin | 20 | 0–5000 ms | With a clock (`wtime`/`btime`) SiCE plans at least this long per move, if the remaining time allows. A single legal move is still played at once. |
| `nodestime` | spin | 0 | 0–10000 | Nodes per millisecond. If > 0, the time management with a clock counts searched nodes instead of real time (nodes / `nodestime` = milliseconds), so test runs are reproducible regardless of machine load. 0 = real time. |
| `UCI_Chess960` | check | false | – | Chess960 mode (X-FEN and Shredder-FEN, castling as "king takes rook"). |
| `UCI_LimitStrength` | check | false | – | Limit the playing strength to `UCI_Elo`. |
| `UCI_Elo` | spin | 2800 | 800–2800 | Target Elo when the strength is limited. |
| `HumanErrors` | check | false | – | With limited strength: human-like errors by `UCI_Elo` (knowledge loss and an error window for the move choice, more errors in time trouble, see *Playing strength and style*). |
| `MoveError` | spin | 0 | 0–1000 | Error window in cp for the move choice; 0 = by `HumanErrors` (or off). |
| `BlunderError` | spin | 0 | 0–2000 | Larger error window in cp, used with probability `BlunderPercent`; 0 = by `HumanErrors` (or off). |
| `BlunderPercent` | spin | 0 | 0–100 | Probability in % of using `BlunderError` instead of `MoveError`; 0 = by `HumanErrors` (or off). |
| `SimulateThinkingTime` | check | true | – | With limited strength and a clock, SiCE plays easy moves quickly and takes longer for difficult ones (see *Playing strength and style*). |
| `Adaptive Strength` | check | false | – | With limited strength, `UCI_Elo` adapts during the game: weaker when SiCE is clearly better, stronger when it is clearly worse (see *Playing strength and style*). |
| `Adapt Between Games` | check | false | – | With limited strength, SiCE plays 50 Elo weaker after a game it won and 50 Elo stronger after one it lost (see *Playing strength and style*). |
| `StrengthFile` | string | `sice-strength.lrn` | path | File with the strength reached by `Adapt Between Games` (created when needed). |
| `OwnBook` | check | false | – | Use the opening book. |
| `MainBookFile` | string | `<empty>` | path | Main book (Polyglot). `BookFile` is an alias. |
| `GuideBookFile` | string | `<empty>` | path | Guide book (Polyglot), asked before the main book. |
| `BookFilter` | spin | 20 | 0–100 % | Drops book moves below this share of the total weight. |
| `BookBestMove` | check | false | – | Always play the book move with the highest weight. |
| `UseBook` | check | true | – | Rodent option: false switches the book off even with `OwnBook` (a profile may set it). |
| `VerboseBook` | check | false | – | Prints all book moves of the position with weight and share (`info string book …`). |
| `BookDepth` | spin | 0 | 0–500 | Use the book only up to this many plies of the game (0 = no limit). |
| `BookLearning` | check | false | – | Book learning: later games prefer book moves that led to good positions (see *Opening book*). |
| `BookLearnFile` | string | `sice.lrn` | path | File with the learned book data (created when needed). |
| `PositionLearning` | check | false | – | Position learning: remembers positions where its score fell and avoids them later (see *Position learning*). |
| `PositionLearnFile` | string | `sice-positions.lrn` | path | File with the learned positions (created when needed). |
| `PositionLearnMargin` | spin | 50 | 10–1000 cp | Score drop between two own moves from which a position is learned. |
| `SyzygyPath` | string | `<empty>` | path(s) | Syzygy folders, separated by `:` (macOS/Linux) or `;` (Windows). |
| `SyzygyProbeDepth` | spin | 1 | 1–100 | Minimum remaining depth for probes in the search with as many pieces as the largest usable table; smaller endgames are always probed. 8 is a good value for slow drives. |
| `SyzygyProbeLimit` | spin | 7 | 0–7 | Largest number of pieces that is probed; 0 switches the tablebases off without unloading them. |
| `Syzygy50MoveRule` | check | true | | Respect the 50-move rule; off: cursed wins and blessed losses count as wins and losses. |
| `Swindle` | check | false | | In a tablebase draw or loss, pick among the moves that hold the result (or resist longest) the one with the most practical chances. Games only, not in analysis. See [Endgame tablebases](#endgame-tablebases-syzygy). |
| `Bitbases` | check | true | – | Built-in win/draw/loss tables for up to 4 pieces, computed in memory (see *Endgame tablebases*). |
| `PersonalityFile` | string | `<empty>` | path | Loads a Rodent IV personality profile. |
| `OnlineBook` | check | false | – | Only in builds with `SICE_ONLINE`: ask the chessdb.cn opening database when the local book has no move (see *Online services*). |
| `OnlineBookLimit` | spin | 20 | 0–500 | Only with `SICE_ONLINE`: ask the online book up to this move number (0 = no limit). |
| `OnlineSyzygy` | check | false | – | Only with `SICE_ONLINE`: ask the Lichess tablebase for positions with up to 7 pieces that the local tables do not cover. |
| `Personality` | combo | `<none>` | profiles | Drop-down list of the profiles in `profiles/` next to the program (file names without `.txt`); the chosen one is loaded like `PersonalityFile`. `<none>` changes nothing. |
| `NpsLimit` | spin | 0 | 0–5000000 | Limits the nodes per second (0 = off). |
| `EvalBlur` | spin | 0 | 0–5000000 | Random noise added to the evaluation (0 = off). |
| `SearchSkill` | spin | 10 | 0–10 | Search quality (10 = full). |
| `Selectivity` | spin | 175 | 10–500 | Strength of the search reductions (Rodent default 175). |
| `SlowMover` | spin | 100 | 10–500 % | Scales the thinking time. |
| `Contempt` | spin | 0 | −500–500 cp | Value of a draw from SiCE's point of view is −Contempt. |
| `Dynamism` | spin | 100 | 0–200 % | Weight of the dynamic part of the evaluation (piece activity, king safety, threats). Higher = more active, lower = more static play; see *Evaluation parameters*. |
| `UCI_AnalyseMode` | check | false | – | Set by the GUI during analysis: no opening book (local or online) and no contempt (`Contempt`, `UCI_Opponent`, `UCI_RatingAdv` are ignored). |
| `PrintPv` | check | true | – | Rodent option: false suppresses the `info depth … pv` and `currmove` lines (only `bestmove` is sent). |
| `Taunting` | check | false | – | After each search a short comment on the game as `info string` (see *Playing strength and style*). |
| `Language` | combo | `English` | English, German | Language of `explain`, `why` and `hint`, see [Explanations in German](#explanations-in-german). |
| `CastleNotation` | combo | `move` | move, O-O, take | How castling is sent in standard chess: `e1g1` (move), `O-O`/`O-O-O`, or king takes rook (`e1h1`, take). Input accepts all three. Chess960 always uses king takes rook. |
| `UCI_ShowWDL` | check | false | – | Adds `wdl <win> <draw> <loss>` (per mille) to the `info` lines (see *Search output*). |
| `NormalizeEval` | check | false | – | Calibrated scores: the shown `score cp` is scaled so that +1.00 means a 50 % chance to win at this point of the game (see *Search output*). The search itself is unchanged. |
| `Armageddon` | combo | `Off` | Off, White Must Win, Black Must Win | A draw counts as a loss for the side that must win (Armageddon tie-breaks). |
| `Skill Level` | spin | 20 | 0–20 | Weaker play by choosing among several lines (20 = full strength; see *Playing strength and style*). |
| `Variety` | spin | 0 | 0–100 cp | Chooses randomly among nearly equal moves at full strength (0 = off). |
| `UCI_Opponent` | string | `<empty>` | text | Sent by the GUI: `<title> <Elo or none> <computer or human> <name>`. With an Elo, SiCE adjusts its contempt (see *Playing strength and style*). |
| `UCI_RatingAdv` | spin | 0 | −10000–10000 | Elo advantage of SiCE over the opponent; once set, it is used instead of the Elo in `UCI_Opponent`. |
| `UCI_EngineAbout` | string | version, author, license, project page | – | Information about SiCE that a GUI can show. Read-only: setting it has no effect. |
| `RandomSeed` | spin | 0 | 0–2147483647 | 0 = new random seed per game; otherwise fixed seed for all random decisions (reproducible tests). |
| `Debug Log File` | string | `<empty>` | path | Logs all input (`>>`) and output (`<<`) with time stamps. |
| `Minimal Reporting` | spin | 0 | 0–100 | No `info` lines for search depths below this value (0 = all lines); see *Search output*. |
| `Tactical Mode` | check | false | – | Analysis mode with less pruning, for combinations that the normal search misses: no razoring, reverse futility, futility or late move pruning, milder late move reductions, longer extensions. Plays weaker in games. |
| `Tactical Threads` | spin | 0 | 0–255 | Only this many of the threads search as in `Tactical Mode`, the others search normally. Needs `Threads` above 1: the main thread always searches normally, so at most `Threads` − 1 have an effect. No effect with `Tactical Mode`, which already covers all threads. In tests the normal search solved more puzzles, see [EPD test suites](#epd-test-suites). |
| `Use LMR` | check | true | – | Late move reductions on/off. |
| `Null Move Pruning` | check | true | – | Null move pruning on/off (off helps in zugzwang-heavy endgame analysis). |
| `Reduction` | spin | 100 | 0–200 | Strength of the late move reductions in percent (0 = none, 200 = double). |
| `Use MCTS` | check | false | – | Search with Monte Carlo tree search instead of alpha-beta (see *Monte Carlo tree search*). |
| `MCTS Explore` | spin | 4 | 0–1000 | Exploration of the tree search in hundredths (higher = wider, lower = deeper). |
| `MCTS Hash` | spin | 64 | 1–4096 MB | Memory for the search tree. |

Changes to `Hash` and `Threads` during a search take effect with the next search.

## Playing strength and style

Without a profile and with `UCI_LimitStrength` = false SiCE plays at full strength.

- **`UCI_LimitStrength` + `UCI_Elo`:** the Elo sets `NpsLimit`, `EvalBlur` and the book depth
  together. The values come from the table *Calibration* below, which was fitted to games against
  Stockfish with limited strength. Between two rows the speed grows geometrically and the noise
  linearly. Book depth = NpsLimit · 256 / 100000 plies (unlimited above 100000 nps).
  Before the speed is computed, the Elo is scattered randomly by up to ±25 (reproducible with
  `RandomSeed`). While the limit is on, the `NpsLimit` and `EvalBlur` options are not used.
  Setting `UCI_Elo` or `UCI_LimitStrength` prints the effective values:
  `info string strength: elo <e> nps <n> blur <b> bookdepth <d>` (`elo full` without limit).
- **`SimulateThinkingTime`** (default on): with `UCI_LimitStrength` and a clock (`wtime`/`btime`)
  SiCE spreads its time like a human opponent. Forced moves, book moves and obvious recaptures come
  after 10–30 % of the planned time (a recapture whose search is still busy after up to 60 %), other
  moves after at least 50–100 %. A difficult decision, where the best move keeps changing or several
  moves are almost equally good, takes up to 75 % of the planned time longer, but never in time
  trouble or beyond the hard limit. `stop` ends the wait at once.
  No effect with full strength, `movetime`, `depth`, `nodes` or `infinite`, also if a clock is given too.
- **Human errors** (`HumanErrors`, default off; `MoveError`, `BlunderError`, `BlunderPercent`):
  weaker levels should miss positional ideas and blunder now and then instead of playing
  randomly. With `UCI_LimitStrength` and `HumanErrors`, below 2200 Elo (b = 2200 − Elo):
  - *Knowledge loss:* all evaluation terms except material and piece-square tables are scaled
    to 100 − b · 60 / 1400 % (at least 40 %, e.g. 58 % at 1200 Elo).
  - *Error window:* `MoveError` = min(b / 14, 100) cp, `BlunderError` = min(b / 3, 450) cp,
    `BlunderPercent` = min(b / 100, 14) %. For each move SiCE searches at least 4 lines; each
    line gets a random error between 0 and the window (`BlunderError` with probability
    `BlunderPercent`, else `MoveError`), and the line with the highest sum is played. So a
    weaker move is only played if it lies within the window; never when a mate is on the
    board. The choice is reproducible with `RandomSeed`.
  - *Time trouble:* with a clock (`wtime`/`btime`) and `HumanErrors`, the errors grow when SiCE's
    own time runs low. Below a reserve of 30 s (remaining time plus 10 increments), `MoveError`
    rises linearly to twice and `BlunderPercent` to three times its value at 0 s. With fewer than
    30 moves to the next time control (`movestogo`) the remaining time counts 30 / `movestogo`
    times. With 3 s or more increment there is no time trouble. In time
    trouble SiCE reports `info string time trouble: moveerror <m> blunderpercent <p>`. Measured
    against the same level without this effect, both sides in full time trouble for the whole
    game (300 games each): about −120 Elo at 800, −115 at 1200, −55 at 1600 and −30 at 2000
    (each ±35 to ±40, so the value at 2000 is within the margin of error).
  `MoveError`, `BlunderError` and `BlunderPercent` above 0 replace the values from the Elo and
  also work without `UCI_LimitStrength` (e.g. in a profile); time trouble does not change a
  `MoveError` or `BlunderPercent` set this way. The strength line then also shows
  `knowledge <k> moveerror <m> blundererror <b> blunderpercent <p>`. `eval`, `bench`, `hint`,
  `why`, `train` and `montecarlo` always use the full evaluation. The calibration of the Elo levels
  holds without `HumanErrors`; with it the levels play somewhat weaker.
- **`Adaptive Strength`** (default off): with `UCI_LimitStrength`, the strength follows the game.
  After each of SiCE's own searched moves with a clock or `movetime`, a score above +150 cp
  lowers the Elo by 50, a score below −150 cp raises it by 50, and otherwise the Elo moves 25
  back towards `UCI_Elo`. The change stays within ±600 Elo (and 800–2800) and is reported with
  the next `go` as
  `info string adaptive strength: score <cp> elo <elo> (offset <±n>)`. `ucinewgame` starts again
  at `UCI_Elo`. Book moves, analysis (`infinite`) and `depth`/`nodes` searches do not count.
- **`Adapt Between Games`** (default off): with `UCI_LimitStrength`, SiCE settles over several games
  at a strength that suits you. After a game it won, the next one is 50 Elo weaker, after a loss
  50 Elo stronger, after a draw the same (800–2800). The strength does not change during a game.
  It is kept in `StrengthFile` (one line: `UCI_Elo`, adapted Elo, games) in the working directory
  and belongs to the `UCI_Elo` you set: with another `UCI_Elo` SiCE starts again there. To start
  over, delete the file. After a counted game SiCE reports
  `strength between games: SiCE won, next game elo 1450 (UCI_Elo 1500, games 1)`.
  - Console: mate, draws and SiCE's resignation count, but not `force`, odds games and endgame
    training. XBoard: the result sent by the GUI counts.
  - UCI: the GUI does not tell SiCE the result. At `ucinewgame` or `quit` SiCE takes it from its
    last search: mate, or a score of at least ±5.00. Otherwise, and in games with fewer than 5 moves
    by SiCE, nothing changes. A loss on time or a resignation in an unclear position is not seen.
  - With `Adaptive Strength` as well, each game starts at the adapted Elo and varies around it.
  - Give each SiCE its own `StrengthFile` if several run at the same time.
- **`NpsLimit`:** limits the nodes per second (from root depth 2 on; the search then runs on one
  thread). With a clock (`wtime`/`btime`) SiCE then also stops in the middle of a search depth
  when the planned time is used up, so that weak levels do not burn their clock: without an
  increment they plan about 1/30 of the remaining time per move. A limit set by `UCI_Elo` does not
  slow down `go depth` and `go nodes` without a clock: the move would be the same, only later.
  **`EvalBlur`:** adds a reproducible offset between −EvalBlur/2 and +EvalBlur/2 to
  the evaluation, depending on the position and the game seed (`RandomSeed`); `eval` shows it.
- **`SearchSkill`** (0–10) switches search techniques off from the top, as in Rodent IV:
  below 8 no reverse futility pruning, below 7 no aspiration windows, below 6 no late move
  pruning, below 5 no futility and SEE pruning, below 4 no razoring, below 3 no late move
  reductions, below 2 no null move, 0 also no transposition table cutoffs.
- **`Selectivity`** (Rodent default 175) scales the late move reductions; quiet moves whose
  history score is at least (Selectivity − 100) % of the maximum are never pruned or reduced.
- **`SlowMover`** scales the thinking time, **`Contempt`** the value of a draw. With less than
  1.5 seconds left SiCE plans shorter moves (down to half the normal time) and keeps a reserve,
  so that it does not lose on time in bullet games.
- **`Skill Level`** (0–20, default 20 = off) weakens SiCE in another way than `UCI_Elo`: it
  searches at least 4 lines to depth 1 + level and then picks one at random, preferring the
  better ones the higher the level (formula of Stockfish 11). The mistakes look more natural
  than with `EvalBlur`; mates are never given away. It can be combined with `UCI_LimitStrength`.
  Rough guide from self-play at 6 s + 0.06 s: level 18 is about 380 Elo weaker than full
  strength, level 10 loses almost every game against it.
- **`Taunting`** (default false): after each search SiCE comments on the game with an
  `info string` line, depending on its score, the change since its last move (a big jump reads
  as a blunder) and whether it captures. Pure entertainment, it does not change the play.
- **Repetitions:** the search recognises early when a single move can repeat a position, so a
  forced repetition is scored as a draw a few plies sooner. A position that occurred only once
  earlier in the game does not count as a draw yet, because the opponent can still deviate; the
  third occurrence does.
- **`Variety`** (0–100 cp, default 0): each root move gets a random bonus of up to `Variety` cp
  for the search, so SiCE varies its play among nearly equal moves, also after the book. Moves
  that lose material are not chosen; the shown score excludes the bonus. Reproducible with
  `RandomSeed`. Only with `MultiPV` 1 and not in MCTS mode. 10–20 is a good range.
- **`Armageddon`:** `White Must Win` or `Black Must Win` makes every draw (repetition, 50-move
  rule, insufficient material, stalemate) worth −3000 cp for the side that must win and +3000 cp
  for the other side; `Contempt` is ignored then. `Off` (default) plays normal chess.
- **Opponent:** with `UCI_RatingAdv`, or an Elo in `UCI_Opponent` (compared with `UCI_Elo` when
  the strength is limited, else 2800), SiCE adds 1 cp contempt per 10 Elo advantage, at most
  ±50 cp: it avoids draws against weaker opponents and accepts them more readily against
  stronger ones. It reports `info string opponent: rating advantage <a> contempt <±c>`.

Calibration (without the random scatter):

| Elo | NpsLimit | EvalBlur | Book depth (plies) |
| --: | --: | --: | --: |
| 800 | 14 | 940 | 0 |
| 900 | 17 | 795 | 0 |
| 1000 | 20 | 650 | 0 |
| 1100 | 28 | 505 | 0 |
| 1200 | 38 | 360 | 0 |
| 1300 | 60 | 230 | 0 |
| 1400 | 96 | 100 | 0 |
| 1500 | 171 | 0 | 0 |
| 1600 | 2 800 | 0 | 7 |
| 1700 | 4 233 | 0 | 10 |
| 1800 | 6 400 | 0 | 16 |
| 1900 | 8 466 | 0 | 21 |
| 2000 | 11 200 | 0 | 28 |
| 2100 | 12 961 | 0 | 33 |
| 2200 | 15 000 | 0 | 38 |
| 2300 | 20 125 | 0 | 51 |
| 2400 | 27 000 | 0 | 69 |
| 2500 | 39 230 | 0 | 100 |
| 2600 | 57 000 | 0 | 145 |
| 2700 | 110 959 | 0 | unlimited |
| 2800 | 216 000 | 0 | unlimited |

Measured with this table at 10 s + 0.1 s, 200 games per level against Stockfish 19 with `UCI_Elo`
(level 1200 against its lowest level, 1320), up to 2000 with version 0.3.79, from 2200 with 0.3.81;
the 95 % error is about ±50 Elo:

| Level | 1200 | 1400 | 1600 | 1800 | 2000 | 2200 | 2400 | 2600 | 2800 |
| -- | --: | --: | --: | --: | --: | --: | --: | --: | --: |
| Measured | 1242 | 1470 | 1593 | 1812 | 2024 | 2172 | 2369 | 2617 | 2784 |

The levels below 1200 were not measured themselves. With more time per move the levels
play stronger than their number, because the speed is limited, not the number of nodes per move.

### Calibrating the Elo levels

`tools/elo-calibration/elo_calibrate.py` measures how strong the `UCI_Elo` levels really play.
It needs Python 3 and fastchess or cutechess-cli in `PATH` and plays SiCE at each level against
reference engines with a known rating (for example CCRL values from the competitor list):

```sh
python3 tools/elo-calibration/elo_calibrate.py --sice build/sice \
    --opponent "Laser 1.7=/opt/engines/laser:3337" \
    --opponent "Texel 1.07=/opt/engines/texel:3186" \
    --levels 1200,1600,2000 --games 200 --tc 10+0.1 \
    --openings openings.epd --concurrency 4 --out calibration.md
```

- `--opponent "name=command:elo"` (repeatable): reference engine and its rating. Choose
  opponents close to the measured levels; a score of 0 % or 100 % gives only a bound.
- `--levels`, `--games` (per level and opponent), `--tc`, `--openings` (`.epd` or `.pgn`, each
  opening with both colours), `--concurrency`, `--threads`, `--sice-option name=value`.
- `--runner auto|fastchess|cutechess`, `--workdir` (PGN files and logs, default
  `elo-calibration/`), `--reuse` (keep finished matches), `--dry-run` (print the commands only),
  `--max-deviation` (tolerance, default 200 as in the specification).

The report lists per level the games, score, measured performance (maximum likelihood over all
opponents) with a 95 % error, the deviation from the requested Elo and whether it is within the
tolerance; then the results per opponent and a linear fit `measured = a · UCI_Elo + b` with a
table of the `UCI_Elo` setting for a wanted strength. SiCE itself is not changed.

## Opening book

SiCE reads Polyglot books (`.bin`). With `OwnBook` = true it asks `GuideBookFile` first and
then `MainBookFile` (alias `BookFile`) before every search; on a hit it answers `bestmove`
at once, without a search. Not used for `go infinite`, `go ponder`, `go mate`, `go searchmoves` and in Chess960 mode.

- **Choice:** random, weighted by the book weights. `BookFilter` drops moves whose weight is
  below that percentage of the total weight; `BookBestMove` = true always plays the heaviest
  move. The same `RandomSeed` gives the same choice.
- **Book depth:** with a limited strength (or an `NpsLimit` from 1 to 100000) the book is only used up to
  the book depth, NpsLimit · 256 / 100000 plies (see the calibration table above). `BookDepth` (plies, 0 = no limit) limits it in
  any case; the smaller limit wins.
- **Book learning:** with `BookLearning` = true SiCE remembers the book moves it played in a
  game. The average score of its first 6 searches after the book (at least 2, if the game ends
  earlier) rates these moves and is stored in `BookLearnFile` (default `sice.lrn` in the working
  directory). In later games the weight of a rated move is multiplied by (100 + average) / 100,
  between 10 % and 300 %: openings that went well are played more often, bad ones less often.
  Delete the file to forget everything.
- **Rodent options:** `UseBook` = false switches the book off as well (profiles may set it);
  `VerboseBook` = true prints all book moves of the position with weight and share as
  `info string book main: e2e4 120 (60%) d2d4 80 (40%)`. `UCI_AnalyseMode` also switches the
  book off.
- **Search path:** the name as given (absolute or relative to the working directory), then
  `books/<name>` and `<name>` next to the SiCE program.
- **Missing file:** `info string error: book not found: <name>`; SiCE plays without that book.
  Book paths from personality profiles that do not exist are skipped silently.
- **Empty or damaged file:** `info string error: book is empty: <name>` or
  `info string error: book is damaged: <name>`; SiCE plays without that book. A book counts as
  damaged if its size is not a multiple of 16 bytes or its entries are not sorted by key, for
  example after an interrupted download or if the file is not a Polyglot book.

### Checking the book in console mode

`book` lists the moves of the current position, first from `GuideBookFile`, then from
`MainBookFile`, heaviest first. It also works while `OwnBook` is off:

```
setoption name MainBookFile value mybook.bin
book
Main book: mybook.bin
  e4      e2e4   weight   120   60%
  d4      d2d4   weight    80   40%
SiCE does not use the book here: OwnBook is off
```

- The weights are those of the file, before `BookFilter` and `BookLearning`. So a move in the list
  can be one that SiCE never plays, for example with a share below `BookFilter`.
- SiCE plays from the guide book first; the main book only counts if the guide book has no usable move.
- The last line appears only if SiCE would not ask the book in this position, and names the reason
  (`OwnBook`, `UseBook`, `UCI_AnalyseMode`, Chess960, `BookDepth` or the limited strength).
- `no moves for this position`: the position is not in that book. Without any book:
  `No book open. Set one with: …`.

### Building a book from PGN

`makebook <pgn> <bin> [plies <n>] [min <n>] [side white|black|both] [player <name>]` (UCI mode, console mode
or `sice makebook …` on the command line) builds a Polyglot book from the main lines of the
games in a PGN file, for example your own personality book:

```
sice makebook games.pgn books/mybook.bin plies 24 min 5 side white
```

- `plies` (default 30): how many half-moves of each game go into the book.
- `min` (default 3): a move needs at least this many games to be kept.
- `side` (default `both`): only White's or only Black's moves, e.g. for a repertoire book.
- `player` (default all players): only the moves of this player, with the name written as
  explained in [Style of a player](#style-of-a-player). The book then contains what the player
  scored with, so SiCE can play the openings of your next opponent against you:
  `sice makebook games.pgn books/opponent.bin min 1 player Carlsen, Magnus`. Together with `side`
  it covers only the games with that colour. Games without the player count as skipped.
- **Weights:** every game gives the move that was played 2 points for a win and 1 for a draw
  of the side that played it, nothing for a loss. Moves that never scored are left out. If a
  weight is larger than 65535, all weights are scaled down in proportion.
- Games without a result (`*`), Chess960 games and games with a Chess960 start position are
  skipped. An illegal or unreadable move ends the game at that point; the moves before it count.
- SiCE reports `info string makebook: games … used … skipped … bad moves … positions …` and
  `info string makebook: wrote <bin> entries … positions … time … ms`, or
  `info string error: makebook: …`. An existing file is overwritten.

## Endgame tablebases (Syzygy)

`setoption name SyzygyPath value <folders>` loads Syzygy tables (`.rtbw` WDL and `.rtbz` DTZ,
up to 7 pieces) via Fathom. Several folders are separated by `:` (macOS, Linux) or `;`
(Windows). SiCE answers `info string syzygy: <n> tables, max <k> pieces`, or
`info string error: no Syzygy tables found in <folders>` (tablebases off).
`<empty>` switches the tablebases off.

- **In the search** the WDL tables replace the evaluation of positions with at most k pieces,
  right after a capture or pawn move and without castling rights.
- **At the root** the DTZ tables keep only the moves that preserve the best result under the
  50-move rule; the search then chooses among them. A won root position is shown as
  `score cp 19999` (lost: `-19999`) unless the search finds a mate.
- `tbhits` counts the tablebase probes, including the built-in bitbases.
- **Controlling the probes** (useful on slow drives): `SyzygyProbeLimit` caps the number of
  pieces (e.g. 5 to use only the 5-piece tables of a 6-piece set). `SyzygyProbeDepth` lets the
  search probe positions with as many pieces as the largest usable table only at that remaining
  depth or more; smaller endgames are always probed. For tables on a hard disk set
  `SyzygyProbeDepth` to 8: this is what Komodo calls "Smart Syzygy". The many probes at low depth
  then go only to the smaller tables, which are small enough to stay in memory, and the large
  tables are read much less often. 100 keeps them out of the search almost completely. On an SSD
  keep the default 1. The root is always probed. `Syzygy50MoveRule` off treats wins that
  need more than 50 moves (cursed wins) as wins, for games without the 50-move rule.
- **Swindle mode** (`Swindle` = true): if the root position is a tablebase draw, SiCE still
  plays only moves that keep the draw, but chooses among them by a normal search without
  tablebases and bitbases below the root, so it keeps the position that is hardest for the
  opponent instead of the first drawing move. In a lost position it plays only the moves with the
  longest way to the loss (largest DTZ) and chooses among them the same way. The reported score
  stays the tablebase result. Not active with `go infinite` or `UCI_AnalyseMode`.

### Built-in bitbases

Without Syzygy files SiCE still knows the result of every position with up to 4 pieces
(kings included), for example KPK, KRKP, KQKR or KPKP. Option `Bitbases` (default on):

- The tables are not shipped as files. When a game reaches at most 6 pieces, SiCE computes
  the tables that captures and promotions can reach, in a background thread (about 0.1 s for
  3 pieces, a few seconds to about a minute for 4 pieces with pawns, 2 to 4 MB each). The
  search uses each table as soon as it is ready; the first moves of such an endgame can
  therefore differ between runs. `Bitbases` off makes the search fully reproducible.
- **In the search** a known draw ends the line with the draw score. A known win or loss adds
  ±1000 cp to the evaluation, so the evaluation still leads to the mate or conversion.
- Syzygy tables take precedence where they answer. The bitbases ignore the 50-move rule
  (no 4-piece win needs more than 50 moves) and positions with castling rights or an en
  passant square. `bench` does not use them.

## Large machines: large pages and NUMA

- **`Large Pages`** (default on): the hash table asks for large memory pages, which saves
  address translation and makes big tables faster (about 15–20 % more nodes per second with
  1 GB hash in a test on Linux). Linux uses transparent huge pages (unless they are set to
  `never`); Windows needs the right "Lock pages in memory" for the user (Local Security
  Policy), otherwise normal pages are used; macOS uses normal pages. After setting the option
  SiCE reports `info string large pages: on|off`.
- **`NumaPolicy`** (default `auto`): on machines with several NUMA nodes (multi-socket servers,
  some large AMD processors) each search thread is bound to a node in turn, and the hash table
  is cleared by the bound threads, so that its memory is spread over the nodes. With one node
  (normal desktops, all Macs) nothing changes. `none` switches the binding off. SiCE reports
  `info string numa: <n> node(s), binding on|off`.

## Position learning

With `PositionLearning` = true SiCE learns from its own mistakes across games, like Crafty's
position learning. After each of its own game searches (with a clock or `movetime`, at full
strength, not in analysis) it compares the score with that of its previous own search. If the
score fell by at least `PositionLearnMargin` cp (default 50), the new search found a problem
that the earlier one missed: SiCE saves that position with the search result (best move,
score, depth) in `PositionLearnFile` (default `sice-positions.lrn` in the working directory)
and reports `info string position learning: score fell from <a> to <b>, position saved (<n> learned)`.

Before every search the learned positions are loaded into the hash table. When SiCE later
reaches a position from which the learned one can be reached, the search already knows the
deeper result and avoids walking into the same line again, which helps above all against
opponents with a fixed repertoire. The file holds at most 100 000 positions, one per line
(`<key> <move> <score> <depth>`); delete it to forget everything. Mate and tablebase scores
are not learned.

## Persistent hash

For long analyses and correspondence games the hash table can be kept on disk:
`setoption name Hash File value <file>`, then `setoption name Save Hash to File` after the
analysis, and later `setoption name Load Hash from File` to continue where you stopped. The
file has the size of the hash table (`Hash` MB); loading takes that size over. SiCE answers
`info string hash saved: …` / `info string hash loaded: …` or an `info string error: …`.
`Never Clear Hash` keeps the table across `ucinewgame`. A hash file only fits SiCE builds on
machines with the same byte order; other files are rejected.

## Monte Carlo tree search

`setoption name Use MCTS value true` replaces the alpha-beta search by a Monte Carlo tree search
(UCT). It plays differently and gives cheap additional lines with `MultiPV`, but it is clearly
weaker than the normal search; use it for analysis or variety, not for maximum strength.

- Only the main thread searches; `Threads` has no effect in this mode.
- Every new position in the tree is valued by a quiescence search. Mates found in the tree are
  proven and shown as `score mate`. The move played is the one visited most often.
- `MCTS Explore` sets how wide the tree grows (default 4 = 0.04, best in games). Low values may
  miss sacrifices; for tactical analysis try 25 to 50. `MCTS Hash` is the tree memory;
  when it is full, the search continues without growing the tree.
- `go depth N` ends when the main line is N half moves long. `info depth` is the length of the
  main line, `seldepth` the deepest point of the tree. Output comes about once per second.

## Mate solver

`go mate <n>` asks: can the side to move force mate in at most n moves? A proof-number search
answers it. It is made for chess problems and proves its answer against every defence:

```
position fen kbK5/pp6/1P6/8/8/8/8/R7 w - - 0 1
go mate 2
info depth 3 seldepth 3 multipv 1 score mate 2 nodes 128 … pv a1a6 b7a6 b6b7
bestmove a1a6 ponder b7a6
```

- The limit grows move by move, so SiCE normally finds the shortest mate. If that takes long, it
  also tries the full n; a mate found that way may not be the shortest, and SiCE says so:
  `info string a shorter mate is not excluded, no mate in 3`.
- `info string no mate in <n>` means it is proven that there is no mate in n moves or fewer. SiCE then
  ends the search with the move of a normal search to depth 8, which runs first.
- Quiet positions with many pieces take long from about n = 5 on. `movetime`, `nodes`, the clock or
  `stop` end the search; then `info string mate search stopped, no mate in <k>` tells how far the
  proof got. `depth <d>` limits the mate to d half moves.
- With `MultiPV` above 1 SiCE looks for further first moves that also mate in at most n (second
  solutions, "cooks"). To check only certain first moves, add `searchmoves`.
- The search runs on one thread (`Threads` has no effect) and ignores the opening book, Syzygy at
  the root, `Use MCTS` and all strength limits. The 50-move rule and positions that already
  occurred twice in the game count as draws.
- Its table takes up to the size of `Hash` in addition, at least 64 MB, only while it runs.

## Online services (optional)

Only in builds made with `cmake -DSICE_ONLINE=ON` (needs libcurl; the standard build has no
network code and does not show these options). All three options are off by default; with them
off SiCE never opens a network connection.

- **When SiCE asks:** only for a game move (`go` with a clock or `movetime`), not for `go depth`,
  `nodes`, `mate`, `searchmoves`, `infinite` or `ponder`, not with `MultiPV` > 1, not in Chess960
  and not with less than 5 s on its own clock.
- **Order:** local book, then `OnlineSyzygy`, then `OnlineBook`, then the normal search.
- **`OnlineSyzygy`** asks `tablebase.lichess.ovh` for positions with at most 7 pieces, no castling
  rights, and more pieces than the local Syzygy tables cover. SiCE plays the best move and reports
  `info string online syzygy: <result> dtz <n>`.
- **`OnlineBook`** asks chessdb.cn (`querybest`) up to move number `OnlineBookLimit` and reports
  `info string online book: <move>`. After the first position without an answer SiCE stops asking
  until the next `ucinewgame`.
- **Failures:** each request waits at most 1 s. On any error, timeout or illegal answer SiCE
  searches normally; the waiting time is taken from its clock. Requests are sent one at a time;
  after an HTTP 429 answer (too many requests) the service is not asked for 60 s.
- **Testing:** the environment variables `SICE_CHESSDB_URL` and `SICE_LICHESS_TB_URL` replace the
  service addresses, for example with a local test server.
- **Terms of use:** Lichess allows API use in own applications within reasonable limits (one
  request at a time, one minute pause after HTTP 429). chessdb.cn publishes no terms; please use
  it considerately.

## Personality profiles

`setoption name PersonalityFile value <file>` loads a Rodent IV personality profile unchanged.
A profile is a text file with one `setoption name <Name> value <Value>` per line; empty lines
and lines starting with `;` or `#` are ignored. In console mode use `profile <file>`.

- **Search path:** an absolute path; otherwise relative to the working directory; otherwise in
  the folder `profiles/` next to the SiCE program.
- **Opponent profiles:** a short portrait of each of the 40 profiles, with its style in numbers, is in the
  [documentation](https://silitho.github.io/SiCE/docs.html#opponent-profiles) and the
  [wiki](https://github.com/silitho/SiCE/wiki/Opponent-profiles).
- **Reset first:** before a profile is loaded, all profile options go back to their defaults:
  the evaluation parameters and `UCI_LimitStrength`, `UCI_Elo`, `NpsLimit`, `EvalBlur`,
  `SearchSkill`, `Selectivity`, `SlowMover`, `Contempt`, `BookFilter`, `MainBookFile`,
  `GuideBookFile`, `UseBook`, `HumanErrors`, `MoveError`, `BlunderError`, `BlunderPercent`. Later lines win; a `setoption` after the profile overrides the profile value.
- **Drop-down list:** the option `Personality` lists the profiles, read when SiCE starts. Choosing
  one loads it like `PersonalityFile`; `<none>` changes nothing. If `profiles/basic.ini` exists
  (Rodent's list of personality sets, shipped with SiCE), the list shows the names of the active
  set (`USE_PERSONALITY_SET_NO`, counted from 0; sets `all`, `distinct`, `famous`); without it,
  all `*.txt` files in `profiles/` by file name. Remove the `;` before `GUI_PERSONALITYSET` in
  `basic.ini` to get the option `PersonalitySet`, which switches the set; the GUI must read the
  options again (restart the engine) to show the new list. Other Rodent directives in
  `basic.ini` are ignored.
- **Anti-human profile:** `profiles/antihuman.txt` (`Personality` = `Antihuman`) is SiCE's own
  profile for games against people. It steers towards open, tactical positions with many pieces:
  contempt 15, it keeps the queen and rooks (`KeepQueen` 15, `KeepRook` 6) and values attack,
  mobility, piece pressure and open lines a little higher. In self-play at depth 6
  (`fingerprint antihuman games 40`) it draws half as often as the defaults (10 % instead of
  20 %), trades less and sacrifices more. Against engines it is not stronger: 300 games
  against the defaults gave −21 ± 30 Elo.
- **Endgame profile:** `profiles/endgame.txt` (`Personality` = `Endgame`) seeks trades and
  simplification: negative keep values (`KeepQueen` −120, `KeepRook` −40, `KeepKnight` and
  `KeepBishop` −25), less king attack and more weight for passed pawns. In 240 test games
  against the defaults (4000 nodes per move) the queens were off the board by move 30 in 83 %
  of the games, compared with about half with the defaults or with `rubinstein`. The trades cost
  strength: −81 ± 38 Elo in these games. A good sparring partner for endgame practice.
- **Swindler profile:** `profiles/swindler.txt` (`Personality` = `Swindler`) seeks speculative
  complications: contempt 40, it keeps its pieces (`KeepQueen` 40, `KeepRook` 10), counts
  material less (`Material` 88) and values king attack, pawn storms and activity more. In
  self-play (`fingerprint swindler games 100`) it sacrifices more often than the defaults (4.2
  instead of 2.6 per 100 plies), trades less (4.5 instead of 6.3) and draws less (11 % instead
  of 19 %). Against the defaults it scored −29 ± 41 Elo in 240 games. The profile is
  independent of the option `Swindle`, which only acts in tablebase draws and losses.
- **Unknown options** (for example `RiskyDepth`) are ignored silently; `Personality` and
  `PersonalityFile` inside a profile are ignored too (no nested profiles).
- **Faulty lines** are skipped with `info string warning: <file> line <n>: …` (for example a
  line without a value). The rest of the profile is still loaded.
- **Missing file:** `info string error: personality file not found: <file>`; nothing changes.
- `setoption name PersonalityFile value <empty>` resets all profile options to their defaults
  (full strength).
- **Checking a profile:** `checkprofile <file>` (UCI, console or `sice checkprofile <file>`)
  reads a profile without loading it and reports each problem as
  `info string checkprofile: line <n>: …`: unknown options with the closest valid name
  (`unknown option PawnShieldd (did you mean PawnShield?)`), values out of range or invalid,
  missing values, options set twice and unreadable lines. It ends with
  `info string checkprofile: no problems` or `… <n> problems`. Loading a profile still
  works as described above; unknown options such as Rodent's `RiskyDepth` are reported here
  but stay harmless.
- **Style fingerprint:** `fingerprint <profile> [games <n>] [depth <n>] [seed <n>]` (UCI,
  console or `sice fingerprint <profile>`) shows whether a profile really plays differently.
  SiCE plays `games` self-play games (default 20) at fixed `depth` (default 6) from random
  six-ply openings (`seed`, default 1), once with the default settings and once with the
  profile on both sides, and prints the numbers side by side: average game length, draw rate,
  captures, exchanges (recaptures), checks, pawn storm moves (pawn advances into the enemy
  half next to the enemy king) and sacrifices (moves that lose material by static exchange)
  per 100 plies, how often and on which move the sides castled. The last five rows measure
  aggressiveness with the definitions of the EAS tool (Engine Aggressiveness Statistics) by
  Stefan Pohl:
  - *Wins with a sacrifice:* share of the won games in which the winner was behind in material
    for at least 8 plies, by 1 pawn unit or more (pawn 1, knight and bishop 3, rook 5, queen 9).
    If only pawns are missing, it takes two pawns, or one pawn for 12 plies.
  - *Early sacs:* share of these sacrifices that were made early in the game.
  - *Short wins:* share of the won games that were at least 15 moves shorter than the average.
  - *Bad draws:* share of the draws, seen from each side, that ended before the endgame or after
    the side had won material. Draws in which the side itself was behind do not count as bad.
  - *Average length of won games* in moves.

  The limits for early and short follow from the average length of all won games of both runs
  and are shown in the table. `-` means that there was no game to count. Use 100 games or more
  for these rows: with 20 games they rest on a handful of wins and draws. SiCE ends clearly
  decided games early, so compare the values only with other `fingerprint` runs, not with
  published EAS lists. `<profile>` is a file or a
  name from `profiles/` with or without `.txt`. The profile that was active before is
  restored afterwards. Progress lines `info string fingerprint: <profile> game <n>/<games>`.
  Example: `sice fingerprint tal games 40`.

### Style of a player

`playerstyle <pgn> <player> [positions <n>] [depth <n>]` (UCI, console or `sice playerstyle …`)
helps you to prepare for an opponent. It measures how a player plays in the games of a PGN file
and names the personality profiles that come closest:

```
sice playerstyle games.pgn "Carlsen, Magnus"
```

- **Name:** upper and lower case, punctuation and the order of the words do not matter, but every
  word must occur in the name of the PGN file. An initial stands for the full word:
  `Carlsen, M` finds `Carlsen, Magnus`, and the other way round. The line `Player:` lists the
  spellings found, so you see at once if the games of a second player slipped in.
- **Style numbers:** the rows of `fingerprint`, once for the player and once for the opponents in
  the same games. The rates count per 100 of their own moves.
- **Similar profiles:** SiCE takes up to `positions` positions (default 1000) evenly from the
  games, after move 8 and only where the player had a choice. Every profile in `profiles/`
  searches them at fixed `depth` (default 5). The list shows the five profiles that choose the
  player's move most often, and the average of all profiles for comparison. `positions 0` skips
  this part. Numbers outside the allowed ranges (`positions` 0–100000, `depth` 1–20), negative
  ones included, are set to the nearest allowed value.
- **How sure is it?** Profiles agree with each other in most positions, so the values lie close
  together. The last line says over how many profiles the lead of the first one may be chance.
  In a test with eight profiles that each played 24 games (800 positions), the right profile
  came first three times out of eight and was among the first two five times; Marshall ended up
  in the middle of the list. So read the result as a hint, and use as many games as you can.
  For human players the list mostly shows which profiles play well: in 17,470 positions from games
  of Tal, the profile `tal` chose Tal's move in 35.0 %, the default values in 38.0 %. Of the
  profiles `tal`, `petrosian`, `karpov` and `kasparov`, `karpov` came first for all four players.
- Games without a result, Chess960 games and games with another variant are skipped. The profile
  that was active before is restored afterwards; the hash table is cleared.

To practise, load the profile (`setoption name PersonalityFile value …`) together with a book of
the player's openings (`makebook … player …`).

## Evaluation parameters (Rodent IV names)

Besides the options above, `uci` lists the evaluation parameters of Rodent IV under their
original names. The defaults are Rodent's values after Texel tuning on SiCE self-play games (version 0.3.23) and a fit to Stockfish scores (version 0.3.68). They can be set with `setoption` and by personality profiles. Names are case-insensitive.

| Group | Options |
| :-- | :-- |
| Piece values | `PawnValueMg`, `PawnValueEg`, `KnightValueMg`, `KnightValueEg`, `BishopValueMg`, `BishopValueEg`, `RookValueMg`, `RookValueEg`, `QueenValueMg`, `QueenValueEg` (defaults 67/126, 500/378, 528/410, 487/716, 1114/1103) |
| Material adjustments | `BishopPairMg`, `BishopPairEg`, `KnightPair`, `RookPair`, `MinorVsQueen`, `ExchangeImbalance`, `KnightLikesClosed`, `RookLikesOpen`, `Material` (weight in %) |
| Keeping pieces (own side only) | `KeepPawn`, `KeepKnight`, `KeepBishop`, `KeepRook`, `KeepQueen` |
| Piece-square tables | `PrimaryPstStyle`, `SecondaryPstStyle` (0–4), `PrimaryPstWeight`, `SecondaryPstWeight` |
| King safety and mobility | `OwnAttack`, `OppAttack`, `OwnMobility`, `OppMobility`, `FlatMobility`, `KingTropism`, `PawnShield`, `PawnStorm`, `PawnChains` |
| Pawns | `DoubledPawnMg`, `DoubledPawnEg`, `IsolatedPawnMg`, `IsolatedPawnEg`, `IsolatedOnOpenMg`, `BackwardPawnMg`, `BackwardPawnEg`, `BackwardOnOpenMg`, `PawnMass`, `PassedPawns` |
| Threats and space | `PiecePressure` (hanging and attacked pieces, only the part taken from Rodent), `Space` (central squares, default 0) |
| Pieces and patterns | `Lines` (rooks on open files and the 7th rank), `Outposts`, `FianchBase`, `FianchKing`, `ReturningB`, `blockedcpawn` |
| Stored, no effect | `PawnStructure` (unused in Rodent IV as well) |

`Dynamism` is a single control for the style, modelled on Komodo and not a Rodent parameter. It
scales four terms of the evaluation together: mobility, king safety, threats and space. Material,
piece-square tables, pawn structure, passed pawns and endgame knowledge keep their weight. 100
leaves the evaluation unchanged, 200 doubles these terms and 0 switches them off. It works on top
of the weights in the table, so it can also make a personality profile sharper or calmer; set it
after loading the profile, because loading a profile resets it to 100 unless the profile contains
its own `Dynamism` line. `eval` shows the scaled values. The default is tuned; other values are
meant for style, not for strength.

"Own" and "Opp" refer to the side SiCE plays (the side to move when the search starts; for
`eval`, the side to move). The short forms `PawnValue`, `KnightValue`, `BishopValue`,
`RookValue` and `QueenValue` set the Mg and the Eg value at once; they are accepted but not
listed. The internal Rodent names (for example `N_ATT1`, `PMG5`, `P_SH_2`) are accepted as
well, for tuning.

### The `eval` command

`eval` prints one line per term with the middlegame value (Mg), the endgame value (Eg) and
the value blended by game phase, then the total, the phase (24 = all pieces on the board,
0 = pawn endgame), the piece values in use and the score from White's point of view and
from the side to move's point of view. All term values are from White's point of view.
With `EvalBlur` (or a limited strength) an extra line `EvalBlur offset: <n>` shows the noise
included in the two scores. In drawish endgames (opposite-coloured bishops, rook endgames without
pawns or with two pawns on one file against none, wrong bishop and similar) the sum of the terms is
scaled down; a line `Draw scale: <n>/64` before the total shows the factor. The line `Complexity`
corrects the endgame value by how winnable the position is: many pawns, passed pawns, pawns on both
wings, advanced or distant kings add to the winning side's endgame value; a pawnless or blocked
position reduces it. The correction never changes the sign of the endgame value.

A queen against a rook or bishop pawn on the 7th rank counts as a draw (`Draw scale: 0/64`) if the
pawn's king supports it and the other king is too far away.

In rook endgames (only kings, pawns and one or two rooks on each side) the line `Passed pawns`
also scores how close both kings are to the promotion square of a passed pawn, whether the passed
pawn has a pawn on an adjacent file, that rook pawns are worth less, and enemy pawns attacked by the king.

```
Term                        Mg      Eg   Blended
Material                     0       0         0
Piece-square tables          0       0         0
Mobility                     0       0         0
King safety                  0       0         0
Pawn structure               0       0         0
Passed pawns                 0       0         0
Tempo                       14       7        14
Threats                      0       0         0
Space                        0       0         0
Pieces                       0       0         0
Mating help                  0       0         0
Complexity                   0       6         0
Total                                         14
Phase: 24/24 (24 = opening, 0 = endgame)
Piece values Mg/Eg: P 67/126  N 500/378  B 528/410  R 487/716  Q 1114/1103  (Material 100%)
Eval (White): 14
Eval (side to move): 14
```

### The `explain` command

`explain` puts the same evaluation into words. It says who is better, then which terms make the
difference, the heaviest first, and finally the worst piece of each side:

```
fen r2qr1k1/pp1n1pp1/2p2n1p/3pN3/1b1P4/2NBP3/PPQ2PPP/R4RK1 w - - 0 13
explain
White is clearly better (+1.72 without a search).
A short search sees it differently: White is slightly better (+0.37).
Black's king on g8 is less safe: two white pieces attack the squares around it (+0.91).
White's pieces and pawns stand on better squares (+0.39).
White's pieces are more mobile: 26 safe squares against 22 (+0.19).
```

- Values are in pawns from White's point of view: `+` is good for White, `-` for Black.
- The first line and the reasons come from the evaluation alone. It is wrong when a piece hangs or an
  exchange is half finished. So a short search checks the verdict, and a second line follows if it
  finds a mate or comes to a clearly different result:

  ```
  explain
  White has a decisive advantage (+4.27 without a search).
  A short search sees it differently: Black is slightly better (-0.66).
  ```

- Use `hint` for the best move and `threat` for what the opponent wants to do.
- Terms worth less than 0.15 pawns are left out. The details after the colon (weak pawns, passed
  pawns, attacked pieces, open files) come from the board; there are at most three per sentence.
- A safe square is one the piece attacks that no piece of its own side occupies and no enemy pawn
  attacks. The worst piece is the knight, bishop, rook or queen with the lowest value for
  square and mobility. It is only named if that value is clearly negative.
- In drawish endgames a line says how much of the advantage counts, as `Draw scale` in `eval`.
- If the game is over, only the result is shown. To compare two moves, use `why <move>`.

### Explanations in German

With the option `Language` set to `German`, `explain`, `why` and `hint` (also `hint 1` to `hint 3`)
answer in German:

```
setoption name Language value German
fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1
hint 1
Thema: Matt in 1
hint 2
Figur: Turm auf a1
hint 3
Tipp: Ra8# (a1a8), Wert #1
```

- To keep the setting, write `Language = German` into `sice.ini`. For a single call use
  `sice --option Language=German explain "<FEN>"`.
- The statements, numbers and moves are the same in both languages. Moves keep the English piece
  letters (`Nf3`), because SiCE also reads them that way.
- All other output stays English, for example `eval`, `threat`, `train` and `annotate`.

## Tests and tuning at a glance

SiCE comes with these checks and tuning tools. The scripts below are part of the source code, not
of the downloads; they need a built `build/sice` and run from the project folder.

SiCE is tested with [BenchLab](https://silitho.github.io/BenchLab/), free test tools for UCI engines: SPRT matches, tuning and
speed measurements.

- **Perft** counts all legal move sequences to a fixed depth and so checks the move generator:
  `sice perft 5` gives 4,865,609 nodes from the start position. `tests/core/perft/run_perft_tests.sh`
  compares reference positions, including Kiwipete.
- **`bench`** prints a node count that only changes when search or evaluation change, and the speed,
  see [Benchmark](#benchmark).
- **Fuzzing:** `tests/tools/fuzz/fuzz_test.sh` sends 10,000 random, partly invalid lines; SiCE must
  not crash and must still answer `isready`.
- **Time tests:** `tests/core/timing/run_all_timing_tests.sh` checks the `go` parameters, time
  limits, move overhead and very short clocks.
- **Mate tests:** `tests/core/search/test_src_05_mate_values.sh` checks mate scores,
  `test_ext_83_mate_solver.sh` the [mate solver](#mate-solver).
- **SPRT** decides whether a change makes SiCE stronger, see
  [Testing a change](#testing-a-change-sprt).
- **SPSA** tunes the search constants, see [Tuning the search](#tuning-the-search-spsa).
- **Texel tuning** tunes the evaluation parameters, see [Tuner](#tuner).
- **Win at Chess** (300 tactical positions): `sice epd tests/data/wac.epd 1000`, see
  [EPD test suites](#epd-test-suites).

## Benchmark

`bench [depth]` (UCI mode, console mode or `sice bench [depth]` on the command line) searches
34 fixed positions to a fixed depth (default 13) with `Threads` = 1 and `Hash` = 16 MB, without
book and tablebases. The transposition table and the history are cleared before every position,
so the node count is the same on every run, platform and `SICE_ARCH` build.
The Linux and Windows downloads hold two engines, for processors with and without AVX2, and pick
one at start. `sice --cpu` shows which one runs (`x86-64-avx2` or `generic`). To compare their
speed, set the environment variable `SICE_CPU=generic`, for example `SICE_CPU=generic sice bench`
on Linux. A program built without `tools/universal-build.sh` does not know `--cpu`.

The macOS download is one universal program for Apple Silicon and Intel Macs. The download for Linux
on ARM64 (for example Raspberry Pi 4 and 5 with a 64-bit system) is statically linked. Neither
knows `--cpu`.
Your `Hash` setting is restored afterwards. The number is the depth, not the thread count:
`bench 4` searches to depth 4. To measure the speed with several threads, use
[`speedtest`](#speed-test).
If `Threads` is set above 1, `bench` prints a line `Note: bench always searches with 1 thread …`
before the positions as a reminder; the `Nodes:` and `NPS:` lines are unchanged.

```
Position 1/34: rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1  bestmove e2e4
...
Nodes: 4118123
NPS: 1580000
Time: 2606
```

`Nodes` is a fingerprint of the search: every change to search or evaluation changes it.
`bench` is also the training run of the profile-guided build (`tools/pgo-build.sh`, see README).

## Speed test

`speedtest [seconds]` (UCI mode, console mode or `sice --threads 4 speedtest` on the command
line) measures how fast SiCE searches with several threads. It searches the 34 positions of
`bench` twice: first with 1 thread, then with the number of threads set in `Threads`. Each run
takes `seconds` seconds (1 to 3600, default 10), shared equally by the positions.

```
Speedtest: 34 positions, 10 s per run, Hash 256 MB
Threads 1: Nodes 11170847  Time 9525  NPS 1172792
Threads 4: Nodes 45143406  Time 9532  NPS 4735984
Speedup: 4.04
NPS: 4735984
```

`Speedup` is the `NPS` of the second run divided by that of the first. The last line is the
`NPS` with all threads.

- With `Threads` = 1 there is only one run and a note instead of `Speedup`.
- The hash table has 256 MB, or your `Hash` setting if that is larger. Both runs start with an
  empty table. Your setting is restored afterwards; the contents of the table are lost.
- SiCE always searches at full strength, without book, tablebases and bitbases.
- Run it on an otherwise idle computer. The numbers differ by several percent from run to run,
  so `Speedup` can come out slightly above the number of threads. Unlike `bench`, the node
  counts are not reproducible.

## EPD test suites

`epd <file> [ms]` (UCI mode, console mode or `sice epd <file> [ms]` on the command line) reads
EPD positions with the operations `bm` (best move) and/or `am` (move to avoid), searches each
for `ms` milliseconds (default 1000) and counts a position as solved when the bestmove is one of
the `bm` moves and none of the `am` moves. Moves are given in SAN (`Qg6`, `Rxb2`, `O-O`, `+`,
`#`, `!`, `?` are ignored) or UCI notation; `id "…"` names the position. Lines starting with
`#` are skipped; lines with an invalid position, an illegal move or neither `bm` nor `am` are
reported as `info string error: epd line <n>: …` and skipped.

The search uses the current settings (`Threads`, `Hash`, profile, strength options) with
`MultiPV` 1 and clears the hash table and the history before each position. No book is used.

```
sice epd tests/data/wac.epd 100
1/300 WAC.001: bm Qg6  played Qg6  ok
...
300/300 WAC.300: bm g6  played g6  ok
Solved: 266/300 (88.7 %)
Nodes: 57621444
Time: 27883
```

`epd` also shows whether `Tactical Mode` or `Tactical Threads` help on your positions, for example
`sice --threads 4 --option "Tactical Threads=1" epd <file> 1000`. In our test they did not: with
4 threads and 0.25 seconds per position on 605 hard Lichess puzzles, the normal search solved
76 %, one tactical thread 73 %, three 69 % and `Tactical Mode` 68 %; with 1 second on an Apple M4
94, 94, 92 and 90 %. Some puzzles were solved only
with less pruning, so they can still be worth a try when an analysis seems to miss something.

## Tuner

`tuner` is a separate program (build target `tuner`, not part of `sice`). It tunes the
evaluation parameters with the Texel method on positions with known game results and writes the
result as a personality profile that `PersonalityFile` can load.

```
tuner --data <file> --out <file> [--method local|adagrad] [--iterations <n>] [--epochs <n>]
      [--rate <x>] [--params <list>] [--threads <n>] [--lambda <x>]
```

| Argument | Effect |
| :-- | :-- |
| `--data <file>` | Training data, one position per line: `<FEN> c9 "1-0";`, `"0-1";` or `"1/2-1/2";`, optionally followed by the search score `ce <n>;`. Invalid lines are counted and skipped. |
| `--out <file>` | Result file, lines `setoption name <Parameter> value <n>` (Rodent names). |
| `--method <m>` | `local` (default): local search, each parameter ±step. `adagrad`: gradient descent (see below), much faster on large data. |
| `--iterations <n>` | `local`: passes over all parameters; `adagrad`: linearisations (default 10). |
| `--epochs <n>` | `adagrad` only: gradient steps per linearisation (default 200). |
| `--rate <x>` | `adagrad` only: learning rate in parameter units (default 2.0); halved when an iteration does not lower the error. |
| `--params <list>` | Comma separated parameter names (profile names such as `PawnValueMg` or internal names such as `N_ATT1`). Default: all evaluated parameters except the weights. |
| `--threads <n>` | Threads for the error computation (default: all cores). |
| `--lambda <x>` | Share of the game result in the target, 0 to 1 (default 1: game result only), see below. |
| `--help` | Usage. |

Without `--data` or `--out` the tuner prints an error and the usage and exits with code 2.
It first fits the scaling constant K, then prints `Error before`, one line per iteration and
`Error after`.

**Adagrad:** each iteration takes the quiet end positions of the quiescence search of all
training positions, measures how much each parameter changes their evaluation, runs
`--epochs` Adagrad steps on this linear model and then checks the rounded parameters with the
real error. A change is kept only if the real error goes down. Example on 20 000 positions
with one thread: one `local` pass took 10 s and lowered the error from 0.0912 to 0.0900, one
`adagrad` iteration took 3 s and reached 0.0858.

**Mixed target:** a single game result says little about one position of the game. With
`--lambda <x>` the tuner learns from x · game result + (1 − x) · win rate of the search score.
The search score is the operation `ce <n>;` that `datagen` writes (centipawns, side to move).
Its win rate comes from the same curve and constant K that the tuner uses for the evaluation;
K itself is always fitted to the game results. Positions without `ce` keep the game result as
their target; if no position has one, the tuner stops with exit code 1. `Error before` and
`Error after` refer to the mixed target, so compare them only between runs with the same
`--lambda`.

**Memory:** the tuner keeps each training position as its FEN line and sets up the board only
while it evaluates it, block by block. 3.35 million positions need about 0.7 GB with
`--method adagrad`, so several million positions fit on an ordinary computer.

### Training data from self-play

`datagen <out> <games> [depth <n>] [random <plies>] [seed <n>] [threads <n>]` (UCI mode, console mode or
`sice datagen …`) plays self-play games and writes training data for the tuner:

- Each game starts with `random` (default 8) random legal moves, then both sides search to
  `depth` (default 6). `seed` (default 1) makes the openings reproducible.
- From ply 16 on, every quiet position (not in check, best move neither capture nor
  promotion, score below 20 pawns) is written as `<FEN> c9 "<result>"; ce <score>;` with the game result and the
  search score in centipawns from the side to move.
- A game ends by the rules (mate, stalemate, 50 moves, repetition, insufficient material),
  after 400 plies (draw) or by adjudication: 4 plies with a score of at least 15 pawns for one
  side (win), or from ply 80 on 12 plies within ±0.10 (draw).
- A game also ends as soon as the tablebases know the result: with `SyzygyPath` set, at the size
  of the largest table (at most `SyzygyProbeLimit` pieces), otherwise through the built-in
  bitbases at 3 pieces, or at 4 pieces without pawns. Wins that the 50-move rule prevents count as draws with Syzygy (unless
  `Syzygy50MoveRule` is off); the bitbases do not know this rule. `SyzygyProbeLimit` 0 and
  `Bitbases` off switch this off.
- Without Syzygy, SiCE computes each bitbase when a game first needs it. That takes up to about
  10 seconds per material and can dominate short runs; use Syzygy or switch `Bitbases` off there.
  Tables with 4 pieces and pawns would take up to 90 seconds each, so `datagen` does not use them.
- `threads <n>` (default 1, up to 256) plays n games at the same time. The file is the same for
  every n. Each of these games has a hash table of `Hash` MB, so n × `Hash` MB are needed.
- The current options apply (`Hash`, `Threads`, evaluation parameters, profile). `Threads` is the
  number of search threads per game; leave it at 1, because only then the data is reproducible.
  The search itself does not use the built-in bitbases.
- Progress every 10 games: `info string datagen: games <n> positions <n> (+w =d -l)`, at the end
  `info string datagen: tablebase results <n> (syzygy <n>, bitbases <n>)` (games that the tables
  decided) and `info string datagen: wrote <out> games <n> positions <n> time <ms> ms`. Exit code 1 if the
  file cannot be written, 2 for invalid arguments.

```
sice datagen data.epd 2000 depth 8 threads 8 --syzygy /path/to/syzygy
tuner --data data.epd --out tuned.txt --method adagrad --lambda 0.7
```

## Tuning the search (SPSA)

The search constants (pruning margins, reductions, depth limits, aspiration window) are UCI
options of their own, so that SPSA tuners can change them:

| Option | Default | Range | Used for |
| :-- | --: | :-- | :-- |
| `RazorBase`, `RazorDepth` | 198, 145 | 0–600, 0–400 | razoring margin = base + depth × value |
| `RfpMargin`, `RfpMaxDepth` | 84, 8 | 20–200, 3–12 | reverse futility pruning |
| `NmpBase`, `NmpDepthDiv`, `NmpEvalDiv`, `NmpVerifyDepth` | 4, 4, 208, 13 | 1–6, 2–8, 50–600, 6–20 | null move reduction and verification depth |
| `LmpBase`, `LmpMaxDepth` | 3, 8 | 0–10, 3–12 | late move pruning |
| `FutilityBase`, `FutilityDepth`, `FutilityMaxDepth` | 99, 102, 6 | 0–300, 30–250, 2–10 | futility pruning |
| `SeeQuietMargin`, `SeeNoisyMargin` | 59, 98 | 10–150, 30–250 | SEE pruning (per depth) |
| `LmrBase`, `LmrDivisor`, `LmrHistoryDiv` | 756, 2251, 5819 | 0–1500, 1000–4000, 2000–20000 | late move reductions (base and divisor in thousandths) |
| `AspDelta`, `AspDivisor` | 15, 53 | 5–50, 10–200 | aspiration window = delta + abs(score) / divisor |
| `ProbCutMargin`, `ProbCutImproving` | 192, 45 | 50–400, 0–150 | ProbCut: beta + margin, minus the second value when the eval is improving |

They are not listed by `uci` in the normal build (`setoption` still accepts them); a build with
`cmake -DSICE_TUNE=ON` lists them. `tune` (UCI, console or `sice tune`) prints them in the
OpenBench SPSA format `name, int, value, min, max, c_end, r_end`, which can be pasted into an
OpenBench SPSA test.

Without OpenBench, `tools/spsa/spsa.py` (Python 3 with `pip install chess`) runs SPSA itself
with a `SICE_TUNE` build:

```
python3 tools/spsa/spsa.py --engine build-tune/sice --iterations 2000 --pairs 4 --tc 5+0.05 \
    --concurrency 4 [--params RazorBase,LmrBase] [--state spsa_state.json]
```

Each iteration plays `--pairs` game pairs (both colours, random short openings) between two
copies whose constants are shifted in opposite directions, then moves the constants towards the
better copy. The state file is written after every iteration; starting again with it continues
the run. At the end the script prints `setoption name … value …` lines. A useful run needs many
thousand games (several hours to days); confirm the result with a match before using it.
The defaults above come from such a run with 1000 iterations, confirmed by 600 games against
the previous values.

## Testing a change (SPRT)

`tools/sprt/sprt.py` finds out whether a changed SiCE plays better than the old one. Instead of
a fixed number of games it runs a sequential probability ratio test (SPRT): the match goes on
until the result is clear. Clear gains and losses end early, close calls take longer. It needs
Python 3 and [fastchess](https://github.com/Disservin/fastchess) (`--fastchess`, `PATH` or
`tests/validation/tournaments/tools/fastchess/`), on macOS or Linux.

```sh
python3 tools/sprt/sprt.py start --new build/sice --base build-old/sice --name lmr
python3 tools/sprt/sprt.py status      # result so far
python3 tools/sprt/sprt.py stop        # pause, for example to free the computer
python3 tools/sprt/sprt.py resume      # continue with all results
```

The match runs in the background and survives closing the terminal; on macOS it keeps the
computer from idle sleep. `status`, `stop` and `resume` use the latest run or the folder given
after the command. The numbers in `status` are updated after every 10 game pairs. Every run has its own folder `sprt/<name>_<time>/` with copies of both
programs, the games and `summary.txt` (written by `status`), so SiCE can be rebuilt meanwhile.

For the live boards of the spectator page (`tools/watch/`), fastchess also logs what the engines
say, to `fastchess.log` in the run folder (about 1 MB per game). `--no-live` turns this off.
The page also lists prepared runs (`start --dry-run`, played later with `resume <folder>`) in its
queue. `--title` and `--text` name the test there, `--new-rev` and `--base-rev` give the commits of
the two programs if they were not built in their checkouts.

| `--test` | Bounds | Question | Games if the change is worth elo0 or elo1 / in between |
| :-- | :-- | :-- | --: |
| `gain` (default) | [0, 10] | Is the change a gain? | about 6 400 / 10 500 |
| `small` | [0, 5] | The same for small gains | about 25 600 / 41 900 |
| `noloss` | [−10, 0] | Does a simplification cost nothing? | about 6 400 / 10 500 |

The bounds are normalized Elo, which does not depend on the draw rate. The games are averages
from the theory of the test; a change well outside the bounds is decided much sooner. Both
error risks are 5 % (`--alpha`, `--beta`): a change worth `elo0` passes in 5 % of the tests, a
change worth `elo1` fails in 5 %. `PASSED` means that H1 (`elo1`) was accepted, `FAILED` that H0
(`elo0`) was. The Elo value shown at the end of a test is too optimistic after an early pass;
the answer of the test is only passed or failed. Do not stop a test because the numbers look good.

- `--elo0`, `--elo1`: own bounds. `--max-games` (default 20000): then the test ends without a
  decision; `resume --max-games <n>` goes on.
- `--tc` (default `6+0.06`), `--hash` (16), `--threads` (1), `--concurrency` (default: number of
  fast cores), `--openings` (EPD, default `tools/sprt/openings.epd`; each opening is played with
  both colours).
- `--option`, `--new-option`, `--base-option` `NAME=VALUE`: UCI options for both or one side. The
  same program can so be tested against itself with another setting.
- Games are adjudicated: a win when both sides see at least 6 pawns for 3 moves, a draw from
  move 40 on after 8 moves within 0.1 pawns. `--no-adjudication` plays every game to its end.
- `--wait` stays in the foreground. Exit code of `status` and `--wait`: 0 = passed, 1 = failed,
  2 = not usable (crash, hang or illegal move), 3 = no decision yet.

## Playing on Lichess (lichess-bot)

SiCE can play public games on Lichess through
[lichess-bot](https://github.com/lichess-bot-devs/lichess-bot) (Python, runs on macOS, Linux and
Windows). lichess-bot talks UCI to SiCE; profile and strength are set as UCI options.

SiCE has its own bot there, [Silitho](https://lichess.org/@/Silitho). You can watch its current game
on the [live page](https://silitho.github.io/SiCE/live.html). It shows the captured pieces, the bot’s
ratings and today’s results, and SiCE rates the positions in your browser.

1. Create a Lichess account for the bot and turn it into a bot account (an API token with the
   scope `bot:play`, then the upgrade described in the lichess-bot wiki; the upgrade cannot be
   undone and the account must not have played games before).
2. Install lichess-bot as described in its README and copy `config.yml.default` to `config.yml`.
3. Copy the `sice` program and the folder `profiles/` into `lichess-bot/engines/` (or point
   `engine.dir` to the SiCE folder).
4. Set the engine part of `config.yml`, for example a "human" profile at about 1800 Elo:

```yaml
token: "<your bot token>"
engine:
  dir: "./engines/"
  name: "sice"
  protocol: "uci"
  ponder: true
  uci_options:
    Threads: 2
    Hash: 256
    Personality: "Tal"          # a name from the Personality list (uci shows it)
    UCI_LimitStrength: true
    UCI_Elo: 1800
    Move Overhead: 300          # network delay on Lichess
    SyzygyPath: "/path/to/syzygy"   # optional
```

5. Start it with `python3 lichess-bot.py`. The `challenge` part of `config.yml` decides which
   time controls and variants are accepted; SiCE plays `standard` and `chess960`
   (`UCI_Chess960` is set by lichess-bot).

Hints:

- Use `Move Overhead` 200–500 ms for Lichess; without it SiCE may lose on time in bullet.
- For full strength leave out `Personality`, `UCI_LimitStrength` and `UCI_Elo`.
- lichess-bot has its own book and tablebase settings (`polyglot`, `online_moves`,
  `lichess_bot_tbs`). Use either those or SiCE's own (`OwnBook`, `MainBookFile`, `SyzygyPath`),
  not both, so that it is clear which one chose a move.
- A startup file `sice.ini` next to the program is read as well (see
  [Startup file](#startup-file-siceini)); options in `config.yml` win.

## XBoard protocol

For WinBoard, XBoard and other GUIs without UCI, SiCE speaks the XBoard/CECP protocol
(version 2). It starts when the first input is `xboard`. Search, options and strength are the
same as in UCI mode.

- `protover 2` is answered with the features (`ping`, `setboard`, `usermove`, `time`, `draw`,
  `analyze`, `memory`, `smp`, `egt="syzygy"`, variants `normal` and `fischerandom`) and one
  `feature option=…` per UCI option, so the GUI can show the engine settings.
  Not listed are `Hash`, `Threads` and `SyzygyPath` (set with `memory`, `cores` and `egtpath`),
  `Ponder`, `UCI_Chess960` and `UCI_EngineAbout`.
- Supported commands: `new`, `variant`, `force`, `go`, `playother`, `usermove` (and plain
  moves), `?` (move now), `level`, `st`, `sd`, `time`, `otim`, `post`, `nopost`, `setboard`,
  `undo`, `remove`, `analyze`, `exit`, `ping`, `result`, `memory` (sets `Hash`), `cores`
  (`Threads`), `egtpath syzygy <path>` (`SyzygyPath`), `option <name>=<value>` (check options: `1` or `0`), `quit`.
  `computer`, `name`, `rating`, `random` are accepted and ignored.
- `hard` switches pondering on, `easy` off. While the opponent thinks, SiCE searches the
  expected reply; if it comes, the search simply continues (ponder hit), otherwise it stops
  and SiCE searches the new position.
- `draw` (draw offer): SiCE answers `offer draw` to accept if its last score is not better than
  a draw for it (−`Contempt`). It offers a draw itself (`offer draw`) under the same rules as
  in console mode, and with `Can resign` it sends `resign` in lost games.
- `hint` answers `Hint: <move>` (the expected reply, or a book move). If there is neither, for
  example before SiCE's first search and without a book, it prints nothing.
- `bk` lists the book moves of the position with their share in percent.
- SiCE answers its moves with `move <move>` (coordinates; Chess960 castling as `O-O`/`O-O-O`)
  and announces a finished game, e.g. `1-0 {White mates}`. That is also its answer to `go` in a
  finished game, and to a move of the opponent that ends the game (not in `force` mode). Illegal input moves are answered
  with `Illegal move: <move>`, unknown commands with `Error (unknown command): <command>`.
- With `post`, each iteration prints `<depth> <score> <time in centiseconds> <nodes> <pv>`,
  the score in centipawns, mates as 100000 + moves (negative when SiCE is mated), the PV in SAN.

## Search output

After each completed iteration SiCE prints
`info depth … seldepth … multipv … score cp|mate … nodes … nps … hashfull … tbhits … time … pv …`.
`score cp` is in centipawns from the side to move, `score mate n` counts moves (negative:
SiCE gets mated). Scores outside an aspiration window carry `lowerbound` or `upperbound`. With `MultiPV` above 1 these intermediate lines are left out, so every depth shows exactly one line per `multipv` number.
With `UCI_ShowWDL` on, `wdl <w> <d> <l>` follows the score: the expected win, draw and loss
rates in per mille from the side to move, estimated from the score and the game move number
(a mate score gives `1000 0 0` or `0 0 1000`). The estimate comes from SiCE's own win-rate
model, fitted on about 2 600 self-play games (depth 9): early in the game a lead of about
0.85 pawns wins half of the games, at move 40 about 1.3 pawns, because longer games are drawn
more often.
With `NormalizeEval` on, `score cp` (and the score in XBoard and console thinking output) is
divided by that 50 % value, so +1.00 always means a 50 % chance to win, whatever the move
number, and scores of different versions and profiles become comparable. Mate and
tablebase scores stay as they are; `wdl` still uses the raw score.
After one second `info currmove … currmovenumber …` is shown. Without a legal move SiCE
answers `info depth 0 score mate 0` (checkmate) or `info depth 0 score cp 0` (stalemate)
and `bestmove 0000`.

**`Detect Fortress`** (default false) gives a hint in analysis (`go infinite`, `UCI_AnalyseMode`
or the console command `analyze`) when an advantage of at least one pawn does not grow any more:

    info string possible fortress: score almost unchanged from depth 9 to 20, the advantage may not be winnable

In a won position the score normally rises with the depth; in a fortress it stands still. SiCE
reports it from depth 20 on, when the last 12 depths differ by at most 10 centipawns. It also
reports it when the last 10 depths differ by at most 5 % of the score and the stronger side has
pawns, but captures or moves a pawn at most once in each of these main lines. If the score moves by
more than 20 centipawns and more than 10 % later, SiCE takes the hint back
(`possible fortress withdrawn: score changed at depth …`). It is only a hint: a win that needs a
very long plan can look like a fortress, and a fortress with a moving score is missed. If the
position is already in the hash table from an earlier analysis, only depths beyond that one
count, so the hint comes later. There is no hint when the tablebases or bitbases know the
result, with `Use MCTS`, or in XBoard mode.

**`Avoid Repetitions`** (default false) makes the lines in won positions easier to read. It works
only in analysis (`go infinite`, `UCI_AnalyseMode`, the console command `analyze` and XBoard's
`analyze`). SiCE counts a position repeated within a line as a draw anyway, but the winning side can still move
to and fro while the opponent makes waiting moves. With this option, as soon as one side is at
least 1.5 pawns ahead, a move that brings all pieces of that side back to an earlier setup of the
line counts as a draw as well, so SiCE looks for a line that makes progress. Captures and pawn
moves start the count anew, and moves out of check are exempt.

The restriction can hide a win that needs such a manoeuvre, above all triangulation in pawn
endings (the king loses a move by walking in a triangle). If the lead drops below 0.75 pawns, SiCE
gives the restriction up for the rest of the search. That does not catch every case: the score can
stay high while SiCE misses the best move, or a slower win is shown. In pawn endings leave the
option off, and check a surprising result without it. The scores also differ a little, and the
analysis does not share hash entries with searches without the option while the restriction is
active. There is no effect with `Use MCTS`.

**`Minimal Reporting`** (default 0) reduces the output for slow GUIs and tournament servers:
`info` lines (including `currmove`) for depths below the value are not printed. Before
`bestmove` SiCE always prints at least one line, the last completed one, so that the final
`pv` starts with the bestmove. Example: with 10, `go depth 12` prints only depths 10 to 12.
