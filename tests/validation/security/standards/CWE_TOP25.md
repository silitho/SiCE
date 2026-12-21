# CWE/SANS Top 25 Mapping for SiCE

## Overview

The [CWE/SANS Top 25 Most Dangerous Software Weaknesses](https://cwe.mitre.org/top25/) is the primary security standard for SiCE. This document maps the Top 25 weaknesses to SiCE-specific tests and mitigations.

## CWE Top 25 for 2023-2024

### Ranking System
- **Score**: Combination of prevalence, technical impact, and real-world exploitability
- **Category**: Software Behavior, Input Validation, Security Features, etc.

## Mapping to SiCE

### 1. **CWE-125: Out-of-bounds Read** (Score: 82.68)
**Category**: Software Behavior  
**Description**: Reading data past the end or before the beginning of a buffer

**SiCE Relevance**: 
- ✅ **High Risk**: Bitboard operations, FEN parsing, move generation
- FEN string parsing could read beyond buffer
- Bitboard array accesses could be out of bounds
- Polyglot book reading

**Mitigations**:
- Bounds checking on all array accesses
- Use of `std::array` with `at()` instead of raw pointers
- Static analysis with Clang-Tidy (bounds-*) checks
- AddressSanitizer for runtime detection

**Tests**:
- `tests/validation/security/tests/memory/test_buffer_overflow.sh`
- `tests/validation/security/tests/input/test_fen_validation.sh`
- `fuzz_fen.cpp` (fuzzing)

**Code Examples (Vulnerable)**:
```cpp
// VULNERABLE: No bounds check
char fen[100];
strcpy(fen, input);  // Could overflow

// VULNERABLE: Out-of-bounds array access
int board[64];
int square = get_square(); // Could be >= 64
int piece = board[square]; // Out of bounds!
```

**Code Examples (Secure)**:
```cpp
// SECURE: Bounds checking
std::array<char, 100> fen;
if (input.length() >= fen.size()) {
    // Handle error
    return ERROR_INVALID_INPUT;
}
strncpy(fen.data(), input.c_str(), fen.size());
fen[fen.size() - 1] = '\0';

// SECURE: Safe array access
std::array<int, 64> board;
int square = get_square();
if (square >= 0 && square < 64) {
    int piece = board[square];
}
```

---

### 2. **CWE-79: Cross-site Scripting (XSS)** (Score: 78.25)
**Category**: Input Validation  
**Description**: Injection of malicious scripts into web pages

**SiCE Relevance**: 
- ❌ **Not Applicable**: SiCE is a CLI application, not a web application
- XSS is irrelevant for desktop chess engines

**Status**: N/A

---

### 3. **CWE-89: SQL Injection** (Score: 75.03)
**Category**: Input Validation  
**Description**: Injection of malicious SQL queries

**SiCE Relevance**: 
- ❌ **Not Applicable**: SiCE does not use SQL databases
- No database interaction in the codebase

**Status**: N/A

---

### 4. **CWE-78: OS Command Injection** (Score: 73.33)
**Category**: Input Validation  
**Description**: Injection of malicious OS commands

**SiCE Relevance**: 
- ⚠️ **Low Risk**: SiCE does not execute OS commands based on user input
- However, file paths from user input could potentially be used in system calls

**Mitigations**:
- Validate all file paths (BookFile, SyzygyPath, PersonalityFile)
- Use absolute paths only, or sanitize relative paths
- Never pass user input directly to system() or exec()

**Tests**:
- `tests/validation/security/tests/input/test_file_path_validation.sh` (not written yet)

---

### 5. **CWE-787: Out-of-bounds Write** (Score: 72.67)
**Category**: Software Behavior  
**Description**: Writing data past the end or before the beginning of a buffer

**SiCE Relevance**: 
- ✅ **High Risk**: Transposition table, history heuristics, pawn hash table
- Hash table operations could write out of bounds
- Move stack operations

**Mitigations**:
- Bounds checking on all write operations
- Use of safe containers (std::vector, std::array)
- AddressSanitizer for runtime detection

**Tests**:
- `tests/validation/security/tests/memory/test_buffer_overflow.sh`
- `tests/validation/security/tests/static_analysis/run_sanitizers.sh`

---

### 6. **CWE-287: Improper Authentication** (Score: 71.93)
**Category**: Security Features  
**Description**: Missing or weak authentication

**SiCE Relevance**: 
- ❌ **Not Applicable**: SiCE is a chess engine, not an authentication system
- No user authentication required

**Status**: N/A

---

### 7. **CWE-476: NULL Pointer Dereference** (Score: 70.53)
**Category**: Software Behavior  
**Description**: Dereferencing a pointer that is null

**SiCE Relevance**: 
- ✅ **Critical Risk**: Very high risk in C++ code
- Move generation could return null
- Position operations could have null pointers
- Hash table lookups

**Mitigations**:
- Null checks before dereferencing
- Use of smart pointers where applicable
- Static analysis detection
- UndefinedBehaviorSanitizer

**Tests**:
- `tests/validation/security/tests/memory/test_null_pointer.sh`
- `tests/validation/security/tests/static_analysis/run_sanitizers.sh`

**Code Examples (Vulnerable)**:
```cpp
// VULNERABLE: No null check
Piece* piece = board->get_piece(square);
int type = piece->get_type(); // CRASH if piece is null!
```

**Code Examples (Secure)**:
```cpp
// SECURE: Null check
Piece* piece = board->get_piece(square);
if (piece != nullptr) {
    int type = piece->get_type();
}

// SECURE: Use smart pointers
std::unique_ptr<Piece> piece = board->get_piece(square);
if (piece) {
    int type = piece->get_type();
}
```

---

### 8. **CWE-20: Improper Input Validation** (Score: 69.63)
**Category**: Input Validation  
**Description**: The product does not validate or incorrectly validates input

**SiCE Relevance**: 
- ✅ **Critical Risk**: Primary attack surface for SiCE
- FEN string parsing
- UCI command parsing
- File path validation
- Move validation

**Mitigations**:
- Validate all external inputs
- Use allowlists for commands and parameters
- Reject invalid inputs with proper error messages
- Length checking on all string inputs

**Tests**:
- `tests/validation/security/tests/input/test_fen_validation.sh`
- `tests/validation/security/tests/input/test_uci_validation.sh` (not written yet)
- `tests/validation/security/tests/input/test_file_path_validation.sh` (not written yet)
- `fuzz_uci.cpp` (fuzzing)

---

### 9. **CWE-306: Missing Authentication for Critical Function** (Score: 69.27)
**Category**: Security Features  
**Description**: Missing authentication for functionality that requires a user identity

**SiCE Relevance**: 
- ❌ **Not Applicable**: No authentication required

**Status**: N/A

---

### 10. **CWE-119: Improper Restriction of Operations within the Bounds of a Memory Buffer** (Score: 68.91)
**Category**: Software Behavior  
**Description**: General buffer overflow category

**SiCE Relevance**: 
- ✅ **Critical Risk**: Covers all buffer-related issues
- Same mitigations as CWE-125 and CWE-787

**Tests**:
- All memory safety tests

---

### 11. **CWE-23: Relative Path Traversal** (Score: 68.29)
**Category**: Input Validation  
**Description**: Accessing files based on user-supplied input without proper validation

**SiCE Relevance**: 
- ✅ **Medium Risk**: File path manipulation
- Book file paths (MainBookFile, GuideBookFile)
- Personality file paths
- Syzygy table paths
- Debug log file paths

**Mitigations**:
- Normalize all file paths
- Reject paths containing `..` or absolute path components
- Use secure path resolution
- Restrict to allowed directories

**Tests**:
- `tests/validation/security/tests/input/test_file_path_validation.sh` (not written yet)

**Code Examples (Vulnerable)**:
```cpp
// VULNERABLE: Relative path traversal
std::string bookPath = userInput; // Could be "../../../etc/passwd"
FILE* file = fopen(bookPath.c_str(), "r"); // Opens arbitrary file!
```

**Code Examples (Secure)**:
```cpp
// SECURE: Path validation
#include <filesystem>
namespace fs = std::filesystem;

bool is_path_safe(const std::string& path) {
    // Check for path traversal attempts
    if (path.find("..") != std::string::npos) {
        return false;
    }
    
    // Resolve to absolute path
    fs::path abs_path = fs::absolute(path);
    
    // Check if path is within allowed directory
    fs::path allowed_dir = fs::canonical("/path/to/books");
    if (abs_path.string().find(allowed_dir.string()) != 0) {
        return false;
    }
    
    return true;
}
```

---

### 12. **CWE-352: Cross-Site Request Forgery (CSRF)** (Score: 67.80)
**Category**: Security Features  
**Description**: Tricking users into submitting unauthorized requests

**SiCE Relevance**: 
- ❌ **Not Applicable**: CLI application, no web interface

**Status**: N/A

---

### 13. **CWE-22: Improper Limitation of a Pathname to a Restricted Directory** (Score: 67.20)
**Category**: Input Validation  
**Description**: Path traversal allowing access to files outside intended directory

**SiCE Relevance**: 
- ✅ **Medium Risk**: Same as CWE-23
- Book files, personality files, Syzygy paths

**Mitigations**: Same as CWE-23

---

### 14. **CWE-434: Unrestricted Upload of File with Dangerous Type** (Score: 66.37)
**Category**: Input Validation  
**Description**: Uploading files of dangerous types

**SiCE Relevance**: 
- ⚠️ **Low Risk**: SiCE loads files but doesn't upload
- Book files, personality files could be malicious

**Mitigations**:
- Validate file magic numbers
- Check file extensions
- Limit file types to known formats (Polyglot .bin, .txt for profiles)

---

### 15. **CWE-190: Integer Overflow or Wraparound** (Score: 66.13)
**Category**: Numeric Errors  
**Description**: Integer values exceeding their maximum or minimum limits

**SiCE Relevance**: 
- ✅ **High Risk**: Very relevant for chess engines
- Move counting (could exceed int limits)
- Node counting in search (could wrap around)
- Material evaluation (piece values summing)
- Hash table size calculations
- Bitboard operations

**Mitigations**:
- Use appropriate integer types (uint64_t for node counts)
- Check for overflow before arithmetic operations
- Use compiler flags (-ftrapv for GCC/Clang)
- UndefinedBehaviorSanitizer for detection

**Tests**:
- `tests/validation/security/tests/integer/test_overflow.sh` (not written yet)
- `tests/validation/security/tests/static_analysis/run_sanitizers.sh`

**Code Examples (Vulnerable)**:
```cpp
// VULNERABLE: Integer overflow
int node_count = 0;
for (int i = 0; i < MAX_DEPTH; i++) {
    node_count += nodes_at_depth[i]; // Could overflow!
}
```

**Code Examples (Secure)**:
```cpp
// SECURE: Use larger type
uint64_t node_count = 0;
for (int i = 0; i < MAX_DEPTH; i++) {
    node_count += nodes_at_depth[i]; // Safe with uint64_t
}

// SECURE: Check for overflow
int a = get_value1();
int b = get_value2();
if (a > INT_MAX - b) {
    // Handle overflow
    return ERROR_OVERFLOW;
}
int sum = a + b;
```

---

### 16. **CWE-611: Improper Restriction of XML External Entity Reference** (Score: 65.73)
**Category**: Input Validation  
**Description**: XXE attacks in XML parsing

**SiCE Relevance**: 
- ❌ **Not Applicable**: SiCE does not parse XML

**Status**: N/A

---

### 17. **CWE-94: Improper Control of Generation of Code** (Score: 65.57)
**Category**: Software Behavior  
**Description**: Code generation vulnerabilities

**SiCE Relevance**: 
- ❌ **Not Applicable**: SiCE does not generate code

**Status**: N/A

---

### 18. **CWE-74: Improper Neutralization of Special Elements in Output Used by a Downstream Component** (Score: 65.50)
**Category**: Input Validation  
**Description**: Improper output encoding

**SiCE Relevance**: 
- ⚠️ **Low Risk**: Output to UCI interface
- UCI output should be properly formatted
- Log file output should be sanitized

**Mitigations**:
- Validate all output strings
- Escape special characters in UCI output
- Use safe formatting functions

---

### 19. **CWE-416: Use After Free** (Score: 65.07)
**Category**: Software Behavior  
**Description**: Using memory after it has been freed

**SiCE Relevance**: 
- ✅ **Critical Risk**: Very high risk in C++
- Transposition table entries
- Move list allocations
- Search stack operations

**Mitigations**:
- Set pointers to null after deletion
- Use smart pointers (std::unique_ptr, std::shared_ptr)
- Avoid manual memory management where possible
- AddressSanitizer for detection

**Tests**:
- `tests/validation/security/tests/memory/test_use_after_free.sh` (not written yet)
- `tests/validation/security/tests/static_analysis/run_sanitizers.sh`

**Code Examples (Vulnerable)**:
```cpp
// VULNERABLE: Use after free
Position* pos = new Position();
pos->initialize();
delete pos;
// pos is now dangling!
pos->make_move(move); // USE AFTER FREE!
```

**Code Examples (Secure)**:
```cpp
// SECURE: Set to null after delete
Position* pos = new Position();
pos->initialize();
delete pos;
pos = nullptr; // Now safe

// SECURE: Use smart pointers
std::unique_ptr<Position> pos = std::make_unique<Position>();
pos->initialize();
// Automatically deleted when out of scope
// Cannot use after free
```

---

### 20. **CWE-307: Improper Restriction of Excessive Authentication Attempts** (Score: 64.67)
**Category**: Security Features  
**Description**: Missing rate limiting on authentication

**SiCE Relevance**: 
- ❌ **Not Applicable**: No authentication

**Status**: N/A

---

### 21. **CWE-732: Incorrect Permission Assignment for Critical Resource** (Score: 64.50)
**Category**: Authorization  
**Description**: Assigning incorrect permissions to resources

**SiCE Relevance**: 
- ⚠️ **Low Risk**: File permissions
- Created files (hash files, log files) should have secure permissions

**Mitigations**:
- Set file permissions explicitly (0600 for sensitive files)
- Use umask to restrict default permissions

---

### 22. **CWE-425: Direct Request (Forced Browsing)** (Score: 64.20)
**Category**: Security Features  
**Description**: Accessing resources directly without authorization

**SiCE Relevance**: 
- ❌ **Not Applicable**: No web interface

**Status**: N/A

---

### 23. **CWE-379: Hardcoded Password** (Score: 63.67)
**Category**: Security Features  
**Description**: Passwords or secrets stored in source code

**SiCE Relevance**: 
- ✅ **Medium Risk**: Check for hardcoded credentials
- No passwords should be in source code
- API keys for online services (if enabled) should be config-based

**Mitigations**:
- Search source code for hardcoded secrets
- Use environment variables or config files for sensitive data

**Tests**:
- `tests/validation/security/tests/static_analysis/run_secret_scan.sh` (not written yet)

---

### 24. **CWE-191: Integer Underflow (Wrap or Wraparound)** (Score: 63.20)
**Category**: Numeric Errors  
**Description**: Integer values going below their minimum limit

**SiCE Relevance**: 
- ✅ **Medium Risk**: Similar to CWE-190
- Same mitigations apply

---

### 25. **CWE-362: Concurrent Execution using Shared Resource with Improper Synchronization** (Score: 62.80)
**Category**: Concurrency  
**Description**: Race conditions in concurrent code

**SiCE Relevance**: 
- ✅ **High Risk**: Critical for multi-threaded search
- Lazy SMP implementation
- Transposition table access
- History heuristics updates
- Killer moves updates

**Mitigations**:
- Use proper synchronization primitives (std::mutex, std::atomic)
- Implement lock-free data structures where appropriate
- Use thread-safe design patterns
- Test with ThreadSanitizer

**Tests**:
- `tests/validation/security/tests/concurrency/test_race_conditions.sh`
- `tests/validation/security/tests/concurrency/test_deadlocks.sh` (not written yet)
- `tests/validation/security/tests/static_analysis/run_sanitizers.sh`

**Code Examples (Vulnerable)**:
```cpp
// VULNERABLE: Race condition
std::vector<int> shared_data;

void thread_func() {
    // No synchronization!
    if (!shared_data.empty()) {
        int value = shared_data.back(); // RACE CONDITION!
        shared_data.pop_back();
    }
}
```

**Code Examples (Secure)**:
```cpp
// SECURE: Use mutex
std::vector<int> shared_data;
std::mutex data_mutex;

void thread_func() {
    std::lock_guard<std::mutex> lock(data_mutex);
    if (!shared_data.empty()) {
        int value = shared_data.back();
        shared_data.pop_back();
    }
}

// SECURE: Use atomic for simple types
std::atomic<int> node_count(0);

void increment_nodes() {
    node_count.fetch_add(1, std::memory_order_relaxed);
}
```

---

## SiCE-Specific CWE Top 25 Summary

| Rank | CWE ID | Name | SiCE Relevance | Priority | Tests |
|------|--------|------|----------------|----------|-------|
| 1 | CWE-125 | Out-of-bounds Read | ✅ High | Critical | MEM-001, INP-001 |
| 2 | CWE-79 | XSS | ❌ N/A | None | - |
| 3 | CWE-89 | SQL Injection | ❌ N/A | None | - |
| 4 | CWE-78 | OS Command Injection | ⚠️ Low | Low | FS-001 |
| 5 | CWE-787 | Out-of-bounds Write | ✅ High | Critical | MEM-001 |
| 6 | CWE-287 | Improper Authentication | ❌ N/A | None | - |
| 7 | CWE-476 | NULL Pointer Dereference | ✅ Critical | Critical | MEM-004 |
| 8 | CWE-20 | Improper Input Validation | ✅ Critical | Critical | INP-001, INP-002 |
| 9 | CWE-306 | Missing Authentication | ❌ N/A | None | - |
| 10 | CWE-119 | Buffer Overflow | ✅ Critical | Critical | MEM-001, MEM-005 |
| 11 | CWE-23 | Relative Path Traversal | ✅ Medium | High | FS-001 |
| 12 | CWE-352 | CSRF | ❌ N/A | None | - |
| 13 | CWE-22 | Path Traversal | ✅ Medium | High | FS-001 |
| 14 | CWE-434 | Unrestricted File Upload | ⚠️ Low | Low | FS-002 |
| 15 | CWE-190 | Integer Overflow | ✅ High | Critical | INT-001 |
| 16 | CWE-611 | XXE | ❌ N/A | None | - |
| 17 | CWE-94 | Code Generation | ❌ N/A | None | - |
| 18 | CWE-74 | Output Encoding | ⚠️ Low | Low | - |
| 19 | CWE-416 | Use After Free | ✅ Critical | Critical | MEM-003 |
| 20 | CWE-307 | Missing Rate Limiting | ❌ N/A | None | - |
| 21 | CWE-732 | Permission Assignment | ⚠️ Low | Low | FS-002 |
| 22 | CWE-425 | Forced Browsing | ❌ N/A | None | - |
| 23 | CWE-379 | Hardcoded Password | ✅ Medium | High | ERR-003 |
| 24 | CWE-191 | Integer Underflow | ✅ Medium | High | INT-002 |
| 25 | CWE-362 | Race Condition | ✅ High | Critical | CON-001 |

## Priority Implementation

### Phase 1: Critical (Must Pass)
1. **CWE-125**: Out-of-bounds Read
2. **CWE-787**: Out-of-bounds Write
3. **CWE-476**: NULL Pointer Dereference
4. **CWE-20**: Improper Input Validation
5. **CWE-119**: Buffer Overflow
6. **CWE-416**: Use After Free
7. **CWE-190**: Integer Overflow
8. **CWE-362**: Race Condition

### Phase 2: High (Should Pass)
1. **CWE-23/CWE-22**: Path Traversal
2. **CWE-191**: Integer Underflow
3. **CWE-379**: Hardcoded Password
4. **CWE-78**: OS Command Injection

### Phase 3: Medium (Recommended)
1. **CWE-434**: File Upload Validation
2. **CWE-732**: File Permissions

## Test Coverage Metrics

- **Total CWE Top 25**: 25 weaknesses
- **Applicable to SiCE**: 16 weaknesses (64%)
- **Not Applicable**: 9 weaknesses (36%)
- **Critical Priority**: 8 weaknesses
- **High Priority**: 4 weaknesses
- **Medium Priority**: 4 weaknesses

## References

- [CWE/SANS Top 25](https://cwe.mitre.org/top25/)
- [CWE List](https://cwe.mitre.org/data/index.html)
- [MITRE CWE Dictionary](https://cwe.mitre.org/data/xml/cwec_v4.12.xml.zip)
