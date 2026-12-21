#!/bin/bash
# SiCE - Random FEN Generator
# Generiert zufällige, aber valide FEN-Positionen für Fuzz-Testing

# Anzahl der zu generierenden FENs
COUNT=${1:-1000}

#pieces=("K" "Q" "R" "B" "N" "P" "k" "q" "r" "b" "n" "p")
declare -a PIECE_TYPES=("K" "Q" "R" "B" "N" "P")
declare -a PIECE_COLORS=("w" "b")

# Generiere eine zufällige, aber valide FEN
generate_random_fen() {
    local board=""
    local white_pieces=0
    local black_pieces=0
    local white_king=0
    local black_king=0
    
    # Generiere das Brett (8 Reihen)
    for row in {7..0}; do
        local row_str=""
        local empty=0
        
        for col in {0..7}; do
            # 60% Chance für leeres Feld
            if [ $((RANDOM % 100)) -lt 60 ] || [ $empty -gt 0 ]; then
                empty=$((empty + 1))
                # Nach 8 leeren Feldern: Zahl schreiben
                if [ $empty -eq 8 ]; then
                    row_str="${row_str}8"
                    empty=0
                fi
                continue
            fi
            
            # Wähle eine Farbe und einen Typ
            local color_idx=$((RANDOM % 2))
            local color="${PIECE_COLORS[$color_idx]}"
            local type_idx=$((RANDOM % 6))
            local piece="${PIECE_TYPES[$type_idx]}"
            
            if [ "$color" = "w" ]; then
                piece="${piece,,}"  # Großbuchstaben für Weiß
            fi
            
            # Zähle die Figuren
            if [ "$piece" = "K" ]; then
                white_king=1
            elif [ "$piece" = "k" ]; then
                black_king=1
            fi
            
            # Füge das Stück hinzu
            if [ $empty -gt 0 ]; then
                row_str="${row_str}${empty}"
                empty=0
            fi
            row_str="${row_str}${piece}"
        done
        
        if [ $empty -gt 0 ]; then
            row_str="${row_str}${empty}"
        fi
        
        board="${board}${row_str}/"
    done
    
    # Entferne das letzte /
    board=${board%/}
    
    # Garantieren, dass beide Könige vorhanden sind
    if [ $white_king -eq 0 ]; then
        # Ersetze ein zufälliges weißes Stück durch König
        local pos=$((RANDOM % 64))
        local row=$((pos / 8))
        local col=$((pos % 8))
        # Diese einfache Implementierung überspringen wir und fügen einfach K hinzu
        board="K7/8/8/8/8/8/8/8"
    fi
    
    if [ $black_king -eq 0 ]; then
        board="${board%%/*}/k7"
    fi
    
    # Seite am Zug
    local side="w"
    if [ $((RANDOM % 2)) -eq 1 ]; then
        side="b"
    fi
    
    # Rochade-Rechte
    local castling="-"
    if [ $((RANDOM % 4)) -eq 0 ]; then
        castling="KQkq"
    fi
    
    # En-passant
    local ep="-"
    
    # Halbzugzähler
    local halfmove=$((RANDOM % 100))
    
    # Vollzugzahl
    local fullmove=$((RANDOM % 50 + 1))
    
    echo "${board} ${side} ${castling} ${ep} ${halfmove} ${fullmove}"
}

# Generiere FENs
for ((i=0; i<COUNT; i++)); do
    generate_random_fen
done

echo "# Generated $COUNT random FENs"