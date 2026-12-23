# SiCE - Teststatus

## Stand: 23.12.2026, SiCE 0.3.64

Dieses Dokument nennt nur Ergebnisse aus wirklichen Läufen. Zuerst steht der neueste vollständige Lauf, danach die älteren. Welche Anforderung welcher Test belegt, steht in [TEST_COVERAGE_MATRIX.md](TEST_COVERAGE_MATRIX.md), die Bedienung in [README.md](README.md).

## Anpassung an 0.3.64 (23.12.2026)

`bench` meldet jetzt 4483101 Knoten (EXT-94). 155 Skripte liefen unter Linux in der Cloud, ohne die Zeit- und Tempotests und die Matches. Keines zeigt einen Fehler der Engine.

- **EXT-12:** Der Test verlangte in einer einzigen Stellung nach dem Laden der Hashtabelle weniger als halb so viele Knoten. Einzelne Stellungen brauchen aber auch mehr, mit 0.3.63 ebenso wie mit 0.3.64. Er prüft jetzt die Summe über 25 Stellungen (65 % der Knoten, erlaubt sind 80 %).
- **Valgrind:** Die beiden Skripte brauchen ein Programm mit `SICE_ARCH=generic`, wenn der Prozessor AVX-512 hat. Damit bestehen sie.

Danach auf dem Mac mini (Apple M4), ME-312:

| Test | Neu geprüft | Ergebnis |
| :-- | :-- | :-- |
| `validation/selfplay/selfplay.py EXT-94` | Selbstspiel mit und ohne `RookEndgames`, 2158 Partien aus Turmendspielen, 4000 Knoten je Zug | +545 =1166 −447, **+15,8 Elo** (95 %: +9,0 bis +22,6); die SPEC nennt +19 ± 7 |
| `core/cli/test_ext_72_threat.sh` | volle Stärke auch mit `HumanErrors` und einem Profil mit Fehlern | 37 von 37 |
| `features/strength/test_ext_73_time_trouble.sh` | die gespielten Züge werden in Zeitnot schlechter | 29 von 29 |
| `features/strength/test_ext_90_between_games.sh` | zusammen mit `Adaptive Strength` | 47 von 47 |
| `core/build/test_ziel_01_project.sh` | VER-02: Hilfe und CHANGELOG vollständig | 21 bestanden, 1 übersprungen (braucht einen Leser) |

## Vollständiger Lauf auf dem Mac mini mit 0.3.63 (23.12.2026)

`tests/run_all_suite_tests.sh`, Apple M4, macOS 27.3.1, `bench` 4491014 Knoten, 28 Minuten, nichts anderes lief daneben:

| | Ergebnis |
| :-- | :-- |
| Testskripte, erster Lauf | 172 bestanden, 1 fehlgeschlagen, 8 übersprungen |
| Testskripte, mit Nachholläufen | 176 bestanden, 0 fehlgeschlagen, 5 übersprungen (die langen Matches) |
| Einzelprüfungen, erster Lauf | 1940 von 1941 bestanden, dazu 41 als übersprungen gemeldet |

- **Fehlschlag:** `tools/tuner/test_ext_28_tuner.sh` erwartete aus 20 Partien mindestens ein Bitbase-Ergebnis, es kam keines. Mit 100 Partien waren es 3, mit 400 Partien 15. Der Test war zu knapp bemessen und spielt jetzt 200 Partien (ME-303). Dabei zeigte sich eine zu strenge Prüfung: Stellungen mit 4 Steinen und Bauern schreibt `datagen` laut SPEC weiterhin, der Test verbot sie. Die neue Fassung besteht (42 von 42).
- **Nachgeholt:** `tools/test_ext_46_elo_calibration.sh` (9 von 9) und `tools/test_ext_69_sprt.sh` (28 von 28), weil fastchess im ersten Lauf nicht im Pfad war.
- **Mit Syzygy-Tabellen nachgeholt:** Zehn Skripte, denen im ersten Lauf die Tabellen fehlten, liefen danach mit Tabellen für 3 bis 5 Steine (SRC-08, EVL-06, EXT-18, EXT-27, EXT-28, EXT-50, EXT-74, EXT-81, ARG-06, TB-01 bis TB-03): 151 von 151 Prüfungen bestanden.
- **Sonst übersprungen:** die langen Matches, das Selbstspiel, andere Plattformen und Compiler, die CI und die echten Online-Dienste.

Alle Tests aus der folgenden Liste liefen dabei auch unter macOS. Die Zahlen dort stammen vom ersten Lauf unter Linux. Bei EXT-88 sind auf dem Mac nur 3 Prüfungen möglich, der Rest braucht Linux mit x86-64.

## Lücken geschlossen (ME-249, ME-250, ME-254)

Stand der Abdeckung: siehe Übersicht in der [Matrix](TEST_COVERAGE_MATRIX.md). Gelaufen am 22.12.2026 mit SiCE 0.3.33 auf Michaels Mac und unter Linux (4 Kerne, Cloud), alle ohne Fehlschlag der Engine:

| Test | Belegt | Ergebnis |
| :-- | :-- | :-- |
| `core/uci/test_opt_01_option_table.sh` | OPT-01, ZIEL-01 | 132 Optionen, alle in der SPEC oder in einem Rodent-Profil |
| `core/build/test_ziel_01_project.sh` | ZIEL-01, ZIEL-03, VER-02 (teilweise) | C++17, Text der GPL-3, Eintrag im CHANGELOG |
| `core/eval/test_ext_66_incremental_pst.sh` | EXT-64, EXT-66 | 162 Stellungen mit drei Profilen wie 0.3.25 |
| `core/search/test_ext_05_movegen.sh` | EXT-05 (teilweise) | kein legaler Zug fehlt |
| `core/timing/test_tim_04_time_adjustment.sh` | TIM-04 | stabiler bester Zug 525 ms, wechselnder 627 ms (Mac) |
| `core/build/full/test_ext_switches.sh` | EXT-01, 02, 04, 58, 60, 91, 92, 93, 94 | jeder Schalter wirkt; 0.3.22 hat `bench` 4630384; EXT-91 und EXT-92 zuerst mit 0.3.60, EXT-93 mit 0.3.62, EXT-94 mit 0.3.64 |
| `core/build/full/test_bld_05_compilers.sh` | BLD-01 (teilweise), BLD-05 | gleiche Knotenzahl mit GCC, Clang und als `sice.exe` unter Wine |
| `core/build/full/test_ext_08_online.sh` | EXT-08 | mit `SICE_NETWORK=1` auf dem Mac: Lichess dreimal von drei, chessdb.cn zweimal von drei |
| `tools/test_ext_46_elo_calibration.sh` | EXT-46 | Lauf mit zwei Stufen, 60 Partien |
| `tools/test_ext_69_sprt.sh` | EXT-69 | 28 Prüfungen |
| `features/annotate/test_ext_25_summary.sh` | EXT-25, Partiebewertung (ME-256) | 49 Prüfungen, zuerst mit 0.3.34 unter Linux |
| `core/cli/test_ext_72_threat.sh` | EXT-72 (ME-258) | 34 Prüfungen, zuerst mit 0.3.35 unter Linux |
| `features/strength/test_ext_73_time_trouble.sh` | EXT-73 (ME-259) | 28 Prüfungen, zuerst mit 0.3.36 unter Linux; fand ME-261 |
| `core/search/test_ext_74_fortress.sh` | EXT-74 (ME-262) | 27 Prüfungen, zuerst mit 0.3.37 unter Linux |
| `core/timing/test_ext_75_weak_levels.sh` | EXT-75 (ME-266) | 15 Prüfungen, zuerst mit 0.3.38 unter Linux; mit 0.3.37 schlagen 9 davon fehl |
| `core/eval/test_ext_77_dynamism.sh` | EXT-77 (ME-265) | 30 Prüfungen, zuerst mit 0.3.40 unter Linux |
| `features/fingerprint/test_ext_76_aggressiveness.sh` | EXT-76 (ME-263) | 40 Prüfungen, zuerst mit 0.3.41 unter Linux; ab 0.3.62 entfällt der Vergleich mit den Werten von 0.3.37 (39 Prüfungen, 1 übersprungen, ME-297); fand die ungenaue Rundung in der SPEC (ME-264) |
| `tools/test_ext_78_speedtest.sh` | EXT-78 (ME-271) | 49 Prüfungen, zuerst mit 0.3.46 unter Linux |
| `core/uci/test_ext_79_engine_about.sh` | EXT-79 (ME-272) | 11 Prüfungen, zuerst mit 0.3.46 unter Linux |
| `features/puzzles/test_ext_80_puzzles.sh` | EXT-80 (ME-275, ME-276, ME-286) | 45 Prüfungen, zuerst mit 0.3.59 unter Linux |
| `core/cli/test_ext_81_endgame_training.sh` | EXT-81, EXT-25 (`new` mit Zusatz während `analyze`) (ME-231) | 51 Prüfungen und 1 übersprungen, zuerst mit 0.3.49 unter Linux |
| `features/book/core/test_ext_82_book_command.sh` | EXT-82 (ME-232) | 28 Prüfungen, zuerst mit 0.3.50 unter Linux |
| `core/build/test_ext_68_ci_workflow.sh` | EXT-59, EXT-68, dazu BLD-01 und BLD-02 unter Windows (ME-307, ME-312) | mit 0.3.64 gelaufen; `SICE_NETWORK=1` fragt den letzten erfolgreichen Lauf auf GitHub ab, braucht das Python-Modul yaml |
| `core/build/full/test_ext_88_universal.sh` | EXT-88 (ME-282) | 22 Prüfungen, etwa 5 Minuten, mit 0.3.56 unter Linux gelaufen |
| `core/search/test_ext_83_mate_solver.sh` | EXT-83 (ME-277) | 33 Prüfungen, zuerst mit 0.3.56 unter Linux |
| `core/eval/test_ext_84_explain.sh` | EXT-84 (ME-278) | 26 Prüfungen, zuerst mit 0.3.56 unter Linux |
| `core/cli/test_ext_85_staged_hints.sh` | EXT-85 (ME-279) | 25 Prüfungen, zuerst mit 0.3.56 unter Linux |
| `features/playerstyle/test_ext_86_playerstyle.sh` | EXT-86 (ME-280, ME-286) | 53 Prüfungen, zuerst mit 0.3.59 unter Linux |
| `core/profile/test_ext_87_endgame_swindler.sh` | EXT-87 (ME-281) | 21 Prüfungen, zuerst mit 0.3.56 unter Linux |
| `core/search/test_ext_89_avoid_repetitions.sh` | EXT-89 (ME-284) | 15 Prüfungen, zuerst mit 0.3.57 unter Linux |
| `features/strength/test_ext_90_between_games.sh` | EXT-90 (ME-285) | 44 Prüfungen, zuerst mit 0.3.58 unter Linux |
| `core/timing/test_ext_11_simulated_time.sh` | EXT-11, Fassung ab 0.3.60 (ME-287) | 17 Prüfungen, zuerst mit 0.3.60 unter Linux |
| `features/annotate/test_ext_25_performance.sh` | EXT-25, geschätzte Leistung (ME-294) | 19 Prüfungen, zuerst mit 0.3.62 unter Linux |
| `core/draw/test_drw_01_repetition.sh` | DRW-01, Fassung ab 0.3.62 (ME-297) | 9 Prüfungen, zuerst mit 0.3.62 unter Linux |
| `core/eval/test_ext_94_rook_endgames.sh` | EXT-94 (ME-308) | 29 Prüfungen, zuerst mit 0.3.64 unter Linux |
| `tools/tuner/test_ext_28_tuner.sh` | EXT-28, Format mit Suchwert, `--lambda` (ME-255), `threads` und Tablebases (ME-270) | 42 Prüfungen, zuerst mit 0.3.47 unter Linux |

Selbstspiel mit gegen ohne Merkmal (`validation/selfplay/selfplay.py`), 300 Partien je Zeile, Elo aus Sicht der Version mit dem Merkmal. EXT-26 bis EXT-33 liefen unter Linux, die übrigen mit 0.3.50 auf dem Mac (23.12.2026). Bedenkzeit 6 s + 0,06 s, bei EXT-39 1 s + 0,01 s:

| Anforderung | ohne | Ergebnis | Elo (95 %) | Zeitüberschreitungen |
| :-- | :-- | :-- | :-- | --: |
| EXT-26 | `CounterMoves`, `ContinuationHistory`, `CaptureHistory` | +89 =160 −51 | +44,2 (+15,9 bis +73,2) | 0 |
| EXT-29 | `SingularExtension` | +84 =143 −73 | +12,7 (−17,5 bis +43,2) | 0 |
| EXT-30 | `ProbCut` | +83 =141 −76 | +8,1 (−20,2 bis +36,6) | 0 |
| EXT-31 | `InternalIterativeReduction` | +79 =160 −61 | +20,9 (−6,3 bis +48,3) | 0 |
| EXT-33 | `CorrectionHistory` | +75 =157 −68 | +8,1 (−20,1 bis +36,4) | 0 |
| EXT-34 | `Threats` | +76 =168 −56 | +23,2 (−3,5 bis +50,2) | 0 |
| EXT-35 | `PieceTerms` | +77 =172 −51 | +30,2 (+5,8 bis +54,8) | 0 |
| EXT-36 | `DrawScaling` | +56 =182 −62 | −6,9 (−31,3 bis +17,4) | 0 |
| EXT-37 | `UpcomingRepetition` | +69 =165 −66 | +3,5 (−24,2 bis +31,2) | 0 |
| EXT-38 | `Complexity` | +74 =168 −58 | +18,5 (−7,1 bis +44,4) | 0 |
| EXT-39 | `BulletCorrection` | +91 =135 −74 | +19,7 (−8,7 bis +48,4) | 0 |
| EXT-47 | `SafeChecks` | +72 =171 −57 | +17,4 (−7,5 bis +42,5) | 0 |
| EXT-60 | `DoubleExtension`, `FallingEvalTime`, `DynamicContempt` | +62 =186 −52 | +11,6 (−12,5 bis +35,7) | 0 |

Alle 13 Vergleiche bestehen. Ein Gewinn ist nur bei EXT-26 und EXT-35 nachgewiesen, bei den anderen schließt der Bereich die 0 ein. Bei EXT-39 gab es auf beiden Seiten keine Zeitüberschreitung, die Wirkung der Korrektur ist damit nicht gezeigt.

„Nicht schlechter“ gilt als erfüllt, solange das obere Ende des 95-%-Bereichs nicht unter 0 liegt. Kleine Verluste lassen sich mit 300 Partien nicht ausschließen.

## Neue Tests (ME-205 bis ME-209)

28 neue Testskripte decken die Lücken, die dieses Dokument bisher nannte. Sie sind aus den Akzeptanzkriterien der SPEC geschrieben, ohne den Code der Engine zu lesen. Gelaufen sind sie am 22.12.2026 mit SiCE 0.3.33 auf Michaels Mac (Apple M1, macOS 27.2.1) und unter Linux (4 Kerne, Cloud). Die Tabellen weiter unten stammen aus dem Lauf mit 0.3.31 und enthalten sie nicht.

| | Mac | Linux |
| :-- | :-- | :-- |
| Testskripte | 28 bestanden, 0 fehlgeschlagen | 28 bestanden, 0 fehlgeschlagen |
| Einzelprüfungen | 337 von 337 bestanden, dazu 7 als übersprungen gemeldet | 341 von 341 bestanden, dazu 6 als übersprungen gemeldet |

Übersprungen sind auf dem Mac: BLD-01 auf Linux und Windows, BLD-02 mit `x86-64-avx2` und MSVC, die echten Online-Dienste (EXT-08), Transparent Huge Pages (EXT-20) und der Vergleich der CI-Builds (EXT-59). Während des Laufs lief auf dem Mac ein Virenscanner mit, die Zeitprüfungen bestanden trotzdem.

Mit 0.3.32 schlugen vier Skripte fehl. Die Abweichungen von der SPEC sind in 0.3.33 behoben:

| Test | Abweichung | Issue |
| :-- | :-- | :-- |
| `core/cli/test_ext_61_resign_draw.sh` | XBoard-Option `Can resign=1` wird abgelehnt, nur `true` wird angenommen | ME-213 |
| `validation/hash/test_ext_12_after_bestmove.sh` | direkt nach `bestmove` wird das Speichern der Hashtabelle auf einem ausgelasteten Rechner oft abgelehnt | ME-214 |
| `core/draw/test_ext_13_opponent_contempt.sh` | der Elo-Vorsprung enthält die zufällige Streuung aus STR-02 | ME-215 |
| `features/strength/test_ext_16_adaptive_strength.sh` | wirksame Elo 2820 statt höchstens 2800 | ME-215 |

Offene Fragen an die SPEC (EXT-63, EXT-16, EXT-18) sind mit ME-216 geklärt. Gegenprobe: Mit einem nachgebauten Programm, das nur `uciok`, `readyok` und immer denselben Zug ausgibt, bestand keiner der 21 Tests außerhalb von `core/build`.

## Zusammenfassung (Lauf auf Michaels iMac mit 0.3.31)

| | Ergebnis |
| :-- | :-- |
| Testskripte (ohne `validation/`) | 118 bestanden, 0 fehlgeschlagen, 7 übersprungen |
| Einzelprüfungen (ohne drei ältere Skripte, die nicht einzeln zählen) | 778 von 778 bestanden, dazu 17 als übersprungen gemeldet |
| Anforderungen der SPEC (aktueller Stand) | 233 von 238 voll belegt, 2 teilweise, 2 Ziele nicht bestätigt, 1 nicht prüfbar |
| Sicherheitstests | 6 bestanden, 0 fehlgeschlagen, 2 übersprungen |
| Partien: TIM-09 (belegt auch NFR-03) | 1000 Partien mit 0.3.31 gespielt und bestanden, SiCE 0 Zeitüberschreitungen, siehe [RESULTS.md](validation/tournaments/RESULTS.md) |
| Partien: STR-07, NFR-05, NFR-10 | 3600 Partien mit 0.3.50 gespielt (23.12.2026), STR-07 und NFR-05 bestanden, die Schwächen aus NFR-10 stehen in ME-291 und ME-292, siehe [RESULTS.md](validation/tournaments/RESULTS.md) |
| Partien: NFR-09 | kein eigener Lauf, der Lauf zu TIM-09 bestätigt 3000 Elo nicht |

In diesem Lauf schlug kein Test fehl. Die beiden Abweichungen aus dem Lauf mit 0.3.30 sind in 0.3.31 behoben: Buchlernen zählt jetzt auch die letzte Suche der Partie (EXT-43, ME-201), und eine ersetzte Hashtabelle belegt unter macOS keinen Speicher mehr (NFR-06, ME-202).

## Testkategorien

Skripte: bestanden / fehlgeschlagen / übersprungen.

| Kategorie | Status | SPEC-IDs | Skripte | Prüfungen | Notiz |
| :-- | :-- | :-- | :-- | :-- | :-- |
| **annotate** | ✅ PASS | EXT-25 | 1 / 0 / 0 | 12 von 12 | `hint`, `analyze`, `annotate`; 12 neue Prüfungen zu Zahlen außerhalb der Bereiche (ME-286), zuerst mit 0.3.59 unter Linux |
| **bitbases** | ✅ PASS | EXT-18 | 1 / 0 / 0 | 7 von 7, 1 übersprungen |  |
| **book** | ✅ PASS | BOK-01 bis BOK-06, BOK-08, EXT-24 | 2 / 0 / 0 | 24 von 24 |  |
| **book/from_pgn** | ✅ PASS | EXT-24 | 1 / 0 / 0 | 6 von 6 |  |
| **book/learning** | ✅ PASS | EXT-43 | 1 / 0 / 0 | 4 von 4 |  |
| **chess960** | ✅ PASS | C960-01 bis C960-03, BOK-07 | 4 / 0 / 0 | 15 von 15 |  |
| **cli** | ✅ PASS | CLI-01 bis CLI-13, ARG-01 bis ARG-10, ERR-01 bis ERR-06, EXT-48, EXT-51 | 21 / 0 / 0 | 187 von 187 | zwei ältere Sammeltests zählen ihre Prüfungen nicht einzeln |
| **draw** | ✅ PASS | DRW-01 bis DRW-05 | 5 / 0 / 0 | 15 von 15 |  |
| **epd** | ✅ PASS | EXT-21 | 3 / 0 / 0 | 18 von 18 |  |
| **eval** | ✅ PASS | EVL-01 bis EVL-04, EVL-06, EVL-07, EXT-34 bis EXT-36, EXT-38, EXT-47 | 11 / 0 / 0 | 42 von 42, 5 übersprungen | übersprungen: Selbstspiel mit 300 Partien |
| **fingerprint** | ✅ PASS | EXT-52 | 1 / 0 / 0 | 7 von 7 |  |
| **fuzz** | ✅ PASS | ERR-07 | 1 / 0 / 0 |  | 10 000 Zeilen ohne Absturz, keine Einzelzählung |
| **montecarlo** | ✅ PASS | EXT-54 | 1 / 0 / 0 | 7 von 7 |  |
| **multipv_ponder** | ✅ PASS | SRC-09, UCI-08 | 1 / 0 / 0 | 7 von 7 |  |
| **perft** | ✅ PASS | NFR-01, TOOL-02 | 1 / 0 / 0 | 10 von 10 | Anhang A bis Tiefe 5 |
| **performance** | ✅ PASS | NFR-02, NFR-04 bis NFR-10, SRC-06, SRC-07, EXT-03 | 6 / 0 / 4 | 9 von 9, 1 übersprungen | übersprungen: Partien und das offene Ziel NFR-07 |
| **position_learning** | ✅ PASS | EXT-56 | 1 / 0 / 0 | 3 von 3 |  |
| **profile** | ✅ PASS | PRF-01 bis PRF-10, EXT-45 | 13 / 0 / 0 | 58 von 58 |  |
| **search** | ✅ PASS | SRC-01 bis SRC-05, SRC-08, SRC-09, EXT-06, EXT-26, EXT-29 bis EXT-31, EXT-37 | 12 / 0 / 0 | 51 von 51, 6 übersprungen | übersprungen: Selbstspiel mit 300 Partien |
| **spsa** | ✅ PASS | EXT-22 | 1 / 0 / 0 | 6 von 6, 1 übersprungen |  |
| **strength** | ✅ PASS | STR-01 bis STR-07, EXT-44, EXT-55 | 3 / 0 / 1 | 24 von 24 | übersprungen: STR-07 (Partien, später mit 0.3.50 gespielt und bestanden) |
| **swindle** | ✅ PASS | EXT-50 | 1 / 0 / 0 | 7 von 7 |  |
| **syzygy** | ✅ PASS | TB-01 bis TB-04, EXT-27, EXT-42 | 3 / 0 / 0 | 25 von 25 | mit Tabellen bis 6 Steine |
| **timing** | ✅ PASS | TIM-01 bis TIM-07, TIM-09, EXT-39 | 7 / 0 / 2 | 27 von 27, 2 übersprungen | übersprungen: TIM-04 (SOLL), TIM-09 (Partien) |
| **tools** | ✅ PASS | TOOL-01 bis TOOL-03, ARG-09, EXT-46 | 5 / 0 / 0 | 42 von 42, 1 übersprungen |  |
| **tuner** | ✅ PASS | TUN-01 bis TUN-04, EXT-28 | 2 / 0 / 0 | 22 von 22 |  |
| **uci** | ✅ PASS | UCI-01 bis UCI-16, MOD-01 bis MOD-07, EXT-40, EXT-49, EXT-53 | 8 / 0 / 0 | 112 von 112 |  |
| **xboard** | ✅ PASS | EXT-23 | 1 / 0 / 0 | 31 von 31 |  |
| **build** | neu | BLD-01 bis BLD-05, EXT-08, EXT-19, EXT-59 | | | siehe „Neue Tests“ |
| **hash** | ✅ PASS | ARG-03, EXT-52 | 2 / 0 / 0 | | EXT-12 (gespeicherter Hash): siehe „Neue Tests“ |
| **concurrency** | ✅ PASS | CON-001 | 1 / 0 / 0 | | Suchen mit mehreren Threads |
| **race_conditions** | ✅ PASS | CON-002 | 1 / 0 / 0 | | Optionen und Partien während der Suche ändern |
| **input** | ✅ PASS | INP-001 | 1 / 0 / 0 | | FEN-Prüfung |
| **memory** | ✅ PASS | MEM-001, MEM-004 | 1 / 0 / 1 | | MEM-004 gibt nur Hinweise |
| **static_analysis** | ✅ PASS | STAT-001, STAT-003 | 2 / 0 / 0 | | Clang Static Analyzer und Sanitizer |
| **valgrind** | ⏭️ SKIP | VAL-001 | 0 / 0 / 1 | | auf diesem Mac nicht vorhanden |
| **tournament** | ⏭️ SKIP | NFR-05, NFR-09, NFR-10 | | | in diesem Lauf nicht gespielt; STR-07, NFR-05 und NFR-10 später mit 0.3.50 |

## Messwerte

| Messung | Ergebnis | Ziel |
| :-- | :-- | :-- |
| `bench`, bester Wert | 2,29 Mio. Knoten je Sekunde | NFR-02: 1 Mio. ✅, NFR-07 (P2): 3 Mio. noch nicht erreicht |
| 4 Threads gegen 1 Thread, 10 s | 3,9-fach | NFR-08: 1,5-fach ✅ |
| WAC, 1 s je Stellung | 286 von 300 (95 %) | NFR-04: 80 % ✅ |
| Speicher bei `Hash` 16 / 64 / 256 | 22 / 70 / 262 MB | NFR-06: höchstens 80 / 128 / 320 MB ✅ |
| Coverage der funktionalen Tests (`run_full_coverage.sh`) | 83,6 % der Zeilen, 89,0 % der Funktionen (gemessen mit 0.3.30) | kein Ziel in der SPEC. Damals ganz ohne Abdeckung: `mcts.cpp` (EXT-09) und `pgngame.cpp` (EXT-63), beide haben jetzt Tests |
| Zufällige Befehlszeilen | 10 000 ohne Absturz | ERR-07 ✅ |

## Nicht geprüft

- **Partien:** NFR-09 (kein eigener Lauf). Startbefehle in [README.md](README.md).
- **Valgrind:** auf diesem Mac nicht vorhanden, der Test meldet sich als übersprungen.
- **CI:** `core/build/test_ext_68_ci_workflow.sh` prüft, was die Workflow-Datei zusagt, und spielt den Job *All checks passed* mit erfundenen Ergebnissen durch (ME-307). Ob ein Lauf auf GitHub Actions gelingt, zeigt nur GitHub selbst.

## Was am 22.12.2026 geändert wurde (ME-200)

- Vor der Reparatur liefen 119 Skripte: 90 meldeten Erfolg, 29 einen Fehler. Viele der 90 bestanden in jedem Fall, weil auch der Fehlerzweig Erfolg meldete. Viele der 29 suchten SiCE im falschen Ordner.
- Fast alle Tests sind nach den Akzeptanzkriterien der SPEC neu geschrieben und benutzen dieselben Prüffunktionen aus `lib/`.
- Die Syzygy-Tests sind wieder da. Sie fehlten im Repository, weil die `.gitignore`-Regel `syzygy/` auch den Testordner traf.
- Die Startskripte finden die Tests ihres Ordners selbst, melden fehlende Dateien als Fehler und Übersprungenes als übersprungen.
- Tests in `core/cli`, deren Dateiname eine falsche SPEC-ID trug, sind umbenannt.
- Der Coverage-Lauf zeigte eine zu kurze Wartezeit im Bitbase-Test bei langsamen Builds. Der Test ist korrigiert und dreimal mit dem normalen Build bestanden.
- Aufgeräumt (ME-204): überholte Berichte mit unbelegten Zahlen, doppelte Startskripte und doppelte Tests sind gelöscht, irreführende Dateinamen geändert. In der Git-Historie bleibt alles erhalten.

## Vorschläge

1. **Stärkestufen nachstellen:** Bei STR-07 liegen 1200 (+189) und 2000 (−182) nur knapp innerhalb von ± 200.
2. **Tuning prüfen:** Nach dem Texel-Tuning stehen die Werte der Bauernketten am Rand ihres Bereichs (`P_BIGCHAIN` und `P_SMALLCHAIN` 0, `P_CS1`, `P_CS2` und `P_CSEDGE` 50).
