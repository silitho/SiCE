// SiCE – character encoding of paths and input lines (EXT-102).
#include "textencoding.h"

#ifdef _WIN32
#include <windows.h>

#include <clocale>
#include <cstdio>
#include <io.h>
#endif

namespace sice {

#ifdef _WIN32

namespace {

// The code page an input line has if it is not UTF-8: that of the console when typed there,
// otherwise the ANSI code page of the system (GetACP is UTF-8 because of the manifest).
UINT localCodePage() {
    if (_isatty(_fileno(stdin))) return GetConsoleCP();
    DWORD cp = 0;
    if (!GetLocaleInfoW(LOCALE_SYSTEM_DEFAULT, LOCALE_IDEFAULTANSICODEPAGE | LOCALE_RETURN_NUMBER,
                        reinterpret_cast<LPWSTR>(&cp), sizeof(cp) / sizeof(wchar_t)) ||
        cp == 0)
        return 1252;
    return cp;
}

}  // namespace

// The manifest makes the Windows functions use UTF-8, the locale does the same for the C library,
// which std::filesystem uses to convert paths. Without both, a path such as C:\Users\Jörg throws.
void useUtf8Paths() { std::setlocale(LC_CTYPE, ".UTF-8"); }

void toUtf8(std::string& line) {
    if (line.empty()) return;
    const int size = static_cast<int>(line.size());
    if (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, line.data(), size, nullptr, 0) > 0) return;
    const UINT cp = localCodePage();
    const int wn = MultiByteToWideChar(cp, 0, line.data(), size, nullptr, 0);
    if (wn <= 0) return;
    std::wstring wide(static_cast<std::size_t>(wn), L'\0');
    MultiByteToWideChar(cp, 0, line.data(), size, &wide[0], wn);
    const int n = WideCharToMultiByte(CP_UTF8, 0, wide.data(), wn, nullptr, 0, nullptr, nullptr);
    if (n <= 0) return;
    std::string out(static_cast<std::size_t>(n), '\0');
    WideCharToMultiByte(CP_UTF8, 0, wide.data(), wn, &out[0], n, nullptr, nullptr);
    line = out;
}

#else

void useUtf8Paths() {}
void toUtf8(std::string&) {}

#endif

}  // namespace sice
