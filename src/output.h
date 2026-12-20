// SiCE – layer 1: thread-safe output to stdout and the optional debug log (VER-03).
#pragma once

#include <string>

namespace sice::out {

// Writes one line to stdout (with newline, flushed immediately) and to the debug log ("<<").
void line(const std::string& s);
// Records an input line in the debug log (">>").
void logInput(const std::string& s);
// Opens (append) or closes (empty path) the debug log. Returns false if the file cannot be opened.
bool setLogFile(const std::string& path);

}  // namespace sice::out
