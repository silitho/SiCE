# Turnier-Einstellungen

## Standard

| Einstellung | Wert | Grund |
| :-- | :-- | :-- |
| Bedenkzeit | 10 s je Partie + 0,1 s je Zug | SPEC NFR-05, NFR-09, NFR-10 |
| Partien für ein Urteil | 1000 je Gegner | SPEC NFR-05, NFR-09 |
| Eröffnungen | `openings/openings_500.epd`, jede mit beiden Farben | 500 Stellungen reichen für 1000 Partien |
| Hash, Threads | 64 MB, 1 | für alle Engines gleich |
| Arasan | `Use NNUE` = false, `OwnBook` = false | SPEC: klassische Bewertung; kein eigenes Buch |
| Tablebases | aus | mit `--syzygy <Ordner>` oder `SYZYGY_PATH` entscheidet der Turniermanager nach Tablebase |
| Stärkebegrenzung | aus | `--opponent-elo` begrenzt nur die Gegner, nicht SiCE |

## Stolperfallen

- **Zeit in Sekunden:** `tc=10+0.1` heißt 10 Sekunden je Partie plus 0,1 Sekunden je Zug, nicht Millisekunden. `tc=2000+100` wären 33 Minuten je Seite.
- **fastchess lädt JSON**, aber nur im eigenen Format (so wie es seine `config.json` selbst schreibt). Aufruf: `fastchess -config file=<Datei> stats=false`. `stats=false` startet ein neues Turnier.
- **fastchess auf der Kommandozeile:** Jede Option einer Engine ist ein eigenes Argument. Ein einziger Text wie `-engine "cmd=… name=…"` wird als Programmname gelesen und scheitert.
- **`-rounds N` spielt 2·N Partien**, weil jede Eröffnung mit beiden Farben gespielt wird. `--games` im Startskript zählt dagegen Partien.
- **Banksia braucht `"variant": "chess"`** in `base`. Fehlt es, ignoriert Banksia die Eröffnungen ohne Warnung und beginnt immer in der Grundstellung.
- **Elo aus wenigen Partien:** Bei 100 Partien liegt der Fehlerbereich je nach Ergebnis bei etwa ±55 bis ±85 Elo.
- **Rechner nicht nebenbei belasten:** `--concurrency` höchstens so groß wie die Zahl der schnellen Kerne.

## Eröffnungsset neu erzeugen

```bash
python3 tools/make_openings.py --engine ../../../build/sice --count 500 --out openings/openings_500.epd
```

SiCE wählt je Zug zufällig unter seinen besten Zügen. Übernommen werden nur Stellungen mit höchstens 0,5 Bauern Vorteil, keine doppelt. Das Set enthält keine fremden Daten. Dauer etwa 2 Minuten.
