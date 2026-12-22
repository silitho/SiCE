# SiCE - Teststatus

## Stand: 22.12.2026, SiCE 0.3.30

Dieses Dokument nennt nur Ergebnisse, die ein Lauf auf Michaels Mac am 22.12.2026 gezeigt hat (`build/sice`, `bench` 4491014 Knoten, Syzygy-Tabellen bis 6 Steine). Welche Anforderung welcher Test belegt, steht in [TEST_COVERAGE_MATRIX.md](TEST_COVERAGE_MATRIX.md), die Bedienung in [README.md](README.md).

## Zusammenfassung

| | Ergebnis |
| :-- | :-- |
| Testskripte (ohne `validation/`) | 118 bestanden, 2 fehlgeschlagen, 9 übersprungen |
| Einzelprüfungen (ohne vier ältere Skripte, die nicht einzeln zählen) | 780 von 784 bestanden, dazu 17 als übersprungen gemeldet |
| Anforderungen der SPEC | 146 von 214 voll belegt, 31 teilweise, 24 ohne Test |
| Sicherheitstests | 6 bestanden, 0 fehlgeschlagen, 2 übersprungen |
| Partien (TIM-09, STR-07, NFR-05, NFR-09, NFR-10) | nicht gespielt, nur mit je 2 Partien ausprobiert |

Zwei Tests schlagen fehl, beide zeigen eine Abweichung von SiCE und keinen Fehler im Test.

## Fehlgeschlagen

| Test | Anforderung | Befund |
| :-- | :-- | :-- |
| [features/book/learning/test_ext_43_basic.sh](features/book/learning/test_ext_43_basic.sh) | EXT-43 | Nach zwei Suchen hinter dem Buch und `ucinewgame` muss ein Buchzug gelernt sein. SiCE lernt erst ab drei Suchen, weil die Bewertung der letzten Suche erst beim nächsten `go` gezählt wird. |
| [performance/test_nfr06_memory.sh](performance/test_nfr06_memory.sh) | NFR-06 | Gemessen 86 MB bei `Hash` 16, 150 MB bei 64 und 342 MB bei 256. Erlaubt sind Hash + 64 MB. Unter macOS bleibt der Speicher der vorher angelegten Tabelle beim Prozess, sobald `Hash` gesetzt wird. Auf anderen Systemen ist das nicht gemessen. |

## Testkategorien

Skripte: bestanden / fehlgeschlagen / übersprungen.

| Kategorie | Status | SPEC-IDs | Skripte | Prüfungen | Notiz |
| :-- | :-- | :-- | :-- | :-- | :-- |
| **annotate** | ✅ PASS | EXT-25 | 1 / 0 / 0 | 12 von 12 | `hint`, `analyze`, `annotate` |
| **bitbases** | ✅ PASS | EXT-18, EXT-44 | 2 / 0 / 0 | 12 von 12, 1 übersprungen |  |
| **book** | ✅ PASS | BOK-01 bis BOK-06, BOK-08, EXT-24 | 2 / 0 / 0 | 24 von 24 |  |
| **book/from_pgn** | ✅ PASS | EXT-24 | 1 / 0 / 0 | 6 von 6 |  |
| **book/learning** | ❌ FAIL | EXT-43 | 0 / 1 / 0 | 4 von 5 | Fehler in SiCE, siehe oben |
| **chess960** | ✅ PASS | C960-01 bis C960-03, BOK-07 | 4 / 0 / 0 | 15 von 15 |  |
| **cli** | ✅ PASS | CLI-01 bis CLI-13, ARG-01 bis ARG-10, ERR-01 bis ERR-06, EXT-48, EXT-51 | 23 / 0 / 0 | 192 von 192 | drei ältere Sammeltests zählen ihre Prüfungen nicht einzeln |
| **draw** | ✅ PASS | DRW-01 bis DRW-05 | 5 / 0 / 0 | 15 von 15 |  |
| **epd** | ✅ PASS | EXT-21 | 3 / 0 / 0 | 18 von 18 |  |
| **eval** | ✅ PASS | EVL-01 bis EVL-04, EVL-06, EVL-07, EXT-34 bis EXT-36, EXT-38, EXT-47 | 11 / 0 / 0 | 42 von 42, 5 übersprungen | übersprungen: Selbstspiel mit 300 Partien |
| **fingerprint** | ✅ PASS | EXT-52 | 1 / 0 / 0 | 7 von 7 |  |
| **fuzz** | ✅ PASS | ERR-07 | 1 / 0 / 0 |  | 10 000 Zeilen ohne Absturz, keine Einzelzählung |
| **montecarlo** | ✅ PASS | EXT-54 | 1 / 0 / 0 | 7 von 7 |  |
| **multipv_ponder** | ✅ PASS | SRC-09, UCI-08 | 1 / 0 / 0 | 7 von 7 |  |
| **perft** | ✅ PASS | NFR-01, TOOL-02 | 1 / 0 / 0 | 10 von 10 | Anhang A bis Tiefe 5 |
| **performance** | ❌ FAIL | NFR-02, NFR-04 bis NFR-10, SRC-06, SRC-07, EXT-03 | 5 / 1 / 6 | 6 von 9, 1 übersprungen | übersprungen: Partien und das offene Ziel NFR-07 |
| **position_learning** | ✅ PASS | EXT-56 | 1 / 0 / 0 | 3 von 3 |  |
| **profile** | ✅ PASS | PRF-01 bis PRF-10, EXT-45 | 13 / 0 / 0 | 58 von 58 |  |
| **search** | ✅ PASS | SRC-01 bis SRC-05, SRC-08, SRC-09, EXT-06, EXT-26, EXT-29 bis EXT-31, EXT-37 | 12 / 0 / 0 | 51 von 51, 6 übersprungen | übersprungen: Selbstspiel mit 300 Partien |
| **spsa** | ✅ PASS | EXT-22 | 1 / 0 / 0 | 6 von 6, 1 übersprungen |  |
| **strength** | ✅ PASS | STR-01 bis STR-07, EXT-55 | 2 / 0 / 1 | 19 von 19 | übersprungen: STR-07 (Partien) |
| **swindle** | ✅ PASS | EXT-50 | 1 / 0 / 0 | 7 von 7 |  |
| **syzygy** | ✅ PASS | TB-01 bis TB-04, EXT-27, EXT-42 | 3 / 0 / 0 | 25 von 25 | mit Tabellen bis 6 Steine |
| **timing** | ✅ PASS | TIM-01 bis TIM-07, TIM-09, EXT-39 | 8 / 0 / 2 | 32 von 32, 2 übersprungen | übersprungen: TIM-04 (SOLL), TIM-09 (Partien) |
| **tools** | ✅ PASS | TOOL-01 bis TOOL-03, ARG-09, EXT-46 | 5 / 0 / 0 | 42 von 42, 1 übersprungen |  |
| **tuner** | ✅ PASS | TUN-01 bis TUN-04, EXT-28 | 2 / 0 / 0 | 22 von 22 |  |
| **uci** | ✅ PASS | UCI-01 bis UCI-16, MOD-01 bis MOD-07, EXT-40, EXT-49, EXT-53 | 7 / 0 / 0 | 107 von 107 |  |
| **xboard** | ✅ PASS | EXT-23 | 1 / 0 / 0 | 31 von 31 |  |
| **build** | ⬜ kein Test | BLD-01, BLD-02, BLD-04 | | | Der Ordner `core/build` fehlt. Die alte `.gitignore`-Regel `build/` hatte ihn vom Repository ausgeschlossen, die Regel ist korrigiert. |
| **hash** | ✅ PASS | ARG-03, EXT-52 | 2 / 0 / 0 | | EXT-12 (gespeicherter Hash) hat keinen Test |
| **concurrency** | ✅ PASS | CON-001 | 1 / 0 / 0 | | Suchen mit mehreren Threads |
| **race_conditions** | ✅ PASS | CON-002 | 1 / 0 / 0 | | Optionen und Partien während der Suche ändern |
| **input** | ✅ PASS | INP-001 | 1 / 0 / 0 | | FEN-Prüfung |
| **memory** | ✅ PASS | MEM-001, MEM-004 | 1 / 0 / 1 | | MEM-004 gibt nur Hinweise |
| **static_analysis** | ✅ PASS | STAT-001, STAT-003 | 2 / 0 / 0 | | Clang Static Analyzer und Sanitizer |
| **valgrind** | ⏭️ SKIP | VAL-001 | 0 / 0 / 1 | | auf diesem Mac nicht vorhanden |
| **tournament** | ⏭️ SKIP | NFR-05, NFR-09, NFR-10 | | | Werkzeuge funktionieren, große Läufe stehen aus |

## Messwerte

| Messung | Ergebnis | Ziel |
| :-- | :-- | :-- |
| `bench`, bester Wert | 2,29 Mio. Knoten je Sekunde | NFR-02: 1 Mio. ✅, NFR-07 (P2): 3 Mio. noch nicht erreicht |
| 4 Threads gegen 1 Thread, 10 s | 3,9-fach | NFR-08: 1,5-fach ✅ |
| WAC, 1 s je Stellung | 286 von 300 (95 %) | NFR-04: 80 % ✅ |
| Speicher bei `Hash` 16 / 64 / 256 | 86 / 150 / 342 MB | NFR-06: 80 / 128 / 320 MB ❌ |
| Coverage der funktionalen Tests (`run_full_coverage.sh`) | 83,6 % der Zeilen, 89,0 % der Funktionen | kein Ziel in der SPEC. Ganz ohne Abdeckung: `mcts.cpp` (EXT-09) und `pgngame.cpp` (EXT-63) |
| Zufällige Befehlszeilen | 10 000 ohne Absturz | ERR-07 ✅ |

## Nicht geprüft

- **Partien:** TIM-09 (1000), STR-07 (200 je Stufe), NFR-05 (1000 je Gegner), NFR-09 (1000), NFR-10. Startbefehle in [README.md](README.md).
- **Selbstspiel mit 300 Partien** zu EXT-26, EXT-29 bis EXT-31, EXT-34 bis EXT-39 und EXT-47: Dafür fehlen Vergleichsprogramme ohne das jeweilige Merkmal.
- **TIM-04 (SOLL):** Die Messung bestätigt nicht, dass SiCE in ruhigen Stellungen schneller zieht. Die SPEC nennt keinen Grenzwert.
- **Valgrind:** auf diesem Mac nicht vorhanden, der Test meldet sich als übersprungen.
- **CI:** nicht gestartet, das Kontingent von GitHub Actions ist aufgebraucht. Die geänderten Skripte sind dort noch nicht gelaufen.

## Was am 22.12.2026 geändert wurde (ME-200)

- Vor der Reparatur liefen 119 Skripte: 90 meldeten Erfolg, 29 einen Fehler. Viele der 90 bestanden in jedem Fall, weil auch der Fehlerzweig Erfolg meldete. Viele der 29 suchten SiCE im falschen Ordner.
- Fast alle Tests sind nach den Akzeptanzkriterien der SPEC neu geschrieben und benutzen dieselben Prüffunktionen aus `lib/`.
- Die Syzygy-Tests sind wieder da. Sie fehlten im Repository, weil die `.gitignore`-Regel `syzygy/` auch den Testordner traf.
- Die Startskripte finden die Tests ihres Ordners selbst, melden fehlende Dateien als Fehler und Übersprungenes als übersprungen.
- Tests in `core/cli`, deren Dateiname eine falsche SPEC-ID trug, sind umbenannt.
- Der Coverage-Lauf zeigte eine zu kurze Wartezeit im Bitbase-Test bei langsamen Builds. Der Test ist korrigiert und dreimal mit dem normalen Build bestanden.
- Erfundene Werte für 0.3.29 in `docs/PERFORMANCE_TRENDS.md` und `performance/NFR_09_ELO_ANALYSIS.md` sind verworfen (zum Beispiel `bench` 5 602 325, richtig ist 4491014).

## Vorschläge

1. **SiCE korrigieren:** EXT-43 (letzte Suche beim Partieende mitzählen) und NFR-06 (alte Hashtabelle wirklich freigeben).
2. **SPEC klären:** DRW-05 und EXT-13 verlangen feste Werte, die DynamicContempt (EXT-60) ab Tiefe 5 verändert. Bei EXT-13 kommt mit `go depth 8` `cp 19` statt `cp 30`. Für TIM-04 fehlt ein Grenzwert.
3. **Fehlende Tests schreiben:** zuerst EXT-12 (gespeicherter Hash), EXT-13, EXT-14, EXT-41, EXT-61 bis EXT-63, TIM-08 und `why` aus EXT-52, dann BLD-01, BLD-02, BLD-04, VER-03 und die übrigen Zeilen mit ⬜ in der Matrix.
4. **Partien spielen:** TIM-09 zuerst, weil derselbe Lauf auch NFR-03 belegt, dann NFR-05, NFR-09 und STR-07.
5. **Aufräumen:** über 300 alte CSV-Dateien in `results/` (nicht im Repository), doppelte Startskripte, die überholten Berichte `core/cli/SUMMARY.md` und `core/cli/TEST_RESULTS.md`, die unbenutzte `tools/test_utils.sh`.
6. **Irreführende Dateinamen ändern:** `test_tim_08_ponderhit.sh` (UCI-08), `test_ext_44_bitbases.sh` (Skill Level), `test_ext_53_personality.sh` (NormalizeEval), `test_fp_01_hash.sh` (Fingerabdruck). Die CI nennt einen Teil davon und muss mitgeändert werden.
7. **Tuning prüfen:** Nach dem Texel-Tuning stehen die Werte der Bauernketten am Rand ihres Bereichs (`P_BIGCHAIN` und `P_SMALLCHAIN` 0, `P_CS1`, `P_CS2` und `P_CSEDGE` 50).
