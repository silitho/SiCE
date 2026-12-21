# Security tests: open work

`README.md` lists the tests that exist. Not written yet:

| ID | Topic | Reference |
| :-- | :-- | :-- |
| INP-002 | UCI commands with invalid values | CWE-20 |
| INP-003 | File paths in options (book, profile, hash file) | CWE-22 |
| INT-001 to INT-003 | Integer overflow, underflow, division by zero (UBSan covers part of it) | CWE-190, CWE-191 |
| STAT-006 | MemorySanitizer, needs Linux and an instrumented standard library | CWE-908 |
| - | Fuzzing with libFuzzer or AFL (`tests/tools/fuzz/` sends random commands) | CWE-20 |
| EXT-12 | Test for the saved hash table, belongs to `tests/validation/hash/` | SPEC EXT-12 |
