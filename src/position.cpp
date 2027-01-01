// SiCE – layers 2 and 3: chess-library wrapper (FEN, notation, SEE, perft).
#include "position.h"

#include <algorithm>
#include <atomic>
#include <cctype>
#include <initializer_list>
#include <iterator>
#include <utility>
#include <sstream>

namespace sice {

namespace {

std::vector<std::string> splitWs(const std::string& s) {
    std::istringstream is(s);
    std::vector<std::string> out;
    std::string t;
    while (is >> t) out.push_back(t);
    return out;
}

// Sanity checks chess-library does not do on its own: one king per side, no pawns on the
// back ranks, the side not to move is not in check.
bool plausible(const chess::Board& b) {
    using chess::Bitboard;
    if (b.pieces(PieceType::KING, Color::WHITE).count() != 1) return false;
    if (b.pieces(PieceType::KING, Color::BLACK).count() != 1) return false;
    const std::uint64_t backRanks = 0xFF000000000000FFULL;
    if (b.pieces(PieceType::PAWN).getBits() & backRanks) return false;
    const Color them = ~b.sideToMove();
    if (b.isAttacked(b.kingSq(them), b.sideToMove())) return false;
    return true;
}

}  // namespace

Position::Position() { setStartpos(false); }

void Position::setStartpos(bool chess960) {
    setFen("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1", chess960);
}

std::string Position::chess960BackRank(int n) {
    std::string rank(8, ' ');
    // Places a piece on the i-th still empty square.
    auto place = [&rank](int i, char piece) {
        for (char& sq : rank)
            if (sq == ' ' && i-- == 0) {
                sq = piece;
                return;
            }
    };
    rank[static_cast<std::size_t>(2 * (n % 4) + 1)] = 'B';  // light square: b, d, f, h
    n /= 4;
    rank[static_cast<std::size_t>(2 * (n % 4))] = 'B';      // dark square: a, c, e, g
    n /= 4;
    place(n % 6, 'Q');
    n /= 6;
    // The ten ways to put two knights on five empty squares.
    static constexpr int KNIGHTS[10][2] = {{0, 1}, {0, 2}, {0, 3}, {0, 4}, {1, 2},
                                           {1, 3}, {1, 4}, {2, 3}, {2, 4}, {3, 4}};
    place(KNIGHTS[n][1], 'N');  // the higher index first, so the lower one still counts right
    place(KNIGHTS[n][0], 'N');
    for (char piece : {'R', 'K', 'R'}) place(0, piece);
    return rank;
}

std::string Position::chess960StartFen(int n) {
    const std::string white = chess960BackRank(n);
    std::string black, rooks, blackRooks;
    for (char c : white) black += static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    for (int file = 7; file >= 0; --file)  // king side first, as in KQkq
        if (white[static_cast<std::size_t>(file)] == 'R') {
            rooks += static_cast<char>('A' + file);
            blackRooks += static_cast<char>('a' + file);
        }
    return black + "/pppppppp/8/8/8/8/PPPPPPPP/" + white + " w " + rooks + blackRooks + " - 0 1";
}

bool Position::fenLooksLike960(const std::string& fen) {
    auto parts = splitWs(fen);
    if (parts.size() < 3) return false;
    for (char c : parts[2])
        if (c != '-' && c != 'K' && c != 'Q' && c != 'k' && c != 'q') return true;
    return false;
}

bool Position::setFen(const std::string& fenIn, bool chess960) {
    if (fenIn.size() > MAX_FEN_LENGTH) return false;  // ME-80: no valid FEN is that long
    auto parts = splitWs(fenIn);
    if (parts.size() < 2 || parts.size() > 6) return false;
    // Fill missing fields (castling, ep, clocks) with neutral defaults.
    static const char* defaults[] = {"", "", "-", "-", "0", "1"};
    for (std::size_t i = parts.size(); i < 6; ++i) parts.push_back(defaults[i]);
    if (parts[1] != "w" && parts[1] != "b") return false;
    // Validate the piece placement field: 8 ranks of 8 squares.
    {
        int ranks = 1, files = 0;
        for (char c : parts[0]) {
            if (c == '/') {
                if (files != 8) return false;
                ++ranks;
                files = 0;
            } else if (std::isdigit(static_cast<unsigned char>(c))) {
                if (c < '1' || c > '8') return false;
                files += c - '0';
            } else if (std::string("pnbrqkPNBRQK").find(c) != std::string::npos) {
                ++files;
            } else {
                return false;
            }
            if (files > 8) return false;
        }
        if (ranks != 8 || files != 8) return false;
    }
    for (int i : {4, 5})
        for (char c : parts[i])
            if (!std::isdigit(static_cast<unsigned char>(c))) return false;
    // Clocks (ME-80): halfmove clock 0-150 (75-move rule), fullmove number at most 4 digits.
    if (parts[4].size() > 3 || std::stoi(parts[4]) > MAX_HALFMOVE_CLOCK) return false;
    if (parts[5].size() > 4) return false;
    // Castling field: "-" or up to 4 different letters, KQkq (Chess960 also file letters).
    int castlingLetters = 0;
    if (parts[2] != "-") {
        const std::string allowed = chess960 ? "KQkqABCDEFGHabcdefgh" : "KQkq";
        for (std::size_t i = 0; i < parts[2].size(); ++i) {
            const char c = parts[2][i];
            if (allowed.find(c) == std::string::npos) return false;
            if (parts[2].find(c, i + 1) != std::string::npos) return false;
        }
        if (parts[2].size() > 4) return false;
        castlingLetters = static_cast<int>(parts[2].size());
    }
    // En passant field: "-" or a square on the 6th rank (White to move) or 3rd rank (Black).
    if (parts[3] != "-") {
        const std::string& ep = parts[3];
        if (ep.size() != 2 || ep[0] < 'a' || ep[0] > 'h') return false;
        if (ep[1] != (parts[1] == "w" ? '6' : '3')) return false;
    }

    std::string fen = parts[0] + " " + parts[1] + " " + parts[2] + " " + parts[3] + " " + parts[4] + " " + parts[5];

    chess::Board b;
    bool ok;
    if (chess960) {
        // X-FEN (KQkq) and Shredder-FEN (file letters) are both accepted by setXfen.
        ok = b.setXfen(fen);
    } else {
        b.set960(false);
        ok = b.setFen(fen);
    }
    if (!ok || !plausible(b)) return false;
    // Every castling letter must give a right: king and rook on their squares (ME-80).
    {
        using Side = chess::Board::CastlingRights::Side;
        const auto cr = b.castlingRights();
        int rights = 0;
        for (Color c : {Color::WHITE, Color::BLACK})
            for (Side sd : {Side::KING_SIDE, Side::QUEEN_SIDE}) rights += cr.has(c, sd) ? 1 : 0;
        if (rights != castlingLetters) return false;
    }
    board_ = b;
    history_.clear();
    keys_.clear();
    pfnStack_.clear();
    pstStack_.clear();
    pliesFromNull_ = 0;
    if (IncrementalPst) pstRefresh();
    return true;
}

// --- Incremental piece-square sums (FR-149) ---------------------------------------------------

void Position::pstRefresh() {
    const EvalParams& P = evalParams;
    PstSums s;
    for (int sd = 0; sd < 2; ++sd)
        for (int pt = 0; pt < 6; ++pt) {
            Bitboard bb = board_.pieces(PieceType(static_cast<PieceType::underlying>(pt)), sd == 0 ? Color::WHITE : Color::BLACK);
            while (bb) {
                const int sq = bb.pop();
                for (int k = 0; k < 2; ++k) {
                    s.mg[k][sd] += P.mgPst[k][sd][pt][sq];
                    s.eg[k][sd] += P.egPst[k][sd][pt][sq];
                }
            }
        }
    s.version = evalParamsVersion.load(std::memory_order_relaxed);
    pst_ = s;
}

// Called before m is made. Castling, and sums that belong to other parameters, are summed
// again after the move (version 0 makes makeMove call pstRefresh).
void Position::pstMove(Move m) {
    if (pst_.version != evalParamsVersion.load(std::memory_order_relaxed) || m.typeOf() == Move::CASTLING) {
        pst_.version = 0;
        return;
    }
    const EvalParams& P = evalParams;
    const int us = board_.sideToMove() == Color::WHITE ? 0 : 1, them = us ^ 1;
    const int from = m.from().index(), to = m.to().index();
    const int pt = static_cast<int>(board_.at<PieceType>(m.from()));
    const int newPt = m.typeOf() == Move::PROMOTION ? static_cast<int>(m.promotionType()) : pt;
    int capSq = -1, capPt = 0;
    if (m.typeOf() == Move::ENPASSANT) {
        capSq = (to & 7) | (from & 56);
        capPt = 0;
    } else if (board_.at(m.to()) != Piece::NONE) {
        capSq = to;
        capPt = static_cast<int>(board_.at<PieceType>(m.to()));
    }
    for (int k = 0; k < 2; ++k) {
        pst_.mg[k][us] += P.mgPst[k][us][newPt][to] - P.mgPst[k][us][pt][from];
        pst_.eg[k][us] += P.egPst[k][us][newPt][to] - P.egPst[k][us][pt][from];
        if (capSq >= 0) {
            pst_.mg[k][them] -= P.mgPst[k][them][capPt][capSq];
            pst_.eg[k][them] -= P.egPst[k][them][capPt][capSq];
        }
    }
}

bool Position::repeatsWithin(int plies) const {
    const int n = static_cast<int>(keys_.size());
    for (int i = 2; i <= plies && i <= n; i += 2)
        if (keys_[n - i] == board_.hash()) return true;
    return false;
}

// --- Upcoming repetition detection with cuckoo tables (FR-16) ---------------------------------
// Every reversible move of a non-pawn piece between two squares s1 < s2 has a key
// piece(s1) ^ piece(s2) ^ side. These 3668 keys are stored in two cuckoo tables, so that the
// XOR of the current key and an earlier key on the path can be looked up in O(1).
namespace {

struct Cuckoo {
    Key keys[8192] = {};
    Move moves[8192];
    Bitboard between[8192];  // squares strictly between from and to (empty for knight and king)
    static int h1(Key k) { return static_cast<int>(k & 0x1fff); }
    static int h2(Key k) { return static_cast<int>((k >> 16) & 0x1fff); }

    // Zobrist key of a placement given as {square, piece char} pairs. The keys come from
    // chess-library itself (its Zobrist table is not public), so they always match board hashes.
    static Key hashOf(std::initializer_list<std::pair<int, char>> pieces, bool white) {
        char sq[64];
        std::fill(std::begin(sq), std::end(sq), '.');
        for (auto& p : pieces) sq[p.first] = p.second;
        std::string fen;
        for (int r = 7; r >= 0; --r) {
            int empty = 0;
            for (int f = 0; f < 8; ++f) {
                const char c = sq[r * 8 + f];
                if (c == '.') {
                    ++empty;
                    continue;
                }
                if (empty) fen += char('0' + empty);
                empty = 0;
                fen += c;
            }
            if (empty) fen += char('0' + empty);
            if (r) fen += '/';
        }
        fen += white ? " w - - 0 1" : " b - - 0 1";
        chess::Board b(fen);
        return b.hash();
    }

    Cuckoo() {
        std::fill(std::begin(moves), std::end(moves), Move(Move::NO_MOVE));
        std::fill(std::begin(between), std::end(between), Bitboard(0));
        const PieceType types[] = {PieceType::KNIGHT, PieceType::BISHOP, PieceType::ROOK, PieceType::QUEEN,
                                   PieceType::KING};
        const char names[] = {'n', 'b', 'r', 'q', 'k'};
        for (bool white : {true, false})
            for (int t = 0; t < 5; ++t) {
                const PieceType pt = types[t];
                const char pc = white ? char(std::toupper(names[t])) : names[t];
                for (int a = 0; a < 64; ++a)
                    for (int b = a + 1; b < 64; ++b) {
                        const Square s1(a), s2(b);
                        Bitboard att(0), mask(0);
                        const Bitboard bbA = Bitboard::fromSquare(s1), bbB = Bitboard::fromSquare(s2);
                        if (pt == PieceType::KNIGHT) att = chess::attacks::knight(s1);
                        else if (pt == PieceType::KING) att = chess::attacks::king(s1);
                        else {
                            const bool rookLine = (chess::attacks::rook(s1, Bitboard(0)) & bbB) != Bitboard(0);
                            const bool bishopLine = (chess::attacks::bishop(s1, Bitboard(0)) & bbB) != Bitboard(0);
                            if ((rookLine && pt != PieceType::BISHOP) || (bishopLine && pt != PieceType::ROOK)) {
                                att = bbB;
                                mask = rookLine ? chess::attacks::rook(s1, bbB) & chess::attacks::rook(s2, bbA)
                                                : chess::attacks::bishop(s1, bbB) & chess::attacks::bishop(s2, bbA);
                            }
                        }
                        if (!(att & bbB)) continue;
                        // Two helper kings (or one opposing king for king moves) on squares away from s1, s2.
                        int helpers[2], h = 0;
                        for (int k : {0, 63, 7, 56, 27, 36})
                            if (h < 2 && k != a && k != b) helpers[h++] = k;
                        Key key;
                        if (pt == PieceType::KING) {
                            const char other = white ? 'k' : 'K';
                            key = hashOf({{a, pc}, {helpers[0], other}}, true) ^
                                  hashOf({{b, pc}, {helpers[0], other}}, false);
                        } else {
                            key = hashOf({{a, pc}, {helpers[0], 'K'}, {helpers[1], 'k'}}, true) ^
                                  hashOf({{b, pc}, {helpers[0], 'K'}, {helpers[1], 'k'}}, false);
                        }
                        Move move = Move::make<Move::NORMAL>(s1, s2);
                        int i = h1(key);
                        while (true) {  // cuckoo insertion: swap out the occupant until a slot is free
                            std::swap(keys[i], key);
                            std::swap(moves[i], move);
                            std::swap(between[i], mask);
                            if (move == Move::NO_MOVE) break;
                            i = (i == h1(key)) ? h2(key) : h1(key);
                        }
                    }
            }
    }
};

const Cuckoo& cuckoo() {
    static const Cuckoo table;
    return table;
}

}  // namespace

bool Position::hasUpcomingRepetition(int ply) const {
    const int end = std::min(halfmoveClock(), pliesFromNull_);
    if (end < 3) return false;
    const Cuckoo& ct = cuckoo();
    const Key original = board_.hash();
    const int n = static_cast<int>(keys_.size());
    const Bitboard occ = board_.occ();
    for (int i = 3; i <= end && i <= n; i += 2) {
        const Key moveKey = original ^ keys_[n - i];
        int j = Cuckoo::h1(moveKey);
        if (ct.keys[j] != moveKey) {
            j = Cuckoo::h2(moveKey);
            if (ct.keys[j] != moveKey) continue;
        }
        const Move m = ct.moves[j];
        const Square s1 = m.from(), s2 = m.to();
        // The path between the squares must be empty (the moving piece stands on one of them).
        if (ct.between[j] & occ) continue;
        // Only a repetition inside the search tree; the piece must belong to the side to move.
        if (ply <= i) continue;
        const Piece pc = board_.at(occ.check(s1.index()) ? s1 : s2);
        if (pc == Piece::NONE || pc.color() != sideToMove()) continue;
        return true;
    }
    return false;
}

// --- givesCheck with cached check information ---------------------------------------------
namespace {

// Same tables as chess-library's movegen::between (squares strictly between plus the second
// square) and movegen::line (the whole line through both squares), which are private there.
struct LineTables {
    std::uint64_t between[64][64] = {};
    std::uint64_t line[64][64] = {};
    LineTables() {
        chess::attacks::initAttacks();  // built during static initialisation: the slider tables must exist
        for (int a = 0; a < 64; ++a)
            for (int b = 0; b < 64; ++b) {
                for (const bool diag : {true, false}) {
                    auto att = [diag](int sq, std::uint64_t occ) {
                        return diag ? chess::attacks::bishop(Square(sq), Bitboard(occ)).getBits()
                                    : chess::attacks::rook(Square(sq), Bitboard(occ)).getBits();
                    };
                    const std::uint64_t empty = att(a, 0);
                    if (empty & (1ULL << b)) {
                        between[a][b] = att(a, 1ULL << b) & att(b, 1ULL << a);
                        line[a][b] = (empty & att(b, 0)) | (1ULL << a) | (1ULL << b);
                    }
                }
                between[a][b] |= 1ULL << b;
            }
    }
};

// A namespace-scope object instead of a function-local static: givesCheck and checkInfo run at
// almost every node and would otherwise check the initialisation guard each time.
const LineTables kLineTables;
inline const LineTables& lineTables() { return kLineTables; }

}  // namespace

const Position::CheckInfo& Position::checkInfo() const {
    const std::size_t idx = keys_.size();
    if (checkInfo_.size() <= idx) checkInfo_.resize(idx + 16);
    CheckInfo& ci = checkInfo_[idx];
    const Key key = board_.hash();
    if (ci.valid && ci.key == key) return ci;

    using chess::attacks;
    const Color us = board_.sideToMove(), them = ~us;
    const Square ksq = board_.kingSq(them);
    const Bitboard occ = board_.occ();
    const Bitboard bishop = attacks::bishop(ksq, occ), rook = attacks::rook(ksq, occ);
    ci.key = key;
    ci.valid = true;
    ci.ksq = ksq;
    ci.checkSq[0] = attacks::pawn(them, ksq).getBits();
    ci.checkSq[1] = attacks::knight(ksq).getBits();
    ci.checkSq[2] = bishop.getBits();
    ci.checkSq[3] = rook.getBits();
    ci.checkSq[4] = (bishop | rook).getBits();
    ci.checkSq[5] = 0;
    ci.checkSq[6] = 0;

    // Our sliders that would see the king on an empty board; a single piece between one of them
    // and the king (the other snipers left out, as in chess-library) is a candidate if it is ours.
    const std::uint64_t own = board_.us(us).getBits();
    std::uint64_t snipers =
        ((attacks::bishop(ksq, Bitboard(0)) & board_.pieces(PieceType::BISHOP, PieceType::QUEEN)) |
         (attacks::rook(ksq, Bitboard(0)) & board_.pieces(PieceType::ROOK, PieceType::QUEEN)))
            .getBits() &
        own;
    const std::uint64_t occSn = occ.getBits() ^ snipers;
    const LineTables& lt = lineTables();
    std::uint64_t disc = 0;
    while (snipers) {
        const int s = Bitboard(snipers).lsb();
        snipers &= snipers - 1;
        const std::uint64_t blocker = lt.between[ksq.index()][s] & occSn;
        if (blocker && !(blocker & (blocker - 1))) disc |= blocker & own;
    }
    ci.discoverers = disc;
    return ci;
}

bool Position::givesCheck(Move m) const {
    if (m.typeOf() != Move::NORMAL) return board_.givesCheck(m) != chess::CheckType::NO_CHECK;
    const CheckInfo& ci = checkInfo();
    const int from = m.from().index(), to = m.to().index();
    if (ci.checkSq[static_cast<int>(board_.at<PieceType>(m.from()))] & (1ULL << to)) return true;
    if (ci.discoverers & (1ULL << from)) return !(lineTables().line[from][to] & (1ULL << ci.ksq.index()));
    return false;
}

void Position::legalQuietChecks(Movelist& moves) const {
    Movelist quiets;
    legalQuiets(quiets);
    moves.clear();
    if (quiets.empty()) return;
    const CheckInfo& ci = checkInfo();
    const std::uint64_t kingBit = 1ULL << ci.ksq.index();
    for (const auto& m : quiets) {
        bool check;
        if (m.typeOf() != Move::NORMAL) {
            check = board_.givesCheck(m) != chess::CheckType::NO_CHECK;
        } else {
            const int from = m.from().index(), to = m.to().index();
            check = (ci.checkSq[static_cast<int>(board_.at<PieceType>(m.from()))] & (1ULL << to)) ||
                    ((ci.discoverers & (1ULL << from)) && !(lineTables().line[from][to] & kingBit));
        }
        if (check) moves.add(m);
    }
}

std::string Position::fen() const { return board_.getFen(true); }

bool Position::isRecapture(Move m) const {
    if (history_.empty() || !isCapture(m) || history_.back().to() != m.to()) return false;
    Position before = *this;
    const Move last = history_.back();
    before.unmakeMove(last);
    return before.isCapture(last);
}

bool Position::isLegal(Move m) const {
    if (m == Move::NO_MOVE || m == Move::NULL_MOVE) return false;
    return chess::movegen::isLegal(board_, m);
}

PieceType Position::capturedPiece(Move m) const {
    if (m.typeOf() == Move::ENPASSANT) return PieceType::PAWN;
    if (m.typeOf() == Move::CASTLING) return PieceType::NONE;
    return board_.at<PieceType>(m.to());
}

namespace {
std::atomic<int> gCastleNotation{0};
}

void setCastleNotation(CastleNotation n) { gCastleNotation.store(static_cast<int>(n)); }

std::string Position::toUciOut(Move m) const {
    if (m.typeOf() != Move::CASTLING || chess960()) return toUci(m);
    const auto n = static_cast<CastleNotation>(gCastleNotation.load(std::memory_order_relaxed));
    if (n == CastleNotation::OO) return m.to() > m.from() ? "O-O" : "O-O-O";
    if (n == CastleNotation::TakeRook) return chess::uci::moveToUci(m, true);
    return toUci(m);
}

Move Position::parseUci(const std::string& s) const {
    // Castling in the notation a GUI may use with CastleNotation O-O.
    if (s == "O-O" || s == "O-O-O" || s == "0-0" || s == "0-0-0") return parseSan(s == "0-0" ? "O-O" : s == "0-0-0" ? "O-O-O" : s);
    Movelist moves;
    legalMoves(moves);
    for (const auto& m : moves)
        if (toUci(m) == s) return m;
    // King takes rook (CastleNotation take) in standard chess.
    for (const auto& m : moves)
        if (m.typeOf() == Move::CASTLING && chess::uci::moveToUci(m, true) == s) return m;
    // Accept the standard e1g1 form for castling in Chess960 mode and vice versa where
    // unambiguous (chess-library handles both directions).
    Move m = chess::uci::uciToMove(board_, s);
    for (const auto& lm : moves)
        if (lm == m) return lm;
    return Move(Move::NO_MOVE);
}

Move Position::parseSan(const std::string& s) const {
    try {
        Move m = chess::uci::parseSan(board_, s);
        if (m == Move::NO_MOVE) return m;
        Movelist moves;
        legalMoves(moves);
        for (const auto& lm : moves)
            if (lm == m) return lm;
    } catch (...) {
    }
    return Move(Move::NO_MOVE);
}

Move Position::parseMove(const std::string& s) const {
    Move m = parseUci(s);
    if (m != Move::NO_MOVE) return m;
    // "0-0" style castling
    std::string t = s;
    for (auto& c : t)
        if (c == '0') c = 'O';
    return parseSan(t);
}

// Static exchange evaluation (swap algorithm) on the destination square.
bool Position::seeGe(Move m, int threshold) const {
    if (m.typeOf() != Move::NORMAL) return 0 >= threshold;  // castling, ep, promotion: treat as neutral

    const Square from = m.from(), to = m.to();
    int swap = SeeValue[static_cast<int>(capturedPiece(m))] - threshold;
    if (swap < 0) return false;
    swap = SeeValue[static_cast<int>(movedPiece(m))] - swap;
    if (swap <= 0) return true;

    using chess::attacks;
    std::uint64_t occ = (board_.occ().getBits() ^ (1ULL << from.index())) | (1ULL << to.index());
    const std::uint64_t bishops = (board_.pieces(PieceType::BISHOP) | board_.pieces(PieceType::QUEEN)).getBits();
    const std::uint64_t rooks = (board_.pieces(PieceType::ROOK) | board_.pieces(PieceType::QUEEN)).getBits();

    auto attackersTo = [&](std::uint64_t o) {
        std::uint64_t a = 0;
        a |= attacks::pawn(Color::BLACK, to).getBits() & board_.pieces(PieceType::PAWN, Color::WHITE).getBits();
        a |= attacks::pawn(Color::WHITE, to).getBits() & board_.pieces(PieceType::PAWN, Color::BLACK).getBits();
        a |= attacks::knight(to).getBits() & board_.pieces(PieceType::KNIGHT).getBits();
        a |= attacks::bishop(to, Bitboard(o)).getBits() & bishops;
        a |= attacks::rook(to, Bitboard(o)).getBits() & rooks;
        a |= attacks::king(to).getBits() & board_.pieces(PieceType::KING).getBits();
        return a & o;
    };

    std::uint64_t attackers = attackersTo(occ);
    Color stm = board_.sideToMove();
    int res = 1;

    while (true) {
        stm = ~stm;
        attackers &= occ;
        std::uint64_t stmAttackers = attackers & board_.us(stm).getBits();
        if (!stmAttackers) break;
        res ^= 1;

        std::uint64_t bb;
        if ((bb = stmAttackers & board_.pieces(PieceType::PAWN).getBits())) {
            if ((swap = SeeValue[0] - swap) < res) break;
            occ ^= bb & (0 - bb);
            attackers |= attacks::bishop(to, Bitboard(occ)).getBits() & bishops;
        } else if ((bb = stmAttackers & board_.pieces(PieceType::KNIGHT).getBits())) {
            if ((swap = SeeValue[1] - swap) < res) break;
            occ ^= bb & (0 - bb);
        } else if ((bb = stmAttackers & board_.pieces(PieceType::BISHOP).getBits())) {
            if ((swap = SeeValue[2] - swap) < res) break;
            occ ^= bb & (0 - bb);
            attackers |= attacks::bishop(to, Bitboard(occ)).getBits() & bishops;
        } else if ((bb = stmAttackers & board_.pieces(PieceType::ROOK).getBits())) {
            if ((swap = SeeValue[3] - swap) < res) break;
            occ ^= bb & (0 - bb);
            attackers |= attacks::rook(to, Bitboard(occ)).getBits() & rooks;
        } else if ((bb = stmAttackers & board_.pieces(PieceType::QUEEN).getBits())) {
            if ((swap = SeeValue[4] - swap) < res) break;
            occ ^= bb & (0 - bb);
            attackers |= (attacks::bishop(to, Bitboard(occ)).getBits() & bishops) |
                         (attacks::rook(to, Bitboard(occ)).getBits() & rooks);
        } else {
            // King: can only capture if the opponent has no attackers left.
            return (attackers & ~board_.us(stm).getBits()) ? res ^ 1 : res;
        }
    }
    return res != 0;
}

std::uint64_t perft(Position& pos, int depth) {
    Movelist moves;
    pos.legalMoves(moves);
    if (depth <= 1) return depth <= 0 ? 1 : static_cast<std::uint64_t>(moves.size());
    std::uint64_t nodes = 0;
    for (const auto& m : moves) {
        pos.makeMove(m);
        nodes += perft(pos, depth - 1);
        pos.unmakeMove(m);
    }
    return nodes;
}

}  // namespace sice
