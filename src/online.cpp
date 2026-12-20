// Optional online services (ME-54, SPEC EXT-08). See online.h.
//
// Usage rules of the services (checked 2026-12-19, see docs/ARCHITECTURE.md):
// - Lichess API: one request at a time; after HTTP 429 wait a full minute.
// - chessdb.cn: no published restrictions; SiCE queries at most once per move.
// SiCE therefore sends requests strictly one after another, stops asking a service for
// 60 s after a 429 answer, and gives up after the timeout (default 1 s).
#include "online.h"

#ifdef SICE_ONLINE
#include <curl/curl.h>

#include <chrono>
#include <cstdlib>
#include <mutex>
#endif

namespace sice::online {

#ifndef SICE_ONLINE

bool available() { return false; }
Answer bookMove(const std::string&) { return {}; }
Answer tablebase(const std::string&) { return {}; }
void setTimeoutMs(long) {}

#else

namespace {

#ifndef SICE_VERSION
#define SICE_VERSION "dev"
#endif

std::mutex gMutex;  // one request at a time (Lichess API rule)
long gTimeoutMs = 1000;

using Clock = std::chrono::steady_clock;
struct Service {
    Clock::time_point blockedUntil{};
};
Service gBook, gTb;

std::size_t collect(char* data, std::size_t size, std::size_t n, void* user) {
    auto* s = static_cast<std::string*>(user);
    if (s->size() > (1u << 20)) return 0;  // answers are small; refuse anything huge
    s->append(data, size * n);
    return size * n;
}

std::string urlEncode(const std::string& s) {
    static const char* hex = "0123456789ABCDEF";
    std::string out;
    for (unsigned char c : s) {
        if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-' ||
            c == '_' || c == '.' || c == '~' || c == '/')
            out += static_cast<char>(c);
        else {
            out += '%';
            out += hex[c >> 4];
            out += hex[c & 15];
        }
    }
    return out;
}

std::string baseUrl(const char* env, const char* def) {
    const char* v = std::getenv(env);  // only for tests against a local server
    return (v && *v) ? std::string(v) : std::string(def);
}

// GET url; returns the body on HTTP 200, otherwise an empty string. Sets the cooldown on 429.
std::string get(const std::string& url, Service& svc) {
    std::lock_guard<std::mutex> lock(gMutex);
    if (Clock::now() < svc.blockedUntil) return {};
    static std::once_flag init;
    std::call_once(init, [] { curl_global_init(CURL_GLOBAL_DEFAULT); });
    CURL* c = curl_easy_init();
    if (!c) return {};
    std::string body;
    curl_easy_setopt(c, CURLOPT_URL, url.c_str());
    curl_easy_setopt(c, CURLOPT_USERAGENT, "SiCE/" SICE_VERSION " (UCI chess engine)");
    curl_easy_setopt(c, CURLOPT_TIMEOUT_MS, gTimeoutMs);
    curl_easy_setopt(c, CURLOPT_CONNECTTIMEOUT_MS, gTimeoutMs);
    curl_easy_setopt(c, CURLOPT_NOSIGNAL, 1L);
    curl_easy_setopt(c, CURLOPT_FOLLOWLOCATION, 1L);
    curl_easy_setopt(c, CURLOPT_MAXREDIRS, 3L);
    curl_easy_setopt(c, CURLOPT_WRITEFUNCTION, collect);
    curl_easy_setopt(c, CURLOPT_WRITEDATA, &body);
    const CURLcode rc = curl_easy_perform(c);
    long status = 0;
    curl_easy_getinfo(c, CURLINFO_RESPONSE_CODE, &status);
    curl_easy_cleanup(c);
    if (status == 429) svc.blockedUntil = Clock::now() + std::chrono::seconds(60);
    if (rc != CURLE_OK || status != 200) return {};
    return body;
}

// Value of the first string field "key":"..." at or after position from (before limit).
std::string jsonString(const std::string& s, const std::string& key, std::size_t from, std::size_t limit) {
    const std::string k = "\"" + key + "\":\"";
    const std::size_t p = s.find(k, from);
    if (p == std::string::npos || p >= limit) return {};
    const std::size_t b = p + k.size();
    const std::size_t e = s.find('"', b);
    return e == std::string::npos ? std::string() : s.substr(b, e - b);
}

int jsonInt(const std::string& s, const std::string& key, std::size_t from, std::size_t limit) {
    const std::string k = "\"" + key + "\":";
    const std::size_t p = s.find(k, from);
    if (p == std::string::npos || p >= limit) return 0;
    return std::atoi(s.c_str() + p + k.size());  // "null" gives 0
}

}  // namespace

bool available() { return true; }

void setTimeoutMs(long ms) { gTimeoutMs = ms < 100 ? 100 : ms; }

Answer bookMove(const std::string& fen) {
    Answer a;
    const std::string url = baseUrl("SICE_CHESSDB_URL", "https://www.chessdb.cn/cdb.php") +
                            "?action=querybest&board=" + urlEncode(fen);
    std::string body = get(url, gBook);
    while (!body.empty() && (body.back() == '\n' || body.back() == '\r' || body.back() == ' ' ||
                             body.back() == '\0'))
        body.pop_back();
    // "move:e2e4" (book) or "egtb:e2e4" (tablebase); "search:..." is only a candidate.
    for (const char* prefix : {"move:", "egtb:"}) {
        const std::string p(prefix);
        if (body.compare(0, p.size(), p) == 0) {
            a.move = body.substr(p.size());
            a.ok = !a.move.empty();
        }
    }
    return a;
}

Answer tablebase(const std::string& fen) {
    Answer a;
    const std::string url =
        baseUrl("SICE_LICHESS_TB_URL", "https://tablebase.lichess.ovh/standard") + "?fen=" + urlEncode(fen);
    const std::string body = get(url, gTb);
    const std::size_t moves = body.find("\"moves\":[");
    if (body.empty() || moves == std::string::npos) return a;
    a.category = jsonString(body, "category", 0, moves);
    a.dtz = jsonInt(body, "dtz", 0, moves);
    if (a.category.empty() || a.category == "unknown") return a;
    // The moves are sorted best first.
    a.move = jsonString(body, "uci", moves, body.size());
    a.ok = !a.move.empty();
    return a;
}

#endif

}  // namespace sice::online
