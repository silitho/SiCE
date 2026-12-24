// SiCE – entry point of the browser build (WebAssembly, ME-386). Replaces src/main.cpp.
// JavaScript calls these functions from a Web Worker; the engine prints through std::cout, which
// Emscripten hands to Module.print line by line. There is one thread: a search runs inside the
// call to sice_command and returns when its bestmove is printed, so "go infinite" must not be used.
#include <emscripten/emscripten.h>

#include <memory>
#include <string>

#include "bitbase.h"
#include "profile_parser.h"
#include "uci.h"

namespace {
std::unique_ptr<sice::Engine> engine;
}  // namespace

extern "C" {

EMSCRIPTEN_KEEPALIVE void sice_init() {
    sice::setExecutablePath("/sice");  // the profiles are embedded in /profiles
    engine = std::make_unique<sice::Engine>();
    // The bitbases are computed by a background thread, which the browser build does not have.
    // Computed during a move they would block it for about a minute.
    sice::bitbase::setEnabled(false);
}

EMSCRIPTEN_KEEPALIVE void sice_command(const char* line) { engine->uciCommand(line); }

// Explains one move of the current position (console command "why").
EMSCRIPTEN_KEEPALIVE void sice_why(const char* move) { engine->cmdWhy({"why", move}); }

// One stage of a hint for the current position (console command "hint"): "1" theme, "2" piece, "3" move.
// The first stage searches, the next ones for the same position use its result.
EMSCRIPTEN_KEEPALIVE void sice_hint(const char* stage) { engine->cmdHint({"hint", stage}); }

// The current position as JSON: FEN, side to move, check, result ("*" while the game goes on),
// and the legal moves as {"e2e4":"e4", ...}. The page needs no chess rules of its own.
EMSCRIPTEN_KEEPALIVE const char* sice_state() {
    static std::string json;
    const sice::Position& p = engine->position();
    json = "{\"fen\":\"" + p.fen() + "\",\"white\":" + (p.sideToMove() == sice::Color::WHITE ? "true" : "false") +
           ",\"check\":" + (p.inCheck() ? "true" : "false") + ",\"result\":\"" + sice::pgnResult(p) + "\",\"moves\":{";
    sice::Movelist moves;
    p.legalMoves(moves);
    bool first = true;
    for (const sice::Move m : moves) {
        json += (first ? "\"" : ",\"") + p.toUci(m) + "\":\"" + p.toSan(m) + "\"";
        first = false;
    }
    json += "}}";
    return json.c_str();
}

}  // extern "C"
