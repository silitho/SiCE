// SiCE – offline Texel tuner (SPEC TUN-01 to TUN-04). Separate build target, not part of sice.
//
//   tuner --data <file> --out <file> [--method local|adagrad] [--iterations <n>]
//         [--epochs <n>] [--rate <x>] [--params <list>] [--threads <n>]
//         [--lambda <x>]
//
// Reads EPD lines with a game result (<FEN> c9 "1-0"; / "0-1"; / "1/2-1/2";), finds the scaling
// constant K, then minimises the mean squared error between the game results and
// sigmoid(K * qsearch score) over the evaluation parameters (Texel method), either by local
// search or (FR-74) by Adagrad gradient descent on a linearised evaluation of the quiet
// qsearch leaves. With --lambda below 1 (FR-159) the target of a position is a mix of the game
// result and the win rate of its search score (EPD operation "ce <score>;" of the side to move).
// The result is written as a Rodent personality profile.
#include <algorithm>
#include <atomic>
#include <charconv>
#include <climits>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

#include "evaluate.h"
#include "options.h"
#include "params.h"
#include "position.h"

using namespace sice;

namespace {

constexpr int NoScore = INT_MIN;

struct Sample {
    std::string fen;
    float target;         // White's view: 1 win, 0.5 draw, 0 loss; mixed with the score by mixTargets
    int score = NoScore;  // search score, White's view
};

void usage(std::ostream& os) {
    os << "usage: tuner --data <file> --out <file> [--method local|adagrad] [--iterations <n>]\n"
          "             [--epochs <n>] [--rate <x>] [--params <list>] [--threads <n>]\n"
          "             [--lambda <x>]\n"
          "  --data <file>      training data, EPD lines: <FEN> c9 \"1-0\"; | \"0-1\"; | \"1/2-1/2\";\n"
          "                     (sice datagen writes such files from self-play)\n"
          "  --out <file>       result as Rodent personality profile (setoption name ... value ...)\n"
          "  --method <m>       local: local search (default); adagrad: gradient descent\n"
          "  --iterations <n>   local: passes over all parameters; adagrad: linearisations (default 10)\n"
          "  --epochs <n>       adagrad: gradient steps per linearisation (default 200)\n"
          "  --rate <x>         adagrad: learning rate in parameter units (default 2.0)\n"
          "  --params <list>    comma separated parameter names (Rodent profile or internal names);\n"
          "                     default: all evaluated parameters except the weights\n"
          "  --lambda <x>       target = x * game result + (1 - x) * win rate of the search score,\n"
          "                     0 to 1 (default 1: game result only); below 1 the data needs the\n"
          "                     search scores of sice datagen (<FEN> c9 \"1-0\"; ce 35;)\n"
          "  --threads <n>      worker threads for the error computation (default: all cores)\n"
          "  --help             this text\n";
}

// Reads the optional operation "ce <score>;" from the operations after c9. False if it is malformed.
bool parseScore(const std::string& ops, int& score) {
    std::stringstream ss(ops);
    for (std::string op; std::getline(ss, op, ';');) {
        op.erase(0, op.find_first_not_of(' '));
        if (op.rfind("ce ", 0) != 0) continue;
        const char* const end = op.data() + op.size();
        const auto [p, ec] = std::from_chars(op.data() + 3, end, score);
        return ec == std::errc() && p == end && std::abs(static_cast<long>(score)) <= 32767;
    }
    return true;
}

bool parseLine(const std::string& line, Sample& s) {
    const auto c9 = line.find(" c9 ");
    if (c9 == std::string::npos) return false;
    const std::string fen = line.substr(0, c9);
    const auto q1 = line.find('"', c9);
    const auto q2 = q1 == std::string::npos ? q1 : line.find('"', q1 + 1);
    if (q2 == std::string::npos) return false;
    const std::string r = line.substr(q1 + 1, q2 - q1 - 1);
    if (r == "1-0") s.target = 1.0f;
    else if (r == "0-1") s.target = 0.0f;
    else if (r == "1/2-1/2") s.target = 0.5f;
    else return false;
    Position p;
    if (!p.setFen(fen) || !parseScore(line.substr(q2 + 1), s.score)) return false;
    if (s.score != NoScore && p.sideToMove() == Color::BLACK) s.score = -s.score;
    s.fen = fen;
    return true;
}

// Captures-only quiescence search with stand pat; score from the side to move.
int qsearch(Position& pos, int alpha, int beta, int depth) {
    const int stand = evaluate(pos);
    if (stand >= beta || depth <= 0) return stand;
    alpha = std::max(alpha, stand);
    Movelist moves;
    pos.legalCaptures(moves);
    for (const Move m : moves) {
        if (!pos.seeGe(m, 0)) continue;
        pos.makeMove(m);
        const int v = -qsearch(pos, -beta, -alpha, depth - 1);
        pos.unmakeMove(m);
        if (v >= beta) return v;
        alpha = std::max(alpha, v);
    }
    return alpha;
}

// Same search, but also returns the position at the end of the best line (the quiet leaf whose
// static evaluation is the qsearch score). Used by the gradient method (FR-74).
int qsearchLeaf(Position& pos, int alpha, int beta, int depth, Position& leaf) {
    const int stand = evaluate(pos);
    leaf = pos;
    if (stand >= beta || depth <= 0) return stand;
    alpha = std::max(alpha, stand);
    Movelist moves;
    pos.legalCaptures(moves);
    Position childLeaf;
    for (const Move m : moves) {
        if (!pos.seeGe(m, 0)) continue;
        pos.makeMove(m);
        const int v = -qsearchLeaf(pos, -beta, -alpha, depth - 1, childLeaf);
        pos.unmakeMove(m);
        if (v > alpha) {
            alpha = v;
            leaf = childLeaf;
        }
        if (v >= beta) return v;
    }
    return alpha;
}

double sigmoid(double k, double score) { return 1.0 / (1.0 + std::pow(10.0, -k * score / 400.0)); }

// Runs f(i) for i in [0, n) on `threads` threads.
template <class F>
void parallelFor(std::size_t n, int threads, F f) {
    std::atomic<std::size_t> next{0};
    auto work = [&] {
        for (std::size_t i; (i = next.fetch_add(256)) < n;) {
            const std::size_t end = std::min(n, i + 256);
            for (std::size_t j = i; j < end; ++j) f(j);
        }
    };
    std::vector<std::thread> pool;
    for (int t = 1; t < threads; ++t) pool.emplace_back(work);
    work();
    for (auto& t : pool) t.join();
}

int whiteEval(const Position& p) {
    const int v = evaluate(p);
    return p.sideToMove() == Color::WHITE ? v : -v;
}

// The samples are kept as FEN strings only. A Position is set up when it is needed, one per
// worker thread, so memory stays at about 100 bytes per sample (a Position with its history
// buffers is far larger). This lets the tuner hold several million positions (ME-171).
class Tuner {
   public:
    Tuner(std::vector<Sample> data, int threads) : data_(std::move(data)), threads_(std::max(1, threads)) {}

    // Scores (White's view) of all samples with the current parameters.
    void scoreAll(std::vector<int>& scores) {
        scores.resize(data_.size());
        std::atomic<std::size_t> next{0};
        auto work = [&] {
            Position p;
            for (std::size_t i; (i = next.fetch_add(256)) < data_.size();) {
                const std::size_t end = std::min(data_.size(), i + 256);
                for (std::size_t j = i; j < end; ++j) {
                    p.setFen(data_[j].fen);
                    const int v = qsearch(p, -32000, 32000, 8);
                    scores[j] = p.sideToMove() == Color::WHITE ? v : -v;
                }
            }
        };
        std::vector<std::thread> pool;
        for (int t = 1; t < threads_; ++t) pool.emplace_back(work);
        work();
        for (auto& t : pool) t.join();
    }

    double error(double k, const std::vector<int>& scores) const {
        double sum = 0;
        for (std::size_t i = 0; i < data_.size(); ++i) {
            const double d = data_[i].target - sigmoid(k, scores[i]);
            sum += d * d;
        }
        return sum / static_cast<double>(data_.size());
    }

    double error() {
        std::vector<int> s;
        scoreAll(s);
        return error(k_, s);
    }

    // Finds K that minimises the error for the current parameters (golden section search).
    void fitK() {
        std::vector<int> s;
        scoreAll(s);
        double a = 0.1, b = 3.0;
        const double g = (std::sqrt(5.0) - 1) / 2;
        for (int i = 0; i < 60; ++i) {
            const double c = b - g * (b - a), d = a + g * (b - a);
            if (error(c, s) < error(d, s)) b = d;
            else a = c;
        }
        k_ = (a + b) / 2;
    }
    double k() const { return k_; }

    // FR-159: target = lambda * game result + (1 - lambda) * win rate of the search score. Call it
    // once, after fitK: K is fitted to the game results and also converts the search scores.
    // Positions without a search score keep the game result.
    void mixTargets(double lambda) {
        for (Sample& s : data_)
            if (s.score != NoScore) s.target = static_cast<float>(lambda * s.target + (1.0 - lambda) * sigmoid(k_, s.score));
    }
    std::size_t size() const { return data_.size(); }
    double target(std::size_t i) const { return data_[i].target; }

    // Quiet leaves of the samples [first, first + out.size()) with the current parameters (FR-74).
    void leaves(std::size_t first, std::vector<Position>& out) {
        parallelFor(out.size(), threads_, [&](std::size_t j) {
            Position p;
            p.setFen(data_[first + j].fen);
            qsearchLeaf(p, -32000, 32000, 8, out[j]);
        });
    }
    int threads() const { return threads_; }

   private:
    std::vector<Sample> data_;
    int threads_;
    double k_ = 1.0;
};

int findSlot(const std::string& name) {
    for (int i = 0; i < N_OF_VAL; ++i) {
        if (iequals(paramInfo[i].id, name)) return i;
        if (paramInfo[i].profileName && iequals(paramInfo[i].profileName, name)) return i;
    }
    return -1;
}

bool isWeight(int slot) { return std::string(paramInfo[slot].id).rfind("W_", 0) == 0; }

// FR-74: Adagrad on a linearised evaluation. Each iteration takes the quiet qsearch leaves of
// all samples, measures by central differences how much each parameter moves each leaf's
// evaluation, then runs `epochs` Adagrad steps on that linear model (cheap: no evaluation
// needed) and finally checks the rounded parameters with the real qsearch error. A change is
// kept only if the real error goes down; otherwise the step size is halved.
// Memory (ME-171): the leaves exist only for one block of samples at a time, and the
// coefficients are stored once in compressed rows (parameter index and value per entry).
double tuneAdagrad(Tuner& tuner, const std::vector<int>& slots, int iterations, int epochs, double rate, double best) {
    const std::size_t n = tuner.size();
    const std::size_t m = slots.size();
    const double kk = tuner.k() * std::log(10.0) / 400.0;
    constexpr std::size_t Block = 16384;
    std::vector<int> step(m);
    for (std::size_t j = 0; j < m; ++j) step[j] = std::max(2, std::abs(paramInfo[slots[j]].def) / 10);
    for (int it = 1; it <= iterations; ++it) {
        // Sparse coefficients d(eval)/d(parameter): row i holds entries rowStart[i] .. rowStart[i + 1].
        std::vector<float> base(n);
        std::vector<std::uint32_t> rowStart(n + 1, 0);
        std::vector<std::uint16_t> colIndex;
        std::vector<float> colValue;
        {
            std::vector<Position> leaf;
            std::vector<int> plus, minus;
            std::vector<float> diff;
            for (std::size_t first = 0; first < n; first += Block) {
                const std::size_t len = std::min(Block, n - first);
                leaf.resize(len);
                plus.resize(len);
                minus.resize(len);
                diff.assign(len * m, 0.0f);
                tuner.leaves(first, leaf);
                parallelFor(len, tuner.threads(), [&](std::size_t i) { base[first + i] = static_cast<float>(whiteEval(leaf[i])); });
                for (std::size_t j = 0; j < m; ++j) {
                    const auto v = static_cast<EvalValue>(slots[j]);
                    const int old = evalParams.values[v];
                    evalParams.values[v] = old + step[j];
                    evalParamsChanged();
                    parallelFor(len, tuner.threads(), [&](std::size_t i) { plus[i] = whiteEval(leaf[i]); });
                    evalParams.values[v] = old - step[j];
                    evalParamsChanged();
                    parallelFor(len, tuner.threads(), [&](std::size_t i) { minus[i] = whiteEval(leaf[i]); });
                    evalParams.values[v] = old;
                    evalParamsChanged();
                    for (std::size_t i = 0; i < len; ++i)
                        if (plus[i] != minus[i]) diff[i * m + j] = static_cast<float>(plus[i] - minus[i]) / (2.0f * step[j]);
                }
                for (std::size_t i = 0; i < len; ++i) {
                    for (std::size_t j = 0; j < m; ++j)
                        if (diff[i * m + j] != 0.0f) {
                            colIndex.push_back(static_cast<std::uint16_t>(j));
                            colValue.push_back(diff[i * m + j]);
                        }
                    rowStart[first + i + 1] = static_cast<std::uint32_t>(colIndex.size());
                }
            }
        }
        std::vector<double> x0(m), x(m), g2(m, 0.0), grad(m);
        for (std::size_t j = 0; j < m; ++j) x0[j] = x[j] = evalParams.values[slots[j]];
        const int nt = tuner.threads();
        std::vector<std::vector<double>> partial(nt, std::vector<double>(m));
        for (int e = 0; e < epochs; ++e) {
            // Each thread sums the gradient of one contiguous range of samples.
            std::vector<std::thread> pool;
            auto work = [&](int t) {
                std::vector<double>& gr = partial[t];
                std::fill(gr.begin(), gr.end(), 0.0);
                const std::size_t lo = n * t / nt, hi = n * (t + 1) / nt;
                for (std::size_t i = lo; i < hi; ++i) {
                    double ev = base[i];
                    for (std::uint32_t q = rowStart[i]; q < rowStart[i + 1]; ++q) ev += colValue[q] * (x[colIndex[q]] - x0[colIndex[q]]);
                    const double s = sigmoid(tuner.k(), ev);
                    const double g = -2.0 * (tuner.target(i) - s) * s * (1.0 - s) * kk / static_cast<double>(n);
                    for (std::uint32_t q = rowStart[i]; q < rowStart[i + 1]; ++q) gr[colIndex[q]] += g * colValue[q];
                }
            };
            for (int t = 1; t < nt; ++t) pool.emplace_back(work, t);
            work(0);
            for (auto& t : pool) t.join();
            std::fill(grad.begin(), grad.end(), 0.0);
            for (const auto& gr : partial)
                for (std::size_t j = 0; j < m; ++j) grad[j] += gr[j];
            for (std::size_t j = 0; j < m; ++j) {
                g2[j] += grad[j] * grad[j];
                if (g2[j] <= 0) continue;
                const ParamInfo& info = paramInfo[slots[j]];
                x[j] = std::clamp(x[j] - rate * grad[j] / std::sqrt(g2[j]), static_cast<double>(info.min),
                                  static_cast<double>(info.max));
            }
        }
        std::vector<int> old(m);
        int changes = 0;
        for (std::size_t j = 0; j < m; ++j) {
            old[j] = evalParams.values[slots[j]];
            const int nv = static_cast<int>(std::lround(x[j]));
            changes += nv != old[j];
            evalParams.values[slots[j]] = nv;
        }
        evalParamsChanged();
        const double e = tuner.error();
        if (e < best) {
            best = e;
            std::cout << "Iteration " << it << ": error " << best << ", " << changes << " changes\n";
        } else {
            for (std::size_t j = 0; j < m; ++j) evalParams.values[slots[j]] = old[j];
            evalParamsChanged();
            rate /= 2;
            std::cout << "Iteration " << it << ": no improvement (" << e << "), rate " << rate << "\n";
            if (rate < 0.05) break;
        }
        std::cout.flush();
    }
    return best;
}

}  // namespace

int main(int argc, char** argv) {
    std::string dataFile, outFile, paramList, method = "local";
    int iterations = 10, epochs = 200;
    double rate = 2.0, lambda = 1.0;
    int threads = static_cast<int>(std::max(1u, std::thread::hardware_concurrency()));
    for (int i = 1; i < argc; ++i) {
        const std::string a = argv[i];
        auto next = [&]() -> std::string {
            if (i + 1 >= argc) {
                std::cerr << "error: missing value for " << a << "\n";
                std::exit(2);
            }
            return argv[++i];
        };
        if (a == "--help" || a == "-h") {
            usage(std::cout);
            return 0;
        } else if (a == "--data") dataFile = next();
        else if (a == "--out") outFile = next();
        else if (a == "--iterations") iterations = std::max(1, std::atoi(next().c_str()));
        else if (a == "--params") paramList = next();
        else if (a == "--threads") threads = std::max(1, std::atoi(next().c_str()));
        else if (a == "--method") {
            method = next();
            if (method != "local" && method != "adagrad") {
                std::cerr << "error: unknown method: " << method << " (local or adagrad)\n";
                return 2;
            }
        } else if (a == "--epochs") epochs = std::max(1, std::atoi(next().c_str()));
        else if (a == "--lambda") {
            const std::string v = next();
            char* end = nullptr;
            lambda = std::strtod(v.c_str(), &end);
            if (v.empty() || *end != '\0' || !(lambda >= 0.0 && lambda <= 1.0)) {
                std::cerr << "error: --lambda needs a number from 0 to 1\n";
                return 2;
            }
        }
        else if (a == "--rate") {
            rate = std::atof(next().c_str());
            if (!(rate > 0)) {
                std::cerr << "error: --rate needs a positive number\n";
                return 2;
            }
        }
        else {
            std::cerr << "error: unknown argument: " << a << "\n";
            usage(std::cerr);
            return 2;
        }
    }
    if (dataFile.empty()) {
        std::cerr << "error: --data <file> is required\n";
        usage(std::cerr);
        return 2;
    }
    if (outFile.empty()) {
        std::cerr << "error: --out <file> is required\n";
        usage(std::cerr);
        return 2;
    }

    // Parameters: the global options registry also initialises evalParams with Rodent defaults.
    registerEvalOptions(options);
    setProgramSide(Color::WHITE);

    std::vector<int> slots;
    if (!paramList.empty()) {
        std::stringstream ss(paramList);
        for (std::string n; std::getline(ss, n, ',');) {
            n.erase(0, n.find_first_not_of(" \t"));
            n.erase(n.find_last_not_of(" \t") + 1);
            if (n.empty()) continue;
            const int s = findSlot(n);
            if (s < 0) {
                std::cerr << "error: unknown parameter: " << n << "\n";
                return 2;
            }
            if (!isEvaluated(s)) std::cerr << "warning: " << n << " has no effect in SiCE\n";
            slots.push_back(s);
        }
    } else {
        for (int i = 0; i < N_OF_VAL; ++i)
            if (isEvaluated(i) && !isWeight(i)) slots.push_back(i);
    }

    std::ifstream in(dataFile);
    if (!in) {
        std::cerr << "error: cannot open " << dataFile << "\n";
        return 2;
    }
    std::vector<Sample> data;
    std::size_t lines = 0, bad = 0;
    for (std::string line; std::getline(in, line);) {
        while (!line.empty() && (line.back() == '\r' || line.back() == ' ')) line.pop_back();
        if (line.empty()) continue;
        ++lines;
        Sample s;
        if (parseLine(line, s)) data.push_back(std::move(s));
        else ++bad;
    }
    std::cout << "Read " << lines << " lines: " << data.size() << " positions, " << bad << " invalid lines\n";
    if (data.empty()) {
        std::cerr << "error: no usable positions in " << dataFile << "\n";
        return 1;
    }

    const auto scored = std::count_if(data.begin(), data.end(), [](const Sample& s) { return s.score != NoScore; });
    if (lambda < 1.0) {
        if (scored == 0) {
            std::cerr << "error: --lambda below 1 needs search scores (ce <score>;), none in " << dataFile << "\n";
            return 1;
        }
        std::cout << "Target: " << lambda << " * result + " << 1.0 - lambda << " * search score, " << scored << " of "
                  << data.size() << " positions with a search score\n";
    }

    Tuner tuner(std::move(data), threads);
    tuner.fitK();
    if (lambda < 1.0) tuner.mixTargets(lambda);
    double best = tuner.error();
    const double start = best;
    std::cout << std::fixed << std::setprecision(6) << "K = " << tuner.k() << "\n"
              << "Error before: " << start << "\n"
              << "Tuning " << slots.size() << " parameters, " << iterations << " iterations"
              << (method == "adagrad" ? " (adagrad)" : "") << "\n";

    if (method == "adagrad") best = tuneAdagrad(tuner, slots, iterations, epochs, rate, best);
    else {
        std::vector<int> step(slots.size());
        for (std::size_t i = 0; i < slots.size(); ++i)
            step[i] = std::max(1, std::abs(paramInfo[slots[i]].def) / 20);

        for (int it = 1; it <= iterations; ++it) {
            int improved = 0;
            for (std::size_t i = 0; i < slots.size(); ++i) {
                const auto v = static_cast<EvalValue>(slots[i]);
                const ParamInfo& info = paramInfo[v];
                const int old = evalParams.values[v];
                bool better = false;
                for (const int dir : {+1, -1}) {
                    const int cand = std::clamp(old + dir * step[i], info.min, info.max);
                    if (cand == old) continue;
                    evalParams.values[v] = cand;
                    evalParamsChanged();
                    const double e = tuner.error();
                    if (e < best) {
                        best = e;
                        better = true;
                        ++improved;
                        break;
                    }
                    evalParams.values[v] = old;
                    evalParamsChanged();
                }
                if (!better && step[i] > 1) step[i] = std::max(1, step[i] / 2);
            }
            std::cout << "Iteration " << it << ": error " << best << ", " << improved << " changes\n";
            if (improved == 0 && std::all_of(step.begin(), step.end(), [](int s) { return s == 1; })) break;
        }
    }

    std::cout << "Error after: " << best << "\n";

    std::ofstream out(outFile);
    if (!out) {
        std::cerr << "error: cannot write " << outFile << "\n";
        return 1;
    }
    out << "; SiCE Texel tuner result\n"
        << "; data: " << dataFile << ", K = " << tuner.k() << ", lambda " << lambda << ", error " << start << " -> " << best << "\n";
    for (int s = 0; s < N_OF_VAL; ++s) {
        if (std::find(slots.begin(), slots.end(), s) == slots.end()) continue;
        const ParamInfo& info = paramInfo[s];
        out << "setoption name " << (info.profileName ? info.profileName : info.id) << " value "
            << evalParams.values[s] << "\n";
    }
    std::cout << "Wrote " << outFile << "\n";
    return 0;
}
