// SiCE – search threads with a large stack (see nativethread.h).
#include "nativethread.h"

#include <utility>

#if defined(_WIN32)
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#else
#include <pthread.h>
#endif

namespace sice {

namespace {
#if defined(_WIN32)
DWORD WINAPI entry(LPVOID p) {
    (*static_cast<std::function<void()>*>(p))();
    return 0;
}
#else
void* entry(void* p) {
    (*static_cast<std::function<void()>*>(p))();
    return nullptr;
}
static_assert(sizeof(pthread_t) <= sizeof(std::uintptr_t), "pthread_t must fit into uintptr_t");
#endif
}  // namespace

NativeThread::NativeThread(std::function<void()> fn) : fn_(std::make_unique<std::function<void()>>(std::move(fn))) {
#if defined(_WIN32)
    HANDLE h = CreateThread(nullptr, SEARCH_STACK, &entry, fn_.get(), STACK_SIZE_PARAM_IS_A_RESERVATION, nullptr);
    started_ = h != nullptr;
    handle_ = reinterpret_cast<std::uintptr_t>(h);
#else
    pthread_attr_t attr;
    pthread_attr_init(&attr);
    pthread_attr_setstacksize(&attr, SEARCH_STACK);
    pthread_t t{};
    started_ = pthread_create(&t, &attr, &entry, fn_.get()) == 0;
    pthread_attr_destroy(&attr);
    handle_ = (std::uintptr_t)t;
#endif
    if (!started_) (*fn_)();  // no thread available: do the work here, never lose it
}

NativeThread::NativeThread(NativeThread&& o) noexcept { *this = std::move(o); }

NativeThread& NativeThread::operator=(NativeThread&& o) noexcept {
    if (this != &o) {
        join();
        fn_ = std::move(o.fn_);
        handle_ = o.handle_;
        started_ = o.started_;
        o.started_ = false;
        o.handle_ = 0;
    }
    return *this;
}

void NativeThread::join() {
    if (!started_) return;
#if defined(_WIN32)
    HANDLE h = reinterpret_cast<HANDLE>(handle_);
    WaitForSingleObject(h, INFINITE);
    CloseHandle(h);
#else
    pthread_join((pthread_t)handle_, nullptr);
#endif
    started_ = false;
    handle_ = 0;
}

}  // namespace sice
