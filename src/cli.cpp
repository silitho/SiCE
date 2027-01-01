// SiCE – layer 1: console mode for playing without a GUI (SPEC section 15, FR-73).
#include <algorithm>
#include <cstdio>
#include <random>
#include <sstream>

#include "bitbase.h"
#include "endgame.h"
#include "explain.h"
#include "hint.h"
#include "openings.h"
#include "options.h"
#include "output.h"
#include "uci.h"

namespace sice {

Language answerLanguage() {
    return options.getString("Language") == "German" ? Language::German : Language::English;
}

namespace {

const char* unicodePiece(Piece p) {
    static const char* sym[12] = {"\u2659", "\u2658", "\u2657", "\u2656", "\u2655", "\u2654",
                                  "\u265F", "\u265E", "\u265D", "\u265C", "\u265B", "\u265A"};
    const int idx = static_cast<int>(p.internal());
    return (idx >= 0 && idx < 12) ? sym[idx] : ".";
}

}  // namespace

void Engine::cmdPrint(bool flipped, bool unicode) {
    const auto& b = pos_.board();
    for (int r = 7; r >= 0; --r) {
        const int rank = flipped ? 7 - r : r;
        std::string row = std::to_string(rank + 1);
        for (int f = 0; f < 8; ++f) {
            const int file = flipped ? 7 - f : f;
            const Piece p = b.at(Square(static_cast<Square::underlying>(rank * 8 + file)));
            row += ' ';
            if (p == Piece::NONE) row += '.';
            else if (unicode) row += unicodePiece(p);
            else row += static_cast<std::string>(p);
        }
        out::line(row);
    }
    out::line(flipped ? "  h g f e d c b a" : "  a b c d e f g h");
    out::line("Fen: " + pos_.fen());
    char key[17];
    std::snprintf(key, sizeof(key), "%016llx", static_cast<unsigned long long>(pos_.polyglotKey()));
    out::line(std::string("Key: ") + key);
    out::line(std::string("Side to move: ") + (pos_.sideToMove() == Color::WHITE ? "white" : "black"));
}

namespace {

// Returns the game result text if the game is over, else an empty string.
std::string gameResult(const Position& pos, Language lang = Language::English) {
    const bool de = lang == Language::German;
    if (!pos.hasLegalMove()) {
        if (pos.inCheck())
            return pos.sideToMove() == Color::WHITE
                       ? (de ? "Ergebnis: 0-1 (Schwarz setzt matt)" : "Result: 0-1 (Black mates)")
                       : (de ? "Ergebnis: 1-0 (Weiß setzt matt)" : "Result: 1-0 (White mates)");
        return de ? "Ergebnis: 1/2-1/2 (Patt)" : "Result: 1/2-1/2 (stalemate)";
    }
    if (pos.isFiftyMoveDraw()) return de ? "Ergebnis: 1/2-1/2 (50-Züge-Regel)" : "Result: 1/2-1/2 (50-move rule)";
    if (pos.isInsufficientMaterial())
        return de ? "Ergebnis: 1/2-1/2 (zu wenig Material)" : "Result: 1/2-1/2 (insufficient material)";
    if (pos.isRepetition(2))
        return de ? "Ergebnis: 1/2-1/2 (dreifache Stellungswiederholung)" : "Result: 1/2-1/2 (threefold repetition)";
    return {};
}

}  // namespace

// Console state lives in static storage of this translation unit (one engine per process).
namespace console {
bool force = false;
Color engineColor = Color::BLACK;
bool flipped = false;
bool unicode = false;
int levelDepth = 0;        // > 0: fixed depth
TimePoint levelMs = 3000;  // time per move otherwise
bool analyzing = false;    // FR-112: "analyze" runs until "exit"
int oddsContempt = 0;      // FR-123: extra contempt while SiCE gives odds
bool endgame = false;      // FR-163: endgame training, SiCE defends to the end
bool training = false;     // FR-133: report clearly weaker moves of the human
TimePoint trainMs = 1000;  // search time per check
int trainMargin = 100;     // loss in cp that counts as a mistake
bool trainPending = false; // a mistake was reported: "undo" or "continue"
std::string autosave;      // FR-142: every finished game is appended to this PGN file
const Opening* opening = nullptr;  // ME-357: the opening named last
bool autosaved = false;    // the current game was already written by autosave

// A result that is not on the board: resignation or an agreed draw. It ends with the next move.
struct Agreed {
    std::string result;  // "1-0", "0-1" or "1/2-1/2"; empty = none
    std::string fen;
    std::size_t plies = 0;
};
Agreed agreed;

// FR-175: the last hint, so that "hint 1", "hint 2" and "hint 3" speak about the same move.
struct Hint {
    Move move = Move(Move::NO_MOVE);
    std::vector<Move> pv;
    int score = 0;
    std::string line;  // the full answer
    // Valid for this position and level only.
    std::string fen;
    std::vector<Key> earlier;
    int levelDepth = 0;
    TimePoint levelMs = 0;
};
Hint hint;
}  // namespace console

static void showHelp() {
    const char* lines[] = {
        "Console commands:",
        "  new                  new game, SiCE plays Black",
        "  new odds <piece>     new game, SiCE plays Black without queen, rook, knight or pawn (f7)",
        "  new 960 [number]     new Chess960 game from a drawn or the given start position (0-959)",
        "  new endgame <pieces> endgame training from a random position: you play White, SiCE defends",
        "                       (KQK, KRK, KBNK, KPK, KRPKR ...: White's pieces, then Black's)",
        "  train on|off [ms n] [margin cp]   training: weaker moves of yours are reported",
        "  <move>               your move in SAN (Nf3, exd5, O-O, e8=Q) or UCI (g1f3); SiCE answers",
        "  undo                 take back the last half move",
        "  fen [<FEN>]          show the FEN or set a position",
        "  savegame <file>      append the game to a PGN file",
        "  loadgame <file> [n]  set up game n (default 1) of a PGN file; undo steps back",
        "  autosave <file>|off  append every finished game to a PGN file",
        "  draw                 offer a draw (or accept SiCE's offer)",
        "  go                   SiCE plays the side to move (and keeps playing that side)",
        "  level <seconds>      thinking time per move",
        "  level depth <n>      fixed search depth per move",
        "  d | print            show board, FEN, Polyglot key and side to move",
        "  flip                 show the board from the other side",
        "  unicode on|off       Unicode chess symbols",
        "  profile <file>       load a Rodent personality profile",
        "  force                SiCE does not move automatically (enter both sides)",
        "  hint [1|2|3]         SiCE suggests a move for the side to move; 1 names only the theme,",
        "                       2 the piece, 3 the move",
        "  book                 book moves of this position with weight and share",
        "  opening              ECO code and name of the opening of this game",
        "  threat               what the opponent would play if it were their turn",
        "  why [<move>]         why the best move is better than <move> (default: the last move)",
        "  analyze              endless search with output; moves and undo keep it running,",
        "                       exit (or any other command) ends it",
        "  annotate <pgn> <out> [time ms] [margin cp]   comment the games of a PGN file",
        "  puzzles <pgn> <out> [time ms] [margin cp]    training positions from the games as EPD",
        "  eval                 evaluation of the current position",
        "  explain              the current position in words: who is better and why",
        "                       (explain, why and hint in German: setoption name Language value German)",
        "  perft <d> | divide <d> | bench [d]   tools",
        "  speedtest [seconds]  nodes per second with 1 thread and with all threads (Threads)",
        "  epd <file> [ms]   EPD test suite (bm/am), ms per position",
        "  makebook <pgn> <bin> [plies n] [min n] [side white|black|both] [player name]",
        "                       Polyglot book from PGN games, on request only the moves of one player",
        "  datagen <out> <games> [depth n] [random n] [seed n] [threads n]   training data for the tuner",
        "  checkprofile <file>  check a personality profile without loading it",
        "  fingerprint <profile> [games n] [depth n]   style numbers of a profile from self-play",
        "  playerstyle <pgn> <player> [positions n] [depth n]   style of a player and similar profiles",
        "  montecarlo [games n] [depth n]   self-play games from this position: win/draw/loss",
        "  uci                  switch to the UCI protocol",
        "  help                 this list",
        "  quit                 exit",
    };
    for (const char* l : lines) out::line(l);
}

// The settings for a neutral answer: full strength, one line, no style, no human errors.
SearchSettings fullStrength(SearchSettings set) {
    set.multiPV = 1;
    set.npsLimit = 0;
    set.evalBlur = 0;
    set.maxDepth = 0;
    set.skillLevel = 20;
    set.knowledge = 100;
    set.moveError = 0;
    set.blunderError = 0;
    set.contempt = 0;
    set.variety = 0;
    set.simulateThinking = false;
    return set;
}

// FR-132: "why [<move>]" compares the best move with the given move (or the move that led to
// the current position) and lists the evaluation terms that make the difference, measured at
// the end of each move's principal variation.
void Engine::cmdWhy(const std::vector<std::string>& tok) {
    const bool de = answerLanguage() == Language::German;
    Position before = pos_;
    Move m(Move::NO_MOVE);
    if (tok.size() >= 2) {
        m = before.parseMove(tok[1]);
        if (m == Move::NO_MOVE) {
            out::line((de ? "Unzulässiger Zug: " : "Illegal move: ") + tok[1]);
            return;
        }
    } else {
        if (pos_.history().empty()) {
            out::line(de ? "Aufruf: why <Zug>, oder spiele zuerst einen Zug" : "Usage: why <move>, or play a move first");
            return;
        }
        m = pos_.history().back();
        before.unmakeMove(m);
    }
    const SearchSettings set = fullStrength(currentSettings());
    auto searchLine = [&](const Position& pos, const SearchLimits& lim) -> RootMove {
        search_.setSilent(true);
        search_.start(pos, lim, set, nullptr);
        search_.wait();
        search_.setSilent(false);
        const auto& rms = search_.lastRootMoves();
        return rms.empty() ? RootMove(Move(Move::NO_MOVE)) : rms[0];
    };
    auto run = [&](const std::vector<Move>& only) -> RootMove {
        SearchLimits lim;
        if (console::levelDepth > 0) lim.depth = console::levelDepth;
        else lim.movetime = std::max<TimePoint>(100, console::levelMs / 2);
        lim.searchmoves = only;
        return searchLine(before, lim);
    };
    const RootMove best = run({});
    if (best.move == Move::NO_MOVE) return;
    const std::string mSan = before.toSan(m);
    if (best.move == m) {
        out::line(mSan + (de ? " ist der beste Zug, den SiCE findet." : " is the best move SiCE finds."));
        return;
    }
    const RootMove played = run({m});
    const int bs = std::abs(best.score) < VALUE_TB_WIN_IN_MAX_PLY ? best.score - best.varietyBonus : best.score;
    const int ps = std::abs(played.score) < VALUE_TB_WIN_IN_MAX_PLY ? played.score - played.varietyBonus : played.score;
    // Two separate searches: the second one may rate the given move at least as high as the "best" one.
    if (ps >= bs) {
        out::line(de ? "SiCE findet nichts Besseres als " + mSan + "." : "SiCE finds nothing better than " + mSan + ".");
        return;
    }
    out::line((de ? "Bester Zug: " : "Best: ") + before.toSan(best.move) + " " + formatScore(bs) + ", " + mSan + ": " +
              formatScore(ps) + (de ? " (aus Sicht der Seite am Zug)" : " (side to move's view)"));
    // A mate is the whole difference: show it instead of evaluation terms.
    const bool mated = ps <= -VALUE_MATE_IN_MAX_PLY;
    if (mated || bs >= VALUE_MATE_IN_MAX_PLY) {
        const RootMove& rm = mated ? played : best;
        const int n = (VALUE_MATE - std::abs(mated ? ps : bs) + 1) / 2;
        Position p = before;
        std::string line;
        for (std::size_t i = 0; i < rm.pv.size() && p.isLegal(rm.pv[i]); ++i) {
            if (i > 0 || !mated) line += " " + p.toSan(rm.pv[i]);
            p.makeMove(rm.pv[i]);
        }
        const std::string san = before.toSan(rm.move), in = std::to_string(n);
        if (!mated && n == 1) out::line(san + (de ? " setzt sofort matt." : " mates at once."));
        else if (mated) out::line((de ? "Nach " + san + " folgt Matt in " : "After " + san + " comes mate in ") + in + (line.empty() ? "." : ":" + line));
        else out::line(san + (de ? " erzwingt Matt in " : " forces mate in ") + in + ":" + line);
        return;
    }
    const Color mover = before.sideToMove();
    // The line of a search can end in the middle of an exchange. So the terms are taken from the
    // position of the line whose evaluation is closest to the score of the search (the later one if
    // two are about equal). If none is close, a short search continues the line.
    auto traceOfLine = [&](const RootMove& rm, int score, EvalTrace& tr) {
        constexpr int CLOSE = 50, ABOUT_EQUAL = 10, MORE_DEPTH = 6;
        const int want = mover == Color::WHITE ? score : -score;
        Position p = before;
        int smallest = VALUE_INF;
        const Color saved = programSide();
        auto follow = [&](const std::vector<Move>& line) {
            setProgramSide(mover);
            for (const Move& x : line) {
                if (!p.isLegal(x)) break;
                p.makeMove(x);
                EvalTrace here;
                evaluate(p, here);
                const int distance = std::abs(here.total - want);
                if (p.inCheck() || distance > smallest + ABOUT_EQUAL) continue;
                smallest = std::min(smallest, distance);
                tr = here;
            }
            setProgramSide(saved);
        };
        follow(rm.pv);
        if (smallest > CLOSE && p.hasLegalMove()) {
            SearchLimits lim;
            lim.depth = MORE_DEPTH;
            follow(searchLine(p, lim).pv);
        }
        if (smallest == VALUE_INF) evaluate(p, tr);  // in check after every move
    };
    EvalTrace tb, tp;
    traceOfLine(best, bs, tb);
    traceOfLine(played, ps, tp);
    const int sign = mover == Color::WHITE ? 1 : -1;
    std::vector<std::pair<int, int>> diff;  // (difference in cp for the mover, term)
    int sum = 0;
    for (int t = 0; t < T_NUM; ++t) {
        const int d = sign * (tb.blended[t] - tp.blended[t]);
        sum += d;
        if (std::abs(d) >= 5) diff.emplace_back(d, t);
    }
    std::sort(diff.begin(), diff.end(), [](const auto& a, const auto& b) { return std::abs(a.first) > std::abs(b.first); });
    auto cp = [](int v) {
        char buf[32];
        std::snprintf(buf, sizeof(buf), "%+.2f", v / 100.0);
        return std::string(buf);
    };
    if (diff.empty()) {
        out::line(de ? "Kein einzelner Teil der Bewertung unterscheidet sich um 0.05 oder mehr; der Unterschied kommt aus "
                       "der Suche (Taktik)."
                     : "No single evaluation term differs by 0.05 or more; the difference comes from the search (tactics).");
        return;
    }
    if (sum <= 0) {  // the terms would speak for the worse move
        out::line(de ? "Die Teile der Bewertung zeigen den Unterschied nicht; er kommt aus der Suche (Taktik)."
                     : "The evaluation terms do not show the difference; it comes from the search (tactics).");
        return;
    }
    // The terms of evalTermNames in German
    static const char* const germanTerms[T_NUM] = {
        "Material", "Feldtabellen", "Beweglichkeit", "Königssicherheit", "Bauernstruktur",       "Freibauern",
        "Tempo",    "Drohungen",    "Raum",          "Figuren",          "Hilfe zum Mattsetzen", "Komplexität"};
    std::string text = de ? "Unterschied am Ende beider Varianten:" : "Difference at the end of both lines:";
    for (std::size_t i = 0; i < diff.size() && i < 6; ++i)
        text += std::string(i ? ", " : " ") + (de ? germanTerms : evalTermNames)[diff[i].second] + " " + cp(diff[i].first);
    out::line(text);
}

// FR-133: how much worse the move m is than the best move in the current position, in cp from
// the mover's view (0 if it is the best move). Full strength and silent.
int Engine::trainingLoss(Move m) {
    const SearchSettings set = fullStrength(currentSettings());
    auto scoreOf = [](const RootMove& rm) {
        return std::abs(rm.score) < VALUE_TB_WIN_IN_MAX_PLY ? rm.score - rm.varietyBonus : rm.score;
    };
    auto run = [&](const std::vector<Move>& only) {
        SearchLimits lim;
        lim.movetime = std::max<TimePoint>(25, console::trainMs / 2);
        lim.searchmoves = only;
        search_.setSilent(true);
        search_.start(pos_, lim, set, nullptr);
        search_.wait();
        search_.setSilent(false);
    };
    run({});
    const auto best = search_.lastRootMoves();
    if (best.empty() || best[0].move == m) return 0;
    run({m});
    const auto& played = search_.lastRootMoves();
    if (played.empty()) return 0;
    return std::max(0, scoreOf(best[0]) - scoreOf(played[0]));
}

// FR-171: "threat" shows what the opponent would play if it were their turn: a search after a
// null move at the current level. The game itself does not change.
void Engine::cmdThreat() {
    if (!pos_.hasLegalMove()) {
        out::line(gameResult(pos_));
        return;
    }
    if (pos_.inCheck()) {
        out::line("No threat search: the side to move is in check");
        return;
    }
    Position p = pos_;
    p.makeNullMove();
    // Set up again from the FEN: without the game's earlier positions, a line that returns to one
    // of them does not count as a repetition.
    p.setFen(p.fen(), pos_.chess960());
    if (!p.hasLegalMove()) {
        out::line("No threat: the opponent would have no legal move");
        return;
    }
    SearchLimits lim;
    if (console::levelDepth > 0) lim.depth = console::levelDepth;
    else lim.movetime = console::levelMs;
    search_.setSilent(true);
    search_.start(p, lim, fullStrength(currentSettings()), nullptr);
    search_.wait();
    search_.setSilent(false);
    const auto& rms = search_.lastRootMoves();
    if (rms.empty()) return;
    const RootMove& rm = rms[0];
    const int v = std::abs(rm.score) < VALUE_TB_WIN_IN_MAX_PLY ? rm.score - rm.varietyBonus : rm.score;
    std::string text = "Threat: " + p.toSan(rm.move) + " (" + p.toUci(rm.move) + "), score " + formatScore(v);
    if (std::abs(v) < VALUE_MATE_IN_MAX_PLY) text += ", depth " + std::to_string(search_.lastDepth());
    text += ", line";
    int plies = 0;
    for (const Move& m : rm.pv) {
        if (plies++ == 8 || !p.isLegal(m)) break;
        text += " " + p.toSan(m);
        p.makeMove(m);
    }
    out::line(text);
}

// FR-112: "hint" suggests a move for the side to move (book, else a search at the current level)
// without playing it. FR-175: "hint 1" names only its theme, "hint 2" the piece and "hint 3" the
// move. The stages share one search; "hint" alone always searches again.
void Engine::cmdHint(const std::vector<std::string>& tok) {
    const Language lang = answerLanguage();
    const bool de = lang == Language::German;
    const bool staged = tok.size() == 2 && (tok[1] == "1" || tok[1] == "2" || tok[1] == "3");
    if (tok.size() > 1 && !staged) {
        out::line(de ? "Aufruf: hint | hint 1 (Thema) | hint 2 (Figur) | hint 3 (Zug)"
                     : "Usage: hint | hint 1 (theme) | hint 2 (piece) | hint 3 (move)");
        return;
    }
    if (!pos_.hasLegalMove()) {
        out::line(gameResult(pos_, lang));
        return;
    }
    console::Hint& h = console::hint;
    const bool known = h.move != Move::NO_MOVE && h.fen == pos_.fen() && h.earlier == pos_.earlierKeys() &&
                       h.levelDepth == console::levelDepth && h.levelMs == console::levelMs;
    if (!staged || !known) {
        h = console::Hint();
        Move best = bookMove();
        const auto text = [&] { return (de ? "Tipp: " : "Hint: ") + pos_.toSan(best) + " (" + pos_.toUci(best); };
        if (best != Move::NO_MOVE) {
            h.line = text() + (de ? ", Buch)" : ", book)");
        } else {
            SearchLimits lim;
            if (console::levelDepth > 0) lim.depth = console::levelDepth;
            else lim.movetime = console::levelMs;
            SearchSettings hs = currentSettings();
            hs.knowledge = 100;  // no human errors in a hint (FR-121)
            hs.moveError = 0;
            hs.blunderError = 0;
            search_.setSilent(true);
            search_.start(pos_, lim, hs, [&best](Move b, Move) { best = b; });
            search_.wait();
            search_.setSilent(false);
            if (best == Move::NO_MOVE) return;
            h.line = text() + ")";
            const auto& rms = search_.lastRootMoves();
            if (!rms.empty() && rms[0].move == best) {
                const RootMove& rm = rms[0];
                h.pv = rm.pv;
                h.score = std::abs(rm.score) < VALUE_TB_WIN_IN_MAX_PLY ? rm.score - rm.varietyBonus : rm.score;
                h.line += (de ? ", Wert " : ", score ") + formatScore(h.score);
                if (std::abs(h.score) < VALUE_MATE_IN_MAX_PLY)
                    h.line += (de ? ", Tiefe " : ", depth ") + std::to_string(search_.lastDepth());
            }
        }
        h.move = best;
        h.fen = pos_.fen();
        h.earlier = pos_.earlierKeys();
        h.levelDepth = console::levelDepth;
        h.levelMs = console::levelMs;
    }
    if (!staged || tok[1] == "3") {
        out::line(h.line);
    } else if (tok[1] == "1") {
        out::line((de ? "Thema: " : "Theme: ") + hintTheme(pos_, h.move, h.pv, h.score, lang));
    } else {
        static const char* const names[2][6] = {{"pawn", "knight", "bishop", "rook", "queen", "king"},
                                                {"Bauer", "Springer", "Läufer", "Turm", "Dame", "König"}};
        out::line(std::string(de ? "Figur: " : "Piece: ") + names[de][static_cast<int>(pos_.movedPiece(h.move))] +
                  (de ? " auf " : " on ") + static_cast<std::string>(h.move.from()));
    }
}

// FR-164: "book" lists the moves of both opening books for the current position with weight and
// share, heaviest first. It also works while SiCE itself plays without a book.
void Engine::cmdBook() const {
    if (!guideBook_.isOpen() && !mainBook_.isOpen()) {
        out::line("No book open. Set one with: setoption name MainBookFile value <file>");
        return;
    }
    for (const PolyglotBook* b : {&guideBook_, &mainBook_}) {
        if (!b->isOpen()) continue;
        out::line(std::string(b == &guideBook_ ? "Guide" : "Main") + " book: " + b->path());
        auto entries = b->probe(pos_);
        if (entries.empty()) out::line("  no moves for this position");
        std::stable_sort(entries.begin(), entries.end(),
                         [](const auto& x, const auto& y) { return x.weight > y.weight; });
        const long long total = totalWeight(entries);
        for (const auto& e : entries) {
            char row[64];
            std::snprintf(row, sizeof(row), "  %-7s %-6s weight %5d  %3d%%", pos_.toSan(e.move).c_str(),
                          pos_.toUci(e.move).c_str(), e.weight, weightPercent(e.weight, total));
            out::line(row);
        }
    }
    const std::string off = bookOffReason();
    if (!off.empty()) out::line("SiCE does not use the book here: " + off);
}

// Score of a short search from White's point of view. It has a table and a thread of its own, so the
// result does not depend on earlier searches and the hash table stays as it is.
int Engine::shortSearchScore() const {
    constexpr std::uint64_t NODES = 100000;  // well under a second
    TranspositionTable table;
    table.resize(8);
    SearchManager search(table);
    search.setSilent(true);
    SearchLimits lim;
    lim.nodes = NODES;
    SearchSettings set = fullStrength(currentSettings());
    set.threads = 1;
    search.start(pos_, lim, set, nullptr);
    search.wait();
    const auto& rms = search.lastRootMoves();
    if (rms.empty()) return VALUE_NONE;
    return pos_.sideToMove() == Color::WHITE ? rms[0].score : -rms[0].score;
}

// FR-174: "explain" describes the position in short sentences made from the evaluation terms. A short
// search checks the verdict, unless another search is running (UCI).
void Engine::cmdExplain(const std::vector<std::string>& tok) {
    const Language lang = answerLanguage();
    if (tok.size() > 1) {
        out::line(std::string(uciMode_ ? "info string error: " : "") +
                  (lang == Language::German ? "Aufruf: explain (für einen einzelnen Zug: why <Zug>)"
                                            : "Usage: explain (for a single move: why <move>)"));
        return;
    }
    const std::string over = gameResult(pos_, lang);
    if (!over.empty()) {
        out::line(over);
        return;
    }
    const EvalTrace trace = traceEval();
    const int score = search_.searching() ? VALUE_NONE : shortSearchScore();
    for (const std::string& l : explainPosition(pos_, trace, score, lang)) out::line(l);
}

// FR-163: "new endgame <pieces>" starts a new game from a random endgame position. The player has
// White and the move, SiCE defends. An invalid material leaves the current game unchanged.
void Engine::newEndgame(const std::string& material) {
    const std::int64_t fixed = options.getInt("RandomSeed");
    const std::uint64_t seed = fixed ? static_cast<std::uint64_t>(fixed) : std::random_device{}();
    const endgame::Start start = endgame::randomStart(material, currentSettings(), seed);
    if (start.status == endgame::Status::BadMaterial) {
        out::line("Unknown endgame: " + material + " (White's pieces, then Black's, 3 to " +
                  std::to_string(endgame::MAX_PIECES) + " in all, e.g. KQK, KRK, KBNK, KPK, KRPKR)");
        return;
    }
    if (start.status == endgame::Status::NoPosition) {
        out::line("No position found that White wins with " + start.material);
        return;
    }
    pos_.setFen(start.fen, false);
    console::oddsContempt = 0;
    console::endgame = true;
    console::engineColor = Color::BLACK;
    console::force = false;
    console::autosaved = false;
    console::agreed = {};
    newGame();
    out::line("Endgame " + start.material + ": you play White, SiCE defends. " +
              (start.status == endgame::Status::Won ? "White wins with best play."
                                                    : "Result unknown: no table for this material."));
    cmdPrint(console::flipped, console::unicode);
}

bool Engine::consoleCommand(const std::string& rawLine) {
    std::string line = rawLine;
    while (!line.empty() && (line.back() == '\r' || line.back() == '\n')) line.pop_back();
    const auto tok = tokenize(line);
    if (tok.empty()) return true;
    const std::string cmd = toLower(tok[0]);

    auto show = [&] {
        cmdPrint(console::flipped, console::unicode);
        // ME-357: a new opening name is reported once.
        const Opening* o = openingOfGame(pos_);
        if (o && o != console::opening) out::line("Opening: " + o->text());
        console::opening = o;
    };

    // FR-112: "analyze" searches the current position without end and prints one readable line
    // per iteration. Moves, "undo" and "new" restart it on the new position; "exit", "analyze",
    // "." or any other command end it (other commands then run as usual).
    auto stopAnalysis = [&] {
        search_.stop();
        search_.wait();
        search_.setXboard(false, true, false);
    };
    auto startAnalysis = [&] {
        const std::string over = gameResult(pos_);
        if (!over.empty()) out::line(over);
        if (!pos_.hasLegalMove()) return;
        SearchLimits lim;
        lim.infinite = true;
        search_.setXboard(true, true, true);
        search_.start(pos_, lim, currentSettings(), nullptr);
    };
    if (console::analyzing) {
        stopAnalysis();
        if (cmd == "exit" || cmd == "analyze" || cmd == ".") {
            console::analyzing = false;
            out::line("Analysis stopped");
            return true;
        }
        Move m = Move(Move::NO_MOVE);
        if (cmd == "undo") {
            if (pos_.history().empty()) out::line("Nothing to undo");
            else pos_.unmakeMove(pos_.history().back());
        } else if (cmd == "new" && tok.size() == 1) {
            console::endgame = false;
            pos_.setStartpos(options.getBool("UCI_Chess960"));
        } else if ((m = pos_.parseMove(tok[0])) != Move::NO_MOVE) {
            pos_.makeMove(m);
        } else {
            console::analyzing = false;
            out::line("Analysis stopped");
            return consoleCommand(rawLine);
        }
        show();
        startAnalysis();
        return true;
    }
    // FR-175: these change the book or the search, so the next staged hint searches again.
    if (cmd == "setoption" || cmd == "profile" || cmd == "new") console::hint = console::Hint();
    // Result for the PGN: the one on the board, else resignation or an agreed draw in this position.
    auto savedResult = [&]() -> std::string {
        const std::string onBoard = pgnResult(pos_);
        const console::Agreed& a = console::agreed;
        if (onBoard != "*" || a.result.empty() || a.plies != pos_.history().size() || a.fen != pos_.fen()) return onBoard;
        return a.result;
    };
    // FR-142: append a finished game once to the autosave file.
    auto autoSave = [&] {
        if (console::autosave.empty() || console::autosaved) return;
        console::autosaved = saveGame(console::autosave, console::engineColor, console::force, savedResult());
    };
    // The game ended by resignation or agreement (ME-377).
    auto endGame = [&](const std::string& result) {
        console::agreed = {result, pos_.fen(), pos_.history().size()};
        autoSave();
    };
    // FR-181: a finished game against the player changes the strength of the next one. Games with
    // odds, endgame training and games entered by hand (force) do not count.
    auto countResult = [&](int result) {
        if (!console::force && !console::endgame && !console::oddsContempt) countGame(result);
    };
    auto countBoardResult = [&] {
        const std::string res = pgnResult(pos_);
        if (res == "1/2-1/2") countResult(0);
        else if (res != "*") countResult((res == "1-0") == (console::engineColor == Color::WHITE) ? 1 : -1);
    };
    auto engineMove = [&]() {
        const std::string over = gameResult(pos_);
        if (!over.empty()) {
            out::line(over);
            return;
        }
        if (options.getBool("Bitbases")) bitbase::prepare(pos_);  // FR-105, as for go in UCI mode
        SearchLimits lim;
        if (console::levelDepth > 0) lim.depth = console::levelDepth;
        else lim.movetime = console::levelMs;
        Move best = bookMove();
        if (best != Move::NO_MOVE) {
            out::line("SiCE plays: " + pos_.toSan(best) + " (" + pos_.toUci(best) + ", book)");
            pos_.makeMove(best);
            show();
            return;
        }
        search_.setSilent(true);
        SearchSettings set = currentSettings();
        if (console::oddsContempt) set.contempt = std::clamp(set.contempt + console::oddsContempt, -500, 500);
        search_.start(pos_, lim, set, [&best](Move b, Move) { best = b; });
        search_.wait();
        search_.setSilent(false);
        if (best == Move::NO_MOVE) return;
        // FR-141 (ME-132): resignation ("Can resign") and draw offers, as in XBoard mode.
        if (!search_.lastRootMoves().empty()) recordOwnScore(search_.lastRootMoves()[0].score);
        if (!console::endgame && wantsResign()) {
            out::line(pos_.sideToMove() == Color::WHITE ? "SiCE resigns. Result: 0-1 (White resigns)"
                                                        : "SiCE resigns. Result: 1-0 (Black resigns)");
            endGame(pos_.sideToMove() == Color::WHITE ? "0-1" : "1-0");
            countResult(-1);
            return;
        }
        out::line("SiCE plays: " + pos_.toSan(best) + " (" + pos_.toUci(best) + ")");
        pos_.makeMove(best);
        show();
        const std::string res = gameResult(pos_);
        if (!res.empty()) {
            out::line(res);
            autoSave();
            countBoardResult();
        } else if (wantsDrawOffer()) {
            drawOffered_ = true;
            out::line("SiCE offers a draw (type draw to accept)");
        }
    };

    if (cmd == "draw") {
        // FR-141: the player offers (or accepts) a draw.
        if (drawOffered_ || acceptsDraw()) {
            out::line("SiCE accepts the draw. Result: 1/2-1/2 (agreed)");
            endGame("1/2-1/2");
            countResult(0);
        } else out::line("SiCE declines the draw");
        drawOffered_ = false;
        return true;
    }
    if (cmd == "opening") {
        const Opening* o = openingOfGame(pos_);
        out::line(o ? "Opening: " + o->text() : "No opening name for this game");
        return true;
    }
    if (cmd == "savegame") {
        if (tok.size() < 2) out::line("Usage: savegame <file>");
        else saveGame(tok[1], console::engineColor, console::force, savedResult());
        return true;
    }
    if (cmd == "loadgame") {
        if (tok.size() < 2) out::line("Usage: loadgame <file> [n]");
        else {
            const int n = tok.size() > 2 ? std::atoi(tok[2].c_str()) : 1;
            if (n < 1) out::line("Usage: loadgame <file> [n], n >= 1");
            else if (loadGame(tok[1], n)) {
                console::force = true;
                console::endgame = false;
                console::autosaved = false;
                console::agreed = {};
                out::line("Force mode: enter moves for both sides, or go to let SiCE play the side to move");
                show();
                const std::string res = gameResult(pos_);
                if (!res.empty()) out::line(res);
            }
        }
        return true;
    }
    if (cmd == "autosave") {
        if (tok.size() < 2) out::line(console::autosave.empty() ? "autosave is off" : "autosave to " + console::autosave);
        else if (toLower(tok[1]) == "off") {
            console::autosave.clear();
            out::line("autosave off");
        } else {
            console::autosave = tok[1];
            out::line("Finished games are appended to " + console::autosave);
        }
        return true;
    }
    if (cmd == "quit" || cmd == "exit") return false;
    if (cmd == "uci") {
        uciMode_ = true;
        return uciCommand(line);
    }
    // FR-133: after a reported mistake only "undo" and "continue" go on with the game.
    if (console::trainPending) {
        if (cmd == "undo") {
            console::trainPending = false;
            if (!pos_.history().empty()) pos_.unmakeMove(pos_.history().back());
            out::line("Move taken back, your turn");
            show();
            return true;
        }
        if (cmd == "continue" || cmd == "c") {
            console::trainPending = false;
            engineMove();
            return true;
        }
        if (cmd == "new") console::trainPending = false;
    }
    if (cmd == "new" || cmd == "undo" || cmd == "fen") {
        console::autosaved = false;
        console::agreed = {};
    }
    if (cmd == "new") {
        // FR-123: "new odds <piece>": SiCE plays Black without the named piece.
        int contempt = 0;
        std::string fen, name;
        int c960 = -1;  // Chess960 start position, -1: none
        if (tok.size() >= 2 && tok[1] == "960") {
            if (tok.size() == 2) {
                // As for "new endgame": RandomSeed fixes the draw.
                const std::int64_t fixed = options.getInt("RandomSeed");
                std::mt19937_64 rng(fixed ? static_cast<std::uint64_t>(fixed) : std::random_device{}());
                c960 = static_cast<int>(rng() % 960);
            } else if (tok.size() == 3 && tok[2].size() <= 3 &&
                       tok[2].find_first_not_of("0123456789") == std::string::npos && std::stoi(tok[2]) < 960) {
                c960 = std::stoi(tok[2]);
            } else {
                out::line("Usage: new 960 [number], the position number is 0 to 959");
                return true;
            }
        } else if (tok.size() >= 3 && toLower(tok[1]) == "odds") {
            const std::string piece = toLower(tok[2]);
            if (piece == "queen" || piece == "q") {
                fen = "rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", contempt = 150, name = "queen";
            } else if (piece == "rook" || piece == "r") {
                fen = "1nbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQk - 0 1", contempt = 100, name = "rook a8";
            } else if (piece == "knight" || piece == "n") {
                fen = "r1bqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", contempt = 60, name = "knight b8";
            } else if (piece == "pawn" || piece == "p") {
                fen = "rnbqkbnr/ppppp1pp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", contempt = 20, name = "pawn f7";
            } else {
                out::line("Unknown odds piece: " + tok[2] + " (queen, rook, knight or pawn)");
                return true;
            }
        } else if (tok.size() == 3 && toLower(tok[1]) == "endgame") {
            newEndgame(tok[2]);
            return true;
        } else if (tok.size() >= 2) {
            out::line("Usage: new | new 960 [number] | new odds queen|rook|knight|pawn | new endgame <pieces>, "
                      "e.g. new endgame KRK");
            return true;
        }
        console::endgame = false;
        // Only this game is Chess960: the option UCI_Chess960 keeps its value.
        if (c960 >= 0) pos_.setFen(Position::chess960StartFen(c960), true);
        else if (contempt) pos_.setFen(fen, false);
        else pos_.setStartpos(options.getBool("UCI_Chess960"));
        console::oddsContempt = contempt;
        console::engineColor = Color::BLACK;
        console::force = false;
        newGame();
        if (c960 >= 0)
            out::line("Chess960 position " + std::to_string(c960) + ": " + Position::chess960BackRank(c960) +
                      ", SiCE plays Black");
        if (contempt) out::line("Odds game: SiCE plays Black without the " + name + ", contempt +" + std::to_string(contempt));
        show();
    } else if (cmd == "train") {
        // FR-133: "train on|off [ms <n>] [margin <cp>]".
        if (tok.size() < 2 || (toLower(tok[1]) != "on" && toLower(tok[1]) != "off")) {
            out::line(std::string("Training is ") + (console::training ? "on" : "off") + " (time " +
                      std::to_string(console::trainMs) + " ms, margin " + std::to_string(console::trainMargin) +
                      " cp). Usage: train on|off [ms n] [margin cp]");
            return true;
        }
        console::training = toLower(tok[1]) == "on";
        for (std::size_t i = 2; i + 1 < tok.size(); i += 2) {
            const std::string key = toLower(tok[i]);
            const int v = std::atoi(tok[i + 1].c_str());
            if (key == "ms" && v > 0) console::trainMs = std::clamp(v, 50, 60000);
            else if (key == "margin" && v > 0) console::trainMargin = std::clamp(v, 10, 2000);
        }
        out::line(std::string("Training ") + (console::training ? "on" : "off") + " (time " +
                  std::to_string(console::trainMs) + " ms, margin " + std::to_string(console::trainMargin) + " cp)");
    } else if (cmd == "undo") {
        if (pos_.history().empty()) out::line("Nothing to undo");
        else {
            pos_.unmakeMove(pos_.history().back());
            show();
        }
    } else if (cmd == "fen") {
        if (tok.size() == 1) out::line(pos_.fen());
        else {
            const std::string fen = line.substr(line.find_first_not_of(" \t", line.find(tok[0]) + tok[0].size()));
            if (!pos_.setFen(fen, options.getBool("UCI_Chess960") || Position::fenLooksLike960(fen)))
                out::line("Invalid FEN: " + fen);
            else {
                console::endgame = false;
                show();
            }
        }
    } else if (cmd == "go") {
        console::force = false;
        console::engineColor = pos_.sideToMove();
        engineMove();
    } else if (cmd == "level") {
        try {
            if (tok.size() >= 3 && toLower(tok[1]) == "depth") {
                console::levelDepth = std::max(1, std::min(MAX_PLY - 1, std::stoi(tok[2])));
                out::line("Level: depth " + std::to_string(console::levelDepth));
            } else if (tok.size() >= 2) {
                console::levelDepth = 0;
                console::levelMs = std::max<TimePoint>(10, static_cast<TimePoint>(std::stod(tok[1]) * 1000));
                out::line("Level: " + tok[1] + " s per move");
            } else out::line("Usage: level <seconds> | level depth <n>");
        } catch (...) {
            out::line("Usage: level <seconds> | level depth <n>");
        }
    } else if (cmd == "d" || cmd == "print") show();
    else if (cmd == "flip") {
        console::flipped = !console::flipped;
        show();
    } else if (cmd == "unicode") {
        console::unicode = tok.size() < 2 || toLower(tok[1]) != "off";
        show();
    } else if (cmd == "profile") {
        if (tok.size() < 2) out::line("Usage: profile <file>");
        else cmdSetOption("setoption name PersonalityFile value " + line.substr(line.find(tok[1])));
    } else if (cmd == "force") {
        console::force = true;
        out::line("Force mode: enter the moves of both sides");
    } else if (cmd == "hint") {
        cmdHint(tok);
    } else if (cmd == "book") {
        if (tok.size() > 1) out::line("Usage: book (set the file with: setoption name MainBookFile value <file>)");
        else cmdBook();
    } else if (cmd == "threat") {
        cmdThreat();
    } else if (cmd == "why") {
        cmdWhy(tok);
    } else if (cmd == "analyze") {
        console::analyzing = true;
        out::line("Analysis started (exit ends it): depth  score  time  nodes  line");
        startAnalysis();
    } else if (cmd == "annotate") {
        cmdAnnotate(tok);
    } else if (cmd == "puzzles") {
        cmdPuzzles(tok);
    } else if (cmd == "help") showHelp();
    else if (cmd == "eval") cmdEval();
    else if (cmd == "explain") cmdExplain(tok);
    else if (cmd == "perft") cmdPerft(tok, false);
    else if (cmd == "divide") cmdPerft(tok, true);
    else if (cmd == "bench") cmdBench(tok.size() > 1 ? std::atoi(tok[1].c_str()) : 13);
    else if (cmd == "speedtest") cmdSpeedtest(tok);
    else if (cmd == "epd") cmdEpd(tok);
    else if (cmd == "makebook") cmdMakeBook(tok);
    else if (cmd == "datagen") cmdDatagen(tok);
    else if (cmd == "tune") cmdTune();
    else if (cmd == "checkprofile") cmdCheckProfile(tok);
    else if (cmd == "fingerprint") cmdFingerprint(tok);
    else if (cmd == "playerstyle") cmdPlayerStyle(tok);
    else if (cmd == "montecarlo") cmdMonteCarlo(tok);
    else if (cmd == "setoption") cmdSetOption(line);
    else {
        // A move in SAN or UCI notation
        if (console::trainPending) {
            out::line("Type undo to take your move back or continue to let SiCE answer");
            return true;
        }
        const Move m = pos_.parseMove(tok[0]);
        if (m == Move::NO_MOVE) {
            out::line("Illegal move: " + tok[0]);
            return true;
        }
        // FR-133: in training mode check the move before SiCE answers.
        int lossCp = 0;
        if (console::training && !console::force && pos_.sideToMove() != console::engineColor)
            lossCp = trainingLoss(m);
        drawOffered_ = false;  // FR-141: an offer is valid for one move
        pos_.makeMove(m);
        show();
        const std::string res = gameResult(pos_);
        if (!res.empty()) {
            out::line(res);
            autoSave();
            countBoardResult();
        } else if (console::training && lossCp >= console::trainMargin) {
            char buf[32];
            std::snprintf(buf, sizeof(buf), "%.2f", lossCp / 100.0);
            out::line(std::string("Training: this move loses about ") + buf +
                      " pawns against the best move. Type undo to take it back or continue to play on.");
            console::trainPending = true;
        } else if (!console::force && pos_.sideToMove() == console::engineColor) engineMove();
    }
    return true;
}

}  // namespace sice
