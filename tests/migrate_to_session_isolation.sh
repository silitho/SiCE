#!/bin/bash
# SiCE Test Migration Tool
# Wandelt existierende Testskripte um, um Session-Isolation zu nutzen

set -euo pipefail

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Zähler
MIGRATED=0
SKIPPED=0
ERRORS=0

# =============================================================================
# FUNKTIONEN
# =============================================================================

function usage() {
    cat << EOF
Usage: $(basename "$0") [OPTIONS] [TEST_DIR]

Migriert Testskripte zur Nutzung von Session-Isolation.

OPTIONS:
  -d, --dir DIR        Verzeichnis mit Testskripten (Standard: tests/)
  -n, --dry-run        Zeige Änderungen an, ohne sie durchzuführen
  -v, --verbose        Ausführliche Ausgabe
  -h, --help           Zeige diese Hilfe

BEISPIELE:
  # Alle Tests im tests/-Verzeichnis migrieren
  $(basename "$0")

  # Nur CLI-Tests migrieren
  $(basename "$0") -d tests/cli

  # Dry-run Modus (zeige Änderungen ohne Durchführung)
  $(basename "$0") -n
EOF
}

function log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

function log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

function log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

function check_file() {
    local file="$1"
    local has_source=false
    local has_hardcoded_tmp=false
    local has_date_log=false
    
    # Prüfe, ob bereits test_utils.sh gesourct wird
    if grep -q "source.*test_utils" "$file" || grep -q "\. test_utils" "$file"; then
        has_source=true
    fi
    
    # Prüfe auf hartcodierte /tmp/-Pfade
    if grep -q "/tmp/" "$file"; then
        has_hardcoded_tmp=true
    fi
    
    # Prüfe auf test_output mit Datum
    if grep -q "test_output_.*date" "$file"; then
        has_date_log=true
    fi
    
    if [ "$has_hardcoded_tmp" = true ] || [ "$has_date_log" = true ]; then
        echo "true"
    else
        echo "false"
    fi
}

function migrate_file() {
    local file="$1"
    local dry_run="$2"
    local verbose="$3"
    
    local backup_file="${file}.backup"
    local tmp_file="${file}.tmp"
    
    # Backup erstellen
    cp "$file" "$backup_file"
    
    # Änderungen durchführen
    local changes=0
    
    # 1. Füge source test_utils.sh am Anfang hinzu (nach shebang und Kommentaren)
    if ! grep -q "source.*test_utils" "$file" && ! grep -q "\. test_utils" "$file"; then
        # Finde die Zeile nach Shebang und Kommentaren
        local insert_line=1
        local line_count=$(wc -l < "$file")
        
        # Finde erste nicht-Kommentar, nicht-Shebang Zeile
        for ((i=1; i<=$line_count; i++)); do
            line=$(sed -n "${i}p" "$file")
            # Überspringe Shebang und Kommentare
            if [[ "$line" == \#!* ]] || [[ "$line" == "#!/"* ]]; then
                insert_line=$i
            else
                break
            fi
        done
        
        # Füge source hinzu
        sed -i.bak "${insert_line}a\
# Session Isolation\nsource \"\$(dirname \"\$0\")/test_utils.sh\"" "$file"
        ((changes++))
        
        if [ "$verbose" = true ]; then
            echo "  - Added source test_utils.sh at line $((insert_line + 1))"
        fi
    fi
    
    # 2. Ersetze /tmp/ durch Session-Pfade
    # Ersetze /tmp/test_* durch session_mktemp
    if grep -q "/tmp/test_" "$file"; then
        # Speziell für test_output_ mit Datum
        sed -i.bak 's|/tmp/test_output_$(date +\[^)]\+\).log|$(session_log_path "test_output_$(date +%Y%m%d_%H%M%S)")|g' "$file"
        sed -i.bak 's|/tmp/test_output_[0-9]\+.log|$(session_log_path "test_output")|g' "$file"
        
        # Generische /tmp/test_* Ersetzung
        sed -i.bak 's|/tmp/test_\?|$(session_mktemp "test")|g' "$file"
        
        # Speziell für Buch-Tests
        sed -i.bak 's|mktemp /tmp/test_|session_mktemp|g' "$file"
        
        ((changes++))
        if [ "$verbose" = true ]; then
            echo "  - Replaced /tmp/ paths with session functions"
        fi
    fi
    
    # 3. Ersetze /tmp/ durch Session-TMP
    sed -i.bak 's|/tmp/|$SICE_SESSION_TMP/|g' "$file"
    ((changes++))
    
    # 4. Ersetze harte Engine-Pfade durch $ENGINE
    if grep -q "\.\./build/sice" "$file"; then
        sed -i.bak 's|\.\./build/sice|$ENGINE|g' "$file"
        sed -i.bak 's|\.\./sice|$ENGINE|g' "$file"
        ((changes++))
        if [ "$verbose" = true ]; then
            echo "  - Replaced engine paths with \$ENGINE"
        fi
    fi
    
    # 5. Ersetze printf + pipe durch send_uci_command
    # Dies ist komplexer, wir machen nur einfache Ersetzungen
    if grep -q "printf.*\|.*\$ENGINE\|\$ENGINE" "$file"; then
        # Einfache UCI-Befehle
        sed -i.bak 's|printf "uci\\n\([^"]*\)\\n" \| \$ENGINE|send_uci_command "\1"|g' "$file"
        ((changes++))
        if [ "$verbose" = true ]; then
            echo "  - Replaced some printf+pipe with send_uci_command"
        fi
    fi
    
    # 6. Prüfe, ob Datei beschädigt wurde
    if [ ! -s "$file" ]; then
        log_error "Migration failed for $file - file is empty!"
        mv "$backup_file" "$file"
        ((ERRORS++))
        return 1
    fi
    
    # 7. Vergleich mit Original
    if [ "$dry_run" = true ]; then
        echo ""
        echo "=== DRY RUN: Changes for $file ==="
        diff -u "$backup_file" "$file" || true
        mv "$backup_file" "$file"
        return 0
    fi
    
    # 8. Backup entfernen (außer bei dry-run)
    rm -f "$backup_file" "$file.bak"
    
    if [ $changes -gt 0 ]; then
        ((MIGRATED++))
        return 0
    else
        ((SKIPPED++))
        return 1
    fi
}

function scan_and_migrate() {
    local test_dir="$1"
    local dry_run="$2"
    local verbose="$3"
    
    if [ ! -d "$test_dir" ]; then
        log_error "Directory not found: $test_dir"
        return 1
    fi
    
    # Finde alle Shell-Skripte
    local scripts=()
    while IFS= read -r -d '' script; do
        scripts+=("$script")
    done < <(find "$test_dir" -name "*.sh" -type f -print0)
    
    if [ ${#scripts[@]} -eq 0 ]; then
        log_warn "No shell scripts found in $test_dir"
        return 0
    fi
    
    log_info "Found ${#scripts[@]} shell scripts in $test_dir"
    log_info "Starting migration..."
    
    for script in "${scripts[@]}"; do
        if check_file "$script"; then
            echo ""
            log_info "Migrating: $script"
            if migrate_file "$script" "$dry_run" "$verbose"; then
                log_info "Migrated: $script"
            else
                log_warn "Skipped: $script (no changes needed)"
            fi
        else
            log_warn "Skipping: $script (no migration needed)"
            ((SKIPPED++))
        fi
    done
}

# =============================================================================
# HAUPTPROGRAMM
# =============================================================================

# Parse Arguments
TEST_DIR="./tests"
DRY_RUN=false
VERBOSE=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        -d|--dir)
            TEST_DIR="$2"
            shift 2
            ;;
        -n|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            TEST_DIR="$1"
            shift
            ;;
    esac
done

# Normalisiere Pfad
TEST_DIR="$(cd "$TEST_DIR" 2>/dev/null && pwd || echo "$TEST_DIR")"

# Überschrift
log_info "SiCE Test Migration Tool"
echo ""

# Optionen anzeigen
log_info "Options:"
log_info "  Test Directory: $TEST_DIR"
log_info "  Dry Run: $DRY_RUN"
log_info "  Verbose: $VERBOSE"
echo ""

# Migration durchführen
if [ "$DRY_RUN" = true ]; then
    log_info "DRY RUN MODE - No changes will be made"
fi

scan_and_migrate "$TEST_DIR" "$DRY_RUN" "$VERBOSE"

# Zusammenfassung
echo ""
echo "================================================================"
log_info "MIGRATION SUMMARY"
echo "================================================================"
log_info "Migrated: $MIGRATED files"
log_info "Skipped:  $SKIPPED files"
if [ $ERRORS -gt 0 ]; then
    log_error "Errors:    $ERRORS files"
fi
echo ""

# Hinweise
if [ "$DRY_RUN" = true ]; then
    log_info "To apply changes, run without -n/--dry-run"
else
    log_info "Migration complete!"
    log_info ""
    log_info "Next steps:"
    log_info "1. Review migrated files"
    log_info "2. Test with: bash tests/run_tests.sh"
    log_info "3. Use: source tests/setup_session.sh"
fi

exit $ERRORS
