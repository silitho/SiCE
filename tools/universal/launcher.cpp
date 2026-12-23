// SiCE – entry point of the universal x86-64 program (FR-179), see tools/universal-build.sh.
//
// The program holds the whole engine twice: compiled for AVX2 (x86-64-v3) and for every x86-64
// processor. This file picks one of them at start. It is compiled for plain x86-64 and must not
// call engine code before the choice is made.
//
// The build script moves the global constructors of both engines into the sections sice_init_*,
// so that the C++ runtime does not run them: those of the AVX2 engine would crash an older
// processor before main. main runs the ones of the chosen engine only.
//
// Environment variable SICE_CPU=generic or SICE_CPU=x86-64-avx2 overrides the choice (tests,
// speed comparison); AVX2 is never used on a processor without it.
// `sice --cpu` prints the engine in use.
#include <cstdio>
#include <cstdlib>
#include <cstring>

int sice_main_avx2(int argc, char** argv);
int sice_main_generic(int argc, char** argv);

extern "C" {
using InitFn = void (*)(int, char**, char**);
extern InitFn __start_sice_init_avx2[];
extern InitFn __stop_sice_init_avx2[];
extern InitFn __start_sice_init_generic[];
extern InitFn __stop_sice_init_generic[];
}

namespace {

void construct(InitFn* begin, InitFn* end, int argc, char** argv, char** envp) {
#ifdef _WIN32
    // from .ctors: run from the last entry to the first
    while (end != begin) (*--end)(argc, argv, envp);
#else
    // from .init_array: run from the first entry to the last
    for (; begin != end; ++begin) (*begin)(argc, argv, envp);
#endif
}

bool useAvx2() {
    __builtin_cpu_init();
    if (!__builtin_cpu_supports("x86-64-v3")) return false;  // also checks the operating system
    const char* wanted = std::getenv("SICE_CPU");
    return wanted == nullptr || std::strcmp(wanted, "generic") != 0;
}

}  // namespace

int main(int argc, char** argv, char** envp) {
    const bool avx2 = useAvx2();
    if (argc == 2 && std::strcmp(argv[1], "--cpu") == 0) {
        std::puts(avx2 ? "x86-64-avx2" : "generic");
        return 0;
    }
    if (avx2) {
        construct(__start_sice_init_avx2, __stop_sice_init_avx2, argc, argv, envp);
        return sice_main_avx2(argc, argv);
    }
    construct(__start_sice_init_generic, __stop_sice_init_generic, argc, argv, envp);
    return sice_main_generic(argc, argv);
}
