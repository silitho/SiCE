// SiCE – layer 1: Taunting (FR-82, SPEC EXT-42).
#include "taunt.h"

#include <vector>

namespace sice {

namespace {

using Texts = std::vector<const char*>;

const Texts generic = {"Let's see what you make of this.", "Your move.", "I have a plan. Probably.",
                       "Every move counts.", "Chess is a long game.", "Interesting position, isn't it?"};
const Texts capture = {"Thank you, I'll take that.", "One piece fewer to worry about.", "Mine now.",
                       "Material is material.", "That one was loose."};
const Texts crushing = {"This is going very well for me.", "Maybe it is time to think about resigning?",
                        "The end is near.", "I'm enjoying this game a lot."};
const Texts winning = {"I like my position.", "Things are going my way.", "Victory is in sight.",
                       "You will need a miracle now."};
const Texts advantage = {"I'm a little better here.", "Slowly but surely.", "The pressure is building.",
                         "My pieces are working well."};
const Texts smallPlus = {"Slightly better for me, I think.", "A small edge is still an edge.",
                         "Patience will tell."};
const Texts balance = {"All square.", "Nobody is ahead yet.", "A balanced fight.", "Still anybody's game."};
const Texts smallMinus = {"Hmm, not ideal.", "I need to be careful here.", "You are pressing a little."};
const Texts disadvantage = {"You are playing well.", "I don't like where this is going.",
                            "Time to find some resources.", "I'm under some pressure."};
const Texts losing = {"This doesn't look good for me.", "Well played so far.", "I'm still looking for a trick.",
                      "Not my best game."};
const Texts opponentBlunder = {"That was generous of you.", "Are you sure about that move?",
                               "I didn't expect that gift.", "That changes everything."};
const Texts ownBlunder = {"Did I really miss that?", "That was not part of my plan.", "Nicely found.",
                          "I must have overlooked something."};
const Texts escape = {"Back in the game!", "That feels much better.", "The balance is restored."};
const Texts gaining = {"Things are looking up.", "My position is improving.", "Now we're talking."};

const char* pick(const Texts& t, std::uint64_t seed) {
    seed ^= seed >> 33;
    seed *= 0xff51afd7ed558ccdULL;
    seed ^= seed >> 33;
    return t[seed % t.size()];
}

}  // namespace

std::string tauntText(int score, int previous, bool capture_, std::uint64_t seed) {
    if (previous == TAUNT_NO_PREVIOUS) return pick(generic, seed);  // first move of the game
    {
        const int delta = score - previous;
        if (delta > 200) return pick(opponentBlunder, seed);
        if (delta < -200) return pick(ownBlunder, seed);
        const bool smallGain = delta > 30 && delta < 60;
        if (smallGain && score > -15 && score < 15) return pick(escape, seed);
        if (smallGain && score > 50 && score <= 100) return pick(gaining, seed);
    }
    if (capture_) return pick(capture, seed);
    if (score > 300) return pick(crushing, seed);
    if (score > 100) return pick(winning, seed);
    if (score > 50) return pick(advantage, seed);
    if (score >= 15) return pick(smallPlus, seed);
    if (score > -15) return pick(balance, seed);
    if (score >= -50) return pick(smallMinus, seed);
    if (score >= -100) return pick(disadvantage, seed);
    return pick(losing, seed);
}

}  // namespace sice
