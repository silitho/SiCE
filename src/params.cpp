// SiCE – layer 5: tunable evaluation parameters, names and ranges of Rodent IV (GPL-3).
#include "params.h"

#include <algorithm>
#include <functional>
#include <string>
#include <utility>

#include "options.h"
#include "rodent_tables.h"

namespace sice {

// {internal name, profile name, default, min, max} – names and ranges from Rodent IV
// cParam::DefaultWeights(). The defaults are the Rodent IV values Texel-tuned on SiCE self-play
// games (tools/tuner, version 0.3.23) and then on 180,000 self-play positions scored by
// Stockfish (tuner --lambda 0, ME-309). Piece values use the 0..1200 range of Rodent's UCI options.
const ParamInfo paramInfo[N_OF_VAL] = {
    {"P_MID", "PawnValueMg", 67, 0, 1200},
    {"P_END", "PawnValueEg", 126, 0, 1200},
    {"N_MID", "KnightValueMg", 500, 0, 1200},
    {"N_END", "KnightValueEg", 378, 0, 1200},
    {"B_MID", "BishopValueMg", 528, 0, 1200},
    {"B_END", "BishopValueEg", 410, 0, 1200},
    {"R_MID", "RookValueMg", 487, 0, 1200},
    {"R_END", "RookValueEg", 716, 0, 1200},
    {"Q_MID", "QueenValueMg", 1114, 0, 1200},
    {"Q_END", "QueenValueEg", 1103, 0, 1200},
    {"B_PAIR_MG", "BishopPairMg", 51, -100, 100},
    {"B_PAIR_EG", "BishopPairEg", 51, -100, 100},
    {"N_PAIR", "KnightPair", -2, -50, 50},
    {"R_PAIR", "RookPair", 6, -50, 50},
    {"ELEPH", "MinorVsQueen", -50, -50, 50},
    {"A_EXC", "ExchangeImbalance", 64, -200, 200},
    {"N_ATT1", nullptr, 5, 0, 50},
    {"N_ATT2", nullptr, 3, 0, 50},
    {"B_ATT1", nullptr, 3, 0, 50},
    {"B_ATT2", nullptr, 0, 0, 50},
    {"R_ATT1", nullptr, 1, 0, 50},
    {"R_ATT2", nullptr, 0, 0, 50},
    {"Q_ATT1", nullptr, 7, 0, 50},
    {"Q_ATT2", nullptr, 0, 0, 50},
    {"N_CHK", nullptr, 14, 0, 50},
    {"B_CHK", nullptr, 14, 0, 50},
    {"R_CHK", nullptr, 20, 0, 50},
    {"Q_CHK", nullptr, 8, 0, 50},
    {"Q_CONTACT", nullptr, 0, 0, 50},
    {"N_OWH_MG", nullptr, -14, -50, 0},
    {"N_OWH_EG", nullptr, 0, -50, 0},
    {"B_OWH_MG", nullptr, -20, -50, 0},
    {"B_OWH_EG", nullptr, -30, -50, 0},
    {"N_REACH_MG", nullptr, 12, 0, 50},
    {"N_REACH_EG", nullptr, 20, 0, 50},
    {"B_REACH_MG", nullptr, 8, 0, 50},
    {"B_REACH_EG", nullptr, 4, 0, 50},
    {"N_SH_MG", nullptr, 9, 0, 50},
    {"N_SH_EG", nullptr, 23, 0, 50},
    {"B_SH_MG", nullptr, 6, 0, 50},
    {"B_SH_EG", nullptr, 9, 0, 50},
    {"N_CL", "KnightLikesClosed", 10, -50, 50},
    {"R_OP", "RookLikesOpen", -4, -50, 50},
    {"N_TRAP", nullptr, -108, -300, 0},
    {"N_BLOCK", "blockedcpawn", -6, -50, 0},
    {"K_NO_LUFT_MG", nullptr, 0, -50, 0},
    {"K_NO_LUFT_EG", nullptr, -39, -50, 0},
    {"K_CASTLE_KS", nullptr, 45, 0, 50},
    {"K_CASTLE_QS", nullptr, 16, 0, 50},
    {"B_TRAP_A2", nullptr, -109, -300, 0},
    {"B_TRAP_A3", nullptr, -24, -300, 0},
    {"B_BLOCK", nullptr, -64, -100, 0},
    {"B_FIANCH", "FianchBase", 23, 0, 50},
    {"B_BADF", nullptr, -45, -50, 0},
    {"B_KING", "FianchKing", 21, 0, 100},
    {"B_BF_MG", nullptr, -17, -50, 0},
    {"B_BF_EG", nullptr, 0, -50, 0},
    {"B_OPP_P", nullptr, -2, -50, 0},
    {"B_OWN_P", nullptr, -2, -50, 0},
    {"B_RETURN", "ReturningB", 0, 0, 50},
    {"P_SH_NONE", nullptr, -27, -50, 50},
    {"P_SH_2", nullptr, 16, -50, 50},
    {"P_SH_3", nullptr, 5, -50, 50},
    {"P_SH_4", nullptr, -6, -50, 50},
    {"P_SH_5", nullptr, -8, -50, 50},
    {"P_SH_6", nullptr, 2, -50, 50},
    {"P_SH_7", nullptr, -3, -50, 50},
    {"P_ST_OPEN", nullptr, -10, -50, 50},
    {"P_ST_3", nullptr, -19, -50, 50},
    {"P_ST_4", nullptr, -25, -50, 50},
    {"P_ST_5", nullptr, -8, -50, 50},
    {"ISO_MG", "IsolatedPawnMg", -7, -50, 0},
    {"ISO_EG", "IsolatedPawnEg", 0, -50, 0},
    {"ISO_OF", "IsolatedOnOpenMg", -13, -50, 0},
    {"BK_MID", "BackwardPawnMg", -5, -50, 0},
    {"BK_END", "BackwardPawnEg", 0, -50, 0},
    {"BK_OPE", "BackwardOnOpenMg", -10, -50, 0},
    {"DB_MID", "DoubledPawnMg", -4, -50, 0},
    {"DB_END", "DoubledPawnEg", -34, -50, 0},
    {"PMG2", nullptr, 0, 0, 300},
    {"PMG3", nullptr, 0, 0, 300},
    {"PMG4", nullptr, 0, 0, 300},
    {"PMG5", nullptr, 19, 0, 300},
    {"PMG6", nullptr, 66, 0, 300},
    {"PMG7", nullptr, 272, 0, 300},
    {"PEG2", nullptr, 0, 0, 300},
    {"PEG3", nullptr, 15, 0, 300},
    {"PEG4", nullptr, 46, 0, 300},
    {"PEG5", nullptr, 100, 0, 300},
    {"PEG6", nullptr, 200, 0, 300},
    {"PEG7", nullptr, 300, 0, 300},
    {"P_BL_MUL", nullptr, 50, 0, 50},
    {"CMG2", nullptr, 0, 0, 300},
    {"CMG3", nullptr, 0, 0, 300},
    {"CMG4", nullptr, 4, 0, 300},
    {"CMG5", nullptr, 35, 0, 300},
    {"CMG6", nullptr, 149, 0, 300},
    {"CEG2", nullptr, 0, 0, 300},
    {"CEG3", nullptr, 2, 0, 300},
    {"CEG4", nullptr, 15, 0, 300},
    {"CEG5", nullptr, 43, 0, 300},
    {"CEG6", nullptr, 171, 0, 300},
    {"P_OURSTOP_MUL", nullptr, 50, 0, 50},
    {"P_OPPSTOP_MUL", nullptr, 39, 0, 50},
    {"P_DEFMUL", nullptr, 33, 0, 50},
    {"P_STOPMUL", nullptr, 29, 0, 50},
    {"P_BIND", nullptr, 11, 0, 50},
    {"P_BADBIND", nullptr, 7, 0, 50},
    {"P_ISL", nullptr, 6, 0, 50},
    {"P_BIGCHAIN", nullptr, 24, 0, 50},
    {"P_SMALLCHAIN", nullptr, 47, 0, 50},
    {"P_CS1", nullptr, 0, 0, 50},
    {"P_CS2", nullptr, 50, 0, 50},
    {"P_CS_EDGE", nullptr, 0, 0, 50},
    {"P_CSFAIL", nullptr, 0, 0, 50},
    {"ROF_MG", nullptr, 50, 0, 50},
    {"ROF_EG", nullptr, 7, 0, 50},
    {"RGH_MG", nullptr, 23, 0, 50},
    {"RGH_EG", nullptr, 23, 0, 50},
    {"RBH_MG", nullptr, 7, 0, 50},
    {"RBH_EG", nullptr, 1, 0, 50},
    {"RSR_MG", nullptr, 5, 0, 50},
    {"RSR_EG", nullptr, 17, 0, 50},
    {"ROQ_MG", nullptr, 8, 0, 50},
    {"ROQ_EG", nullptr, 29, 0, 50},
    {"RS2_MG", nullptr, 50, 0, 50},
    {"RS2_EG", nullptr, 41, 0, 50},
    {"QSR_MG", nullptr, 0, 0, 50},
    {"QSR_EG", nullptr, 23, 0, 50},
    {"R_BLOCK_MG", nullptr, -47, -100, 0},
    {"R_BLOCK_EG", nullptr, -76, -100, 0},
    {"W_MATERIAL", "Material", 100, 0, 200},
    {"W_PRIM", "PrimaryPstWeight", 58, 0, 200},
    {"W_SECO", "SecondaryPstWeight", 40, 0, 200},
    {"W_OWN_ATT", "OwnAttack", 110, 0, 500},
    {"W_OPP_ATT", "OppAttack", 110, 0, 500},
    {"W_OWN_MOB", "OwnMobility", 50, 0, 500},
    {"W_OPP_MOB", "OppMobility", 50, 0, 500},
    {"W_FLAT", "FlatMobility", 50, 0, 500},
    {"W_THREATS", "PiecePressure", 109, 0, 500},
    {"W_TROPISM", "KingTropism", 25, -500, 500},
    {"W_PASSERS", "PassedPawns", 102, 0, 500},
    {"W_SHIELD", "PawnShield", 120, 0, 500},
    {"W_STORM", "PawnStorm", 95, 0, 500},
    {"W_MASS", "PawnMass", 98, 0, 500},
    {"W_CHAINS", "PawnChains", 100, 0, 500},
    {"W_STRUCT", "PawnStructure", 113, 0, 500},
    {"W_LINES", "Lines", 109, 0, 500},
    {"W_OUTPOSTS", "Outposts", 73, 0, 500},
    {"W_SPACE", "Space", 0, 0, 500},
    {"P_MOB_MG", nullptr, 5, 0, 50},
    {"P_MOB_EG", nullptr, 13, 0, 50},
    // Not from Rodent IV (FR-152): fitted on self-play games, only used with ClosednessTerm.
    {"N_CLOSED_MG", nullptr, -3, -50, 50},
    {"N_CLOSED_EG", nullptr, 4, -50, 50},
    {"R_CLOSED_MG", nullptr, -2, -50, 50},
    {"R_CLOSED_EG", nullptr, -2, -50, 50},
    // Not from Rodent IV (ME-292): rook endgames, fitted on positions scored by Stockfish.
    {"RE_PASSED", nullptr, 45, 0, 50},
    {"RE_KDIST", nullptr, 18, 0, 50},
    {"RE_CONN", nullptr, 37, 0, 50},
    {"RE_RPAWN", nullptr, -31, -50, 0},
    {"RE_KATT", nullptr, 46, 0, 50},
    // Not from Rodent IV (ME-309): more threats, fitted on positions scored by Stockfish.
    {"TH_HANG_MG", nullptr, 1, -100, 200},
    {"TH_HANG_EG", nullptr, 20, -100, 200},
    {"TH_SAFEP_MG", nullptr, 60, -100, 200},
    {"TH_SAFEP_EG", nullptr, -20, -100, 200},
    {"TH_PUSH_MG", nullptr, 30, -100, 200},
    {"TH_PUSH_EG", nullptr, 14, -100, 200},
    {"TH_QATT_MG", nullptr, 24, -100, 200},
    {"TH_QATT_EG", nullptr, -6, -100, 200},
    {"TH_MINOR_MG", nullptr, 12, -100, 200},
    {"TH_MINOR_EG", nullptr, 11, -100, 200},
    {"TH_RESTR_MG", nullptr, 9, -100, 200},
    {"TH_RESTR_EG", nullptr, -6, -100, 200},
    // Not from Rodent IV (ME-342): king attack, fitted on positions scored by Stockfish.
    {"KA_CHK_N", nullptr, 27, 0, 100},
    {"KA_CHK_B", nullptr, 10, 0, 100},
    {"KA_CHK_R", nullptr, 24, 0, 100},
    {"KA_CHK_Q", nullptr, 20, 0, 100},
    {"KA_CHK2", nullptr, 17, 0, 100},
    {"KA_CHKW", nullptr, 22, 0, 100},
    {"KA_UNSAFE", nullptr, -3, -50, 50},
    {"KA_MANY", nullptr, 6, 0, 50},
    {"KA_FLANK", nullptr, 4, 0, 20},
    {"KA_FLDEF", nullptr, -2, -20, 0},
    {"KA_NDEF", nullptr, 11, 0, 50},
    {"KA_OPEN", nullptr, 2, 0, 20},
    {"KA_WALK", nullptr, 8, 0, 50},
    {"KA_NOQ", nullptr, 78, 0, 100},
    {"KA_MG", nullptr, 126, 0, 300},
    {"KA_EG", nullptr, 0, 0, 300},
    {"TH_MMAJ_MG", nullptr, 27, -100, 200},
    {"TH_MMAJ_EG", nullptr, -33, -100, 200},
    {"TH_ROOK_MG", nullptr, 21, -100, 200},
    {"TH_ROOK_EG", nullptr, -9, -100, 200},
    {"TH_KING_MG", nullptr, 23, -100, 200},
    {"TH_KING_EG", nullptr, 26, -100, 200},
    {"TH_KNQ_MG", nullptr, 9, -100, 200},
    {"TH_KNQ_EG", nullptr, -4, -100, 200},
    {"PIN_KING_MG", nullptr, 33, -100, 200},
    {"PIN_KING_EG", nullptr, 67, -100, 200},
    {"PIN_HIT_MG", nullptr, 200, -100, 200},
    {"PIN_HIT_EG", nullptr, 178, -100, 200},
    {"PIN_QUEEN_MG", nullptr, 32, -100, 200},
    {"PIN_QUEEN_EG", nullptr, 35, -100, 200},
    {"TH_DISC_MG", nullptr, 68, -100, 200},
    {"TH_DISC_EG", nullptr, 58, -100, 200},
    {"TH_FORK_MG", nullptr, 24, -100, 200},
    {"TH_FORK_EG", nullptr, 75, -100, 200},
    {"TH_HANG2_MG", nullptr, 69, -100, 200},
    {"TH_HANG2_EG", nullptr, 29, -100, 200},
    {"TH_MOVE_MG", nullptr, 34, -100, 200},
    {"TH_MOVE_EG", nullptr, 21, -100, 200},
};

EvalParams evalParams;
std::atomic<std::uint32_t> evalParamsVersion{1};

void evalParamsChanged() {
    evalParams.recalculate();
    evalParamsVersion.fetch_add(1, std::memory_order_relaxed);
}

void EvalParams::setDefaults() {
    for (int i = 0; i < N_OF_VAL; ++i) values[i] = paramInfo[i].def;
    for (int& k : keep) k = 0;
    primaryPstStyle = 0;
    secondaryPstStyle = 1;
    tempoMg = 14;
    tempoEg = 7;
    dynamism = 100;
    recalculate();
}

void EvalParams::recalculate() {
    using namespace rodent;
    const int w = values[W_MATERIAL];
    const int mid[5] = {values[P_MID], values[N_MID], values[B_MID], values[R_MID], values[Q_MID]};
    const int end[5] = {values[P_END], values[N_END], values[B_END], values[R_END], values[Q_END]};
    for (int pt = 0; pt < 5; ++pt) {
        mgMat[pt] = mid[pt] * w / 100;
        egMat[pt] = end[pt] * w / 100;
    }
    mgMat[5] = egMat[5] = 0;

    const int styles[2] = {std::clamp(primaryPstStyle, 0, 4), std::clamp(secondaryPstStyle, 0, 4)};
    for (int sq = 0; sq < 64; ++sq) {
        for (int sd = 0; sd < 2; ++sd) {
            const int rs = sq ^ (sd * 56);
            for (int k = 0; k < 2; ++k) {
                const int s = styles[k];
                mgPst[k][sd][0][rs] = pstPawnMg[s][sq];
                egPst[k][sd][0][rs] = pstPawnEg[s][sq];
                mgPst[k][sd][1][rs] = pstKnightMg[s][sq];
                egPst[k][sd][1][rs] = pstKnightEg[s][sq];
                mgPst[k][sd][2][rs] = pstBishopMg[s][sq];
                egPst[k][sd][2][rs] = pstBishopEg[s][sq];
                mgPst[k][sd][3][rs] = pstRookMg[s][sq];
                egPst[k][sd][3][rs] = pstRookEg[s][sq];
                mgPst[k][sd][4][rs] = pstQueenMg[s][sq];
                egPst[k][sd][4][rs] = pstQueenEg[s][sq];
                mgPst[k][sd][5][rs] = pstKingMg[s][sq];
                egPst[k][sd][5][rs] = pstKingEg[s][sq];
            }
            outpostPst[0][sd][rs] = pstKnightOutpost[sq];
            outpostPst[1][sd][rs] = pstBishopOutpost[sq];
            defendedMg[sd][rs] = pstDefendedPawnMg[sq];
            defendedEg[sd][rs] = pstDefendedPawnEg[sq];
            phalanxMg[sd][rs] = pstPhalanxPawnMg[sq];
            phalanxEg[sd][rs] = pstPhalanxPawnEg[sq];
        }
    }

    // Passed pawn and candidate bonuses per rank (white rank r, black rank 7 - r).
    const int pmg[8] = {0, values[PMG2], values[PMG3], values[PMG4], values[PMG5], values[PMG6], values[PMG7], 0};
    const int peg[8] = {0, values[PEG2], values[PEG3], values[PEG4], values[PEG5], values[PEG6], values[PEG7], 0};
    const int cmg[8] = {0, values[CMG2], values[CMG3], values[CMG4], values[CMG5], values[CMG6], 0, 0};
    const int ceg[8] = {0, values[CEG2], values[CEG3], values[CEG4], values[CEG5], values[CEG6], 0, 0};
    for (int r = 0; r < 8; ++r) {
        passedMg[0][r] = passedMg[1][7 - r] = pmg[r];
        passedEg[0][r] = passedEg[1][7 - r] = peg[r];
        candMg[0][r] = candMg[1][7 - r] = cmg[r];
        candEg[0][r] = candEg[1][7 - r] = ceg[r];
    }

    // Backward pawns: central files are a bigger liability.
    const int fileAdj[8] = {3, 1, -1, -3, -3, -1, 1, 3};
    for (int f = 0; f < 8; ++f) backwardMg[f] = values[BK_MID] + fileAdj[f];

    for (int i = 0; i < 9; ++i) {
        npTable[i] = adj[i] * values[N_CL];
        rpTable[i] = adj[i] * values[R_OP];
    }

    // Non-linear king danger table (Rodent InitKingAttackTable).
    danger[0] = 0;
    for (int t = 0, i = 1; i < 512; ++i) {
        t = static_cast<int>(std::min(1280.0, std::min(0.027 * i * i, t + 8.0)));
        danger[i] = (t * 100) / 256;
    }
}

bool isEvaluated(int slot) {
    // PawnStructure is read but unused, as in Rodent IV (PRF-06). Every other slot is evaluated
    // since EXT-34 to EXT-36.
    if (!ClosednessTerm && slot >= N_CLOSED_MG && slot <= R_CLOSED_EG) return false;
    return slot >= 0 && slot < N_OF_VAL && slot != W_STRUCT;
}

namespace {

void addSpin(Options& opts, const std::string& name, int def, int min, int max, bool hidden,
             std::function<void(int)> apply) {
    Option& o = opts.add(name, OptionType::Spin, std::to_string(def), min, max, [apply = std::move(apply)](const Option& op) {
        apply(static_cast<int>(op.asInt()));
        evalParamsChanged();
    });
    o.hidden = hidden;
    o.profile = true;
}

}  // namespace

void registerEvalOptions(Options& opts) {
    evalParams.setDefaults();

    // Profile names in the order Rodent IV writes them in its personality files.
    static const EvalValue order[] = {
        P_MID, N_MID, B_MID, R_MID, Q_MID, P_END, N_END, B_END, R_END, Q_END,
    };
    for (EvalValue v : order) {
        const ParamInfo& p = paramInfo[v];
        addSpin(opts, p.profileName, p.def, p.min, p.max, false, [v](int x) { evalParams.values[v] = x; });
    }
    static const char* keepNames[5] = {"KeepPawn", "KeepKnight", "KeepBishop", "KeepRook", "KeepQueen"};
    for (int pt = 0; pt < 5; ++pt)
        addSpin(opts, keepNames[pt], 0, -500, 500, false, [pt](int x) { evalParams.keep[pt] = x; });
    for (int i = 0; i < N_OF_VAL; ++i) {
        const ParamInfo& p = paramInfo[i];
        if (!p.profileName || i <= Q_END) continue;
        const auto v = static_cast<EvalValue>(i);
        addSpin(opts, p.profileName, p.def, p.min, p.max, false, [v](int x) { evalParams.values[v] = x; });
    }
    // Not a Rodent parameter: one weight for all dynamic terms (FR-153, SPEC EXT-77).
    addSpin(opts, "Dynamism", 100, 0, 200, false, [](int x) { evalParams.dynamism = x; });
    addSpin(opts, "PrimaryPstStyle", 0, 0, 4, false, [](int x) { evalParams.primaryPstStyle = x; });
    addSpin(opts, "SecondaryPstStyle", 1, 0, 4, false, [](int x) { evalParams.secondaryPstStyle = x; });

    // Short forms (PRF-04): set the Mg and the Eg option, so both report the new value.
    static const char* shortNames[5][3] = {{"PawnValue", "PawnValueMg", "PawnValueEg"},
                                           {"KnightValue", "KnightValueMg", "KnightValueEg"},
                                           {"BishopValue", "BishopValueMg", "BishopValueEg"},
                                           {"RookValue", "RookValueMg", "RookValueEg"},
                                           {"QueenValue", "QueenValueMg", "QueenValueEg"}};
    auto addShort = [&opts](const char* const* n) {
        const Option* mg = opts.find(n[1]);
        const std::string def = mg->defaultValue;
        const auto lo = mg->min, hi = mg->max;
        Option& o = opts.add(n[0], OptionType::Spin, def, lo, hi,
                             [&opts, n](const Option& op) {
                                 opts.set(n[1], op.value);
                                 opts.set(n[2], op.value);
                             });
        o.hidden = true;
        o.profile = true;
    };
    for (auto& n : shortNames) addShort(n);

    // Internal Rodent names (for the tuner and Rodent tuning files); not listed by "uci".
    for (int i = 0; i < N_OF_VAL; ++i) {
        const ParamInfo& p = paramInfo[i];
        if (p.profileName && iequals(p.profileName, p.id)) continue;
        if (opts.find(p.id)) continue;
        const auto v = static_cast<EvalValue>(i);
        addSpin(opts, p.id, p.def, p.min, p.max, true, [v](int x) { evalParams.values[v] = x; });
    }
}

}  // namespace sice
