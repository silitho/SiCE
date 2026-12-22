// SiCE – tools: playing style of a person from PGN games (FR-176, SPEC EXT-86).
// Counts the style numbers of the fingerprint for the moves of one player and of the opponents.
// Then every profile in profiles/ chooses a move in the same positions of the player's games; the
// profile that agrees with the player most often is the most similar one.
#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <map>
#include <string>
#include <string_view>
#include <vector>

#include "options.h"
#include "output.h"
#include "pgnplayer.h"
#include "profile_parser.h"
#include "style.h"
#include "tt.h"
#include "uci.h"

namespace sice {

namespace {

constexpr int OPENING_PLIES = 16;  // these moves are often known theory and say little about style

// A position in which the player had a choice, and the move played.
struct Choice {
    std::string fen;
    Move move;
};

class PlayerVisitor : public chess::pgn::Visitor {
   public:
    explicit PlayerVisitor(const std::string& player) : player_(player) {}

    StyleStats own, other;
    int games = 0, used = 0, skipped = 0, badMoves = 0;
    int wins = 0, draws = 0, losses = 0, asWhite = 0;
    std::map<std::string, int> names;  // spellings found, with their number of games
    std::vector<Choice> choices;

    void startPgn() override {
        white_.clear();
        black_.clear();
        result_.clear();
        fen_.clear();
        variant_ = false;
        skip_ = false;
        moves_.clear();
    }
    void header(std::string_view key, std::string_view value) override {
        if (key == "White") white_ = std::string(value);
        else if (key == "Black") black_ = std::string(value);
        else if (key == "Result") result_ = std::string(value);
        else if (key == "FEN") fen_ = std::string(value);
        else if (key == "Variant") variant_ = !value.empty() && toLower(std::string(value)) != "standard";
    }
    void startMoves() override {
        ++games;
        plays_[0] = playerMatches(player_, white_);
        plays_[1] = playerMatches(player_, black_);
        if (!plays_[0] && !plays_[1]) {
            skip_ = true;
            skipPgn(true);
        }
    }
    void move(std::string_view move, std::string_view) override {
        if (!skip_) moves_.emplace_back(move);
    }
    void endPgn() override {
        skipPgn(false);
        if (skip_) return;
        Position pos;
        if (fen_.empty()) pos.setStartpos(false);
        const bool known = result_ == "1-0" || result_ == "0-1" || result_ == "1/2-1/2";
        if (variant_ || !known || moves_.empty() ||
            (!fen_.empty() && (Position::fenLooksLike960(fen_) || !pos.setFen(fen_, false)))) {
            ++skipped;
            return;
        }
        count(pos);
    }

   private:
    void count(Position& pos) {
        GameMaterial material;
        bool endgame = isEndgame(pos);
        int lastCaptureSq = -1;
        int castled[2] = {-1, -1};
        int ply = 0;
        for (const std::string& san : moves_) {
            const Move m = pos.parseSan(san);
            if (m == Move::NO_MOVE) {
                ++badMoves;
                break;
            }
            const int side = pos.sideToMove() == Color::WHITE ? 0 : 1;
            (plays_[side] ? own : other).countMove(pos, m, lastCaptureSq);
            if (m.typeOf() == Move::CASTLING && castled[side] < 0) castled[side] = ply;
            if (plays_[side] && (ply >= OPENING_PLIES || !fen_.empty())) {
                Movelist ml;
                pos.legalMoves(ml);
                if (ml.size() > 1) choices.push_back({pos.fen(), m});
            }
            lastCaptureSq = pos.isCapture(m) ? m.to().index() : -1;
            pos.makeMove(m);
            material.push_back(materialOf(pos));
            endgame = endgame || isEndgame(pos);
            ++ply;
        }
        const int winner = result_ == "1-0" ? 0 : result_ == "0-1" ? 1 : -1;
        for (int s = 0; s < 2; ++s) {
            StyleStats& st = plays_[s] ? own : other;
            ++st.games;
            st.plies += ply;
            ++st.sides;
            if (castled[s] >= 0) {
                ++st.castledSides;
                st.castlePlySum += castled[s];
            }
            if (winner >= 0) ++st.decisive;
            if (winner == s) st.wins.push_back({ply, firstSacrifice(material, s)});
            if (winner < 0) {
                ++st.drawSides;
                if (isBadDraw(material, s, endgame)) ++st.badDraws;
            }
            if (!plays_[s]) continue;
            ++names[s == 0 ? white_ : black_];
            if (s == 0) ++asWhite;
            ++(winner < 0 ? draws : winner == s ? wins : losses);
        }
        ++used;
    }

    const std::string player_;
    std::string white_, black_, result_, fen_;
    bool variant_ = false, skip_ = false;
    bool plays_[2] = {false, false};
    std::vector<std::string> moves_;
};

}  // namespace

// "playerstyle <pgn> <player> [positions <n>] [depth <n>]"; 0 ok, 1 failed, 2 bad arguments.
int Engine::cmdPlayerStyle(const std::vector<std::string>& tok) {
    const char* usage = "info string error: usage: playerstyle <pgn> <player> [positions <n>] [depth <n>]";
    int positions = 1000, depth = 5;
    std::string player;
    bool valid = tok.size() >= 3;
    if (valid) {
        std::size_t i = 2;
        player = takePlayerName(tok, i, {"positions", "depth"});
        valid = !player.empty() && (tok.size() - i) % 2 == 0;
        for (; valid && i < tok.size(); i += 2) {
            const std::string key = toLower(tok[i]), &val = tok[i + 1];
            if (val.empty() || val.size() > 9 ||
                !std::all_of(val.begin(), val.end(), [](unsigned char c) { return std::isdigit(c); }))
                valid = false;
            else if (key == "positions") positions = std::clamp(std::atoi(val.c_str()), 0, 100000);
            else if (key == "depth") depth = std::clamp(std::atoi(val.c_str()), 1, 20);
            else valid = false;
        }
    }
    if (!valid) {
        out::line(usage);
        return 2;
    }
    std::ifstream in(tok[1], std::ios::binary);
    if (!in) {
        out::line("info string error: playerstyle: cannot read " + tok[1]);
        return 1;
    }
    PlayerVisitor vis(player);
    chess::pgn::StreamParser parser(in);
    parser.readGames(vis);
    if (vis.used == 0) {
        out::line("info string error: playerstyle: no usable game of " + player + " in " + tok[1] + " (" +
                  std::to_string(vis.games) + " games)");
        return 1;
    }

    std::vector<std::pair<std::string, int>> names(vis.names.begin(), vis.names.end());
    std::stable_sort(names.begin(), names.end(), [](const auto& a, const auto& b) { return a.second > b.second; });
    std::string found;
    for (std::size_t i = 0; i < names.size() && i < 5; ++i)
        found += (i ? "; " : "") + names[i].first + " (" + std::to_string(names[i].second) + ")";
    if (names.size() > 5) found += "; and " + std::to_string(names.size() - 5) + " more";
    const int sides = vis.wins + vis.draws + vis.losses;
    out::line("Player: " + found);
    out::line("Games: " + std::to_string(vis.used) + " of " + std::to_string(vis.games) + " (skipped " +
              std::to_string(vis.skipped) + ", bad moves " + std::to_string(vis.badMoves) + "), White " +
              std::to_string(vis.asWhite) + ", Black " + std::to_string(sides - vis.asWhite) + ", won " +
              std::to_string(vis.wins) + ", drawn " + std::to_string(vis.draws) + ", lost " +
              std::to_string(vis.losses));
    printStyleTable("Playing style", "player", vis.own, "opponents", vis.other, "moves");

    // The same evenly spread positions for every profile.
    std::vector<Choice> sample;
    const std::size_t total = vis.choices.size();
    const std::size_t n = std::min<std::size_t>(total, static_cast<std::size_t>(positions));
    for (std::size_t i = 0; i < n; ++i) sample.push_back(vis.choices[i * total / n]);
    const std::vector<std::string> profiles = listProfiles();
    if (sample.empty() || profiles.empty()) {
        if (positions > 0)
            out::line(profiles.empty() ? "No profiles found to compare with."
                                       : "No positions after the opening to compare the profiles with.");
        return 0;
    }

    if (search_.searching()) {
        search_.stop();
        search_.wait();
    }
    if (pendingHash_) {
        TT.resize(static_cast<std::size_t>(options.getInt("Hash")));
        pendingHash_ = false;
    }
    const std::string previous = options.getString("PersonalityFile");
    struct Match {
        std::string name;
        std::vector<char> same;
        int hits = 0;
    };
    std::vector<Match> matches;
    search_.setSilent(true);
    for (const std::string& name : profiles) {
        applyProfile(profilePath(name));
        SearchSettings set = currentSettings();
        const int contempt = set.contempt;  // part of the style
        set = fullStrength(set);
        set.contempt = contempt;
        set.threads = 1;
        set.useBitbases = false;
        set.useMcts = false;
        TT.clear();
        Match match;
        match.name = name;
        for (const Choice& c : sample) {
            Position pos;
            pos.setFen(c.fen, false);
            search_.clear();
            SearchLimits lim;
            lim.depth = depth;
            search_.start(pos, lim, set);
            search_.wait();
            const auto& rms = search_.lastRootMoves();
            const bool same = !rms.empty() && rms[0].move == c.move;
            match.same.push_back(same);
            match.hits += same;
        }
        matches.push_back(std::move(match));
        search_.setSilent(false);
        out::line("info string playerstyle: " + name + " " + std::to_string(matches.size()) + "/" +
                  std::to_string(profiles.size()));
        search_.setSilent(true);
    }
    search_.setSilent(false);
    applyProfile(previous);  // back to the profile that was active before

    std::stable_sort(matches.begin(), matches.end(), [](const Match& a, const Match& b) { return a.hits > b.hits; });
    long hits = 0;
    int close = 0;  // profiles whose distance to the first one may be chance
    for (const Match& m : matches) {
        hits += m.hits;
        if (&m == &matches.front()) continue;
        // Only positions in which exactly one of the two agrees with the player tell them apart.
        int differing = 0;
        for (std::size_t i = 0; i < n; ++i) differing += m.same[i] != matches.front().same[i];
        if (matches.front().hits - m.hits < 2.0 * std::sqrt(differing)) ++close;
    }
    out::line("Most similar profiles (same move as the player in " + std::to_string(n) + " positions, depth " +
              std::to_string(depth) + ")");
    for (std::size_t i = 0; i < matches.size() && i < 5; ++i) {
        char buf[96];
        std::snprintf(buf, sizeof(buf), "  %d. %-20s %5.1f %%", static_cast<int>(i) + 1, matches[i].name.c_str(),
                      100.0 * matches[i].hits / n);
        out::line(buf);
    }
    char average[64];
    std::snprintf(average, sizeof(average), "Average of all profiles: %.1f %%",
                  100.0 * hits / (static_cast<double>(n) * matches.size()));
    out::line(average);
    if (close > 0)
        out::line("The lead over " + std::to_string(close) + " of the other " + std::to_string(matches.size() - 1) +
                  " profiles may be chance.");
    return 0;
}

}  // namespace sice
