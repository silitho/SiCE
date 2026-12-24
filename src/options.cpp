// SiCE – layer 1: UCI option registry.
#include "options.h"

#include <algorithm>
#include <cctype>
#include <sstream>

namespace sice {

Options options;

std::string toLower(std::string s) {
    for (auto& c : s) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return s;
}

bool iequals(const std::string& a, const std::string& b) { return toLower(a) == toLower(b); }

namespace {
bool parseInt(const std::string& s, std::int64_t& out) {
    if (s.empty()) return false;
    std::size_t i = 0;
    bool neg = false;
    if (s[0] == '-' || s[0] == '+') {
        neg = s[0] == '-';
        i = 1;
    }
    if (i >= s.size()) return false;
    std::int64_t v = 0;
    for (; i < s.size(); ++i) {
        if (!std::isdigit(static_cast<unsigned char>(s[i]))) return false;
        v = std::min<std::int64_t>(v * 10 + (s[i] - '0'), 1000000000000000LL);  // no overflow, set() clamps
    }
    out = neg ? -v : v;
    return true;
}
}  // namespace

bool parseClamped(const std::string& s, std::int64_t min, std::int64_t max, std::int64_t& out) {
    const std::size_t digits = !s.empty() && s[0] == '-' ? 1 : 0;
    if (digits == s.size()) return false;
    std::int64_t v = 0;
    for (std::size_t i = digits; i < s.size(); ++i) {
        if (s[i] < '0' || s[i] > '9') return false;
        v = std::min<std::int64_t>(v * 10 + (s[i] - '0'), 1000000000000LL);  // no overflow, however long
    }
    out = std::clamp(digits ? -v : v, min, max);
    return true;
}

std::int64_t Option::asInt() const {
    std::int64_t v = 0;
    parseInt(value, v);
    return v;
}

Option& Options::add(const std::string& name, OptionType type, const std::string& def, std::int64_t min,
                     std::int64_t max, std::function<void(const Option&)> onChange) {
    Option o;
    o.name = name;
    o.type = type;
    o.defaultValue = def;
    o.value = def;
    o.min = min;
    o.max = max;
    o.onChange = std::move(onChange);
    options_.push_back(std::move(o));
    return options_.back();
}

Option* Options::find(const std::string& name) {
    const std::string n = toLower(name);
    for (auto& o : options_)
        if (toLower(o.name) == n) return &o;
    return nullptr;
}

const Option* Options::find(const std::string& name) const {
    return const_cast<Options*>(this)->find(name);
}

std::vector<std::string> Options::uciLines() const {
    std::vector<std::string> lines;
    for (const auto& o : options_) {
        if (o.hidden) continue;
        std::string l = "option name " + o.name + " type ";
        switch (o.type) {
            case OptionType::Spin:
                l += "spin default " + o.defaultValue + " min " + std::to_string(o.min) + " max " + std::to_string(o.max);
                break;
            case OptionType::Check: l += "check default " + o.defaultValue; break;
            case OptionType::String: l += "string default " + (o.defaultValue.empty() ? std::string("<empty>") : o.defaultValue); break;
            case OptionType::Button: l += "button"; break;
            case OptionType::Combo:
                l += "combo default " + o.defaultValue;
                for (const auto& v : o.vars) l += " var " + v;
                break;
        }
        lines.push_back(l);
    }
    return lines;
}

Options::SetResult Options::set(const std::string& name, const std::string& valueIn, bool silent) {
    Option* o = find(name);
    if (!o) return SetResult::Unknown;
    if (o->readOnly) return SetResult::Ok;
    SetResult res = SetResult::Ok;
    switch (o->type) {
        case OptionType::Spin: {
            std::int64_t v;
            if (!parseInt(valueIn, v)) return SetResult::Invalid;
            if (v < o->min) v = o->min, res = SetResult::Clamped;
            if (v > o->max) v = o->max, res = SetResult::Clamped;
            o->value = std::to_string(v);
            break;
        }
        case OptionType::Check: {
            const std::string v = toLower(valueIn);
            if (v != "true" && v != "false") return SetResult::Invalid;
            o->value = v;
            break;
        }
        case OptionType::String:
            o->value = (valueIn == "<empty>") ? std::string() : valueIn;
            break;
        case OptionType::Button: break;
        case OptionType::Combo: {
            bool found = false;
            for (const auto& v : o->vars)
                if (iequals(v, valueIn)) {
                    o->value = v;
                    found = true;
                    break;
                }
            if (!found) return SetResult::Invalid;
            break;
        }
    }
    if (!silent && o->onChange) o->onChange(*o);
    return res;
}

void Options::reset(const std::string& name) {
    if (Option* o = find(name)) o->value = o->defaultValue;
}

std::int64_t Options::getInt(const std::string& name) const {
    const Option* o = find(name);
    return o ? o->asInt() : 0;
}
bool Options::getBool(const std::string& name) const {
    const Option* o = find(name);
    return o && o->asBool();
}
std::string Options::getString(const std::string& name) const {
    const Option* o = find(name);
    return o ? o->value : std::string();
}


// Splits "setoption name <Name with spaces> [value <Value with spaces>]" (first word ignored).
void parseSetOption(const std::string& line, std::string& name, std::string& value, bool& hasValue) {
    std::istringstream is(line);
    std::vector<std::string> tok;
    for (std::string w; is >> w;) tok.push_back(w);
    name.clear();
    value.clear();
    hasValue = false;
    bool inName = false;
    // Locate "value" in the raw line to keep spaces inside values (paths).
    const std::string lower = toLower(line);
    std::size_t valuePos = std::string::npos;
    {
        std::size_t p = lower.find(" value ");
        if (p != std::string::npos) valuePos = p + 7;
        else if (lower.size() >= 6 && lower.compare(lower.size() - 6, 6, " value") == 0) valuePos = lower.size();
    }
    for (std::size_t i = 1; i < tok.size(); ++i) {
        const std::string t = toLower(tok[i]);
        if (t == "name" && !inName && !hasValue) {
            inName = true;
            continue;
        }
        if (t == "value" && inName) {
            inName = false;
            hasValue = true;
            break;
        }
        if (inName) name += (name.empty() ? "" : " ") + tok[i];
    }
    if (hasValue && valuePos != std::string::npos) {
        value = line.substr(std::min(valuePos, line.size()));
        while (!value.empty() && (value.back() == ' ' || value.back() == '\r' || value.back() == '\t')) value.pop_back();
        while (!value.empty() && (value.front() == ' ' || value.front() == '\t')) value.erase(0, 1);
    }
}

void Options::resetProfileOptions() {
    for (auto& o : options_)
        if (o.profile) o.value = o.defaultValue;
}

}  // namespace sice
