// SiCE – layer 1: UCI option registry (SPEC section 5). Names are case-insensitive (UCI-10).
#pragma once

#include <cstdint>
#include <functional>
#include <string>
#include <vector>

namespace sice {

enum class OptionType { Spin, Check, String, Button, Combo };

struct Option {
    std::string name;
    OptionType type = OptionType::Spin;
    std::string defaultValue;
    std::int64_t min = 0;
    std::int64_t max = 0;
    std::string value;
    std::vector<std::string> vars;  // allowed values of a combo option
    std::function<void(const Option&)> onChange;
    bool hidden = false;   // accepted by setoption, not listed by "uci"
    bool readOnly = false;  // information for the GUI: setoption is accepted but changes nothing
    bool profile = false;  // reset to its default before a personality profile is loaded (PRF-02)

    std::int64_t asInt() const;
    bool asBool() const { return value == "true"; }
    const std::string& asString() const { return value; }
};

class Options {
   public:
    Option& add(const std::string& name, OptionType type, const std::string& def, std::int64_t min = 0,
                std::int64_t max = 0, std::function<void(const Option&)> onChange = nullptr);
    Option* find(const std::string& name);
    const Option* find(const std::string& name) const;

    // The "option name ..." lines for the uci command, in registration order.
    std::vector<std::string> uciLines() const;

    enum class SetResult { Ok, Clamped, Unknown, Invalid };
    // Sets a value from text (setoption or profile). Spin values out of range are clamped.
    // Runs the change callback unless `silent` is set.
    SetResult set(const std::string& name, const std::string& value, bool silent = false);
    // Restores the default value of one option (no callback).
    void reset(const std::string& name);
    // Restores the default value of all profile options (no callbacks).
    void resetProfileOptions();

    std::int64_t getInt(const std::string& name) const;
    bool getBool(const std::string& name) const;
    std::string getString(const std::string& name) const;

    const std::vector<Option>& all() const { return options_; }

   private:
    std::vector<Option> options_;
};

extern Options options;

std::string toLower(std::string s);
// Whole number of a tool argument, set to the nearest value in min..max; false if s is not a number.
bool parseClamped(const std::string& s, std::int64_t min, std::int64_t max, std::int64_t& out);
bool iequals(const std::string& a, const std::string& b);
void parseSetOption(const std::string& line, std::string& name, std::string& value, bool& hasValue);

}  // namespace sice
