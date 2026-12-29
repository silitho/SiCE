# SiCE - Teststatus

**Stand: 26.12.2026, SiCE 0.3.77.** Hier stehen nur Ergebnisse aus wirklichen Läufen. Welcher Test welche Anforderung belegt, steht in der [Matrix](TEST_COVERAGE_MATRIX.md), die Bedienung in der [README](README.md), die Matches ausführlich in [RESULTS.md](validation/tournaments/RESULTS.md).

## Auf einen Blick

![Anforderungen der SPEC: wie viele voll belegt, teilweise belegt, nicht bestätigt oder nicht prüfbar sind](charts/requirements.svg)

![Ziel und Messwert für Spielstärke, Tempo, Taktiktest und Speicher](charts/targets.svg)

| | Ergebnis |
| :-- | :-- |
| Anforderungen der SPEC | **274 von 276 voll belegt**, 2 Ziele nicht bestätigt |
| Vollständiger Lauf, Mac mini, 0.3.77 | **186 Skripte bestanden, 0 fehlgeschlagen**, 5 übersprungen (die langen Matches) |
| Einzelprüfungen in diesem Lauf | 2469 bestanden, 0 fehlgeschlagen, 28 übersprungen |
| 0.3.66 unter Linux und Windows | alle Funktions-, Sicherheits- und Windows-Tests bestanden ([CI-Lauf](https://github.com/silitho/SiCE/actions/runs/51462417702)), `bench` unverändert |
| Webseite, 25.12.2026 | Browsertest `web/test.js` zur Analyse (WEB-01 bis WEB-04) in Chromium, Firefox und WebKit bestanden (GitHub, Workflow *Website*) |
| SiCE live, 26.12.2026 | Browsertest `web/test-live.js` (WEB-05 bis WEB-11) in Chromium bestanden (Cloud-Rechner, Lichess nachgestellt) |
| Zuschauerseite, 27.12.2026 | `tools/test_watch_page.sh` (WATCH-01 bis WATCH-16): 76 bestanden, 0 fehlgeschlagen (Cloud-Rechner, mit Chromium) |
| Zuschauerseite, 26.12.2026 | `tools/test_watch_page.sh` (WATCH-01 bis WATCH-15): 66 bestanden, 0 fehlgeschlagen (Cloud-Rechner, mit Chromium) |
| CI auf GitHub, 0.3.65 | [grün](https://github.com/silitho/SiCE/actions/runs/51378983042) unter Linux, macOS und Windows, überall `bench` 4271467 |
| Lange Matches | TIM-09, NFR-05 und STR-07 bestanden, NFR-10 gemessen; NFR-09 mit 3003 knapp nicht bestätigt |

## Was noch offen ist

| Anforderung | Stand |
| :-- | :-- |
| NFR-09 (3000 Elo) | mit 0.3.64 gemessen: 3003 auf Stockfishs Skala, Bereich 2986 bis 3021 (1000 Partien); belegt ist das Ziel erst, wenn auch die untere Grenze bei 3000 liegt |
| NFR-07 (3 Mio. Knoten je Sekunde) | auf dem Referenzrechner (iMac, M1) nicht erreicht: 2,25 Mio. (0.3.77); der schnellere Mac mini (M4) schafft 3,24 Mio. |

## Änderungsdokumentation (VER-02)

Am 26.12.2026 von Hand geprüft (ME-440), Stand Commit `becc1e7` (0.3.77, bis ME-438), und am selben Abend bis Commit `b1670e2` (bis ME-453) nachgeführt: Dort haben alle sichtbaren Änderungen einen CHANGELOG-Eintrag, neue Optionen oder Befehle gibt es nicht. Geprüft wurden beim ersten Mal die Git-Historie gegen `docs/CHANGELOG.md`, die Funktionslisten von README und README_de, die Code-Angaben von `help.md` und `help_de.md` gegeneinander und die Standardwerte und Bereiche in den Optionstabellen gegen die Ausgabe von `uci`.

- **Programm:** keine Lücke gefunden.
- **Webseite und Repository:** Im CHANGELOG fehlten ME-304, ME-305, ME-321, ME-325 bis ME-327, ME-333, ME-334, ME-407, ME-414 und ME-425. Nachgetragen.
- Reine Test-, CI- und Aufräumarbeiten ohne sichtbare Wirkung haben keinen eigenen Eintrag.

Kein Test prüft, ob jede Änderung beschrieben ist. Für spätere Änderungen gilt die Prüfung nicht.

## Vollständiger Lauf je Bereich

`tests/run_all_suite_tests.sh` auf dem Mac mini (Apple M4, macOS 27.3.1) am 26.12.2026 mit 0.3.77 (Commit `6cccae4`, `bench` 4017203), mit fastchess und den Syzygy-Tabellen (3 bis 5 Steine), 40 Minuten. Kein Skript musste wiederholt werden. Der Lichess-Bot spielte zeitweise nebenher, die Zeit- und Tempotests bestanden trotzdem.

| Bereich | Prüft | Skripte | Prüfungen | Übersprungen |
| :-- | :-- | --: | --: | --: |
| `core/build` | Build, Compiler, Schalter, CI-Datei | 14 | 241 | 12 |
| `core/cli` | Konsole, Programmargumente, Fehlerfälle | 29 | 483 | |
| `core/draw` | Remisregeln, Contempt | 7 | 59 | |
| `core/eval` | Bewertung | 17 | 220 | 5 |
| `core/perft` | Zuggenerator | 1 | 10 | |
| `core/profile` | Persönlichkeitsprofile | 16 | 96 | |
| `core/search` | Suche | 18 | 184 | 7 |
| `core/timing` | Zeitmanagement | 12 | 80 | 1, dazu TIM-09 |
| `core/uci` | UCI-Protokoll und Optionen | 15 | 221 | 1 |
| `features` | Bücher, Analyse, Spielstärke, Chess960, Syzygy, XBoard und weitere | 37 | 663 | 1, dazu STR-07 |
| `performance` | Tempo, Speicher, WAC | 7 | 10 | dazu NFR-05, NFR-09, NFR-10 |
| `tools` | `bench`, Tuner, SPSA, SPRT, Fuzzing | 12 | 187 | 1 |
| `validation/hash` | Hashtabelle speichern und laden | 1 | 15 | |
| **Summe** | | **186** | **2469** | **28 Prüfungen, 5 Matches** |

`validation/security` gehört nicht zu diesem Lauf. Diese Tests laufen in der CI, Valgrind eingeschlossen (lokal braucht Valgrind `SICE_ARCH=generic`, wenn der Prozessor AVX-512 hat).

**Warum 28 Prüfungen übersprungen sind:** 11 brauchen Selbstspiel (siehe unten), 9 eine andere Plattform, einen anderen Compiler oder Prozessor, 3 das Netz oder die CI, 5 sind Einzelfälle (VER-02 braucht einen Leser, EXT-74, Zugsortierung, veralteter Vergleich mit 0.3.37, `SICE_TUNE`-Build).

### Änderungen nach diesem Lauf

Bis Commit `b1670e2` kamen zwei Änderungen am Programm dazu: die Bedingungen von `HistoryPruning` und `CounterMovePruning` (ME-443, beide Schalter aus) und `UCI_Elo` ohne Bremse bei fester Tiefe oder Knotenzahl (ME-452). Ein vollständiger Lauf mit diesem Stand steht aus. Einzeln am 26.12.2026 unter Linux (Cloud-Rechner) ausgeführt:

| Test | Ergebnis |
| :-- | :-- |
| `features/strength/test_str_01_07.sh` | 21 bestanden, 0 fehlgeschlagen |
| `core/build/full/test_ext_search_conditions.sh` (neu) | 5 bestanden, 0 fehlgeschlagen |
| `tools/test_status_charts.sh` | 1 bestanden, 0 fehlgeschlagen |
| `bench` | 4017203, wie im vollständigen Lauf |

## Messwerte

Mac mini, 0.3.63, soweit nicht anders angegeben. Während jener Messung lief dort noch ein Match, auf dem freien Rechner sind die Werte eher besser. Das Tempo ist für 0.3.77 neu gemessen, siehe unten.

| Messung | Ergebnis | Ziel |
| :-- | :-- | :-- |
| `bench`, 1 Thread | 3,24 Mio. Knoten je Sekunde (0.3.77, mit PGO) | NFR-02: 1 Mio. ✅ |
| 4 Threads gegen 1 Thread | 4,0-fach (0.3.77) | NFR-08: 1,5-fach ✅ |
| WAC, 1 s je Stellung | 289 von 300 (96 %) | NFR-04: 80 % ✅ |
| Speicher bei `Hash` 16 / 64 / 256 | 22 / 70 / 262 MB | NFR-06: höchstens 80 / 128 / 320 MB ✅ |
| Zufällige Befehlszeilen | 10 000 ohne Absturz | ERR-07 ✅ |
| Codeabdeckung (`run_full_coverage.sh`) | 83,6 % der Zeilen, 89,0 % der Funktionen, mit 0.3.30 | kein Ziel in der SPEC |

### Tempo mit 0.3.77 (ME-441)

26.12.2026, Release mit `SICE_ARCH=native` und LTO, kein Match nebenher. Knoten je Sekunde, Median; `bench` aus 5, die NFR-08-Messung aus 3 Läufen, `speedtest 10` ein Lauf (iMac: ein Lauf je Threadzahl).

| Messung | iMac (M1, Referenzrechner) ohne / mit PGO | Mac mini (M4) ohne / mit PGO |
| :-- | :-- | :-- |
| `bench`, 1 Thread | 2,13 / 2,25 Mio. | 3,05 / 3,24 Mio. |
| `go movetime 10000`, 1 Thread | 1,68 / 1,76 Mio. | 2,34 / 2,43 Mio. |
| `go movetime 10000`, 4 Threads | 6,56 / 6,74 Mio. | 9,26 / 9,79 Mio. |
| `speedtest 10`, 1 Thread | 2,39 / 2,61 Mio. | 3,37 / 3,68 Mio. |
| `speedtest 10`, 4 Threads | 9,73 / 10,44 Mio. | 14,40 / 15,59 Mio. |

Commit `becc1e7` (iMac) und `f5025b9` (Mac mini), `bench` überall 4017203. NFR-08 (mindestens 1,5-fach) ist auf beiden erfüllt, der iMac erreicht 3,8- bis 3,9-fach.

## Lange Matches

10 s + 0,1 s je Partie, SiCE verlor keine Partie auf Zeit.

| Anforderung | Version | Partien | Ergebnis |
| :-- | :-- | --: | :-- |
| TIM-09, NFR-03 (keine Zeitüberschreitung) | 0.3.31 | 1000 | bestanden |
| STR-07 (Elo-Stufen, erlaubt ± 200) | 0.3.50 | 600 | alle innerhalb: 1200 → 1389 ± 47, 1600 → 1487 ± 49, 2000 → 1818 ± 54 |
| STR-07 | 0.3.65 | 600 | eine von drei innerhalb: 1200 → 1428 ± 49, 1600 → 1438 ± 53, 2000 → 1745 ± 60 |
| STR-07 | 0.3.68 mit der Tabelle aus 0.3.70 | 1600 | alle acht Stufen innerhalb: 1200 → 1181 ± 51, 1600 → 1539 ± 48, 2000 → 2021 ± 47; größte Abweichung −61 (ME-330) |
| NFR-05 (2000 Elo) | 0.3.50 | 1000 | bestanden: 1000 : 0 gegen Arasan mit `UCI_Elo` 2000 |
| NFR-10 (Vergleich mit starken Engines) | 0.3.50 | 2000 | −721 Elo gegen Stockfish 19, +123 gegen Arasan 24.2.2 ohne NNUE |
| NFR-10 | 0.3.65 | 2000 | −746 Elo gegen Stockfish 19, +148 gegen Arasan 24.2.2 ohne NNUE |
| NFR-09 (3000 Elo) | 0.3.64 | 1000 | knapp nicht bestätigt: 3003 (2986 bis 3021) gegen Stockfish 19 mit `UCI_Elo` 3000 |

Bis auf die letzte Messung zu STR-07 liefen diese Matches vor der neuen Bewertung in 0.3.68 (EXT-96) und sind damit nicht wiederholt.

## Selbstspiel: Was bringt ein Merkmal?

`validation/selfplay/selfplay.py` spielt SiCE mit gegen SiCE ohne das Merkmal, 300 Partien mit 6 s + 0,06 s (EXT-39: 1 s + 0,01 s). EXT-94 lief mit 0.3.64 über 2158 Partien aus Turmendspielen mit 4000 Knoten je Zug. Keine Partie ging durch Zeit verloren.

![Elo-Gewinn je Merkmal im Selbstspiel mit Fehlerbereich](charts/features.svg)

| Anforderung | Merkmal | Ergebnis | Elo (95 %) |
| :-- | :-- | :-- | :-- |
| EXT-26 | `CounterMoves`, `ContinuationHistory`, `CaptureHistory` | +89 =160 −51 | **+44,2 (+15,9 bis +73,2)** |
| EXT-29 | `SingularExtension` | +84 =143 −73 | +12,7 (−17,5 bis +43,2) |
| EXT-30 | `ProbCut` | +83 =141 −76 | +8,1 (−20,2 bis +36,6) |
| EXT-31 | `InternalIterativeReduction` | +79 =160 −61 | +20,9 (−6,3 bis +48,3) |
| EXT-33 | `CorrectionHistory` | +75 =157 −68 | +8,1 (−20,1 bis +36,4) |
| EXT-34 | `Threats` | +76 =168 −56 | +23,2 (−3,5 bis +50,2) |
| EXT-35 | `PieceTerms` | +77 =172 −51 | **+30,2 (+5,8 bis +54,8)** |
| EXT-36 | `DrawScaling` | +56 =182 −62 | −6,9 (−31,3 bis +17,4) |
| EXT-37 | `UpcomingRepetition` | +69 =165 −66 | +3,5 (−24,2 bis +31,2) |
| EXT-38 | `Complexity` | +74 =168 −58 | +18,5 (−7,1 bis +44,4) |
| EXT-39 | `BulletCorrection` | +91 =135 −74 | +19,7 (−8,7 bis +48,4) |
| EXT-47 | `SafeChecks` | +72 =171 −57 | +17,4 (−7,5 bis +42,5) |
| EXT-60 | `DoubleExtension`, `FallingEvalTime`, `DynamicContempt` | +62 =186 −52 | +11,6 (−12,5 bis +35,7) |
| EXT-94 | `RookEndgames` | +545 =1166 −447 | **+15,8 (+9,0 bis +22,6)** |

Alle 14 Vergleiche bestehen. „Bestanden“ heißt: nicht nachweisbar schlechter. Ein Gewinn ist nur bei EXT-26, EXT-35 und EXT-94 nachgewiesen (fett), kleine Verluste lassen sich mit 300 Partien nicht ausschließen.

## Gefundene und behobene Fehler

| Fund | Behoben |
| :-- | :-- |
| Buchlernen übersah die letzte Suche der Partie (EXT-43, ME-201), ersetzte Hashtabelle blieb unter macOS im Speicher (NFR-06, ME-202) | 0.3.31 |
| `Can resign=1` in XBoard abgelehnt (EXT-61, ME-213), Hashtabelle direkt nach `bestmove` nicht speicherbar (EXT-12, ME-214), Elo-Streuung an falscher Stelle (EXT-13, EXT-16, ME-215) | 0.3.33 |
| Stellungen, die in der Partie erst einmal vorkamen, als Remis bewertet (DRW-01, ME-291) | 0.3.62 |
| Vorteile in Turmendspielen zu oft nicht verwertet (ME-292) | 0.3.64 |
| `UCI_Elo`-Stufen liegen zu eng beieinander: niedrige spielen zu stark, hohe zu schwach (STR-07, ME-330) | 0.3.70 |
| König im Schach zählte bei den neuen Drohungen als hängende Figur (EXT-96, ME-340) | 0.3.68, vor der Veröffentlichung |
| Buch missachtete `go searchmoves` (BOK-02, ME-364), sehr große Zahlen bei `spin`-Optionen abgelehnt (UCI-11, ME-366) | 0.3.71 |
| Aufgegebene und remis vereinbarte Partien nicht gespeichert (EXT-63, ME-377), `--help` nannte `montecarlo` als direkten Aufruf, den es nicht gibt (ME-378), falsches Thema bei `hint 1` (EXT-85, ME-379) | 0.3.72 |
| SiCE wartete mit Stärkebegrenzung und Uhr auch bei fester Suchtiefe (EXT-11, ME-381) | 0.3.73 |
| Festungen wurden seit den neuen Correction Histories seltener erkannt (EXT-74, ME-315) | 0.3.66 |
| Sachliche Fehler in `explain`, `why` und `hint 1` (EXT-52, EXT-84, EXT-85, ME-387, ME-428) | 0.3.77 |
| `HistoryPruning` und `CounterMovePruning` hielten je eine Bedingung der SPEC nicht ein (EXT-58, EXT-65, ME-443), `UCI_Elo` bremste auch `go depth` und `go nodes` (STR-02, ME-452) | 0.3.77 |

Die Grafiken zeichnet `python3 tests/tools/status_charts.py` aus den Tabellen hier und in der Matrix, nach jeder Änderung neu starten.

Ältere Fassungen dieses Dokuments mit den Läufen zu 0.3.31 und 0.3.33 stehen in der Git-Historie.
