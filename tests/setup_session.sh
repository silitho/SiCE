#!/bin/bash
# SiCE Test Session Setup
# Erstellt und initialisiert eine neue Testsession mit einzigartiger ID
# Verhindert, dass sich Testsessions gegenseitig behindern

set -euo pipefail

# =============================================================================
# KONFIGURATION
# =============================================================================

# Basisverzeichnis für alle Sessions
SICE_SESSIONS_BASE="${SICE_SESSIONS_BASE:-/tmp/sice_sessions}"

# Projektverzeichnis
if [ -n "${BASH_SOURCE[0]:-}" ]; then
    PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
else
    PROJECT_DIR="${SICE_PROJECT_DIR:-.}"
fi

# Standard-Engine-Pfad
DEFAULT_ENGINE="${SICE_ENGINE:-$PROJECT_DIR/../build/sice}"

# =============================================================================
# HILFSFUNKTIONEN
# =============================================================================

function usage() {
    cat << EOF
Usage: source $(basename "$0") [OPTIONS]
       oder: . $(basename "$0") [OPTIONS]

Erstellt eine neue Testsession mit einzigartiger ID und isolierten Verzeichnissen.

OPTIONS:
  -i, --id ID           Verwende spezifische Session-ID (statt auto-generiert)
  -e, --engine PATH     Pfad zur SiCE Engine (Standard: $DEFAULT_ENGINE)
  -b, --base DIR        Basisverzeichnis für Sessions (Standard: $SICE_SESSIONS_BASE)
  -c, --clean           Räume alte Sessions auf (> 24 Stunden)
  -h, --help            Zeige diese Hilfe

UMGEBUNGSVARIABLEN:
  SICE_SESSION_ID       Session-ID (wird generiert, wenn nicht gesetzt)
  SICE_SESSION_BASE     Basisverzeichnis für alle Sessions
  SICE_SESSION_DIR      Session-spezifisches Arbeitsverzeichnis
  SICE_SESSION_TMP      Session-spezifisches Temp-Verzeichnis
  SICE_SESSION_RESULTS  Session-spezifisches Results-Verzeichnis
  SICE_SESSION_LOGS     Session-spezifisches Log-Verzeichnis
  SICE_ENGINE           Pfad zur SiCE Engine
  SICE_PROJECT_DIR     Projektverzeichnis

BEISPIELE:
  # Neue Session starten
  source $(basename "$0")
  
  # Session mit spezifischer ID
  source $(basename "$0") -i my_test_session
  
  # Session mit custom Engine
  source $(basename "$0") -e /path/to/sice
  
  # Alte Sessions aufräumen und neue starten
  source $(basename "$0") -c
EOF
}

function generate_session_id() {
    # Generiere eine einzigartige Session-ID: user_timestamp_pid_random
    local random_num=$((RANDOM % 10000))
    echo "sice_${USER:-user}_$(date +%Y%m%d_%H%M%S)_${$}_${random_num}"
}

function cleanup_old_sessions() {
    local base_dir="$1"
    local max_age_hours="${2:-24}"
    
    if [ ! -d "$base_dir" ]; then
        return
    fi
    
    echo "Cleaning up old sessions (> $max_age_hours hours) from $base_dir..."
    
    find "$base_dir" -type d -name "sice_*" -mtime +$((max_age_hours / 24)) -exec rm -rf {} + 2>/dev/null || true
    
    echo "Cleanup complete."
}

function create_session_directories() {
    local session_dir="$1"
    
    mkdir -p "$session_dir"
    mkdir -p "$session_dir/tmp"
    mkdir -p "$session_dir/results"
    mkdir -p "$session_dir/logs"
    mkdir -p "$session_dir/cache"
    
    echo "Session directories created: $session_dir"
}

# =============================================================================
# HAUPTPROGRAMM
# =============================================================================

# Parse Arguments
SESSION_ID=""
ENGINE_PATH=""
CLEANUP=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        -i|--id)
            SESSION_ID="$2"
            shift 2
            ;;
        -e|--engine)
            ENGINE_PATH="$2"
            shift 2
            ;;
        -b|--base)
            SICE_SESSIONS_BASE="$2"
            shift 2
            ;;
        -c|--clean)
            CLEANUP=true
            shift
            ;;
        -h|--help)
            usage
            return 0 2>/dev/null || exit 0
            ;;
        *)
            echo "Unknown option: $1"
            usage
            return 1 2>/dev/null || exit 1
            ;;
    esac
done

# Cleanup alte Sessions wenn angefordert
if [ "$CLEANUP" = true ]; then
    cleanup_old_sessions "$SICE_SESSIONS_BASE" 24
fi

# Session-ID generieren oder verwenden
if [ -n "$SESSION_ID" ]; then
    SICE_SESSION_ID="$SESSION_ID"
elif [ -n "${SICE_SESSION_ID:-}" ]; then
    # Bereits gesetzt, verwenden
    :
elif [ -n "${SESSION_ID:-}" ]; then
    SICE_SESSION_ID="$SESSION_ID"
elif [ -n "${VIBE_SESSION_ID:-}" ]; then
    SICE_SESSION_ID="sice_${VIBE_SESSION_ID}"
else
    SICE_SESSION_ID=$(generate_session_id)
fi

# Exportiere Session-ID
export SICE_SESSION_ID

# Session-Verzeichnisse
SICE_SESSION_DIR="$SICE_SESSIONS_BASE/$SICE_SESSION_ID"
SICE_SESSION_TMP="$SICE_SESSION_DIR/tmp"
SICE_SESSION_RESULTS="$SICE_SESSION_DIR/results"
SICE_SESSION_LOGS="$SICE_SESSION_DIR/logs"
SICE_SESSION_CACHE="$SICE_SESSION_DIR/cache"

# Exportiere alle Session-Pfade
export SICE_SESSION_DIR
export SICE_SESSION_TMP
export SICE_SESSION_RESULTS
export SICE_SESSION_LOGS
export SICE_SESSION_CACHE
export SICE_SESSIONS_BASE

# Engine-Pfad setzen
if [ -n "$ENGINE_PATH" ]; then
    SICE_ENGINE="$ENGINE_PATH"
elif [ -n "${SICE_ENGINE:-}" ]; then
    # Bereits gesetzt, verwenden
    :
else
    SICE_ENGINE="$DEFAULT_ENGINE"
fi

# Exportiere Engine-Pfad
export SICE_ENGINE

# Projektverzeichnis exportieren
export SICE_PROJECT_DIR

# Erstelle Session-Verzeichnisse
create_session_directories "$SICE_SESSION_DIR"

# Setze Standard-TIMEOUT
export TIMEOUT=${TIMEOUT:-30}

# Information ausgeben
echo ""
echo "================================================================"
echo "SiCE Test Session Initialisiert"
echo "================================================================"
echo "Session ID:     $SICE_SESSION_ID"
echo "Session Dir:    $SICE_SESSION_DIR"
echo "Session Tmp:    $SICE_SESSION_TMP"
echo "Session Results:$SICE_SESSION_RESULTS"
echo "Session Logs:   $SICE_SESSION_LOGS"
echo "Session Cache:  $SICE_SESSION_CACHE"
echo "Engine:         $SICE_ENGINE"
echo "Project Dir:    $PROJECT_DIR"
echo "Timeout:        $TIMEOUT seconds"
echo "================================================================"
echo ""
echo "Verwende 'cleanup_session' um die Session aufzuräumen."
echo ""

# Funktion zum Aufräumen definieren
cleanup_session() {
    if [ -d "$SICE_SESSION_DIR" ]; then
        echo "Cleaning up session: $SICE_SESSION_DIR"
        rm -rf "$SICE_SESSION_DIR"
        echo "Session cleanup complete."
    fi
    unset SICE_SESSION_ID
    unset SICE_SESSION_DIR
    unset SICE_SESSION_TMP
    unset SICE_SESSION_RESULTS
    unset SICE_SESSION_LOGS
    unset SICE_SESSION_CACHE
}

export -f cleanup_session

# Erfolg
return 0 2>/dev/null || echo "Session setup complete."
