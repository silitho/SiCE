// SiCE – large pages and NUMA thread binding (FR-107, SPEC EXT-20).
#include "sysmem.h"

#include <atomic>
#include <cstdlib>
#include <fstream>
#include <mutex>
#include <sstream>
#include <vector>

#if defined(_WIN32)
#ifndef NOMINMAX
#define NOMINMAX
#endif
#if !defined(_WIN32_WINNT) || _WIN32_WINNT < 0x0601
#undef _WIN32_WINNT
#define _WIN32_WINNT 0x0601  // Windows 7: GetNumaNodeProcessorMaskEx, SetThreadGroupAffinity
#endif
#include <windows.h>
#else
#include <pthread.h>
#include <sys/mman.h>
#if defined(__linux__)
#include <sched.h>
#endif
#endif

namespace sice::sysmem {

namespace {

std::atomic<bool> gBindAuto{true};

#if defined(__linux__)
constexpr std::size_t HUGE_PAGE = 2 * 1024 * 1024;

bool thpAvailable() {
    std::ifstream f("/sys/kernel/mm/transparent_hugepage/enabled");
    std::string s;
    std::getline(f, s);
    return !s.empty() && s.find("[never]") == std::string::npos;
}

// "0-3,8-11" -> {0,1,2,3,8,9,10,11}
std::vector<int> parseCpuList(const std::string& list) {
    std::vector<int> cpus;
    std::stringstream ss(list);
    std::string part;
    while (std::getline(ss, part, ',')) {
        if (part.empty()) continue;
        const auto dash = part.find('-');
        try {
            const int a = std::stoi(part.substr(0, dash));
            const int b = dash == std::string::npos ? a : std::stoi(part.substr(dash + 1));
            for (int c = a; c <= b; ++c) cpus.push_back(c);
        } catch (...) {
        }
    }
    return cpus;
}

struct Node {
    cpu_set_t set;
};
#elif defined(_WIN32)
struct Node {
    GROUP_AFFINITY affinity;
};
#else
struct Node {};
#endif

std::once_flag gNodesOnce;
std::vector<Node> gNodes;

void detectNodes() {
#if defined(__linux__)
    cpu_set_t allowed;
    CPU_ZERO(&allowed);
    if (sched_getaffinity(0, sizeof allowed, &allowed) != 0) return;
    std::ifstream online("/sys/devices/system/node/online");
    std::string onlineList;
    if (!online || !std::getline(online, onlineList)) return;
    for (int n : parseCpuList(onlineList)) {
        std::ifstream f("/sys/devices/system/node/node" + std::to_string(n) + "/cpulist");
        if (!f) continue;
        std::string list;
        std::getline(f, list);
        Node node;
        CPU_ZERO(&node.set);
        bool any = false;
        for (int c : parseCpuList(list))
            if (c >= 0 && c < CPU_SETSIZE && CPU_ISSET(c, &allowed)) {
                CPU_SET(c, &node.set);
                any = true;
            }
        if (any) gNodes.push_back(node);
    }
#elif defined(_WIN32)
    ULONG highest = 0;
    if (!GetNumaHighestNodeNumber(&highest)) return;
    for (USHORT n = 0; n <= highest; ++n) {
        Node node{};
        if (GetNumaNodeProcessorMaskEx(n, &node.affinity) && node.affinity.Mask != 0) gNodes.push_back(node);
    }
#endif
}

const std::vector<Node>& nodes() {
    std::call_once(gNodesOnce, detectNodes);
    return gNodes;
}

#if defined(_WIN32)
// Large pages on Windows need the SeLockMemoryPrivilege ("Lock pages in memory").
bool enableLockMemoryPrivilege() {
    HANDLE token = nullptr;
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, &token)) return false;
    TOKEN_PRIVILEGES tp{};
    bool ok = false;
    if (LookupPrivilegeValueA(nullptr, "SeLockMemoryPrivilege", &tp.Privileges[0].Luid)) {
        tp.PrivilegeCount = 1;
        tp.Privileges[0].Attributes = SE_PRIVILEGE_ENABLED;
        ok = AdjustTokenPrivileges(token, FALSE, &tp, 0, nullptr, nullptr) && GetLastError() == ERROR_SUCCESS;
    }
    CloseHandle(token);
    return ok;
}
#endif

}  // namespace

void* allocate(std::size_t bytes, bool largePages, bool* usedLarge) {
    if (usedLarge) *usedLarge = false;
    if (bytes == 0) bytes = 64;
#if defined(_WIN32)
    if (largePages) {
        const SIZE_T page = GetLargePageMinimum();
        if (page > 0 && enableLockMemoryPrivilege()) {
            const SIZE_T size = (bytes + page - 1) / page * page;
            if (void* p = VirtualAlloc(nullptr, size, MEM_RESERVE | MEM_COMMIT | MEM_LARGE_PAGES, PAGE_READWRITE)) {
                if (usedLarge) *usedLarge = true;
                return p;
            }
        }
    }
    return VirtualAlloc(nullptr, bytes, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE);
#elif defined(__APPLE__)
    // Not malloc: it keeps large freed blocks resident, so an old table would still count (NFR-06).
    (void)largePages;
    void* p = mmap(nullptr, bytes, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
    return p == MAP_FAILED ? nullptr : p;
#else
    std::size_t align = 64;
#if defined(__linux__)
    const bool thp = largePages && bytes >= HUGE_PAGE && thpAvailable();
    if (thp) {
        align = HUGE_PAGE;
        bytes = (bytes + HUGE_PAGE - 1) / HUGE_PAGE * HUGE_PAGE;
    }
#endif
    void* p = nullptr;
    if (posix_memalign(&p, align, bytes) != 0) return nullptr;
#if defined(__linux__) && defined(MADV_HUGEPAGE)
    if (thp && madvise(p, bytes, MADV_HUGEPAGE) == 0 && usedLarge) *usedLarge = true;
#else
    (void)largePages;
#endif
    return p;
#endif
}

void release(void* p, std::size_t bytes) {
    if (!p) return;
#if defined(__APPLE__)
    munmap(p, bytes == 0 ? 64 : bytes);
#elif defined(_WIN32)
    (void)bytes;
    VirtualFree(p, 0, MEM_RELEASE);
#else
    (void)bytes;
    std::free(p);
#endif
}

void useUtf8Console() {
#if defined(_WIN32)
    SetConsoleOutputCP(CP_UTF8);
#endif
}

int numaNodes() {
    const auto& n = nodes();
    return n.empty() ? 1 : static_cast<int>(n.size());
}

void setNumaPolicy(const std::string& policy) { gBindAuto.store(policy != "none"); }

bool bindingActive() { return gBindAuto.load() && numaNodes() > 1; }

void bindThread(int index) {
    if (!bindingActive()) return;
    const auto& n = nodes();
    const Node& node = n[static_cast<std::size_t>(index) % n.size()];
#if defined(__linux__)
    pthread_setaffinity_np(pthread_self(), sizeof(cpu_set_t), &node.set);
#elif defined(_WIN32)
    SetThreadGroupAffinity(GetCurrentThread(), &node.affinity, nullptr);
#else
    (void)node;
#endif
}

}  // namespace sice::sysmem
