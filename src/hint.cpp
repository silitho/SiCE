// SiCE – tools: the theme of a move for the console command "hint 1" (FR-175, SPEC EXT-85).
//
// The first theme that fits is named, the most forcing ones first. Each one is checked on the
// board (or on the line of the search), so that the hint never claims something that is not there.
#include "hint.h"

#include <cstdlib>
#include <utility>

#include "search.h"

namespace sice {

namespace {

constexpr int PV_PLIES = 8;             // length of the line checked for a gain of material
constexpr int PV_GAIN = 200;            // gain that counts as winning material (SeeValue scale)
constexpr int OPENING_MOVES = 15;       // up to this move number a minor piece is "developed"
constexpr int ENDGAME_MATERIAL = 3000;  // pieces of both sides without pawns (SeeValue scale)

int valueOf(PieceType pt) { return SeeValue[static_cast<int>(pt)]; }

Bitboard attacksFrom(PieceType pt, Color c, Square sq, Bitboard occ) {
    if (pt == PieceType::PAWN) return chess::attacks::pawn(c, sq);
    if (pt == PieceType::KNIGHT) return chess::attacks::knight(sq);
    if (pt == PieceType::BISHOP) return chess::attacks::bishop(sq, occ);
    if (pt == PieceType::ROOK) return chess::attacks::rook(sq, occ);
    if (pt == PieceType::QUEEN) return chess::attacks::queen(sq, occ);
    return chess::attacks::king(sq);
}

bool isSlider(PieceType pt) {
    return pt == PieceType::BISHOP || pt == PieceType::ROOK || pt == PieceType::QUEEN;
}

// Pieces without pawns and kings, plus pawns if asked for.
int material(const Position& pos, Color c, bool pawns) {
    int sum = pawns ? pos.pieces(PieceType::PAWN, c).count() * valueOf(PieceType::PAWN) : 0;
    for (PieceType pt : {PieceType(PieceType::KNIGHT), PieceType(PieceType::BISHOP), PieceType(PieceType::ROOK),
                         PieceType(PieceType::QUEEN)})
        sum += pos.pieces(pt, c).count() * valueOf(pt);
    return sum;
}

bool mateInOne(Position pos) {
    Movelist moves;
    pos.legalMoves(moves);
    for (const Move& m : moves) {
        pos.makeMove(m);
        const bool mate = pos.inCheck() && !pos.hasLegalMove();
        pos.unmakeMove(m);
        if (mate) return true;
    }
    return false;
}

bool canWinMaterial(const Position& pos) {
    Movelist moves;
    pos.legalCaptures(moves);
    for (const Move& m : moves)
        if (pos.seeGe(m, valueOf(PieceType::PAWN))) return true;
    return false;
}

// The opponent can take the moved piece on `sq`, and no capture wins the material back at once.
// `gained` is the value of what the move itself took.
bool givesMaterial(Position after, Square sq, int gained) {
    const int loss = valueOf(after.pieceTypeOn(sq)) - gained;
    Movelist moves;
    after.legalCaptures(moves);
    for (const Move& m : moves) {
        if (m.to() != sq) continue;
        after.makeMove(m);
        Movelist answers;
        after.legalCaptures(answers);
        bool regained = false;
        for (const Move& a : answers) regained = regained || after.seeGe(a, loss - valueOf(PieceType::PAWN));
        after.unmakeMove(m);
        if (!regained) return true;
    }
    return false;
}

// A target worth attacking: the king, a clearly more valuable piece or an undefended piece.
bool isTarget(const Position& pos, Square sq, int attackerValue) {
    const PieceType pt = pos.pieceTypeOn(sq);
    if (pt == PieceType::KING) return true;
    if (pt == PieceType::PAWN) return false;
    return valueOf(pt) > attackerValue + 50 || !pos.board().isAttacked(sq, pos.pieceOn(sq).color());
}

int targets(const Position& pos, Square from, PieceType pt, Color us) {
    Bitboard b = attacksFrom(pt, us, from, pos.occupied()) & pos.us(~us);
    int n = 0;
    while (b) n += isTarget(pos, Square(b.pop()), valueOf(pt)) ? 1 : 0;
    return n;
}

// The slider on `from` attacks an enemy piece that shields its own king.
bool pinsPiece(const Position& pos, Square from, PieceType pt, Color us) {
    if (!isSlider(pt)) return false;
    const Square king = pos.kingSq(~us);
    const Bitboard occ = pos.occupied();
    const Bitboard direct = attacksFrom(pt, us, from, occ);
    if (direct.check(king.index())) return false;
    Bitboard b = direct & pos.us(~us);
    while (b) {
        const Square sq(b.pop());
        if (pos.pieceTypeOn(sq) == PieceType::PAWN) continue;
        if (attacksFrom(pt, us, from, occ ^ Bitboard::fromSquare(sq)).check(king.index())) return true;
    }
    return false;
}

// The move opens the line of another piece to a target.
bool discoversAttack(const Position& before, const Position& after, Move m, Color us) {
    Bitboard own = after.us(us) & before.us(us);  // without the moved piece
    while (own) {
        const Square sq(own.pop());
        const PieceType pt = after.pieceTypeOn(sq);
        if (!isSlider(pt) || sq == m.to()) continue;
        Bitboard fresh = attacksFrom(pt, us, sq, after.occupied()) & after.us(~us);
        fresh &= ~attacksFrom(pt, us, sq, before.occupied());
        while (fresh)
            if (isTarget(after, Square(fresh.pop()), valueOf(pt))) return true;
    }
    return false;
}

// Material won at the end of the line, counted after replies of the opponent only and at two such
// points in a row, so that a half-finished exchange does not count.
bool lineWinsMaterial(Position pos, const std::vector<Move>& pv) {
    const Color us = pos.sideToMove();
    const int start = material(pos, us, true) - material(pos, ~us, true);
    int last = 0, previous = 0, points = 0;
    for (std::size_t i = 0; i < pv.size() && i < PV_PLIES; ++i) {
        if (!pos.isLegal(pv[i])) break;
        pos.makeMove(pv[i]);
        if (i % 2 == 0) continue;
        previous = last;
        last = material(pos, us, true) - material(pos, ~us, true) - start;
        ++points;
    }
    return points >= 2 && last >= PV_GAIN && previous >= PV_GAIN;
}

bool isPassedPawn(const Position& pos, Square sq, Color us) {
    const int file = sq.index() & 7, rank = sq.index() >> 3;
    Bitboard b = pos.pieces(PieceType::PAWN, ~us);
    while (b) {
        const int p = b.pop();
        const bool ahead = us == Color::WHITE ? (p >> 3) > rank : (p >> 3) < rank;
        if (ahead && std::abs((p & 7) - file) <= 1) return false;
    }
    return true;
}

bool ownPawnOnFile(const Position& pos, int file, Color us) {
    Bitboard b = pos.pieces(PieceType::PAWN, us);
    while (b)
        if ((b.pop() & 7) == file) return true;
    return false;
}

// 0 for the four centre squares, 3 for the edge.
int centreDistance(Square sq) {
    const int file = sq.index() & 7, rank = sq.index() >> 3;
    const int df = file < 4 ? 3 - file : file - 4, dr = rank < 4 ? 3 - rank : rank - 4;
    return df > dr ? df : dr;
}

// Ideas of a quiet move without a tactical point.
std::string quietTheme(const Position& pos, const Position& after, Move m, Color us) {
    const PieceType pt = pos.movedPiece(m);
    const Square from = m.from(), to = m.to();
    if (pt == PieceType::PAWN) {
        if (isPassedPawn(pos, from, us)) return "advance a passed pawn";
        if (chess::attacks::pawn(us, to) & after.pieces(PieceType::PAWN, ~us)) return "a pawn break";
        if (centreDistance(to) == 0) return "fight for the centre";
    }
    if (pt == PieceType::KNIGHT || pt == PieceType::BISHOP) {
        const int home = us == Color::WHITE ? 0 : 7;
        if ((from.index() >> 3) == home && (to.index() >> 3) != home && pos.fullmoveNumber() <= OPENING_MOVES)
            return "develop a piece";
    }
    if (pt == PieceType::ROOK && (from.index() & 7) != (to.index() & 7) && !ownPawnOnFile(pos, to.index() & 7, us) &&
        ownPawnOnFile(pos, from.index() & 7, us))
        return "use an open file";
    if (pt == PieceType::KING) {
        const bool endgame = material(pos, us, false) + material(pos, ~us, false) <= ENDGAME_MATERIAL;
        if (endgame && centreDistance(to) < centreDistance(from)) return "activate the king";
    }
    return "improve your position";
}

// The first theme that fits, in English.
std::string findTheme(const Position& pos, Move best, const std::vector<Move>& pv, int score) {
    const Color us = pos.sideToMove();
    Movelist moves;
    pos.legalMoves(moves);
    if (moves.size() == 1) return "there is only one legal move";
    if (score >= VALUE_MATE_IN_MAX_PLY) return "mate in " + std::to_string((VALUE_MATE - score + 1) / 2);
    if (score <= -VALUE_MATE_IN_MAX_PLY) return "delay the mate";
    if (pos.inCheck()) return "answer the check";
    if (pos.isPromotion(best)) return "promote a pawn";
    if (best.typeOf() == Move::CASTLING) return "bring the king into safety";

    const bool capture = pos.isCapture(best);
    if (pos.isRecapture(best)) return "recapture";
    if (capture && pos.seeGe(best, valueOf(PieceType::PAWN))) return "win material";

    Position after = pos;
    after.makeMove(best);
    Position passed = pos;  // the opponent to move without our move: what is threatened
    passed.makeNullMove();
    if (mateInOne(passed) && !mateInOne(after)) return "stop a mate threat";
    if (!after.inCheck()) {
        Position again = after;
        again.makeNullMove();
        if (mateInOne(again)) return "threaten mate";
    }
    const PieceType pt = pos.movedPiece(best);
    const Square from = best.from(), to = best.to();
    const int gained = capture && best.typeOf() != Move::ENPASSANT ? valueOf(pos.pieceTypeOn(to)) : 0;
    if (!pos.seeGe(best, -valueOf(PieceType::PAWN)) && givesMaterial(after, to, gained)) return "a sacrifice";
    if (discoversAttack(pos, after, best, us)) return "a discovered attack";
    // A piece that is about to be exchanged attacks or pins nothing for long.
    const bool attacked = after.board().isAttacked(to, ~us);
    if (pt != PieceType::KING && pos.seeGe(best, 0) && !(capture && attacked)) {
        if (targets(after, to, pt, us) >= 2 && targets(pos, from, pt, us) < 2) return "a double attack";
        if (pinsPiece(after, to, pt, us) && !pinsPiece(pos, from, pt, us)) return "pin a piece";
    }
    if (lineWinsMaterial(pos, pv)) return "win material by force";
    if (capture) return attacked ? "an exchange" : "a capture";
    if (after.inCheck()) return "give check";
    if (canWinMaterial(passed) && !canWinMaterial(after)) return "meet a threat to your material";
    return quietTheme(pos, after, best, us);
}

std::string germanTheme(const std::string& theme) {
    static const std::pair<const char*, const char*> table[] = {
        {"there is only one legal move", "es gibt nur einen legalen Zug"},
        {"delay the mate", "das Matt hinauszögern"},
        {"answer the check", "das Schach abwehren"},
        {"promote a pawn", "einen Bauern umwandeln"},
        {"bring the king into safety", "den König in Sicherheit bringen"},
        {"recapture", "zurückschlagen"},
        {"win material", "Material gewinnen"},
        {"stop a mate threat", "eine Mattdrohung abwehren"},
        {"threaten mate", "Matt drohen"},
        {"a sacrifice", "ein Opfer"},
        {"a discovered attack", "ein Abzugsangriff"},
        {"a double attack", "ein Doppelangriff"},
        {"pin a piece", "eine Figur fesseln"},
        {"win material by force", "zwangsläufig Material gewinnen"},
        {"an exchange", "ein Abtausch"},
        {"a capture", "ein Schlagzug"},
        {"give check", "Schach geben"},
        {"meet a threat to your material", "eine Drohung gegen dein Material abwehren"},
        {"advance a passed pawn", "einen Freibauern vorrücken"},
        {"a pawn break", "ein Bauernhebel"},
        {"fight for the centre", "um das Zentrum kämpfen"},
        {"develop a piece", "eine Figur entwickeln"},
        {"use an open file", "eine offene Linie nutzen"},
        {"activate the king", "den König aktivieren"},
        {"improve your position", "deine Stellung verbessern"},
    };
    for (const auto& [english, german] : table)
        if (theme == english) return german;
    const std::string mate = "mate in ";
    return theme.compare(0, mate.size(), mate) == 0 ? "Matt in " + theme.substr(mate.size()) : theme;
}

}  // namespace

std::string hintTheme(const Position& pos, Move best, const std::vector<Move>& pv, int score, Language lang) {
    const std::string theme = findTheme(pos, best, pv, score);
    return lang == Language::German ? germanTheme(theme) : theme;
}

}  // namespace sice
