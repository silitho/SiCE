// SiCE – search threads with a large stack. std::thread uses the system default stack size,
// which is only 512 KB for secondary threads on macOS and 1 MB on Windows. A search frame needs
// about 10 KB, so deep searches (up to MAX_PLY plies plus quiescence) would overflow it and the
// engine would crash. NativeThread runs a function on a thread with SEARCH_STACK bytes of stack.
#pragma once

#include <cstddef>
#include <cstdint>
#include <functional>
#include <memory>

namespace sice {

class NativeThread {
   public:
    static constexpr std::size_t SEARCH_STACK = 16 * 1024 * 1024;

    NativeThread() = default;
    // Starts the thread. If the system cannot create one, the function runs here at once.
    explicit NativeThread(std::function<void()> fn);
    NativeThread(NativeThread&& o) noexcept;
    NativeThread& operator=(NativeThread&& o) noexcept;
    NativeThread(const NativeThread&) = delete;
    NativeThread& operator=(const NativeThread&) = delete;
    ~NativeThread() { join(); }

    bool joinable() const { return started_; }
    void join();

   private:
    std::unique_ptr<std::function<void()>> fn_;
    std::uintptr_t handle_ = 0;  // pthread_t or Windows HANDLE
    bool started_ = false;
};

}  // namespace sice
