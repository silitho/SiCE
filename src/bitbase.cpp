// SiCE – built-in bitbases for up to 4 pieces (FR-105, SPEC EXT-18).
//
// Each table covers one material (white pieces, black pieces; the stronger side is white) and
// stores 2 bits per position: win, draw or loss for the side to move. Tables are computed by
// retrograde analysis. Captures and promotions lead into smaller tables, which are computed
// first. The generator uses the attack tables of chess-library; it moves pieces on a small
// square list only and never plays moves on a chess::Board, which stays the only board of the
// engine. Positions with an en passant square or castling rights are not covered.
//
// Index: white king (16 squares a1-d4 without pawns, 32 squares a1-d8 with pawns; the other
// positions are mirrored), black king, the other pieces (64 each), side to move.
#include "bitbase.h"

#include <algorithm>
#include <array>
#include <cstdlib>
#include <atomic>
#include <condition_variable>
#include <cstdint>
#include <deque>
#include <memory>
#include <mutex>
#include <thread>
#include <vector>

namespace sice::bitbase {

namespace {

using U64 = std::uint64_t;
enum : int { NONE = 0, PAWN = 1, KNIGHT = 2, BISHOP = 3, ROOK = 4, QUEEN = 5 };
enum : std::uint8_t { UNKNOWN = 0, WIN = 1, LOSS = 2, DRAW = 3 };

// A set of up to two non-king pieces of one side, sorted by type (strongest first).
// Code = a * 6 + b with a >= b (0 = none).
constexpr int SET_CODES = 36;
constexpr int MATERIALS = SET_CODES * SET_CODES;

int setCode(int a, int b) { return a >= b ? a * 6 + b : b * 6 + a; }
int setSize(int code) { return (code / 6 != 0) + (code % 6 != 0); }
int setValue(int code) {
    static constexpr int v[6] = {0, 1, 3, 3, 5, 9};
    return v[code / 6] * 100 + v[code % 6];
}

// Raw position for the generator: squares of the kings and up to two other pieces.
struct Raw {
    int k[2];          // king squares (0 white, 1 black)
    int n = 0;         // other pieces
    int sq[2] = {0, 0};
    int type[2] = {0, 0};
    int color[2] = {0, 0};
    int stm = 0;

    void add(int t, int c) {
        if (n >= 2) return;
        type[n] = t;
        color[n] = c;
        ++n;
    }
    // Removes piece i (0 or 1); the other one becomes piece 0.
    void remove(int i) {
        if (i == 0) sq[0] = sq[1], type[0] = type[1], color[0] = color[1];
        --n;
    }
};

U64 bit(int s) { return U64(1) << s; }
int lsb(U64 b) { return chess::Bitboard(b).lsb(); }  // portable (MSVC has no __builtin_ctzll)

U64 attacksOf(int type, int color, int s, U64 occ) {
    const chess::Square sq(s);
    const chess::Bitboard o(occ);
    switch (type) {
        case PAWN: return chess::attacks::pawn(color == 0 ? chess::Color::WHITE : chess::Color::BLACK, sq).getBits();
        case KNIGHT: return chess::attacks::knight(sq).getBits();
        case BISHOP: return chess::attacks::bishop(sq, o).getBits();
        case ROOK: return chess::attacks::rook(sq, o).getBits();
        case QUEEN: return chess::attacks::queen(sq, o).getBits();
        default: return chess::attacks::king(sq).getBits();
    }
}

U64 occupancy(const Raw& r) {
    U64 o = bit(r.k[0]) | bit(r.k[1]);
    for (int i = 0; i < r.n; ++i) o |= bit(r.sq[i]);
    return o;
}

// True if the king of `side` is attacked.
bool inCheck(const Raw& r, int side) {
    const U64 occ = occupancy(r);
    const int ks = r.k[side];
    if (attacksOf(0, 0, r.k[side ^ 1], occ) & bit(ks)) return true;
    for (int i = 0; i < r.n; ++i)
        if (r.color[i] != side && (attacksOf(r.type[i], r.color[i], r.sq[i], occ) & bit(ks))) return true;
    return false;
}

bool valid(const Raw& r) {
    U64 seen = bit(r.k[0]);
    if (seen & bit(r.k[1])) return false;
    seen |= bit(r.k[1]);
    for (int i = 0; i < r.n; ++i) {
        if (seen & bit(r.sq[i])) return false;
        seen |= bit(r.sq[i]);
        if (r.type[i] == PAWN && (r.sq[i] < 8 || r.sq[i] >= 56)) return false;
    }
    if (attacksOf(0, 0, r.k[0], 0) & bit(r.k[1])) return false;
    return !inCheck(r, r.stm ^ 1);
}

// ---------------------------------------------------------------------------------------------
// Tables

struct Table {
    int wcode = 0, bcode = 0;
    bool pawns = false;
    int n = 0;  // other pieces (0..2)
    int types[2] = {0, 0}, colors[2] = {0, 0};
    std::size_t size = 0;
    std::vector<std::uint8_t> data;  // 2 bits per position

    int get(std::size_t i) const { return (data[i >> 2] >> ((i & 3) * 2)) & 3; }
};

std::array<std::atomic<Table*>, MATERIALS> gTables{};
std::atomic<bool> gEnabled{true};
std::atomic<int> gCount{0};
std::atomic<std::size_t> gBytes{0};
// The background generator thread is detached and may still run at program exit, so the tables
// and the generation lock are never destroyed (a static vector freed them under the running
// generator, which crashed the engine at quit).
std::mutex& gGenMutex = *new std::mutex;  // one generation at a time
std::vector<std::unique_ptr<Table>>& gOwned = *new std::vector<std::unique_ptr<Table>>;

// Canonical form: mirror files (and ranks without pawns) so that the white king lies in the
// index area. File and rank mirrors leave no square fixed, so the form is unique.
void canonicalize(Raw& r, bool pawns) {
    int m = 0;
    if ((r.k[0] & 7) > 3) m ^= 7;
    if (!pawns && (r.k[0] >> 3) > 3) m ^= 56;
    if (m == 0) return;
    r.k[0] ^= m;
    r.k[1] ^= m;
    for (int i = 0; i < r.n; ++i) r.sq[i] ^= m;
}

std::size_t indexOf(const Table& t, const Raw& r) {
    const int wk = (r.k[0] >> 3) * 4 + (r.k[0] & 7);  // white king on files a-d (mirrored)
    std::size_t i = static_cast<std::size_t>(wk) * 64 + r.k[1];
    for (int j = 0; j < t.n; ++j) i = i * 64 + r.sq[j];
    return i * 2 + r.stm;
}

void decode(const Table& t, std::size_t i, Raw& r) {
    r.stm = static_cast<int>(i & 1);
    i >>= 1;
    r.n = t.n;
    for (int j = t.n - 1; j >= 0; --j) {
        r.sq[j] = static_cast<int>(i & 63);
        r.type[j] = t.types[j];
        r.color[j] = t.colors[j];
        i >>= 6;
    }
    r.k[1] = static_cast<int>(i & 63);
    i >>= 6;
    const int wk = static_cast<int>(i);
    r.k[0] = (wk / 4) * 8 + wk % 4;
}

// Material of a raw position as (white code, black code) and whether colours must be swapped
// to make white the stronger side.
void materialOf(const Raw& r, int& wcode, int& bcode, bool& swap) {
    int w[2] = {0, 0}, b[2] = {0, 0}, nw = 0, nb = 0;
    for (int i = 0; i < r.n; ++i) (r.color[i] == 0 ? w[nw++] : b[nb++]) = r.type[i];
    wcode = setCode(w[0], w[1]);
    bcode = setCode(b[0], b[1]);
    swap = false;
    const int sw = setSize(wcode) * 1000 + setValue(wcode), sb = setSize(bcode) * 1000 + setValue(bcode);
    if (sb > sw || (sb == sw && bcode > wcode)) {
        std::swap(wcode, bcode);
        swap = true;
    }
}

Table* generate(int wcode, int bcode);

// Brings a raw position into the slot order of table t (colour-swapped if needed).
Raw normalize(const Table& t, const Raw& in, bool swap) {
    Raw r;
    r.stm = swap ? in.stm ^ 1 : in.stm;
    r.k[0] = swap ? in.k[1] ^ 56 : in.k[0];
    r.k[1] = swap ? in.k[0] ^ 56 : in.k[1];
    r.n = t.n;
    bool used[2] = {false, false};
    for (int j = 0; j < t.n; ++j) {
        for (int i = 0; i < in.n; ++i) {
            const int c = swap ? in.color[i] ^ 1 : in.color[i];
            if (!used[i] && in.type[i] == t.types[j] && c == t.colors[j]) {
                used[i] = true;
                r.sq[j] = swap ? in.sq[i] ^ 56 : in.sq[i];
                r.type[j] = t.types[j];
                r.color[j] = t.colors[j];
                break;
            }
        }
    }
    canonicalize(r, t.pawns);
    return r;
}

// Result of a raw position in a smaller table (generated on demand, inside the generator).
int lookupSub(const Raw& in) {
    if (in.n == 0) return DRAW;
    int wcode, bcode;
    bool swap;
    materialOf(in, wcode, bcode, swap);
    Table* t = gTables[wcode * SET_CODES + bcode].load(std::memory_order_acquire);
    if (!t) t = generate(wcode, bcode);
    const Raw r = normalize(*t, in, swap);
    const int v = t->get(indexOf(*t, r));
    return v == UNKNOWN ? DRAW : v;
}

// Kinds of moves for the generator.
enum MoveKind : int { EXTERNAL = 0, PIECE_MOVE = 1, PAWN_PUSH = 2, DOUBLE_PUSH = 3 };

// Calls f(child, kind) for every legal move of the side to move. Returns the number of legal
// moves. EXTERNAL: capture or promotion (child in another table); PIECE_MOVE: king or piece;
// PAWN_PUSH / DOUBLE_PUSH: pawn one or two squares forward.
template <class F>
int forEachMove(const Raw& r, F&& f) {
    const int us = r.stm;
    const U64 occ = occupancy(r);
    U64 own = bit(r.k[us]), their = bit(r.k[us ^ 1]);
    for (int i = 0; i < r.n; ++i) (r.color[i] == us ? own : their) |= bit(r.sq[i]);
    int count = 0;
    auto tryMove = [&](Raw c, int kind) {
        c.stm ^= 1;
        if (inCheck(c, us)) return;
        ++count;
        f(c, kind);
    };
    auto withoutCaptured = [&](Raw c, int to) -> std::pair<Raw, bool> {
        for (int i = 0; i < c.n; ++i)
            if (c.color[i] != us && c.sq[i] == to) {
                c.remove(i);
                return {c, true};
            }
        return {c, false};
    };
    // King
    for (U64 t = attacksOf(0, 0, r.k[us], occ) & ~own; t; t &= t - 1) {
        const int to = lsb(t);
        if (bit(to) & bit(r.k[us ^ 1])) continue;
        Raw c = r;
        c.k[us] = to;
        auto [c2, cap] = withoutCaptured(c, to);
        tryMove(c2, cap ? EXTERNAL : PIECE_MOVE);
    }
    // Other pieces
    for (int i = 0; i < r.n; ++i) {
        if (r.color[i] != us) continue;
        const int from = r.sq[i];
        if (r.type[i] == PAWN) {
            const int dir = us == 0 ? 8 : -8;
            const int to1 = from + dir;
            auto pawnTo = [&](int to, bool capture, int kind) {
                Raw c = r;
                c.sq[i] = to;
                auto [c2, cap] = capture ? withoutCaptured(c, to) : std::pair<Raw, bool>{c, false};
                const bool promo = to >= 56 || to < 8;
                if (!promo) {
                    tryMove(c2, cap ? EXTERNAL : kind);
                    return;
                }
                // find the pawn again (indices may shift after a capture)
                for (int j = 0; j < c2.n; ++j)
                    if (c2.color[j] == us && c2.sq[j] == to && c2.type[j] == PAWN) {
                        for (int pt : {QUEEN, ROOK, BISHOP, KNIGHT}) {
                            Raw p = c2;
                            p.type[j] = pt;
                            tryMove(p, EXTERNAL);
                        }
                        break;
                    }
            };
            if (!(occ & bit(to1))) {
                pawnTo(to1, false, PAWN_PUSH);
                const int rank = from >> 3;
                if ((us == 0 && rank == 1) || (us == 1 && rank == 6)) {
                    const int to2 = to1 + dir;
                    if (!(occ & bit(to2))) pawnTo(to2, false, DOUBLE_PUSH);
                }
            }
            for (U64 t = attacksOf(PAWN, us, from, occ) & their & ~bit(r.k[us ^ 1]); t; t &= t - 1)
                pawnTo(lsb(t), true, EXTERNAL);
            continue;
        }
        for (U64 t = attacksOf(r.type[i], us, from, occ) & ~own & ~bit(r.k[us ^ 1]); t; t &= t - 1) {
            const int to = lsb(t);
            Raw c = r;
            c.sq[i] = to;
            auto [c2, cap] = withoutCaptured(c, to);
            tryMove(c2, cap ? EXTERNAL : PIECE_MOVE);
        }
    }
    return count;
}

// Calls f(pred) for every position from which the side not to move in r reached r with a
// non-capturing, non-promoting move.
template <class F>
void forEachPredecessor(const Raw& r, bool noPawns, F&& f) {
    const int them = r.stm ^ 1;  // side that moved
    const U64 occ = occupancy(r);
    // Squares, pawn ranks and the kings' distance stay valid by construction; only the side
    // not to move in the predecessor must not be in check.
    auto emit = [&](Raw p) {
        p.stm = them;
        if (inCheck(p, r.stm)) return;
        f(p);
    };
    const U64 nearKing = attacksOf(0, 0, r.k[r.stm], 0);
    for (U64 t = attacksOf(0, 0, r.k[them], occ) & ~occ & ~nearKing; t; t &= t - 1) {
        Raw p = r;
        p.k[them] = lsb(t);
        emit(p);
    }
    for (int i = 0; i < r.n; ++i) {
        if (r.color[i] != them) continue;
        const int s = r.sq[i];
        if (r.type[i] == PAWN) {
            if (noPawns) continue;
            const int dir = them == 0 ? -8 : 8;
            const int from1 = s + dir;
            if (from1 < 8 || from1 >= 56 || (occ & bit(from1))) continue;
            Raw p = r;
            p.sq[i] = from1;
            emit(p);
            const int rank = s >> 3;
            if ((them == 0 && rank == 3) || (them == 1 && rank == 4)) {
                const int from2 = from1 + dir;
                if (!(occ & bit(from2))) {
                    Raw q = r;
                    q.sq[i] = from2;
                    emit(q);
                }
            }
            continue;
        }
        for (U64 t = attacksOf(r.type[i], them, s, occ) & ~occ; t; t &= t - 1) {
            Raw p = r;
            p.sq[i] = lsb(t);
            emit(p);
        }
    }
}

Table* generate(int wcode, int bcode) {
    const int id = wcode * SET_CODES + bcode;
    if (Table* t = gTables[id].load(std::memory_order_acquire)) return t;
    auto t = std::make_unique<Table>();
    t->wcode = wcode;
    t->bcode = bcode;
    for (int code : {wcode, bcode})
        for (int type : {code / 6, code % 6})
            if (type != NONE) {
                t->types[t->n] = type;
                t->colors[t->n] = code == wcode && (t->n < setSize(wcode)) ? 0 : 1;
                if (type == PAWN) t->pawns = true;
                ++t->n;
            }
    std::size_t size = (t->pawns ? 32 : 16) * 64 * 2;
    for (int j = 0; j < t->n; ++j) size *= 64;
    t->size = size;

    // Smaller tables (captures and promotions) are generated on demand by lookupSub().
    std::vector<std::uint8_t> res(size, UNKNOWN), cnt(size, 0);
    std::vector<std::uint8_t> isValid(size, 0);
    std::vector<std::uint32_t> queue;

    // With pawns of both colours (KPvKP) a double push can allow an en passant capture, which
    // the index cannot hold. Such tables are solved in slices of equal pawn progress: pawn moves
    // always lead to a slice that is already solved, so the position after a double push is
    // evaluated exactly, with the en passant capture. Other tables are solved in one piece.
    const bool sliced = t->n == 2 && t->types[0] == PAWN && t->types[1] == PAWN && t->colors[0] != t->colors[1];
    auto progress = [&](std::size_t i) {
        const int s0 = static_cast<int>((i >> 7) & 63), s1 = static_cast<int>((i >> 1) & 63);
        const int w = t->colors[0] == 0 ? s0 : s1, b = t->colors[0] == 0 ? s1 : s0;
        return (w >> 3) + (7 - (b >> 3));
    };
    auto finalValue = [&](const Raw& child) {
        Raw c = child;
        canonicalize(c, t->pawns);
        const int v = res[indexOf(*t, c)] & 3;
        return v == UNKNOWN ? static_cast<int>(DRAW) : v;
    };
    // Value for the side to move of the position after a double push, en passant included.
    auto doublePushValue = [&](const Raw& child) {
        int v = finalValue(child);
        if (v == WIN) return v;
        const int opp = child.stm, mover = opp ^ 1;
        for (int i = 0; i < child.n; ++i) {
            if (child.color[i] != mover || child.type[i] != PAWN) continue;
            const int ps = child.sq[i];
            if ((ps >> 3) != (mover == 0 ? 3 : 4)) continue;
            for (int j = 0; j < child.n; ++j) {
                if (child.color[j] != opp || child.type[j] != PAWN) continue;
                const int qs = child.sq[j];
                if ((qs >> 3) != (ps >> 3) || std::abs((qs & 7) - (ps & 7)) != 1) continue;
                Raw e = child;
                e.sq[j] = mover == 0 ? ps - 8 : ps + 8;
                e.remove(i);
                e.stm = mover;
                if (inCheck(e, opp)) continue;
                const int ev = lookupSub(e);  // for the mover
                if (ev == LOSS) return static_cast<int>(WIN);
                if (ev == DRAW && v == LOSS) v = DRAW;
            }
        }
        return v;
    };

    auto solve = [&](int slice) {
        queue.clear();
        Raw r;
        for (std::size_t i = 0; i < size; ++i) {
            if (slice >= 0 && progress(i) != slice) continue;
            decode(*t, i, r);
            if (!valid(r)) continue;
            isValid[i] = 1;
            bool win = false, drawExit = false;
            int internal = 0;
            const int moves = forEachMove(r, [&](const Raw& child, int kind) {
                if (win) return;
                int v;
                if (kind == EXTERNAL) v = lookupSub(child);
                else if (!sliced || kind == PIECE_MOVE) {
                    ++internal;
                    return;
                } else v = kind == DOUBLE_PUSH ? doublePushValue(child) : finalValue(child);
                if (v == LOSS) win = true;
                else if (v == DRAW) drawExit = true;
            });
            if (moves == 0) res[i] = inCheck(r, r.stm) ? LOSS : DRAW;
            else if (win) res[i] = WIN;
            else if (internal == 0) res[i] = drawExit ? DRAW : LOSS;
            else {
                cnt[i] = static_cast<std::uint8_t>(internal);
                if (drawExit) res[i] = UNKNOWN | 0x80;  // at least a draw: never a loss
            }
            if ((res[i] & 3) == WIN || (res[i] & 3) == LOSS) queue.push_back(static_cast<std::uint32_t>(i));
        }
        for (std::size_t qi = 0; qi < queue.size(); ++qi) {
            const std::size_t i = queue[qi];
            decode(*t, i, r);
            const int v = res[i] & 3;
            forEachPredecessor(r, sliced, [&](Raw p) {
                canonicalize(p, t->pawns);
                const std::size_t j = indexOf(*t, p);
                if ((res[j] & 3) != UNKNOWN) return;
                if (v == LOSS) {
                    res[j] = WIN;
                    queue.push_back(static_cast<std::uint32_t>(j));
                } else if (--cnt[j] == 0 && !(res[j] & 0x80)) {
                    res[j] = LOSS;
                    queue.push_back(static_cast<std::uint32_t>(j));
                }
            });
        }
        // Unresolved positions of this slice are draws; later slices read them as final.
        for (std::size_t i = 0; i < size; ++i)
            if (isValid[i] && (res[i] & 3) == UNKNOWN && (slice < 0 || progress(i) == slice)) res[i] = DRAW;
    };
    if (sliced)
        for (int slice = 12; slice >= 0; --slice) solve(slice);
    else
        solve(-1);

    t->data.assign((size + 3) / 4, 0);
    for (std::size_t i = 0; i < size; ++i) {
        int v = res[i] & 3;
        if (v == UNKNOWN && isValid[i]) v = DRAW;
        t->data[i >> 2] |= static_cast<std::uint8_t>(v << ((i & 3) * 2));
    }
    Table* p = t.get();
    gOwned.push_back(std::move(t));
    gBytes.fetch_add(p->data.size());
    gCount.fetch_add(1);
    gTables[id].store(p, std::memory_order_release);
    return p;
}

// ---------------------------------------------------------------------------------------------
// Background worker

// The worker thread is detached and may still wait at program exit, so its synchronisation
// objects are never destroyed.
std::mutex& gQueueMutex = *new std::mutex;
std::condition_variable& gQueueCv = *new std::condition_variable;
std::condition_variable& gDoneCv = *new std::condition_variable;  // a table was finished
std::deque<int>& gQueue = *new std::deque<int>;
bool gBusy = false;
bool gWorkerStarted = false;

void workerLoop() {
    std::unique_lock<std::mutex> lk(gQueueMutex);
    while (true) {
        gQueueCv.wait(lk, [] { return !gQueue.empty(); });
        const int id = gQueue.front();
        gQueue.pop_front();
        gBusy = true;
        lk.unlock();
        {
            std::lock_guard<std::mutex> g(gGenMutex);
            generate(id / SET_CODES, id % SET_CODES);
        }
        lk.lock();
        gBusy = false;
        gDoneCv.notify_all();
    }
}

bool rawFromPosition(const Position& pos, Raw& r) {
    if (pos.pieceCount() > MAX_PIECES) return false;
    r.k[0] = pos.kingSq(Color::WHITE).index();
    r.k[1] = pos.kingSq(Color::BLACK).index();
    r.stm = pos.sideToMove() == Color::WHITE ? 0 : 1;
    r.n = 0;
    static constexpr std::pair<PieceType::underlying, int> kinds[] = {
        {PieceType::PAWN, PAWN}, {PieceType::KNIGHT, KNIGHT}, {PieceType::BISHOP, BISHOP},
        {PieceType::ROOK, ROOK}, {PieceType::QUEEN, QUEEN}};
    for (int c = 0; c < 2; ++c)
        for (const auto& [pt, type] : kinds) {
            U64 b = pos.pieces(PieceType(pt), c == 0 ? Color::WHITE : Color::BLACK).getBits();
            for (; b; b &= b - 1) {
                r.sq[r.n] = lsb(b);
                r.type[r.n] = type;
                r.color[r.n] = c;
                ++r.n;
            }
        }
    return true;
}

// Materials with at most 4 pieces reachable from a position with at most 6 pieces.
void reachable(const std::vector<int>& white, const std::vector<int>& black, std::vector<int>& out) {
    const int total = 2 + static_cast<int>(white.size() + black.size());
    if (total <= MAX_PIECES) {
        Raw r;
        r.n = 0;
        for (int t : white) r.add(t, 0);
        for (int t : black) r.add(t, 1);
        int wcode, bcode;
        bool swap;
        materialOf(r, wcode, bcode, swap);
        const int id = wcode * SET_CODES + bcode;
        for (int x : out)
            if (x == id) return;
        out.push_back(id);
        return;  // smaller tables are generated on demand inside generate()
    }
    // remove one piece (capture) or promote one pawn
    for (int side = 0; side < 2; ++side) {
        const auto& s = side == 0 ? white : black;
        for (std::size_t i = 0; i < s.size(); ++i) {
            std::vector<int> w = white, b = black;
            auto& m = side == 0 ? w : b;
            m.erase(m.begin() + static_cast<long>(i));
            reachable(w, b, out);
        }
    }
}

// Queues the missing tables and returns the materials that `pos` needs.
std::vector<int> schedule(const Position& pos) {
    if (!gEnabled.load() || pos.pieceCount() > MAX_PIECES + 2) return {};
    std::vector<int> white, black;
    static constexpr std::pair<PieceType::underlying, int> kinds[] = {
        {PieceType::PAWN, PAWN}, {PieceType::KNIGHT, KNIGHT}, {PieceType::BISHOP, BISHOP},
        {PieceType::ROOK, ROOK}, {PieceType::QUEEN, QUEEN}};
    for (int c = 0; c < 2; ++c)
        for (const auto& [pt, type] : kinds)
            for (int k = pos.pieces(PieceType(pt), c == 0 ? Color::WHITE : Color::BLACK).count(); k > 0; --k)
                (c == 0 ? white : black).push_back(type);
    std::vector<int> ids;
    reachable(white, black, ids);
    std::lock_guard<std::mutex> lk(gQueueMutex);
    if (!gWorkerStarted) {
        std::thread(workerLoop).detach();
        gWorkerStarted = true;
    }
    for (int id : ids) {
        if (gTables[id].load()) continue;
        bool queued = false;
        for (int q : gQueue) queued |= q == id;
        if (!queued) gQueue.push_back(id);
    }
    gQueueCv.notify_all();
    return ids;
}

}  // namespace

void setEnabled(bool on) { gEnabled.store(on); }
bool enabled() { return gEnabled.load(); }

void prepare(const Position& pos) { schedule(pos); }

void prepareAndWait(const Position& pos) {
    const std::vector<int> ids = schedule(pos);
    // Only the tables of this position count: other threads may have queued more (FR-160). An idle
    // worker ends the wait as well, in case a table could not be computed.
    std::unique_lock<std::mutex> lk(gQueueMutex);
    gDoneCv.wait(lk, [&] {
        return (gQueue.empty() && !gBusy) || std::all_of(ids.begin(), ids.end(), [](int id) { return gTables[id].load() != nullptr; });
    });
}

int probe(const Position& pos) {
    if (!gEnabled.load(std::memory_order_relaxed) || pos.pieceCount() > MAX_PIECES) return PROBE_FAILED;
    if (!pos.board().castlingRights().isEmpty() || pos.board().enpassantSq() != chess::Square::NO_SQ)
        return PROBE_FAILED;
    Raw in;
    if (!rawFromPosition(pos, in)) return PROBE_FAILED;
    if (in.n == 0) return 0;
    int wcode, bcode;
    bool swap;
    materialOf(in, wcode, bcode, swap);
    const Table* t = gTables[wcode * SET_CODES + bcode].load(std::memory_order_acquire);
    if (!t) return PROBE_FAILED;
    const Raw r = normalize(*t, in, swap);
    const int v = t->get(indexOf(*t, r));
    return v == WIN ? 2 : v == LOSS ? -2 : v == DRAW ? 0 : PROBE_FAILED;
}

int tableCount() { return gCount.load(); }
std::size_t memoryBytes() { return gBytes.load(); }

}  // namespace sice::bitbase
