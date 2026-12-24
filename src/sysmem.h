// SiCE – platform support for large machines (FR-107, SPEC EXT-20): large pages for the
// transposition table and binding of search threads to NUMA nodes.
#pragma once

#include <cstddef>
#include <string>

namespace sice::sysmem {

// Allocates `bytes` aligned to at least 64 bytes. With `largePages` it asks the operating
// system for large pages: Linux transparent huge pages (2 MB alignment, madvise), Windows
// large pages (needs the "Lock pages in memory" right), elsewhere normal pages.
// `usedLarge` tells whether large pages were granted. Returns nullptr if out of memory.
void* allocate(std::size_t bytes, bool largePages, bool* usedLarge);
// `bytes` must be the size passed to allocate().
void release(void* p, std::size_t bytes);

// NUMA nodes with processors available to this process (1 on systems without NUMA, macOS).
int numaNodes();

// NumaPolicy: "auto" binds search threads to NUMA nodes when there is more than one,
// "none" never binds.
void setNumaPolicy(const std::string& policy);
bool bindingActive();

// Binds the calling thread to NUMA node (index % numaNodes()) if binding is active.
void bindThread(int index);

// Windows: the console shows the output as UTF-8 (umlauts). Elsewhere nothing to do.
void useUtf8Console();

}  // namespace sice::sysmem
