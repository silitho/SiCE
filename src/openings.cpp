// SiCE – tools: names of the openings with their ECO codes (ME-357, SPEC EXT-97). The list comes
// from Lichess (CC0) and is part of the program, see tools/openings/make_openings.py.
#include "openings.h"

#include <sstream>
#include <unordered_map>

namespace sice {

namespace {

const Opening OPENINGS[] = {
#include "openings_data.h"
};

// Position key -> opening. Built at the first use by playing the moves of the list once.
const std::unordered_map<Key, const Opening*>& openingMap() {
    static const std::unordered_map<Key, const Opening*> map = [] {
        std::unordered_map<Key, const Opening*> m;
        for (const Opening& o : OPENINGS) {
            Position p;
            p.setStartpos();
            std::istringstream moves(o.moves);
            bool ok = true;
            for (std::string san; ok && moves >> san;) {
                const Move move = p.parseSan(san);
                ok = move != Move::NO_MOVE;
                if (ok) p.makeMove(move);
            }
            if (ok) m.emplace(p.key(), &o);
        }
        return m;
    }();
    return map;
}

}  // namespace

const Opening* openingAt(const Position& pos) {
    if (pos.chess960()) return nullptr;
    const auto it = openingMap().find(pos.key());
    return it == openingMap().end() ? nullptr : it->second;
}

const Opening* openingOfGame(const Position& pos) {
    Position p = pos;
    const std::vector<Move> moves = pos.history();
    for (auto it = moves.rbegin();; ++it) {
        if (const Opening* o = openingAt(p)) return o;
        if (it == moves.rend()) return nullptr;
        p.unmakeMove(*it);
    }
}

}  // namespace sice
