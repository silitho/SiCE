#!/bin/bash
# SiCE - Project Watch Script
# Überwacht das Projektverzeichnis auf Änderungen
# und informiert, wenn neue Dateien oder Änderungen vorliegen

PROJECT_DIR="${SICE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
LOG_FILE="/tmp/sice_watch.log"
INTERVAL=60  # Sekunden zwischen den Checks

# Speichere den aktuellen Zustand
echo "=== Starting SiCE Project Watcher ===" | tee -a "$LOG_FILE"
echo "Watching: $PROJECT_DIR" | tee -a "$LOG_FILE"
echo "Log: $LOG_FILE" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"

# Funktion zum Überprüfen von Änderungen
check_changes() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Checking for changes..." | tee -a "$LOG_FILE"
    
    # Überprüfe, ob die Engine exists und neu gebaut wurde
    if [ -f "$PROJECT_DIR/build/sice" ]; then
        BUILD_TIME=$(stat -f "%m" "$PROJECT_DIR/build/sice" 2>/dev/null || stat -c "%Y" "$PROJECT_DIR/build/sice" 2>/dev/null)
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ Engine binary exists (build time: $BUILD_TIME)" | tee -a "$LOG_FILE"
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ⚠️  Engine binary not found" | tee -a "$LOG_FILE"
    fi
    
    # Überprüfe src/ Verzeichnis
    SRC_FILES=$(find "$PROJECT_DIR/src" -name "*.cpp" -o -name "*.h" 2>/dev/null | wc -l)
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 📁 Source files in src/: $SRC_FILES" | tee -a "$LOG_FILE"
    
    # Überprüfe include/ Verzeichnis
    INCLUDE_FILES=$(find "$PROJECT_DIR/include" -name "*.h" -o -name "*.hpp" 2>/dev/null | wc -l)
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 📁 Header files in include/: $INCLUDE_FILES" | tee -a "$LOG_FILE"
    
    # Überprüfe external/ Verzeichnis
    EXTERNAL_DIRS=$(find "$PROJECT_DIR/external" -mindepth 1 -type d 2>/dev/null | wc -l)
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 📁 External directories: $EXTERNAL_DIRS" | tee -a "$LOG_FILE"
    
    # Überprüfe, ob chess-library vorhanden ist
    if [ -d "$PROJECT_DIR/include/chess-library" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ chess-library found" | tee -a "$LOG_FILE"
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ❌ chess-library not found" | tee -a "$LOG_FILE"
    fi
    
    # Überprüfe, ob Fathom vorhanden ist
    if [ -d "$PROJECT_DIR/external/fathom" ] && [ "$(ls -A "$PROJECT_DIR/external/fathom" 2>/dev/null | wc -l)" -gt 0 ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ Fathom files found" | tee -a "$LOG_FILE"
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ❌ Fathom files not found" | tee -a "$LOG_FILE"
    fi
    
    # Überprüfe CMakeLists.txt
    if [ -f "$PROJECT_DIR/CMakeLists.txt" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ CMakeLists.txt exists" | tee -a "$LOG_FILE"
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ❌ CMakeLists.txt missing" | tee -a "$LOG_FILE"
    fi
    
    # Überprüfe README in tests/
    if [ -f "$PROJECT_DIR/tests/README.md" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ tests/README.md exists" | tee -a "$LOG_FILE"
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ❌ tests/README.md missing" | tee -a "$LOG_FILE"
    fi
    
    echo "" | tee -a "$LOG_FILE"
}

# Funktion zum Überprüfen, ob Tests ausgeführt werden können
check_test_readiness() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Checking test readiness..." | tee -a "$LOG_FILE"
    
    # Mindestvoraussetzungen für Tests
    if [ -f "$PROJECT_DIR/build/sice" ] && [ -f "$PROJECT_DIR/CMakeLists.txt" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ Ready for basic tests (UCI, Perft)" | tee -a "$LOG_FILE"
        
        # Teste UCI
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] Testing UCI..." | tee -a "$LOG_FILE"
        output=$(echo "uci" | timeout 5 "$PROJECT_DIR/build/sice" 2>&1)
        if echo "$output" | grep -q "uciok"; then
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] ✅ UCI working - can start testing!" | tee -a "$LOG_FILE"
        else
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] ❌ UCI not working yet" | tee -a "$LOG_FILE"
        fi
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] ⚠️  Not ready for tests yet" | tee -a "$LOG_FILE"
    fi
    
    echo "" | tee -a "$LOG_FILE"
}

# Hauptschleife
while true; do
    check_changes
    check_test_readiness
    sleep $INTERVAL
done
