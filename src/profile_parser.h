// SiCE – layer 1: Rodent IV personality profiles (SPEC section 10, PRF-01 to PRF-10).
// Own parser, no INI library: one "setoption name <Name> value <Value>" per line; empty lines and
// lines starting with ';' or '#' are ignored.
#pragma once

#include <string>
#include <utility>
#include <vector>

namespace sice {

class Options;

// Directory of the running executable (set from main); used for the profiles/ fallback.
void setExecutablePath(const char* argv0);
std::string executableDir();

// Resolves a profile name: absolute path; relative to the working directory; profiles/ next to
// the executable (PRF-07). Returns an empty string if the file does not exist.
std::string findProfile(const std::string& name);

// Names (without .txt) of the profiles in profiles/ next to the executable, sorted; for the
// combo option Personality (FR-56, SPEC EXT-07).
std::vector<std::string> listProfiles();
// Full path of a profile from listProfiles().
std::string profilePath(const std::string& name);

// Personality sets from profiles/basic.ini (Rodent IV, FR-56, SPEC EXT-42). Sections start with
// "PERSONALITY_SET=<name>" and list "<alias>=<file>"; "USE_PERSONALITY_SET_NO=<n>" selects the
// set (counted from 0) and an uncommented "GUI_PERSONALITYSET" line offers the option
// PersonalitySet. Other Rodent directives are ignored.
struct PersonalitySets {
    struct Set {
        std::string name;
        std::vector<std::pair<std::string, std::string>> entries;  // alias, file
    };
    std::vector<Set> sets;
    int used = 0;
    bool guiOption = false;
    bool empty() const { return sets.empty(); }
};
PersonalitySets loadPersonalitySets();

// Resets all profile options to their defaults (PRF-02, PRF-10) and, unless `file` is empty,
// applies the profile. Unknown options are ignored (PRF-03); invalid lines are skipped with
// "info string warning: ..." (PRF-09). Returns false (and changes nothing) if the file is missing.
bool loadProfile(Options& opts, const std::string& file);

// FR-129, SPEC EXT-45: checks a profile without loading it. Reports unknown options (with the
// closest valid name), values out of range or invalid, missing values, options set twice and
// unreadable lines as "info string checkprofile: ..." lines, then a summary. Returns the number
// of problems, or -1 if the file is not found.
int checkProfile(const Options& opts, const std::string& file);

}  // namespace sice
