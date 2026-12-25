# SiCE - Teststatus

**Stand: 25.12.2026, SiCE 0.3.77.** Hier stehen nur Ergebnisse aus wirklichen Läufen. Welcher Test welche Anforderung belegt, steht in der [Matrix](TEST_COVERAGE_MATRIX.md), die Bedienung in der [README](README.md), die Matches ausführlich in [RESULTS.md](validation/tournaments/RESULTS.md).

## Auf einen Blick

![Anforderungen der SPEC: wie viele voll belegt, teilweise belegt, nicht bestätigt oder nicht prüfbar sind](charts/requirements.svg)

![Ziel und Messwert für Spielstärke, Tempo, Taktiktest und Speicher](charts/targets.svg)

| | Ergebnis |
| :-- | :-- |
| Anforderungen der SPEC | **248 von 251 voll belegt**, 1 teilweise, 2 Ziele nicht bestätigt |
| Vollständiger Lauf, Mac mini, 0.3.63 | **176 Skripte bestanden, 0 fehlgeschlagen**, 5 übersprungen (die langen Matches) |
| Einzelprüfungen in diesem Lauf | 2077 bestanden, 0 fehlgeschlagen, 29 übersprungen |
| 0.3.65 unter Linux | 151 Skripte und alle Compile-Schalter bestanden; nur die Festungsmeldung fehlte teils (ME-315, behoben mit 0.3.66) |
| 0.3.66 unter Linux und Windows | alle Funktions-, Sicherheits- und Windows-Tests bestanden ([CI-Lauf](https://github.com/silitho/SiCE/actions/runs/51462417702)), `bench` unverändert |
| 0.3.68 unter Linux | 151 Skripte bestanden, 4 übersprungen (drei brauchen Syzygy-Tabellen, eines ist ein langes Match); dazu alle Compile-Schalter, `bench` 4017203 |
| 0.3.70 unter Linux | 18 Skripte rund um die Elo-Stufen und die Tests zu den neuen Funktionen aus 0.3.69 bestanden, `bench` unverändert |
| 0.3.70 auf dem Mac mini | zwei vorher schwankende Tests (EXT-81, EXT-25) in acht Läufen immer bestanden, dazu EXT-97 und EXT-98 (ME-361) |
| 0.3.72 unter Linux | sechs Skripte mit den neuen Prüfungen zu UCI-05, UCI-11, BOK-02, BOK-08, EXT-63, EXT-82, EXT-85 und ARG-01 bestanden (ME-376, ME-380), `bench` unverändert |
| 0.3.73 unter Linux | Test zur simulierten Bedenkzeit mit den neuen Prüfungen bestanden (EXT-11, ME-384) |
| 0.3.74 unter Linux | EXT-99 (Erklärungen auf Deutsch) und zehn Skripte rund um Konsole, Optionen, `explain`, `why` und `hint` bestanden (ME-345), `bench` unverändert |
| 0.3.75 unter Linux | Test zum Eröffnungsbuch mit den neuen Prüfungen zu BOK-09 und 14 weitere Skripte rund um Buch, Profile, Optionen und Kommandozeile bestanden (ME-396), `bench` unverändert |
| 0.3.76 unter Linux | vier Skripte zu XBoard, gestuften Tipps und Deutsch bestanden, mit den neuen Prüfungen zu EXT-23, EXT-62 und EXT-99 (ME-405), `bench` unverändert |
| 0.3.77 unter Linux | EXT-52 (`why`) und EXT-99 mit den neuen Prüfungen bestanden (ME-408), dazu Spielseite in Chromium mit Patt und behaltenen Einstellungen, `bench` unverändert |
| 0.3.77 unter Linux, Cloud | Test zu EXT-71 mit eingeschaltetem Schalter `NodeShareTime` samt TIM-02 bis TIM-08 bestanden, dazu alle Compile-Schalter (74 Prüfungen) |
| 0.3.77 unter Linux, Cloud | Test zu den Zwischenspeichern der Bewertung bestanden (EVL-05) |
| 0.3.77 unter Linux, Cloud | EXT-52, EXT-84, EXT-85 und EXT-99 mit den neuen Prüfungen zu den berichtigten Erklärungen bestanden (ME-429), `bench` unverändert |
| Webseite, 25.12.2026 | Browsertest `web/test.js` zur Analyse (WEB-01 bis WEB-04) in Chromium, Firefox und WebKit bestanden (GitHub, Workflow *Website*) |
| CI auf GitHub, 0.3.65 | [grün](https://github.com/silitho/SiCE/actions/runs/51378983042) unter Linux, macOS und Windows, überall `bench` 4271467 |
| Lange Matches | TIM-09, NFR-05 und STR-07 bestanden, NFR-10 gemessen; NFR-09 mit 3003 knapp nicht bestätigt |

## Was noch offen ist

| Anforderung | Stand |
| :-- | :-- |
| NFR-09 (3000 Elo) | mit 0.3.64 gemessen: 3003 auf Stockfishs Skala, Bereich 2986 bis 3021 (1000 Partien); belegt ist das Ziel erst, wenn auch die untere Grenze bei 3000 liegt |
| NFR-07 (3 Mio. Knoten je Sekunde) | auf dem Referenzrechner (iMac, M1) 2,29 Mio.; der schnellere Mac mini (M4) schafft 3,33 Mio. |
| VER-02 (Änderungen dokumentiert) | Versionen, Optionen und Befehle sind geprüft; ob jede Änderung beschrieben ist, muss jemand lesen |

## Vollständiger Lauf je Bereich

`tests/run_all_suite_tests.sh` auf dem Mac mini (Apple M4, macOS 27.3.1) am 23.12.2026 mit 0.3.63, 28 Minuten. Zwölf Skripte wurden nachgeholt, weil im ersten Durchgang fastchess und die Syzygy-Tabellen fehlten; eines davon, EXT-28, schlug zuerst fehl, weil der Test zu knapp bemessen war (ME-303).

| Bereich | Prüft | Skripte | Prüfungen | Übersprungen |
| :-- | :-- | --: | --: | --: |
| `core/build` | Build, Compiler, Schalter, CI-Datei | 12 | 138 | 14 |
| `core/cli` | Konsole, Programmargumente, Fehlerfälle | 27 | 436 | |
| `core/draw` | Remisregeln, Contempt | 7 | 59 | |
| `core/eval` | Bewertung | 14 | 108 | 5 |
| `core/perft` | Zuggenerator | 1 | 10 | |
| `core/profile` | Persönlichkeitsprofile | 16 | 96 | |
| `core/search` | Suche | 17 | 166 | 6 |
| `core/timing` | Zeitmanagement | 12 | 75 | 1, dazu TIM-09 |
| `core/uci` | UCI-Protokoll und Optionen | 15 | 216 | 1 |
| `features` | Bücher, Analyse, Spielstärke, Chess960, Syzygy, XBoard und weitere | 36 | 553 | 1, dazu STR-07 |
| `performance` | Tempo, Speicher, WAC | 7 | 10 | dazu NFR-05, NFR-09, NFR-10 |
| `tools` | `bench`, Tuner, SPSA, SPRT, Fuzzing | 11 | 186 | 1 |
| `validation/hash` | Hashtabelle speichern und laden | 1 | 24 | |
| **Summe** | | **176** | **2077** | **29 Prüfungen, 5 Matches** |

`validation/security` gehört nicht zu diesem Lauf. Diese Tests bestehen mit 0.3.64 unter Linux und in der CI, Valgrind eingeschlossen (braucht `SICE_ARCH=generic`, wenn der Prozessor AVX-512 hat).

**Warum 29 Prüfungen übersprungen sind:** 11 brauchen Selbstspiel (siehe unten), 9 eine andere Plattform oder einen anderen Compiler, 2 einen Lauf auf GitHub, 3 den CHANGELOG oder einen Leser, 4 sind Einzelfälle (echte Online-Dienste, `SICE_TUNE`-Build, Zugsortierung, veralteter Vergleich mit 0.3.37). Die Prüfungen zu GitHub und Windows sind inzwischen durch die CI belegt.

## Messwerte

Mac mini, 0.3.63. Während der Messung lief dort noch ein Match, auf dem freien Rechner sind die Werte eher besser. Mit der Bewertung ab 0.3.68 rechnet SiCE laut CHANGELOG etwa 8 % weniger Knoten je Sekunde, hier noch nicht nachgemessen.

| Messung | Ergebnis | Ziel |
| :-- | :-- | :-- |
| `bench`, 1 Thread | 3,33 Mio. Knoten je Sekunde (0.3.65) | NFR-02: 1 Mio. ✅ |
| 4 Threads gegen 1 Thread | 3,8-fach | NFR-08: 1,5-fach ✅ |
| WAC, 1 s je Stellung | 289 von 300 (96 %) | NFR-04: 80 % ✅ |
| Speicher bei `Hash` 16 / 64 / 256 | 22 / 70 / 262 MB | NFR-06: höchstens 80 / 128 / 320 MB ✅ |
| Zufällige Befehlszeilen | 10 000 ohne Absturz | ERR-07 ✅ |
| Codeabdeckung (`run_full_coverage.sh`) | 83,6 % der Zeilen, 89,0 % der Funktionen, mit 0.3.30 | kein Ziel in der SPEC |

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

Die Grafiken zeichnet `python3 tests/tools/status_charts.py` aus den Tabellen hier und in der Matrix, nach jeder Änderung neu starten.

Ältere Fassungen dieses Dokuments mit den Läufen zu 0.3.31 und 0.3.33 stehen in der Git-Historie.
