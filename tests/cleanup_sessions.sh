#!/bin/bash
# SiCE Session Cleanup Tool
# Räumt alte oder alle Test-Sessions auf

set -euo pipefail

# Farben
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Standard-Basisverzeichnis
SICE_SESSIONS_BASE="${1:-/tmp/sice_sessions}"

# =============================================================================
# FUNKTIONEN
# =============================================================================

function usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS] [SESSION_DIR]

Räumt SiCE Test-Sessions auf.

OPTIONS:
  -a, --all            Alle Sessions löschen
  -o, --old HOURS      Sessions älter als HOURS löschen (Standard: 24)
  -i, --id ID          Spezifische Session-ID löschen
  -f, --force          Ohne Bestätigung löschen
  -h, --help           Zeige diese Hilfe

BEISPIELE:
  # Alle Sessions älter als 24 Stunden löschen
  $(basename "$0")

  # Alle Sessions löschen
  $(basename "$0") -a

  # Sessions älter als 48 Stunden löschen
  $(basename "$0") -o 48

  # Spezifische Session löschen
  $(basename "$0") -i sice_user_20241220_143000_12345

  # Sessions in custom Verzeichnis löschen
  $(basename "$0") /custom/sessions/dir
EOF
}

function confirm_delete() {
    local dir="$1"
    local count="$2"
    
    if [ "$FORCE" = true ]; then
        return 0
    fi
    
    echo ""
    echo -e "${YELLOW}WARNING: About to delete $count session(s) from:${NC}"
    echo "  $dir"
    echo ""
    echo -e "${YELLOW}This cannot be undone!${NC}"
    echo ""
    
    if [ "$count" -gt 1 ]; then
        echo "Sessions to delete:"
        find "$dir" -maxdepth 1 -type d -name "sice_*" -mtime +"$AGE_DAYS" -printf "  - %f\n" | head -10
        if [ "$count" -gt 10 ]; then
            echo "  ... and $((count - 10)) more"
        fi
    fi
    
    read -p "Delete these sessions? [y/N] " -n 1 -r
    echo ""
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        return 0
    else
        echo "Aborted."
        exit 0
    fi
}

function delete_sessions() {
    local base_dir="$1"
    local pattern="$2"
    
    if [ ! -d "$base_dir" ]; then
        echo -e "${RED}Directory not found: $base_dir${NC}"
        return 1
    fi
    
    # Zähle Sessions
    local count=0
    if [ "$pattern" = "all" ]; then
        count=$(find "$base_dir" -maxdepth 1 -type d -name "sice_*" | wc -l)
    else
        count=$(find "$base_dir" -maxdepth 1 -type d -name "sice_*" -mtime +"$pattern" | wc -l)
    fi
    
    if [ $count -eq 0 ]; then
        echo -e "${GREEN}No sessions to delete.${NC}"
        return 0
    fi
    
    # Bestätigung
    confirm_delete "$base_dir" "$count" || return 0
    
    # Löschen
    if [ "$pattern" = "all" ]; then
        echo "Deleting all sessions from $base_dir..."
        find "$base_dir" -maxdepth 1 -type d -name "sice_*" -exec rm -rf {} + 2>/dev/null || true
    else
        echo "Deleting sessions older than ${pattern} days from $base_dir..."
        find "$base_dir" -maxdepth 1 -type d -name "sice_*" -mtime +"$pattern" -exec rm -rf {} + 2>/dev/null || true
    fi
    
    echo -e "${GREEN}Deleted $count session(s).${NC}"
}

function delete_specific_session() {
    local base_dir="$1"
    local session_id="$2"
    local session_dir="$base_dir/$session_id"
    
    if [ ! -d "$session_dir" ]; then
        echo -e "${RED}Session not found: $session_id${NC}"
        return 1
    fi
    
    if [ "$FORCE" = false ]; then
        echo ""
        echo -e "${YELLOW}WARNING: About to delete:${NC}"
        echo "  $session_dir"
        echo ""
        read -p "Delete this session? [y/N] " -n 1 -r
        echo ""
        
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "Aborted."
            return 0
        fi
    fi
    
    echo "Deleting session: $session_id"
    rm -rf "$session_dir"
    echo -e "${GREEN}Deleted session: $session_id${NC}"
}

function list_sessions() {
    local base_dir="$1"
    
    if [ ! -d "$base_dir" ]; then
        echo -e "${RED}Directory not found: $base_dir${NC}"
        return 1
    fi
    
    local count=$(find "$base_dir" -maxdepth 1 -type d -name "sice_*" | wc -l)
    
    if [ $count -eq 0 ]; then
        echo "No active sessions found."
        return 0
    fi
    
    echo "Active sessions:"
    find "$base_dir" -maxdepth 1 -type d -name "sice_*" -printf "  %T+ %p\n" | sort -r | head -20
    
    if [ $count -gt 20 ]; then
        echo "  ... and $((count - 20)) more"
    fi
    
    echo ""
    echo "Total: $count session(s)"
}

# =============================================================================
# HAUPTPROGRAMM
# =============================================================================

# Parse Arguments
FORCE=false
AGE_DAYS=1  # Standard: 1 Tag (für -o option)
DELETE_ALL=false
SPECIFIC_ID=""
DELETE_OLD=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        -a|--all)
            DELETE_ALL=true
            shift
            ;;
        -o|--old)
            DELETE_OLD=true
            AGE_DAYS=$(( ${2:-24} / 24 ))  # Konvertiere Stunden zu Tage
            shift 2
            ;;
        -i|--id)
            SPECIFIC_ID="$2"
            shift 2
            ;;
        -f|--force)
            FORCE=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            if [ -z "${SICE_SESSIONS_BASE+x}" ]; then
                SICE_SESSIONS_BASE="$1"
            fi
            shift
            ;;
    esac
done

# Überprüfe Basisverzeichnis
echo ""
echo "Session Base Directory: $SICE_SESSIONS_BASE"

# Aktionen ausführen
if [ -n "$SPECIFIC_ID" ]; then
    delete_specific_session "$SICE_SESSIONS_BASE" "$SPECIFIC_ID"
elif [ "$DELETE_ALL" = true ]; then
    delete_sessions "$SICE_SESSIONS_BASE" "all"
elif [ "$DELETE_OLD" = true ]; then
    delete_sessions "$SICE_SESSIONS_BASE" "$AGE_DAYS"
else
    # Standard: Lösche Sessions älter als 24 Stunden
    AGE_DAYS=$((24 / 24))  # 24 Stunden = 1 Tag
    delete_sessions "$SICE_SESSIONS_BASE" "$AGE_DAYS"
fi

# Liste verbleibende Sessions
list_sessions "$SICE_SESSIONS_BASE"

exit 0
