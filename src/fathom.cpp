// Builds Fathom (external/fathom, unmodified) as C++ so that Clang, GCC and MSVC
// compile the same sources without per-compiler language switches.
#include "tbprobe.c"

// Number of WDL tables found by the last tb_init (for "info string syzygy: ...").
int sice_tb_num_wdl() { return numWdl; }
