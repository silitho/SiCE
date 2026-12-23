// SiCE – tools: style numbers counted from games, shared by fingerprint (FR-131, FR-173) and
// playerstyle (FR-176). The aggressiveness values follow the EAS tool by Stefan Pohl.
#pragma once

#include <array>
#include <string>
#include <vector>

#include "position.h"

namespace sice {

struct StyleWin {
    int plies = 0;
    int sacPly = 0;  // ply at which the winner's first sacrifice is complete, 0 = none
};

struct StyleStats {
    int games = 0, decisive = 0;
    long plies = 0;                     // length of all games
    long moves = 0;                     // moves counted below
    long captures = 0, recaptures = 0;  // recapture: capture on the square of the previous capture
    long pawnStorm = 0;                 // pawn advances into the enemy half next to the enemy king
    long sacrifices = 0;                // moves that lose material by static exchange (SEE < 0)
    long checks = 0;
    int castledSides = 0, sides = 0;
    long castlePlySum = 0;
    std::vector<StyleWin> wins;
    int badDraws = 0, drawSides = 0;  // draws seen from each counted side

    // Counts a move before it is made; lastCaptureSq: target of the previous move if it captured, else -1.
    void countMove(const Position& pos, Move m, int lastCaptureSq);
};

// Material of one side after a move and the opponent's surplus over it.
struct SideMaterial {
    int queens, rooks, minors, pawns;
    int dQueens, dRooks, dMinors, dPawns;
};
using GameMaterial = std::vector<std::array<SideMaterial, 2>>;  // per ply, [0] White, [1] Black

std::array<SideMaterial, 2> materialOf(const Position& pos);
// Ply at which the first sacrifice of a side (0 White, 1 Black) is complete, 0 = none.
int firstSacrifice(const GameMaterial& game, int side);
// Bad draw for a side: drawn before the endgame or with material ahead (the other side
// sacrificed), but never when the side itself had been behind.
bool isBadDraw(const GameMaterial& game, int side, bool endgame);
// Endgame material as the EAS tool defines it for draws: few pieces on both sides, or few pawns.
bool isEndgame(const Position& pos);

// Prints the two columns side by side. `unit` names what the rates count: "plies" or "moves".
void printStyleTable(const std::string& title, const std::string& nameA, const StyleStats& a,
                     const std::string& nameB, const StyleStats& b, const std::string& unit);

}  // namespace sice
