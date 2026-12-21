#!/bin/bash
# SiCE Test Utilities
# Gemeinsame Funktionen für alle Testskripte
# Mit Session-Isolation, um Kollisionen zwischen Testsessions zu verhindern
# ME-87: Test-Timeouts und Robustere Eingabeverarbeitung
# ME-88: Multi-Line-Input Optimierung

# =============================================================================
# SESSION-ISOLATION KONFIGURATION
# =============================================================================

# Session-ID generieren oder verwenden (wenn nicht gesetzt)
if [ -z "$SICE_SESSION_ID" ]; then
    # Versuche, Session-ID aus Umgebungsvariablen zu holen
    if [ -n "$SESSION_ID" ]; then
        SICE_SESSION_ID="$SESSION_ID"
    elif [ -n "$VIBE_SESSION_ID" ]; then
        SICE_SESSION_ID="$VIBE_SESSION_ID"
    else
        # Generiere eine einzigartige Session-ID: timestamp + Zufallszahl
        SICE_SESSION_ID="sice_${USER:-user}_$(date +%Y%m%d_%H%M%S)_$$"
    fi
    export SICE_SESSION_ID
fi

# Session-spezifisches Basisverzeichnis
SICE_SESSION_BASE="${SICE_SESSION_BASE:-/tmp/sice_sessions}"

# Session-spezifisches Arbeitsverzeichnis
SICE_SESSION_DIR="$SICE_SESSION_BASE/$SICE_SESSION_ID"

# Session-spezifisches Temp-Verzeichnis
SICE_SESSION_TMP="$SICE_SESSION_DIR/tmp"

# Session-spezifisches Results-Verzeichnis
SICE_SESSION_RESULTS="$SICE_SESSION_DIR/results"

# Session-spezifisches Log-Verzeichnis
SICE_SESSION_LOGS="$SICE_SESSION_DIR/logs"

# Verzeichnisse erstellen, falls nicht vorhanden
mkdir -p "$SICE_SESSION_DIR" "$SICE_SESSION_TMP" "$SICE_SESSION_RESULTS" "$SICE_SESSION_LOGS"

# Projektverzeichnis
if [ -n "${BASH_SOURCE[0]:-}" ]; then
    PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
else
    # Fallback wenn BASH_SOURCE nicht verfügbar
    SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
    PROJECT_DIR="${SICE_PROJECT_DIR:-$SCRIPT_DIR/..}"
fi

# Engine-Pfad (kann pro Session überschrieben werden)
ENGINE="${SICE_ENGINE:-$PROJECT_DIR/../build/sice}"

# =============================================================================
# TIMEOUT KONFIGURATION (ME-87)
# =============================================================================

# Standard-Timeouts für verschiedene Testkategorien
# Diese können durch Umgebungsvariablen oder pro Test überschrieben werden

# Grundlegendes Timeout (Default)
TIMEOUT_DEFAULT=${TIMEOUT_DEFAULT:-30}

# Zeit für schnelle Tests (UCI, einfache Befehle)
TIMEOUT_QUICK=${TIMEOUT_QUICK:-10}

# Zeit für normale Tests (Suche bis Tiefe 3-4)
TIMEOUT_NORMAL=${TIMEOUT_NORMAL:-30}

# Zeit für komplexe Tests (Suche bis Tiefe 5-6)
TIMEOUT_COMPLEX=${TIMEOUT_COMPLEX:-60}

# Zeit für Langläufer (Perft, Performance-Tests)
TIMEOUT_LONG=${TIMEOUT_LONG:-120}

# Standard-Timeout (wird verwendet, wenn nichts anderes spezifiziert)
TIMEOUT=${TIMEOUT:-$TIMEOUT_DEFAULT}

# Maximales Timeout (Sicherheit)
TIMEOUT_MAX=${TIMEOUT_MAX:-300}

# Exportiere Timeouts für Unterprozesse
export TIMEOUT_DEFAULT TIMEOUT_QUICK TIMEOUT_NORMAL TIMEOUT_COMPLEX TIMEOUT_LONG TIMEOUT_MAX

# =============================================================================
# ENGINE PFAD ERMITTLUNG (mit Session-Isolation)
# =============================================================================

# Füge den build-Pfad hinzu, falls die Engine nicht gefunden wird
if [ ! -f "$ENGINE" ]; then
    # Versuche alternative Pfade
    for path in "$PROJECT_DIR/../build/sice" "$PROJECT_DIR/../../build/sice" "../build/sice" "./sice"; do
        if [ -f "$path" ]; then
            ENGINE="$path"
            break
        fi
    done
fi

# Exportiere ENGINE für Unterprozesse
export ENGINE

# Test-Counter
PASS=${PASS:-0}
FAIL=${FAIL:-0}
TOTAL=${TOTAL:-0}

# =============================================================================
# SESSION-UTILITY FUNKTIONEN
# =============================================================================

# Session-Informationen anzeigen
function show_session_info() {
    echo ""
    echo "=== Session Information ==="
    echo "Session ID:     $SICE_SESSION_ID"
    echo "Session Dir:    $SICE_SESSION_DIR"
    echo "Session Tmp:    $SICE_SESSION_TMP"
    echo "Session Results:$SICE_SESSION_RESULTS"
    echo "Session Logs:   $SICE_SESSION_LOGS"
    echo "Project Dir:    $PROJECT_DIR"
    echo "Engine:         $ENGINE"
    echo "Timeout (Default): $TIMEOUT_DEFAULT s"
    echo "Timeout (Quick):   $TIMEOUT_QUICK s"
    echo "Timeout (Normal):  $TIMEOUT_NORMAL s"
    echo "Timeout (Complex): $TIMEOUT_COMPLEX s"
    echo "Timeout (Long):    $TIMEOUT_LONG s"
    echo "================================="
}

# Session-Verzeichnisse aufräumen
function cleanup_session() {
    if [ -d "$SICE_SESSION_DIR" ]; then
        echo "Cleaning up session directory: $SICE_SESSION_DIR"
        rm -rf "$SICE_SESSION_DIR"
    fi
}

# Temporäre Datei in Session-Verzeichnis erstellen
function session_mktemp() {
    local prefix="$1"
    local suffix="$2"
    
    # Versuche mktemp
    if command -v mktemp >/dev/null 2>&1; then
        mktemp "$SICE_SESSION_TMP/${prefix}_${SICE_SESSION_ID}_XXXXXX${suffix}"
    else
        # Fallback: Generiere manuell einen einzigartigen Dateinamen
        local timestamp
        timestamp=$(date +%Y%m%d_%H%M%S_%N 2>/dev/null || date +%Y%m%d_%H%M%S)
        local random=$((RANDOM % 10000))
        echo "$SICE_SESSION_TMP/${prefix}_${SICE_SESSION_ID}_${timestamp}_${random}${suffix}"
    fi
}

# Pfad relativ zum Session-Verzeichnis
function session_path() {
    local filepath="$1"
    echo "$SICE_SESSION_DIR/$filepath"
}

# Log-Datei Pfad generieren
function session_log_path() {
    local filename="$1"
    echo "$SICE_SESSION_LOGS/${filename}_${SICE_SESSION_ID}.log"
}

# Ergebnis-Datei Pfad generieren
function session_result_path() {
    local filename="$1"
    echo "$SICE_SESSION_RESULTS/${filename}_${SICE_SESSION_ID}.result"
}

# =============================================================================
# TIMEOUT-UTILITY FUNKTIONEN (ME-87)
# =============================================================================

# Setzt Timeout basierend auf Testkategorie
# Parameter: $1 = Kategorie (quick|normal|complex|long|custom)
#            $2 = Custom-Wert (falls Kategorie = custom)
function set_test_timeout() {
    local category="${1:-normal}"
    local custom_value="${2:-$TIMEOUT_DEFAULT}"
    
    case "$category" in
        quick)
            TIMEOUT="$TIMEOUT_QUICK"
            ;;
        normal)
            TIMEOUT="$TIMEOUT_NORMAL"
            ;;
        complex)
            TIMEOUT="$TIMEOUT_COMPLEX"
            ;;
        long)
            TIMEOUT="$TIMEOUT_LONG"
            ;;
        custom)
            TIMEOUT="$custom_value"
            ;;
        *)
            TIMEOUT="$TIMEOUT_DEFAULT"
            ;;
    esac
    
    # Sicherheitscheck: Timeout nicht über Maximum
    if [ "$TIMEOUT" -gt "$TIMEOUT_MAX" ] 2>/dev/null; then
        TIMEOUT="$TIMEOUT_MAX"
    fi
    
    export TIMEOUT
    echo "Timeout set to: ${TIMEOUT}s (Category: $category)"
}

# Führt ein Kommando mit Timeout aus und gibt Exit-Code zurück
# Parameter: $1 = Kommando
#            $2 = Timeout (optional, verwendet TIMEOUT)
#            $3 = Log-Dateiname (optional)
function run_with_timeout() {
    local cmd="$1"
    local timeout_override="${2:-$TIMEOUT}"
    local log_file="${3:-}"
    local exit_code
    
    if [ -n "$log_file" ]; then
        log_file="$SICE_SESSION_LOGS/${log_file}_${SICE_SESSION_ID}.log"
        mkdir -p "$(dirname "$log_file")"
    fi
    
    # Führe Kommando aus
    if [ -n "$log_file" ]; then
        if timeout "$timeout_override" bash -c "$cmd" > "$log_file" 2>&1; then
            exit_code=0
        else
            exit_code=$?
        fi
    else
        if timeout "$timeout_override" bash -c "$cmd" 2>/dev/null; then
            exit_code=0
        else
            exit_code=$?
        fi
    fi
    
    return $exit_code
}

# Prüft, ob ein Timeout aufgetreten ist
# Parameter: $1 = Exit-Code
function is_timeout() {
    local exit_code="$1"
    
    # Exit-Code 124 = Timeout (von timeout Befehl)
    # Exit-Code 137 = SIGKILL (von timeout -9)
    # Exit-Code 143 = SIGTERM
    if [ "$exit_code" -eq 124 ] || [ "$exit_code" -eq 137 ] || [ "$exit_code" -eq 143 ]; then
        return 0
    fi
    
    return 1
}

# Gibt Timeout-Fehler aus
function echo_timeout_error() {
    echo "  ⏰ TIMEOUT: Test hat das Timeout von ${TIMEOUT}s überschritten"
    echo "     => Erhöhe das Timeout oder optimiere den Test"
}

# =============================================================================
# MULTI-LINE INPUT FUNKTIONEN (ME-88)
# =============================================================================

# Sendet Multi-Line-Input an die Engine
# Parameter: $1 = Array von Zeilen (als getrennte Argumente)
#            $2 = Timeout (optional)
#            $3 = Erwartete Ausgabe (optional)
function send_multiline_uci() {
    local lines=("$@")
    local timeout_override="$TIMEOUT"
    local expected=""
    local input=""
    local log_file
    
    # Extrahiere Parameter
    local last_index=$(( ${#lines[@]} - 1 ))
    local second_last=$(( ${#lines[@]} - 2 ))
    
    # Prüfe, ob letzte Parameter Timeout oder Expected sind
    if [[ "${lines[$last_index]}" =~ ^[0-9]+$ ]]; then
        timeout_override="${lines[$last_index]}"
        unset lines[$last_index]
        last_index=$(( ${#lines[@]} - 1 ))
    fi
    
    # Baue Input zusammen
    for line in "${lines[@]}"; do
        input+="${line}\n"
    done
    
    log_file=$(session_log_path "multiline_uci_$(date +%Y%m%d_%H%M%S)")
    
    # Führe den Befehl aus
    local output
    output=$(printf "$input" | timeout "$timeout_override" "$ENGINE" 2>&1 | tee "$log_file")
    
    # Wenn Expected gesetzt, prüfe ob es in der Ausgabe ist
    if [ -n "$expected" ]; then
        if [[ "$output" == *"$expected"* ]]; then
            return 0
        else
            return 1
        fi
    fi
    
    echo "$output"
    return 0
}

# Erstellt einen UCI-Befehls-Block
# Parameter: $@ = UCI-Befehle (jeweils ein Argument)
# Gibt: Zeichenkette mit \n-getrennten Befehlen
function build_uci_input() {
    local input=""
    for cmd in "$@"; do
        input+="${cmd}\n"
    done
    echo -ne "$input"
}

# Sendet UCI-Befehle mit automatischer Session-Erkennung
# Parameter: $@ = UCI-Befehle
function send_uci_sequence() {
    local input
    input=$(build_uci_input "$@")
    
    local log_file
    log_file=$(session_log_path "uci_sequence_$(date +%Y%m%d_%H%M%S)")
    
    # Führe die Sequenz aus
    local output
    output=$(printf "$input" | timeout "$TIMEOUT" "$ENGINE" 2>&1 | tee "$log_file")
    
    echo "$output"
    return 0
}

# Sendet UCI-Befehle und wartet auf spezifische Ausgabe
# Parameter: $1 = UCI-Befehls-Sequenz (Array)
#            $2 = Erwartete Ausgabe
#            $3 = Timeout (optional)
function send_uci_and_wait() {
    local -a commands=("$@")
    local expected="${commands[-1]}"
    local timeout_override="$TIMEOUT"
    
    # Letztes Element ist Expected, davor Timeout?
    if [[ "${commands[-2]}" =~ ^[0-9]+$ ]] && [ ${#commands[@]} -gt 2 ]; then
        timeout_override="${commands[-2]}"
        unset commands[-2]
        unset commands[-1]
    else
        unset commands[-1]
    fi
    
    local input
    input=$(build_uci_input "${commands[@]}")
    
    local log_file
    log_file=$(session_log_path "uci_wait_$(date +%Y%m%d_%H%M%S)")
    
    # Führe Befehle aus und warte auf Expected
    local output
    output=$(printf "$input" | timeout "$timeout_override" "$ENGINE" 2>&1 | tee "$log_file")
    
    # Prüfe auf Expected
    if [ -n "$expected" ] && [[ "$output" == *"$expected"* ]]; then
        echo "$output"
        return 0
    elif [ -n "$expected" ]; then
        echo "$output"
        return 1
    else
        echo "$output"
        return 0
    fi
}

# =============================================================================
# ROBUSTE EINGABEVERARBEITUNG (ME-87)
# =============================================================================

# Validiert und bereinigt Eingabe
# Parameter: $1 = Roh-Eingabe
# Gibt: Bereinigte Eingabe
function sanitize_input() {
    local input="$1"
    
    # Entferne gefährliche Zeichen
    input=$(echo "$input" | tr -d '\r' | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')
    
    # Ersetze mehrere Leerzeichen durch eins
    input=$(echo "$input" | tr -s '[:space:]')
    
    echo "$input"
}

# Prüft, ob Eingabe valide ist
# Parameter: $1 = Eingabe
#            $2 = Muster (Regex, optional)
function validate_input() {
    local input="$1"
    local pattern="${2:-.*}"
    
    if [[ "$input" =~ $pattern ]]; then
        return 0
    fi
    
    return 1
}

# Sicherer printf für UCI-Befehle
# Parameter: $@ = Befehle
function safe_printf() {
    local input=""
    for arg in "$@"; do
        # Bereinige jeden Parameter
        local sanitized
        sanitized=$(sanitize_input "$arg")
        input+="${sanitized}\n"
    done
    
    printf "%b" "$input"
}

# =============================================================================
# COUNTER FUNKTIONEN
# =============================================================================

function increment_total() {
    TOTAL=$((TOTAL + 1))
}

function increment_pass() {
    PASS=$((PASS + 1))
}

function increment_fail() {
    FAIL=$((FAIL + 1))
}

# =============================================================================
# AUSGABE FUNKTIONEN
# =============================================================================

function echo_pass() {
    echo "  PASS: $1"
    increment_pass
}

function echo_fail() {
    echo "  FAIL: $1"
    increment_fail
}

function echo_skip() {
    echo "  SKIP: $1"
    increment_total
}

function echo_info() {
    echo "  INFO: $1"
}

function echo_warn() {
    echo "  WARN: $1"
}

# =============================================================================
# UCI-KOMMUNIKATION (mit Session-Isolation und Timeout-Unterstützung)
# =============================================================================

function send_uci_command() {
    local cmd="$1"
    local expected="$2"
    local timeout_override="${3:-$TIMEOUT}"
    local input="uci\n${cmd}\n"
    local log_file
    
    log_file=$(session_log_path "uci_command_$(date +%Y%m%d_%H%M%S)")
    
    # Führe den Befehl aus und erfasse die Ausgabe
    local output
    local exit_code
    
    output=$(printf "$input" | timeout "$timeout_override" "$ENGINE" 2>&1 | tee "$log_file")
    exit_code=${PIPESTATUS[0]}
    
    # Prüfe auf Timeout
    if [ $exit_code -eq 124 ] || [ $exit_code -eq 137 ]; then
        echo_timeout_error
        return 1
    fi
    
    # Wenn wir auf eine bestimmte Ausgabe warten, filtern wir
    if [ -n "$expected" ]; then
        # Warte auf die erwartete Zeile
        while IFS= read -r line; do
            if [[ "$line" == *"$expected"* ]]; then
                echo "$line"
                return 0
            fi
        done <<< "$output"
        echo "Expected output not found: $expected"
        return 1
    fi
    
    echo "$output"
    return 0
}

function send_simple_command() {
    local input="$1"
    local timeout_override="${2:-$TIMEOUT}"
    local log_file
    
    log_file=$(session_log_path "simple_command_$(date +%Y%m%d_%H%M%S)")
    
    local output
    local exit_code
    
    output=$(printf "$input" | timeout "$timeout_override" "$ENGINE" 2>&1 | tee "$log_file")
    exit_code=${PIPESTATUS[0]}
    
    # Prüfe auf Timeout
    if [ $exit_code -eq 124 ] || [ $exit_code -eq 137 ]; then
        echo_timeout_error
        return 1
    fi
    
    echo "$output"
    return 0
}

function capture_uci_output() {
    local input="$1"
    local timeout_override="${2:-$TIMEOUT}"
    local log_file
    
    log_file=$(session_log_path "capture_output_$(date +%Y%m%d_%H%M%S)")
    
    # Führe den Befehl aus und speichere in Log
    local output
    output=$(printf "$input" | timeout "$timeout_override" "$ENGINE" 2>&1 | tee "$log_file")
    
    echo "$output"
    return 0
}

# =============================================================================
# ENGINE PRÜFEN
# =============================================================================

function check_engine() {
    if [ ! -f "$ENGINE" ]; then
        echo "Engine nicht gefunden: $ENGINE"
        echo "Bitte die Engine bauen oder SICE_ENGINE Umgebungsvariable setzen"
        return 1
    fi
    
    if [ ! -x "$ENGINE" ]; then
        echo "Engine nicht ausführbar: $ENGINE"
        echo "Bitte chmod +x für die Engine ausführen"
        return 1
    fi
    
    return 0
}

# =============================================================================
# ZEIT MESSEN
# =============================================================================

function measure_time() {
    local cmd="$1"
    local expected="$2"
    local timeout_override="${3:-$TIMEOUT}"
    local log_file
    
    log_file=$(session_log_path "measure_time_$(date +%Y%m%d_%H%M%S)")
    
    # Sende den Befehl und miss die Zeit
    local START_MS
    local END_MS
    START_MS=$(date +%s%3N 2>/dev/null || date +%s)
    
    local output
    output=$(printf "uci\n$cmd\n" | timeout "$timeout_override" "$ENGINE" 2>&1 | tee "$log_file")
    
    END_MS=$(date +%s%3N 2>/dev/null || date +%s)
    local ELAPSED_MS=$((END_MS - START_MS))
    
    # Extrahiere die erwartete Ausgabe
    local result=""
    while IFS= read -r line; do
        if [[ "$line" == *"$expected"* ]]; then
            result="$line"
            break
        fi
    done <<< "$output"
    
    echo "$ELAPSED_MS"
    return 0
}

# =============================================================================
# TEST ERGEBNIS SPEICHERN
# =============================================================================

function save_test_result() {
    local test_name="$1"
    local result="$2"
    local spec_ids="${3:-}"
    local details="${4:-}"
    local result_file
    
    result_file=$(session_result_path "${test_name// /_}")
    
    cat > "$result_file" << EOF
Test: $test_name
Result: $result
SPEC IDs: $spec_ids
Session: $SICE_SESSION_ID
Timestamp: $(date +%Y-%m-%d\%H:%M:%S 2>/dev/null || date +%Y-%m-%d\ %H:%M:%S)
Details: $details
EOF
    
    echo "$result_file"
}

# =============================================================================
# TEST ZUSAMMENFASSUNG
# =============================================================================

function show_summary() {
    echo ""
    echo "=== Zusammenfassung ==="
    echo "Session: $SICE_SESSION_ID"
    echo "Bestanden: $PASS/$TOTAL"
    echo "Fehlgeschlagen: $FAIL/$TOTAL"
    
    # Speichere Zusammenfassung in Session-Verzeichnis
    cat > "$SICE_SESSION_DIR/summary.txt" << EOF
Session: $SICE_SESSION_ID
Timestamp: $(date +%Y-%m-%d\%H:%M:%S 2>/dev/null || date +%Y-%m-%d\ %H:%M:%S)
Total: $TOTAL
Passed: $PASS
Failed: $FAIL
Timeouts: $((TOTAL - PASS - FAIL))
EOF
    
    if [ $FAIL -eq 0 ]; then
        echo "Alle Tests bestanden!"
        return 0
    else
        echo "Einige Tests fehlgeschlagen"
        return 1
    fi
}

# =============================================================================
# INITIALISIERUNG
# =============================================================================

# Zeige Session-Info beim ersten Aufruf
if [ "${SHOW_SESSION_INFO:-true}" = "true" ]; then
    show_session_info
    export SHOW_SESSION_INFO=false
fi
