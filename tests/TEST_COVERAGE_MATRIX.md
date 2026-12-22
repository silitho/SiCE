# SiCE - Testabdeckungsmatrix

## Stand: 22.12.2026, SiCE 0.3.30

Diese Matrix ordnet jeder Anforderung aus [docs/SPEC.md](../docs/SPEC.md) den Test zu, der sie belegt.
Grundlage ist ein vollständiger Lauf auf Michaels Mac am 22.12.2026. Einzelheiten zum Lauf stehen in [TEST_STATUS.md](TEST_STATUS.md).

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

| Kategorie | SPEC | Gesamt | ✅ | ⚠️ | ❌ | ⏭️ | ⏳ | ⬜ | — | voll belegt |
| :-- | :-- | --: | --: | --: | --: | --: | --: | --: | --: | --: |
| Build | §2 | 5 |  | 2 |  |  |  | 3 |  | 0 % |
| Programmstart | §3 | 7 | 7 |  |  |  |  |  |  | 100 % |
| UCI-Protokoll | §4 | 16 | 16 |  |  |  |  |  |  | 100 % |
| Zeitmanagement | §6 | 9 | 6 |  |  | 1 | 1 | 1 |  | 66 % |
| Suche | §7 | 9 | 8 | 1 |  |  |  |  |  | 88 % |
| Remiserkennung | §8 | 5 | 4 | 1 |  |  |  |  |  | 80 % |
| Bewertung | §9 | 7 | 6 |  |  |  |  |  | 1 | 85 % |
| Profile | §10 | 10 | 10 |  |  |  |  |  |  | 100 % |
| Stärke | §11 | 7 | 6 |  |  |  | 1 |  |  | 85 % |
| Buch | §12 | 8 | 8 |  |  |  |  |  |  | 100 % |
| Syzygy | §13 | 4 | 4 |  |  |  |  |  |  | 100 % |
| Chess960 | §14 | 3 | 3 |  |  |  |  |  |  | 100 % |
| Kommandozeile | §15, §16 | 23 | 23 |  |  |  |  |  |  | 100 % |
| Werkzeuge | §16 | 7 | 7 |  |  |  |  |  |  | 100 % |
| Fehlerbehandlung | §17 | 7 | 6 | 1 |  |  |  |  |  | 85 % |
| NFR | §18 | 10 | 4 |  | 1 | 1 | 4 |  |  | 40 % |
| EXT | §21 | 68 | 24 | 24 | 1 |  |  | 19 |  | 35 % |
| Sonstige | §1, §5, §19 | 9 | 4 | 2 |  |  |  | 1 | 2 | 44 % |
| **Gesamt** | | **214** | **146** | **31** | **2** | **2** | **6** | **24** | **3** | **68 %** |

Eine Zeile zählt nur als belegt, wenn ein Test das Akzeptanzkriterium der SPEC wirklich prüft. Deshalb liegt der Wert unter den früher genannten 96 bis 98 %: Diese zählten auch Tests, die nicht existierten oder in jedem Fall bestanden.

Pfade sind relativ zu `tests/`.

## Matrix

### Build (§2)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| BLD-01 | Build auf macOS, Linux, Windows | ⬜ |  | kein Test in tests/; der Build läuft in der CI |
| BLD-02 | Werte von `SICE_ARCH`, Fehler bei unbekanntem Wert | ⬜ |  | Testdatei fehlt |
| BLD-03 | Eigenes Build-Ziel `tuner` | ⚠️ | [tools/tuner/test_tun_01_basic.sh](tools/tuner/test_tun_01_basic.sh) | der Test nutzt das Programm `tuner`; dass `sice` keine Tuner-Befehle enthält, prüft er nicht |
| BLD-04 | chess-library und Fathom auf Commit gepinnt | ⬜ |  | Testdatei fehlt |
| BLD-05 | Gleiche `bench`-Knotenzahl auf allen Builds | ⚠️ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | prüft nur den Build auf diesem Rechner; den Vergleich der Plattformen macht die CI |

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
| UCI-05 | Parameter von `go` | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-06 | Genau ein legaler `bestmove` | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-07 | `stop` innerhalb von 50 bzw. 100 ms | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-08 | `ponderhit` | ✅ | [core/uci/test_multipv_ponder.sh](core/uci/test_multipv_ponder.sh)<br>[core/timing/test_tim_08_ponderhit.sh](core/timing/test_tim_08_ponderhit.sh) |  |
| UCI-09 | Kein legaler Zug | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| UCI-10 | `setoption` | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) |  |
| UCI-11 | Begrenzung von `spin`-Werten | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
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
| TIM-04 | SOLL: kürzer bei stabilem, länger bei wechselndem Zug | ⏭️ | [core/timing/test_tim_04_time_adjustment.sh](core/timing/test_tim_04_time_adjustment.sh) | Messung bestätigt es nicht: ruhige Stellung 608 ms, taktische 277 ms; ein SOLL ohne festen Grenzwert |
| TIM-05 | `Move Overhead` | ✅ | [core/timing/test_tim_05_move_overhead.sh](core/timing/test_tim_05_move_overhead.sh) |  |
| TIM-06 | Einziger legaler Zug sofort | ✅ | [core/timing/test_tim_06_single_move.sh](core/timing/test_tim_06_single_move.sh) |  |
| TIM-07 | Stabiles Matt beendet die Suche | ✅ | [core/timing/test_tim_07_stable_mate.sh](core/timing/test_tim_07_stable_mate.sh) |  |
| TIM-08 | `SlowMover` | ⬜ |  | `test_tim_08_ponderhit.sh` prüft trotz des Namens UCI-08 |
| TIM-09 | 1000 Partien ohne Zeitüberschreitung | ⏳ | [core/timing/test_tim_09.sh](core/timing/test_tim_09.sh) | Test funktioniert (Probe mit 2 Partien), der Lauf mit 1000 Partien steht aus |

### Suche (§7)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| SRC-01 | PVS, Iterative Deepening, Quiescence | ✅ | [core/search/test_src_01_pvs.sh](core/search/test_src_01_pvs.sh) |  |
| SRC-02 | LMR, Null Move, Futility, Razoring | ✅ | [core/search/test_src_02_techniques.sh](core/search/test_src_02_techniques.sh) | über die Schalter aus EXT-06 und EXT-22 |
| SRC-03 | Zugsortierung | ⚠️ | [core/search/test_src_03_move_ordering.sh](core/search/test_src_03_move_ordering.sh) | nur die Wirkung ist messbar, die Reihenfolge selbst nicht |
| SRC-04 | Aspiration Windows | ✅ | [core/search/test_src_04_aspiration.sh](core/search/test_src_04_aspiration.sh) |  |
| SRC-05 | Mattwerte | ✅ | [core/search/test_src_05_mate_values.sh](core/search/test_src_05_mate_values.sh) |  |
| SRC-06 | Determinismus | ✅ | [performance/test_src06_determinism.sh](performance/test_src06_determinism.sh) | 20 Stellungen; der Langläufer mit allen 300 steht aus |
| SRC-07 | Lazy SMP nutzt alle Threads | ✅ | [performance/test_ext03_smp.sh](performance/test_ext03_smp.sh) | 4,1-fach mit 4 Threads |
| SRC-08 | DTZ nur an der Wurzel | ✅ | [core/search/test_src_08_syzygy_dt.sh](core/search/test_src_08_syzygy_dt.sh) | braucht Syzygy-Tabellen |
| SRC-09 | `MultiPV` | ✅ | [core/search/test_src_09_multipv.sh](core/search/test_src_09_multipv.sh)<br>[core/uci/test_multipv_ponder.sh](core/uci/test_multipv_ponder.sh) |  |

### Remiserkennung (§8)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| DRW-01 | Wiederholung | ✅ | [core/draw/test_drw_01_repetition.sh](core/draw/test_drw_01_repetition.sh) |  |
| DRW-02 | 50-Züge-Regel | ✅ | [core/draw/test_drw_02_fifty_move.sh](core/draw/test_drw_02_fifty_move.sh) |  |
| DRW-03 | Ungenügendes Material | ✅ | [core/draw/test_drw_03_insufficient_mat.sh](core/draw/test_drw_03_insufficient_mat.sh) |  |
| DRW-04 | Patt | ✅ | [core/draw/test_drw_04_stalemate.sh](core/draw/test_drw_04_stalemate.sh) |  |
| DRW-05 | `Contempt` | ⚠️ | [core/draw/test_drw_05_contempt.sh](core/draw/test_drw_05_contempt.sh) | geprüft bis Tiefe 4; ab Tiefe 5 ändert DynamicContempt (EXT-60) den Wert, das widerspricht dem AK |

### Bewertung (§9)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| EVL-01 | Tapered Eval | ✅ | [core/eval/test_evl_01_tapered.sh](core/eval/test_evl_01_tapered.sh) |  |
| EVL-02 | Terme der Version 1 | ✅ | [core/eval/test_evl_02_terms.sh](core/eval/test_evl_02_terms.sh) |  |
| EVL-03 | Standardwerte | ✅ | [core/eval/test_evl_03_rodent.sh](core/eval/test_evl_03_rodent.sh) |  |
| EVL-04 | Farbsymmetrie | ✅ | [core/eval/test_evl_04_symmetry.sh](core/eval/test_evl_04_symmetry.sh) | 300 Stellungen |
| EVL-05 | Pawn Hash und Eval Cache | — |  | laut SPEC nur im Vergleich mit einer Version ohne Cache messbar |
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
| STR-02 | `UCI_Elo` steuert Knoten, Blur, Buchtiefe | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) |  |
| STR-03 | Tabelle in help.md | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) |  |
| STR-04 | Monotonie | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) |  |
| STR-05 | Meldung der wirksamen Werte | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) |  |
| STR-06 | `NpsLimit`, `EvalBlur`, `SearchSkill`, `Selectivity` | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh)<br>[core/profile/test_prf_05_effects.sh](core/profile/test_prf_05_effects.sh) |  |
| STR-07 | Elo-Treffsicherheit | ⏳ | [features/strength/test_str07_elo_calibration.sh](features/strength/test_str07_elo_calibration.sh) | Test funktioniert (Probe mit 2 Partien), 200 Partien je Stufe stehen aus |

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
| ARG-07 | `--option` | ✅ | [core/cli/test_cli_args.sh](core/cli/test_cli_args.sh) |  |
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
| ERR-01 | Ungültige FEN | ✅ | [core/cli/test_err_01_invalid_fen.sh](core/cli/test_err_01_invalid_fen.sh) |  |
| ERR-02 | Illegaler Zug | ✅ | [core/cli/test_err_02_illegal_move.sh](core/cli/test_err_02_illegal_move.sh)<br>[core/cli/test_err_02_invalid_position.sh](core/cli/test_err_02_invalid_position.sh) |  |
| ERR-03 | Unbekannte Option | ✅ | [core/cli/test_err_03_04_invalid_option.sh](core/cli/test_err_03_04_invalid_option.sh) |  |
| ERR-04 | Ungültiger Wert | ✅ | [core/cli/test_err_03_04_invalid_option.sh](core/cli/test_err_03_04_invalid_option.sh) |  |
| ERR-05 | Fehlende Datei | ⚠️ | [core/profile/test_prf_09_missing.sh](core/profile/test_prf_09_missing.sh)<br>[features/book/core/test_book_functionality.sh](features/book/core/test_book_functionality.sh)<br>[features/syzygy/test_tb_01_wdl.sh](features/syzygy/test_tb_01_wdl.sh) | Buch, Profil und Syzygy; der Fall Log-Datei fehlt |
| ERR-06 | Leerzeilen und Leerzeichen | ✅ | [core/cli/test_cli_errors.sh](core/cli/test_cli_errors.sh) |  |
| ERR-07 | 10 000 zufällige Zeilen | ✅ | [tools/fuzz/fuzz_test.sh](tools/fuzz/fuzz_test.sh) |  |

### NFR (§18)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| NFR-01 | Perft exakt | ✅ | [core/perft/test_perft.sh](core/perft/test_perft.sh) | alle Werte aus Anhang A bis Tiefe 5 |
| NFR-02 | Mindestens 1 Mio. Knoten je Sekunde | ✅ | [performance/test_nfr02_nps.sh](performance/test_nfr02_nps.sh) | 2,29 Mio. Knoten je Sekunde |
| NFR-03 | Keine Zeitüberschreitung | ⏳ | [core/timing/test_tim_09.sh](core/timing/test_tim_09.sh) | wie TIM-09 |
| NFR-04 | Taktik mindestens 80 % | ✅ | [performance/test_nfr04_wac.sh](performance/test_nfr04_wac.sh) | 286 von 300 gelöst (95 %) mit 1 s je Stellung |
| NFR-05 | Meilenstein 2000 Elo | ⏳ | [performance/test_nfr05_elo_2000.sh](performance/test_nfr05_elo_2000.sh) | 1000 Partien je Gegner stehen aus |
| NFR-06 | Speicher höchstens Hash + 64 MB | ❌ | [performance/test_nfr06_memory.sh](performance/test_nfr06_memory.sh) | gemessen Hash + 70 bis 86 MB |
| NFR-07 | P2: 3 Mio. Knoten je Sekunde | ⏭️ | [performance/test_absolute_speed.sh](performance/test_absolute_speed.sh) | Ziel noch nicht erreicht: 2,26 Mio. |
| NFR-08 | P2: 4 Threads mindestens 50 % schneller | ✅ | [performance/test_nfr08_smp_scaling.sh](performance/test_nfr08_smp_scaling.sh) | 3,9-fach mit 4 Threads |
| NFR-09 | P2: 3000 Elo | ⏳ | [performance/test_nfr09_elo_3000.sh](performance/test_nfr09_elo_3000.sh) | 1000 Partien stehen aus |
| NFR-10 | Vergleich mit Stockfish und Arasan | ⏳ | [performance/test_nfr10_top5_engines.sh](performance/test_nfr10_top5_engines.sh) | kein Zielwert; der große Lauf steht aus |

### EXT (§21)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| EXT-01 | Null-Move-Verifikation | ⚠️ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | nur `bench` reproduzierbar; laut SPEC kein eigener Test |
| EXT-02 | Weitere Verlängerungen | ⚠️ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | wie EXT-01 |
| EXT-03 | Lazy-SMP-Abstimmung | ✅ | [performance/test_ext03_smp.sh](performance/test_ext03_smp.sh) |  |
| EXT-04 | ttPv | ⚠️ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | wie EXT-01 |
| EXT-05 | Gestufte Zugerzeugung | ⚠️ | [core/perft/test_perft.sh](core/perft/test_perft.sh)<br>[tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | Perft und `bench`; Vergleich der NPS mit der Vorversion fehlt |
| EXT-06 | Taktikmodus und Schalter | ✅ | [core/search/test_src_02_techniques.sh](core/search/test_src_02_techniques.sh) |  |
| EXT-07 | Auswahlliste `Personality` | ⚠️ | [features/syzygy/test_ext_42_no_syzygy.sh](features/syzygy/test_ext_42_no_syzygy.sh) | nur die Liste aus `basic.ini`; Auswahl, Liste ohne `basic.ini` und Fehlerfall fehlen |
| EXT-08 | Online-Dienste | ⬜ |  | eigener Build mit `SICE_ONLINE=ON` nötig |
| EXT-09 | Monte-Carlo-Baumsuche | ⬜ |  |  |
| EXT-10 | Zeitoptionen | ⬜ |  |  |
| EXT-11 | Simulierte Bedenkzeit | ⬜ |  |  |
| EXT-12 | Persistenter Hash | ⬜ |  | `validation/hash/` nimmt eine Datei `test_ext_12*.sh` automatisch auf |
| EXT-13 | Gegnerabhängiger Contempt | ⬜ |  | das AK (`go depth 8`) wird wegen EXT-60 nicht erfüllt: gemessen `cp 19` statt `cp 30` |
| EXT-14 | Armageddon | ⬜ |  |  |
| EXT-15 | Variety | ⬜ |  |  |
| EXT-16 | Adaptive Spielstärke | ⬜ |  |  |
| EXT-17 | Reduzierte Ausgabe | ⬜ |  |  |
| EXT-18 | Eingebaute Bitbases | ⚠️ | [features/bitbases/test_bitbases_01_basic.sh](features/bitbases/test_bitbases_01_basic.sh) | Vergleich aller Materialverteilungen mit Syzygy fehlt |
| EXT-19 | PGO-Build | ⬜ |  |  |
| EXT-20 | NUMA und Large Pages | ⬜ |  |  |
| EXT-21 | EPD-Testsuiten | ✅ | [features/epd/test_ext21_epd_basic.sh](features/epd/test_ext21_epd_basic.sh)<br>[features/epd/test_ext21_epd_arguments.sh](features/epd/test_ext21_epd_arguments.sh)<br>[features/epd/test_ext21_epd_wac.sh](features/epd/test_ext21_epd_wac.sh) |  |
| EXT-22 | SPSA-Tuning | ✅ | [tools/spsa/test_spsa_01_basic.sh](tools/spsa/test_spsa_01_basic.sh) | Build mit `SICE_TUNE=ON` eigens geprüft, im normalen Lauf übersprungen |
| EXT-23 | XBoard-Protokoll | ✅ | [features/xboard/test_xboard_01_protocol.sh](features/xboard/test_xboard_01_protocol.sh) |  |
| EXT-24 | Buch aus PGN | ✅ | [features/book/from_pgn/test_ext_24_basic.sh](features/book/from_pgn/test_ext_24_basic.sh)<br>[features/book/core/test_book_makebook.sh](features/book/core/test_book_makebook.sh) |  |
| EXT-25 | `hint`, `analyze`, `annotate` | ✅ | [features/annotate/test_ext_25_basic.sh](features/annotate/test_ext_25_basic.sh) |  |
| EXT-26 | History-Tabellen | ⚠️ | [core/search/test_ext_26_history.sh](core/search/test_ext_26_history.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-27 | Syzygy-Steuerung | ✅ | [features/syzygy/test_ext_27_syzygy_control.sh](features/syzygy/test_ext_27_syzygy_control.sh) | braucht Syzygy-Tabellen |
| EXT-28 | `datagen`, Gradienten-Tuning | ✅ | [tools/tuner/test_ext_28_tuner.sh](tools/tuner/test_ext_28_tuner.sh) |  |
| EXT-29 | Singular Extensions | ⚠️ | [core/search/test_ext_29_singular.sh](core/search/test_ext_29_singular.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-30 | ProbCut | ⚠️ | [core/search/test_ext_30_probcut.sh](core/search/test_ext_30_probcut.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-31 | Internal Iterative Reduction | ⚠️ | [core/search/test_ext_31_iir.sh](core/search/test_ext_31_iir.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-32 | Delta Pruning nicht übernommen | ✅ | [core/cli/test_err_03_04_invalid_option.sh](core/cli/test_err_03_04_invalid_option.sh)<br>[tools/spsa/test_spsa_01_basic.sh](tools/spsa/test_spsa_01_basic.sh) |  |
| EXT-33 | Correction History | ⚠️ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | nur `bench` reproduzierbar; Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-34 | Drohungen und Raum | ⚠️ | [core/eval/test_ext_34_threats.sh](core/eval/test_ext_34_threats.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-35 | Figurenterme und Muster | ⚠️ | [core/eval/test_ext_35_pieces.sh](core/eval/test_ext_35_pieces.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-36 | Remis-Skalierung, Matthilfe | ⚠️ | [core/eval/test_ext_36_draw.sh](core/eval/test_ext_36_draw.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-37 | Kommende Wiederholungen | ⚠️ | [core/search/test_ext_37_repetition.sh](core/search/test_ext_37_repetition.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-38 | Komplexität im Endspiel | ⚠️ | [core/eval/test_ext_38_complexity.sh](core/eval/test_ext_38_complexity.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-39 | Bullet-Korrektur | ⚠️ | [core/timing/test_ext_39_bullet.sh](core/timing/test_ext_39_bullet.sh) | Zeitgrenze geprüft; Selbstspiel nicht wiederholt |
| EXT-40 | Analysemodus | ✅ | [core/uci/test_ext_40_analyse_mode.sh](core/uci/test_ext_40_analyse_mode.sh) |  |
| EXT-41 | `UCI_ShowWDL` | ⬜ |  |  |
| EXT-42 | Restliche Rodent-Optionen | ✅ | [features/syzygy/test_ext_42_no_syzygy.sh](features/syzygy/test_ext_42_no_syzygy.sh) |  |
| EXT-43 | Buch-Lernen | ❌ | [features/book/learning/test_ext_43_basic.sh](features/book/learning/test_ext_43_basic.sh) | Fehler in SiCE: mit zwei Suchen nach dem Buch wird nichts gelernt, erst mit drei |
| EXT-44 | Schwächung über `Skill Level` | ✅ | [features/bitbases/test_ext_44_bitbases.sh](features/bitbases/test_ext_44_bitbases.sh) |  |
| EXT-45 | Profil-Prüfung | ✅ | [core/profile/test_ext_45_checkprofile.sh](core/profile/test_ext_45_checkprofile.sh)<br>[core/profile/test_prf_12_checkprofile.sh](core/profile/test_prf_12_checkprofile.sh) |  |
| EXT-46 | Elo-Kalibrierung | ⚠️ | [tools/test_ext_46_elo_calibration.sh](tools/test_ext_46_elo_calibration.sh) | nur `--dry-run`; Bericht mit Tabellen braucht Partien |
| EXT-47 | Sichere Schachs | ⚠️ | [core/eval/test_ext_47_king_safety.sh](core/eval/test_ext_47_king_safety.sh) | Selbstspiel mit 300 Partien nicht wiederholt |
| EXT-48 | Startdatei | ✅ | [core/cli/test_ext_48_startfile.sh](core/cli/test_ext_48_startfile.sh) |  |
| EXT-49 | Analyseoptionen | ✅ | [core/uci/test_ext_49_analyse_options.sh](core/uci/test_ext_49_analyse_options.sh) |  |
| EXT-50 | Swindle-Modus | ✅ | [features/swindle/test_ext_50_basic.sh](features/swindle/test_ext_50_basic.sh) | braucht Syzygy-Tabellen |
| EXT-51 | Vorgabe und Training | ✅ | [core/cli/test_ext_51_odds_training.sh](core/cli/test_ext_51_odds_training.sh) |  |
| EXT-52 | `why` und `fingerprint` | ⚠️ | [features/fingerprint/test_fp_01_hash.sh](features/fingerprint/test_fp_01_hash.sh) | nur `fingerprint`; `why` fehlt |
| EXT-53 | `NormalizeEval` | ✅ | [core/uci/test_ext_53_personality.sh](core/uci/test_ext_53_personality.sh) |  |
| EXT-54 | Monte-Carlo-Analyse | ✅ | [features/montecarlo/test_mc_01_basic.sh](features/montecarlo/test_mc_01_basic.sh) |  |
| EXT-55 | Menschliche Fehler | ✅ | [features/strength/test_ext_55_human_errors.sh](features/strength/test_ext_55_human_errors.sh) |  |
| EXT-56 | Stellungslernen | ✅ | [features/position_learning/test_ext_56_basic.sh](features/position_learning/test_ext_56_basic.sh) |  |
| EXT-57 | Anti-Mensch-Profil | ⬜ |  |  |
| EXT-58 | Tiefere Suche | ⬜ |  | Compile-Schalter, standardmäßig aus |
| EXT-59 | Build und Qualitätssicherung | ⚠️ | [validation/security/run_security_tests.sh](validation/security/run_security_tests.sh) | nur die Sanitizer-Läufe; Vergleich mit und ohne LTO fehlt |
| EXT-60 | Weitere Suchtechniken | ⚠️ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | nur `bench`; SPEC-Widerspruch mit DRW-05 und EXT-13 |
| EXT-61 | Aufgeben und Remis | ⬜ |  |  |
| EXT-62 | XBoard vervollständigt | ⬜ |  |  |
| EXT-63 | Partien speichern und laden | ⬜ |  |  |
| EXT-64 | Getunte Standardbewertung | ⚠️ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh)<br>[core/perft/test_perft.sh](core/perft/test_perft.sh) | `bench` und `perft 5`; die `uci`-Zeile zu `PawnValueMg` ist nicht geprüft |
| EXT-65 | Kandidaten 0.3.25 | ✅ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | `bench` 4491014 |
| EXT-66 | Inkrementelle PST-Summen | ⚠️ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh)<br>[core/perft/test_perft.sh](core/perft/test_perft.sh) | `bench` und `perft 5`; Vergleich von `eval` mit 0.3.25 fehlt |
| EXT-67 | Tempo-Umbauten | ✅ | [tools/test_tool_01_bench.sh](tools/test_tool_01_bench.sh) | `bench` 4491014 |
| EXT-68 | PGO in der CI | ⬜ |  | nur in der CI prüfbar |

### Sonstige (§1, §5, §19)

| ID | Anforderung | Status | Test | Notiz |
| :-- | :-- | :-: | :-- | :-- |
| ZIEL-01 | Klassische UCI-Engine ohne NNUE in C++17 | — |  | Eigenschaft des Projekts |
| ZIEL-02 | Volle Stärke ohne Profil | ✅ | [features/strength/test_str_01_07.sh](features/strength/test_str_01_07.sh) | wie STR-01 |
| ZIEL-03 | Name und Lizenz | ⚠️ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) | nur der Name; die Lizenz wird nicht geprüft |
| OPT-01 | Optionstabelle vollständig | ⚠️ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) | Optionen aus §5 vorhanden; ob zusätzliche fehlen in der Tabelle, prüft kein Test |
| OPT-02 | `<empty>` als leere Zeichenkette | ✅ | [core/uci/test_uci_basic.sh](core/uci/test_uci_basic.sh) |  |
| OPT-03 | `Hash`, `Threads` während der Suche | ✅ | [core/uci/test_uci_complete.sh](core/uci/test_uci_complete.sh) |  |
| VER-01 | SemVer, gleiche Version in `id name` und CMake | ✅ | [core/cli/test_arg_02_version.sh](core/cli/test_arg_02_version.sh) |  |
| VER-02 | Änderungen in CHANGELOG und Hilfe | — |  | redaktionelle Regel |
| VER-03 | `Debug Log File` | ⬜ |  |  |

## Offene Punkte

- **Test schlägt fehl:** NFR-06, EXT-43
- **Ziel nicht erreicht oder nicht bestätigt:** TIM-04, NFR-07
- **Langläufer ausstehend:** TIM-09, STR-07, NFR-03, NFR-05, NFR-09, NFR-10
- **Kein Test:** BLD-01, BLD-02, BLD-04, TIM-08, EXT-08, EXT-09, EXT-10, EXT-11, EXT-12, EXT-13, EXT-14, EXT-15, EXT-16, EXT-17, EXT-19, EXT-20, EXT-41, EXT-57, EXT-58, EXT-61, EXT-62, EXT-63, EXT-68, VER-03
- **Widerspruch in der SPEC:** DRW-05 und EXT-13 verlangen feste Werte auch ab Tiefe 5, DynamicContempt aus EXT-60 verändert sie dort

## Tests ohne eigene SPEC-ID

- [core/cli/test_err_invalid_go.sh](core/cli/test_err_invalid_go.sh) und [core/cli/test_err_no_position.sh](core/cli/test_err_no_position.sh): Robustheit von `go`
- [core/cli/test_cli_commands_simple.sh](core/cli/test_cli_commands_simple.sh), [core/cli/test_uci_15_unknown_command.sh](core/cli/test_uci_15_unknown_command.sh): überschneiden sich mit CLI-01 bis CLI-13 und UCI-15
- [performance/test_me91_arasan_200.sh](performance/test_me91_arasan_200.sh), [performance/test_me91_combined_200.sh](performance/test_me91_combined_200.sh): kürzere Fassungen von NFR-10

## Pflege

- Ein neuer Test bekommt hier seine Zeile, sobald er gegen das Akzeptanzkriterium geschrieben und gelaufen ist.
- ✅ nur nach einem echten Lauf eintragen. Übersprungene Teile gehören in die Notiz.
