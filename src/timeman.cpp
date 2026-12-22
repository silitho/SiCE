// SiCE – time management.
#include "timeman.h"

#include <algorithm>

namespace sice {

namespace feature {
constexpr bool BulletCorrection = true;  // FR-35: reserve with little time left
}

// Below this remaining time (ms) the bullet correction (FR-35, SPEC EXT-39) applies.
constexpr TimePoint BULLET_TIME = 1500;

TimeLimits computeTimeLimits(TimePoint time, TimePoint inc, int movestogo, TimePoint movetime, TimePoint overhead,
                             int slowMover, bool clockGiven, TimePoint minThinking) {
    TimeLimits tl;
    if (movetime > 0) {
        // Fixed time per move: use it fully minus a small safety margin for the output.
        tl.active = true;
        const TimePoint margin = std::min<TimePoint>({overhead, movetime / 20, 20});
        tl.optimum = tl.maximum = std::max<TimePoint>(1, movetime - margin);
        return tl;
    }
    if (!clockGiven) return tl;

    tl.active = true;
    tl.fromClock = true;
    const TimePoint available = std::max<TimePoint>(1, time - overhead);
    const int mtg = movestogo > 0 ? std::min(movestogo, 50) : 30;

    // Soft limit: an equal share of the remaining time plus most of the increment.
    TimePoint optimum = available / mtg + (movestogo == 1 ? 0 : inc * 3 / 4);
    optimum = optimum * std::max(10, slowMover) / 100;

    // Hard limit: at most 1/5 of the remaining time plus increment (with movestogo 1 all of it),
    // never more than remaining time minus Move Overhead (SPEC TIM-02).
    TimePoint maximum = movestogo == 1 ? available : time / 5 + inc;
    maximum = std::min(maximum, available);
    // With movestogo the hard limit stays below twice the equal share (SPEC TIM-03 allows up to
    // 2x), leaving room for output and GUI latency (ME-79).
    if (movestogo > 1)
        maximum = std::min(maximum, std::max<TimePoint>(optimum * 7 / 4, available * 7 / (4 * movestogo)));

    // Bullet correction (FR-35): with little time left, process start-up, output and GUI latency
    // weigh more than in slow games. The soft limit shrinks linearly to 50 % at 0 ms remaining and
    // the hard limit is at most 1/8 of the remaining time plus half the increment. A higher
    // threshold (5 s) cost about 20 Elo at 6 s + 0.06 s, so it only applies in real time trouble.
    if (feature::BulletCorrection && movestogo != 1 && time < BULLET_TIME) {
        optimum = optimum * (50 + 50 * time / BULLET_TIME) / 100;
        maximum = std::min(maximum, time / 8 + inc / 2);
    }

    // Minimum Thinking Time (FR-97): never plan less, as far as the remaining time allows.
    maximum = std::max(maximum, std::min(minThinking, available));
    optimum = std::max(optimum, minThinking);

    tl.maximum = std::max<TimePoint>(1, maximum);
    tl.optimum = std::max<TimePoint>(1, std::min(optimum, tl.maximum));
    return tl;
}

int timeTrouble(TimePoint time, TimePoint inc, int movestogo) {
    constexpr TimePoint CALM = 30000;  // ms in reserve from which there is no time trouble
    TimePoint reserve = std::clamp<TimePoint>(time, 0, CALM);
    if (movestogo > 0 && movestogo < 30) reserve = reserve * 30 / movestogo;  // the clock is refilled soon
    reserve += 10 * std::clamp<TimePoint>(inc, 0, CALM);
    return reserve >= CALM ? 0 : static_cast<int>(100 * (CALM - reserve) / CALM);
}

}  // namespace sice
