#!/bin/bash
# SiCE - Random UCI Command Generator
# Generiert zufällige UCI-Befehle für Fuzz-Testing
# SPEC: ERR-07 (Robustheit)

# Anzahl der zu generierenden Befehle
COUNT=${1:-10000}

# Arrays mit validen UCI-Befehlen und Parametern
declare -a COMMANDS=(
    "uci"
    "isready"
    "ucinewgame"
    "quit"
    "stop"
    "ponderhit"
)

declare -a SETOPTION_NAMES=(
    "Hash"
    "Threads"
    "MultiPV"
    "Ponder"
    "Move Overhead"
    "UCI_Chess960"
    "UCI_LimitStrength"
    "UCI_Elo"
    "OwnBook"
    "MainBookFile"
    "GuideBookFile"
    "BookFilter"
    "BookBestMove"
    "SyzygyPath"
    "SyzygyProbeDepth"
    "SyzygyProbeLimit"
    "Syzygy50MoveRule"
    "PersonalityFile"
    "NpsLimit"
    "EvalBlur"
    "SearchSkill"
    "Selectivity"
    "SlowMover"
    "Contempt"
    "RandomSeed"
    "Debug Log File"
)

declare -a SETOPTION_VALUES=(
    "64"
    "1"
    "1"
    "false"
    "50"
    "false"
    "false"
    "2800"
    "false"
    ""
    ""
    "20"
    "false"
    ""
    "1"
    "7"
    "true"
    ""
    "0"
    "0"
    "10"
    "175"
    "100"
    "0"
    "0"
    ""
)

declare -a GO_PARAMS=(
    "depth 5"
    "depth 10"
    "nodes 1000"
    "nodes 10000"
    "movetime 100"
    "movetime 500"
    "infinite"
)

declare -a POSITION_FENS=(
    "startpos"
    "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
    "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 10"
    "8/8/8/8/8/8/8/8 w - - 0 1"
    "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq e3 0 1"
)

declare -a POSITION_MOVES=(
    ""
    "e2e4"
    "e2e4 e7e5"
    "e2e4 e7e5 g1f3 b8c6"
    "e2e4 e7e5 g1f3 b8c6 f1c4"
)

declare -a INVALID_COMMANDS=(
    "foo"
    "bar"
    "invalid"
    "test123"
    "random command"
    ""
    "   "
    "uci uci"
    "setoption"
    "setoption name"
    "setoption name Hash"
    "setoption value 64"
    "position"
    "position fen"
    "go"
)

# Generiere zufällige Befehle
generate_random_command() {
    local cmd_type=$((RANDOM % 5))
    
    case $cmd_type in
        0)  # Valide UCI-Befehle
            echo "${COMMANDS[$((RANDOM % ${#COMMANDS[@]}))]}"
            ;;
        1)  # setoption Befehle
            local idx=$((RANDOM % ${#SETOPTION_NAMES[@]}))
            local name="${SETOPTION_NAMES[$idx]}"
            local value="${SETOPTION_VALUES[$idx]}"
            echo "setoption name $name value $value"
            ;;
        2)  # go Befehle
            local pos_idx=$((RANDOM % ${#POSITION_FENS[@]}))
            local move_idx=$((RANDOM % ${#POSITION_MOVES[@]}))
            local go_idx=$((RANDOM % ${#GO_PARAMS[@]}))
            local position="${POSITION_FENS[$pos_idx]}"
            local moves="${POSITION_MOVES[$move_idx]}"
            local go_param="${GO_PARAMS[$go_idx]}"
            
            if [ -n "$moves" ]; then
                echo "position fen $position moves $moves"
            else
                echo "position fen $position"
            fi
            echo "go $go_param"
            ;;
        3)  # Ungültige Befehle
            echo "${INVALID_COMMANDS[$((RANDOM % ${#INVALID_COMMANDS[@]}))]}"
            ;;
        4)  # Zufällige Zeichenketten
            local len=$((RANDOM % 20 + 1))
            local str="" i  # local: the main loop uses i, too
            for ((i=0; i<len; i++)); do
                local char=$((RANDOM % 26))
                str="${str}${CHARS[$char]}"
            done
            echo "$str"
            ;;
    esac
}

# Buchstaben für zufällige Strings
CHARS=({a..z} {A..Z} {0..9} " " "-" "_")

# Generiere die Befehle
for ((i=0; i<COUNT; i++)); do
    # Zwei aufeinanderfolgende Befehle generieren
    generate_random_command
    generate_random_command
    
    # Gelegentlich ein 'isready' oder 'ucinewgame' einfügen
    if [ $((i % 100)) -eq 0 ]; then
        echo "isready"
    fi
    
    # Gelegentlich 'uci' einfügen
    if [ $((i % 500)) -eq 0 ]; then
        echo "uci"
    fi
done

echo "# Generated $COUNT random UCI command pairs"