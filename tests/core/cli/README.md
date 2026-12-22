# SiCE - Tests der Kommandozeile

| Dateien | Inhalt |
| :-- | :-- |
| `test_arg_*.sh`, `test_cli_args.sh` | Kommandozeilenargumente ARG-01 bis ARG-10 |
| `test_cli_commands.sh`, `test_cli_commands_simple.sh` | Konsolenmodus CLI-01 bis CLI-13 |
| `test_err_*.sh`, `test_cli_errors.sh` | Fehlerbehandlung ERR-01 bis ERR-06 (ERR-07: `tests/tools/fuzz/`) |
| `test_uci_15_unknown_command.sh` | UCI-15 |
| `test_ext_48_startfile.sh`, `test_ext_51_odds_training.sh` | EXT-48, EXT-51 |

Alle ausführen: `bash tests/core/cli/run_all_cli_tests.sh`, nur ARG oder ERR: `run_all_arg_tests.sh`, `run_all_err_tests.sh`.
Einstellungen und Exit-Codes: [tests/README.md](../../README.md), Ergebnisse: [TEST_STATUS.md](../../TEST_STATUS.md).
