// SiCE – layer 1: Rodent IV personality profile parser.
#include "profile_parser.h"

#include <algorithm>

#include <cstdint>
#include <filesystem>
#include <fstream>
#include <system_error>

#include "options.h"
#include "output.h"
#include "params.h"

#if defined(__APPLE__)
#include <mach-o/dyld.h>
#elif defined(_WIN32)
#include <windows.h>
#endif

namespace fs = std::filesystem;

namespace sice {

namespace {

fs::path gExeDir;

fs::path executableFile(const char* argv0) {
    std::error_code ec;
#if defined(__APPLE__)
    char buf[4096];
    std::uint32_t size = sizeof(buf);
    if (_NSGetExecutablePath(buf, &size) == 0) return fs::weakly_canonical(buf, ec);
#elif defined(_WIN32)
    char buf[MAX_PATH];
    const DWORD n = GetModuleFileNameA(nullptr, buf, MAX_PATH);
    if (n > 0 && n < MAX_PATH) return fs::path(buf);
#else
    const fs::path self = fs::read_symlink("/proc/self/exe", ec);
    if (!ec) return self;
#endif
    if (argv0 && *argv0) return fs::weakly_canonical(fs::path(argv0), ec);
    return {};
}

bool isFile(const fs::path& p) {
    std::error_code ec;
    return fs::is_regular_file(p, ec);
}

std::string trim(const std::string& s) {
    const auto b = s.find_first_not_of(" \t\r\n");
    if (b == std::string::npos) return {};
    const auto e = s.find_last_not_of(" \t\r\n");
    return s.substr(b, e - b + 1);
}

}  // namespace

void setExecutablePath(const char* argv0) { gExeDir = executableFile(argv0).parent_path(); }
std::string executableDir() { return gExeDir.string(); }

std::string findProfile(const std::string& name) {
    const fs::path p(name);
    if (p.is_absolute()) return isFile(p) ? p.string() : std::string();
    if (isFile(p)) return p.string();
    if (!gExeDir.empty()) {
        const fs::path q = gExeDir / "profiles" / p;
        if (isFile(q)) return q.string();
    }
    return {};
}

std::vector<std::string> listProfiles() {
    std::vector<std::string> names;
    std::error_code ec;
    const std::filesystem::path dir = std::filesystem::path(executableDir()) / "profiles";
    for (std::filesystem::directory_iterator it(dir, ec), end; !ec && it != end; it.increment(ec)) {
        if (!it->is_regular_file(ec)) continue;
        const std::filesystem::path p = it->path();
        if (toLower(p.extension().string()) != ".txt") continue;
        const std::string stem = p.stem().string();
        // A combo value cannot contain the word "var" as a token or be empty.
        if (stem.empty() || toLower(stem) == "var" || stem.find(" var ") != std::string::npos) continue;
        names.push_back(stem);
    }
    std::sort(names.begin(), names.end(), [](const std::string& a, const std::string& b) { return toLower(a) < toLower(b); });
    return names;
}

std::string profilePath(const std::string& name) {
    const std::filesystem::path dir = std::filesystem::path(executableDir()) / "profiles";
    std::error_code ec;
    for (std::filesystem::directory_iterator it(dir, ec), end; !ec && it != end; it.increment(ec)) {
        const std::filesystem::path p = it->path();
        if (toLower(p.extension().string()) == ".txt" && p.stem().string() == name) return p.string();
    }
    return std::string();
}

PersonalitySets loadPersonalitySets() {
    PersonalitySets ps;
    if (gExeDir.empty()) return ps;
    std::ifstream in(gExeDir / "profiles" / "basic.ini");
    if (!in) return ps;
    std::string raw;
    while (std::getline(in, raw)) {
        const std::string line = trim(raw);
        if (line.empty() || line[0] == '#' || line[0] == ';') continue;
        if (line == "GUI_PERSONALITYSET") {
            ps.guiOption = true;
            continue;
        }
        const auto eq = line.find('=');
        if (eq == std::string::npos) continue;  // other Rodent directives (HIDE_OPTIONS, ...)
        const std::string key = trim(line.substr(0, eq)), value = trim(line.substr(eq + 1));
        if (key.empty() || value.empty()) continue;
        if (key == "USE_PERSONALITY_SET_NO") {
            try {
                ps.used = std::stoi(value);
            } catch (...) {
                ps.used = 0;
            }
        } else if (key == "PERSONALITY_SET") {
            ps.sets.push_back({value, {}});
        } else if (!ps.sets.empty() && toLower(key) != "var" && key.find(" var ") == std::string::npos) {
            ps.sets.back().entries.emplace_back(key, value);
        }
    }
    if (ps.used < 0 || ps.used >= static_cast<int>(ps.sets.size())) ps.used = 0;
    return ps;
}

bool loadProfile(Options& opts, const std::string& file) {
    if (file.empty()) {  // PRF-10: back to the defaults (full strength)
        opts.resetProfileOptions();
        evalParams.setDefaults();
        evalParamsChanged();
        return true;
    }
    const std::string path = findProfile(file);
    std::ifstream in;
    if (!path.empty()) in.open(path);
    if (path.empty() || !in) {
        out::line("info string error: personality file not found: " + file);
        return false;
    }

    opts.resetProfileOptions();
    evalParams.setDefaults();

    std::string raw;
    int lineNo = 0;
    while (std::getline(in, raw)) {
        ++lineNo;
        const std::string line = trim(raw);
        if (line.empty() || line[0] == ';' || line[0] == '#') continue;
        const std::string where = file + " line " + std::to_string(lineNo);
        std::string first = line.substr(0, line.find_first_of(" \t"));
        std::string name, value;
        bool hasValue = false;
        if (toLower(first) == "setoption") parseSetOption(line, name, value, hasValue);
        if (name.empty()) {
            out::line("info string warning: " + where + ": cannot read line: " + line);
            continue;
        }
        Option* o = opts.find(name);
        if (!o) continue;  // PRF-03: unknown options are ignored
        if (iequals(o->name, "PersonalityFile") || iequals(o->name, "Personality")) continue;  // no nested profiles
        if (o->type != OptionType::Button && !hasValue) {
            out::line("info string warning: " + where + ": missing value for " + o->name);
            continue;
        }
        if (o->type != OptionType::String && trim(value).empty()) {
            out::line("info string warning: " + where + ": missing value for " + o->name);
            continue;
        }
        switch (opts.set(name, value)) {
            case Options::SetResult::Ok:
            case Options::SetResult::Unknown: break;
            case Options::SetResult::Clamped:
                out::line("info string warning: " + where + ": " + o->name + " out of range, set to " + o->value);
                break;
            case Options::SetResult::Invalid:
                out::line("info string warning: " + where + ": invalid value for " + o->name);
                break;
        }
    }
    evalParamsChanged();
    return true;
}

namespace {

std::size_t editDistance(const std::string& a, const std::string& b) {
    std::vector<std::size_t> prev(b.size() + 1), cur(b.size() + 1);
    for (std::size_t j = 0; j <= b.size(); ++j) prev[j] = j;
    for (std::size_t i = 1; i <= a.size(); ++i) {
        cur[0] = i;
        for (std::size_t j = 1; j <= b.size(); ++j) {
            const std::size_t sub = prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
            cur[j] = std::min({prev[j] + 1, cur[j - 1] + 1, sub});
        }
        std::swap(prev, cur);
    }
    return prev[b.size()];
}

// The closest option name, or an empty string if none is reasonably close.
std::string closestOption(const Options& opts, const std::string& name) {
    const std::string low = toLower(name);
    std::string best;
    std::size_t bestDist = std::max<std::size_t>(2, low.size() / 3) + 1;
    for (const Option& o : opts.all()) {
        const std::size_t d = editDistance(low, toLower(o.name));
        if (d < bestDist) bestDist = d, best = o.name;
    }
    return best;
}

}  // namespace

int checkProfile(const Options& opts, const std::string& file) {
    const std::string path = findProfile(file);
    std::ifstream in;
    if (!path.empty()) in.open(path);
    if (path.empty() || !in) {
        out::line("info string error: personality file not found: " + file);
        return -1;
    }
    out::line("info string checkprofile " + path);

    int problems = 0;
    auto report = [&](int lineNo, const std::string& text) {
        ++problems;
        out::line("info string checkprofile: line " + std::to_string(lineNo) + ": " + text);
    };
    std::vector<std::pair<std::string, int>> seen;  // lower-case option name, first line
    std::string raw;
    int lineNo = 0;
    while (std::getline(in, raw)) {
        ++lineNo;
        const std::string line = trim(raw);
        if (line.empty() || line[0] == ';' || line[0] == '#') continue;
        const std::string first = line.substr(0, line.find_first_of(" \t"));
        std::string name, value;
        bool hasValue = false;
        if (toLower(first) == "setoption") parseSetOption(line, name, value, hasValue);
        if (name.empty()) {
            report(lineNo, "cannot read line: " + line);
            continue;
        }
        const Option* o = opts.find(name);
        if (!o) {
            const std::string suggestion = closestOption(opts, name);
            report(lineNo, "unknown option " + name + (suggestion.empty() ? "" : " (did you mean " + suggestion + "?)"));
            continue;
        }
        const std::string key = toLower(o->name);
        auto it = std::find_if(seen.begin(), seen.end(), [&](const auto& e) { return e.first == key; });
        if (it != seen.end()) report(lineNo, o->name + " set again (first in line " + std::to_string(it->second) + ")");
        else seen.emplace_back(key, lineNo);
        if (iequals(o->name, "PersonalityFile") || iequals(o->name, "Personality")) {
            report(lineNo, o->name + " is ignored inside a profile");
            continue;
        }
        if (o->type == OptionType::Button) continue;
        const std::string v = trim(value);
        if (!hasValue || (o->type != OptionType::String && v.empty())) {
            report(lineNo, "missing value for " + o->name);
            continue;
        }
        switch (o->type) {
            case OptionType::Spin: {
                Options tmp;
                Option& t = tmp.add(o->name, OptionType::Spin, o->defaultValue, o->min, o->max);
                (void)t;
                const Options::SetResult r = tmp.set(o->name, v, true);
                if (r == Options::SetResult::Invalid) report(lineNo, "invalid value " + v + " for " + o->name);
                else if (r == Options::SetResult::Clamped)
                    report(lineNo, o->name + " value " + v + " out of range (" + std::to_string(o->min) + " to " +
                                       std::to_string(o->max) + ")");
                break;
            }
            case OptionType::Check:
                if (toLower(v) != "true" && toLower(v) != "false")
                    report(lineNo, "invalid value " + v + " for " + o->name + " (true or false)");
                break;
            case OptionType::Combo: {
                const bool ok = std::any_of(o->vars.begin(), o->vars.end(), [&](const std::string& x) { return iequals(x, v); });
                if (!ok) report(lineNo, "invalid value " + v + " for " + o->name);
                break;
            }
            default: break;
        }
    }
    out::line(problems == 0 ? std::string("info string checkprofile: no problems")
                            : "info string checkprofile: " + std::to_string(problems) +
                                  (problems == 1 ? " problem" : " problems"));
    return problems;
}

}  // namespace sice
