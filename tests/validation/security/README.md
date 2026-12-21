# SiCE security tests

Checks that SiCE survives bad input and is free of memory, thread and undefined behaviour errors.

## Run

```bash
cmake -B build && cmake --build build                       # in the project folder
bash tests/validation/security/run_security_tests.sh        # all tests, about 3 minutes
bash tests/validation/security/run_security_tests.sh --category input
bash tests/validation/security/run_security_tests.sh --list
make -C tests/validation/security help                      # the same as make targets
```

`SICE_ENGINE` selects another engine binary, `SICE_PROJECT_DIR` another project folder.

## Tests

| ID | Category | Script in `tests/` | Fails when |
| :-- | :-- | :-- | :-- |
| INP-001 | input | `input/test_fen_validation.sh` | the verdict on a FEN differs from SPEC ERR-01, or the engine crashes |
| MEM-001 | memory | `memory/test_buffer_overflow.sh` | the engine crashes on long FENs, or `src/` uses unsafe functions such as `strcpy` |
| MEM-004 | memory | `memory/test_null_pointer.sh` | never, it only prints hints and counts as skipped |
| STAT-001 | static_analysis | `static_analysis/run_clang_tidy.sh` | the Clang Static Analyzer finds an error in `src/` |
| STAT-003 | static_analysis | `static_analysis/run_sanitizers.sh` | AddressSanitizer, UBSan or ThreadSanitizer reports an error |
| CON-001 | concurrency | `concurrency/test_thread_safety.sh` | a search with several threads fails |
| CON-002 | concurrency | `concurrency/test_race_conditions.sh` | a search fails while options or games change |
| VAL-001 | valgrind | `valgrind/run_valgrind_tests.sh` | Valgrind finds a leak or invalid access |

Tests for integer safety and fuzzing do not exist here. Fuzzing (ERR-07) is in `tests/tools/fuzz/`.

## Results

- Every script ends with 0 (passed), 77 (skipped, for example a tool is missing) or another code (failed).
- The runner ends with 1 if a test failed, 2 on a wrong option, 77 if no test ran.
- Logs and the clang-tidy report are written to `results/`, which Git ignores.

## Tools

clang-tidy: `apt-get install clang-tidy` on Linux, see the main `README.md` for macOS.
Valgrind: Linux only in practice, it does not run on Apple Silicon.

## CI

The jobs "Security Tests" and "Valgrind Memory Tests" in `.github/workflows/ci.yml` run these scripts on Linux.

## Standards

`standards/CWE_TOP25.md` and `standards/CERT_CPP.md` map the rules to SiCE. Tests marked "not written yet" there do not exist.
