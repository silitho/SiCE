// SiCE – layer 5: tunable evaluation parameters (ARCHITECTURE: "Eval-Parameter heißen exakt wie
// bei Rodent und liegen in einer tunebaren Struktur").
// The slot list, internal names, defaults and ranges are those of Rodent IV (rodent.h, params.cpp,
// commit 5760f47, GPL-3). Profile/UCI names are the ones Rodent IV accepts in personality files.
#pragma once

#include <atomic>
#include <cstdint>

namespace sice {

class Options;

// Same order and names as Rodent IV's "enum Values".
enum EvalValue : int {
    P_MID, P_END, N_MID, N_END, B_MID, B_END, R_MID, R_END,
    Q_MID, Q_END, B_PAIR_MG, B_PAIR_EG, N_PAIR, R_PAIR, ELEPH, A_EXC,
    N_ATT1, N_ATT2, B_ATT1, B_ATT2, R_ATT1, R_ATT2, Q_ATT1, Q_ATT2,
    N_CHK, B_CHK, R_CHK, Q_CHK, Q_CONTACT, N_OWH_MG, N_OWH_EG, B_OWH_MG,
    B_OWH_EG, N_REACH_MG, N_REACH_EG, B_REACH_MG, B_REACH_EG, N_SH_MG, N_SH_EG, B_SH_MG,
    B_SH_EG, N_CL, R_OP, N_TRAP, N_BLOCK, K_NO_LUFT_MG, K_NO_LUFT_EG, K_CASTLE_KS,
    K_CASTLE_QS, B_TRAP_A2, B_TRAP_A3, B_BLOCK, B_FIANCH, B_BADF, B_KING, B_BF_MG,
    B_BF_EG, B_OPP_P, B_OWN_P, B_RETURN, P_SH_NONE, P_SH_2, P_SH_3, P_SH_4,
    P_SH_5, P_SH_6, P_SH_7, P_ST_OPEN, P_ST_3, P_ST_4, P_ST_5, ISO_MG,
    ISO_EG, ISO_OF, BK_MID, BK_END, BK_OPE, DB_MID, DB_END, PMG2,
    PMG3, PMG4, PMG5, PMG6, PMG7, PEG2, PEG3, PEG4,
    PEG5, PEG6, PEG7, P_BL_MUL, CMG2, CMG3, CMG4, CMG5,
    CMG6, CEG2, CEG3, CEG4, CEG5, CEG6, P_OURSTOP_MUL, P_OPPSTOP_MUL,
    P_DEFMUL, P_STOPMUL, P_BIND, P_BADBIND, P_ISL, P_BIGCHAIN, P_SMALLCHAIN, P_CS1,
    P_CS2, P_CS_EDGE, P_CSFAIL, ROF_MG, ROF_EG, RGH_MG, RGH_EG, RBH_MG,
    RBH_EG, RSR_MG, RSR_EG, ROQ_MG, ROQ_EG, RS2_MG, RS2_EG, QSR_MG,
    QSR_EG, R_BLOCK_MG, R_BLOCK_EG, W_MATERIAL, W_PRIM, W_SECO, W_OWN_ATT, W_OPP_ATT,
    W_OWN_MOB, W_OPP_MOB, W_FLAT, W_THREATS, W_TROPISM, W_PASSERS, W_SHIELD, W_STORM,
    W_MASS, W_CHAINS, W_STRUCT, W_LINES, W_OUTPOSTS, W_SPACE, P_MOB_MG, P_MOB_EG,
    N_CLOSED_MG, N_CLOSED_EG, R_CLOSED_MG, R_CLOSED_EG,  // not from Rodent IV: closed positions (FR-152)
    RE_PASSED, RE_KDIST, RE_CONN, RE_RPAWN, RE_KATT,     // not from Rodent IV: rook endgames (ME-292)
    TH_HANG_MG, TH_HANG_EG, TH_SAFEP_MG, TH_SAFEP_EG,    // not from Rodent IV: threats (ME-309)
    TH_PUSH_MG, TH_PUSH_EG, TH_QATT_MG, TH_QATT_EG,
    TH_MINOR_MG, TH_MINOR_EG, TH_RESTR_MG, TH_RESTR_EG,
    KA_CHK_N, KA_CHK_B, KA_CHK_R, KA_CHK_Q, KA_CHK2, KA_CHKW, KA_UNSAFE,  // not from Rodent IV: king attack (ME-342)
    KA_MANY, KA_FLANK, KA_FLDEF, KA_NDEF, KA_OPEN, KA_WALK, KA_NOQ, KA_MG, KA_EG,
    TH_MMAJ_MG, TH_MMAJ_EG, TH_ROOK_MG, TH_ROOK_EG,      // not from Rodent IV: more threats and pins (ME-1050)
    TH_KING_MG, TH_KING_EG, TH_KNQ_MG, TH_KNQ_EG,
    PIN_KING_MG, PIN_KING_EG, PIN_HIT_MG, PIN_HIT_EG,
    PIN_QUEEN_MG, PIN_QUEEN_EG, TH_DISC_MG, TH_DISC_EG,
    TH_FORK_MG, TH_FORK_EG, TH_HANG2_MG, TH_HANG2_EG,
    TH_MOVE_MG, TH_MOVE_EG,
    N_OF_VAL
};

// Compile switch of the closedness term (FR-152, SPEC EXT-91). Off: no measurable gain (ME-223, three
// parameter sets, 4000 games each, +-9 Elo); the four parameters are then stored only.
constexpr bool ClosednessTerm = false;

struct ParamInfo {
    const char* id;           // Rodent internal name (paramNames in rodent.h)
    const char* profileName;  // name used by Rodent profiles and UCI, nullptr if none
    int def, min, max;
};

extern const ParamInfo paramInfo[N_OF_VAL];

enum Side : int { WHITE_SIDE = 0, BLACK_SIDE = 1 };

// All evaluation parameters plus the tables derived from them. One global instance (evalParams)
// is read by all search threads; it is only changed between searches (setoption, profiles).
struct EvalParams {
    int values[N_OF_VAL];
    int keep[5];               // KeepPawn .. KeepQueen (indexed by piece type P..Q)
    int primaryPstStyle = 0;   // PrimaryPstStyle 0..4
    int secondaryPstStyle = 1; // SecondaryPstStyle 0..4
    int tempoMg = 14;          // Rodent hard-codes the tempo bonus (14, 7); kept here so the
    int tempoEg = 7;           // tuner can reach it. Not a UCI option (no Rodent name).
    int dynamism = 100;        // Dynamism (FR-153, SPEC EXT-77): percent for the dynamic terms

    // Derived tables (recalculate()).
    int mgMat[6], egMat[6];
    int mgPst[2][2][6][64];    // [primary/secondary][side][piece type][square]
    int egPst[2][2][6][64];
    int outpostPst[2][2][64];  // [knight/bishop][side][square] (unused: evaluate.cpp reads the Rodent tables)
    int defendedMg[2][64], defendedEg[2][64], phalanxMg[2][64], phalanxEg[2][64];
    int passedMg[2][8], passedEg[2][8], candMg[2][8], candEg[2][8];
    int backwardMg[8];
    int npTable[9], rpTable[9];
    int danger[512];

    void setDefaults();
    void recalculate();
    int& operator[](EvalValue v) { return values[v]; }
    int operator[](EvalValue v) const { return values[v]; }
};

extern EvalParams evalParams;

// True if SiCE evaluates the slot (directly or through a derived table). The other slots are
// stored only (SPEC PRF-06).
bool isEvaluated(int slot);

// Incremented on every parameter change; evaluation caches compare it and clear themselves.
extern std::atomic<std::uint32_t> evalParamsVersion;
void evalParamsChanged();

// Registers the Rodent evaluation parameters as UCI options (SPEC section 10, OPT-01):
// the profile names are listed by "uci"; the short forms (PawnValue sets Mg and Eg, PRF-04) and the
// internal Rodent names (N_ATT1, ...) are accepted by setoption but not listed.
void registerEvalOptions(Options& opts);

}  // namespace sice
