// SiCE – tools: a position in words for the command "explain" (FR-174, SPEC EXT-84).
//
// The evaluation decides what is said, for which side and in which order. The board only supplies
// the facts to it (which pawn, which piece). A fact is named only if it speaks for the side the
// term favours; without such a fact the sentence stays general.
#include "explain.h"

#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <utility>

#include "params.h"
#include "rodent_tables.h"

namespace sice {

namespace {

constexpr int MIN_TERM = 15;          // smallest term worth a sentence (centipawns)
constexpr int BAD_PIECE = -15;        // a piece at or below this counts as badly placed
constexpr std::size_t MAX_FACTS = 3;  // facts per sentence

const char* const sideNames[2] = {"White", "Black"};
const char* const sideAdjectives[2] = {"white", "black"};
const char* const pieceNames[6] = {"pawn", "knight", "bishop", "rook", "queen", "king"};
const char* const numbers[9] = {"no", "a", "two", "three", "four", "five", "six", "seven", "eight"};

Color colorOf(int sd) { return sd == 0 ? Color::WHITE : Color::BLACK; }
PieceType typeOf(int pt) { return PieceType(static_cast<PieceType::underlying>(pt)); }
int relRank(int sq, int sd) { return sd == 0 ? sq >> 3 : 7 - (sq >> 3); }
std::string squareName(int sq) { return {static_cast<char>('a' + (sq & 7)), static_cast<char>('1' + (sq >> 3))}; }
bool lightSquare(int sq) { return (((sq >> 3) + (sq & 7)) & 1) != 0; }

std::string value(int cp) {
    char buf[32];
    std::snprintf(buf, sizeof(buf), "%+.2f", cp / 100.0);
    return buf;
}

// "a", "a and b", "a, b and c"
std::string join(const std::vector<std::string>& items) {
    std::string s;
    for (std::size_t i = 0; i < items.size(); ++i)
        s += (i == 0 ? "" : i + 1 == items.size() ? " and " : ", ") + items[i];
    return s;
}

// ": fact, fact", or nothing without facts.
std::string factList(const std::vector<std::string>& facts) {
    std::string s;
    for (std::size_t i = 0; i < facts.size() && i < MAX_FACTS; ++i) s += (i == 0 ? ": " : ", ") + facts[i];
    return s;
}

std::string pawnsOn(const std::string& kind, const std::vector<int>& squares) {
    std::vector<std::string> names;
    for (int sq : squares) names.push_back(squareName(sq));
    return kind + (squares.size() == 1 ? " pawn on " : " pawns on ") + join(names);
}

struct PieceInfo {
    int sq, type;
    Bitboard attacks;
    int moves;   // squares it can go to: not occupied by its own side, not attacked by enemy pawns
    int rating;  // piece-square tables and mobility for its own side, centipawns
};

class Explainer {
   public:
    Explainer(const Position& pos, const EvalTrace& trace) : pos_(pos), tr_(trace) {
        for (int sd = 0; sd < 2; ++sd) {
            for (int sq : squaresOf(sd, 0)) {
                pawns_[sd].push_back(sq);
                pawnAttacks_[sd] |= chess::attacks::pawn(colorOf(sd), Square(sq));
            }
            allAttacks_[sd] = pawnAttacks_[sd] | chess::attacks::king(pos.kingSq(colorOf(sd)));
        }
        for (int sd = 0; sd < 2; ++sd)
            for (int pt = 1; pt < 5; ++pt)
                for (int sq : squaresOf(sd, pt)) {
                    pieces_[sd].push_back(rate(sd, pt, sq));
                    allAttacks_[sd] |= pieces_[sd].back().attacks;
                }
    }

    std::vector<std::string> run() const {
        std::vector<std::string> lines;
        lines.push_back(verdict());
        if (tr_.scale != 64) lines.push_back(drawish());
        if (pos_.inCheck())
            lines.push_back(std::string(sideNames[static_cast<int>(pos_.sideToMove())]) + " is in check.");
        std::vector<std::pair<int, int>> terms;  // (blended value, term)
        for (int t = 0; t < T_NUM; ++t)
            if (std::abs(tr_.blended[t]) >= MIN_TERM) terms.emplace_back(tr_.blended[t], t);
        std::stable_sort(terms.begin(), terms.end(),
                         [](const auto& a, const auto& b) { return std::abs(a.first) > std::abs(b.first); });
        for (const auto& [v, t] : terms)
            lines.push_back(sentence(static_cast<EvalTerm>(t), v > 0 ? 0 : 1) + " (" + value(v) + ").");
        if (terms.empty()) lines.push_back("No part of the evaluation stands out.");
        for (int sd = 0; sd < 2; ++sd) {
            const std::string s = worstPiece(sd);
            if (!s.empty()) lines.push_back(s);
        }
        return lines;
    }

   private:
    std::vector<int> squaresOf(int sd, int pt) const {
        std::vector<int> v;
        Bitboard b = pos_.pieces(typeOf(pt), colorOf(sd));
        while (b) v.push_back(b.pop());
        return v;
    }
    int count(int sd, int pt) const { return pos_.pieces(typeOf(pt), colorOf(sd)).count(); }
    bool pawnAt(int sd, int sq) const {
        return std::find(pawns_[sd].begin(), pawns_[sd].end(), sq) != pawns_[sd].end();
    }
    bool pawnOnFile(int sd, int file) const {
        return std::any_of(pawns_[sd].begin(), pawns_[sd].end(), [&](int p) { return (p & 7) == file; });
    }
    // An enemy pawn on the same or (with `adjacent`) a neighbouring file ahead of the square.
    bool enemyPawnAhead(int sd, int sq, bool sameFile) const {
        return std::any_of(pawns_[sd ^ 1].begin(), pawns_[sd ^ 1].end(), [&](int p) {
            const int df = std::abs((p & 7) - (sq & 7));
            return (sameFile ? df <= 1 : df == 1) && relRank(p, sd) > relRank(sq, sd);
        });
    }

    PieceInfo rate(int sd, int pt, int sq) const {
        using namespace rodent;
        const EvalParams& P = evalParams;
        const Bitboard occ = pos_.occupied();
        const Square s(sq);
        PieceInfo info{sq, pt, Bitboard(0), 0, 0};
        if (pt == 1) info.attacks = chess::attacks::knight(s);
        if (pt == 2 || pt == 4) info.attacks |= chess::attacks::bishop(s, occ);
        if (pt == 3 || pt == 4) info.attacks |= chess::attacks::rook(s, occ);
        const Bitboard safe = info.attacks & ~pawnAttacks_[sd ^ 1];
        info.moves = (safe & ~pos_.us(colorOf(sd))).count();
        // Mobility as the evaluation counts it: a knight's own pieces block it, for the others
        // only own pawns do.
        const int cnt = pt == 1 ? info.moves : (safe & ~pos_.pieces(PieceType::PAWN, colorOf(sd))).count();
        static const int* const mobMg[5] = {nullptr, n_mob_mg_decreasing, b_mob_mg_decreasing, r_mob_mg_decreasing,
                                            q_mob_mg_decreasing};
        static const int* const mobEg[5] = {nullptr, n_mob_eg_decreasing, b_mob_eg_decreasing, r_mob_eg_decreasing,
                                            q_mob_eg_decreasing};
        const int mg = mobMg[pt][cnt] + (P.mgPst[0][sd][pt][sq] * P[W_PRIM] + P.mgPst[1][sd][pt][sq] * P[W_SECO]) / 100;
        const int eg = mobEg[pt][cnt] + (P.egPst[0][sd][pt][sq] * P[W_PRIM] + P.egPst[1][sd][pt][sq] * P[W_SECO]) / 100;
        info.rating = (mg * tr_.phase + eg * (24 - tr_.phase)) / 24;
        return info;
    }

    std::string verdict() const {
        const int v = std::abs(tr_.total);
        const std::string end = " (" + value(tr_.total) + " without a search).";
        if (v < 25) return "The position is about equal" + end;
        const std::string side = sideNames[tr_.total > 0 ? 0 : 1];
        if (v < 70) return side + " is slightly better" + end;
        if (v < 150) return side + " is better" + end;
        if (v < 300) return side + " is clearly better" + end;
        return side + " has a decisive advantage" + end;
    }

    std::string drawish() const {
        int sum = 0;
        for (int v : tr_.blended) sum += v;
        return std::string("The ending is drawish: ") + sideNames[sum > 0 ? 0 : 1] + "'s advantage counts only " +
               std::to_string(tr_.scale) + "/64.";
    }

    std::string sentence(EvalTerm t, int sd) const {
        const std::string side = sideNames[sd], other = sideNames[sd ^ 1];
        switch (t) {
            case T_MATERIAL: return material(sd);
            case T_PST: return pos_.us(colorOf(sd)).count() == 1 ? side + "'s king stands on the better square"
                                                                  : side + "'s pieces and pawns stand on better squares";
            case T_MOBILITY: return mobility(sd);
            case T_KING: return other + "'s king on " + squareName(kingSquare(sd ^ 1)) + " is less safe" +
                                factList(kingFacts(sd ^ 1));
            case T_PAWNS: return pawnStructure(sd);
            case T_PASSED: return passedPawns(sd);
            case T_THREATS: return side + " has the stronger threats" + factList(threatFacts(sd));
            case T_SPACE: return side + " controls more space in the centre";
            case T_PIECES: return side + "'s pieces work better" + factList(pieceFacts(sd));
            case T_MATING: return mating(sd);
            case T_COMPLEXITY: return complexity(sd);
            default: return side + " has the move";
        }
    }

    // The term is positive for the stronger side, except with bishop and knight: there it is a
    // penalty for the distance of the defending king from the corners where the mate is possible.
    std::string mating(int sd) const {
        const bool cornerOnly = (tr_.blended[T_MATERIAL] > 0 ? 0 : 1) != sd;
        const int strong = cornerOnly ? sd ^ 1 : sd;
        return std::string("In this ending ") + sideNames[strong] + (cornerOnly ? " must" : " can") + " drive the " +
               sideAdjectives[strong ^ 1] + " king to " +
               (cornerOnly ? "a corner of the bishop's colour to mate" : "the edge and mate");
    }

    int kingSquare(int sd) const { return pos_.kingSq(colorOf(sd)).index(); }

    std::string material(int sd) const {
        std::vector<std::string> more, less;
        for (int pt = 4; pt >= 0; --pt) {
            const int d = count(sd, pt) - count(sd ^ 1, pt);
            if (d == 0) continue;
            const int n = std::min(std::abs(d), 8);
            (d > 0 ? more : less).push_back(std::string(numbers[n]) + " " + pieceNames[pt] + (n > 1 ? "s" : ""));
        }
        const bool pair = count(sd, 2) == 2 && count(sd ^ 1, 2) == 1;  // two extra bishops are named anyway
        const std::string side = sideNames[sd];
        if (!more.empty() && !less.empty())
            return side + " has " + join(more) + " for " + join(less) + (pair ? ", and the bishop pair" : "");
        if (!more.empty()) return side + " is up " + join(more);
        return "The material favours " + side;
    }

    std::string mobility(int sd) const {
        int n[2] = {0, 0};
        for (int s = 0; s < 2; ++s)
            for (const PieceInfo& p : pieces_[s]) n[s] += p.moves;
        std::string s = std::string(sideNames[sd]) + "'s pieces are more mobile";
        if (n[sd] > n[sd ^ 1])
            s += ": " + std::to_string(n[sd]) + " safe squares against " + std::to_string(n[sd ^ 1]);
        return s;
    }

    // Weaknesses of the king of side sd.
    std::vector<std::string> kingFacts(int sd) const {
        std::vector<std::string> facts;
        const int king = kingSquare(sd), file = king & 7;
        const Bitboard zone = chess::attacks::king(Square(king));
        const auto attackers = std::count_if(pieces_[sd ^ 1].begin(), pieces_[sd ^ 1].end(),
                                             [&](const PieceInfo& p) { return static_cast<bool>(p.attacks & zone); });
        if (attackers > 1)
            facts.push_back(std::string(numbers[std::min<std::ptrdiff_t>(attackers, 8)]) + " " +
                            sideAdjectives[sd ^ 1] + " pieces attack the squares around it");
        if (tr_.phase < 12) return facts;  // the rest counts in the opening and middlegame only
        std::vector<std::string> open;
        for (int f = std::max(0, file - 1); f <= std::min(7, file + 1); ++f)
            if (!pawnOnFile(sd, f)) open.push_back(std::string(1, static_cast<char>('a' + f)));
        if (!open.empty())
            facts.push_back("no pawn protects it on the " + join(open) + (open.size() == 1 ? " file" : " files"));
        if ((file == 3 || file == 4) && relRank(king, sd) < 2)
            facts.push_back(pos_.board().castlingRights().has(colorOf(sd)) ? "it has not castled yet"
                                                                           : "it can no longer castle");
        return facts;
    }

    struct PawnFaults {
        std::vector<int> isolated, backward;  // backward: only on half-open files
        std::vector<std::string> doubledFiles;
    };
    PawnFaults pawnFaults(int sd) const {
        PawnFaults w;
        for (int f = 0; f < 8; ++f)
            if (std::count_if(pawns_[sd].begin(), pawns_[sd].end(), [&](int p) { return (p & 7) == f; }) > 1)
                w.doubledFiles.push_back(std::string(1, static_cast<char>('a' + f)));
        for (int sq : pawns_[sd]) {
            bool neighbour = false, support = false;  // on a neighbouring file; there level or behind
            for (int p : pawns_[sd])
                if (std::abs((p & 7) - (sq & 7)) == 1) {
                    neighbour = true;
                    support |= relRank(p, sd) <= relRank(sq, sd);
                }
            if (!neighbour) w.isolated.push_back(sq);
            else if (!support && !pawnOnFile(sd ^ 1, sq & 7)) w.backward.push_back(sq);
        }
        return w;
    }

    std::string pawnStructure(int sd) const {
        const PawnFaults own = pawnFaults(sd), opp = pawnFaults(sd ^ 1);
        std::vector<std::string> facts;
        if (opp.isolated.size() > own.isolated.size()) facts.push_back(pawnsOn("isolated", opp.isolated));
        if (opp.doubledFiles.size() > own.doubledFiles.size())
            facts.push_back("doubled pawns on the " + join(opp.doubledFiles) +
                            (opp.doubledFiles.size() == 1 ? " file" : " files"));
        if (opp.backward.size() > own.backward.size()) facts.push_back(pawnsOn("backward", opp.backward));
        if (facts.empty()) return std::string(sideNames[sd]) + " has the better pawn structure";
        return std::string(sideNames[sd ^ 1]) + "'s pawn structure is weaker" + factList(facts);
    }

    std::vector<int> passers(int sd) const {
        std::vector<int> v;
        for (int sq : pawns_[sd])
            if (!enemyPawnAhead(sd, sq, true)) v.push_back(sq);
        std::stable_sort(v.begin(), v.end(), [&](int a, int b) { return relRank(a, sd) > relRank(b, sd); });
        return v;
    }

    std::string passedPawns(int sd) const {
        const std::vector<int> own = passers(sd), opp = passers(sd ^ 1);
        const std::string side = sideNames[sd], other = sideNames[sd ^ 1];
        if (own.empty()) return "The passed pawns favour " + side;
        if (!opp.empty())
            return side + "'s " + pawnsOn("passed", own) + (own.size() == 1 ? " is" : " are") + " stronger than " +
                   other + "'s " + pawnsOn("passed", opp);
        std::string s = side + " has " + (own.size() == 1 ? "a " : "") + pawnsOn("passed", own);
        if (own.size() == 1) {
            const int stop = own[0] + (sd == 0 ? 8 : -8);
            const bool isProtected = pawnAttacks_[sd].check(own[0]);
            const bool blocked = pos_.occupied().check(stop);
            if (isProtected) s += ", protected by a pawn";
            if (blocked) s += isProtected ? " but blocked" : ", but it is blocked";
        }
        return s;
    }

    // Pieces of the other side that side sd attacks with a pawn, or that nobody defends.
    std::vector<std::string> threatFacts(int sd) const {
        const int op = sd ^ 1;
        std::vector<std::string> facts;
        for (int pt = 4; pt >= 1; --pt)
            for (const PieceInfo& p : pieces_[op]) {
                if (p.type != pt || !allAttacks_[sd].check(p.sq)) continue;
                const std::string name =
                    std::string("the ") + sideAdjectives[op] + " " + pieceNames[pt] + " on " + squareName(p.sq);
                if (pawnAttacks_[sd].check(p.sq)) facts.push_back(name + " is attacked by a pawn");
                else if (!allAttacks_[op].check(p.sq)) facts.push_back(name + " is attacked and undefended");
            }
        return facts;
    }

    std::vector<std::string> pieceFacts(int sd) const {
        std::vector<std::string> facts;
        const int op = sd ^ 1;
        for (const PieceInfo& p : pieces_[sd]) {
            const std::string name = std::string(pieceNames[p.type]) + " on " + squareName(p.sq);
            const int rank = relRank(p.sq, sd), file = p.sq & 7;
            if (p.type <= 2 && rank >= 3 && rank <= 5 && file > 0 && file < 7 && pawnAttacks_[sd].check(p.sq) &&
                !enemyPawnAhead(sd, p.sq, false))
                facts.push_back("the " + name + " has an outpost");
            if (p.type == 3 && !pawnOnFile(sd, file) && !pawnOnFile(op, file))
                facts.push_back("the " + name + " has an open file");
            else if (p.type >= 3 && rank == 6 &&
                     (relRank(kingSquare(op), sd) == 7 ||
                      std::any_of(pawns_[op].begin(), pawns_[op].end(), [&](int s) { return relRank(s, sd) == 6; })))
                facts.push_back("the " + name + " is active on the " + (sd == 0 ? "7th" : "2nd") + " rank");
        }
        for (const PieceInfo& p : pieces_[op]) {
            if (p.type != 2) continue;
            const auto same = std::count_if(pawns_[op].begin(), pawns_[op].end(),
                                            [&](int s) { return lightSquare(s) == lightSquare(p.sq); });
            if (same >= 5)
                facts.push_back(std::string("the ") + sideAdjectives[op] + " bishop on " + squareName(p.sq) + " has " +
                                numbers[same] + " own pawns on its colour");
        }
        return facts;
    }

    std::string complexity(int sd) const {
        int eg = 0;  // the endgame value that the term corrects
        for (int t = 0; t < T_NUM; ++t)
            if (t != T_COMPLEXITY) eg += tr_.eg[t];
        const int better = eg > 0 ? 0 : 1;
        return std::string(sideNames[better]) + "'s endgame advantage is " + (better == sd ? "easier" : "harder") +
               " to convert than usual";
    }

    std::string worstPiece(int sd) const {
        const auto it = std::min_element(pieces_[sd].begin(), pieces_[sd].end(),
                                         [](const PieceInfo& a, const PieceInfo& b) { return a.rating < b.rating; });
        if (it == pieces_[sd].end() || it->rating > BAD_PIECE) return {};
        return std::string(sideNames[sd]) + "'s worst piece is the " + pieceNames[it->type] + " on " +
               squareName(it->sq) + ", with " + std::to_string(it->moves) + " safe square" +
               (it->moves == 1 ? "." : "s.");
    }

    const Position& pos_;
    const EvalTrace& tr_;
    std::vector<int> pawns_[2];
    std::vector<PieceInfo> pieces_[2];
    Bitboard pawnAttacks_[2], allAttacks_[2];
};

}  // namespace

std::vector<std::string> explainPosition(const Position& pos, const EvalTrace& trace) {
    return Explainer(pos, trace).run();
}

}  // namespace sice
