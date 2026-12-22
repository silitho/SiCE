// SiCE – layer 1/4: time management (FR-30, FR-31, FR-32, FR-34).
#pragma once

#include <chrono>
#include <cstdint>

namespace sice {

using TimePoint = std::int64_t;  // milliseconds

inline TimePoint nowMs() {
    return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch())
        .count();
}

struct TimeLimits {
    bool active = false;     // a clock (wtime/btime or movetime) limits this search
    bool fromClock = false;  // wtime/btime based (soft limit may end the search early)
    TimePoint optimum = 0;   // soft limit (target time)
    TimePoint maximum = 0;   // hard limit
};

// Computes the soft and hard limit for one move.
//  time/inc: remaining time and increment of the side to move, movestogo 0 = sudden death,
//  movetime > 0 = fixed time per move, overhead = "Move Overhead", slowMover = "SlowMover" in percent,
//  minThinking = "Minimum Thinking Time" (FR-97): lower bound of both limits with a clock.
TimeLimits computeTimeLimits(TimePoint time, TimePoint inc, int movestogo, TimePoint movetime, TimePoint overhead,
                             int slowMover, bool clockGiven, TimePoint minThinking = 0);

// Time trouble (FR-169, SPEC EXT-73) in percent: 0 with a reserve of at least 30 s, rising linearly
// to 100 with none. The reserve is the remaining time plus ten increments; with fewer than 30 moves
// to go the remaining time counts 30 / movestogo times.
int timeTrouble(TimePoint time, TimePoint inc, int movestogo);

}  // namespace sice
