# SiCE - Tests der Kommandozeile

| Dateien | Inhalt |
| :-- | :-- |
| `test_arg_*.sh`, `test_cli_args.sh` | Kommandozeilenargumente ARG-01 bis ARG-10 |
| `test_cli_commands.sh` | Konsolenmodus CLI-01 bis CLI-13 |
| `test_err_*.sh`, `test_cli_errors.sh` | Fehlerbehandlung ERR-01 bis ERR-06 (ERR-07: `tests/tools/fuzz/`) |
| `test_ext_*.sh` | Erweiterungen der Konsole: Startdatei (EXT-48), Vorgabe und Training (EXT-51), `why` (EXT-52), Aufgabe und Remis (EXT-61), `savegame` (EXT-63), `threat` (EXT-72), Endspieltraining (EXT-81), gestufte Tipps (EXT-85), Eröffnungsnamen (EXT-97) |

Alle ausführen: `bash tests/core/cli/run_all_cli_tests.sh`, nur ARG oder ERR: `run_all_arg_tests.sh`, `run_all_err_tests.sh`.
Einstellungen und Exit-Codes: [tests/README.md](../../README.md), Ergebnisse: [TEST_STATUS.md](../../TEST_STATUS.md).
