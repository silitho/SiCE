# Belegte Turnierergebnisse

Hier stehen nur Ergebnisse, zu denen es eine PGN oder ein Protokoll gibt.

## Maßgebliche Messungen (10 s + 0,1 s)

SiCE 0.3.28, fastchess, je 100 Partien mit 20 Eröffnungen, ohne Tablebases, 21.12.2026 (ME-187, ME-190):

| Gegner | Ergebnis | Score | Elo-Differenz |
| :-- | :-- | --: | --: |
| Stockfish 19, `UCI_Elo` 2700 | +79 =11 −10 | 84,5 % | +295 ± 84 |
| Stockfish 19, `UCI_Elo` 2900 | +51 =27 −22 | 64,5 % | +104 ± 64 |
| Stockfish 19, `UCI_Elo` 3100 | +19 =42 −39 | 40,0 % | −70 ± 54 |
| Arasan 24.2.2 ohne NNUE, `UCI_Elo` 2800 | +94 =6 −0 | 97,0 % | +604 ± 173 |

Daraus etwa 3000 bis 3030 auf Stockfishs `UCI_Elo`-Skala. Arasans begrenzte Stärke passt nicht zu dieser Skala und zählt für die Einordnung nicht.

NFR-05 und NFR-09 verlangen 1000 Partien. Ein solcher Lauf steht noch aus.

## Funktionstests mit 10 ms je Zug

SiCE 0.3.29, Banksia, 21.12.2026, 10 Partien je Paar, alle aus der Grundstellung (die Eröffnungen wurden damals ignoriert). Für Elo-Aussagen nicht geeignet:

| Lauf | gegen Stockfish 19 | gegen Arasan 24.2.2 |
| :-- | --: | --: |
| `results/banksia/sice_vs_all` | 0 : 10 | 8,5 : 1,5 |
| `results/banksia/sice_vs_stockfish` | 0 : 10 | 9 : 1 |

`results/banksia/sice_vs_all/games.pgn` enthält auch ältere Läufe. 59 Einträge darin sind Startfehler ohne Zug und keine Abstürze einer Engine im Spiel.

## Zurückgezogen

- „9,5 von 10 gegen Arasan“ für 0.3.29: Das war eine Angabe zu 0.3.23 ohne PGN, bei der nur die Versionsnummer geändert wurde.
- „+552 Elo seit 0.3.16“ und „+170 Elo gegen Arasan“: nicht belegt. Beide Versionen verloren 0 : 10 gegen Stockfish, und Elo-Werte aus verschiedenen kleinen Turnieren sind nicht vergleichbar.
