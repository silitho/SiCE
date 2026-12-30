# SiCE – classical UCI chess engine (C++17, GPL-3)
# Third-party code (pinned, see THIRD_PARTY.md):
#   include/chess-library/  chess-library (Disservin, MIT), header-only
#   external/fathom/        Fathom (MIT), Syzygy probing, compiled as C++
cmake_minimum_required(VERSION 3.16)
project(SiCE VERSION 0.3.81 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

# CPU target: native (default), apple-silicon, x86-64-avx2, generic
set(SICE_ARCH "native" CACHE STRING "CPU target")
set_property(CACHE SICE_ARCH PROPERTY STRINGS native apple-silicon x86-64-avx2 generic)

set(SICE_ARCH_FLAGS "")
if(MSVC)
  if(SICE_ARCH STREQUAL "native" OR SICE_ARCH STREQUAL "x86-64-avx2")
    set(SICE_ARCH_FLAGS /arch:AVX2)
  elseif(SICE_ARCH STREQUAL "apple-silicon")
    message(FATAL_ERROR "SICE_ARCH=apple-silicon is not supported with MSVC")
  endif()
else()
  if(SICE_ARCH STREQUAL "native")
    set(SICE_ARCH_FLAGS -march=native)
  elseif(SICE_ARCH STREQUAL "apple-silicon")
    set(SICE_ARCH_FLAGS -mcpu=apple-m1)
  elseif(SICE_ARCH STREQUAL "x86-64-avx2")
    set(SICE_ARCH_FLAGS -march=x86-64-v3)
  endif()
endif()
if(NOT SICE_ARCH MATCHES "^(native|apple-silicon|x86-64-avx2|generic)$")
  message(FATAL_ERROR "Unknown SICE_ARCH '${SICE_ARCH}' (native|apple-silicon|x86-64-avx2|generic)")
endif()
message(STATUS "SiCE: SICE_ARCH=${SICE_ARCH} flags='${SICE_ARCH_FLAGS}'")

# Release optimisation as specified in the architecture
if(MSVC)
  set(SICE_RELEASE_FLAGS /O2)
else()
  set(SICE_RELEASE_FLAGS -O3)
endif()

# Windows: <windows.h> must not define min/max macros (they break std::min/std::max), and
# MSVC reads the sources as UTF-8 (chess symbols in the console board).
if(WIN32)
  add_compile_definitions(NOMINMAX)
endif()
if(MSVC)
  add_compile_options(/utf-8)
endif()

# Profile-guided optimisation (FR-106): GENERATE builds an instrumented binary whose `bench`
# run writes the profile to SICE_PGO_DIR, USE builds with that profile. tools/pgo-build.sh
# (target `profile-build`) runs all steps. GCC and Clang/AppleClang only.
set(SICE_PGO "OFF" CACHE STRING "Profile-guided optimisation: OFF, GENERATE or USE")
set_property(CACHE SICE_PGO PROPERTY STRINGS OFF GENERATE USE)
set(SICE_PGO_DIR "${CMAKE_BINARY_DIR}/pgo" CACHE PATH "Folder for the PGO profile data")
set(SICE_PGO_FLAGS "")
if(NOT SICE_PGO MATCHES "^(OFF|GENERATE|USE)$")
  message(FATAL_ERROR "Unknown SICE_PGO '${SICE_PGO}' (OFF|GENERATE|USE)")
endif()
if(NOT SICE_PGO STREQUAL "OFF")
  if(CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    if(SICE_PGO STREQUAL "GENERATE")
      set(SICE_PGO_FLAGS -fprofile-generate=${SICE_PGO_DIR})
    else()
      set(SICE_PGO_FLAGS -fprofile-use=${SICE_PGO_DIR} -fprofile-correction -Wno-missing-profile)
    endif()
  elseif(CMAKE_CXX_COMPILER_ID MATCHES "Clang")
    if(SICE_PGO STREQUAL "GENERATE")
      set(SICE_PGO_FLAGS -fprofile-instr-generate=${SICE_PGO_DIR}/sice-%p.profraw)
    else()
      if(NOT EXISTS "${SICE_PGO_DIR}/sice.profdata")
        message(FATAL_ERROR "SICE_PGO=USE: ${SICE_PGO_DIR}/sice.profdata not found (run tools/pgo-build.sh)")
      endif()
      set(SICE_PGO_FLAGS -fprofile-instr-use=${SICE_PGO_DIR}/sice.profdata
          -Wno-profile-instr-unprofiled -Wno-profile-instr-out-of-date)
    endif()
  else()
    message(FATAL_ERROR "SICE_PGO is supported with GCC and Clang only")
  endif()
  message(STATUS "SiCE: SICE_PGO=${SICE_PGO} dir='${SICE_PGO_DIR}'")
endif()

# Link-time optimisation: inlines across the engine, the core library and Fathom (about +4 %
# nps on Apple Silicon, bench node count unchanged). Release builds only; off with sanitizers.
option(SICE_LTO "Link-time optimisation (interprocedural) for Release builds" ON)
if(SICE_LTO)
  include(CheckIPOSupported)
  check_ipo_supported(RESULT SICE_IPO_OK OUTPUT SICE_IPO_MSG LANGUAGES CXX)
  if(SICE_IPO_OK)
    set(CMAKE_INTERPROCEDURAL_OPTIMIZATION_RELEASE ON)
    message(STATUS "SiCE: link-time optimisation enabled for Release builds")
  else()
    message(STATUS "SiCE: link-time optimisation not supported here: ${SICE_IPO_MSG}")
  endif()
endif()

set(THREADS_PREFER_PTHREAD_FLAG ON)
find_package(Threads REQUIRED)

# Shared settings for all SiCE targets
add_library(sice_options INTERFACE)
target_compile_options(sice_options INTERFACE
  ${SICE_ARCH_FLAGS}
  $<$<CONFIG:Release>:${SICE_RELEASE_FLAGS}>
  ${SICE_PGO_FLAGS})
target_link_options(sice_options INTERFACE ${SICE_PGO_FLAGS})
target_include_directories(sice_options INTERFACE ${CMAKE_CURRENT_SOURCE_DIR}/include)
target_link_libraries(sice_options INTERFACE Threads::Threads)

target_compile_definitions(sice_options INTERFACE SICE_VERSION="${PROJECT_VERSION}")

# Fathom (Syzygy). Compiled as C++ so that MSVC builds it as well.
add_library(fathom STATIC src/fathom.cpp)
target_include_directories(fathom PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/external/fathom)
target_link_libraries(fathom PRIVATE sice_options)

# Board wrapper, options and evaluation: shared by the engine and the tuner.
add_library(sice_core STATIC
  src/options.cpp
  src/output.cpp
  src/position.cpp
  src/evaluate.cpp
  src/params.cpp)
target_include_directories(sice_core PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/src)
target_link_libraries(sice_core PUBLIC sice_options)

# Engine
add_executable(sice
  src/main.cpp
  src/uci.cpp
  src/xboard.cpp
  src/taunt.cpp
  src/cli.cpp
  src/endgame.cpp
  src/explain.cpp
  src/hint.cpp
  src/openings.cpp
  src/pgngame.cpp
  src/movepick.cpp
  src/search.cpp
  src/nativethread.cpp
  src/matesolver.cpp
  src/mcts.cpp
  src/tt.cpp
  src/timeman.cpp
  src/profile_parser.cpp
  src/book.cpp
  src/booklearn.cpp
  src/gamelevel.cpp
  src/bookmaker.cpp
  src/annotate.cpp
  src/datagen.cpp
  src/fingerprint.cpp
  src/playerstyle.cpp
  src/pgnplayer.cpp
  src/style.cpp
  src/montecarlo.cpp
  src/poslearn.cpp
  src/syzygy.cpp
  src/bitbase.cpp
  src/sysmem.cpp
  src/textencoding.cpp
  src/tools.cpp)
target_link_libraries(sice PRIVATE sice_core fathom)
if(WIN32)
  target_link_libraries(sice PRIVATE advapi32)  # large pages: token privilege (FR-107)
  # EXT-102: the manifest makes paths with letters outside ASCII work.
  if(MSVC)
    target_sources(sice PRIVATE src/windows/sice.manifest)
  else()
    enable_language(RC)
    target_sources(sice PRIVATE src/windows/sice.rc)
  endif()
endif()

# SiCE looks for its personality profiles in profiles/ next to the program. A build outside the
# source folder gets a copy there after every build, so that build/sice finds them too.
if(NOT CMAKE_SOURCE_DIR STREQUAL CMAKE_BINARY_DIR AND EXISTS ${CMAKE_SOURCE_DIR}/profiles)
  add_custom_command(TARGET sice POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${CMAKE_SOURCE_DIR}/profiles $<TARGET_FILE_DIR:sice>/profiles
    COMMENT "Copying the personality profiles next to the program")
endif()

# Optional online services (ME-54): chessdb.cn opening database and Lichess tablebase API.
# Needs libcurl with TLS. Default OFF: the standard build has no network code.
option(SICE_ONLINE "Build the optional online book and online tablebase (needs libcurl)" OFF)
target_sources(sice PRIVATE src/online.cpp)
if(SICE_ONLINE)
  find_package(CURL REQUIRED)
  target_compile_definitions(sice PRIVATE SICE_ONLINE)
  target_link_libraries(sice PRIVATE CURL::libcurl)
  message(STATUS "SiCE: online services enabled (libcurl ${CURL_VERSION_STRING})")
endif()

# SPSA tuning build (FR-109): lists the tunable search constants as UCI options.
option(SICE_TUNE "List the tunable search constants as UCI options (for SPSA tuning)" OFF)
if(SICE_TUNE)
  target_compile_definitions(sice PRIVATE SICE_TUNE)
  message(STATUS "SiCE: tunable search constants listed as UCI options")
endif()

# Self-check of the move ordering (ME-313, SPEC EXT-05): every node compares the moves of the
# MovePicker with the legal moves; an error is reported and ends the program with exit code 1.
option(SICE_CHECK_MOVEPICKER "Check that the MovePicker delivers every move exactly once (slow)" OFF)
if(SICE_CHECK_MOVEPICKER)
  target_compile_definitions(sice PRIVATE SICE_CHECK_MOVEPICKER)
  message(STATUS "SiCE: MovePicker self-check enabled")
endif()

# Sanitizer build: -DSICE_SANITIZE=address|undefined|address,undefined|thread,
# or the switches USE_ADDRESS_SANITIZER, USE_UNDEFINED_SANITIZER, USE_THREAD_SANITIZER,
# USE_MEMORY_SANITIZER (MemorySanitizer needs clang on Linux).
set(SICE_SANITIZE "" CACHE STRING "Build with the given sanitizers (e.g. address,undefined)")
option(USE_ADDRESS_SANITIZER "Enable AddressSanitizer" OFF)
option(USE_UNDEFINED_SANITIZER "Enable UndefinedBehaviorSanitizer" OFF)
option(USE_THREAD_SANITIZER "Enable ThreadSanitizer" OFF)
option(USE_MEMORY_SANITIZER "Enable MemorySanitizer" OFF)
foreach(san address undefined thread memory)
  string(TOUPPER ${san} SAN_UPPER)
  if(USE_${SAN_UPPER}_SANITIZER)
    if(SICE_SANITIZE)
      set(SICE_SANITIZE "${SICE_SANITIZE},${san}")
    else()
      set(SICE_SANITIZE "${san}")
    endif()
  endif()
endforeach()
if(SICE_SANITIZE)
  if(SICE_SANITIZE MATCHES "memory" AND NOT (CMAKE_CXX_COMPILER_ID MATCHES "Clang" AND CMAKE_SYSTEM_NAME STREQUAL "Linux"))
    message(FATAL_ERROR "MemorySanitizer needs clang on Linux; it is not available with ${CMAKE_CXX_COMPILER_ID} on ${CMAKE_SYSTEM_NAME}")
  endif()
  # All engine code is instrumented: the core library, Fathom and the program itself.
  foreach(t sice_core fathom sice)
    target_compile_options(${t} PRIVATE -fsanitize=${SICE_SANITIZE} -fno-omit-frame-pointer -g)
    target_link_options(${t} PRIVATE -fsanitize=${SICE_SANITIZE})
    set_property(TARGET ${t} PROPERTY INTERPROCEDURAL_OPTIMIZATION_RELEASE OFF)
  endforeach()
  message(STATUS "SiCE: sanitizers enabled (${SICE_SANITIZE})")
endif()

# Offline Texel tuner (separate tool, not part of the engine binary)
add_executable(tuner
  tools/tuner/tuner.cpp)
target_link_libraries(tuner PRIVATE sice_core)

# `make profile-build` (FR-106): PGO build in <build>/build-pgo via tools/pgo-build.sh
if(NOT WIN32)
  add_custom_target(profile-build
    COMMAND sh ${CMAKE_CURRENT_SOURCE_DIR}/tools/pgo-build.sh ${CMAKE_BINARY_DIR}/build-pgo -DSICE_ARCH=${SICE_ARCH}
    WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
    USES_TERMINAL
    COMMENT "Profile-guided build (bench as training run)")
endif()
