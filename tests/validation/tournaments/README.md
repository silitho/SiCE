# Turniere: SiCE gegen andere Engines

Matches gegen Stockfish und Arasan mit fastchess oder Banksia. Es gibt genau ein Startskript: `tools/run_match.py` (Python 3, keine Zusatzpakete).

## Schnellstart

```bash
cmake --build build                                  # im Projektordner
cd tests/validation/tournaments
python3 tools/run_match.py sice_vs_stockfish --manager fastchess --games 100
python3 tools/run_match.py sice_vs_arasan --manager fastchess --games 100 --concurrency 4
python3 tools/run_match.py sice_vs_all --manager fastchess --games 100          # alle drei Engines
python3 tools/run_match.py sice_vs_all --manager banksia --games 10
```

Abnahmetests nach SPEC (Langläufer, je Gegner 1000 Partien):

```bash
./test_nfr05_elo_2000.sh          # optional: [Partien je Gegner] [Concurrency]
./test_nfr09_elo_3000.sh
```

## Was das Skript tut

1. Es kopiert `build/sice` nach `engines/sice/sice`. Passt die Version nicht zu `CMakeLists.txt`, bricht es ab.
2. Es liest `config/<manager>/<match>.json` und schreibt daraus die Config des Laufs mit absoluten Pfaden.
3. Es spielt und legt alles in einem eigenen Ordner ab: `results/<manager>/<match>_<Zeit>/`. Nichts wird überschrieben oder gelöscht.
4. Es wertet die PGN aus und schreibt `summary.txt` mit Ergebnis und Elo-Differenz samt 95-%-Bereich.

Exit-Code: 0 = in Ordnung, 1 = Elo-Ziel verfehlt, 2 = Lauf nicht verwertbar (falsche Version, fehlende Partien, Absturz, Partien ohne Eröffnungsstellung, zu wenige Partien für ein Urteil).

Alle Optionen: `python3 tools/run_match.py --help`. Einstellungen und Stolperfallen: [TOURNAMENT_SETTINGS.md](TOURNAMENT_SETTINGS.md). Belegte Ergebnisse: [OPTIMIZATION_REPORT.md](OPTIMIZATION_REPORT.md).

## Ordner

| Pfad | Inhalt | In Git |
| :-- | :-- | :-- |
| `tools/run_match.py` | Startskript | ja |
| `tools/make_openings.py` | erzeugt das Eröffnungsset mit SiCE | ja |
| `tools/fastchess/`, `tools/banksia/` | Programme (fastchess alpha 1.8.3, Banksia 4.0.2) | nein |
| `config/` | Vorlagen der Matches | ja |
| `engines.json` | Engine-Liste für Banksia | ja |
| `openings/openings_500.epd` | 500 ausgeglichene Stellungen nach je 4 Zügen | ja |
| `engines/<name>/<name>` | SiCE, Stockfish 19, Arasan 24.2.2 | nein |
| `results/`, `logs/` | Partien, Auswertungen, Logs | nein |
