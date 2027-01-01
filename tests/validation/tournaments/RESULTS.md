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

Die Läufe mit 1000 Partien stehen in den nächsten Abschnitten.

## NFR-09: 1000 Partien gegen Stockfish 19 mit `UCI_Elo` 3000, 23.12.2026 (ME-312)

SiCE 0.3.64, Mac mini (Apple M4), fastchess, 10 s + 0,1 s, 1 Thread, 64 MB Hash, 3 Partien gleichzeitig, `tests/performance/test_nfr09_elo_3000.sh`:

| Ergebnis | Punkte | Elo-Differenz (95 %) | Stärke auf Stockfishs Skala |
| :-- | --: | --: | --: |
| +350 =310 −340 | 50,5 % | +3 (−14 bis +21) | 3003 (2986 bis 3021) |

Der Test verlangt, dass auch die untere Grenze mindestens 3000 erreicht. Das Ziel ist damit weder belegt noch widerlegt. Keine Partie endete durch Zeitverlust oder Abbruch. Ab etwa der 31. Partie lief auf demselben Rechner der Lichess-Bot mit einem Thread; die mittlere Suchtiefe von SiCE blieb gleich (16,9 bis 17,0). Die Skala ist die von `UCI_Elo`, nicht die der CCRL.

## CCRL-Skala: 1200 Partien gegen sechs Engines, 01.01.2027 (ME-347)

SiCE 0.3.81, Mac mini (M4), 60 s + 0,6 s, je 200 Partien. Wertungen aus der Liste CCRL 40/15 (1 CPU). Alle Partien endeten regulär.

| Gegner | Wertung | Ergebnis | Punkte | SiCE daraus |
| :-- | --: | :-- | --: | --: |
| Tucano 9.00 | 2967 | +147 =49 −4 | 85,8 % | 3279 |
| Rodent IV 022 | 3018 | +161 =36 −3 | 89,5 % | 3390 |
| Texel 1.07 | 3112 | +123 =71 −6 | 79,2 % | 3345 |
| Demolito 2021-10-04 | 3152 | +170 =26 −4 | 91,5 % | 3565 |
| Igel 2.6.0 | 3156 | +102 =81 −17 | 71,2 % | 3314 |
| Laser 1.7 | 3254 | +52 =97 −51 | 50,2 % | 3256 |

Zusammen 3343 ± 17, ohne Demolito 3309 ± 18. Die einzelnen Gegner streuen stärker als dieser Fehlerbereich (3256 bis 3565), deshalb gilt die Messung nur als grobe Einordnung: etwa 3250 bis 3350. Warum Demolito so schwach abschnitt, ist ungeklärt. Auf dem Mac mini liefen nebenher andere Programme, und Bedenkzeit und Rechner sind andere als bei der CCRL.

## STR-07: Elo-Stufen mit der neuen Königssicherheit, 31.12.2026 (ME-739, ME-896, ME-904)

Mac mini (M4), 10 s + 0,1 s, je 200 Partien gegen Stockfish 19 mit gleicher `UCI_Elo` (Stufe 1200 gegen 1320). Die Stufen bis 2000 sind mit dem Stand von 0.3.79 gemessen, ab 2200 mit 0.3.81 und den Werten aus 0.3.82 (2800 unverändert). Fehlerbereich je 95 %, keine Abbrüche oder Zeitverluste.

| Stufe | Ergebnis | Performance | mit den alten Werten |
| --: | :-- | --: | --: |
| 1200 | +72 =12 −116 | 1242 ± 49 | |
| 1400 | +114 =12 −74 | 1470 ± 49 | |
| 1600 | +96 =4 −100 | 1593 ± 48 | |
| 1800 | +99 =9 −92 | 1812 ± 48 | |
| 2000 | +101 =12 −87 | 2024 ± 48 | |
| 2200 | +85 =14 −101 | 2172 ± 48 | 2289 ± 50 |
| 2400 | +80 =22 −98 | 2369 ± 48 | 2469 ± 49 |
| 2600 | +90 =30 −80 | 2617 ± 48 | 2702 ± 50 |
| 2800 | +65 =61 −74 | 2784 ± 48 | |

## STR-07: neue Elo-Stufen aus 0.3.70, 24.12.2026 (ME-330)

SiCE 0.3.68 mit der Tabelle aus 0.3.70 (`bench` gleich), Mac mini (Apple M4), 10 s + 0,1 s, 16 MB Hash, je 200 Partien gegen Stockfish 19 auf gleicher Stufe (bei 1200 gegen 1320, die niedrigste), keine Zeitverluste:

| Stufe | Ergebnis | Punkte | Gemessen (95 %) | Abweichung |
| --: | :-- | --: | --: | --: |
| 1200 | +57 =10 −133 | 31,0 % | 1181 ± 51 | −19 |
| 1400 | +101 =7 −92 | 52,3 % | 1416 ± 47 | +16 |
| 1600 | +80 =5 −115 | 41,3 % | 1539 ± 48 | −61 |
| 1800 | +84 =18 −98 | 46,5 % | 1776 ± 46 | −24 |
| 2000 | +102 =8 −90 | 53,0 % | 2021 ± 47 | +21 |
| 2200 | +89 =18 −93 | 49,0 % | 2193 ± 46 | −7 |
| 2400 | +105 =22 −73 | 58,0 % | 2456 ± 46 | +56 |
| 2600 | +103 =24 −73 | 57,5 % | 2653 ± 46 | +53 |

Alle acht Stufen liegen weit innerhalb von ± 200, auch mit dem Fehlerbereich. Die Messung stammt aus der Abstimmung der Tabelle und lief mit einem eigenen Skript, nicht mit `test_str07_elo_calibration.sh`; die Werte sind aus den Ergebnissen nachgerechnet. Neben 1400, 1800, 2200, 2400 und 2600 lief ein weiteres Match mit zwei Partien. Stufen unter 1200 und über 2600 sind nicht gemessen.

## STR-07: Elo-Stufen mit 0.3.65, 23.12.2026 (ME-312)

Mac mini (Apple M4), fastchess, 10 s + 0,1 s, 3 Partien gleichzeitig, je 200 Partien gegen Stockfish 19 auf etwa gleicher Stufe, keine Zeitverluste:

| Stufe | Ergebnis | Punkte | Gemessen (95 %) | Abweichung |
| --: | :-- | --: | --: | --: |
| 1200 | +124 =12 −64 | 65,0 % | 1428 ± 49 | +228 |
| 1600 | +55 =3 −142 | 28,2 % | 1438 ± 53 | −162 |
| 2000 | +34 =7 −159 | 18,8 % | 1745 ± 60 | −255 |

1200 und 2000 liegen außerhalb der erlaubten ± 200, der Fehlerbereich schließt die Grenze aber noch ein. Zwischen 1200 und 1600 ist kein Unterschied messbar. Gegenüber 0.3.50 (nächster Abschnitt) ist keine Verschlechterung belegt. Gemeldet als ME-330.

## NFR-10 mit 0.3.65, Nacht zum 24.12.2026 (ME-312)

Mac mini (Apple M4), fastchess, 10 s + 0,1 s, 3 Partien gleichzeitig, je 1000 Partien, keine Zeitverluste:

| Gegner (volle Stärke) | Ergebnis | Punkte | Elo-Differenz (95 %) | mit 0.3.50 |
| :-- | :-- | --: | --: | --: |
| Stockfish 19 | +0 =27 −973 | 1,4 % | −746 (−827 bis −690) | −721 |
| Arasan 24.2.2 ohne NNUE | +520 =361 −119 | 70,0 % | +148 (+130 bis +166) | +123 |

Gegen Arasan deutet der Wert auf eine Verbesserung hin, belegt sie aber nicht sicher: Der Unterschied von 25 Elo entspricht etwa dem Messfehler, und die Messung mit 0.3.50 lief auf einem anderen Rechner (M1, 4 Partien gleichzeitig).

## STR-07, NFR-05 und NFR-10: lange Matches in der Nacht zum 23.12.2026 (ME-251)

SiCE 0.3.50, Mac mit Apple M1, fastchess, 10 s + 0,1 s, 4 Partien gleichzeitig, gestartet mit `run_long_matches.sh`. SiCE verlor keine der 3600 Partien auf Zeit.

STR-07, `UCI_LimitStrength` mit je 200 Partien gegen Stockfish 19 auf etwa gleicher Stufe:

| Stufe | Ergebnis | Punkte | Gemessen (95 %) | Abweichung |
| --: | :-- | --: | --: | --: |
| 1200 | +113 =13 −74 | 59,8 % | 1389 ± 47 | +189 |
| 1600 | +64 =9 −127 | 34,2 % | 1487 ± 49 | −113 |
| 2000 | +50 =4 −146 | 26,0 % | 1818 ± 54 | −182 |

Alle drei Stufen liegen innerhalb von ± 200. Bei 1200 und 2000 reicht der Fehlerbereich über diese Grenze hinaus. Niedrige Stufen spielen eher zu stark, hohe eher zu schwach.

NFR-05 und NFR-10, je 1000 Partien:

| Gegner | Ergebnis | Punkte | Elo-Differenz (95 %) |
| :-- | :-- | --: | --: |
| Arasan 24.2.2 ohne NNUE, `UCI_Elo` 2000 (NFR-05) | +1000 =0 −0 | 100,0 % | nur eine Schranke, Meilenstein 2000 erreicht |
| Stockfish 19, volle Stärke (NFR-10) | +0 =31 −969 | 1,6 % | −721 (−796 bis −669) |
| Arasan 24.2.2 ohne NNUE, volle Stärke (NFR-10) | +486 =368 −146 | 67,0 % | +123 (+106 bis +141) |

Schwächen aus NFR-10, nach den Bewertungen in den PGN-Kommentaren:

- Züge in eine Stellung, die in der Partie erst einmal vorkam, bewertet SiCE mit 0,00, auch wenn es verloren steht (107-mal bei mindestens 8 Bauern Rückstand aus Sicht des Gegners, ME-291).
- Gegen Arasan fallen 87 von 146 Niederlagen erst im Endspiel. In 63 von 368 Remis sah SiCE vorher mindestens +1,50, davon 24 mit reinem Turmendspiel (ME-292).

Bei 100 % gibt es keinen Messwert für die Stärke. Zu NFR-09 (3000 Elo) siehe oben.

## TIM-09 und NFR-03: 1000 Partien ohne Zeitüberschreitung

SiCE 0.3.31, fastchess, 10 s + 0,1 s, `Move Overhead` 50, 3 Partien gleichzeitig, Gegner Stockfish 19 mit `UCI_Elo` 2900, 500 Eröffnungen, 22.12.2026:

| | Ergebnis |
| :-- | :-- |
| Partien | 1000, alle regulär beendet |
| Durch Zeit verloren | SiCE 0, Stockfish 14 |
| Ergebnis | +527 =202 −271, 62,8 %, Elo-Differenz +91 (95 %: +72 bis +111) |

Der Lauf wurde nach 872 Partien unterbrochen. Die restlichen 128 liefen mit demselben Programm, denselben Einstellungen und den noch nicht gespielten Eröffnungen. Während der ersten etwa 55 Partien lief auf dem Rechner noch eine andere Partie. Das Ergebnis gilt für 0.3.31, spätere Versionen ändern `Minimum Thinking Time` (0.3.32).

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
