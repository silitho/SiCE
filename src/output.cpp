// SiCE – layer 1: output and debug log.
#include "output.h"

#include <chrono>
#include <ctime>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <mutex>
#include <sstream>

namespace sice::out {

namespace {
std::mutex mtx;
std::ofstream logFile;

std::string timestamp() {
    using namespace std::chrono;
    const auto now = system_clock::now();
    const std::time_t t = system_clock::to_time_t(now);
    const auto ms = duration_cast<milliseconds>(now.time_since_epoch()).count() % 1000;
    std::tm tm{};
#ifdef _WIN32
    localtime_s(&tm, &t);
#else
    localtime_r(&t, &tm);
#endif
    std::ostringstream os;
    os << std::put_time(&tm, "%Y-%m-%d %H:%M:%S") << '.' << std::setw(3) << std::setfill('0') << ms;
    return os.str();
}

void log(const char* dir, const std::string& s) {
    if (logFile.is_open()) logFile << timestamp() << ' ' << dir << ' ' << s << '\n' << std::flush;
}
}  // namespace

void line(const std::string& s) {
    std::lock_guard<std::mutex> lock(mtx);
    std::cout << s << '\n' << std::flush;
    log("<<", s);
}

void logInput(const std::string& s) {
    std::lock_guard<std::mutex> lock(mtx);
    log(">>", s);
}

bool setLogFile(const std::string& path) {
    std::lock_guard<std::mutex> lock(mtx);
    if (logFile.is_open()) logFile.close();
    if (path.empty()) return true;
    logFile.open(path, std::ios::app);
    return logFile.is_open();
}

}  // namespace sice::out
