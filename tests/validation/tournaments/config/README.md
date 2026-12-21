# Configs der Matches

Vorlagen für `tools/run_match.py`. Das Skript setzt Pfade, Bedenkzeit, Partienzahl und Concurrency für jeden Lauf neu und legt die fertige Config im Ergebnisordner ab.

| Datei | Engines |
| :-- | :-- |
| `fastchess/sice_vs_stockfish.json` | SiCE, Stockfish |
| `fastchess/sice_vs_arasan.json` | SiCE, Arasan |
| `fastchess/sice_vs_all.json` | SiCE, Stockfish, Arasan |
| `banksia/sice_vs_all.json` | SiCE, Stockfish, Arasan |

- Die fastchess-Dateien haben das eigene Format von fastchess und sind auch direkt ladbar, aus dem Ordner `tournaments/`: `./tools/fastchess/fastchess -config file=config/fastchess/sice_vs_arasan.json stats=false`. Vorher `mkdir -p results/fastchess logs/fastchess`.
- Zeiten stehen darin in Millisekunden: `time` 10000 und `increment` 100 sind 10 s + 0,1 s.
- `order` 0 heißt zufällig, `format` 0 heißt EPD.
- Keine absoluten Pfade und keine Versionsnummern eintragen. Die Version jeder Engine steht in `summary.txt` des Laufs.
