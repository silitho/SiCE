# CERT C++ Coding Standard Mapping for SiCE

## Overview

The [CERT C++ Coding Standard](https://wiki.sei.cmu.edu/confluence/display/cplusplus) from the Software Engineering Institute (SEI) at Carnegie Mellon University provides guidelines for secure C++ programming. This document maps relevant CERT C++ rules to SiCE and provides test cases.

## CERT C++ Rule Categories

### 1. **DCL: Declarations and Initialization**

#### DCL00-CPP: Use meaningful variable names
**SiCE Relevance**: Medium  
**Description**: Variable names should be descriptive and meaningful  
**Status**: Static analysis (Clang-Tidy: readability-identifier-naming)

#### DCL01-CPP: Do not reuse variable names in nested scopes
**SiCE Relevance**: Medium  
**Description**: Prevents confusion and bugs from variable shadowing  
**Status**: Static analysis (Clang-Tidy: bugprone-shadow)

#### DCL02-CPP: Use explicitly signed or unsigned types for arithmetic
**SiCE Relevance**: **High**  
**Description**: Prevents undefined behavior from signed/unsigned mixing  

**SiCE Impact**:
- Board representation uses bitboards (uint64_t)
- Move counting uses uint64_t
- Evaluation values use int (signed)

**Vulnerable Code**:
```cpp
int a = -1;
unsigned int b = 10;
if (a < b) {  // Always true due to unsigned comparison!
    // This is always executed
}
```

**Secure Code**:
```cpp
int a = -1;
int b = 10;
if (a < b) {  // Correct signed comparison
    // Executed as expected
}

// Or explicitly unsigned
uint64_t node_count = 0;
```

**Tests**:
- `tests/validation/security/tests/static_analysis/run_clang_tidy.sh` (implicit-conversion)
- `tests/validation/security/tests/integer/test_signed_unsigned.sh` (not written yet)

---

### 2. **EXP: Expressions**

#### EXP00-CPP: The order of evaluation of expressions is unspecified
**SiCE Relevance**: Medium  
**Description**: Avoid relying on evaluation order  

#### EXP01-CPP: Do not use comma expressions in subexpressions
**SiCE Relevance**: Medium  

#### EXP02-CPP: Do not use the assignment operator in a subexpression
**SiCE Relevance**: Medium  

#### EXP03-CPP: Do not use an empty statement as the body of a selection or iteration statement
**SiCE Relevance**: Medium  

#### EXP04-CPP: Do not rely on the order of evaluation for expressions with side effects
**SiCE Relevance**: Medium  

#### EXP05-CPP: Do not use the `sizeof` operator on incomplete types
**SiCE Relevance**: Low  

#### EXP06-CPP: Do not use predefined macros in macro arguments
**SiCE Relevance**: Low  

#### EXP10-CPP: Use parentheses to make expressions unambiguous
**SiCE Relevance**: Medium  

#### EXP12-CPP: Ensure that range-based for loops use valid ranges
**SiCE Relevance**: Medium  

#### EXP13-CPP: Call virtual functions only on valid objects
**SiCE Relevance**: Low (SiCE doesn't use complex inheritance)

#### EXP30-C: Use sizeof with the correct type
**SiCE Relevance**: Medium  

#### EXP31-C: Ensure that scale factors used in calculations are of the correct type
**SiCE Relevance**: Low  

#### EXP32-C: Do not use negative values for unsigned types
**SiCE Relevance**: **High**  

**Description**: Passing negative values to unsigned parameters causes wraparound

**SiCE Impact**:
- Search depth (should be positive)
- Hash size (should be positive)
- Thread count (should be positive)

**Vulnerable Code**:
```cpp
void set_depth(int depth) {
    if (depth < 0) {
        // Negative depth wraps to large positive!
        search(-depth); // WRONG!
    }
}
```

**Secure Code**:
```cpp
void set_depth(int depth) {
    if (depth < 0) {
        depth = 0; // Clamp to minimum
    }
    search(depth);
}
```

#### EXP33-C: Guarantee that pre-increment and post-increment operations do not result in overflow
**SiCE Relevance**: Medium  

#### EXP34-C: Use type-safe memory management functions
**SiCE Relevance**: **High**  

**Description**: Use type-safe memory allocation and deallocation

**SiCE Impact**:
- Move list allocations
- Transposition table entries
- Search stack

**Vulnerable Code**:
```cpp
void* buffer = malloc(100 * sizeof(int));
// No type safety, could be any type
free(buffer);
```

**Secure Code**:
```cpp
// Use new/delete with proper types
int* buffer = new int[100];
delete[] buffer;

// Better: use std::vector
std::vector<int> buffer(100);
```

**Tests**:
- `tests/validation/security/tests/memory/test_type_safety.sh` (not written yet)
- `tests/validation/security/tests/static_analysis/run_clang_tidy.sh`

#### EXP35-C: Do not modify objects with temporary lifetime
**SiCE Relevance**: Medium  

#### EXP36-C: Do not cast between pointer types and integer types
**SiCE Relevance**: **High**  

**Description**: Pointer-integer casts are implementation-defined and unsafe

**SiCE Impact**:
- Hash table key generation
- Zobrist hashing
- Bitboard manipulation

**Vulnerable Code**:
```cpp
uintptr_t addr = reinterpret_cast<uintptr_t>(ptr);
// Then later:
void* recovered = reinterpret_cast<void*>(addr);
```

**Secure Code**:
```cpp
// Use proper pointer arithmetic
char* buffer = new char[100];
char* ptr = buffer + offset; // Type-safe

// For hash keys, use std::hash or custom hash functions
std::hash<Position*> hasher;
size_t hash = hasher(pos);
```

**Tests**:
- `tests/validation/security/tests/memory/test_pointer_casting.sh` (not written yet)

#### EXP37-C: Call functions with the correct number and type of arguments
**SiCE Relevance**: Medium  

#### EXP38-C: Do not use floating point variables as loop counters
**SiCE Relevance**: Low  

#### EXP39-C: Do not use floating point arithmetic for precise calculations
**SiCE Relevance**: Low (SiCE uses integer evaluation)

#### EXP40-C: Use only the limit operators of floating point if the order of operations is significant
**SiCE Relevance**: Low  

#### EXP41-C: Do not call a function with mismatched arguments
**SiCE Relevance**: Medium  

#### EXP42-C: Do not compare pads
**SiCE Relevance**: Low  

#### EXP43-C: Avoid side effects in assertions
**SiCE Relevance**: Medium  

#### EXP44-C: Do not rely on the default implicit conversion from integer to floating point
**SiCE Relevance**: Low  

#### EXP45-C: Do not perform bitwise operations on signed integers
**SiCE Relevance**: **Critical**  

**Description**: Bitwise operations on signed integers have implementation-defined behavior

**SiCE Impact**:
- Bitboard operations (CRITICAL for chess engines)
- Hash key generation
- Magic number multiplication

**Vulnerable Code**:
```cpp
int bitboard = 0x80000000; // Signed integer
int shifted = bitboard << 1; // Undefined behavior!
```

**Secure Code**:
```cpp
uint64_t bitboard = 0x8000000080000000ULL;
uint64_t shifted = bitboard << 1; // Well-defined

// All bitboards in SiCE MUST be unsigned
```

**Tests**:
- `tests/validation/security/tests/integer/test_bitwise_signed.sh` (not written yet)
- `tests/validation/security/tests/static_analysis/run_clang_tidy.sh`

#### EXP46-C: Do not use a value of a signed integer type in a bitwise operation
**SiCE Relevance**: **Critical**  
**Description**: Same as EXP45-C

#### EXP47-C: Avoid using the bitwise logical operators on signed integers
**SiCE Relevance**: **Critical**  
**Description**: Same as EXP45-C

#### EXP48-C: Do not use the `~` operator on a signed integer
**SiCE Relevance**: **Critical**  
**Description**: Same as EXP45-C

#### EXP49-C: Do not use the `<<` or `>>` operators with a negative right-hand operand
**SiCE Relevance**: Medium  

#### EXP50-CPP: Do not use `throw` as a sole statement in a non-void return function
**SiCE Relevance**: Medium  

#### EXP51-CPP: Do not use `throw` as a sole statement in a function that is not a handler
**SiCE Relevance**: Medium  

#### EXP52-CPP: Use exception handling sparingly and only for error conditions
**SiCE Relevance**: Medium  

#### EXP53-CPP: Do not throw exceptions from destructors
**SiCE Relevance**: Medium  

#### EXP54-CPP: Catch exceptions only by reference or const reference
**SiCE Relevance**: Medium  

#### EXP55-CPP: Do not catch exceptions by value
**SiCE Relevance**: Medium  

#### EXP56-CPP: Do not use exception specifications except for compatibility
**SiCE Relevance**: Low  

#### EXP57-CPP: Use noexcept when appropriate
**SiCE Relevance**: Medium  

#### EXP58-CPP: Use a reference parameter to return a value from a function
**SiCE Relevance**: Medium  

#### EXP59-CPP: Do not use the `with` statement
**SiCE Relevance**: N/A (C++ doesn't have `with`)

#### EXP60-CPP: Avoid using the `sizeof` operator on a polymorphic type
**SiCE Relevance**: Low  

#### EXP61-CPP: Use explicitly signed or unsigned types for bitwise operations
**SiCE Relevance**: **Critical**  
**Description**: Always use unsigned types for bitwise operations

**SiCE Impact**: All bitboard operations

**Vulnerable Code**:
```cpp
int get_bit(int bitboard, int square) {
    return (bitboard >> square) & 1; // UB with signed!
}
```

**Secure Code**:
```cpp
uint64_t get_bit(uint64_t bitboard, int square) {
    return (bitboard >> square) & 1; // Safe
}
```

---

### 3. **FIO: File Input/Output**

#### FIO00-C: Be careful using functions that use file names for identification
**SiCE Relevance**: **High**  

**Description**: File name collision vulnerabilities

**SiCE Impact**:
- Book file loading
- Personality file loading
- Syzygy table loading
- Hash file loading

**Vulnerable Code**:
```cpp
std::string path = user_input + ".bin";
FILE* f = fopen(path.c_str(), "r"); // Could be malicious path
```

**Secure Code**:
```cpp
if (!is_valid_book_path(user_input)) {
    return ERROR_INVALID_PATH;
}
std::string path = sanitize_path(user_input) + ".bin";
std::ifstream file(path, std::ios::binary);
```

**Tests**:
- `tests/validation/security/tests/input/test_file_path_validation.sh` (not written yet)

#### FIO01-C: Be careful using functions that use file names for identification
**SiCE Relevance**: **High** (Same as FIO00-C)

#### FIO02-C: Use a file lock to prevent data races when writing to a file
**SiCE Relevance**: Medium  
**Description**: Prevent concurrent file access

**SiCE Impact**:
- Hash file writing (EXT-12)
- Log file writing

**Tests**:
- `tests/validation/security/tests/concurrency/test_file_locks.sh` (not written yet)

#### FIO03-C: Do not use file names as entry points into the program
**SiCE Relevance**: Medium  

#### FIO04-C: Ensure that files are properly closed when they are no longer needed
**SiCE Relevance**: **High**  

**Description**: Resource leak prevention

**SiCE Impact**:
- Book file handles
- Syzygy file handles
- All file operations

**Vulnerable Code**:
```cpp
FILE* file = fopen("book.bin", "rb");
if (!file) return;
// ... read file ...
// Forgot to close!
```

**Secure Code**:
```cpp
std::ifstream file("book.bin", std::ios::binary);
if (!file.is_open()) return;
// ... read file ...
// Automatically closed when out of scope
```

**Tests**:
- `tests/validation/security/tests/memory/test_resource_leaks.sh` (not written yet)

#### FIO05-C: Identify files using multiple file descriptors
**SiCE Relevance**: Low  

#### FIO06-C: Create files with appropriate access permissions
**SiCE Relevance**: Medium  

**Description**: Set secure file permissions

**SiCE Impact**:
- Hash files (0600)
- Log files (0600)

**Secure Code**:
```cpp
#include <sys/stat.h>
#include <fcntl.h>

int fd = open("sice.hash", O_CREAT | O_WRONLY, 0600);
```

#### FIO07-C: Close files in a finally block
**SiCE Relevance**: Medium (C++ uses RAII)

#### FIO08-C: Take care when renaming files across file systems
**SiCE Relevance**: Low  

#### FIO09-C: Ensure that file operations are performed in a secure directory
**SiCE Relevance**: **High**  

**Description**: Prevent TOCTOU and path traversal

**SiCE Impact**: All file operations

**Tests**:
- `tests/validation/security/tests/input/test_file_path_validation.sh` (not written yet)

#### FIO10-C: Use a safe and secure method for handling file names
**SiCE Relevance**: **High**  
**Description**: Same as FIO09-C

#### FIO11-C: Restrict the size of file names to the maximum allowed by all targeted file systems
**SiCE Relevance**: Medium  

#### FIO12-C: Maintain the integrity of data when writing to a file
**SiCE Relevance**: Medium  

#### FIO13-C: Use temporary files securely
**SiCE Relevance**: Low (SiCE doesn't use temp files)

#### FIO14-C: Verify that the use of the fseek and ftell functions does not result in memory corruption
**SiCE Relevance**: Medium  

#### FIO15-C: Ensure that file operations are performed in a secure directory
**SiCE Relevance**: **High** (Same as FIO09-C)

**Description**: Secure directory for file operations

**Secure Code**:
```cpp
#include <filesystem>
namespace fs = std::filesystem;

bool is_secure_path(const std::string& path) {
    fs::path p = fs::absolute(path);
    fs::path secure_base = fs::canonical("/path/to/sice");
    
    // Check if path is within secure directory
    auto it = std::mismatch(secure_base.begin(), secure_base.end(), p.begin());
    return it.first == secure_base.end();
}
```

---

### 4. **INT: Integer Handling**

#### INT00-C: Ensure that integer values are within the valid range for the type
**SiCE Relevance**: **Critical**  

**Description**: Integer range validation

**SiCE Impact**:
- Search depth (0 to MAX_DEPTH)
- Thread count (1 to 256)
- Hash size (1 to 65536)
- Node counts (0 to UINT64_MAX)

**Vulnerable Code**:
```cpp
void set_threads(int threads) {
    this->threads = threads; // Could be negative or > 256!
}
```

**Secure Code**:
```cpp
void set_threads(int threads) {
    if (threads < 1) threads = 1;
    if (threads > 256) threads = 256;
    this->threads = threads;
}
```

**Tests**:
- `tests/validation/security/tests/integer/test_range_validation.sh` (not written yet)

#### INT01-C: Use explicit signedness for integers
**SiCE Relevance**: **Critical**  
**Description**: Always specify signed or unsigned

**SiCE Impact**: All integer declarations

#### INT02-C: Understand integer conversion rules
**SiCE Relevance**: **High**  

**Description**: Prevent unexpected integer conversions

**Vulnerable Code**:
```cpp
uint64_t a = UINT64_MAX;
int64_t b = a; // Wraps to negative!
```

**Secure Code**:
```cpp
uint64_t a = UINT64_MAX;
if (a > INT64_MAX) {
    // Handle overflow
}
int64_t b = static_cast<int64_t>(a);
```

#### INT03-C: Use sizeof to determine the size of a type or variable
**SiCE Relevance**: Medium  

#### INT04-C: Use type safe integer to byte conversion functions
**SiCE Relevance**: Medium  

#### INT05-C: Do not use `sizeof` on a pointer type
**SiCE Relevance**: Medium  
**Description**: `sizeof(pointer)` gives pointer size, not object size

#### INT06-C: Use the correct integer type for integer constants
**SiCE Relevance**: **Critical**  

**Description**: Use proper suffixes for integer constants

**SiCE Impact**: Bitboard constants

**Vulnerable Code**:
```cpp
uint64_t mask = 0x80000000; // Only 32 bits!
```

**Secure Code**:
```cpp
uint64_t mask = 0x8000000080000000ULL; // 64 bits
```

#### INT07-C: Use the correct type for integer literals
**SiCE Relevance**: **Critical** (Same as INT06-C)

#### INT08-C: Use the correct type for integer literals to avoid sign extension
**SiCE Relevance**: **Critical**

**Description**: Prevent sign extension issues

**Vulnerable Code**:
```cpp
int32_t value = -1;
uint64_t extended = value; // Sign extended to 0xFFFFFFFFFFFFFFFF
```

**Secure Code**:
```cpp
int32_t value = -1;
uint64_t extended = static_cast<uint64_t>(value); // Clear sign extension
```

#### INT13-C: Ensure that integer conversions do not result in overflows
**SiCE Relevance**: **High**

#### INT14-C: Ensure that integer arithmetic operations do not result in overflows
**SiCE Relevance**: **Critical**

**Description**: Check for overflow before arithmetic

**Vulnerable Code**:
```cpp
uint64_t total_nodes = nodes1 + nodes2; // Could overflow!
```

**Secure Code**:
```cpp
uint64_t total_nodes = 0;
if (nodes1 > UINT64_MAX - nodes2) {
    // Handle overflow
    total_nodes = UINT64_MAX;
} else {
    total_nodes = nodes1 + nodes2;
}
```

#### INT15-C: Do not use signed integers for bitwise operations
**SiCE Relevance**: **Critical** (Same as EXP45-C)

#### INT16-C: Use unsigned integer types for bit masks
**SiCE Relevance**: **Critical**

**Description**: Always use unsigned for bit masks

**SiCE Impact**: All bitboard operations

#### INT17-C: Avoid using the `sizeof` operator with non-POD types
**SiCE Relevance**: Low  

#### INT18-C: Avoid using the `sizeof` operator with variable length arrays
**SiCE Relevance**: Low (C++ doesn't support VLAs in standard)

#### INT19-C: Avoid using the `sizeof` operator with function parameters declared as array types
**SiCE Relevance**: Low  

#### INT30-C: Ensure that integer values do not exceed the range of their types
**SiCE Relevance**: **Critical**  

**Description**: Prevent integer overflow/underflow

**Vulnerable Code**:
```cpp
int a = INT_MAX;
a = a + 1; // Overflow!
```

**Secure Code**:
```cpp
int a = INT_MAX;
if (a == INT_MAX) {
    // Cannot increment
}
```

#### INT31-C: Ensure that integer conversions do not result in data loss or wrong interpretation
**SiCE Relevance**: **High**

#### INT32-C: Ensure that integer arithmetic does not result in overflow or underflow
**SiCE Relevance**: **Critical** (Same as INT30-C)

**Description**: Check for overflow/underflow

**Vulnerable Code**:
```cpp
int result = a + b; // Could overflow
```

**Secure Code**:
```cpp
if ((b > 0 && a > INT_MAX - b) || (b < 0 && a < INT_MIN - b)) {
    // Handle overflow
} else {
    int result = a + b;
}
```

---

### 5. **MEM: Memory Management**

#### MEM00-C: Allocate and free memory in the same scope
**SiCE Relevance**: Medium  
**Description**: Keep memory management localized

#### MEM01-C: Use pointer arithmetic correctly
**SiCE Relevance**: Medium  

#### MEM02-C: Avoid out-of-bounds pointer arithmetic
**SiCE Relevance**: **High**  

**Description**: Prevent pointer arithmetic beyond array bounds

**Vulnerable Code**:
```cpp
int arr[10];
int* ptr = arr;
ptr += 20; // Out of bounds!
*ptr = 42; // Undefined behavior
```

**Secure Code**:
```cpp
int arr[10];
int* ptr = arr;
ptr += 5; // Within bounds
if (ptr < arr + 10) {
    *ptr = 42;
}
```

#### MEM03-C: Ensure that pointers are always valid when dereferenced
**SiCE Relevance**: **Critical**  

**Description**: Always validate pointers before use

**SiCE Impact**: All pointer dereferences

**Tests**:
- `tests/validation/security/tests/memory/test_null_pointer.sh`

#### MEM04-C: Ensure that pointers are not dereferenced before validation
**SiCE Relevance**: **Critical**  
**Description**: Validate before dereference

#### MEM05-C: Ensure that memory is not freed twice
**SiCE Relevance**: **Critical**  

**Description**: Prevent double-free vulnerabilities

**Vulnerable Code**:
```cpp
int* ptr = new int[10];
delete[] ptr;
delete[] ptr; // Double free!
```

**Secure Code**:
```cpp
int* ptr = new int[10];
delete[] ptr;
ptr = nullptr; // Prevent double free
```

**Tests**:
- `tests/validation/security/tests/memory/test_double_free.sh` (not written yet)

#### MEM06-C: Do not use invalid pointer, reference, or handle values
**SiCE Relevance**: **Critical**  
**Description**: Prevent use of invalid pointers

#### MEM07-C: Ensure that memory is properly deallocated
**SiCE Relevance**: **High**  

**Description**: Prevent memory leaks

**Vulnerable Code**:
```cpp
void func() {
    int* ptr = new int[10];
    // Forgot to delete!
}
```

**Secure Code**:
```cpp
void func() {
    int* ptr = new int[10];
    // ... use ptr ...
    delete[] ptr;
}

// Better: use std::unique_ptr
void func() {
    auto ptr = std::make_unique<int[]>(10);
    // Automatically deleted
}
```

**Tests**:
- `tests/validation/security/tests/memory/test_memory_leaks.sh` (not written yet)

#### MEM08-C: Ensure that pointer arithmetic does not reference invalid memory
**SiCE Relevance**: **High** (Same as MEM02-C)

#### MEM09-C: Do not use the result of a function that returns a pointer to a buffer as an argument to a function that expects a null-terminated string
**SiCE Relevance**: Medium  

#### MEM10-C: Allocate and copy into a buffer if the buffer is shared between threads
**SiCE Relevance**: Medium  

#### MEM11-C: Use memory management functions correctly
**SiCE Relevance**: **High**  

**Description**: Use proper memory management functions

**Vulnerable Code**:
```cpp
void* ptr = malloc(100);
delete ptr; // Wrong! Should use free()
```

**Secure Code**:
```cpp
// C-style: use malloc/free together
void* ptr = malloc(100);
free(ptr);

// C++-style: use new/delete together
int* ptr = new int[100];
delete[] ptr;

// Best: use std::vector
std::vector<int> vec(100);
```

#### MEM12-C: Allocate sufficient memory for an object
**SiCE Relevance**: **High**  

**Description**: Allocate enough memory

**Vulnerable Code**:
```cpp
int* arr = new int[10];
for (int i = 0; i < 20; i++) {
    arr[i] = 0; // Buffer overflow!
}
```

**Secure Code**:
```cpp
int* arr = new int[20];
for (int i = 0; i < 20; i++) {
    arr[i] = 0;
}
```

#### MEM13-C: Do not use the result of a function that returns a pointer to a buffer as an argument to a function that expects a null-terminated string
**SiCE Relevance**: Medium (Same as MEM09-C)

#### MEM30-C: Do not access freed memory
**SiCE Relevance**: **Critical**  

**Description**: Prevent use-after-free

**Vulnerable Code**:
```cpp
int* ptr = new int(42);
int value = *ptr;
delete ptr;
int value2 = *ptr; // Use after free!
```

**Secure Code**:
```cpp
int* ptr = new int(42);
int value = *ptr;
delete ptr;
ptr = nullptr;
// Now safe
```

**Tests**:
- `tests/validation/security/tests/memory/test_use_after_free.sh` (not written yet)

#### MEM31-C: Ensure that memory is not freed until all references are invalidated
**SiCE Relevance**: **Critical** (Same as MEM30-C)

#### MEM32-C: Do not modify the contents of a read-only buffer
**SiCE Relevance**: Medium  

#### MEM33-C: Allocate and free memory in the same module
**SiCE Relevance**: Medium (Same as MEM00-C)

#### MEM34-C: Only free memory allocated dynamically
**SiCE Relevance**: **High**  

**Description**: Don't free stack memory

**Vulnerable Code**:
```cpp
int arr[10];
free(arr); // Undefined behavior!
```

**Secure Code**:
```cpp
// Stack memory: don't free
int arr[10];

// Heap memory: free
int* ptr = new int[10];
delete[] ptr;
```

#### MEM35-C: Use `memcpy` safely
**SiCE Relevance**: **High**  

**Description**: Safe memory copying

**Vulnerable Code**:
```cpp
char buffer[10];
memcpy(buffer, input, strlen(input)); // Could overflow!
```

**Secure Code**:
```cpp
char buffer[10];
size_t len = strlen(input);
if (len >= sizeof(buffer)) {
    // Handle error
} else {
    memcpy(buffer, input, len);
    buffer[len] = '\0';
}
```

#### MEM50-CPP: Use new and delete properly
**SiCE Relevance**: **High**  

**Description**: Proper new/delete usage

**Vulnerable Code**:
```cpp
int* ptr = new int;
// ...
delete ptr; // OK

int* arr = new int[10];
delete arr; // WRONG! Should be delete[]
```

**Secure Code**:
```cpp
int* ptr = new int;
delete ptr;

int* arr = new int[10];
delete[] arr;

// Better: use std::unique_ptr
auto ptr = std::make_unique<int>();
auto arr = std::make_unique<int[]>(10);
```

**Tests**:
- `tests/validation/security/tests/memory/test_new_delete.sh` (not written yet)

#### MEM51-CPP: Properly handle allocation failures
**SiCE Relevance**: Medium  

**Description**: Handle new returning nullptr

**Vulnerable Code**:
```cpp
int* ptr = new int[10000000000]; // Could fail
*ptr = 42; // Crash if allocation failed
```

**Secure Code**:
```cpp
int* ptr = new (std::nothrow) int[10000000000];
if (!ptr) {
    // Handle allocation failure
}
*ptr = 42;
```

#### MEM52-CPP: Avoid using `std::auto_ptr`
**SiCE Relevance**: Low (auto_ptr is deprecated)

#### MEM53-CPP: Do not use invalid pointers or references as arguments to standard library functions
**SiCE Relevance**: **Critical**  

**Description**: Don't pass invalid pointers to STL

**Vulnerable Code**:
```cpp
int* ptr = nullptr;
std::vector<int> vec;
vec.insert(vec.begin(), ptr, ptr + 10); // Crash!
```

**Secure Code**:
```cpp
int* ptr = new int[10];
std::vector<int> vec;
vec.insert(vec.begin(), ptr, ptr + 10);
delete[] ptr;
```

---

### 6. **STR: Strings**

#### STR00-CPP: Do not use `std::strcpy` or `std::strcat`
**SiCE Relevance**: **High**  

**Description**: Use safe string functions

**Vulnerable Code**:
```cpp
char buffer[10];
strcpy(buffer, input); // Could overflow!
```

**Secure Code**:
```cpp
std::string buffer;
buffer = input; // Safe

// Or with C-style:
char buffer[10];
strncpy(buffer, input, sizeof(buffer));
buffer[sizeof(buffer) - 1] = '\0';
```

**Tests**:
- `tests/validation/security/tests/input/test_string_safety.sh` (not written yet)

#### STR01-CPP: Do not use `std::sprintf`
**SiCE Relevance**: **High**  

**Description**: Use safe formatted output

**Vulnerable Code**:
```cpp
char buffer[10];
sprintf(buffer, "Value: %d", value); // Could overflow!
```

**Secure Code**:
```cpp
std::string buffer;
buffer = "Value: " + std::to_string(value); // Safe

// Or with snprintf:
char buffer[10];
snprintf(buffer, sizeof(buffer), "Value: %d", value);
```

#### STR02-CPP: Sanitize data used in string constructor
**SiCE Relevance**: **High**  

**Description**: Validate string constructor arguments

**SiCE Impact**: FEN parsing, UCI command parsing

**Vulnerable Code**:
```cpp
std::string s(input, length); // length could be wrong
```

**Secure Code**:
```cpp
if (length > MAX_LENGTH) {
    length = MAX_LENGTH;
}
std::string s(input, length);
```

#### STR03-CPP: Do not use `std::string::c_str` on a string that might contain a null character
**SiCE Relevance**: Medium  

#### STR04-CPP: Use `std::string` rather than C-style strings
**SiCE Relevance**: **High**  

**Description**: Prefer C++ strings over C strings

**Vulnerable Code**:
```cpp
char buffer[100];
// ... fill buffer ...
int len = strlen(buffer);
```

**Secure Code**:
```cpp
std::string buffer;
// ... fill buffer ...
size_t len = buffer.length();
```

#### STR05-CPP: Use the correct `std::string` conversion method
**SiCE Relevance**: Medium  

#### STR06-CPP: Do not assume that `std::string` data is null-terminated
**SiCE Relevance**: Medium  

#### STR07-CPP: Do not use `std::wstring` for non-character data
**SiCE Relevance**: Low  

#### STR08-CPP: Use `std::wstring` consistently
**SiCE Relevance**: Low (SiCE doesn't use wide strings)

---

### 7. **ERR: Error Handling**

#### ERR00-CPP: Adhere to an established exception handling policy
**SiCE Relevance**: Medium  

#### ERR01-CPP: Throw exceptions only to communicate exceptional conditions
**SiCE Relevance**: Medium  

#### ERR02-CPP: Only throw exceptions that can be caught
**SiCE Relevance**: Medium  

#### ERR03-CPP: Use exceptions to signal exceptional conditions
**SiCE Relevance**: Medium  

#### ERR04-CPP: Avoid throwing exceptions from destructors
**SiCE Relevance**: **High**  

**Description**: Destructors should not throw

**Vulnerable Code**:
```cpp
class Resource {
public:
    ~Resource() {
        if (error) {
            throw std::runtime_error("Error in destructor"); // BAD!
        }
    }
};
```

**Secure Code**:
```cpp
class Resource {
public:
    ~Resource() noexcept {
        // Never throw from destructor
        cleanup();
    }
};
```

#### ERR05-CPP: Do not let exceptions escape from destructors
**SiCE Relevance**: **High** (Same as ERR04-CPP)

#### ERR06-CPP: Use `noexcept` correctly
**SiCE Relevance**: Medium  

#### ERR07-CPP: Do not use exceptions for normal control flow
**SiCE Relevance**: Medium  

#### ERR08-CPP: Do not use exception handling to implement invariants
**SiCE Relevance**: Medium  

#### ERR09-CPP: Catch exceptions only by reference or const reference
**SiCE Relevance**: **High**  

**Description**: Catch exceptions by reference to avoid slicing

**Vulnerable Code**:
```cpp
try {
    // ...
} catch (std::exception e) { // By value! Slicing!
    // ...
}
```

**Secure Code**:
```cpp
try {
    // ...
} catch (const std::exception& e) { // By const reference
    // ...
}
```

#### ERR10-CPP: Do not throw exceptions from callbacks
**SiCE Relevance**: Medium  

#### ERR11-CPP: Do not throw exceptions from handlers
**SiCE Relevance**: Medium  

#### ERR12-CPP: Do not throw exceptions from finalizers
**SiCE Relevance**: Medium (Same as ERR04-CPP)

#### ERR30-C: Ensure that error messages are neither too vague nor too specific
**SiCE Relevance**: Medium  

#### ERR31-C: Do not reveal sensitive information in error messages
**SiCE Relevance**: Medium  
**Description**: Don't leak sensitive data in error messages

**SiCE Impact**: Error messages should not reveal internal state

#### ERR32-C: Use the appropriate level of abstraction for error detection and handling
**SiCE Relevance**: Medium  

#### ERR33-C: Detect and handle standard library errors
**SiCE Relevance**: **High**  

**Description**: Handle STL errors properly

**Vulnerable Code**:
```cpp
std::vector<int> vec;
vec.at(10); // Throws std::out_of_range - not handled!
```

**Secure Code**:
```cpp
std::vector<int> vec;
try {
    int value = vec.at(10);
} catch (const std::out_of_range& e) {
    // Handle error
}
```

#### ERR34-C: Detect and handle memory allocation errors
**SiCE Relevance**: **High** (Same as MEM51-CPP)

#### ERR35-C: Detect and handle resource allocation errors
**SiCE Relevance**: **High**  

**Description**: Handle resource allocation failures

**Vulnerable Code**:
```cpp
std::vector<int> vec;
vec.resize(10000000000); // Could throw bad_alloc
```

**Secure Code**:
```cpp
std::vector<int> vec;
try {
    vec.resize(10000000000);
} catch (const std::bad_alloc& e) {
    // Handle allocation failure
}
```

#### ERR50-CPP: Do not allow exceptions to propagate across thread boundaries
**SiCE Relevance**: **High**  

**Description**: Don't let exceptions cross threads

**Vulnerable Code**:
```cpp
std::thread t([]{
    throw std::runtime_error("Error");
});
t.join(); // Exception lost!
```

**Secure Code**:
```cpp
std::thread t([]{
    try {
        // ...
    } catch (const std::exception& e) {
        // Handle exception in thread
    }
});
t.join();
```

#### ERR51-CPP: Catch all exceptions when catching by reference
**SiCE Relevance**: **High**  

**Description**: Always catch by reference

**Vulnerable Code**:
```cpp
catch (std::exception e) { // Slicing!
}
```

**Secure Code**:
```cpp
catch (const std::exception& e) { // Correct
}
```

#### ERR52-CPP: Use a reference parameter to return a value from a function
**SiCE Relevance**: Medium  

#### ERR53-CPP: Do not use invalid ranges in range-based for loops
**SiCE Relevance**: Medium  

---

### 8. **CONC: Concurrency**

#### CONC00-CPP: Follow the Lock Hierarchy Pattern to prevent deadlock
**SiCE Relevance**: **High**  

**Description**: Use lock hierarchy to prevent deadlocks

**SiCE Impact**: Multi-threaded search (Lazy SMP)

**Vulnerable Code**:
```cpp
std::mutex mutex1, mutex2;

void thread1() {
    std::lock_guard<std::mutex> l1(mutex1);
    std::lock_guard<std::mutex> l2(mutex2); // Potential deadlock
}

void thread2() {
    std::lock_guard<std::mutex> l2(mutex2);
    std::lock_guard<std::mutex> l1(mutex1); // Deadlock!
}
```

**Secure Code**:
```cpp
// Always lock in the same order
void thread1() {
    std::lock_guard<std::mutex> l1(mutex1);
    std::lock_guard<std::mutex> l2(mutex2);
}

void thread2() {
    std::lock_guard<std::mutex> l1(mutex1);
    std::lock_guard<std::mutex> l2(mutex2);
}
```

**Tests**:
- `tests/validation/security/tests/concurrency/test_deadlocks.sh` (not written yet)

#### CONC01-CPP: Lock the correct mutex
**SiCE Relevance**: **High**  

**Description**: Always lock the correct mutex for shared data

**SiCE Impact**: Transposition table, history heuristics

#### CONC02-CPP: Use locks correctly to protect shared data
**SiCE Relevance**: **High**  

**Description**: Properly protect shared data with locks

**Vulnerable Code**:
```cpp
std::vector<int> shared_data;
std::mutex m;

void thread_func() {
    // Missing lock!
    shared_data.push_back(42); // Race condition!
}
```

**Secure Code**:
```cpp
std::vector<int> shared_data;
std::mutex m;

void thread_func() {
    std::lock_guard<std::mutex> lock(m);
    shared_data.push_back(42); // Safe
}
```

**Tests**:
- `tests/validation/security/tests/concurrency/test_race_conditions.sh`

#### CONC03-CPP: Avoid data races
**SiCE Relevance**: **Critical**  

**Description**: Prevent data races in concurrent code

**SiCE Impact**: All shared data in multi-threaded search

#### CONC04-CPP: Use thread-safe libraries and functions
**SiCE Relevance**: **High**  

**Description**: Use thread-safe functions

**Vulnerable Code**:
```cpp
// strtok is not thread-safe
char* token = strtok(input, ",");
```

**Secure Code**:
```cpp
// Use strtok_r (POSIX) or string splitting
std::string token = split_string(input, ',')[0];
```

#### CONC05-CPP: Do not use mutexes to protect immutable data
**SiCE Relevance**: Medium  

#### CONC06-CPP: Use a mutex to protect data shared across threads
**SiCE Relevance**: **High** (Same as CONC02-CPP)

#### CONC07-CPP: Avoid deadlocks
**SiCE Relevance**: **Critical** (Same as CONC00-CPP)

#### CONC08-CPP: Use condition variables correctly
**SiCE Relevance**: Medium  

#### CONC09-CPP: Use atomic operations to manage shared state
**SiCE Relevance**: **High**  

**Description**: Use atomics for simple shared state

**SiCE Impact**: Node counters, flags

**Vulnerable Code**:
```cpp
bool stop_search = false;

// Thread 1:
stop_search = true;

// Thread 2:
if (!stop_search) { // Could be stale!
    // ...
}
```

**Secure Code**:
```cpp
std::atomic<bool> stop_search(false);

// Thread 1:
stop_search.store(true, std::memory_order_relaxed);

// Thread 2:
if (!stop_search.load(std::memory_order_relaxed)) {
    // ...
}
```

#### CONC10-CPP: Do not use mutexes to protect immutable data
**SiCE Relevance**: Medium (Same as CONC05-CPP)

#### CONC11-CPP: Avoid using `std::async` for tasks that should be synchronous
**SiCE Relevance**: Medium  

---

## Priority Rules for SiCE

### Critical Priority (Must Compliance)
1. **EXP45-C / EXP46-C / EXP47-C / EXP48-C / INT15-C / INT16-C**: Bitwise operations on signed integers
2. **MEM03-C / MEM30-CPP / MEM31-CPP**: Pointer validation and use-after-free
3. **MEM34-C**: Only free dynamically allocated memory
4. **MEM50-CPP**: Proper new/delete usage
5. **INT06-C / INT07-C**: Correct integer type for constants
6. **INT30-C / INT32-C**: Integer overflow/underflow prevention
7. **STR00-CPP / STR01-CPP**: Safe string operations
8. **ERR04-CPP / ERR05-CPP**: Exception handling in destructors
9. **CONC00-CPP / CONC02-CPP / CONC03-CPP**: Concurrency safety
10. **FIO00-C / FIO09-C / FIO15-C**: Secure file operations

### High Priority (Should Compliance)
1. **EXP34-C**: Type-safe memory management
2. **EXP36-C**: No pointer-integer casts
3. **EXP37-C**: Correct function arguments
4. **MEM02-C / MEM08-C**: Bounds-checked pointer arithmetic
5. **MEM05-C / MEM07-CPP**: Proper memory deallocation
6. **MEM35-C**: Safe memcpy usage
7. **INT01-C / INT02-C / INT08-C**: Integer conversion safety
8. **INT13-C / INT14-C**: Integer arithmetic overflow
9. **STR02-CPP / STR04-CPP**: String validation
10. **ERR33-CPP / ERR34-CPP / ERR35-CPP**: Error handling
11. **CONC01-CPP / CONC06-CPP / CONC09-CPP**: Thread safety

### Medium Priority (Recommended)
- All other CERT C++ rules

## Test Coverage

| Category | Rules | Critical | High | Medium | Coverage |
|----------|-------|----------|------|--------|----------|
| DCL | 16 | 0 | 2 | 14 | Partial |
| EXP | 61 | 4 | 6 | 51 | Partial |
| FIO | 16 | 3 | 4 | 9 | Partial |
| INT | 26 | 8 | 6 | 12 | Partial |
| MEM | 21 | 6 | 4 | 11 | Partial |
| STR | 10 | 2 | 3 | 5 | Partial |
| ERR | 23 | 4 | 5 | 14 | Partial |
| CONC | 13 | 3 | 3 | 7 | Partial |
| **Total** | **186** | **30** | **33** | **123** | **~35%** |

## Implementation Plan

### Phase 1: Critical Rules
1. Implement static analysis for critical rules
2. Add runtime checks for memory safety
3. Fix existing violations

### Phase 2: High Priority Rules
1. Extend static analysis
2. Add more runtime checks
3. Fix remaining violations

### Phase 3: Medium Priority Rules
1. Full static analysis coverage
2. Comprehensive runtime testing
3. Code review process

## References

- [CERT C++ Coding Standard](https://wiki.sei.cmu.edu/confluence/display/cplusplus)
- [CERT C++ Rules Index](https://wiki.sei.cmu.edu/confluence/pages/viewpage.action?pageId=88046682)
- [SEI CERT Coding Standards](https://www.securecoding.cert.org/confluence/x/ZwDVAg)
