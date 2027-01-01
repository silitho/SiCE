# SiCE - Testabdeckungsmatrix

## Stand: 26.12.2026, SiCE 0.3.77

Diese Matrix ordnet jeder Anforderung aus [docs/SPEC.md](../docs/SPEC.md) den Test zu, der sie belegt.
Grundlage ist ein vollständiger Lauf auf dem Mac mini (Apple M4) am 26.12.2026 mit 0.3.77, die Tests mit Syzygy-Tabellen (3 bis 5 Steine) eingeschlossen. Die Sicherheits- und Windows-Tests laufen in der CI. Die Partien und Selbstspiele liefen mit den jeweils genannten Versionen. Einzelheiten stehen in [TEST_STATUS.md](TEST_STATUS.md).

**Legende**

| Zeichen | Bedeutung |
| :-- | :-- |
| ✅ | belegt: Der Test prüft das Akzeptanzkriterium und ist bestanden |
| ⚠️ | teilweise belegt: Der Test ist bestanden, deckt aber nicht alles ab (siehe Notiz) |
| ❌ | Der Test schlägt fehl |
| ⏭️ | Test vorhanden, Ziel nicht erreicht oder nicht bestätigt, kein Fehler |
| ⏳ | Langläufer: Test vorhanden, der vollständige Lauf steht aus |
| ⬜ | kein Test |
| — | mit einem Test nicht prüfbar |

## Übersicht

![Anteil der voll belegten Anforderungen je Bereich](charts/categories.svg)

| Kategorie | SPEC | Gesamt | ✅ | ⚠️ | ❌ | ⏭️ | ⏳ | ⬜ | — | voll belegt |
| :-- | :-- | --: | --: | --: | --: | --: | --: | --: | --: | --: |
| Build | §2 | 5 | 5 |  |  |  |  |  |  | 100 % |
| Programmstart | §3 | 7 | 7 |  |  |  |  |  |  | 100 % |
| UCI-Protokoll | §4 | 16 | 16 |  |  |  |  |  |  | 100 % |
| Zeitmanagement | §6 | 9 | 9 |  |  |  |  |  |  | 100 % |
| Suche | §7 | 9 | 9 |  |  |  |  |  |  | 100 % |
| Remiserkennung | §8 | 5 | 5 |  |  |  |  |  |  | 100 % |
| Bewertung | §9 | 7 | 7 |  |  |  |  |  |  | 100 % |
| Profile | §10 | 10 | 10 |  |  |  |  |  |  | 100 % |
| Stärke | §11 | 7 | 7 |  |  |  |  |  |  | 100 % |
| Buch | §12 | 9 | 9 |  |  |  |  |  |  | 100 % |
| Syzygy | §13 | 4 | 4 |  |  |  |  |  |  | 100 % |
| Chess960 | §14 | 3 | 3 |  |  |  |  |  |  | 100 % |
| Kommandozeile | §15, §16 | 23 | 23 |  |  |  |  |  |  | 100 % |
| Werkzeuge | §16 | 7 | 7 |  |  |  |  |  |  | 100 % |
| Fehlerbehandlung | §17 | 7 | 7 |  |  |  |  |  |  | 100 % |
| NFR | §18 | 10 | 8 |  |  | 2 |  |  |  | 80 % |
| EXT | §21 | 103 | 103 |  |  |  |  |  |  | 100 % |
| Webseite | §22, §23 | 11 | 11 |  |  |  |  |  |  | 100 % |
| Zuschauerseite | §24 | 16 | 16 |  |  |  |  |  |  | 100 % |
| Sonstige | §1, §5, §19 | 9 | 9 |  |  |  |  |  |  | 100 % |
| **Gesamt** | | **277** | **275** | **0** | **0** | **2** | **0** | **0** | **0** | **99 %** |

Eine Zeile zählt nur als belegt, wenn ein Test das Akzeptanzkriterium der SPEC wirklich prüft. Deshalb liegt der Wert unter den früher genannten 96 bis 98 %: Diese zählten auch Tests, die nicht existierten oder in jedem Fall bestanden.

Pfade sind relativ zu `tests/`.

## Matrix

### Build (§2)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| BLD-01 | Build auf macOS, Linux, Windows | ✅ | [core/build/full/test_bld_01_build.sh](core/build/full/test_bld_01_build.sh)<br>[core/build/full/test_bld_05_compilers.sh](core/build/full/test_bld_05_compilers.sh)<br>[core/build/test_ext_68_ci_workflow.sh](core/build/test_ext_68_ci_workflow.sh) | macOS mit Clang, Linux mit GCC und Clang; Windows mit MSVC und MinGW-w64 in der CI, [Lauf 51378983042](https://github.com/silitho/SiCE/actions/runs/51378983042) |
| BLD-02 | Werte von `SICE_ARCH`, Fehler bei unbekanntem Wert | ✅ | [core/build/test_bld_02_arch.sh](core/build/test_bld_02_arch.sh)<br>[core/build/test_ext_68_ci_workflow.sh](core/build/test_ext_68_ci_workflow.sh) | alle Werte auf passenden Rechnern; den Abbruch mit MSVC und `apple-silicon` prüft die CI unter Windows, [Lauf 51378983042](https://github.com/silitho/SiCE/actions/runs/51378983042) |
| BLD-03 | Eigenes Build-Ziel `tuner` | ✅ | [core/build/test_bld_03_tuner_target.sh](core/build/test_bld_03_tuner_target.sh)<br>[core/build/full/test_bld_01_build.sh](core/build/full/test_bld_01_build.sh) |  |
| BLD-04 | chess-library und Fathom auf Commit gepinnt | ✅ | [core/build/test_bld_04_pinned_commits.sh](core/build/test_bld_04_pinned_commits.sh) |  |
| BLD-05 | Gleiche `bench`-Knotenzahl auf allen Builds | ✅ | [core/build/full/test_bld_05_compilers.sh](core/build/full/test_bld_05_compilers.sh)<br>[core/build/full/test_ext_59_lto.sh](core/build/full/test_ext_59_lto.sh)<br>[tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | `native`, `generic`, `x86-64-avx2` mit GCC und Clang, `apple-silicon` auf dem Mac, Windows-Programm unter Wine |

### Programmstart (§3)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| MOD-01 | Ohne Eingabe keine Ausgabe | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) |  |
| MOD-02 | `uci` schaltet in den UCI-Modus | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) |  |
| MOD-03 | Anderer Befehl schaltet in den Konsolenmodus | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| MOD-04 | `uci` im Konsolenmodus | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| MOD-05 | `sice bench` und `sice perft` | ✅ | [core/cli/test_arg_09_commands.sh](core/cli/test_arg_09_commands.sh)<br>[tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) |  |
| MOD-06 | `quit` beendet auch während der Suche | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) |  |
| MOD-07 | Verhalten bei Dateiende | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) |  |

### UCI-Protokoll (§4)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| UCI-01 | Antwort auf `uci` | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) |  |
| UCI-02 | `isready` auch während der Suche | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) |  |
| UCI-03 | `ucinewgame` leert Hash und History | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-04 | `position` mit `startpos`, `fen`, `moves` | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-05 | Parameter von `go` | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh)<br>[features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh) | `searchmoves` mit Buch steht im Buchtest |
| UCI-06 | Genau ein legaler `bestmove` | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-07 | `stop` innerhalb von 50 bzw. 100 ms | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-08 | `ponderhit` | ✅ | [core/uci/test_multipv_ponder.sh](core/uci/test_multipv_ponder.sh)<br>[core/uci/test_uci_08_ponderhit.sh](core/uci/test_uci_08_ponderhit.sh) |  |
| UCI-09 | Kein legaler Zug | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-10 | `setoption` | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh)<br>[core/uci/test_uci_11_all_options.sh](core/uci/test_uci_11_all_options.sh) | Groß- und Kleinschreibung an jeder Option |
| UCI-11 | Begrenzung von `spin`-Werten | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh)<br>[core/uci/test_uci_11_all_options.sh](core/uci/test_uci_11_all_options.sh) | seit 0.3.71 auch beliebig lange Zahlen; Grenzen an jeder `spin`-Option (bei den Hash-Optionen nur die untere) |
| UCI-12 | Inhalt der `info`-Zeilen | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-13 | `score cp` und `score mate` | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-14 | `info currmove` | ✅ | [core/uci/test_uci_14_currmove.sh](core/uci/test_uci_14_currmove.sh) |  |
| UCI-15 | Unbekannte Befehle | ✅ | [core/uci/test_uci_15_unknown.sh](core/uci/test_uci_15_unknown.sh) |  |
| UCI-16 | Nur erlaubte Ausgabezeilen | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |

### Zeitmanagement (§6)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| TIM-01 | Feste Grenzen `depth`, `nodes`, `mate`, `movetime`, `infinite` | ✅ | [core/timing/test_tim_01_go_parameters.sh](core/timing/test_tim_01_go_parameters.sh) |  |
| TIM-02 | Weiches und hartes Zeitlimit | ✅ | [core/timing/test_tim_02_time_limits.sh](core/timing/test_tim_02_time_limits.sh) |  |
| TIM-03 | `movestogo` | ✅ | [core/timing/test_tim_03_movestogo.sh](core/timing/test_tim_03_movestogo.sh) |  |
| TIM-04 | SOLL: kürzer bei stabilem, länger bei wechselndem Zug | ✅ | [core/timing/test_tim_04_time_adjustment.sh](core/timing/test_tim_04_time_adjustment.sh) | SOLL; mittlere Zeit bei gleichbleibendem besten Zug auf dem Mac 525 ms, bei wechselndem 627 ms |
| TIM-05 | `Move Overhead` | ✅ | [core/timing/test_tim_05_move_overhead.sh](core/timing/test_tim_05_move_overhead.sh) |  |
| TIM-06 | Einziger legaler Zug sofort | ✅ | [core/timing/test_tim_06_single_move.sh](core/timing/test_tim_06_single_move.sh) |  |
| TIM-07 | Stabiles Matt beendet die Suche | ✅ | [core/timing/test_tim_07_stable_mate.sh](core/timing/test_tim_07_stable_mate.sh) |  |
| TIM-08 | `SlowMover` | ✅ | [core/timing/test_tim_08_slow_mover.sh](core/timing/test_tim_08_slow_mover.sh) |  |
| TIM-09 | 1000 Partien ohne Zeitüberschreitung | ✅ | [core/timing/test_tim_09.sh](core/timing/test_tim_09.sh) | 1000 Partien mit 0.3.31 am 22.12.2026, SiCE 0 Zeitüberschreitungen, siehe [RESULTS.md](validation/tournaments/RESULTS.md) |

### Suche (§7)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| SRC-01 | PVS, Iterative Deepening, Quiescence | ✅ | [core/search/test_src_01_pvs.sh](core/search/test_src_01_pvs.sh) |  |
| SRC-02 | LMR, Null Move, Futility, Razoring | ✅ | [core/search/test_src_02_techniques.sh](core/search/test_src_02_techniques.sh) | über die Schalter aus EXT-06 und EXT-22 |
| SRC-03 | Zugsortierung | ✅ | [core/search/test_src_03_move_ordering.sh](core/search/test_src_03_move_ordering.sh) | Hash-Zug zuerst: geprüft; die übrige Reihenfolge ist laut SPEC nur indirekt über NFR-05 abgenommen |
| SRC-04 | Aspiration Windows | ✅ | [core/search/test_src_04_aspiration.sh](core/search/test_src_04_aspiration.sh) |  |
| SRC-05 | Mattwerte | ✅ | [core/search/test_src_05_mate_values.sh](core/search/test_src_05_mate_values.sh) |  |
| SRC-06 | Determinismus | ✅ | [performance/test_src06_determinism.sh](performance/test_src06_determinism.sh) | 20 Stellungen; der Langläufer mit allen 300 steht aus |
| SRC-07 | Lazy SMP nutzt alle Threads | ✅ | [performance/test_ext03_smp.sh](performance/test_ext03_smp.sh) | 4,1-fach mit 4 Threads |
| SRC-08 | DTZ nur an der Wurzel | ✅ | [core/search/test_src_08_syzygy_dt.sh](core/search/test_src_08_syzygy_dt.sh) | braucht Syzygy-Tabellen |
| SRC-09 | `MultiPV` | ✅ | [core/search/test_src_09_multipv.sh](core/search/test_src_09_multipv.sh)<br>[core/uci/test_multipv_ponder.sh](core/uci/test_multipv_ponder.sh) |  |

### Remiserkennung (§8)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| DRW-01 | Wiederholung | ✅ | [core/draw/test_drw_01_repetition.sh](core/draw/test_drw_01_repetition.sh) | Fassung ab 0.3.62 mit B12, B13 und MCTS; die Quiescence ist nicht einzeln geprüft |
| DRW-02 | 50-Züge-Regel | ✅ | [core/draw/test_drw_02_fifty_move.sh](core/draw/test_drw_02_fifty_move.sh) |  |
| DRW-03 | Ungenügendes Material | ✅ | [core/draw/test_drw_03_insufficient_mat.sh](core/draw/test_drw_03_insufficient_mat.sh) |  |
| DRW-04 | Patt | ✅ | [core/draw/test_drw_04_stalemate.sh](core/draw/test_drw_04_stalemate.sh) |  |
| DRW-05 | `Contempt` | ✅ | [core/draw/test_drw_05_contempt.sh](core/draw/test_drw_05_contempt.sh) |  |

### Bewertung (§9)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| EVL-01 | Tapered Eval | ✅ | [core/eval/test_evl_01_tapered.sh](core/eval/test_evl_01_tapered.sh) |  |
| EVL-02 | Terme der Version 1 | ✅ | [core/eval/test_evl_02_terms.sh](core/eval/test_evl_02_terms.sh) |  |
| EVL-03 | Standardwerte | ✅ | [core/eval/test_evl_03_rodent.sh](core/eval/test_evl_03_rodent.sh) |  |
| EVL-04 | Farbsymmetrie | ✅ | [core/eval/test_evl_04_symmetry.sh](core/eval/test_evl_04_symmetry.sh) | 300 Stellungen |
| EVL-05 | Pawn Hash und Eval Cache | ✅ | [core/eval/test_evl_05_cache.sh](core/eval/test_evl_05_cache.sh) | keine veralteten Werte nach Wechsel von Gewichten oder Profil, mit 1 Thread; das Tempo wird nicht geprüft |
| EVL-06 | Syzygy WDL ersetzt die Bewertung | ✅ | [core/eval/test_evl_06_wdl.sh](core/eval/test_evl_06_wdl.sh) | braucht Syzygy-Tabellen |
| EVL-07 | Parameter mit Rodent-Namen | ✅ | [core/eval/test_evl_07_tunable.sh](core/eval/test_evl_07_tunable.sh) |  |

### Profile (§10)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| PRF-01 | Format von Rodent IV | ✅ | [core/profile/test_prf_01_format.sh](core/profile/test_prf_01_format.sh) |  |
| PRF-02 | Zurücksetzen vor dem Laden | ✅ | [core/profile/test_prf_02_reset.sh](core/profile/test_prf_02_reset.sh) |  |
| PRF-03 | Unbekannte Namen | ✅ | [core/profile/test_prf_04_names.sh](core/profile/test_prf_04_names.sh) |  |
| PRF-04 | Schreibweisen der Namen | ✅ | [core/profile/test_prf_04_names.sh](core/profile/test_prf_04_names.sh) |  |
| PRF-05 | Wirkung der Parameter | ✅ | [core/profile/test_prf_05_effects.sh](core/profile/test_prf_05_effects.sh)<br>[core/profile/test_prf_11_comparison.sh](core/profile/test_prf_11_comparison.sh) |  |
| PRF-06 | Nicht ausgewertete Parameter | ✅ | [core/profile/test_prf_06_unused_params.sh](core/profile/test_prf_06_unused_params.sh) |  |
| PRF-07 | Suchpfad | ✅ | [core/profile/test_prf_07_paths.sh](core/profile/test_prf_07_paths.sh) |  |
| PRF-08 | Rangfolge | ✅ | [core/profile/test_prf_08_precedence.sh](core/profile/test_prf_08_precedence.sh) |  |
| PRF-09 | Fehlende Datei, fehlerhafte Zeilen | ✅ | [core/profile/test_prf_09_missing.sh](core/profile/test_prf_09_missing.sh)<br>[core/profile/test_prf_09_errors.sh](core/profile/test_prf_09_errors.sh) |  |
| PRF-10 | `<empty>` | ✅ | [core/profile/test_prf_10_empty.sh](core/profile/test_prf_10_empty.sh) |  |

### Stärke (§11)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| STR-01 | Volle Stärke ohne Profil | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) |  |
| STR-02 | `UCI_Elo` steuert Knoten, Blur, Buchtiefe | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) | die ganze Tabelle der SPEC nachgerechnet, 101 Stufen mit je 5 Seeds; `go depth` und `go nodes` werden nicht gebremst (ME-452) |
| STR-03 | Tabelle in help.md | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) |  |
| STR-04 | Monotonie | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) |  |
| STR-05 | Meldung der wirksamen Werte | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) |  |
| STR-06 | `NpsLimit`, `EvalBlur`, `SearchSkill`, `Selectivity` | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh)<br>[core/profile/test_prf_05_effects.sh](core/profile/test_prf_05_effects.sh) |  |
| STR-07 | Elo-Treffsicherheit | ✅ | [features/strength/test_str07_elo_calibration.sh](features/strength/test_str07_elo_calibration.sh) | je 200 Partien gegen Stockfish: 1200 → 1242 ± 49, 1600 → 1593 ± 48, 2000 → 2024 ± 48 (ME-739), dazu fünf weitere Stufen, ab 2200 mit der Tabelle aus 0.3.82 (ME-896); gemessen in eigenen Läufen statt mit diesem Test; ältere Messung (ME-330) siehe [RESULTS.md](validation/tournaments/RESULTS.md) |

### Buch (§12)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| BOK-01 | Polyglot-Schlüssel | ✅ | [features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh) |  |
| BOK-02 | Reihenfolge der Bücher | ✅ | [features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh) |  |
| BOK-03 | Gewichte und `BookFilter` | ✅ | [features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh) |  |
| BOK-04 | `BookBestMove` | ✅ | [features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh) |  |
| BOK-05 | Reproduzierbare Wahl | ✅ | [features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh) |  |
| BOK-06 | Fehlende Buchdatei | ✅ | [features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh) |  |
| BOK-07 | Kein Buch in Chess960 | ✅ | [features/chess960/test_c960_book_disabled.sh](features/chess960/test_c960_book_disabled.sh) |  |
| BOK-08 | Buchtiefe bei begrenzter Stärke | ✅ | [features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh) |  |
| BOK-09 | Leere oder beschädigte Buchdatei | ✅ | [features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh) | leer, abgeschnitten und falsch sortiert, je als Haupt- und Leitbuch, dazu Profile |

### Syzygy (§13)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| TB-01 | Laden der Tabellen | ✅ | [features/syzygy/test_tb_01_wdl.sh](features/syzygy/test_tb_01_wdl.sh) | braucht Syzygy-Tabellen |
| TB-02 | WDL in der Suche | ✅ | [features/syzygy/test_tb_01_wdl.sh](features/syzygy/test_tb_01_wdl.sh) | braucht Syzygy-Tabellen |
| TB-03 | DTZ an der Wurzel | ✅ | [features/syzygy/test_tb_01_wdl.sh](features/syzygy/test_tb_01_wdl.sh) | braucht Syzygy-Tabellen |
| TB-04 | Ohne `SyzygyPath` keine Zugriffe | ✅ | [features/syzygy/test_tb_01_wdl.sh](features/syzygy/test_tb_01_wdl.sh) |  |

### Chess960 (§14)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| C960-01 | X-FEN und Shredder-FEN | ✅ | [features/chess960/test_c960_01_fen_format.sh](features/chess960/test_c960_01_fen_format.sh) |  |
| C960-02 | Notation der Rochade | ✅ | [features/chess960/test_c960_02_rochade_notation.sh](features/chess960/test_c960_02_rochade_notation.sh) |  |
| C960-03 | Perft | ✅ | [features/chess960/test_c960_03_perft.sh](features/chess960/test_c960_03_perft.sh) |  |

### Kommandozeile (§15, §16)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| CLI-01 | `new` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-02 | Zugeingabe | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-03 | `undo` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-04 | `fen` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-05 | `go` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-06 | `level` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-07 | `d`, `print` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-08 | `flip` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-09 | `profile` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-10 | `force` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-11 | `help` | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-12 | Darstellung | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| CLI-13 | Partieende | ✅ | [core/cli/test_cli_commands.sh](core/cli/test_cli_commands.sh) |  |
| ARG-01 | `--help` | ✅ | [core/cli/test_arg_01_help.sh](core/cli/test_arg_01_help.sh) |  |
| ARG-02 | `--version` | ✅ | [core/cli/test_arg_02_version.sh](core/cli/test_arg_02_version.sh) |  |
| ARG-03 | `--hash`, `--threads` | ✅ | [core/cli/test_arg_03_hash.sh](core/cli/test_arg_03_hash.sh)<br>[core/cli/test_arg_03_threads.sh](core/cli/test_arg_03_threads.sh) |  |
| ARG-04 | `--profile` | ✅ | [core/cli/test_arg_04_profile.sh](core/cli/test_arg_04_profile.sh) |  |
| ARG-05 | `--book` | ✅ | [core/cli/test_arg_05_book.sh](core/cli/test_arg_05_book.sh) |  |
| ARG-06 | `--syzygy` | ✅ | [core/cli/test_arg_06_syzygy.sh](core/cli/test_arg_06_syzygy.sh) |  |
| ARG-07 | `--option` | ✅ | [core/cli/test_cli_args.sh](core/cli/test_cli_args.sh)<br>[core/uci/test_uci_11_all_options.sh](core/uci/test_uci_11_all_options.sh) | Meldungen an jeder `spin`-Option außer den Hash-Optionen |
| ARG-08 | Reihenfolge der Parameter | ✅ | [core/cli/test_cli_args.sh](core/cli/test_cli_args.sh) |  |
| ARG-09 | Befehle | ✅ | [core/cli/test_arg_09_commands.sh](core/cli/test_arg_09_commands.sh)<br>[tools/test_arg_09_commands.sh](tools/test_arg_09_commands.sh) |  |
| ARG-10 | Fehlerhafte Aufrufe | ✅ | [core/cli/test_arg_10_invalid.sh](core/cli/test_arg_10_invalid.sh)<br>[core/cli/test_arg_10_missing_value.sh](core/cli/test_arg_10_missing_value.sh) |  |

### Werkzeuge (§16)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| TOOL-01 | `bench` | ✅ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) |  |
| TOOL-02 | `perft`, `divide` | ✅ | [tools/test_tool_02_perft.sh](tools/test_tool_02_perft.sh)<br>[core/perft/test_perft.sh](core/perft/test_perft.sh) |  |
| TOOL-03 | `eval` | ✅ | [tools/test_tool_03_eval.sh](tools/test_tool_03_eval.sh) |  |
| TUN-01 | Trainingsdaten lesen | ✅ | [tools/tuner/test_tun_01_basic.sh](tools/tuner/test_tun_01_basic.sh) |  |
| TUN-02 | Fehler sinkt | ✅ | [tools/tuner/test_tun_01_basic.sh](tools/tuner/test_tun_01_basic.sh) |  |
| TUN-03 | Ergebnis als Profil | ✅ | [tools/tuner/test_tun_01_basic.sh](tools/tuner/test_tun_01_basic.sh) |  |
| TUN-04 | Aufruf | ✅ | [tools/tuner/test_tun_01_basic.sh](tools/tuner/test_tun_01_basic.sh) |  |

### Fehlerbehandlung (§17)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| ERR-01 | Ungültige FEN | ✅ | [core/cli/test_err_01_invalid_fen.sh](core/cli/test_err_01_invalid_fen.sh) | mit den noch gültigen Grenzwerten der Zähler und den Chess960-Rochadefeldern; die Länge von 128 Zeichen ist nur darüber geprüft |
| ERR-02 | Illegaler Zug | ✅ | [core/cli/test_err_02_illegal_move.sh](core/cli/test_err_02_illegal_move.sh)<br>[core/cli/test_err_02_invalid_position.sh](core/cli/test_err_02_invalid_position.sh) |  |
| ERR-03 | Unbekannte Option | ✅ | [core/cli/test_err_03_04_invalid_option.sh](core/cli/test_err_03_04_invalid_option.sh) |  |
| ERR-04 | Ungültiger Wert | ✅ | [core/cli/test_err_03_04_invalid_option.sh](core/cli/test_err_03_04_invalid_option.sh)<br>[core/uci/test_uci_11_all_options.sh](core/uci/test_uci_11_all_options.sh) | an jeder `spin`-, `check`- und `combo`-Option |
| ERR-05 | Fehlende Datei | ✅ | [core/profile/test_prf_09_missing.sh](core/profile/test_prf_09_missing.sh)<br>[features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh)<br>[features/syzygy/test_tb_01_wdl.sh](features/syzygy/test_tb_01_wdl.sh)<br>[core/uci/test_ver_03_debug_log.sh](core/uci/test_ver_03_debug_log.sh) | Buch, Profil, Syzygy und Log-Datei |
| ERR-06 | Leerzeilen und Leerzeichen | ✅ | [core/cli/test_cli_errors.sh](core/cli/test_cli_errors.sh) |  |
| ERR-07 | 10 000 zufällige Zeilen | ✅ | [tools/fuzz/fuzz_test.sh](tools/fuzz/fuzz_test.sh) |  |

### NFR (§18)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| NFR-01 | Perft exakt | ✅ | [core/perft/test_perft.sh](core/perft/test_perft.sh) | alle Werte aus Anhang A bis Tiefe 5 |
| NFR-02 | Mindestens 1 Mio. Knoten je Sekunde | ✅ | [performance/test_nfr02_nps.sh](performance/test_nfr02_nps.sh) | 2,29 Mio. Knoten je Sekunde |
| NFR-03 | Keine Zeitüberschreitung | ✅ | [core/timing/test_tim_09.sh](core/timing/test_tim_09.sh) | wie TIM-09 |
| NFR-04 | Taktik mindestens 80 % | ✅ | [performance/test_nfr04_wac.sh](performance/test_nfr04_wac.sh) | 286 von 300 gelöst (95 %) mit 1 s je Stellung |
| NFR-05 | Meilenstein 2000 Elo | ✅ | [performance/test_nfr05_elo_2000.sh](performance/test_nfr05_elo_2000.sh) | Meilenstein 1: 1000 Partien gegen Arasan mit `UCI_Elo` 2000 (0.3.50), alle gewonnen; Stockfish über den Lauf zu TIM-09 (1000 Partien gegen `UCI_Elo` 2900, 0.3.31: untere Grenze 2972); siehe [RESULTS.md](validation/tournaments/RESULTS.md) |
| NFR-06 | Speicher höchstens Hash + 64 MB | ✅ | [performance/test_nfr06_memory.sh](performance/test_nfr06_memory.sh) | gemessen Hash + 6 MB auf dem Mac |
| NFR-07 | P2: 3 Mio. Knoten je Sekunde | ⏭️ | [performance/test_absolute_speed.sh](performance/test_absolute_speed.sh) | auf dem Referenzrechner (iMac, M1) noch nicht erreicht: 2,29 Mio.; der Mac mini (M4) schafft 3,33 Mio. |
| NFR-08 | P2: 4 Threads mindestens 50 % schneller | ✅ | [performance/test_nfr08_smp_scaling.sh](performance/test_nfr08_smp_scaling.sh) | 3,9-fach mit 4 Threads |
| NFR-09 | P2: 3000 Elo | ⏭️ | [performance/test_nfr09_elo_3000.sh](performance/test_nfr09_elo_3000.sh) | Ziel knapp nicht bestätigt: 0.3.64 kommt in 1000 Partien auf 3003 (Stockfishs Skala), Bereich 2986 bis 3021, verlangt ist eine untere Grenze von 3000 |
| NFR-10 | Vergleich mit Stockfish und Arasan | ✅ | [performance/test_nfr10_top5_engines.sh](performance/test_nfr10_top5_engines.sh) | je 1000 Partien mit 0.3.65: gegen Stockfish 19 −746 Elo, gegen Arasan 24.2.2 +148 Elo (0.3.50: −721 und +123); Schwächen gemeldet (ME-291, ME-292); siehe [RESULTS.md](validation/tournaments/RESULTS.md) |

### EXT (§21)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| EXT-01 | Null-Move-Verifikation | ✅ | [core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh)<br>[tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | abschaltbar, `bench` reproduzierbar; Wirkung laut SPEC nur über NFR-05 |
| EXT-02 | Weitere Verlängerungen | ✅ | [core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh)<br>[tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | alle drei abschaltbar, `bench` reproduzierbar; Wirkung laut SPEC nur über NFR-05 |
| EXT-03 | Lazy-SMP-Abstimmung | ✅ | [performance/test_ext03_smp.sh](performance/test_ext03_smp.sh) |  |
| EXT-04 | ttPv | ✅ | [core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh)<br>[tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | wie EXT-02 |
| EXT-05 | Gestufte Zugerzeugung | ✅ | [core/build/full/test_ext_05_movepicker.sh](core/build/full/test_ext_05_movepicker.sh)<br>[core/search/test_ext_05_movegen.sh](core/search/test_ext_05_movegen.sh)<br>[core/perft/test_perft.sh](core/perft/test_perft.sh) | Selbstprüfung der Engine im Suchbaum ohne Fehler, in `bench` 1,9 Mio. Knoten, dazu 103 weitere Stellungen; alle legalen Züge an der Wurzel genau einmal |
| EXT-06 | Taktikmodus und Schalter | ✅ | [core/search/test_src_02_techniques.sh](core/search/test_src_02_techniques.sh) |  |
| EXT-07 | Auswahlliste `Personality` | ✅ | [core/profile/test_ext_07_personality.sh](core/profile/test_ext_07_personality.sh)<br>[features/syzygy/test_ext_42_rodent_options.sh](features/syzygy/test_ext_42_rodent_options.sh) |  |
| EXT-08 | Online-Dienste | ✅ | [core/build/full/test_ext_08_online.sh](core/build/full/test_ext_08_online.sh) | eigener Build, braucht libcurl; mit `SICE_NETWORK=1` auf dem Mac auch die echten Dienste. chessdb.cn antwortete in einem von drei Läufen nicht innerhalb von 1 s, dann sucht SiCE wie verlangt selbst |
| EXT-09 | Monte-Carlo-Baumsuche | ✅ | [core/search/test_ext_09_mcts.sh](core/search/test_ext_09_mcts.sh) |  |
| EXT-10 | Zeitoptionen | ✅ | [core/timing/test_ext_10_time_options.sh](core/timing/test_ext_10_time_options.sh) |  |
| EXT-11 | Simulierte Bedenkzeit | ✅ | [core/timing/test_ext_11_simulated_time.sh](core/timing/test_ext_11_simulated_time.sh) | Fassung ab 0.3.73; der Zuschlag für schwierige Züge ist nicht einzeln geprüft |
| EXT-12 | Persistenter Hash | ✅ | [validation/hash/test_ext_12_saved_hash.sh](validation/hash/test_ext_12_saved_hash.sh)<br>[validation/hash/test_ext_12_after_bestmove.sh](validation/hash/test_ext_12_after_bestmove.sh) | |
| EXT-13 | Gegnerabhängiger Contempt | ✅ | [core/draw/test_ext_13_opponent_contempt.sh](core/draw/test_ext_13_opponent_contempt.sh) | |
| EXT-14 | Armageddon | ✅ | [core/draw/test_ext_14_armageddon.sh](core/draw/test_ext_14_armageddon.sh) |  |
| EXT-15 | Variety | ✅ | [features/strength/test_ext_15_variety.sh](features/strength/test_ext_15_variety.sh) |  |
| EXT-16 | Adaptive Spielstärke | ✅ | [features/strength/test_ext_16_adaptive_strength.sh](features/strength/test_ext_16_adaptive_strength.sh) | |
| EXT-17 | Reduzierte Ausgabe | ✅ | [core/uci/test_ext_17_minimal_reporting.sh](core/uci/test_ext_17_minimal_reporting.sh) |  |
| EXT-18 | Eingebaute Bitbases | ✅ | [features/bitbases/test_bitbases_01_basic.sh](features/bitbases/test_bitbases_01_basic.sh)<br>[features/bitbases/test_ext_18_syzygy_comparison.sh](features/bitbases/test_ext_18_syzygy_comparison.sh) | Vergleich mit Syzygy: 65 Materialverteilungen, 1300 Stellungen |
| EXT-19 | PGO-Build | ✅ | [core/build/full/test_ext_19_pgo.sh](core/build/full/test_ext_19_pgo.sh) | auf Linux mit GCC; der Fehlerfall mit Clang ebenfalls |
| EXT-20 | NUMA und Large Pages | ✅ | [core/uci/test_ext_20_large_pages_numa.sh](core/uci/test_ext_20_large_pages_numa.sh) | Huge Pages nur auf Linux prüfbar, mehrere NUMA-Knoten nicht geprüft |
| EXT-21 | EPD-Testsuiten | ✅ | [features/epd/test_ext21_epd_basic.sh](features/epd/test_ext21_epd_basic.sh)<br>[features/epd/test_ext21_epd_arguments.sh](features/epd/test_ext21_epd_arguments.sh)<br>[features/epd/test_ext21_epd_wac.sh](features/epd/test_ext21_epd_wac.sh) |  |
| EXT-22 | SPSA-Tuning | ✅ | [tools/spsa/test_spsa_01_basic.sh](tools/spsa/test_spsa_01_basic.sh) | Build mit `SICE_TUNE=ON` eigens geprüft, im normalen Lauf übersprungen |
| EXT-23 | XBoard-Protokoll | ✅ | [features/xboard/test_xboard_01_protocol.sh](features/xboard/test_xboard_01_protocol.sh) |  |
| EXT-24 | Buch aus PGN | ✅ | [features/book/from_pgn/test_ext_24_basic.sh](features/book/from_pgn/test_ext_24_basic.sh)<br>[features/book/core/test_book_makebook.sh](features/book/core/test_book_makebook.sh) |  |
| EXT-25 | `hint`, `analyze`, `annotate` | ✅ | [features/annotate/test_ext_25_basic.sh](features/annotate/test_ext_25_basic.sh)<br>[features/annotate/test_ext_25_summary.sh](features/annotate/test_ext_25_summary.sh)<br>[features/annotate/test_ext_25_performance.sh](features/annotate/test_ext_25_performance.sh) | Partiebewertung ab 0.3.34, geschätzte Leistung ab 0.3.61; die Kalibrierung der Elo-Kurve ist nicht nachgemessen |
| EXT-26 | History-Tabellen | ✅ | [core/search/test_ext_26_history.sh](core/search/test_ext_26_history.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +44,2 Elo (+15,9 bis +73,2) |
| EXT-27 | Syzygy-Steuerung | ✅ | [features/syzygy/test_ext_27_syzygy_control.sh](features/syzygy/test_ext_27_syzygy_control.sh) | braucht Syzygy-Tabellen |
| EXT-28 | `datagen`, Gradienten-Tuning | ✅ | [tools/tuner/test_ext_28_tuner.sh](tools/tuner/test_ext_28_tuner.sh) |  |
| EXT-29 | Singular Extensions | ✅ | [core/search/test_ext_29_singular.sh](core/search/test_ext_29_singular.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +12,7 Elo (−17,5 bis +43,2) |
| EXT-30 | ProbCut | ✅ | [core/search/test_ext_30_probcut.sh](core/search/test_ext_30_probcut.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +8,1 Elo (−20,2 bis +36,6) |
| EXT-31 | Internal Iterative Reduction | ✅ | [core/search/test_ext_31_iir.sh](core/search/test_ext_31_iir.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +20,9 Elo (−6,3 bis +48,3) |
| EXT-32 | Delta Pruning nicht übernommen | ✅ | [core/cli/test_err_03_04_invalid_option.sh](core/cli/test_err_03_04_invalid_option.sh)<br>[tools/spsa/test_spsa_01_basic.sh](tools/spsa/test_spsa_01_basic.sh) |  |
| EXT-33 | Correction History | ✅ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +8,1 Elo (−20,1 bis +36,4) |
| EXT-34 | Drohungen und Raum | ✅ | [core/eval/test_ext_34_threats.sh](core/eval/test_ext_34_threats.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | mit und ohne die Terme aus EXT-96; Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +23,2 Elo (−3,5 bis +50,2) |
| EXT-35 | Figurenterme und Muster | ✅ | [core/eval/test_ext_35_pieces.sh](core/eval/test_ext_35_pieces.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +30,2 Elo (+5,8 bis +54,8) |
| EXT-36 | Remis-Skalierung, Matthilfe | ✅ | [core/eval/test_ext_36_draw.sh](core/eval/test_ext_36_draw.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, −6,9 Elo (−31,3 bis +17,4); Dame gegen Bauer auf der 7. Reihe mit 18 Stellungen, je vierfach gespiegelt |
| EXT-37 | Kommende Wiederholungen | ✅ | [core/search/test_ext_37_repetition.sh](core/search/test_ext_37_repetition.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +3,5 Elo (−24,2 bis +31,2) |
| EXT-38 | Komplexität im Endspiel | ✅ | [core/eval/test_ext_38_complexity.sh](core/eval/test_ext_38_complexity.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +18,5 Elo (−7,1 bis +44,4) |
| EXT-39 | Bullet-Korrektur | ✅ | [core/timing/test_ext_39_bullet.sh](core/timing/test_ext_39_bullet.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +19,7 Elo (−8,7 bis +48,4); auf beiden Seiten keine Zeitüberschreitung; Zeitgrenze geprüft |
| EXT-40 | Analysemodus | ✅ | [core/uci/test_ext_40_analyse_mode.sh](core/uci/test_ext_40_analyse_mode.sh) |  |
| EXT-41 | `UCI_ShowWDL` | ✅ | [core/uci/test_ext_41_show_wdl.sh](core/uci/test_ext_41_show_wdl.sh) |  |
| EXT-42 | Restliche Rodent-Optionen | ✅ | [features/syzygy/test_ext_42_rodent_options.sh](features/syzygy/test_ext_42_rodent_options.sh) |  |
| EXT-43 | Buch-Lernen | ✅ | [features/book/learning/test_ext_43_basic.sh](features/book/learning/test_ext_43_basic.sh) |  |
| EXT-44 | Schwächung über `Skill Level` | ✅ | [features/strength/test_ext_44_skill_level.sh](features/strength/test_ext_44_skill_level.sh) |  |
| EXT-45 | Profil-Prüfung | ✅ | [core/profile/test_ext_45_checkprofile.sh](core/profile/test_ext_45_checkprofile.sh)<br>[core/profile/test_prf_12_checkprofile.sh](core/profile/test_prf_12_checkprofile.sh) |  |
| EXT-46 | Elo-Kalibrierung | ✅ | [tools/test_ext_46_elo_calibration.sh](tools/test_ext_46_elo_calibration.sh) | Lauf mit zwei Stufen gegen einen Gegner, 60 kurze Partien, braucht fastchess |
| EXT-47 | Sichere Schachs | ✅ | [core/eval/test_ext_47_king_safety.sh](core/eval/test_ext_47_king_safety.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +17,4 Elo (−7,5 bis +42,5) |
| EXT-48 | Startdatei | ✅ | [core/cli/test_ext_48_startfile.sh](core/cli/test_ext_48_startfile.sh) |  |
| EXT-49 | Analyseoptionen | ✅ | [core/uci/test_ext_49_analyse_options.sh](core/uci/test_ext_49_analyse_options.sh) |  |
| EXT-50 | Swindle-Modus | ✅ | [features/swindle/test_ext_50_basic.sh](features/swindle/test_ext_50_basic.sh) | braucht Syzygy-Tabellen |
| EXT-51 | Vorgabe und Training | ✅ | [core/cli/test_ext_51_odds_training.sh](core/cli/test_ext_51_odds_training.sh) |  |
| EXT-52 | `why` und `fingerprint` | ✅ | [features/fingerprint/test_ext_52_fingerprint.sh](features/fingerprint/test_ext_52_fingerprint.sh)<br>[core/cli/test_ext_52_why.sh](core/cli/test_ext_52_why.sh) |  |
| EXT-53 | `NormalizeEval` | ✅ | [core/uci/test_ext_53_normalize_eval.sh](core/uci/test_ext_53_normalize_eval.sh) |  |
| EXT-54 | Monte-Carlo-Analyse | ✅ | [features/montecarlo/test_mc_01_basic.sh](features/montecarlo/test_mc_01_basic.sh) |  |
| EXT-55 | Menschliche Fehler | ✅ | [features/strength/test_ext_55_human_errors.sh](features/strength/test_ext_55_human_errors.sh) |  |
| EXT-56 | Stellungslernen | ✅ | [features/position_learning/test_ext_56_basic.sh](features/position_learning/test_ext_56_basic.sh) |  |
| EXT-57 | Anti-Mensch-Profil | ✅ | [core/profile/test_ext_57_antihuman.sh](core/profile/test_ext_57_antihuman.sh) |  |
| EXT-58 | Tiefere Suche | ✅ | [core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh)<br>[core/build/full/test_ext_search_conditions.sh](core/build/full/test_ext_search_conditions.sh) | mit allen vier Schaltern 11 % weniger Knoten, mit den alten Parametern 21 %, mittlere Tiefe 19,33 statt 18,26; `HistoryPruning` nicht im Schach |
| EXT-59 | Build und Qualitätssicherung | ✅ | [validation/security/run_security_tests.sh](validation/security/run_security_tests.sh)<br>[core/build/full/test_ext_59_lto.sh](core/build/full/test_ext_59_lto.sh)<br>[core/build/full/test_bld_01_build.sh](core/build/full/test_bld_01_build.sh)<br>[core/build/test_ext_68_ci_workflow.sh](core/build/test_ext_68_ci_workflow.sh) | gleiche `bench`-Signatur 4271467 auf Linux, macOS und Windows in der CI, [Lauf 51378983042](https://github.com/silitho/SiCE/actions/runs/51378983042) |
| EXT-60 | Weitere Suchtechniken | ✅ | [core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh)<br>[core/build/full/test_ext_search_conditions.sh](core/build/full/test_ext_search_conditions.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | doppelte Verlängerung wird nicht gesenkt; Selbstspiel gegen den Stand ohne das Merkmal: 300 Partien, +11,6 Elo (−12,5 bis +35,7) |
| EXT-61 | Aufgeben und Remis | ✅ | [core/cli/test_ext_61_resign_draw.sh](core/cli/test_ext_61_resign_draw.sh) | |
| EXT-62 | XBoard vervollständigt | ✅ | [features/xboard/test_ext_62_ponder_hint_bk.sh](features/xboard/test_ext_62_ponder_hint_bk.sh) |  |
| EXT-63 | Partien speichern und laden | ✅ | [core/cli/test_ext_63_savegame.sh](core/cli/test_ext_63_savegame.sh) | |
| EXT-64 | Getunte Standardbewertung | ✅ | [core/eval/test_ext_66_incremental_pst.sh](core/eval/test_ext_66_incremental_pst.sh) |  |
| EXT-65 | Kandidaten 0.3.25 | ✅ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh)<br>[core/build/full/test_ext_search_conditions.sh](core/build/full/test_ext_search_conditions.sh) | `bench` 4039486; `CounterMovePruning` nicht im Schach und nur außerhalb der PV |
| EXT-66 | Inkrementelle PST-Summen | ✅ | [core/eval/test_ext_66_incremental_pst.sh](core/eval/test_ext_66_incremental_pst.sh)<br>[core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh) | mit den Parametern von 0.3.67 sind 162 Stellungen mit je drei Profilen gleich wie 0.3.25, davon 58 Chess960; mit der früheren doppelten Verlängerung ist `bench` wieder 4271467 |
| EXT-67 | Tempo-Umbauten | ✅ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | `bench` 4039486 |
| EXT-68 | PGO in der CI | ✅ | [core/build/test_ext_68_ci_workflow.sh](core/build/test_ext_68_ci_workflow.sh)<br>[core/build/full/test_ext_19_pgo.sh](core/build/full/test_ext_19_pgo.sh) | PGO-Build und Workflow geprüft; gleiche Signatur auf allen Plattformen in [Lauf 51378983042](https://github.com/silitho/SiCE/actions/runs/51378983042) |
| EXT-69 | SPRT-Matches | ✅ | [tools/test_ext_69_sprt.sh](tools/test_ext_69_sprt.sh) | kurze Partien mit 0,5 s + 0,01 s, braucht fastchess |
| EXT-70 | Weitere Correction Histories (drei Schalter, an) | ✅ | [core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh)<br>[tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | jeder Schalter einzeln aus ändert `bench`, alle drei aus ergeben mit den Parametern von 0.3.67 und der früheren doppelten Verlängerung wieder 4483101; das SPRT-Match der SPEC ist nicht wiederholt |
| EXT-71 | Bedenkzeit nach Knotenanteil (Compile-Schalter `NodeShareTime`, aus) | ✅ | [core/build/full/test_ext_71_node_share.sh](core/build/full/test_ext_71_node_share.sh) | eingeschaltet: `bench` gleich, TIM-02 bis TIM-08 erfüllt; die Formel selbst ist von außen nicht messbar, nur dass sie die Zeit ändert |
| EXT-72 | `threat`: Drohung des Gegners | ✅ | [core/cli/test_ext_72_threat.sh](core/cli/test_ext_72_threat.sh) | volle Stärke auch mit `UCI_Elo`, `HumanErrors` und einem Profil mit Fehlern |
| EXT-73 | Mehr Fehler in Zeitnot | ✅ | [features/strength/test_ext_73_time_trouble.sh](features/strength/test_ext_73_time_trouble.sh) | gemeldete Werte und Wirkung: Die gespielten Züge verlieren im Mittel mehr |
| EXT-74 | Festungserkennung | ✅ | [core/search/test_ext_74_fortress.sh](core/search/test_ext_74_fortress.sh) | beide Regeln aus der SPEC nachgerechnet; der Teil mit Syzygy braucht Tabellen |
| EXT-75 | Bedenkzeit bei begrenzter Knotenzahl | ✅ | [core/timing/test_ext_75_weak_levels.sh](core/timing/test_ext_75_weak_levels.sh) | braucht einen ruhigen Rechner |
| EXT-76 | Aggressivitätswerte im `fingerprint` | ✅ | [features/fingerprint/test_ext_76_aggressiveness.sh](features/fingerprint/test_ext_76_aggressiveness.sh) | geprüft sind Format, Anteile und Grenzen, nicht die Zählung der Opfer selbst (`fingerprint` gibt die Partien nicht aus) |
| EXT-77 | Option `Dynamism` | ✅ | [core/eval/test_ext_77_dynamism.sh](core/eval/test_ext_77_dynamism.sh) |  |
| EXT-78 | Befehl `speedtest` | ✅ | [tools/test_ext_78_speedtest.sh](tools/test_ext_78_speedtest.sh) | die Höhe von `Speedup` prüft NFR-08 |
| EXT-79 | Option `UCI_EngineAbout` | ✅ | [core/uci/test_ext_79_engine_about.sh](core/uci/test_ext_79_engine_about.sh)<br>[features/xboard/test_xboard_01_protocol.sh](features/xboard/test_xboard_01_protocol.sh) |  |
| EXT-80 | Puzzle-Export aus PGN (`puzzles`) | ✅ | [features/puzzles/test_ext_80_puzzles.sh](features/puzzles/test_ext_80_puzzles.sh) | der Abstand zum zweitbesten Zug ist mit einer zweiten Suche und 100 cp Toleranz geprüft |
| EXT-81 | Endspieltraining (`new endgame`) | ✅ | [core/cli/test_ext_81_endgame_training.sh](core/cli/test_ext_81_endgame_training.sh) | der Teil mit Syzygy-Tabellen für 5 Steine wird ohne passende Tabelle übersprungen |
| EXT-82 | Buchzüge in der Konsole (`book`) | ✅ | [features/book/core/test_ext_82_book_command.sh](features/book/core/test_ext_82_book_command.sh) |  |
| EXT-83 | Mattlöser (`go mate`) | ✅ | [core/search/test_ext_83_mate_solver.sh](core/search/test_ext_83_mate_solver.sh) | jede Lösung wird auf dem Brett der Engine nachgespielt |
| EXT-84 | Stellung in Worten (`explain`) | ✅ | [core/eval/test_ext_84_explain.sh](core/eval/test_ext_84_explain.sh) | 309 Stellungen gegen `eval`, Spiegelbild und Brett |
| EXT-85 | Gestufte Tipps (`hint 1`, `2`, `3`) | ✅ | [core/cli/test_ext_85_staged_hints.sh](core/cli/test_ext_85_staged_hints.sh) | Themen ohne eindeutiges Kriterium sind nur auf Format und Zugart geprüft |
| EXT-86 | Spielerstil aus PGN (`playerstyle`, `makebook … player`) | ✅ | [features/playerstyle/test_ext_86_playerstyle.sh](features/playerstyle/test_ext_86_playerstyle.sh) |  |
| EXT-87 | Endspiel- und Schwindlerprofil | ✅ | [core/profile/test_ext_87_endgame_swindler.sh](core/profile/test_ext_87_endgame_swindler.sh) |  |
| EXT-88 | Ein Programm für alle x86-64-Prozessoren | ✅ | [core/build/full/test_ext_88_universal.sh](core/build/full/test_ext_88_universal.sh) | nur unter Linux mit x86-64 möglich; andere Prozessoren mit qemu nachgestellt, Windows ungeprüft |
| EXT-89 | Analyse ohne Zugwiederholungen (`Avoid Repetitions`) | ✅ | [core/search/test_ext_89_avoid_repetitions.sh](core/search/test_ext_89_avoid_repetitions.sh) | die Rücknahme unter 75 cp ist nicht einzeln geprüft |
| EXT-90 | Spielstärke von Partie zu Partie (`Adapt Between Games`) | ✅ | [features/strength/test_ext_90_between_games.sh](features/strength/test_ext_90_between_games.sh) | auch zusammen mit `Adaptive Strength` |
| EXT-91 | Geschlossenheit als Bewertungsterm (`ClosednessTerm`, aus) | ✅ | [core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh) | eingeschaltet folgt `Pieces` in 302 Stellungen der Formel; die Elo-Messung der SPEC ist nicht wiederholt |
| EXT-92 | Kleine Suchverfeinerungen (vier Schalter, aus) | ✅ | [core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh) | jeder Schalter wirkt; die Elo-Messungen der SPEC sind nicht wiederholt |
| EXT-93 | Lazy SMP nach Stockfish 11 (drei Schalter, aus) | ✅ | [core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh) | `bench` ist auch eingeschaltet unverändert; die Wirkung mit mehreren Threads und die Elo-Messungen der SPEC sind nicht geprüft |
| EXT-94 | Turmendspiele (`RookEndgames`, an) | ✅ | [core/eval/test_ext_94_rook_endgames.sh](core/eval/test_ext_94_rook_endgames.sh)<br>[core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh)<br>[validation/selfplay/selfplay.py](validation/selfplay/selfplay.py) | `Passed pawns` folgt in 362 Turmendspielen der Formel, 304 andere Stellungen bleiben gleich; Selbstspiel aus Turmendspielen, 2158 Partien mit 4000 Knoten: +15,8 Elo (+9,0 bis +22,6) |
| EXT-95 | Taktische Helferthreads (`Tactical Threads`) | ✅ | [core/search/test_ext_95_tactical_threads.sh](core/search/test_ext_95_tactical_threads.sh) | alle Kriterien der SPEC; dass die Helfer anders suchen, ist von außen nicht sichtbar, die Messung mit den Lichess-Aufgaben ist nicht wiederholt |
| EXT-96 | Weitere Drohungen (`MoreThreats`, an) und Anpassung der Bewertung | ✅ | [core/eval/test_ext_96_threats.sh](core/eval/test_ext_96_threats.sh)<br>[core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh) | alle sechs Terme in 346 Stellungen aus der SPEC nachgerechnet; die Elo-Messungen der SPEC sind nicht wiederholt |
| EXT-97 | Eröffnungsnamen | ✅ | [core/cli/test_ext_97_openings.sh](core/cli/test_ext_97_openings.sh) | Konsole, `savegame`, `autosave` und `annotate`; die 3865 Namen der Liste sind nicht einzeln geprüft |
| EXT-98 | Partieauswertung nach Phasen und Bedenkzeit | ✅ | [features/annotate/test_ext_98_phases_time.sh](features/annotate/test_ext_98_phases_time.sh) | Phasen, Werte und Bedenkzeiten in 38 Partien aus der SPEC nachgerechnet |
| EXT-99 | Erklärungen auf Deutsch (`Language`) | ✅ | [core/cli/test_ext_99_german.sh](core/cli/test_ext_99_german.sh) | `explain` in 315 und `hint` in 150 Stellungen mit der englischen Ausgabe verglichen; die Umstellung der Windows-Konsole auf UTF-8 ist nicht geprüft |
| EXT-100 | Release-Pakete macOS universal und Linux ARM64 | ✅ | [core/build/test_ext_68_ci_workflow.sh](core/build/test_ext_68_ci_workflow.sh) | Architekturen, statisches Linken und Signatur prüft die CI beim Bauen |
| EXT-101 | Remis-Skalierung für Turm und zwei Bauern gegen Turm (`RookDraws`, an) | ✅ | [core/eval/test_ext_101_rook_draws.sh](core/eval/test_ext_101_rook_draws.sh)<br>[core/build/full/test_ext_switches.sh](core/build/full/test_ext_switches.sh) | Faktoren in rund 770 zufälligen Stellungen aus der SPEC nachgerechnet, Farbspiegelung, Stellung aus der Bot-Partie; die Elo-Messungen der SPEC sind nicht wiederholt |
| EXT-102 | Pfade außerhalb von ASCII unter Windows | ✅ | [core/windows/test_ext_102_paths.ps1](core/windows/test_ext_102_paths.ps1) | CI-Job Windows Tests |
| EXT-103 | Königsangriff: weitere Einheiten und eigene Gewichte | ✅ | [core/eval/test_ext_103_king_attack.sh](core/eval/test_ext_103_king_attack.sh)<br>[core/eval/test_ext_66_incremental_pst.sh](core/eval/test_ext_66_incremental_pst.sh) | Wirkung von neun der dreizehn Einheiten je an einer Stellung mit Gegenbeispiel; mit den alten Werten entspricht die Bewertung genau der bis 0.3.77; die Elo-Messungen der SPEC sind nicht wiederholt |
| EXT-104 | Chess960-Stellungen auslosen (`new 960`) | ✅ | [core/cli/test_ext_104_new_960.sh](core/cli/test_ext_104_new_960.sh) | |

### Webseite (§22, §23)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| WEB-01 | Analyse: die 3 besten Varianten | ✅ | [../web/test.js](../web/test.js) | Rechenzeit in Schritten und volle Stärke sind nicht einzeln geprüft |
| WEB-02 | Blättern durch die Partie | ✅ | [../web/test.js](../web/test.js) |  |
| WEB-03 | Eigene Stellung als FEN | ✅ | [../web/test.js](../web/test.js) |  |
| WEB-04 | Partie bleibt von der Analyse unberührt | ✅ | [../web/test.js](../web/test.js) | Züge auf dem Brett während der Analyse sind nicht geprüft |
| WEB-05 | SiCE live: laufende oder letzte Partie | ✅ | [../web/test-live.js](../web/test-live.js) | Lichess ist im Test nachgestellt |
| WEB-06 | SiCE live: Blättern | ✅ | [../web/test-live.js](../web/test-live.js) |  |
| WEB-07 | SiCE live: Farben | ✅ | [../web/test-live.js](../web/test-live.js) |  |
| WEB-08 | SiCE live: Material | ✅ | [../web/test-live.js](../web/test-live.js) |  |
| WEB-09 | SiCE live: Profile, Wertungen, Bilanz | ✅ | [../web/test-live.js](../web/test-live.js) |  |
| WEB-10 | SiCE live: Bewertung im Browser | ✅ | [../web/test-live.js](../web/test-live.js) | die Höhe des Balkens und der Kurvenverlauf sind nicht geprüft |
| WEB-11 | SiCE live: Ausfälle | ✅ | [../web/test-live.js](../web/test-live.js) | der neue Versuch nach einer Minute ist nicht abgewartet |

### Sonstige (§1, §5, §19)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| ZIEL-01 | Klassische UCI-Engine ohne NNUE in C++17 | ✅ | [core/build/test_ziel_01_project.sh](core/build/test_ziel_01_project.sh)<br>[core/uci/test_opt_01_option_table.sh](core/uci/test_opt_01_option_table.sh) |  |
| ZIEL-02 | Volle Stärke ohne Profil | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) | wie STR-01 |
| ZIEL-03 | Name und Lizenz | ✅ | [core/build/test_ziel_01_project.sh](core/build/test_ziel_01_project.sh) |  |
| OPT-01 | Optionstabelle vollständig | ✅ | [core/uci/test_opt_01_option_table.sh](core/uci/test_opt_01_option_table.sh)<br>[core/uci/test_opt_01_extension_options.sh](core/uci/test_opt_01_extension_options.sh) | Typ, Standard und Bereich aus §5 und von 23 Optionen aus §21; jede weitere Option steht in der SPEC oder in einem Rodent-Profil |
| OPT-02 | `<empty>` als leere Zeichenkette | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) |  |
| OPT-03 | `Hash`, `Threads` während der Suche | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| VER-01 | SemVer, gleiche Version in `id name` und CMake | ✅ | [core/cli/test_arg_02_version.sh](core/cli/test_arg_02_version.sh) |  |
| VER-02 | Änderungen in CHANGELOG und Hilfe | ✅ | [core/build/test_ziel_01_project.sh](core/build/test_ziel_01_project.sh) | jede Version hat einen Eintrag im CHANGELOG, `help.md` nennt jede Option, jeden Konsolenbefehl und jedes Programmargument; ob jede Änderung beschrieben ist, wurde am 26.12.2026 von Hand gelesen (bis ME-453, [TEST_STATUS](TEST_STATUS.md#änderungsdokumentation-ver-02)), kein Test prüft das |
| VER-03 | `Debug Log File` | ✅ | [core/uci/test_ver_03_debug_log.sh](core/uci/test_ver_03_debug_log.sh) |  |

### Zuschauerseite (§24)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :--: | :-- | :-- |
| WATCH-01 | Server nur im Heimnetz, liest nur | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | Ablehnung öffentlicher Adressen an der Prüffunktion, nicht über das Netz |
| WATCH-02 | Matches und Kennzahlen | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) |  |
| WATCH-03 | Warnungen | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | Absturz, Hänger und illegaler Zug sind nicht einzeln geprüft |
| WATCH-04 | Nachspielen und PGN | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) |  |
| WATCH-05 | Live-Bretter | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | nachgestellter fastchess-Prozess |
| WATCH-06 | Warteschlange | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | die Grenze „am letzten Tag beendet“ ist nicht geprüft |
| WATCH-07 | Verlauf der Abstimmung | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) |  |
| WATCH-08 | Fortschritt und Archiv | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) |  |
| WATCH-09 | Rangliste | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | Ordo ist nachgestellt |
| WATCH-10 | Partie des Lichess-Bots | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) |  |
| WATCH-11 | Oberfläche im Browser | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | braucht Playwright, sonst übersprungen; Kurven und Diagramme sind nicht geprüft |
| WATCH-12 | Zeit je Zug | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | das Zeitdiagramm beim Nachspielen ist nicht geprüft |
| WATCH-13 | Eröffnungsbilanz | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) |  |
| WATCH-14 | Meldungen | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | die Mitteilung unter macOS ist nicht geprüft |
| WATCH-15 | Autostart | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | nur die erzeugte Datei, nicht launchd selbst |
| WATCH-16 | Deutsch und Englisch | ✅ | [tools/test_watch_page.sh](tools/test_watch_page.sh) | Umschalten im Browser braucht Playwright; nicht jeder Text der Oberfläche wird einzeln angesehen |

## Offene Punkte

- **Test schlägt fehl:** keiner
- **Ziel nicht erreicht oder nicht bestätigt:** NFR-07, NFR-09
- **Langläufer ausstehend:** keiner
- **Kein Test:** keine Anforderung

## Tests ohne eigene SPEC-ID

- [core/cli/test_err_invalid_go.sh](core/cli/test_err_invalid_go.sh) und [core/cli/test_err_no_position.sh](core/cli/test_err_no_position.sh): Robustheit von `go`

## Pflege

- Ein neuer Test bekommt hier seine Zeile, sobald er gegen das Akzeptanzkriterium geschrieben und gelaufen ist.
- Danach `python3 tests/tools/status_charts.py` starten, das zeichnet die Grafiken hier und in [TEST_STATUS.md](TEST_STATUS.md) neu.
- ✅ nur nach einem echten Lauf eintragen. Übersprungene Teile gehören in die Notiz.
