// SiCE – entry point (layer 1).
// Without arguments SiCE waits silently for the first input line: "uci" starts the UCI
// protocol, any other command starts the console mode (SPEC MOD-01 to MOD-04).
// Command line parameters and commands: see Engine::commandLine (SPEC ARG-01 to ARG-10).
#include <iostream>
#include <string>

#include "profile_parser.h"
#include "textencoding.h"
#include "uci.h"

int main(int argc, char** argv) {
    std::ios::sync_with_stdio(false);
    // Reading a command must not flush std::cout: that would bypass the lock in out::line while the
    // search thread prints (ME-268). out::line flushes every line itself.
    std::cin.tie(nullptr);
    sice::useUtf8Paths();  // before the first path (EXT-102)
    sice::setExecutablePath(argc > 0 ? argv[0] : nullptr);
    sice::Engine engine;
    bool readIni = true;  // FR-128: sice.ini unless --no-ini (--help and --version never need it)
    bool helpOrVersion = false;
    bool hasConfig = false;  // FR-167: --config <file> replaces the automatic search
    std::string configFile;
    for (int i = 1; i < argc; ++i) {
        const std::string a = argv[i];
        if (a.empty() || a[0] != '-') break;  // a command: its arguments are not options
        if (a == "--no-ini") readIni = false;
        if (a == "-h" || a == "--help" || a == "-v" || a == "--version") helpOrVersion = true;
        if (a == "--config" && i + 1 < argc) {
            hasConfig = true;
            configFile = argv[i + 1];
        }
        if (a == "--hash" || a == "--threads" || a == "--profile" || a == "--book" || a == "--syzygy" ||
            a == "--option" || a == "--config")
            ++i;  // skip the value
    }
    if (!helpOrVersion && hasConfig) {
        if (configFile.empty() || engine.loadStartupFile(configFile).empty()) {
            std::cerr << "error: cannot read config file " << configFile << "\ntry 'sice --help'" << std::endl;
            return 2;
        }
    } else if (!helpOrVersion && readIni) {
        engine.loadStartupFile();
    }
    if (argc > 1) {
        const int rc = engine.commandLine(argc, argv);
        if (rc >= 0) return rc;
    }

    std::string first;
    if (!std::getline(std::cin, first)) return 0;
    return engine.loop(first);
}
