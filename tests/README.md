# SiCE - Tests

Alle Tests prüfen das Verhalten von SiCE gegen die Akzeptanzkriterien in [docs/SPEC.md](../docs/SPEC.md).

- [TEST_COVERAGE_MATRIX.md](TEST_COVERAGE_MATRIX.md): welche Anforderung durch welchen Test belegt ist
- [TEST_STATUS.md](TEST_STATUS.md): Ergebnis des letzten vollständigen Laufs, Lücken und bekannte Fehler

## Ausführen

Zuerst bauen (im Projektordner): `cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build --target sice tuner`

| Aufruf | Inhalt | Dauer (Michaels Mac) |
| :-- | :-- | :-- |
| `tests/run_tests.sh` | alle funktionalen Tests | etwa 4 Minuten, mit den Tests aus ME-205 bis ME-209 einige Minuten mehr |
| `tests/run_tests.sh --all` | dazu Zeitmanagement, Leistung und die Builds aus `core/build/full`, der Rechner muss unbelastet sein | etwa 13 Minuten |
| `tests/run_longrunning_tests.sh` | nur Zeitmanagement, Leistung und Builds | etwa 9 Minuten |
| `tests/run_all_suite_tests.sh` | wie `--all`, dazu die Hash-Suite | etwa 14 Minuten |
| `tests/<Ordner>/run_all_….sh` | ein Ordner | Sekunden bis Minuten |
| `tests/run_full_coverage.sh` | funktionale Tests mit Coverage-Build | etwa 22 Minuten |
| `tests/validation/security/run_security_tests.sh` | Sicherheitstests | etwa 3 Minuten |

Partien (viele Stunden, werden sonst nur als übersprungen gemeldet), jeweils mit Partienzahl und Zahl gleichzeitiger Partien:

```bash
bash tests/core/timing/test_tim_09.sh 1000 1                            # TIM-09, NFR-03
bash tests/features/strength/test_str07_elo_calibration.sh 200 1        # STR-07
bash tests/performance/test_nfr05_elo_2000.sh 1000 1                    # NFR-05
bash tests/performance/test_nfr09_elo_3000.sh 1000 1                    # NFR-09
bash tests/performance/test_nfr10_top5_engines.sh 1000 1                # NFR-10
```

Alle zusammen, fortsetzbar: `tests/validation/tournaments/run_long_matches.sh` (STR-07, NFR-05, NFR-10, etwa 8,5 Stunden mit vier Partien gleichzeitig).

Sie brauchen fastchess, Stockfish und Arasan, siehe [validation/tournaments/README.md](validation/tournaments/README.md).

Selbstspiel mit und ohne ein Merkmal (EXT-26, 29 bis 31, 33 bis 39, 47, 60): `python3 tests/validation/selfplay/selfplay.py [EXT-nn …] --concurrency 4`. Das Skript baut SiCE mit und ohne den Compile-Schalter und spielt je 300 Partien, etwa 25 Minuten je Merkmal mit vier Partien gleichzeitig. Ein abgebrochener Lauf wird beim nächsten Start fortgesetzt.

## Einstellungen

| Variable | Bedeutung |
| :-- | :-- |
| `SICE_ENGINE` | anderes Programm statt `build/sice` |
| `SICE_SYZYGY_PATH` | Ordner mit Syzygy-Tabellen; ohne ihn werden Tablebase-Tests übersprungen |
| `SICE_TUNER`, `SICE_TUNE_ENGINE` | anderer Tuner; Programm mit `-DSICE_TUNE=ON` (EXT-22) |
| `SICE_NETWORK=1` | EXT-08 fragt auch die echten Online-Dienste (chessdb.cn, Lichess), EXT-68 den letzten erfolgreichen Lauf der CI auf GitHub |
| `SICE_TEST_LOGS` | Ordner für die Protokolle |
| `SICE_QUICK=1` | EXT-46 und EXT-69 lassen ihre kurzen Partien aus, `run_tests.sh` ohne `--all` setzt es selbst |
| `SICE_LONG=1` | die Startskripte spielen auch die Partien |

Die ersten beiden können dauerhaft in `tests/local.env` stehen (`SICE_SYZYGY_PATH="/pfad"`). Die Datei ist nicht versioniert.

## Ergebnisse

- Exit-Code 0 = bestanden, 1 = mindestens eine Prüfung fehlgeschlagen, 77 = nichts geprüft (übersprungen).
- Jede Prüfung schreibt `PASS`, `FAIL` oder `SKIP`, am Ende steht `RESULT pass=… fail=… skip=…`.
- Ein Startskript meldet `ALL TESTS PASSED` nur, wenn kein Test fehlgeschlagen ist. Fehlende Testdateien zählen als Fehler.

## Aufbau

```
core/        build (schnell) und build/full (baut SiCE mehrfach nach build/checks), cli draw eval perft profile search timing uci
features/    annotate bitbases book chess960 epd fingerprint montecarlo playerstyle position_learning puzzles strength swindle syzygy xboard
tools/       bench, perft, eval, fuzz, spsa, tuner, status_charts.py (Grafiken für TEST_STATUS.md und die Matrix, nach charts/)
performance/ Geschwindigkeit, Speicher, Threads, Taktik, Partien
validation/  hash security selfplay tournaments
data/        Teststellungen, Perft-Werte, Testbücher, WAC (Quellen: data/BOOKS.md)
lib/         common.sh (Prüffunktionen), uciclient.py (UCI-Client), run.sh (Startskripte), match.sh (Partien), build.sh (Builds für core/build)
```

## Neuen Test schreiben

```bash
#!/bin/bash
# SiCE - ERR-03 unknown option
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../lib/common.sh"

section "ERR-03"
has "message" "$(uci "setoption name Gibtsnicht value 1")" '^info string unknown option: Gibtsnicht$'
finish
```

- Die Datei heißt `test_….sh` und liegt im passenden Ordner, die Startskripte finden sie selbst.
- Das erwartete Verhalten kommt aus der SPEC, nicht aus dem Code.
- Jeder Zweig endet mit `pass`, `fail` oder `skip`. Was nicht geprüft werden kann, ist `skip`, nie `pass`.
- `uci` stellt die Testumgebung aus SPEC §0 her und führt nur eine Suche aus. Für mehrere Suchen oder Zeitmessungen `py` mit `uciclient.py` nehmen.
- Kompatibel mit bash 3.2 und den BSD-Werkzeugen von macOS bleiben.
