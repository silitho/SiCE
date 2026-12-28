// SiCE – character encoding of paths and input lines (EXT-102).
#pragma once

#include <string>

namespace sice {

// Call once before the first path is used. Windows: paths are UTF-8 from here on, so that folders
// with letters outside ASCII work. Elsewhere it does nothing.
void useUtf8Paths();

// Windows: a line that is not valid UTF-8 (an older GUI or the console sends the local code page)
// is converted to UTF-8. Elsewhere it does nothing.
void toUtf8(std::string& line);

}  // namespace sice
