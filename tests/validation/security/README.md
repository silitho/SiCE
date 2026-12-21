# SiCE Security Tests

## Overview

This directory contains **automated security tests** for the SiCE chess engine. These tests verify that the engine is free from common software vulnerabilities and follows secure coding practices.

## Security Standards Covered

SiCE follows multiple security standards relevant to C++ desktop applications:

### 1. **CWE/SANS Top 25 Most Dangerous Software Weaknesses**
- Primary standard for all software projects
- Focus on the most critical and prevalent vulnerabilities
- Mapped to specific test cases in this framework

### 2. **CERT C++ Coding Standard** (SEI/CMU)
- Guidelines specifically for secure C++ programming
- Covers memory safety, concurrency, input validation, etc.
- Full standard: https://wiki.sei.cmu.edu/confluence/display/cplusplus

### 3. **ISO/IEC 27001:2022** (Information Security Management)
- Relevant controls for software development
- Focus on secure development lifecycle

### 4. **MISRA C++ 2023**
- Coding guidelines for critical systems
- Many rules applicable to all C++ projects

### 5. **NIST SP 800-53** (Security and Privacy Controls)
- US government standard, applicable to all systems

## Test Structure

```
tests/validation/security/
├── README.md                    # This file
├── standards/                   # Standard-specific documentation
│   ├── CWE_TOP25.md             # CWE Top 25 mapping
│   ├── CERT_CPP.md              # CERT C++ rules mapping
│   └── ISO_27001.md             # ISO 27001 controls
├── tests/                       # Test scripts and programs
│   ├── memory/                  # Memory safety tests
│   │   ├── test_buffer_overflow.sh
│   │   ├── test_memory_leaks.sh
│   │   └── test_use_after_free.sh
│   ├── input/                   # Input validation tests
│   │   ├── test_fen_validation.sh
│   │   ├── test_uci_validation.sh
│   │   └── test_file_path_validation.sh
│   ├── concurrency/             # Thread safety tests
│   │   ├── test_race_conditions.sh
│   │   └── test_deadlocks.sh
│   ├── integer/                 # Integer safety tests
│   │   ├── test_overflow.sh
│   │   └── test_division.sh
│   ├── fuzzing/                 # Fuzz testing
│   │   ├── fuzz_uci.cpp
│   │   └── fuzz_fen.cpp
│   └── static_analysis/         # Static analysis integration
│       ├── run_clang_tidy.sh
│       ├── run_cppcheck.sh
│       └── run_sanitizers.sh
├── results/                     # Test results and reports
├── run_security_tests.sh         # Main test runner
└── config/                      # Configuration files
```

## Test Categories and Standards Mapping

### Memory Safety (CWE-125, CWE-119, CWE-416, CWE-476)
| Test ID | Description | CWE | CERT Rule | MISRA Rule |
|---------|-------------|-----|-----------|-------------|
| MEM-001 | Buffer overflow prevention | CWE-125 | EXP34-C | MISRA-C++-2023 Rule 5-0-1 |
| MEM-002 | Memory leak detection | CWE-401 | MEM50-CPP | MISRA-C++-2023 Rule 6-6-1 |
| MEM-003 | Use-after-free prevention | CWE-416 | MEM52-CPP | MISRA-C++-2023 Rule 6-6-5 |
| MEM-004 | Null pointer dereference | CWE-476 | EXP33-C | MISRA-C++-2023 Rule 6-3-2 |
| MEM-005 | Stack overflow prevention | CWE-124 | MSC38-C | MISRA-C++-2023 Rule 6-4-1 |
| MEM-006 | Dangling pointer detection | CWE-416 | MEM50-CPP | MISRA-C++-2023 Rule 6-6-4 |

### Input Validation (CWE-20, CWE-287, CWE-75)
| Test ID | Description | CWE | CERT Rule | MISRA Rule |
|---------|-------------|-----|-----------|-------------|
| INP-001 | FEN string validation | CWE-20 | STR00-CPP | MISRA-C++-2023 Rule 7-3-1 |
| INP-002 | UCI command validation | CWE-20 | STR02-CPP | MISRA-C++-2023 Rule 7-3-2 |
| INP-003 | File path validation | CWE-73 | FIO15-C | MISRA-C++-2023 Rule 21-8-1 |
| INP-004 | Integer overflow in input | CWE-190 | INT30-C | MISRA-C++-2023 Rule 5-2-1 |
| INP-005 | Format string vulnerability | CWE-134 | FIO00-C | MISRA-C++-2023 Rule 21-11-1 |

### Concurrency Safety (CWE-362, CWE-366, CWE-820)
| Test ID | Description | CWE | CERT Rule | MISRA Rule |
|---------|-------------|-----|-----------|-------------|
| CON-001 | Race condition detection | CWE-362 | CONC01-CPP | MISRA-C++-2023 Rule 17-0-5 |
| CON-002 | Deadlock prevention | CWE-820 | CONC10-CPP | MISRA-C++-2023 Rule 17-0-6 |
| CON-003 | Thread safety of shared data | CWE-366 | CONC04-CPP | MISRA-C++-2023 Rule 17-0-2 |
| CON-004 | Atomic operations correctness | CWE-667 | CONC09-CPP | MISRA-C++-2023 Rule 17-11-1 |

### Integer Safety (CWE-190, CWE-191, CWE-680)
| Test ID | Description | CWE | CERT Rule | MISRA Rule |
|---------|-------------|-----|-----------|-------------|
| INT-001 | Integer overflow detection | CWE-190 | INT30-C | MISRA-C++-2023 Rule 5-2-1 |
| INT-002 | Integer underflow detection | CWE-191 | INT31-C | MISRA-C++-2023 Rule 5-2-2 |
| INT-003 | Division by zero prevention | CWE-369 | INT32-C | MISRA-C++-2023 Rule 5-4-1 |
| INT-004 | Signed/unsigned comparison | CWE-481 | INT15-C | MISRA-C++-2023 Rule 5-14-1 |

### Error Handling (CWE-703, CWE-248, CWE-253)
| Test ID | Description | CWE | CERT Rule | MISRA Rule |
|---------|-------------|-----|-----------|-------------|
| ERR-001 | Proper error code handling | CWE-703 | ERR00-CPP | MISRA-C++-2023 Rule 15-5-1 |
| ERR-002 | Resource cleanup on error | CWE-404 | ERR50-CPP | MISRA-C++-2023 Rule 15-5-2 |
| ERR-003 | Exception safety | CWE-248 | EXP50-CPP | MISRA-C++-2023 Rule 15-3-1 |

### File System Security (CWE-73, CWE-22, CWE-377)
| Test ID | Description | CWE | CERT Rule | MISRA Rule |
|---------|-------------|-----|-----------|-------------|
| FS-001 | Path traversal prevention | CWE-22 | FIO01-C | MISRA-C++-2023 Rule 21-8-2 |
| FS-002 | Insecure file permissions | CWE-276 | FIO15-C | MISRA-C++-2023 Rule 21-8-3 |
| FS-003 | TOCTOU race conditions | CWE-367 | FIO08-C | MISRA-C++-2023 Rule 21-9-1 |

## Test Execution

### Run All Security Tests
```bash
cd /Users/michael_erdmann/Projekte/SiCE
./tests/validation/security/run_security_tests.sh
```

### Run Specific Category
```bash
# Memory tests only
./tests/validation/security/run_security_tests.sh --category memory

# Input validation tests only
./tests/validation/security/run_security_tests.sh --category input

# With verbose output
./tests/validation/security/run_security_tests.sh --verbose
```

### Run Static Analysis
```bash
# Clang-Tidy
./tests/validation/security/tests/static_analysis/run_clang_tidy.sh

# Cppcheck
./tests/validation/security/tests/static_analysis/run_cppcheck.sh

# AddressSanitizer
./tests/validation/security/tests/static_analysis/run_sanitizers.sh
```

## Test Levels

### Level 1: Basic Security (MUST PASS for all releases)
- Memory safety (buffer overflow, null pointer)
- Input validation (FEN, UCI commands)
- Basic error handling

### Level 2: Enhanced Security (SHOULD PASS for releases)
- Concurrency safety
- Integer safety
- File system security

### Level 3: Advanced Security (RECOMMENDED)
- Fuzz testing
- Static analysis (all rules)
- In-depth code review

## Continuous Integration

Security tests are integrated into the CI/CD pipeline:

```yaml
# .github/workflows/security-tests.yml
name: Security Tests
on: [push, pull_request]
jobs:
  security:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Run Security Tests
        run: ./tests/validation/security/run_security_tests.sh --ci
      - name: Upload Results
        uses: actions/upload-artifact@v3
        with:
          name: security-results
          path: tests/validation/security/results/
```

## Security Test Report

After running tests, a report is generated in `tests/validation/security/results/SECURITY_REPORT.md` with:
- Summary of all test results
- List of found vulnerabilities
- Severity ratings (Critical, High, Medium, Low)
- Recommendations for fixes

## Security Contacts

For security issues in SiCE:
- **Report**: Open an issue in Linear with label `security` and `agent:vibe`
- **Critical vulnerabilities**: Contact maintainer directly
- **Responsible disclosure**: We follow coordinated vulnerability disclosure

## References

- [CWE/SANS Top 25](https://cwe.mitre.org/top25/)
- [CERT C++ Coding Standard](https://wiki.sei.cmu.edu/confluence/display/cplusplus)
- [ISO/IEC 27001:2022](https://www.iso.org/standard/54534.html)
- [MISRA C++ 2023](https://www.misra.org.uk/MISRAHome/MISRACpp/)
- [NIST SP 800-53](https://csrc.nist.gov/publications/detail/sp/800-53/rev-5/final)
- [OWASP ASVS](https://owasp.org/www-project-application-security-verification-standard/)

## License

Security tests are part of the SiCE project and licensed under GPL-3.
