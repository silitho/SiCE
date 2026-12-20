# SiCE - Test Framework

## Übersicht

Dieses Verzeichnis enthält automatisierte Tests für die SiCE-Schach-Engine. Alle Tests basieren auf der **SPEC.md** (Version 1.0) und testen das Verhalten gemäß den dort definierten Anforderungen (AKs).

## Verzeichnisstruktur

```
tests/
├── README.md                    # Diese Datei
├── data/                        # Testdaten
│   ├── test_positions.epd       # Teststellungen (Anhang B)
│   ├── perft_positions.epd      # Perft-Referenzwerte (Anhang A)
│   └── polyglot_keys.txt        # Polyglot-Schlüssel (Anhang D)
├── uci/                         # UCI-Protokoll-Tests
│   └── test_uci_basic.sh        # Grundlegende UCI-Tests
├── perft/                       # Perft-Tests
│   └── test_perft.sh            # Perft-Funktionalität
├── search/                      # Such-Tests
├── eval/                        # Bewertungs-Tests
├── book/                        # Eröffnungsbuch-Tests
├── syzygy/                      # Syzygy-Tablebase-Tests
├── profile/                     # Rodent-Profil-Tests
├── cli/                         # Kommandozeilenmodus-Tests
└── bench/                       # Benchmark-Tests
```

## Testumgebung (Standard nach SPEC §0)

- **Threads**: 1
- **Hash**: 16 MB
- **RandomSeed**: 1
- **Kein Buch**: OwnBook = false
- **Kein SyzygyPath**: Syzygy aus
- **Kein Profil**: PersonalityFile leer
- **ucinewgame** vor jedem Test
- **isready** → readyok

## Testkategorien und SPEC-IDs

### 1. Build-Tests (§2, BLD-01 bis BLD-05)
- Multiplattform-Build (macOS, Linux, Windows)
- SICE_ARCH-Optionen
- Separates tuner-Target

### 2. UCI-Protokoll-Tests (§4, UCI-01 bis UCI-16)
- `uci` → korrekte Antwort
- `isready` → readyok
- `position` → Stellung setzen
- `go` mit allen Parametern
- `bestmove` ist legal
- `stop` → sofortige Beendigung

### 3. Zeitmanagement-Tests (§6, TIM-01 bis TIM-09)
- `depth`, `nodes`, `mate`, `movetime`, `infinite`
- Weiche/harte Zeitlimits
- `movestogo` Skalierung
- Einziger legaler Zug → sofort spielen

### 4. Such-Tests (§7, SRC-01 bis SRC-09)
- PVS + Iterative Deepening + Quiescence
- Aspiration Windows
- Mattwerte korrekt skaliert
- Determinismus (Threads=1, fester Seed)
- Lazy SMP
- Syzygy DTZ nur an Wurzel
- MultiPV

### 5. Bewertungs-Tests (§9, EVL-01 bis EVL-07)
- Tapered Eval (Mg/Eg)
- Alle Terme vorhanden
- Rodent-Standardwerte
- Symmetrie
- Syzygy WDL ersetzt Eval

### 6. Profil-Tests (§10, PRF-01 bis PRF-10)
- Rodent-Format laden
- Reset vor Laden
- Mg/Eg-Form und Kurzform
- Suchpfad
- Fehlerbehandlung

### 7. Buch-Tests (§12, BOK-01 bis BOK-08)
- Polyglot-Format
- GuideBook → MainBook → Suche
- Zufällige Auswahl nach Gewicht
- BuchFilter
- Gleicher Seed → gleicher Buchzug

### 8. Syzygy-Tests (§13, TB-01 bis TB-04)
- WDL in Suche
- DTZ nur an Wurzel
- tbhits-Zählung
- Ohne SyzygyPath → keine Zugriffe

### 9. CLI-Tests (§15, CLI-01 bis CLI-13)
- `new`, Zug, `undo`, `fen`, `go`, `level`
- Brettdarstellung
- Partieende

### 10. Werkzeug-Tests (§16, TOOL-01 bis TOOL-04, TUN-01 bis TUN-04)
- `bench` → deterministische Knotenzahl
- `perft`/`divide` → exakte Werte
- `eval` → Aufschlüsselung
- `tuner` → Texel-Tuning

### 11. Fehlerbehandlungs-Tests (§17, ERR-01 bis ERR-07)
- Ungültige FEN
- Illegaler Zug
- Unbekannte Optionen
- Fehlende Dateien

### 12. Nichtfunktionale Tests (§18, NFR-01 bis NFR-06)
- Perft exakt
- NPS ≥ 1 Mio.
- Taktik-Suite ≥ 80%
- Elo-Meilensteine

## Testausführung

### Einzelner Test
```bash
cd tests/perft
./test_perft.sh
```

### Alle Tests
```bash
# Noch nicht implementiert - wird später hinzugefügt
```

## Abhängigkeiten

- SiCE Engine (gebaut mit CMake)
- bash (für Testskripte)
- grep, sed, awk (für Auswertung)
- timeout (für Zeitlimits)

## Testdaten-Quellen

- **Anhang A**: Perft-Referenzwerte (geprüft mit chess-library e6ef6b7)
- **Anhang B**: Teststellungen für Verhalten
- **Anhang C**: Taktik-Suite (WAC.epd - noch nicht vorhanden, ME-19)
- **Anhang D**: Polyglot-Schlüssel (geprüft mit chess-library e6ef6b7)

## Test-IDs und SPEC-Verknüpfung

Jeder Test verweist auf die entsprechende SPEC-ID. Beispiel:
- `test_perft.sh` testet TOOL-02 und NFR-01
- `test_uci_basic.sh` testet UCI-01, UCI-02, MOD-02

## Offene Aufgaben

- [ ] Testdaten für Anhang C (WAC.epd) besorgen (ME-19)
- [ ] Weitere Testskripte erstellen
- [ ] Test-Framework automatisieren
- [ ] CI-Integration

## Siehe auch

- [../docs/SPEC.md](../docs/SPEC.md) - Spezifikation
- [../docs/CHANGELOG.md](../docs/CHANGELOG.md) - Änderungen
