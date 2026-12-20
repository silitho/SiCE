// Optional online services (ME-54, SPEC EXT-08): chessdb.cn opening database and the
// Lichess tablebase API. Only compiled with network support when CMake option SICE_ONLINE
// is ON; otherwise available() is false and every query returns "no answer".
#pragma once

#include <string>

namespace sice::online {

// True if this binary was built with SICE_ONLINE=ON.
bool available();

struct Answer {
    bool ok = false;         // a usable move was returned
    std::string move;        // UCI move as sent by the service (checked by the caller)
    std::string category;    // tablebase: win, draw, loss, cursed-win, blessed-loss, ...
    int dtz = 0;             // tablebase: distance to zeroing (0 if not given)
};

// chessdb.cn "querybest" for a FEN. Returns ok only for an opening or tablebase move.
Answer bookMove(const std::string& fen);

// Lichess tablebase (standard chess, up to 7 pieces) for a FEN: best move and its result.
Answer tablebase(const std::string& fen);

// Timeout per request in milliseconds (default 1000).
void setTimeoutMs(long ms);

}  // namespace sice::online
