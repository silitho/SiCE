# SiCE – Hilfe

SiCE ist eine UCI-Schachengine. Trage das Programm `sice` in deiner Schach-Oberfläche (Arena,
Cute Chess, BanksiaGUI, …) als UCI-Engine ein. Diese Datei beschreibt den Start von SiCE, die
UCI-Optionen, die zusätzlichen Befehle und die Werkzeuge für die Kommandozeile. Diese Hilfe gibt
es auch [auf Englisch](help.md).

Zum Ausprobieren ohne Installation kannst du [im Browser spielen](https://silitho.github.io/SiCE/de/play.html). Die Seite erklärt auch Stellungen, prüft deine Züge und gibt Tipps in Stufen.
Du kannst dort eine Partie aufgeben, und sie führt in deinem Browser deine Bilanz je Gegner: Siege, Remis und Niederlagen.
Ihr Knopf „Analyse“ zeigt die Bewertung und die drei besten Varianten, blättert durch die Partie und nimmt eine Stellung als FEN an.
Dort nutzt SiCE einen Thread und keine Bitbases, und die Elo-Stufen sind nur ein Anhaltspunkt.

## SiCE starten

**Erster Start nach dem Download.** Die Download-Pakete sind nicht signiert, deshalb kann dein Rechner einmal warnen:

- **macOS** sperrt das heruntergeladene Programm („sice“ nicht geöffnet, oder der Start bleibt einfach
  hängen). Starte `sice` einmal, schließe die Meldung mit **Fertig**, öffne dann
  **Systemeinstellungen → Datenschutz & Sicherheit** und klicke weiter unten auf **Dennoch öffnen**.
  Oder hebe die Sperre im Terminal auf: `cd ` tippen (mit Leerzeichen), den entpackten Ordner in das
  Fenster ziehen, Eingabetaste drücken und einmal `xattr -d com.apple.quarantine sice` ausführen.
- **Windows** zeigt beim Doppelklick auf `sice.exe` möglicherweise „Der Computer wurde durch Windows
  geschützt“. Wähle **Weitere Informationen** und dann **Trotzdem ausführen**.

Ein Fenster von `sice`, in dem nichts steht, ist normal: SiCE wartet auf eine Schach-Oberfläche oder auf
einen Befehl wie `new`.

```
sice [options] [command [arguments]]
```

Ohne Befehl wartet SiCE still auf die erste Eingabezeile: `uci` startet das UCI-Protokoll (für
Oberflächen), `xboard` das XBoard-Protokoll (siehe [XBoard-Protokoll](#xboard-protokoll)); jeder
andere Befehl startet den Konsolenmodus.

| Option | Wirkung |
| :-- | :-- |
| `-h`, `--help` | Gibt die Aufrufhilfe aus und beendet sich (Code 0). |
| `-v`, `--version` | Gibt `SiCE <version>` aus und beendet sich (Code 0). |
| `--hash <MB>` | Setzt `Hash`. |
| `--threads <n>` | Setzt `Threads`. |
| `--profile <file>` | Lädt ein Persönlichkeitsprofil, wie `PersonalityFile`. |
| `--book <file>` | Setzt `MainBookFile` und `OwnBook` = true. |
| `--syzygy <path>` | Setzt `SyzygyPath`. |
| `--option "<name>=<value>"` | Setzt eine beliebige UCI-Option (Groß- und Kleinschreibung im Namen egal, Leerzeichen erlaubt, z. B. `--option "Move Overhead=100"`). Mehrfach möglich. Für einen Knopf: `--option "Clear Hash"`. |
| `--config <file>` | Liest diese Startdatei statt `sice.ini` / `~/.sice.ini` (siehe [Startdatei](#startdatei-siceini)). Ist sie nicht lesbar, endet SiCE mit Code 2. |
| `--no-ini` | Liest die Startdatei nicht (siehe [Startdatei](#startdatei-siceini)). |

| Befehl | Wirkung |
| :-- | :-- |
| `sice bench [depth]` | Benchmark: durchsucht 34 feste Stellungen bis zur angegebenen Tiefe (Standard 13), gibt `Nodes:`, `NPS:`, `Time:` aus und beendet sich. |
| `sice speedtest [seconds]` | Knoten pro Sekunde mit 1 Thread und mit allen Threads, siehe [Geschwindigkeitstest](#geschwindigkeitstest). Exit-Code 2 bei falschen Argumenten. |
| `sice perft <depth> [FEN]` | Zählt die Blattknoten des Baums der legalen Züge (Prüfung des Zuggenerators). Endet mit `Nodes: <n>`. |
| `sice divide <depth> [FEN]` | Wie `perft`, dazu eine Zeile `<move>: <n>` je Wurzelzug. |
| `sice eval [FEN]` | Statische Bewertung nach Termen (siehe [Der Befehl `eval`](#der-befehl-eval)); ohne FEN die Grundstellung. |
| `sice explain [FEN]` | Die Stellung in Worten (siehe [Der Befehl `explain`](#der-befehl-explain)); ohne FEN die Grundstellung. |
| `sice makebook <pgn> <bin> [plies <n>] [min <n>] [side white\|black\|both] [player <name>]` | Baut ein Polyglot-Buch aus PGN-Partien, siehe [Ein Buch aus PGN bauen](#ein-buch-aus-pgn-bauen). Exit-Code 1, wenn nichts gebaut werden konnte, 2 bei ungültigen Argumenten. |
| `sice annotate <pgn> <out> [time <ms>] [margin <cp>]` | Kommentiert die Partien einer PGN-Datei, siehe [Analyse und Kommentierung](#analyse-und-kommentierung). Exit-Code 1, wenn nichts kommentiert werden konnte, 2 bei ungültigen Argumenten. |
| `sice puzzles <pgn> <out> [time <ms>] [margin <cp>]` | Schreibt Übungsstellungen aus den Partien einer PGN-Datei als EPD, siehe [Aufgaben aus deinen Partien](#aufgaben-aus-deinen-partien). Exit-Code 1, wenn keine Partie verwendbar war, 2 bei ungültigen Argumenten. |
| `sice datagen <out> <games> [depth <n>] [random <plies>] [seed <n>] [threads <n>]` | Trainingsdaten aus Selbstspiel für den Tuner, siehe [Trainingsdaten aus Selbstspiel](#trainingsdaten-aus-selbstspiel). |
| `sice checkprofile <file>` | Prüft ein Persönlichkeitsprofil, ohne es zu laden, siehe [Persönlichkeitsprofile](#persönlichkeitsprofile). Exit-Code 0 ohne Probleme, sonst 1. |
| `sice fingerprint <profile> [games <n>] [depth <n>] [seed <n>]` | Stil-Fingerabdruck eines Profils aus Selbstspiel, siehe [Persönlichkeitsprofile](#persönlichkeitsprofile). Exit-Code 0, 1 wenn das Profil fehlt, 2 bei falschen Argumenten. |
| `sice playerstyle <pgn> <player> [positions <n>] [depth <n>]` | Spielstil eines Spielers und die ähnlichsten Profile, siehe [Stil eines Spielers](#stil-eines-spielers). Exit-Code 0, 1 wenn die Datei oder eine Partie des Spielers fehlt, 2 bei falschen Argumenten. |
| `sice tune` | Gibt die einstellbaren Suchkonstanten im SPSA-Format von OpenBench aus, siehe [Die Suche tunen](#die-suche-tunen-spsa). |
| `sice epd <file> [ms]` | EPD-Testsuite: durchsucht jede Stellung `ms` Millisekunden (Standard 1000), gibt je Stellung eine Zeile und `Solved: <n>/<total> (<p> %)` aus, siehe [EPD-Testsuiten](#epd-testsuiten). Exit-Code 1, wenn die Datei nicht lesbar ist oder keine brauchbare Stellung enthält. |

Regeln:

- Die Optionen werden von links nach rechts angewendet; ein späterer Wert überschreibt einen
  früheren. Dann läuft der Befehl und SiCE beendet sich.
- Werte aus `--hash`, `--threads`, `--book`, `--syzygy` und `--option` werden zu den Standardwerten,
  die `uci` meldet. Eine Oberfläche, die ihr eigenes `setoption` schickt, überschreibt sie trotzdem.
- Probleme mit einem Wert (unbekannte Option, Datei nicht gefunden, Wert begrenzt) werden wie bei
  `setoption` gemeldet (`info string …`), und SiCE macht weiter.
- Eine FEN kann als ein Argument in Anführungszeichen oder als mehrere Argumente angegeben werden:
  `sice eval "8/8/8/8/8/8/k7/4K2Q w - - 0 1"`.
- Exit-Codes: 0 Erfolg, 1 Befehl fehlgeschlagen (z. B. `info string error: invalid FEN`), 2 ungültiger
  Aufruf. Ein ungültiger Aufruf (unbekanntes Argument, fehlender Wert, Zahl erwartet, unbekannter
  Befehl) gibt `error: <reason>` und `try 'sice --help'` auf stderr aus und liest keine Eingabe.

Beispiele:

```sh
sice --hash 256 --threads 4 --profile aggressive.txt          # Start für eine Oberfläche mit diesen Einstellungen
sice --book books/performance.bin --syzygy /data/syzygy       # mit Buch und Tablebases
sice --profile aggressive.txt eval "r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3"
sice bench 10
```

Eine FEN, deren Rochadefeld Linienbuchstaben nutzt (Shredder-FEN, z. B. `HFhf`), wird als Chess960 gelesen.

### Startdatei sice.ini

Beim Start liest SiCE die erste Datei, die es findet: `sice.ini` neben dem Programm, dann
`~/.sice.ini` (Windows: `%USERPROFILE%\sice.ini`). Jede Zeile ist `<Name> = <Value>` oder
`setoption name <Name> value <Value>`; leere Zeilen und Zeilen, die mit `;` oder `#` beginnen,
werden ignoriert. Beispiel:

```ini
; meine SiCE-Standardwerte
Hash = 256
Threads = 4
SyzygyPath = /Users/me/syzygy
MainBookFile = books/main.bin
```

`sice.example.ini` im Hauptordner ist eine Vorlage mit allen Optionen, ihren Standardwerten und
Bereichen. Jede Einstellung darin ist auskommentiert, und unter diesem Namen lädt SiCE sie nicht:
Kopiere sie nach `sice.ini` und entferne das `;` vor den Einstellungen, die du ändern willst. Liegt
`sice.ini` neben dem Programm, wird `~/.sice.ini` nicht gelesen, auch wenn jede Zeile in `sice.ini`
auskommentiert ist.

Die Werte werden zu den Standardwerten, die `uci` meldet, wie Parameter der Kommandozeile. Diese
werden danach angewendet und haben Vorrang, und ein `setoption` der Oberfläche hat Vorrang vor
beiden. Unbekannte Optionen und unlesbare Zeilen ergeben `info string warning: <file> line <n>: …`.
`--no-ini` überspringt die Datei (nützlich für Tests und Benchmarks); `--help` und `--version` lesen
sie nie.

`--config <file>` liest stattdessen die angegebene Datei, zum Beispiel um mehrere Einrichtungen
nebeneinander zu halten (`sice --config tal.ini`, `sice --config analysis.ini`). Die automatische
Suche entfällt dann. Ist die Datei nicht lesbar, gibt SiCE `error: cannot read config file <file>`
aus und endet mit Code 2.

## Konsolenmodus

Ist die erste Eingabezeile nicht `uci`, startet SiCE im Konsolenmodus, in dem du ohne Oberfläche
spielst. Nach jedem Zug wird das Brett gezeigt; SiCE antwortet von selbst (nach `new` spielt es
Schwarz).

| Befehl | Wirkung |
| :-- | :-- |
| `new` | Neue Partie ab der Grundstellung, SiCE spielt Schwarz. |
| `new odds queen\|rook\|knight\|pawn` | Vorgabepartie: SiCE spielt Schwarz ohne Dame, ohne den Turm auf a8, den Springer auf b8 oder den Bauern auf f7 (Kurzformen `q`, `r`, `n`, `p`). In dieser Partie spielt es mit zusätzlichem Contempt (+150, +100, +60, +20 cp) auf Sieg; ein einfaches `new` beendet das. |
| `new 960 [<number>]` | Neue Chess960-Partie, SiCE spielt Schwarz. Ohne Nummer wird die Grundstellung ausgelost (ein `RandomSeed` ungleich 0 legt die Auslosung fest), mit einer Nummer von 0 bis 959 (übliche Nummerierung, 518 ist die normale Stellung) bekommst du genau diese. `UCI_Chess960` bleibt, wie es ist: Ein `new` ohne Zusatz beginnt wieder die normale Partie. |
| `new endgame <pieces>` | Endspieltraining aus einer zufälligen Stellung, z. B. `new endgame KRK`. Du spielst Weiß, SiCE verteidigt; siehe [Endspieltraining](#endspieltraining). |
| `train on\|off [ms <n>] [margin <cp>]` | Trainingsmodus: Nach jedem deiner Züge prüft SiCE ihn mit voller Stärke (`ms` Suchzeit, Standard 1000) und meldet, falls er mindestens `margin` cp (Standard 100) schlechter ist als der beste Zug, `Training: this move loses about 1.25 pawns …`, ohne den besseren Zug zu verraten. Dann nimmt `undo` den Zug zurück, und `continue` lässt SiCE antworten. `train` allein zeigt die Einstellungen. |
| `why [<move>]` | Erklärt einen Zug: SiCE durchsucht die Stellung vor dem Zug (ohne Angabe den zuletzt gespielten, sonst `<move>` in der aktuellen Stellung), vergleicht ihn mit seinem besten Zug und nennt die Bewertungsterme, die sich am Ende beider Varianten am stärksten unterscheiden, z. B. `Best: Nc6 +0.71, Nf6: +0.10 (side to move's view)` und `Difference at the end of both lines: Material +1.02, Piece-square tables -0.64, …` (positive Werte sprechen für den besten Zug). Suchtiefe oder Zeit wie mit `level` eingestellt (die halbe Zeit). Unterscheidet sich kein Term um 0,05 oder mehr, liegt der Unterschied in der Taktik. Führt einer der Züge zum Matt, zeigt SiCE stattdessen diese Variante, z. B. `After Ke8 comes mate in 2: Qg8+ Rf8 Bg6#`. Bewertet SiCE deinen Zug mindestens so hoch wie seine eigene Wahl, sagt es `SiCE finds nothing better than <move>.` |
| `<move>` | Dein Zug in SAN (`Nf3`, `exd5`, `O-O`, `e8=Q`) oder UCI (`g1f3`). Ein illegaler Zug wird mit `Illegal move: <input>` abgelehnt. |
| `undo` | Nimmt den letzten Halbzug zurück (zweimal, um deinen Zug und die Antwort von SiCE zurückzunehmen). |
| `fen [<FEN>]` | Zeigt die aktuelle FEN oder setzt eine neue Stellung. |
| `go` | SiCE spielt die Seite am Zug und behält diese Seite. |
| `level <seconds>` / `level depth <n>` | Bedenkzeit je Zug (Standard 3 s) oder feste Tiefe. |
| `d` / `print` | Brett, `Fen: …`, `Key: …` (Polyglot-Schlüssel) und Seite am Zug. |
| `flip` | Zeigt das Brett von der anderen Seite (Reihe 1 oben). |
| `unicode on` / `unicode off` | Unicode-Schachsymbole statt Buchstaben. |
| `profile <file>` | Lädt ein Rodent-Persönlichkeitsprofil (wie `PersonalityFile`). |
| `force` | SiCE zieht nicht mehr von selbst; du gibst die Züge beider Seiten ein. `go` beendet das. |
| `hint` | Zugvorschlag für die Seite am Zug, z. B. `Hint: Nf3 (g1f3), score +0.35, depth 15` (aus dem Buch: `Hint: e4 (e2e4, book)`). Nutzt das aktuelle `level`; der Zug wird nicht ausgeführt. |
| `hint 1`, `hint 2`, `hint 3` | Derselbe Tipp in Stufen: das Thema, die Figur, der Zug, siehe [Tipps in Stufen](#tipps-in-stufen). |
| `book` | Buchzüge der aktuellen Stellung aus beiden Büchern mit Gewicht und Anteil, siehe [Eröffnungsbuch](#eröffnungsbuch). Keine Suche, kein Zug. |
| `opening` | ECO-Code und Name der Eröffnung dieser Partie, z. B. `Opening: C65 Ruy Lopez: Berlin Defense`. SiCE zeigt diese Zeile auch unter dem Brett, sobald sich die Eröffnung ändert. Es zählt die Stellung, daher werden Zugumstellungen erkannt. In Chess960 gibt es keine Namen. |
| `explain` | Beschreibt die aktuelle Stellung in kurzen Sätzen: wer besser steht und warum, siehe [Der Befehl `explain`](#der-befehl-explain). |
| `threat` | Was der Gegner spielen würde, wenn er am Zug wäre, z. B. `Threat: Qxf7# (h5f7), score #1, line Qxf7#`. Die Bewertung ist aus Sicht des Gegners (`+` ist gut für ihn), die Variante hat bis zu 8 Halbzüge. Nutzt das aktuelle `level` und volle Stärke, auch mit `UCI_LimitStrength`; die Partie ändert sich nicht. Stehst du im Schach, wird nicht gesucht, weil du zuerst das Schach beantworten musst. |
| `savegame <file>` | Hängt die Partie an eine PGN-Datei an, mit den Tags `Event`, `Site`, `Date`, `Round`, `White`, `Black`, `Result`, bei geladenem Profil `SiCEProfile` (Dateiname), mit `UCI_LimitStrength` `SiCEElo`, bei Vorgabepartien oder Partien ab einer FEN `SetUp` und `FEN`, dazu `ECO` und `Opening`, wenn die Eröffnung einen Namen hat. Nach Aufgabe oder vereinbartem Remis hat die PGN dieses Ergebnis; eine laufende Partie wird mit Ergebnis `*` gespeichert. |
| `loadgame <file> [n]` | Stellt Partie `n` (Standard 1) einer PGN-Datei mit allen Zügen auf, zum Weiterspielen oder zum Zurückgehen mit `undo`. SiCE ist danach im `force`-Modus; mit `go` spielt es die Seite am Zug. |
| `autosave <file>` / `autosave off` | Hängt jede beendete Partie an die PGN-Datei an, auch nach Aufgabe oder vereinbartem Remis. `autosave` allein zeigt die Einstellung. |
| `draw` | Bietet Remis an. SiCE nimmt an, wenn seine letzte Bewertung für sich nicht besser als ein Remis ist (−`Contempt`) oder wenn es selbst gerade eines angeboten hat. |
| `analyze` | Endlose Suche mit einer Zeile je Iteration, siehe [Analyse und Kommentierung](#analyse-und-kommentierung). |
| `annotate <pgn> <out> [time <ms>] [margin <cp>]` | Kommentiert die Partien einer PGN-Datei, siehe [Analyse und Kommentierung](#analyse-und-kommentierung). |
| `puzzles <pgn> <out> [time <ms>] [margin <cp>]` | Übungsstellungen aus den Partien einer PGN-Datei als EPD, siehe [Aufgaben aus deinen Partien](#aufgaben-aus-deinen-partien). |
| `eval`, `perft`, `divide`, `bench`, `speedtest`, `epd`, `makebook`, `annotate`, `puzzles`, `datagen`, `checkprofile`, `fingerprint`, `playerstyle`, `montecarlo` | Werkzeuge wie im UCI-Modus. |
| `uci` | Wechselt ins UCI-Protokoll. |
| `help` | Listet alle Befehle auf. |
| `quit` | Beendet das Programm. |

Das Brett nutzt `KQRBNP` für Weiß, `kqrbnp` für Schwarz und `.` für leere Felder, die Reihen 8 bis 1
von oben nach unten. Das Partieende wird als `Result: 1-0`, `0-1` oder `1/2-1/2` mit dem Grund
gemeldet (Matt, Patt, 50-Züge-Regel, zu wenig Material, dreifache Stellungswiederholung).
Mit `Can resign` gibt SiCE verlorene Partien auf (`SiCE resigns. Result: 0-1`). Es bietet Remis an
(`SiCE offers a draw (type draw to accept)`), wenn die Tablebases Remis zeigen oder wenn ab Zug 40
seine letzten fünf Bewertungen alle innerhalb von ±0,10 lagen; höchstens einmal in 20 Halbzügen.

### Endspieltraining

**`new endgame <pieces>`** startet eine neue Partie aus einer zufälligen legalen Stellung. Nenne
zuerst die Figuren von Weiß, dann die von Schwarz, beide mit König: `KQK`, `KRK`, `KBBK`, `KBNK`,
`KPK`, `KQKR`, `KRPKR`, mit insgesamt 3 bis 7 Steinen (Groß- oder Kleinbuchstaben). Du spielst Weiß
und ziehst zuerst, SiCE verteidigt:

```
new endgame KBNK
Endgame KBNK: you play White, SiCE defends. White wins with best play.
```

- Weiß gewinnt in jeder Stellung, die SiCE nachschlagen kann: in den Syzygy-Tabellen (`SyzygyPath`)
  oder sonst in den [eingebauten Bitbases](#eingebaute-bitbases) für bis zu 4 Steine. Die Bitbases
  für 4 Steine ohne Bauern brauchen beim ersten Mal einige Sekunden.
- Sonst sagt SiCE `Result unknown: no table for this material.`, und die Stellung kann remis sein.
  Das gilt für 5 und mehr Steine ohne Syzygy. Bei 4 Steinen mit Bauern (z. B. `KPKP`) werden die
  Bitbases im Hintergrund berechnet, was über eine Minute dauern kann; wiederhole den Befehl später,
  um eine gewonnene Stellung zu bekommen.
- Keine Seite steht im Schach, und Weiß kann mit dem ersten Zug weder schlagen noch umwandeln noch
  mattsetzen.
- Für Material, mit dem Weiß nicht gewinnen kann, etwa `KNNK`, meldet SiCE
  `No position found that White wins with KNNK`, und die laufende Partie geht weiter.
- SiCE spielt bis zum Ende, auch mit `Can resign`. Es nutzt das aktuelle `level` und die aktuelle
  Stärke; für die zäheste Verteidigung lass `UCI_LimitStrength` aus.
- `train on` funktioniert auch hier: SiCE meldet dann einen Zug, der den Gewinn vergibt, und `undo`
  nimmt ihn zurück. `hint` zeigt einen guten Zug, `hint 1` nur sein Thema.
- Mit festem `RandomSeed` ergibt dasselbe Material immer dieselbe Stellung.

### Tipps in Stufen

`hint 1` bis `hint 3` helfen dir, den Zug selbst zu finden. Frage die nächste Stufe nur ab, wenn du
sie brauchst:

```
fen 1rbq1rk1/p1p1bppp/2p2n2/8/Q1BP4/2N5/PP3PPP/R1B2RK1 b - - 0 1
hint 1
Theme: a double attack
hint 2
Piece: rook on b8
hint 3
Hint: Rb4 (b8b4), score +3.66, depth 8
```

- Alle drei Stufen sprechen über denselben Zug. SiCE sucht einmal mit dem aktuellen `level`; die
  nächsten Stufen antworten sofort. Nach einem Zug, einer neuen Stellung oder einem neuen Level
  sucht SiCE neu.
- `hint` ohne Zahl arbeitet wie gewohnt: Es sucht jedes Mal und zeigt den Zug. Danach abgefragte
  Stufen gehören zu diesem Zug.
- Genannt wird nur das erste passende Thema, zum Beispiel `mate in 2`, `win material`,
  `threaten mate`, `a sacrifice`, `a double attack`, `a discovered attack`, `pin a piece`,
  `meet a threat to your material`, `a pawn break` oder `develop a piece`. Steckt nichts Besonderes
  hinter dem Zug, sagt SiCE `improve your position`.
- Das Thema nennt nie ein Feld. Manche Themen verraten die Figur, etwa `advance a passed pawn`.
- Das passt gut zu `train on`: Nach einem gemeldeten Fehler tippe `undo`, dann `hint 1`.

### Analyse und Kommentierung

**`analyze`** durchsucht die aktuelle Stellung ohne Ende und gibt je Iteration eine Zeile aus:
Tiefe, Bewertung, Zeit, Knoten und die beste Variante in SAN, z. B.
`14  +0.34  0.2s  335560  e4 e5 Nf3 Nc6 Bc4`. Die Bewertung ist aus Sicht der Seite am Zug, in
Bauerneinheiten; `#3` heißt Matt in 3, `-#2` wird in 2 mattgesetzt. Während die Analyse läuft,
ändert ein Zug, `undo` oder `new` (ohne Argumente) die Stellung, und die Analyse läuft dort weiter.
`exit` (oder nochmals `analyze`) beendet sie; jeder andere Befehl beendet sie ebenfalls und wird
dann ausgeführt.

**`annotate <pgn> <out> [time <ms>] [margin <cp>]`** (Konsolenmodus, UCI-Modus oder
`sice annotate …` auf der Kommandozeile) durchsucht jeden Zug der Hauptvariante jeder Partie der
PGN-Datei und schreibt die Partien nach `<out>`:

- nach jedem Zug seine Bewertung aus Sicht von Weiß mit der Tiefe, z. B. `{+0.35/14}`
  (Matts ohne Tiefe: `{#3}`);
- war der Zug um mindestens `margin` Centipawns (Standard 50) schlechter als die Wahl von SiCE, das
  Zeichen `$2` (`?`), ab dem Dreifachen `$4` (`??`), und die bessere Variante von SiCE (bis zu 8
  Halbzüge) mit ihrer Bewertung;
- am Ende der Partie eine Zusammenfassung je Seite, z. B.
  `{White: avg loss 17 cp, 7 ?, 5 ?? | Black: avg loss 14 cp, 6 ?, 3 ??}`: der durchschnittliche
  Verlust je Zug gegenüber der Wahl von SiCE in Centipawns und die Zahl der Züge mit `?` und `??`;
- davor dieselben Zahlen je Partiephase, z. B.
  `{Phase middlegame: White: avg loss 31 cp, 5 ?, 3 ?? | Black: avg loss 12 cp, 2 ?, 1 ??}`;
- hat die PGN Uhrzeiten (`%clk`, wie in Partien von Lichess und Chess.com), die Bedenkzeiten:
  `{Time: White: good moves 8.2 s, marked moves 15.3 s, longest 62.0 s (17. Nf3) | Black: …}`
  mit dem Durchschnitt für Züge ohne und mit Zeichen und dem längsten Nachdenken;
- die ursprünglichen Kopfzeilen, dazu `[Annotator "SiCE <version>"]` und, wo sie fehlen, `ECO` und
  `Opening`. Ursprüngliche Kommentare und Varianten werden nicht übernommen.

Das Endspiel beginnt, wenn beide Seiten zusammen höchstens 6 Damen, Türme, Läufer und Springer
haben. Das Mittelspiel beginnt bei 10, oder früher, wenn eine Seite weniger als 4 eigene Figuren auf
ihrer Grundreihe hat. Das Inkrement für die Bedenkzeiten stammt aus dem Tag `TimeControl`; der erste
Zug jeder Seite hat keine Zeit.

`time` ist die Suchzeit je Zug in Millisekunden (Standard 1000). Zahlen außerhalb der erlaubten
Bereiche (`time` 1–3600000, `margin` 1–10000), auch negative, werden auf den nächsten erlaubten Wert
gesetzt. Ein Zug, der nicht der beste ist, wird ein zweites Mal einzeln durchsucht, sodass eine
Partie mit 80 Halbzügen bis zu etwa `2 × 80 × time` dauert. Chess960-Partien (`Variant "Chess960"`)
werden unterstützt; Partien anderer Varianten oder mit ungültiger FEN werden übersprungen. Ein
illegaler Zug beendet die Partie dort mit einem Kommentar. Jede Partie braucht mindestens ein Tag
wie `[Event "?"]`; Partien ohne Tags werden nicht gelesen.
Für den durchschnittlichen Verlust zählen Bewertungen höchstens ±10 Bauern, Matts eingeschlossen,
sodass ein verpasstes Matt nicht die ganze Zahl bestimmt. Die Zahl hängt von `time` ab: Vergleiche
nur Partien, die mit derselben Einstellung kommentiert wurden.

Enthält die Datei mindestens 10 Partien desselben Spielers (gleicher Name in `White` oder `Black`),
schätzt SiCE aus allen zusammen auch die Spielstärke dieses Spielers, z. B.
`info string annotate: player Miller games 12 avg loss 45 cp, performance about 1750 Elo (+-270)`:

- Die Skala ist die der Lichess-Wertungen in Blitz und Schnellschach. Die Schätzung ist an Partien
  von Menschen zwischen 800 und 2400 geeicht; außerhalb davon sagt SiCE `below 800 Elo` oder
  `above 2400 Elo`. Sie ist nicht für Partien von Engines gedacht.
- Sie ist grob: Etwa zwei von drei Spielern liegen im Bereich der Klammer (±270 bei 10 bis 19
  Partien, ±230 ab 20 Partien). `time` spielt ab 50 ms kaum eine Rolle; viel kürzere Zeiten ergeben
  zu niedrige Zahlen. Eine einzelne Partie sagt viel zu wenig, daher gibt es dafür keine Zahl.
- Eine Zeile `info string annotate: phases Miller games 12 opening avg loss 21 cp, middlegame avg loss 58 cp, endgame avg loss 40 cp`
  zeigt, in welcher Phase der Spieler am meisten verliert.
- Partien ab einer aufgestellten Stellung, Chess960-Partien und Partien mit weniger als 20 Halbzügen
  zählen nicht, und bei verringerter Spielstärke von SiCE gibt es keine Schätzung.

SiCE meldet `info string annotate: game <n> plies <n> marked <n>`, die Eröffnung und die
Zusammenfassungen für jede Partie und am Ende
`info string annotate: wrote <out> games <n> marked <n> time <ms> ms`. Eine vorhandene Datei wird
überschrieben.

```
sice annotate mygames.pgn mygames-annotated.pgn time 2000 margin 70
```

### Aufgaben aus deinen Partien

**`puzzles <pgn> <out> [time <ms>] [margin <cp>]`** (Konsolenmodus, UCI-Modus oder `sice puzzles …`
auf der Kommandozeile) sucht Wendepunkte in den Partien einer PGN-Datei und schreibt sie als EPD
nach `<out>`, eine Stellung je Zeile:

```
r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - bm Qxf7#; dm 1; pv Qxf7#; id "Smith - Jones, 2026.12.20, move 4";
```

`bm` ist die Lösung, `pv` die folgende Variante (bis zu 8 Halbzüge), und `id` nennt Partie und Zug.
`ce` ist die Bewertung in Centipawns für die Seite am Zug; bei einem Matt gibt stattdessen `dm` die
Zahl der Züge an. Eine Stellung wird zur Aufgabe, wenn

- der letzte Zug des Gegners mindestens `margin` Centipawns (Standard 200) verlor oder der Spieler
  den besten Zug verpasste; die Stellung nach dem letzten Zug der Partie zählt auch;
- der beste Zug mindestens `margin` besser ist als jeder andere (Bewertungen zählen höchstens
  ±10 Bauern, Matts eingeschlossen);
- der zweitbeste Zug nicht ohnehin gewinnt (unter +3,00) und der beste Zug keine verlorene Stellung
  hinterlässt (mindestens −1,00);
- der Spieler ihn verpasst hat oder er mehr ist als das einfache Zurückschlagen auf dem Feld, auf
  dem der Gegner gerade geschlagen hat.

`time` ist die Zeit je Suche in Millisekunden (Standard 1000). `time` und `margin` haben dieselben
Bereiche wie bei `annotate`, und Zahlen außerhalb werden auf den nächsten erlaubten Wert gesetzt.
Jede Stellung wird einmal durchsucht und die Wendepunkte ein zweites Mal, sodass eine Partie mit 80
Halbzügen etwa das 80- bis 160-Fache von `time` braucht. SiCE sucht immer mit voller Stärke. Dieselbe
Stellung wird nur einmal geschrieben. Chess960-Partien, andere Varianten und Partien ohne Tags
werden wie bei `annotate` behandelt; ein illegaler Zug beendet die Partie, und die Stellung davor
zählt noch. Eine vorhandene Datei wird überschrieben.
SiCE meldet `info string puzzles: game <n> plies <n> found <n>` für jede Partie und am Ende
`info string puzzles: wrote <out> games <n> puzzles <n> time <ms> ms`.

Die Datei funktioniert mit [`epd`](#epd-testsuiten), das prüft, wie viele der Aufgaben eine
Engine-Einstellung löst:

```
sice puzzles mygames.pgn puzzles.epd time 2000
sice --option UCI_LimitStrength=true --option UCI_Elo=1500 epd puzzles.epd 1000
```

## UCI-Befehle

SiCE setzt das UCI-Protokoll um (April 2006): `uci`, `isready`, `ucinewgame`,
`position startpos|fen <FEN> [moves …]`, `go`, `stop`, `ponderhit`, `setoption`, `quit`.

`go` versteht `wtime`, `btime`, `winc`, `binc`, `movestogo`, `movetime`, `depth`, `nodes`, `mate`,
`infinite`, `ponder` und `searchmoves`. `go mate <n>` startet den [Mattlöser](#mattlöser).

Endet die Eingabe (Dateiende auf stdin, z. B. `printf "uci\nposition startpos\ngo depth 5\n" | sice`),
wird eine laufende Suche mit natürlichem Ende (`depth`, `nodes`, `mate`, `movetime`, Uhr) zu Ende
geführt und ihr `bestmove` ausgegeben, bevor SiCE sich beendet; ein abschließendes `quit` ist nicht
nötig. `go infinite` und `go ponder` werden am Eingabeende gestoppt.

Zusätzliche Befehle, auch im UCI-Modus:

| Befehl | Wirkung |
| :-- | :-- |
| `d` / `print` | Brett, `Fen: …`, `Key: …` (Polyglot-Schlüssel, 16 Hex-Ziffern), Seite am Zug. |
| `eval` | Statische Bewertung der aktuellen Stellung, nach Termen aufgeschlüsselt (siehe unten). |
| `explain` | Die aktuelle Stellung in Worten, siehe [Der Befehl `explain`](#der-befehl-explain). |
| `perft <depth> [FEN]`, `divide <depth> [FEN]` | Prüfung des Zuggenerators an der aktuellen (oder angegebenen) Stellung. |
| `bench [depth]` | Benchmark, siehe [Benchmark](#benchmark). |
| `speedtest [seconds]` | Knoten pro Sekunde mit 1 Thread und mit allen Threads, siehe [Geschwindigkeitstest](#geschwindigkeitstest). |
| `epd <file> [ms]` | EPD-Testsuite, siehe [EPD-Testsuiten](#epd-testsuiten). |
| `makebook <pgn> <bin> […]` | Baut ein Polyglot-Buch aus PGN-Partien, siehe [Ein Buch aus PGN bauen](#ein-buch-aus-pgn-bauen). |
| `annotate <pgn> <out> […]` | Kommentiert die Partien einer PGN-Datei, siehe [Analyse und Kommentierung](#analyse-und-kommentierung). |
| `puzzles <pgn> <out> […]` | Übungsstellungen aus den Partien einer PGN-Datei als EPD, siehe [Aufgaben aus deinen Partien](#aufgaben-aus-deinen-partien). |
| `datagen <out> <games> […]` | Trainingsdaten aus Selbstspiel für den Tuner, siehe [Trainingsdaten aus Selbstspiel](#trainingsdaten-aus-selbstspiel). |
| `checkprofile <file>` | Prüft ein Persönlichkeitsprofil, ohne es zu laden, siehe [Persönlichkeitsprofile](#persönlichkeitsprofile). |
| `fingerprint <profile> [games <n>] [depth <n>] [seed <n>]` | Stil-Fingerabdruck eines Profils aus Selbstspiel, siehe [Persönlichkeitsprofile](#persönlichkeitsprofile). |
| `playerstyle <pgn> <player> […]` | Spielstil eines Spielers und die ähnlichsten Profile, siehe [Stil eines Spielers](#stil-eines-spielers). |
| `montecarlo [games <n>] [depth <n>] [seed <n>]` | Monte-Carlo-Analyse der aktuellen Stellung: SiCE spielt von ihr aus `games` schnelle Partien gegen sich selbst (Standard 100) mit fester `depth` (Standard 6), wählt in den ersten 16 Halbzügen zufällig unter den Zügen, die höchstens 0,25 Bauern hinter dem besten liegen, und meldet Sieg-, Remis- und Verlustquote für die Seite am Zug sowie die acht häufigsten Fortsetzungen (drei Halbzüge) mit ihren Ergebnissen, z. B. `3...Nf6 4.Nc3 Bc5  5 games  +1 =3 -1  score 50.0 %`. Volle Stärke, kein Buch; `seed` (Standard 1) macht Läufe wiederholbar. Eine zweite Meinung für unklare Stellungen und Eröffnungsvarianten, kein Suchmodus (vergleiche die Option `Use MCTS`). |

Fehler werden als `info string …` gemeldet und stoppen die Engine nie: unbekannte Befehle
(`info string unknown command: …`), unbekannte Optionen (`info string unknown option: …`), ungültige
Werte (`info string error: invalid value for …`), ungültige FEN (`info string error: invalid FEN`,
die vorige Stellung bleibt; dazu zählen FENs mit mehr als 128 Zeichen, ein Halbzugzähler über 150,
Rochaderechte, die nicht zur Stellung passen, und ein En-passant-Feld auf der falschen Reihe) und
illegale Züge in `position … moves` (`info string error: illegal move …`, die Züge davor werden
ausgeführt).

## UCI-Optionen

Bei den Optionsnamen ist Groß- und Kleinschreibung egal. Spin-Werte außerhalb des Bereichs, auch
sehr große, werden auf den nächsten gültigen Wert begrenzt (mit einem `info string warning`).
`<empty>` heißt leere Zeichenkette.

| Option | Typ | Standard | Bereich | Wirkung |
| :-- | :-- | :-- | :-- | :-- |
| `Hash` | spin | 64 | 1–65536 MB | Größe der Transpositionstabelle. |
| `Threads` | spin | 1 | 1–256 | Zahl der Suchthreads (Lazy SMP). |
| `NumaPolicy` | combo | `auto` | auto, none | `auto` bindet die Suchthreads an die NUMA-Knoten großer Mehrprozessorrechner (nur bei mehr als einem Knoten); `none` überlässt das dem System (siehe *Große Rechner*). |
| `Large Pages` | check | true | – | Hashtabelle in großen Speicherseiten, wo das System sie bietet (siehe *Große Rechner*). |
| `Clear Hash` | button | – | – | Leert die Transpositionstabelle. |
| `Hash File` | string | `sice.hash` | path | Datei für `Save Hash to File` und `Load Hash from File`. |
| `Save Hash to File` | button | – | – | Schreibt die ganze Hashtabelle in `Hash File` (nicht während einer Suche). |
| `Load Hash from File` | button | – | – | Liest die Hashtabelle aus `Hash File`; die Tabelle übernimmt die in der Datei gespeicherte Größe. |
| `Never Clear Hash` | check | false | – | `ucinewgame` behält die Hashtabelle (für lange Analysen). |
| `MultiPV` | spin | 1 | 1–256 | Zahl der gezeigten Hauptvarianten. |
| `MultiPV_cp` | spin | 0 | 0–10000 | Mit `MultiPV` > 1: Varianten, die um mehr als so viele Centipawns schlechter als die beste sind, werden nicht gezeigt. 0 = alle zeigen. |
| `FiftyMoveDistance` | spin | 50 | 5–50 | Für die Analyse: Die Suche wertet eine Stellung nach so vielen Zügen ohne Schlag- oder Bauernzug als remis (50 = die normale Regel). Zeigt früh, welche Vorteile sich nicht verwerten lassen. |
| `White Contempt` | check | false | – | `Contempt` zählt aus Sicht von Weiß statt der Seite von SiCE, sodass die Bewertung nicht zwischen den Zügen einer Analyse springt. Gilt dann auch mit `UCI_AnalyseMode`. |
| `Detect Fortress` | check | false | – | Für die Analyse: meldet, wenn ein Vorteil wohl nicht zu gewinnen ist, weil der Verteidiger eine Festung hat (siehe *Suchausgabe*). Suche und Bewertung bleiben gleich. |
| `Avoid Repetitions` | check | false | – | Für die Analyse: In gewonnener Stellung zieht die gewinnende Seite in den Varianten ihre Figuren nicht hin und her (siehe *Suchausgabe*). Kann die Triangulation übersehen, also nicht für Bauernendspiele verwenden. |
| `Ponder` | check | false | – | Sagt der Oberfläche, dass SiCE pondern kann. |
| `Can resign` | check | false | – | Im Konsolen- und XBoard-Modus gibt SiCE auf, wenn seine letzten drei Suchen alle bei −`Resign threshold` oder darunter lagen. Im UCI-Modus entscheidet die Oberfläche. |
| `Resign threshold` | spin | 700 | 100–10000 cp | Bewertung für `Can resign`. |
| `Move Overhead` | spin | 50 | 0–5000 ms | Sicherheitsabstand je Zug für Verzögerungen durch Oberfläche und Netz. |
| `Minimum Thinking Time` | spin | 20 | 0–5000 ms | Mit Uhr (`wtime`/`btime`) plant SiCE mindestens so viel Zeit je Zug ein, wenn die Restzeit es erlaubt. Ein einziger legaler Zug wird trotzdem sofort gespielt. |
| `nodestime` | spin | 0 | 0–10000 | Knoten je Millisekunde. Bei > 0 zählt die Zeiteinteilung mit Uhr durchsuchte Knoten statt echter Zeit (Knoten / `nodestime` = Millisekunden), sodass Testläufe unabhängig von der Rechnerlast wiederholbar sind. 0 = echte Zeit. |
| `UCI_Chess960` | check | false | – | Chess960-Modus (X-FEN und Shredder-FEN, Rochade als „König schlägt Turm“). |
| `UCI_LimitStrength` | check | false | – | Begrenzt die Spielstärke auf `UCI_Elo`. |
| `UCI_Elo` | spin | 2800 | 800–2800 | Ziel-Elo bei begrenzter Stärke. |
| `HumanErrors` | check | false | – | Bei begrenzter Stärke: menschenähnliche Fehler nach `UCI_Elo` (Wissensverlust und ein Fehlerfenster bei der Zugwahl, mehr Fehler in Zeitnot, siehe *Spielstärke und Stil*). |
| `MoveError` | spin | 0 | 0–1000 | Fehlerfenster in cp für die Zugwahl; 0 = nach `HumanErrors` (oder aus). |
| `BlunderError` | spin | 0 | 0–2000 | Größeres Fehlerfenster in cp, mit Wahrscheinlichkeit `BlunderPercent` benutzt; 0 = nach `HumanErrors` (oder aus). |
| `BlunderPercent` | spin | 0 | 0–100 | Wahrscheinlichkeit in %, `BlunderError` statt `MoveError` zu verwenden; 0 = nach `HumanErrors` (oder aus). |
| `SimulateThinkingTime` | check | true | – | Bei begrenzter Stärke und Uhr zieht SiCE einfache Züge schnell und überlegt bei schweren länger (siehe *Spielstärke und Stil*). |
| `Adaptive Strength` | check | false | – | Bei begrenzter Stärke passt sich `UCI_Elo` während der Partie an: schwächer, wenn SiCE klar besser steht, stärker, wenn es klar schlechter steht (siehe *Spielstärke und Stil*). |
| `Adapt Between Games` | check | false | – | Bei begrenzter Stärke spielt SiCE nach einer gewonnenen Partie 50 Elo schwächer und nach einer verlorenen 50 Elo stärker (siehe *Spielstärke und Stil*). |
| `StrengthFile` | string | `sice-strength.lrn` | path | Datei mit der durch `Adapt Between Games` erreichten Stärke (wird bei Bedarf angelegt). |
| `OwnBook` | check | false | – | Das Eröffnungsbuch benutzen. |
| `MainBookFile` | string | `<empty>` | path | Hauptbuch (Polyglot). `BookFile` ist ein anderer Name dafür. |
| `GuideBookFile` | string | `<empty>` | path | Führungsbuch (Polyglot), wird vor dem Hauptbuch gefragt. |
| `BookFilter` | spin | 20 | 0–100 % | Verwirft Buchzüge unter diesem Anteil am Gesamtgewicht. |
| `BookBestMove` | check | false | – | Immer den Buchzug mit dem höchsten Gewicht spielen. |
| `UseBook` | check | true | – | Rodent-Option: false schaltet das Buch auch bei `OwnBook` ab (ein Profil kann sie setzen). |
| `VerboseBook` | check | false | – | Gibt alle Buchzüge der Stellung mit Gewicht und Anteil aus (`info string book …`). |
| `BookDepth` | spin | 0 | 0–500 | Das Buch nur bis zu so vielen Halbzügen der Partie benutzen (0 = keine Grenze). |
| `BookLearning` | check | false | – | Buchlernen: Spätere Partien bevorzugen Buchzüge, die zu guten Stellungen führten (siehe *Eröffnungsbuch*). |
| `BookLearnFile` | string | `sice.lrn` | path | Datei mit den gelernten Buchdaten (wird bei Bedarf angelegt). |
| `PositionLearning` | check | false | – | Stellungslernen: merkt sich Stellungen, in denen die Bewertung abstürzte, und meidet sie später (siehe *Stellungslernen*). |
| `PositionLearnFile` | string | `sice-positions.lrn` | path | Datei mit den gelernten Stellungen (wird bei Bedarf angelegt). |
| `PositionLearnMargin` | spin | 50 | 10–1000 cp | Bewertungsabfall zwischen zwei eigenen Zügen, ab dem eine Stellung gelernt wird. |
| `SyzygyPath` | string | `<empty>` | path(s) | Syzygy-Ordner, getrennt durch `:` (macOS/Linux) oder `;` (Windows). |
| `SyzygyProbeDepth` | spin | 1 | 1–100 | Mindest-Resttiefe für Abfragen in der Suche bei so vielen Steinen wie die größte nutzbare Tabelle; kleinere Endspiele werden immer abgefragt. 8 ist ein guter Wert für langsame Laufwerke. |
| `SyzygyProbeLimit` | spin | 7 | 0–7 | Größte Steinzahl, die abgefragt wird; 0 schaltet die Tablebases ab, ohne sie zu entladen. |
| `Syzygy50MoveRule` | check | true | | Die 50-Züge-Regel beachten; aus: „cursed wins“ und „blessed losses“ zählen als Gewinn und Verlust. |
| `Swindle` | check | false | | Bei Tablebase-Remis oder -Verlust unter den Zügen, die das Ergebnis halten (oder am längsten widerstehen), den mit den meisten praktischen Chancen wählen. Nur in Partien, nicht in der Analyse. Siehe [Endspiel-Tablebases](#endspiel-tablebases-syzygy). |
| `Bitbases` | check | true | – | Eingebaute Sieg/Remis/Verlust-Tabellen für bis zu 4 Steine, im Speicher berechnet (siehe *Endspiel-Tablebases*). |
| `PersonalityFile` | string | `<empty>` | path | Lädt ein Rodent-IV-Persönlichkeitsprofil. |
| `OnlineBook` | check | false | – | Nur in Builds mit `SICE_ONLINE`: fragt die Eröffnungsdatenbank chessdb.cn, wenn das lokale Buch keinen Zug hat (siehe *Online-Dienste*). |
| `OnlineBookLimit` | spin | 20 | 0–500 | Nur mit `SICE_ONLINE`: das Online-Buch bis zu dieser Zugnummer fragen (0 = keine Grenze). |
| `OnlineSyzygy` | check | false | – | Nur mit `SICE_ONLINE`: fragt die Lichess-Tablebase für Stellungen mit bis zu 7 Steinen, die die lokalen Tabellen nicht abdecken. |
| `Personality` | combo | `<none>` | profiles | Auswahlliste der Profile in `profiles/` neben dem Programm (Dateinamen ohne `.txt`); das gewählte wird wie mit `PersonalityFile` geladen. `<none>` ändert nichts. |
| `NpsLimit` | spin | 0 | 0–5000000 | Begrenzt die Knoten pro Sekunde (0 = aus). |
| `EvalBlur` | spin | 0 | 0–5000000 | Zufälliges Rauschen auf der Bewertung (0 = aus). |
| `SearchSkill` | spin | 10 | 0–10 | Güte der Suche (10 = voll). |
| `Selectivity` | spin | 175 | 10–500 | Stärke der Verkürzungen in der Suche (Rodent-Standard 175). |
| `SlowMover` | spin | 100 | 10–500 % | Skaliert die Bedenkzeit. |
| `Contempt` | spin | 0 | −500–500 cp | Der Wert eines Remis aus Sicht von SiCE ist −Contempt. |
| `Dynamism` | spin | 100 | 0–200 % | Gewicht des dynamischen Teils der Bewertung (Figurenaktivität, Königssicherheit, Drohungen). Höher = aktiveres, niedriger = statischeres Spiel; siehe *Bewertungsparameter*. |
| `UCI_AnalyseMode` | check | false | – | Setzt die Oberfläche während der Analyse: kein Eröffnungsbuch (lokal oder online) und kein Contempt (`Contempt`, `UCI_Opponent`, `UCI_RatingAdv` werden ignoriert). |
| `PrintPv` | check | true | – | Rodent-Option: false unterdrückt die Zeilen `info depth … pv` und `currmove` (nur `bestmove` wird gesendet). |
| `Taunting` | check | false | – | Nach jeder Suche ein kurzer Kommentar zur Partie als `info string` (siehe *Spielstärke und Stil*). |
| `Language` | combo | `English` | English, German | Sprache von `explain`, `why` und `hint`, siehe [Erklärungen auf Deutsch](#erklärungen-auf-deutsch). |
| `CastleNotation` | combo | `move` | move, O-O, take | Wie im Standardschach die Rochade gesendet wird: `e1g1` (move), `O-O`/`O-O-O` oder König schlägt Turm (`e1h1`, take). Die Eingabe nimmt alle drei an. Chess960 nutzt immer König schlägt Turm. |
| `UCI_ShowWDL` | check | false | – | Ergänzt die `info`-Zeilen um `wdl <win> <draw> <loss>` (Promille) (siehe *Suchausgabe*). |
| `NormalizeEval` | check | false | – | Geeichte Bewertungen: Die gezeigte `score cp` wird so skaliert, dass +1,00 an dieser Stelle der Partie 50 % Gewinnchance bedeutet (siehe *Suchausgabe*). Die Suche selbst bleibt gleich. |
| `Armageddon` | combo | `Off` | Off, White Must Win, Black Must Win | Ein Remis zählt als Niederlage für die Seite, die gewinnen muss (Armageddon-Tiebreaks). |
| `Skill Level` | spin | 20 | 0–20 | Schwächeres Spiel durch Auswahl unter mehreren Varianten (20 = volle Stärke; siehe *Spielstärke und Stil*). |
| `Variety` | spin | 0 | 0–100 cp | Wählt bei voller Stärke zufällig unter fast gleich guten Zügen (0 = aus). |
| `UCI_Opponent` | string | `<empty>` | text | Von der Oberfläche gesendet: `<title> <Elo or none> <computer or human> <name>`. Mit einer Elo passt SiCE seinen Contempt an (siehe *Spielstärke und Stil*). |
| `UCI_RatingAdv` | spin | 0 | −10000–10000 | Elo-Vorsprung von SiCE gegenüber dem Gegner; einmal gesetzt, gilt er statt der Elo in `UCI_Opponent`. |
| `UCI_EngineAbout` | string | version, author, license, project page | – | Angaben über SiCE, die eine Oberfläche zeigen kann. Nur lesbar: Setzen hat keine Wirkung. |
| `RandomSeed` | spin | 0 | 0–2147483647 | 0 = neuer Zufallsstartwert je Partie; sonst fester Startwert für alle Zufallsentscheidungen (wiederholbare Tests). |
| `Debug Log File` | string | `<empty>` | path | Protokolliert alle Eingaben (`>>`) und Ausgaben (`<<`) mit Zeitstempel. |
| `Minimal Reporting` | spin | 0 | 0–100 | Keine `info`-Zeilen für Suchtiefen unter diesem Wert (0 = alle Zeilen); siehe *Suchausgabe*. |
| `Tactical Mode` | check | false | – | Analysemodus mit weniger Beschneidung, für Kombinationen, die die normale Suche übersieht: kein Razoring, Reverse Futility, Futility oder Late Move Pruning, mildere Late Move Reductions, längere Erweiterungen. Spielt in Partien schwächer. |
| `Tactical Threads` | spin | 0 | 0–255 | Nur so viele Threads suchen wie im `Tactical Mode`, die anderen normal. Braucht `Threads` über 1: Der Hauptthread sucht immer normal, also wirken höchstens `Threads` − 1. Keine Wirkung mit `Tactical Mode`, der schon alle Threads erfasst. In Tests löste die normale Suche mehr Aufgaben, siehe [EPD-Testsuiten](#epd-testsuiten). |
| `Use LMR` | check | true | – | Late Move Reductions an/aus. |
| `Null Move Pruning` | check | true | – | Nullzug-Beschneidung an/aus (aus hilft bei Endspielanalysen mit viel Zugzwang). |
| `Reduction` | spin | 100 | 0–200 | Stärke der Late Move Reductions in Prozent (0 = keine, 200 = doppelt). |
| `Use MCTS` | check | false | – | Mit Monte-Carlo-Baumsuche statt Alpha-Beta suchen (siehe *Monte-Carlo-Baumsuche*). |
| `MCTS Explore` | spin | 4 | 0–1000 | Erkundung der Baumsuche in Hundertsteln (höher = breiter, niedriger = tiefer). |
| `MCTS Hash` | spin | 64 | 1–4096 MB | Speicher für den Suchbaum. |

Änderungen an `Hash` und `Threads` während einer Suche gelten ab der nächsten Suche.

## Spielstärke und Stil

Ohne Profil und mit `UCI_LimitStrength` = false spielt SiCE mit voller Stärke.

- **`UCI_LimitStrength` + `UCI_Elo`:** Die Elo setzt `NpsLimit`, `EvalBlur` und die Buchtiefe
  gemeinsam. Die Werte stammen aus der Tabelle *Eichung* unten, die an Partien gegen Stockfish mit
  begrenzter Stärke angepasst wurde. Zwischen zwei Zeilen wächst die Geschwindigkeit geometrisch und
  das Rauschen linear. Buchtiefe = NpsLimit · 256 / 100000 Halbzüge (über 100000 nps unbegrenzt).
  Vor der Berechnung der Geschwindigkeit wird die Elo zufällig um bis zu ±25 gestreut (wiederholbar
  mit `RandomSeed`). Solange die Begrenzung an ist, werden die Optionen `NpsLimit` und `EvalBlur`
  nicht benutzt. Das Setzen von `UCI_Elo` oder `UCI_LimitStrength` gibt die wirksamen Werte aus:
  `info string strength: elo <e> nps <n> blur <b> bookdepth <d>` (`elo full` ohne Begrenzung).
- **`SimulateThinkingTime`** (Standard an): Mit `UCI_LimitStrength` und Uhr (`wtime`/`btime`)
  verteilt SiCE seine Zeit wie ein menschlicher Gegner. Erzwungene Züge, Buchzüge und offensichtliche
  Wiederschläge kommen nach 10–30 % der geplanten Zeit (ein Wiederschlag, dessen Suche noch läuft,
  nach bis zu 60 %), andere Züge frühestens nach 50–100 %. Eine schwere Entscheidung, bei der der
  beste Zug ständig wechselt oder mehrere Züge fast gleich gut sind, dauert bis zu 75 % der geplanten
  Zeit länger, aber nie in Zeitnot oder über die harte Grenze hinaus. `stop` beendet das Warten
  sofort. Keine Wirkung bei voller Stärke, `movetime`, `depth`, `nodes` oder `infinite`, auch wenn
  zusätzlich eine Uhr angegeben ist.
- **Menschliche Fehler** (`HumanErrors`, Standard aus; `MoveError`, `BlunderError`,
  `BlunderPercent`): Schwächere Stufen sollen Stellungsideen übersehen und ab und zu einen Bock
  schießen, statt zufällig zu spielen. Mit `UCI_LimitStrength` und `HumanErrors`, unter 2200 Elo
  (b = 2200 − Elo):
  - *Wissensverlust:* Alle Bewertungsterme außer Material und Figuren-Feld-Tabellen werden auf
    100 − b · 60 / 1400 % skaliert (mindestens 40 %, z. B. 58 % bei 1200 Elo).
  - *Fehlerfenster:* `MoveError` = min(b / 14, 100) cp, `BlunderError` = min(b / 3, 450) cp,
    `BlunderPercent` = min(b / 100, 14) %. Für jeden Zug durchsucht SiCE mindestens 4 Varianten;
    jede bekommt einen zufälligen Fehler zwischen 0 und dem Fenster (`BlunderError` mit
    Wahrscheinlichkeit `BlunderPercent`, sonst `MoveError`), und gespielt wird die Variante mit der
    höchsten Summe. Ein schwächerer Zug wird also nur gespielt, wenn er im Fenster liegt; nie, wenn
    ein Matt auf dem Brett ist. Die Wahl ist mit `RandomSeed` wiederholbar.
  - *Zeitnot:* Mit Uhr (`wtime`/`btime`) und `HumanErrors` wachsen die Fehler, wenn die eigene Zeit
    von SiCE knapp wird. Unter einer Reserve von 30 s (Restzeit plus 10 Inkremente) steigt
    `MoveError` linear auf das Doppelte und `BlunderPercent` auf das Dreifache bei 0 s. Bei weniger
    als 30 Zügen bis zur nächsten Zeitkontrolle (`movestogo`) zählt die Restzeit 30 / `movestogo`
    mal. Ab 3 s Inkrement gibt es keine Zeitnot. In Zeitnot meldet SiCE
    `info string time trouble: moveerror <m> blunderpercent <p>`. Gemessen gegen dieselbe Stufe ohne
    diesen Effekt, beide Seiten die ganze Partie in voller Zeitnot (je 300 Partien): etwa −120 Elo
    bei 800, −115 bei 1200, −55 bei 1600 und −30 bei 2000 (jeweils ±35 bis ±40, der Wert bei 2000
    liegt also innerhalb der Fehlergrenze).
  `MoveError`, `BlunderError` und `BlunderPercent` über 0 ersetzen die Werte aus der Elo und wirken
  auch ohne `UCI_LimitStrength` (z. B. in einem Profil); Zeitnot ändert einen so gesetzten
  `MoveError` oder `BlunderPercent` nicht. Die Stärkezeile zeigt dann auch
  `knowledge <k> moveerror <m> blundererror <b> blunderpercent <p>`. `eval`, `bench`, `hint`, `why`,
  `train` und `montecarlo` nutzen immer die volle Bewertung. Die Eichung der Elo-Stufen gilt ohne
  `HumanErrors`; damit spielen die Stufen etwas schwächer.
- **`Adaptive Strength`** (Standard aus): Mit `UCI_LimitStrength` folgt die Stärke der Partie. Nach
  jedem eigenen berechneten Zug mit Uhr oder `movetime` senkt eine Bewertung über +150 cp die Elo um
  50, eine unter −150 cp hebt sie um 50, sonst geht die Elo 25 in Richtung `UCI_Elo` zurück. Die
  Änderung bleibt innerhalb von ±600 Elo (und 800–2800) und wird beim nächsten `go` gemeldet als
  `info string adaptive strength: score <cp> elo <elo> (offset <±n>)`. `ucinewgame` beginnt wieder
  bei `UCI_Elo`. Buchzüge, Analyse (`infinite`) und `depth`/`nodes`-Suchen zählen nicht.
- **`Adapt Between Games`** (Standard aus): Mit `UCI_LimitStrength` pendelt sich SiCE über mehrere
  Partien auf eine Stärke ein, die zu dir passt. Nach einer gewonnenen Partie ist die nächste 50 Elo
  schwächer, nach einer verlorenen 50 Elo stärker, nach einem Remis gleich (800–2800). Während einer
  Partie ändert sich die Stärke nicht. Sie steht in `StrengthFile` (eine Zeile: `UCI_Elo`, angepasste
  Elo, Partien) im Arbeitsverzeichnis und gehört zu dem `UCI_Elo`, das du gesetzt hast: Mit einem
  anderen `UCI_Elo` beginnt SiCE wieder dort. Zum Neuanfang lösche die Datei. Nach einer gezählten
  Partie meldet SiCE `strength between games: SiCE won, next game elo 1450 (UCI_Elo 1500, games 1)`.
  - Konsole: Matt, Remis und eine Aufgabe von SiCE zählen, aber nicht `force`, Vorgabepartien und
    Endspieltraining. XBoard: Es zählt das Ergebnis, das die Oberfläche sendet.
  - UCI: Die Oberfläche teilt SiCE das Ergebnis nicht mit. Bei `ucinewgame` oder `quit` entnimmt
    SiCE es seiner letzten Suche: Matt oder eine Bewertung von mindestens ±5,00. Sonst, und in
    Partien mit weniger als 5 Zügen von SiCE, ändert sich nichts. Ein Verlust durch Zeit oder eine
    Aufgabe in unklarer Stellung wird nicht erkannt.
  - Zusammen mit `Adaptive Strength` beginnt jede Partie bei der angepassten Elo und schwankt um sie.
  - Gib jedem SiCE ein eigenes `StrengthFile`, wenn mehrere gleichzeitig laufen.
- **`NpsLimit`:** begrenzt die Knoten pro Sekunde (ab Wurzeltiefe 2; die Suche läuft dann in einem
  Thread). Mit Uhr (`wtime`/`btime`) bricht SiCE dann auch mitten in einer Suchtiefe ab, wenn die
  geplante Zeit verbraucht ist, damit schwache Stufen ihre Uhr nicht verbrennen: Ohne Inkrement
  planen sie etwa 1/30 der Restzeit je Zug. Eine Grenze durch `UCI_Elo` bremst `go depth` und
  `go nodes` ohne Uhr nicht: Der Zug wäre derselbe, nur später. **`EvalBlur`:** addiert zur Bewertung eine wiederholbare
  Abweichung zwischen −EvalBlur/2 und +EvalBlur/2, abhängig von Stellung und Partie-Startwert
  (`RandomSeed`); `eval` zeigt sie.
- **`SearchSkill`** (0–10) schaltet Suchtechniken von oben her ab, wie in Rodent IV: unter 8 kein
  Reverse Futility Pruning, unter 7 keine Aspiration Windows, unter 6 kein Late Move Pruning, unter 5
  kein Futility- und SEE-Pruning, unter 4 kein Razoring, unter 3 keine Late Move Reductions, unter 2
  kein Nullzug, bei 0 auch keine Abschneidungen aus der Transpositionstabelle.
- **`Selectivity`** (Rodent-Standard 175) skaliert die Late Move Reductions; ruhige Züge, deren
  History-Wert mindestens (Selectivity − 100) % des Maximums erreicht, werden nie beschnitten oder
  verkürzt.
- **`SlowMover`** skaliert die Bedenkzeit, **`Contempt`** den Wert eines Remis. Bei weniger als 1,5
  Sekunden Restzeit plant SiCE kürzere Züge (bis zur halben normalen Zeit) und hält eine Reserve,
  damit es in Bullet-Partien nicht auf Zeit verliert.
- **`Skill Level`** (0–20, Standard 20 = aus) schwächt SiCE auf andere Weise als `UCI_Elo`: Es
  durchsucht mindestens 4 Varianten bis Tiefe 1 + Level und wählt dann eine zufällig aus, die
  besseren umso eher, je höher das Level (Formel von Stockfish 11). Die Fehler wirken natürlicher
  als mit `EvalBlur`; Matts werden nie vergeben. Es lässt sich mit `UCI_LimitStrength` kombinieren.
  Grober Anhaltspunkt aus Selbstspiel bei 6 s + 0,06 s: Level 18 ist etwa 380 Elo schwächer als
  volle Stärke, Level 10 verliert fast jede Partie dagegen.
- **`Taunting`** (Standard false): Nach jeder Suche kommentiert SiCE die Partie mit einer
  `info string`-Zeile, abhängig von seiner Bewertung, der Änderung seit seinem letzten Zug (ein
  großer Sprung gilt als Patzer) und davon, ob es schlägt. Reine Unterhaltung, am Spiel ändert sich
  nichts.
- **Wiederholungen:** Die Suche erkennt früh, wenn ein einziger Zug eine Stellung wiederholen kann,
  und bewertet eine erzwungene Wiederholung so ein paar Halbzüge früher als Remis. Eine Stellung, die
  zuvor erst einmal in der Partie vorkam, zählt noch nicht als Remis, weil der Gegner abweichen kann;
  das dritte Auftreten zählt.
- **`Variety`** (0–100 cp, Standard 0): Jeder Wurzelzug bekommt für die Suche einen zufälligen Bonus
  von bis zu `Variety` cp, sodass SiCE unter fast gleich guten Zügen variiert, auch nach dem Buch.
  Züge, die Material verlieren, werden nicht gewählt; die gezeigte Bewertung enthält den Bonus nicht.
  Mit `RandomSeed` wiederholbar. Nur mit `MultiPV` 1 und nicht im MCTS-Modus. 10–20 ist ein guter
  Bereich.
- **`Armageddon`:** `White Must Win` oder `Black Must Win` macht jedes Remis (Wiederholung,
  50-Züge-Regel, zu wenig Material, Patt) für die Seite, die gewinnen muss, −3000 cp wert und für die
  andere +3000 cp; `Contempt` wird dann ignoriert. `Off` (Standard) spielt normales Schach.
- **Gegner:** Mit `UCI_RatingAdv` oder einer Elo in `UCI_Opponent` (bei begrenzter Stärke mit
  `UCI_Elo` verglichen, sonst mit 2800) addiert SiCE je 10 Elo Vorsprung 1 cp Contempt, höchstens
  ±50 cp: Gegen schwächere Gegner meidet es Remis, gegen stärkere nimmt es sie eher an. Es meldet
  `info string opponent: rating advantage <a> contempt <±c>`.

Eichung (ohne die zufällige Streuung):

| Elo | NpsLimit | EvalBlur | Buchtiefe (Halbzüge) |
| --: | --: | --: | --: |
| 800 | 14 | 940 | 0 |
| 900 | 17 | 795 | 0 |
| 1000 | 20 | 650 | 0 |
| 1100 | 28 | 505 | 0 |
| 1200 | 38 | 360 | 0 |
| 1300 | 60 | 230 | 0 |
| 1400 | 96 | 100 | 0 |
| 1500 | 171 | 0 | 0 |
| 1600 | 2 800 | 0 | 7 |
| 1700 | 4 233 | 0 | 10 |
| 1800 | 6 400 | 0 | 16 |
| 1900 | 8 466 | 0 | 21 |
| 2000 | 11 200 | 0 | 28 |
| 2100 | 12 961 | 0 | 33 |
| 2200 | 15 000 | 0 | 38 |
| 2300 | 20 125 | 0 | 51 |
| 2400 | 27 000 | 0 | 69 |
| 2500 | 39 230 | 0 | 100 |
| 2600 | 57 000 | 0 | 145 |
| 2700 | 110 959 | 0 | unbegrenzt |
| 2800 | 216 000 | 0 | unbegrenzt |

Gemessen mit dieser Tabelle bei 10 s + 0,1 s, 200 Partien je Stufe gegen Stockfish 19 mit `UCI_Elo`
(Stufe 1200 gegen dessen niedrigste Stufe, 1320), bis 2000 mit Version 0.3.79, ab 2200 mit 0.3.81;
der 95-%-Fehler ist etwa ±50 Elo:

| Stufe | 1200 | 1400 | 1600 | 1800 | 2000 | 2200 | 2400 | 2600 | 2800 |
| -- | --: | --: | --: | --: | --: | --: | --: | --: | --: |
| Gemessen | 1242 | 1470 | 1593 | 1812 | 2024 | 2172 | 2369 | 2617 | 2784 |

Die Stufen unter 1200 wurden nicht selbst gemessen. Mit mehr Zeit je Zug spielen die
Stufen stärker als ihre Zahl, weil die Geschwindigkeit begrenzt ist, nicht die Knotenzahl je Zug.

### Die Elo-Stufen eichen

`tools/elo-calibration/elo_calibrate.py` misst, wie stark die `UCI_Elo`-Stufen wirklich spielen.
Es braucht Python 3 und fastchess oder cutechess-cli im `PATH` und lässt SiCE auf jeder Stufe gegen
Vergleichsengines mit bekannter Wertung spielen (zum Beispiel CCRL-Werte aus der Konkurrenzliste):

```sh
python3 tools/elo-calibration/elo_calibrate.py --sice build/sice \
    --opponent "Laser 1.7=/opt/engines/laser:3337" \
    --opponent "Texel 1.07=/opt/engines/texel:3186" \
    --levels 1200,1600,2000 --games 200 --tc 10+0.1 \
    --openings openings.epd --concurrency 4 --out calibration.md
```

- `--opponent "name=command:elo"` (mehrfach möglich): Vergleichsengine und ihre Wertung. Wähle
  Gegner nahe an den gemessenen Stufen; 0 % oder 100 % Punkte geben nur eine Schranke.
- `--levels`, `--games` (je Stufe und Gegner), `--tc`, `--openings` (`.epd` oder `.pgn`, jede
  Eröffnung mit beiden Farben), `--concurrency`, `--threads`, `--sice-option name=value`.
- `--runner auto|fastchess|cutechess`, `--workdir` (PGN-Dateien und Protokolle, Standard
  `elo-calibration/`), `--reuse` (fertige Matches behalten), `--dry-run` (nur die Befehle
  ausgeben), `--max-deviation` (Toleranz, Standard 200 wie in der Spezifikation).

Der Bericht nennt je Stufe die Partien, die Punkte, die gemessene Leistung (Maximum Likelihood über
alle Gegner) mit 95-%-Fehler, die Abweichung von der verlangten Elo und ob sie in der Toleranz
liegt; dann die Ergebnisse je Gegner und eine lineare Anpassung `measured = a · UCI_Elo + b` mit
einer Tabelle der `UCI_Elo`-Einstellung für eine gewünschte Stärke. SiCE selbst wird nicht geändert.

## Eröffnungsbuch

SiCE liest Polyglot-Bücher (`.bin`). Mit `OwnBook` = true fragt es vor jeder Suche zuerst
`GuideBookFile` und dann `MainBookFile` (auch `BookFile`); bei einem Treffer antwortet es sofort mit
`bestmove`, ohne zu suchen. Nicht benutzt bei `go infinite`, `go ponder`, `go mate`,
`go searchmoves` und im Chess960-Modus.

- **Auswahl:** zufällig, nach den Buchgewichten. `BookFilter` verwirft Züge, deren Gewicht unter
  diesem Prozentsatz des Gesamtgewichts liegt; `BookBestMove` = true spielt immer den schwersten Zug.
  Derselbe `RandomSeed` ergibt dieselbe Wahl.
- **Buchtiefe:** Bei begrenzter Stärke (oder einem `NpsLimit` von 1 bis 100000) wird das Buch nur
  bis zur Buchtiefe benutzt, NpsLimit · 256 / 100000 Halbzüge (siehe Eichtabelle oben). `BookDepth`
  (Halbzüge, 0 = keine Grenze) begrenzt sie in jedem Fall; die kleinere Grenze gilt.
- **Buchlernen:** Mit `BookLearning` = true merkt sich SiCE die Buchzüge, die es in einer Partie
  gespielt hat. Der Durchschnitt seiner ersten 6 Suchen nach dem Buch (mindestens 2, falls die
  Partie früher endet) bewertet diese Züge und wird in `BookLearnFile` gespeichert (Standard
  `sice.lrn` im Arbeitsverzeichnis). In späteren Partien wird das Gewicht eines bewerteten Zugs mit
  (100 + Durchschnitt) / 100 multipliziert, zwischen 10 % und 300 %: Eröffnungen, die gut liefen,
  werden öfter gespielt, schlechte seltener. Lösche die Datei, um alles zu vergessen.
- **Rodent-Optionen:** `UseBook` = false schaltet das Buch ebenfalls ab (Profile können es setzen);
  `VerboseBook` = true gibt alle Buchzüge der Stellung mit Gewicht und Anteil aus als
  `info string book main: e2e4 120 (60%) d2d4 80 (40%)`. `UCI_AnalyseMode` schaltet das Buch auch ab.
- **Suchpfad:** der Name wie angegeben (absolut oder relativ zum Arbeitsverzeichnis), dann
  `books/<name>` und `<name>` neben dem SiCE-Programm.
- **Fehlende Datei:** `info string error: book not found: <name>`; SiCE spielt ohne dieses Buch.
  Buchpfade aus Persönlichkeitsprofilen, die es nicht gibt, werden stillschweigend übergangen.
- **Leere oder beschädigte Datei:** `info string error: book is empty: <name>` oder
  `info string error: book is damaged: <name>`; SiCE spielt ohne dieses Buch. Ein Buch gilt als
  beschädigt, wenn seine Größe kein Vielfaches von 16 Byte ist oder die Einträge nicht nach
  Schlüssel sortiert sind, zum Beispiel nach einem abgebrochenen Download oder wenn die Datei kein
  Polyglot-Buch ist.

### Das Buch im Konsolenmodus prüfen

`book` listet die Züge der aktuellen Stellung, zuerst aus `GuideBookFile`, dann aus `MainBookFile`,
die schwersten zuerst. Es funktioniert auch, wenn `OwnBook` aus ist:

```
setoption name MainBookFile value mybook.bin
book
Main book: mybook.bin
  e4      e2e4   weight   120   60%
  d4      d2d4   weight    80   40%
SiCE does not use the book here: OwnBook is off
```

- Die Gewichte sind die der Datei, vor `BookFilter` und `BookLearning`. Ein Zug in der Liste kann
  also einer sein, den SiCE nie spielt, etwa mit einem Anteil unter `BookFilter`.
- SiCE spielt zuerst aus dem Führungsbuch; das Hauptbuch zählt nur, wenn das Führungsbuch keinen
  brauchbaren Zug hat.
- Die letzte Zeile erscheint nur, wenn SiCE das Buch in dieser Stellung nicht fragen würde, und
  nennt den Grund (`OwnBook`, `UseBook`, `UCI_AnalyseMode`, Chess960, `BookDepth` oder die
  begrenzte Stärke).
- `no moves for this position`: Die Stellung steht nicht in diesem Buch. Ganz ohne Buch:
  `No book open. Set one with: …`.

### Ein Buch aus PGN bauen

`makebook <pgn> <bin> [plies <n>] [min <n>] [side white|black|both] [player <name>]` (UCI-Modus,
Konsolenmodus oder `sice makebook …` auf der Kommandozeile) baut aus den Hauptvarianten der Partien
einer PGN-Datei ein Polyglot-Buch, zum Beispiel dein eigenes Persönlichkeitsbuch:

```
sice makebook games.pgn books/mybook.bin plies 24 min 5 side white
```

- `plies` (Standard 30): wie viele Halbzüge jeder Partie ins Buch kommen.
- `min` (Standard 3): So viele Partien braucht ein Zug mindestens, um behalten zu werden.
- `side` (Standard `both`): nur die Züge von Weiß oder nur die von Schwarz, z. B. für ein
  Repertoirebuch.
- `player` (Standard alle Spieler): nur die Züge dieses Spielers, mit dem Namen geschrieben wie
  unter [Stil eines Spielers](#stil-eines-spielers) erklärt. Das Buch enthält dann, womit der
  Spieler gepunktet hat, sodass SiCE die Eröffnungen deines nächsten Gegners gegen dich spielen
  kann: `sice makebook games.pgn books/opponent.bin min 1 player Carlsen, Magnus`. Zusammen mit
  `side` erfasst es nur die Partien mit dieser Farbe. Partien ohne den Spieler zählen als
  übersprungen.
- **Gewichte:** Jede Partie gibt dem gespielten Zug 2 Punkte für einen Sieg und 1 für ein Remis der
  Seite, die ihn gespielt hat, nichts für eine Niederlage. Züge, die nie punkteten, fallen weg. Ist
  ein Gewicht größer als 65535, werden alle Gewichte im Verhältnis verkleinert.
- Partien ohne Ergebnis (`*`), Chess960-Partien und Partien mit Chess960-Anfangsstellung werden
  übersprungen. Ein illegaler oder unlesbarer Zug beendet die Partie an dieser Stelle; die Züge davor
  zählen.
- SiCE meldet `info string makebook: games … used … skipped … bad moves … positions …` und
  `info string makebook: wrote <bin> entries … positions … time … ms` oder
  `info string error: makebook: …`. Eine vorhandene Datei wird überschrieben.

## Endspiel-Tablebases (Syzygy)

`setoption name SyzygyPath value <folders>` lädt Syzygy-Tabellen (`.rtbw` WDL und `.rtbz` DTZ, bis
zu 7 Steine) über Fathom. Mehrere Ordner werden durch `:` (macOS, Linux) oder `;` (Windows)
getrennt. SiCE antwortet `info string syzygy: <n> tables, max <k> pieces` oder
`info string error: no Syzygy tables found in <folders>` (Tablebases aus).
`<empty>` schaltet die Tablebases ab.

- **In der Suche** ersetzen die WDL-Tabellen die Bewertung von Stellungen mit höchstens k Steinen,
  direkt nach einem Schlag- oder Bauernzug und ohne Rochaderechte.
- **An der Wurzel** behalten die DTZ-Tabellen nur die Züge, die unter der 50-Züge-Regel das beste
  Ergebnis wahren; die Suche wählt dann unter ihnen. Eine gewonnene Wurzelstellung wird als
  `score cp 19999` gezeigt (verloren: `-19999`), sofern die Suche kein Matt findet.
- `tbhits` zählt die Tablebase-Abfragen, auch die der eingebauten Bitbases.
- **Die Abfragen steuern** (nützlich bei langsamen Laufwerken): `SyzygyProbeLimit` begrenzt die
  Steinzahl (z. B. 5, um von einem 6-Steine-Satz nur die 5-Steine-Tabellen zu nutzen).
  `SyzygyProbeDepth` lässt die Suche Stellungen mit so vielen Steinen wie die größte nutzbare
  Tabelle erst ab dieser Resttiefe abfragen; kleinere Endspiele werden immer abgefragt. Für Tabellen
  auf einer Festplatte setze `SyzygyProbeDepth` auf 8: Komodo nennt das „Smart Syzygy“. Die vielen
  Abfragen in geringer Tiefe gehen dann nur an die kleineren Tabellen, die klein genug sind, um im
  Speicher zu bleiben, und die großen werden viel seltener gelesen. 100 hält sie fast ganz aus der
  Suche heraus. Auf einer SSD behalte den Standard 1. Die Wurzel wird immer abgefragt.
  `Syzygy50MoveRule` aus behandelt Gewinne, die mehr als 50 Züge brauchen (cursed wins), als Gewinne,
  für Partien ohne 50-Züge-Regel.
- **Schwindelmodus** (`Swindle` = true): Ist die Wurzelstellung ein Tablebase-Remis, spielt SiCE
  weiter nur Züge, die das Remis halten, wählt unter ihnen aber durch eine normale Suche ohne
  Tablebases und Bitbases unterhalb der Wurzel und behält so die Stellung, die für den Gegner am
  schwersten ist, statt des ersten Remiszugs. In verlorener Stellung spielt es nur die Züge mit dem
  längsten Weg zur Niederlage (größtes DTZ) und wählt unter ihnen ebenso. Die gemeldete Bewertung
  bleibt das Tablebase-Ergebnis. Nicht aktiv bei `go infinite` oder `UCI_AnalyseMode`.

### Eingebaute Bitbases

Auch ohne Syzygy-Dateien kennt SiCE das Ergebnis jeder Stellung mit bis zu 4 Steinen (Könige
mitgezählt), zum Beispiel KPK, KRKP, KQKR oder KPKP. Option `Bitbases` (Standard an):

- Die Tabellen werden nicht als Dateien mitgeliefert. Sobald eine Partie höchstens 6 Steine
  erreicht, berechnet SiCE in einem Hintergrundthread die Tabellen, die durch Schlagen und Umwandeln
  erreichbar sind (etwa 0,1 s für 3 Steine, einige Sekunden bis etwa eine Minute für 4 Steine mit
  Bauern, je 2 bis 4 MB). Die Suche nutzt jede Tabelle, sobald sie fertig ist; die ersten Züge eines
  solchen Endspiels können sich daher zwischen Läufen unterscheiden. `Bitbases` aus macht die Suche
  vollständig wiederholbar.
- **In der Suche** beendet ein bekanntes Remis die Variante mit der Remisbewertung. Ein bekannter
  Gewinn oder Verlust addiert ±1000 cp zur Bewertung, sodass die Bewertung weiter zum Matt oder zur
  Verwertung führt.
- Syzygy-Tabellen haben Vorrang, wo sie antworten. Die Bitbases ignorieren die 50-Züge-Regel (kein
  4-Steine-Gewinn braucht mehr als 50 Züge) sowie Stellungen mit Rochaderechten oder
  En-passant-Feld. `bench` benutzt sie nicht.

## Große Rechner: große Speicherseiten und NUMA

- **`Large Pages`** (Standard an): Die Hashtabelle verlangt große Speicherseiten, was
  Adressübersetzung spart und große Tabellen schneller macht (in einem Test unter Linux etwa 15–20 %
  mehr Knoten pro Sekunde mit 1 GB Hash). Linux nutzt Transparent Huge Pages (sofern nicht auf
  `never` gestellt); Windows braucht für den Benutzer das Recht „Sperren von Seiten im Speicher“
  (Lokale Sicherheitsrichtlinie), sonst werden normale Seiten benutzt; macOS nutzt normale Seiten.
  Nach dem Setzen der Option meldet SiCE `info string large pages: on|off`.
- **`NumaPolicy`** (Standard `auto`): Auf Rechnern mit mehreren NUMA-Knoten (Server mit mehreren
  Sockeln, manche großen AMD-Prozessoren) wird jeder Suchthread reihum an einen Knoten gebunden, und
  die Hashtabelle wird von den gebundenen Threads geleert, damit sich ihr Speicher über die Knoten
  verteilt. Bei einem Knoten (normale Desktops, alle Macs) ändert sich nichts. `none` schaltet die
  Bindung ab. SiCE meldet `info string numa: <n> node(s), binding on|off`.

## Stellungslernen

Mit `PositionLearning` = true lernt SiCE über Partien hinweg aus seinen Fehlern, wie das
Stellungslernen von Crafty. Nach jeder eigenen Partiesuche (mit Uhr oder `movetime`, bei voller
Stärke, nicht in der Analyse) vergleicht es die Bewertung mit der seiner vorigen Suche. Fiel sie um
mindestens `PositionLearnMargin` cp (Standard 50), hat die neue Suche ein Problem gefunden, das die
frühere übersah: SiCE speichert die Stellung mit dem Suchergebnis (bester Zug, Bewertung, Tiefe) in
`PositionLearnFile` (Standard `sice-positions.lrn` im Arbeitsverzeichnis) und meldet
`info string position learning: score fell from <a> to <b>, position saved (<n> learned)`.

Vor jeder Suche werden die gelernten Stellungen in die Hashtabelle geladen. Erreicht SiCE später
eine Stellung, von der aus die gelernte erreichbar ist, kennt die Suche schon das tiefere Ergebnis
und läuft nicht wieder in dieselbe Variante, was vor allem gegen Gegner mit festem Repertoire hilft.
Die Datei fasst höchstens 100 000 Stellungen, eine je Zeile (`<key> <move> <score> <depth>`); lösche
sie, um alles zu vergessen. Matt- und Tablebase-Bewertungen werden nicht gelernt.

## Dauerhafte Hashtabelle

Für lange Analysen und Fernpartien lässt sich die Hashtabelle auf der Platte aufbewahren:
`setoption name Hash File value <file>`, nach der Analyse `setoption name Save Hash to File` und
später `setoption name Load Hash from File`, um dort weiterzumachen. Die Datei ist so groß wie die
Hashtabelle (`Hash` MB); beim Laden wird diese Größe übernommen. SiCE antwortet
`info string hash saved: …` / `info string hash loaded: …` oder mit `info string error: …`.
`Never Clear Hash` behält die Tabelle über `ucinewgame` hinweg. Eine Hashdatei passt nur zu
SiCE-Builds auf Rechnern mit derselben Byte-Reihenfolge; andere Dateien werden abgelehnt.

## Monte-Carlo-Baumsuche

`setoption name Use MCTS value true` ersetzt die Alpha-Beta-Suche durch eine Monte-Carlo-Baumsuche
(UCT). Sie spielt anders und liefert mit `MultiPV` günstig zusätzliche Varianten, ist aber deutlich
schwächer als die normale Suche; nutze sie zur Analyse oder zur Abwechslung, nicht für höchste
Stärke.

- Nur der Hauptthread sucht; `Threads` hat in diesem Modus keine Wirkung.
- Jede neue Stellung im Baum wird durch eine Ruhesuche bewertet. Im Baum gefundene Matts sind
  bewiesen und werden als `score mate` gezeigt. Gespielt wird der am häufigsten besuchte Zug.
- `MCTS Explore` stellt ein, wie breit der Baum wächst (Standard 4 = 0,04, am besten in Partien).
  Niedrige Werte können Opfer übersehen; für taktische Analyse probiere 25 bis 50. `MCTS Hash` ist
  der Speicher für den Baum; ist er voll, läuft die Suche weiter, ohne den Baum zu vergrößern.
- `go depth N` endet, wenn die Hauptvariante N Halbzüge lang ist. `info depth` ist die Länge der
  Hauptvariante, `seldepth` der tiefste Punkt des Baums. Ausgaben kommen etwa einmal pro Sekunde.

## Mattlöser

`go mate <n>` fragt: Kann die Seite am Zug in höchstens n Zügen Matt erzwingen? Eine
Beweiszahlensuche beantwortet das. Sie ist für Schachprobleme gemacht und beweist ihre Antwort gegen
jede Verteidigung:

```
position fen kbK5/pp6/1P6/8/8/8/8/R7 w - - 0 1
go mate 2
info depth 3 seldepth 3 multipv 1 score mate 2 nodes 128 … pv a1a6 b7a6 b6b7
bestmove a1a6 ponder b7a6
```

- Die Grenze wächst Zug um Zug, sodass SiCE normalerweise das kürzeste Matt findet. Dauert das
  lange, versucht es auch gleich das volle n; ein so gefundenes Matt ist vielleicht nicht das
  kürzeste, und SiCE sagt es: `info string a shorter mate is not excluded, no mate in 3`.
- `info string no mate in <n>` heißt, es ist bewiesen, dass es kein Matt in n oder weniger Zügen
  gibt. SiCE beendet die Suche dann mit dem Zug einer normalen Suche bis Tiefe 8, die zuerst läuft.
- Ruhige Stellungen mit vielen Figuren dauern ab etwa n = 5 lange. `movetime`, `nodes`, die Uhr oder
  `stop` beenden die Suche; dann sagt `info string mate search stopped, no mate in <k>`, wie weit der
  Beweis kam. `depth <d>` begrenzt das Matt auf d Halbzüge.
- Mit `MultiPV` über 1 sucht SiCE nach weiteren ersten Zügen, die ebenfalls in höchstens n
  mattsetzen (Nebenlösungen). Um nur bestimmte erste Züge zu prüfen, ergänze `searchmoves`.
- Die Suche läuft in einem Thread (`Threads` hat keine Wirkung) und ignoriert das Eröffnungsbuch,
  Syzygy an der Wurzel, `Use MCTS` und alle Stärkebegrenzungen. Die 50-Züge-Regel und Stellungen,
  die schon zweimal in der Partie vorkamen, zählen als Remis.
- Ihre Tabelle belegt zusätzlich bis zur Größe von `Hash`, mindestens 64 MB, nur während sie läuft.

## Online-Dienste (optional)

Nur in Builds mit `cmake -DSICE_ONLINE=ON` (braucht libcurl; der Standard-Build enthält keinen
Netzwerkcode und zeigt diese Optionen nicht). Alle drei Optionen sind standardmäßig aus; dann öffnet
SiCE nie eine Netzwerkverbindung.

- **Wann SiCE fragt:** nur für einen Partiezug (`go` mit Uhr oder `movetime`), nicht bei `go depth`,
  `nodes`, `mate`, `searchmoves`, `infinite` oder `ponder`, nicht mit `MultiPV` > 1, nicht in
  Chess960 und nicht mit weniger als 5 s auf der eigenen Uhr.
- **Reihenfolge:** lokales Buch, dann `OnlineSyzygy`, dann `OnlineBook`, dann die normale Suche.
- **`OnlineSyzygy`** fragt `tablebase.lichess.ovh` für Stellungen mit höchstens 7 Steinen, ohne
  Rochaderechte und mit mehr Steinen, als die lokalen Syzygy-Tabellen abdecken. SiCE spielt den
  besten Zug und meldet `info string online syzygy: <result> dtz <n>`.
- **`OnlineBook`** fragt chessdb.cn (`querybest`) bis zur Zugnummer `OnlineBookLimit` und meldet
  `info string online book: <move>`. Nach der ersten Stellung ohne Antwort fragt SiCE bis zum
  nächsten `ucinewgame` nicht mehr.
- **Fehler:** Jede Anfrage wartet höchstens 1 s. Bei einem Fehler, Zeitüberschreitung oder illegaler
  Antwort sucht SiCE normal; die Wartezeit geht von seiner Uhr ab. Anfragen werden einzeln gesendet;
  nach einer Antwort HTTP 429 (zu viele Anfragen) wird der Dienst 60 s nicht gefragt.
- **Testen:** Die Umgebungsvariablen `SICE_CHESSDB_URL` und `SICE_LICHESS_TB_URL` ersetzen die
  Adressen der Dienste, etwa durch einen lokalen Testserver.
- **Nutzungsbedingungen:** Lichess erlaubt die API-Nutzung in eigenen Programmen in vernünftigem
  Rahmen (eine Anfrage zur Zeit, eine Minute Pause nach HTTP 429). chessdb.cn veröffentlicht keine
  Bedingungen; bitte nutze den Dienst rücksichtsvoll.

## Persönlichkeitsprofile

`setoption name PersonalityFile value <file>` lädt ein Rodent-IV-Persönlichkeitsprofil unverändert.
Ein Profil ist eine Textdatei mit je einem `setoption name <Name> value <Value>` pro Zeile; leere
Zeilen und Zeilen, die mit `;` oder `#` beginnen, werden ignoriert. Im Konsolenmodus nimm
`profile <file>`.

- **Suchpfad:** ein absoluter Pfad; sonst relativ zum Arbeitsverzeichnis; sonst im Ordner
  `profiles/` neben dem SiCE-Programm.
- **Die Gegner im Steckbrief:** Zu jedem der 40 Profile gibt es ein kurzes Porträt mit seinem Stil
  in Zahlen in der
  [Dokumentation](https://silitho.github.io/SiCE/de/docs.html#opponent-profiles) und im
  [Wiki](https://github.com/silitho/SiCE/wiki/Gegner-Steckbriefe).
- **Zuerst zurücksetzen:** Bevor ein Profil geladen wird, gehen alle Profiloptionen auf ihre
  Standardwerte zurück: die Bewertungsparameter und `UCI_LimitStrength`, `UCI_Elo`, `NpsLimit`,
  `EvalBlur`, `SearchSkill`, `Selectivity`, `SlowMover`, `Contempt`, `BookFilter`, `MainBookFile`,
  `GuideBookFile`, `UseBook`, `HumanErrors`, `MoveError`, `BlunderError`, `BlunderPercent`. Spätere
  Zeilen haben Vorrang; ein `setoption` nach dem Profil überschreibt den Wert des Profils.
- **Auswahlliste:** Die Option `Personality` listet die Profile, gelesen beim Start von SiCE. Die
  Wahl eines Eintrags lädt es wie `PersonalityFile`; `<none>` ändert nichts. Gibt es
  `profiles/basic.ini` (Rodents Liste der Persönlichkeits-Sets, mit SiCE ausgeliefert), zeigt die
  Liste die Namen des aktiven Sets (`USE_PERSONALITY_SET_NO`, ab 0 gezählt; Sets `all`, `distinct`,
  `famous`); ohne sie alle `*.txt`-Dateien in `profiles/` nach Dateinamen. Entferne in `basic.ini`
  das `;` vor `GUI_PERSONALITYSET`, um die Option `PersonalitySet` zu bekommen, die das Set
  umschaltet; die Oberfläche muss die Optionen neu lesen (Engine neu starten), um die neue Liste zu
  zeigen. Andere Rodent-Anweisungen in `basic.ini` werden ignoriert.
- **Anti-Mensch-Profil:** `profiles/antihuman.txt` (`Personality` = `Antihuman`) ist das eigene
  Profil von SiCE für Partien gegen Menschen. Es steuert offene, taktische Stellungen mit vielen
  Figuren an: Contempt 15, es behält Dame und Türme (`KeepQueen` 15, `KeepRook` 6) und bewertet
  Angriff, Beweglichkeit, Figurendruck und offene Linien etwas höher. Im Selbstspiel bei Tiefe 6
  (`fingerprint antihuman games 40`) remisiert es halb so oft wie die Standardwerte (10 % statt
  20 %), tauscht weniger und opfert mehr. Gegen Engines ist es nicht stärker: 300 Partien gegen die
  Standardwerte ergaben −21 ± 30 Elo.
- **Endspiel-Profil:** `profiles/endgame.txt` (`Personality` = `Endgame`) sucht Abtausch und
  Vereinfachung: negative Behalte-Werte (`KeepQueen` −120, `KeepRook` −40, `KeepKnight` und
  `KeepBishop` −25), weniger Königsangriff und mehr Gewicht auf Freibauern. In 240 Testpartien gegen
  die Standardwerte (4000 Knoten je Zug) waren die Damen in 83 % der Partien bis Zug 30 vom Brett,
  mit den Standardwerten oder `rubinstein` etwa in der Hälfte. Der Abtausch kostet Stärke:
  −81 ± 38 Elo in diesen Partien. Ein guter Sparringspartner zum Üben von Endspielen.
- **Swindler-Profil:** `profiles/swindler.txt` (`Personality` = `Swindler`) sucht spekulative
  Verwicklungen: Contempt 40, es behält seine Figuren (`KeepQueen` 40, `KeepRook` 10), zählt Material
  geringer (`Material` 88) und bewertet Königsangriff, Bauernsturm und Aktivität höher. Im
  Selbstspiel (`fingerprint swindler games 100`) opfert es öfter als die Standardwerte (4,2 statt 2,6
  je 100 Halbzüge), tauscht weniger (4,5 statt 6,3) und remisiert seltener (11 % statt 19 %). Gegen
  die Standardwerte erzielte es −29 ± 41 Elo in 240 Partien. Das Profil ist unabhängig von der
  Option `Swindle`, die nur bei Tablebase-Remis und -Verlust wirkt.
- **Unbekannte Optionen** (zum Beispiel `RiskyDepth`) werden stillschweigend ignoriert;
  `Personality` und `PersonalityFile` innerhalb eines Profils werden ebenfalls ignoriert (keine
  verschachtelten Profile).
- **Fehlerhafte Zeilen** werden mit `info string warning: <file> line <n>: …` übersprungen (zum
  Beispiel eine Zeile ohne Wert). Der Rest des Profils wird trotzdem geladen.
- **Fehlende Datei:** `info string error: personality file not found: <file>`; nichts ändert sich.
- `setoption name PersonalityFile value <empty>` setzt alle Profiloptionen auf ihre Standardwerte
  zurück (volle Stärke).
- **Ein Profil prüfen:** `checkprofile <file>` (UCI, Konsole oder `sice checkprofile <file>`) liest
  ein Profil, ohne es zu laden, und meldet jedes Problem als `info string checkprofile: line <n>: …`:
  unbekannte Optionen mit dem nächsten gültigen Namen
  (`unknown option PawnShieldd (did you mean PawnShield?)`), Werte außerhalb des Bereichs oder
  ungültig, fehlende Werte, doppelt gesetzte Optionen und unlesbare Zeilen. Am Ende steht
  `info string checkprofile: no problems` oder `… <n> problems`. Das Laden eines Profils arbeitet
  wie oben beschrieben; unbekannte Optionen wie Rodents `RiskyDepth` werden hier gemeldet, schaden
  aber nicht.
- **Stil-Fingerabdruck:** `fingerprint <profile> [games <n>] [depth <n>] [seed <n>]` (UCI, Konsole
  oder `sice fingerprint <profile>`) zeigt, ob ein Profil wirklich anders spielt. SiCE spielt `games`
  Partien gegen sich selbst (Standard 20) bei fester `depth` (Standard 6) aus zufälligen Eröffnungen
  von sechs Halbzügen (`seed`, Standard 1), einmal mit den Standardeinstellungen und einmal mit dem
  Profil auf beiden Seiten, und stellt die Zahlen nebeneinander: mittlere Partielänge, Remisquote,
  Schlagzüge, Abtausche (Wiederschläge), Schachgebote, Bauernsturmzüge (Bauernvorstöße in die
  gegnerische Hälfte neben dem gegnerischen König) und Opfer (Züge, die nach statischem Abtausch
  Material verlieren) je 100 Halbzüge, wie oft und in welchem Zug die Seiten rochierten. Die letzten
  fünf Zeilen messen die Aggressivität nach den Definitionen des EAS-Werkzeugs (Engine
  Aggressiveness Statistics) von Stefan Pohl:
  - *Wins with a sacrifice:* Anteil der gewonnenen Partien, in denen der Sieger mindestens 8
    Halbzüge lang um 1 Bauerneinheit oder mehr im Materialrückstand war (Bauer 1, Springer und
    Läufer 3, Turm 5, Dame 9). Fehlen nur Bauern, braucht es zwei Bauern oder einen Bauern für 12
    Halbzüge.
  - *Early sacs:* Anteil dieser Opfer, die früh in der Partie gebracht wurden.
  - *Short wins:* Anteil der gewonnenen Partien, die mindestens 15 Züge kürzer als der Schnitt waren.
  - *Bad draws:* Anteil der Remis, aus Sicht jeder Seite, die vor dem Endspiel endeten oder nachdem
    die Seite Material gewonnen hatte. Remis, in denen die Seite selbst zurücklag, gelten nicht als
    schlecht.
  - *Average length of won games* in Zügen.

  Die Grenzen für früh und kurz folgen aus der mittleren Länge aller gewonnenen Partien beider Läufe
  und stehen in der Tabelle. `-` heißt, es gab keine Partie zu zählen. Nimm für diese Zeilen
  mindestens 100 Partien: Bei 20 beruhen sie auf wenigen Siegen und Remis. SiCE beendet klar
  entschiedene Partien früh, vergleiche die Werte also nur mit anderen `fingerprint`-Läufen, nicht
  mit veröffentlichten EAS-Listen. `<profile>` ist eine Datei oder ein Name aus `profiles/` mit oder
  ohne `.txt`. Das zuvor aktive Profil wird danach wiederhergestellt. Fortschrittszeilen
  `info string fingerprint: <profile> game <n>/<games>`. Beispiel: `sice fingerprint tal games 40`.

### Stil eines Spielers

`playerstyle <pgn> <player> [positions <n>] [depth <n>]` (UCI, Konsole oder `sice playerstyle …`)
hilft dir, dich auf einen Gegner vorzubereiten. Es misst, wie ein Spieler in den Partien einer
PGN-Datei spielt, und nennt die Persönlichkeitsprofile, die ihm am nächsten kommen:

```
sice playerstyle games.pgn "Carlsen, Magnus"
```

- **Name:** Groß- und Kleinschreibung, Satzzeichen und Reihenfolge der Wörter sind egal, aber jedes
  Wort muss im Namen der PGN-Datei vorkommen. Eine Initiale steht für das ganze Wort: `Carlsen, M`
  findet `Carlsen, Magnus` und umgekehrt. Die Zeile `Player:` listet die gefundenen Schreibweisen,
  sodass du sofort siehst, ob Partien eines zweiten Spielers dazugeraten sind.
- **Stilkennzahlen:** die Zeilen von `fingerprint`, einmal für den Spieler und einmal für die Gegner
  in denselben Partien. Die Quoten zählen je 100 eigene Züge.
- **Ähnliche Profile:** SiCE nimmt bis zu `positions` Stellungen (Standard 1000) gleichmäßig aus den
  Partien, nach Zug 8 und nur dort, wo der Spieler eine Wahl hatte. Jedes Profil in `profiles/`
  durchsucht sie bei fester `depth` (Standard 5). Die Liste zeigt die fünf Profile, die am häufigsten
  den Zug des Spielers wählen, und zum Vergleich den Durchschnitt aller Profile. `positions 0`
  überspringt diesen Teil. Zahlen außerhalb der erlaubten Bereiche (`positions` 0–100000, `depth`
  1–20), auch negative, werden auf den nächsten erlaubten Wert gesetzt.
- **Wie sicher ist das?** Profile stimmen in den meisten Stellungen überein, daher liegen die Werte
  dicht beieinander. Die letzte Zeile sagt, über wie viele Profile der Vorsprung des ersten Zufall
  sein kann. In einem Test mit acht Profilen, die je 24 Partien spielten (800 Stellungen), kam das
  richtige Profil dreimal von acht auf Platz eins und fünfmal unter die ersten zwei; Marshall landete
  in der Mitte der Liste. Lies das Ergebnis also als Hinweis und nimm so viele Partien, wie du
  kannst. Bei menschlichen Spielern zeigt die Liste vor allem, welche Profile gut spielen: In 17 470
  Stellungen aus Partien von Tal wählte das Profil `tal` seinen Zug in 35,0 %, die Standardwerte in
  38,0 %. Von den Profilen `tal`, `petrosian`, `karpov` und `kasparov` kam bei allen vier Spielern
  `karpov` auf Platz eins.
- Partien ohne Ergebnis, Chess960-Partien und Partien einer anderen Variante werden übersprungen.
  Das zuvor aktive Profil wird danach wiederhergestellt; die Hashtabelle wird geleert.

Zum Üben lade das Profil (`setoption name PersonalityFile value …`) zusammen mit einem Buch aus den
Eröffnungen des Spielers (`makebook … player …`).

## Bewertungsparameter (Namen von Rodent IV)

Neben den Optionen oben listet `uci` die Bewertungsparameter von Rodent IV unter ihren
ursprünglichen Namen. Die Standardwerte sind die Werte von Rodent nach Texel-Tuning an
Selbstspielpartien von SiCE (Version 0.3.23) und einer Anpassung an Bewertungen von Stockfish
(Version 0.3.68). Sie lassen sich mit `setoption` und durch Persönlichkeitsprofile setzen. Bei den
Namen ist Groß- und Kleinschreibung egal.

| Gruppe | Optionen |
| :-- | :-- |
| Figurenwerte | `PawnValueMg`, `PawnValueEg`, `KnightValueMg`, `KnightValueEg`, `BishopValueMg`, `BishopValueEg`, `RookValueMg`, `RookValueEg`, `QueenValueMg`, `QueenValueEg` (Standard 67/126, 500/378, 528/410, 487/716, 1114/1103) |
| Materialkorrekturen | `BishopPairMg`, `BishopPairEg`, `KnightPair`, `RookPair`, `MinorVsQueen`, `ExchangeImbalance`, `KnightLikesClosed`, `RookLikesOpen`, `Material` (Gewicht in %) |
| Figuren behalten (nur eigene Seite) | `KeepPawn`, `KeepKnight`, `KeepBishop`, `KeepRook`, `KeepQueen` |
| Figuren-Feld-Tabellen | `PrimaryPstStyle`, `SecondaryPstStyle` (0–4), `PrimaryPstWeight`, `SecondaryPstWeight` |
| Königssicherheit und Beweglichkeit | `OwnAttack`, `OppAttack`, `OwnMobility`, `OppMobility`, `FlatMobility`, `KingTropism`, `PawnShield`, `PawnStorm`, `PawnChains` |
| Bauern | `DoubledPawnMg`, `DoubledPawnEg`, `IsolatedPawnMg`, `IsolatedPawnEg`, `IsolatedOnOpenMg`, `BackwardPawnMg`, `BackwardPawnEg`, `BackwardOnOpenMg`, `PawnMass`, `PassedPawns` |
| Drohungen und Raum | `PiecePressure` (hängende und angegriffene Figuren, nur der von Rodent übernommene Teil), `Space` (zentrale Felder, Standard 0) |
| Figuren und Muster | `Lines` (Türme auf offenen Linien und der 7. Reihe), `Outposts`, `FianchBase`, `FianchKing`, `ReturningB`, `blockedcpawn` |
| Gespeichert, ohne Wirkung | `PawnStructure` (auch in Rodent IV unbenutzt) |

`Dynamism` ist ein einzelner Stilregler nach dem Vorbild von Komodo und kein Rodent-Parameter. Er
skaliert vier Terme der Bewertung gemeinsam: Beweglichkeit, Königssicherheit, Drohungen und Raum.
Material, Figuren-Feld-Tabellen, Bauernstruktur, Freibauern und Endspielwissen behalten ihr Gewicht.
100 lässt die Bewertung unverändert, 200 verdoppelt diese Terme und 0 schaltet sie ab. Er wirkt
zusätzlich zu den Gewichten in der Tabelle und kann so auch ein Profil schärfer oder ruhiger machen;
setze ihn nach dem Laden des Profils, denn das Laden stellt ihn auf 100 zurück, sofern das Profil
keine eigene Zeile `Dynamism` enthält. `eval` zeigt die skalierten Werte. Der Standardwert ist
getunt; andere Werte sind für den Stil gedacht, nicht für die Stärke.

„Own“ und „Opp“ beziehen sich auf die Seite, die SiCE spielt (die Seite am Zug beim Start der Suche;
bei `eval` die Seite am Zug). Die Kurzformen `PawnValue`, `KnightValue`, `BishopValue`, `RookValue`
und `QueenValue` setzen den Mg- und den Eg-Wert zugleich; sie werden angenommen, aber nicht
aufgelistet. Die internen Rodent-Namen (zum Beispiel `N_ATT1`, `PMG5`, `P_SH_2`) werden zum Tunen
ebenfalls angenommen.

### Der Befehl `eval`

`eval` gibt je Term eine Zeile mit dem Mittelspielwert (Mg), dem Endspielwert (Eg) und dem nach
Partiephase gemischten Wert aus, dann die Summe, die Phase (24 = alle Figuren auf dem Brett,
0 = Bauernendspiel), die benutzten Figurenwerte und die Bewertung aus Sicht von Weiß und aus Sicht
der Seite am Zug. Alle Termwerte sind aus Sicht von Weiß. Mit `EvalBlur` (oder begrenzter Stärke)
zeigt eine zusätzliche Zeile `EvalBlur offset: <n>` das in den beiden Bewertungen enthaltene
Rauschen. In remisträchtigen Endspielen (ungleichfarbige Läufer, Turmendspiele ohne Bauern oder mit
einem Doppelbauern gegen keinen Bauern, falscher Läufer und Ähnliches) wird die Summe der Terme
verkleinert; eine Zeile `Draw scale: <n>/64` vor der Summe zeigt den Faktor. Die Zeile `Complexity`
korrigiert den Endspielwert danach, wie gut die Stellung zu gewinnen ist: viele Bauern, Freibauern,
Bauern auf beiden Flügeln, vorgerückte oder entfernte Könige erhöhen den Endspielwert der stärkeren
Seite; eine bauernlose oder blockierte Stellung senkt ihn. Die Korrektur ändert nie das Vorzeichen
des Endspielwerts.

Dame gegen einen Rand- oder Läuferbauern auf der 7. Reihe zählt als remis (`Draw scale: 0/64`), wenn der
König den Bauern unterstützt und der andere König zu weit weg ist.

In Turmendspielen (nur Könige, Bauern und ein oder zwei Türme je Seite) bewertet die Zeile
`Passed pawns` auch, wie nah beide Könige am Umwandlungsfeld eines Freibauern stehen, ob der
Freibauer einen Bauern auf einer Nachbarlinie hat, dass Randbauern weniger wert sind, und vom König
angegriffene gegnerische Bauern.

```
Term                        Mg      Eg   Blended
Material                     0       0         0
Piece-square tables          0       0         0
Mobility                     0       0         0
King safety                  0       0         0
Pawn structure               0       0         0
Passed pawns                 0       0         0
Tempo                       14       7        14
Threats                      0       0         0
Space                        0       0         0
Pieces                       0       0         0
Mating help                  0       0         0
Complexity                   0       6         0
Total                                         14
Phase: 24/24 (24 = opening, 0 = endgame)
Piece values Mg/Eg: P 67/126  N 500/378  B 528/410  R 487/716  Q 1114/1103  (Material 100%)
Eval (White): 14
Eval (side to move): 14
```

### Der Befehl `explain`

`explain` fasst dieselbe Bewertung in Worte. Es sagt, wer besser steht, dann, welche Terme den
Unterschied ausmachen, die schwersten zuerst, und zuletzt die schlechteste Figur jeder Seite:

```
fen r2qr1k1/pp1n1pp1/2p2n1p/3pN3/1b1P4/2NBP3/PPQ2PPP/R4RK1 w - - 0 13
explain
White is clearly better (+1.72 without a search).
A short search sees it differently: White is slightly better (+0.37).
Black's king on g8 is less safe: two white pieces attack the squares around it (+0.91).
White's pieces and pawns stand on better squares (+0.39).
White's pieces are more mobile: 26 safe squares against 22 (+0.19).
```

- Die Werte sind in Bauerneinheiten aus Sicht von Weiß: `+` ist gut für Weiß, `-` für Schwarz.
- Die erste Zeile und die Gründe kommen allein aus der Bewertung. Sie irrt, wenn eine Figur hängt
  oder ein Abtausch halb fertig ist. Daher prüft eine kurze Suche das Urteil, und eine zweite Zeile
  folgt, wenn sie ein Matt findet oder zu einem deutlich anderen Ergebnis kommt:

  ```
  explain
  White has a decisive advantage (+4.27 without a search).
  A short search sees it differently: Black is slightly better (-0.66).
  ```

- Nimm `hint` für den besten Zug und `threat` für das, was der Gegner vorhat.
- Terme unter 0,15 Bauern werden weggelassen. Die Einzelheiten nach dem Doppelpunkt (schwache Bauern,
  Freibauern, angegriffene Figuren, offene Linien) kommen vom Brett; es sind höchstens drei je Satz.
- Ein sicheres Feld ist eines, das die Figur angreift, das keine eigene Figur besetzt und kein
  gegnerischer Bauer angreift. Die schlechteste Figur ist der Springer, Läufer, Turm oder die Dame
  mit dem niedrigsten Wert für Feld und Beweglichkeit. Sie wird nur genannt, wenn dieser Wert klar
  negativ ist.
- In remisträchtigen Endspielen sagt eine Zeile, wie viel vom Vorteil zählt, wie `Draw scale` in
  `eval`.
- Ist die Partie vorbei, wird nur das Ergebnis gezeigt. Um zwei Züge zu vergleichen, nimm
  `why <move>`.

### Erklärungen auf Deutsch

Mit der Option `Language` auf `German` antworten `explain`, `why` und `hint` (auch `hint 1` bis
`hint 3`) auf Deutsch:

```
setoption name Language value German
fen 6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1
hint 1
Thema: Matt in 1
hint 2
Figur: Turm auf a1
hint 3
Tipp: Ra8# (a1a8), Wert #1
```

- Um die Einstellung zu behalten, schreibe `Language = German` in `sice.ini`. Für einen einzelnen
  Aufruf nimm `sice --option Language=German explain "<FEN>"`.
- Aussagen, Zahlen und Züge sind in beiden Sprachen gleich. Züge behalten die englischen
  Figurenbuchstaben (`Nf3`), weil SiCE sie auch so liest.
- Alle anderen Ausgaben bleiben englisch, zum Beispiel `eval`, `threat`, `train` und `annotate`.

## Tests und Tuning im Überblick

Diese Prüfungen und Tuning-Werkzeuge gibt es zu SiCE. Die Skripte gehören zum Quellcode, nicht zu
den Downloads; sie brauchen ein gebautes `build/sice` und laufen im Projektordner.

Getestet wird SiCE mit [BenchLab](https://silitho.github.io/BenchLab/de/index.html), freien Testwerkzeugen für UCI-Engines: SPRT-Matches,
Tuning und Tempomessungen.

- **Perft** zählt alle legalen Zugfolgen bis zu einer festen Tiefe und prüft so den Zuggenerator:
  `sice perft 5` ergibt ab der Grundstellung 4.865.609 Knoten.
  `tests/core/perft/run_perft_tests.sh` vergleicht Referenzstellungen, auch Kiwipete.
- **`bench`** gibt eine Knotenzahl aus, die sich nur ändert, wenn sich Suche oder Bewertung ändern,
  und das Tempo, siehe [Benchmark](#benchmark).
- **Fuzzing:** `tests/tools/fuzz/fuzz_test.sh` schickt 10 000 zufällige, teils ungültige Zeilen;
  SiCE darf nicht abstürzen und muss danach auf `isready` antworten.
- **Zeit-Tests:** `tests/core/timing/run_all_timing_tests.sh` prüft die `go`-Parameter, Zeitgrenzen,
  Move Overhead und sehr knappe Uhren.
- **Matt-Tests:** `tests/core/search/test_src_05_mate_values.sh` prüft die Mattbewertungen,
  `test_ext_83_mate_solver.sh` den [Mattlöser](#mattlöser).
- **SPRT** entscheidet, ob eine Änderung SiCE stärker macht, siehe
  [Eine Änderung testen](#eine-änderung-testen-sprt).
- **SPSA** stimmt die Suchkonstanten ab, siehe [Die Suche tunen](#die-suche-tunen-spsa).
- **Texel-Tuning** stimmt die Bewertungsparameter ab, siehe [Tuner](#tuner).
- **Win at Chess** (300 Taktikstellungen): `sice epd tests/data/wac.epd 1000`, siehe
  [EPD-Testsuiten](#epd-testsuiten).

## Benchmark

`bench [depth]` (UCI-Modus, Konsolenmodus oder `sice bench [depth]` auf der Kommandozeile)
durchsucht 34 feste Stellungen bis zu einer festen Tiefe (Standard 13) mit `Threads` = 1 und
`Hash` = 16 MB, ohne Buch und Tablebases. Transpositionstabelle und History werden vor jeder
Stellung geleert, sodass die Knotenzahl bei jedem Lauf, auf jeder Plattform und in jedem
`SICE_ARCH`-Build gleich ist.
Die Downloads für Linux und Windows enthalten zwei Engines, für Prozessoren mit und ohne AVX2, und
wählen beim Start eine aus. `sice --cpu` zeigt, welche läuft (`x86-64-avx2` oder `generic`). Um ihre
Geschwindigkeit zu vergleichen, setze die Umgebungsvariable `SICE_CPU=generic`, unter Linux zum
Beispiel `SICE_CPU=generic sice bench`. Ein ohne `tools/universal-build.sh` gebautes Programm kennt
`--cpu` nicht.

Der Download für macOS ist ein universelles Programm für Macs mit Apple Silicon und Intel. Der
Download für Linux auf ARM64 (zum Beispiel Raspberry Pi 4 und 5 mit 64-Bit-System) ist statisch
gelinkt. Beide kennen `--cpu` nicht.
Deine Einstellung `Hash` wird danach wiederhergestellt. Die Zahl ist die Tiefe, nicht die Zahl der
Threads: `bench 4` sucht bis Tiefe 4. Um die Geschwindigkeit mit mehreren Threads zu messen, nimm
[`speedtest`](#geschwindigkeitstest).
Steht `Threads` über 1, gibt `bench` zur Erinnerung vor den Stellungen eine Zeile
`Note: bench always searches with 1 thread …` aus; die Zeilen `Nodes:` und `NPS:` bleiben gleich.

```
Position 1/34: rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1  bestmove e2e4
...
Nodes: 4118123
NPS: 1580000
Time: 2606
```

`Nodes` ist ein Fingerabdruck der Suche: Jede Änderung an Suche oder Bewertung ändert ihn.
`bench` ist auch der Trainingslauf für den profilgesteuerten Build (`tools/pgo-build.sh`, siehe
README).

## Geschwindigkeitstest

`speedtest [seconds]` (UCI-Modus, Konsolenmodus oder `sice --threads 4 speedtest` auf der
Kommandozeile) misst, wie schnell SiCE mit mehreren Threads sucht. Es durchsucht die 34 Stellungen
von `bench` zweimal: erst mit 1 Thread, dann mit der in `Threads` gesetzten Zahl. Jeder Lauf dauert
`seconds` Sekunden (1 bis 3600, Standard 10), gleich auf die Stellungen verteilt.

```
Speedtest: 34 positions, 10 s per run, Hash 256 MB
Threads 1: Nodes 11170847  Time 9525  NPS 1172792
Threads 4: Nodes 45143406  Time 9532  NPS 4735984
Speedup: 4.04
NPS: 4735984
```

`Speedup` ist die `NPS` des zweiten Laufs geteilt durch die des ersten. Die letzte Zeile ist die
`NPS` mit allen Threads.

- Mit `Threads` = 1 gibt es nur einen Lauf und statt `Speedup` einen Hinweis.
- Die Hashtabelle hat 256 MB oder deine Einstellung `Hash`, falls die größer ist. Beide Läufe
  beginnen mit leerer Tabelle. Deine Einstellung wird danach wiederhergestellt; der Inhalt der
  Tabelle geht verloren.
- SiCE sucht immer mit voller Stärke, ohne Buch, Tablebases und Bitbases.
- Lass den Test auf einem sonst unbeschäftigten Rechner laufen. Die Zahlen schwanken von Lauf zu Lauf
  um einige Prozent, sodass `Speedup` leicht über der Zahl der Threads liegen kann. Anders als bei
  `bench` sind die Knotenzahlen nicht wiederholbar.

## EPD-Testsuiten

`epd <file> [ms]` (UCI-Modus, Konsolenmodus oder `sice epd <file> [ms]` auf der Kommandozeile) liest
EPD-Stellungen mit den Operationen `bm` (bester Zug) und/oder `am` (zu vermeidender Zug), durchsucht
jede `ms` Millisekunden (Standard 1000) und zählt eine Stellung als gelöst, wenn der bestmove einer
der `bm`-Züge und keiner der `am`-Züge ist. Züge stehen in SAN (`Qg6`, `Rxb2`, `O-O`; `+`, `#`, `!`,
`?` werden ignoriert) oder UCI-Schreibweise; `id "…"` benennt die Stellung. Zeilen, die mit `#`
beginnen, werden übersprungen; Zeilen mit ungültiger Stellung, illegalem Zug oder ohne `bm` und `am`
werden als `info string error: epd line <n>: …` gemeldet und übersprungen.

Die Suche nutzt die aktuellen Einstellungen (`Threads`, `Hash`, Profil, Stärkeoptionen) mit
`MultiPV` 1 und leert Hashtabelle und History vor jeder Stellung. Es wird kein Buch benutzt.

```
sice epd tests/data/wac.epd 100
1/300 WAC.001: bm Qg6  played Qg6  ok
...
300/300 WAC.300: bm g6  played g6  ok
Solved: 266/300 (88.7 %)
Nodes: 57621444
Time: 27883
```

`epd` zeigt auch, ob `Tactical Mode` oder `Tactical Threads` bei deinen Stellungen helfen, zum
Beispiel `sice --threads 4 --option "Tactical Threads=1" epd <file> 1000`. In unserem Test taten sie
es nicht: Mit 4 Threads und 0,25 Sekunden je Stellung löste an 605 schweren Lichess-Aufgaben die
normale Suche 76 %, ein taktischer Thread 73 %, drei 69 % und der `Tactical Mode` 68 %; mit 1 Sekunde
auf einem Apple M4 94, 94, 92 und 90 %. Manche Aufgaben wurden nur mit weniger Beschneidung gelöst,
ein Versuch kann sich also lohnen, wenn eine Analyse etwas zu übersehen scheint.

## Tuner

`tuner` ist ein eigenes Programm (Build-Ziel `tuner`, nicht Teil von `sice`). Es tunt die
Bewertungsparameter mit der Texel-Methode an Stellungen mit bekannten Partieergebnissen und schreibt
das Ergebnis als Persönlichkeitsprofil, das `PersonalityFile` laden kann.

```
tuner --data <file> --out <file> [--method local|adagrad] [--iterations <n>] [--epochs <n>]
      [--rate <x>] [--params <list>] [--threads <n>] [--lambda <x>]
```

| Argument | Wirkung |
| :-- | :-- |
| `--data <file>` | Trainingsdaten, eine Stellung je Zeile: `<FEN> c9 "1-0";`, `"0-1";` oder `"1/2-1/2";`, wahlweise gefolgt von der Suchbewertung `ce <n>;`. Ungültige Zeilen werden gezählt und übersprungen. |
| `--out <file>` | Ergebnisdatei, Zeilen `setoption name <Parameter> value <n>` (Rodent-Namen). |
| `--method <m>` | `local` (Standard): lokale Suche, jeder Parameter ±Schritt. `adagrad`: Gradientenabstieg (siehe unten), bei großen Datenmengen viel schneller. |
| `--iterations <n>` | `local`: Durchgänge über alle Parameter; `adagrad`: Linearisierungen (Standard 10). |
| `--epochs <n>` | Nur `adagrad`: Gradientenschritte je Linearisierung (Standard 200). |
| `--rate <x>` | Nur `adagrad`: Lernrate in Parametereinheiten (Standard 2.0); halbiert, wenn eine Iteration den Fehler nicht senkt. |
| `--params <list>` | Durch Komma getrennte Parameternamen (Profilnamen wie `PawnValueMg` oder interne wie `N_ATT1`). Standard: alle bewerteten Parameter außer den Gewichten. |
| `--threads <n>` | Threads für die Fehlerberechnung (Standard: alle Kerne). |
| `--lambda <x>` | Anteil des Partieergebnisses am Ziel, 0 bis 1 (Standard 1: nur Partieergebnis), siehe unten. |
| `--help` | Aufrufhilfe. |

Ohne `--data` oder `--out` gibt der Tuner einen Fehler und die Aufrufhilfe aus und endet mit Code 2.
Er passt zuerst die Skalierungskonstante K an und gibt dann `Error before`, je Iteration eine Zeile
und `Error after` aus.

**Adagrad:** Jede Iteration nimmt die ruhigen Endstellungen der Ruhesuche aller Trainingsstellungen,
misst, wie stark jeder Parameter ihre Bewertung ändert, macht `--epochs` Adagrad-Schritte auf diesem
linearen Modell und prüft dann die gerundeten Parameter am echten Fehler. Eine Änderung bleibt nur,
wenn der echte Fehler sinkt. Beispiel an 20 000 Stellungen mit einem Thread: Ein `local`-Durchgang
dauerte 10 s und senkte den Fehler von 0,0912 auf 0,0900, eine `adagrad`-Iteration dauerte 3 s und
erreichte 0,0858.

**Gemischtes Ziel:** Ein einzelnes Partieergebnis sagt wenig über eine Stellung der Partie. Mit
`--lambda <x>` lernt der Tuner aus x · Partieergebnis + (1 − x) · Gewinnquote der Suchbewertung. Die
Suchbewertung ist die Operation `ce <n>;`, die `datagen` schreibt (Centipawns, Seite am Zug). Ihre
Gewinnquote stammt aus derselben Kurve und Konstante K, die der Tuner für die Bewertung nutzt; K
selbst wird immer an die Partieergebnisse angepasst. Stellungen ohne `ce` behalten das Partieergebnis
als Ziel; hat keine Stellung eines, bricht der Tuner mit Exit-Code 1 ab. `Error before` und
`Error after` beziehen sich auf das gemischte Ziel, vergleiche sie also nur zwischen Läufen mit
demselben `--lambda`.

**Speicher:** Der Tuner hält jede Trainingsstellung als FEN-Zeile und stellt das Brett nur auf,
während er sie bewertet, Block für Block. 3,35 Millionen Stellungen brauchen mit `--method adagrad`
etwa 0,7 GB, mehrere Millionen passen also auf einen gewöhnlichen Rechner.

### Trainingsdaten aus Selbstspiel

`datagen <out> <games> [depth <n>] [random <plies>] [seed <n>] [threads <n>]` (UCI-Modus,
Konsolenmodus oder `sice datagen …`) spielt Partien gegen sich selbst und schreibt Trainingsdaten für
den Tuner:

- Jede Partie beginnt mit `random` (Standard 8) zufälligen legalen Zügen, dann suchen beide Seiten
  bis `depth` (Standard 6). `seed` (Standard 1) macht die Eröffnungen wiederholbar.
- Ab Halbzug 16 wird jede ruhige Stellung (nicht im Schach, bester Zug weder Schlag noch Umwandlung,
  Bewertung unter 20 Bauern) als `<FEN> c9 "<result>"; ce <score>;` mit dem Partieergebnis und der
  Suchbewertung in Centipawns aus Sicht der Seite am Zug geschrieben.
- Eine Partie endet nach den Regeln (Matt, Patt, 50 Züge, Wiederholung, zu wenig Material), nach 400
  Halbzügen (Remis) oder durch Abschätzung: 4 Halbzüge mit mindestens 15 Bauern für eine Seite
  (Sieg) oder ab Halbzug 80 12 Halbzüge innerhalb von ±0,10 (Remis).
- Eine Partie endet auch, sobald die Tabellen das Ergebnis kennen: mit `SyzygyPath` ab der Größe der
  größten Tabelle (höchstens `SyzygyProbeLimit` Steine), sonst durch die eingebauten Bitbases bei
  3 Steinen oder bei 4 Steinen ohne Bauern. Gewinne, die die 50-Züge-Regel verhindert, zählen mit
  Syzygy als Remis (außer `Syzygy50MoveRule` ist aus); die Bitbases kennen diese Regel nicht.
  `SyzygyProbeLimit` 0 und `Bitbases` aus schalten das ab.
- Ohne Syzygy berechnet SiCE jede Bitbase, wenn eine Partie sie zum ersten Mal braucht. Das dauert je
  Material bis zu etwa 10 Sekunden und kann kurze Läufe beherrschen; nimm dort Syzygy oder schalte
  `Bitbases` aus. Tabellen mit 4 Steinen und Bauern bräuchten bis zu 90 Sekunden je Stück, daher
  nutzt `datagen` sie nicht.
- `threads <n>` (Standard 1, bis 256) spielt n Partien gleichzeitig. Die Datei ist für jedes n
  gleich. Jede dieser Partien hat eine Hashtabelle mit `Hash` MB, also werden n × `Hash` MB
  gebraucht.
- Es gelten die aktuellen Optionen (`Hash`, `Threads`, Bewertungsparameter, Profil). `Threads` ist
  die Zahl der Suchthreads je Partie; lass sie auf 1, denn nur dann sind die Daten wiederholbar. Die
  Suche selbst nutzt die eingebauten Bitbases nicht.
- Fortschritt alle 10 Partien: `info string datagen: games <n> positions <n> (+w =d -l)`, am Ende
  `info string datagen: tablebase results <n> (syzygy <n>, bitbases <n>)` (von den Tabellen
  entschiedene Partien) und `info string datagen: wrote <out> games <n> positions <n> time <ms> ms`.
  Exit-Code 1, wenn die Datei nicht geschrieben werden kann, 2 bei ungültigen Argumenten.

```
sice datagen data.epd 2000 depth 8 threads 8 --syzygy /path/to/syzygy
tuner --data data.epd --out tuned.txt --method adagrad --lambda 0.7
```

## Die Suche tunen (SPSA)

Die Konstanten der Suche (Beschneidungsgrenzen, Verkürzungen, Tiefengrenzen, Aspirationsfenster)
sind eigene UCI-Optionen, sodass SPSA-Tuner sie ändern können:

| Option | Standard | Bereich | Verwendet für |
| :-- | --: | :-- | :-- |
| `RazorBase`, `RazorDepth` | 198, 145 | 0–600, 0–400 | Razoring-Grenze = Basis + Tiefe × Wert |
| `RfpMargin`, `RfpMaxDepth` | 84, 8 | 20–200, 3–12 | Reverse Futility Pruning |
| `NmpBase`, `NmpDepthDiv`, `NmpEvalDiv`, `NmpVerifyDepth` | 4, 4, 208, 13 | 1–6, 2–8, 50–600, 6–20 | Nullzug-Verkürzung und Prüftiefe |
| `LmpBase`, `LmpMaxDepth` | 3, 8 | 0–10, 3–12 | Late Move Pruning |
| `FutilityBase`, `FutilityDepth`, `FutilityMaxDepth` | 99, 102, 6 | 0–300, 30–250, 2–10 | Futility Pruning |
| `SeeQuietMargin`, `SeeNoisyMargin` | 59, 98 | 10–150, 30–250 | SEE-Beschneidung (je Tiefe) |
| `LmrBase`, `LmrDivisor`, `LmrHistoryDiv` | 756, 2251, 5819 | 0–1500, 1000–4000, 2000–20000 | Late Move Reductions (Basis und Teiler in Tausendsteln) |
| `AspDelta`, `AspDivisor` | 15, 53 | 5–50, 10–200 | Aspirationsfenster = delta + abs(Bewertung) / Teiler |
| `ProbCutMargin`, `ProbCutImproving` | 192, 45 | 50–400, 0–150 | ProbCut: beta + Grenze, minus den zweiten Wert, wenn sich die Bewertung verbessert |

Der normale Build listet sie nicht in `uci` (`setoption` nimmt sie trotzdem an); ein Build mit
`cmake -DSICE_TUNE=ON` listet sie. `tune` (UCI, Konsole oder `sice tune`) gibt sie im
SPSA-Format von OpenBench `name, int, value, min, max, c_end, r_end` aus, das sich in einen
SPSA-Test von OpenBench einfügen lässt.

Ohne OpenBench führt `tools/spsa/spsa.py` (Python 3 mit `pip install chess`) SPSA selbst mit einem
`SICE_TUNE`-Build aus:

```
python3 tools/spsa/spsa.py --engine build-tune/sice --iterations 2000 --pairs 4 --tc 5+0.05 \
    --concurrency 4 [--params RazorBase,LmrBase] [--state spsa_state.json]
```

Jede Iteration spielt `--pairs` Partiepaare (beide Farben, zufällige kurze Eröffnungen) zwischen zwei
Kopien, deren Konstanten in entgegengesetzte Richtungen verschoben sind, und bewegt die Konstanten
dann zur besseren Kopie. Die Zustandsdatei wird nach jeder Iteration geschrieben; ein neuer Start
mit ihr setzt den Lauf fort. Am Ende gibt das Skript Zeilen `setoption name … value …` aus. Ein
brauchbarer Lauf braucht viele tausend Partien (mehrere Stunden bis Tage); bestätige das Ergebnis mit
einem Match, bevor du es verwendest. Die Standardwerte oben stammen aus einem solchen Lauf mit 1000
Iterationen, bestätigt durch 600 Partien gegen die früheren Werte.

## Eine Änderung testen (SPRT)

`tools/sprt/sprt.py` findet heraus, ob ein geändertes SiCE besser spielt als das alte. Statt einer
festen Zahl von Partien läuft ein sequentieller Wahrscheinlichkeitsverhältnistest (SPRT): Das Match
läuft, bis das Ergebnis klar ist. Klare Gewinne und Verluste enden früh, knappe Fälle dauern länger.
Es braucht Python 3 und [fastchess](https://github.com/Disservin/fastchess) (`--fastchess`, `PATH`
oder `tests/validation/tournaments/tools/fastchess/`), unter macOS oder Linux.

```sh
python3 tools/sprt/sprt.py start --new build/sice --base build-old/sice --name lmr
python3 tools/sprt/sprt.py status      # bisheriges Ergebnis
python3 tools/sprt/sprt.py stop        # anhalten, zum Beispiel um den Rechner freizugeben
python3 tools/sprt/sprt.py resume      # mit allen Ergebnissen weitermachen
```

Das Match läuft im Hintergrund und übersteht das Schließen des Terminals; unter macOS verhindert es
den Ruhezustand bei Untätigkeit. `status`, `stop` und `resume` nehmen den letzten Lauf oder den nach
dem Befehl angegebenen Ordner. Die Zahlen in `status` werden nach je 10 Partiepaaren aktualisiert.
Jeder Lauf hat einen eigenen Ordner `sprt/<name>_<time>/` mit Kopien beider Programme, den Partien
und `summary.txt` (von `status` geschrieben), sodass SiCE währenddessen neu gebaut werden kann.

Für die Live-Bretter der Zuschauerseite (`tools/watch/`) protokolliert fastchess auch, was die
Engines melden, in `fastchess.log` im Ordner des Laufs (etwa 1 MB je Partie). `--no-live` schaltet
das ab. Die Seite führt auch vorbereitete Läufe (`start --dry-run`, später mit `resume <Ordner>`
gestartet) in ihrer Warteschlange. `--title` und `--text` benennen den Test dort, `--new-rev` und
`--base-rev` nennen die Commits der beiden Programme, falls sie nicht in ihren Arbeitsordnern
gebaut wurden.

| `--test` | Grenzen | Frage | Partien, wenn die Änderung elo0 oder elo1 wert ist / dazwischen |
| :-- | :-- | :-- | --: |
| `gain` (Standard) | [0, 10] | Ist die Änderung ein Gewinn? | etwa 6 400 / 10 500 |
| `small` | [0, 5] | Dasselbe für kleine Gewinne | etwa 25 600 / 41 900 |
| `noloss` | [−10, 0] | Kostet eine Vereinfachung nichts? | etwa 6 400 / 10 500 |

Die Grenzen sind normalisierte Elo, die nicht von der Remisquote abhängen. Die Partiezahlen sind
Mittelwerte aus der Theorie des Tests; eine Änderung weit außerhalb der Grenzen ist viel früher
entschieden. Beide Fehlerrisiken sind 5 % (`--alpha`, `--beta`): Eine Änderung im Wert `elo0` besteht
in 5 % der Tests, eine im Wert `elo1` fällt in 5 % durch. `PASSED` heißt, H1 (`elo1`) wurde
angenommen, `FAILED` H0 (`elo0`). Der am Testende gezeigte Elo-Wert ist nach einem frühen Bestehen zu
optimistisch; die Antwort des Tests ist nur bestanden oder durchgefallen. Brich einen Test nicht ab,
weil die Zahlen gut aussehen.

- `--elo0`, `--elo1`: eigene Grenzen. `--max-games` (Standard 20000): Dann endet der Test ohne
  Entscheidung; `resume --max-games <n>` macht weiter.
- `--tc` (Standard `6+0.06`), `--hash` (16), `--threads` (1), `--concurrency` (Standard: Zahl der
  schnellen Kerne), `--openings` (EPD, Standard `tools/sprt/openings.epd`; jede Eröffnung wird mit
  beiden Farben gespielt).
- `--option`, `--new-option`, `--base-option` `NAME=VALUE`: UCI-Optionen für beide oder eine Seite.
  So lässt sich dasselbe Programm mit einer anderen Einstellung gegen sich selbst testen.
- Partien werden abgeschätzt: Sieg, wenn beide Seiten 3 Züge lang mindestens 6 Bauern sehen, Remis
  ab Zug 40 nach 8 Zügen innerhalb von 0,1 Bauern. `--no-adjudication` spielt jede Partie zu Ende.
- `--wait` bleibt im Vordergrund. Exit-Code von `status` und `--wait`: 0 = bestanden, 1 =
  durchgefallen, 2 = unbrauchbar (Absturz, Hänger oder illegaler Zug), 3 = noch keine Entscheidung.

## Auf Lichess spielen (lichess-bot)

SiCE kann über [lichess-bot](https://github.com/lichess-bot-devs/lichess-bot) (Python, läuft unter
macOS, Linux und Windows) öffentliche Partien auf Lichess spielen. lichess-bot spricht UCI mit SiCE;
Profil und Stärke werden als UCI-Optionen gesetzt.

SiCE hat dort einen eigenen Bot, [Silitho](https://lichess.org/@/Silitho). Seine laufende Partie
kannst du auf der [Live-Seite](https://silitho.github.io/SiCE/de/live.html) verfolgen. Sie zeigt die
geschlagenen Figuren, die Wertungen und die Tagesbilanz des Bots, und SiCE bewertet die Stellungen
in deinem Browser.

1. Lege ein Lichess-Konto für den Bot an und mach daraus ein Bot-Konto (ein API-Token mit dem
   Recht `bot:play`, dann das im Wiki von lichess-bot beschriebene Upgrade; das Upgrade lässt sich
   nicht rückgängig machen, und das Konto darf vorher keine Partien gespielt haben).
2. Installiere lichess-bot nach seiner README und kopiere `config.yml.default` nach `config.yml`.
3. Kopiere das Programm `sice` und den Ordner `profiles/` nach `lichess-bot/engines/` (oder zeige
   mit `engine.dir` auf den SiCE-Ordner).
4. Stelle den Engine-Teil von `config.yml` ein, zum Beispiel ein „menschliches“ Profil mit etwa 1800
   Elo:

```yaml
token: "<your bot token>"
engine:
  dir: "./engines/"
  name: "sice"
  protocol: "uci"
  ponder: true
  uci_options:
    Threads: 2
    Hash: 256
    Personality: "Tal"          # ein Name aus der Liste Personality (uci zeigt sie)
    UCI_LimitStrength: true
    UCI_Elo: 1800
    Move Overhead: 300          # Netzverzögerung auf Lichess
    SyzygyPath: "/path/to/syzygy"   # wahlweise
```

5. Starte mit `python3 lichess-bot.py`. Der Teil `challenge` in `config.yml` bestimmt, welche
   Bedenkzeiten und Varianten angenommen werden; SiCE spielt `standard` und `chess960`
   (`UCI_Chess960` setzt lichess-bot).

Hinweise:

- Nimm für Lichess `Move Overhead` 200–500 ms; ohne ihn kann SiCE in Bullet auf Zeit verlieren.
- Für volle Stärke lass `Personality`, `UCI_LimitStrength` und `UCI_Elo` weg.
- lichess-bot hat eigene Einstellungen für Buch und Tablebases (`polyglot`, `online_moves`,
  `lichess_bot_tbs`). Nimm entweder diese oder die von SiCE (`OwnBook`, `MainBookFile`,
  `SyzygyPath`), nicht beides, damit klar ist, wer einen Zug gewählt hat.
- Eine Startdatei `sice.ini` neben dem Programm wird ebenfalls gelesen (siehe
  [Startdatei](#startdatei-siceini)); Optionen in `config.yml` haben Vorrang.

## XBoard-Protokoll

Für WinBoard, XBoard und andere Oberflächen ohne UCI spricht SiCE das XBoard/CECP-Protokoll
(Version 2). Es startet, wenn die erste Eingabe `xboard` ist. Suche, Optionen und Stärke sind wie im
UCI-Modus.

- `protover 2` wird mit den Fähigkeiten beantwortet (`ping`, `setboard`, `usermove`, `time`, `draw`,
  `analyze`, `memory`, `smp`, `egt="syzygy"`, Varianten `normal` und `fischerandom`) und einer Zeile
  `feature option=…` je UCI-Option, damit die Oberfläche die Engine-Einstellungen zeigen kann. Nicht
  gelistet sind `Hash`, `Threads` und `SyzygyPath` (zu setzen mit `memory`, `cores` und `egtpath`),
  `Ponder`, `UCI_Chess960` und `UCI_EngineAbout`.
- Unterstützte Befehle: `new`, `variant`, `force`, `go`, `playother`, `usermove` (und bloße Züge),
  `?` (jetzt ziehen), `level`, `st`, `sd`, `time`, `otim`, `post`, `nopost`, `setboard`, `undo`,
  `remove`, `analyze`, `exit`, `ping`, `result`, `memory` (setzt `Hash`), `cores` (`Threads`),
  `egtpath syzygy <path>` (`SyzygyPath`), `option <name>=<value>` (Check-Optionen: `1` oder `0`),
  `quit`. `computer`, `name`, `rating`, `random` werden angenommen und ignoriert.
- `hard` schaltet das Pondern ein, `easy` aus. Während der Gegner überlegt, durchsucht SiCE die
  erwartete Antwort; kommt sie, läuft die Suche einfach weiter (Ponderhit), sonst stoppt sie, und
  SiCE durchsucht die neue Stellung.
- `draw` (Remisangebot): SiCE nimmt mit `offer draw` an, wenn seine letzte Bewertung für sich nicht
  besser als ein Remis ist (−`Contempt`). Selbst bietet es Remis (`offer draw`) nach denselben Regeln
  wie im Konsolenmodus an, und mit `Can resign` sendet es in verlorenen Partien `resign`.
- `hint` antwortet `Hint: <move>` (die erwartete Antwort oder ein Buchzug). Gibt es beides nicht, zum
  Beispiel vor der ersten Suche von SiCE und ohne Buch, gibt es nichts aus.
- `bk` listet die Buchzüge der Stellung mit ihrem Anteil in Prozent.
- SiCE antwortet mit seinen Zügen als `move <move>` (Koordinaten; Chess960-Rochade als
  `O-O`/`O-O-O`) und verkündet eine beendete Partie, z. B. `1-0 {White mates}`. Das ist auch seine
  Antwort auf `go` in einer beendeten Partie und auf einen Zug des Gegners, der die Partie beendet
  (nicht im `force`-Modus). Illegale Eingabezüge werden mit `Illegal move: <move>` beantwortet,
  unbekannte Befehle mit `Error (unknown command): <command>`.
- Mit `post` gibt jede Iteration `<depth> <score> <time in centiseconds> <nodes> <pv>` aus, die
  Bewertung in Centipawns, Matts als 100000 + Züge (negativ, wenn SiCE mattgesetzt wird), die
  Variante in SAN.

## Suchausgabe

Nach jeder abgeschlossenen Iteration gibt SiCE
`info depth … seldepth … multipv … score cp|mate … nodes … nps … hashfull … tbhits … time … pv …`
aus. `score cp` ist in Centipawns aus Sicht der Seite am Zug, `score mate n` zählt Züge (negativ:
SiCE wird mattgesetzt). Bewertungen außerhalb eines Aspirationsfensters tragen `lowerbound` oder
`upperbound`. Mit `MultiPV` über 1 werden diese Zwischenzeilen weggelassen, sodass jede Tiefe genau
eine Zeile je `multipv`-Nummer zeigt.
Ist `UCI_ShowWDL` an, folgt auf die Bewertung `wdl <w> <d> <l>`: die erwarteten Quoten für Sieg,
Remis und Niederlage in Promille aus Sicht der Seite am Zug, geschätzt aus Bewertung und Zugnummer
(eine Mattbewertung gibt `1000 0 0` oder `0 0 1000`). Die Schätzung stammt aus dem eigenen
Gewinnquotenmodell von SiCE, angepasst an etwa 2 600 Selbstspielpartien (Tiefe 9): Früh in der Partie
gewinnt ein Vorsprung von etwa 0,85 Bauern die Hälfte der Partien, in Zug 40 etwa 1,3 Bauern, weil
längere Partien öfter remis enden.
Ist `NormalizeEval` an, wird `score cp` (und die Bewertung in der Denkausgabe von XBoard und Konsole)
durch diesen 50-%-Wert geteilt, sodass +1,00 immer 50 % Gewinnchance heißt, unabhängig von der
Zugnummer, und Bewertungen verschiedener Versionen und Profile vergleichbar werden. Matt- und
Tablebase-Bewertungen bleiben, wie sie sind; `wdl` nutzt weiter die Rohbewertung.
Nach einer Sekunde wird `info currmove … currmovenumber …` gezeigt. Ohne legalen Zug antwortet SiCE
`info depth 0 score mate 0` (Matt) oder `info depth 0 score cp 0` (Patt) und `bestmove 0000`.

**`Detect Fortress`** (Standard false) gibt in der Analyse (`go infinite`, `UCI_AnalyseMode` oder der
Konsolenbefehl `analyze`) einen Hinweis, wenn ein Vorteil von mindestens einem Bauern nicht mehr
wächst:

    info string possible fortress: score almost unchanged from depth 9 to 20, the advantage may not be winnable

In einer gewonnenen Stellung steigt die Bewertung normalerweise mit der Tiefe; in einer Festung steht
sie still. SiCE meldet das ab Tiefe 20, wenn die letzten 12 Tiefen höchstens 10 Centipawns
auseinanderliegen. Es meldet es auch, wenn die letzten 10 Tiefen höchstens 5 % der Bewertung
auseinanderliegen und die stärkere Seite Bauern hat, aber in jeder dieser Hauptvarianten höchstens
einmal schlägt oder einen Bauern zieht. Bewegt sich die Bewertung später um mehr als 20 Centipawns
und mehr als 10 %, nimmt SiCE den Hinweis zurück
(`possible fortress withdrawn: score changed at depth …`). Es ist nur ein Hinweis: Ein Gewinn, der
einen sehr langen Plan braucht, kann wie eine Festung aussehen, und eine Festung mit wandernder
Bewertung wird übersehen. Steht die Stellung schon aus einer früheren Analyse in der Hashtabelle,
zählen nur Tiefen darüber, der Hinweis kommt dann später. Keinen Hinweis gibt es, wenn Tablebases
oder Bitbases das Ergebnis kennen, mit `Use MCTS` oder im XBoard-Modus.

**`Avoid Repetitions`** (Standard false) macht die Varianten in gewonnenen Stellungen leichter lesbar.
Es wirkt nur in der Analyse (`go infinite`, `UCI_AnalyseMode`, der Konsolenbefehl `analyze` und
`analyze` in XBoard). SiCE wertet eine innerhalb einer Variante wiederholte Stellung ohnehin als
Remis, aber die gewinnende Seite kann trotzdem hin und her ziehen, während der Gegner Wartezüge
macht. Mit dieser Option zählt, sobald eine Seite mindestens 1,5 Bauern vorne ist, auch ein Zug als
Remis, der alle Figuren dieser Seite in eine frühere Aufstellung der Variante zurückbringt, sodass
SiCE eine Variante mit Fortschritt sucht. Schlag- und Bauernzüge beginnen die Zählung neu, und Züge
aus dem Schach sind ausgenommen.

Die Einschränkung kann einen Gewinn verdecken, der ein solches Manöver braucht, vor allem die
Triangulation in Bauernendspielen (der König verliert ein Tempo, indem er im Dreieck läuft). Sinkt
der Vorsprung unter 0,75 Bauern, gibt SiCE die Einschränkung für den Rest der Suche auf. Das fängt
nicht jeden Fall: Die Bewertung kann hoch bleiben, während SiCE den besten Zug übersieht, oder ein
langsamerer Gewinn wird gezeigt. Lass die Option in Bauernendspielen aus und prüfe ein
überraschendes Ergebnis ohne sie. Die Bewertungen unterscheiden sich auch etwas, und solange die
Einschränkung aktiv ist, teilt die Analyse keine Hasheinträge mit Suchen ohne die Option. Keine
Wirkung mit `Use MCTS`.

**`Minimal Reporting`** (Standard 0) verringert die Ausgabe für langsame Oberflächen und
Turnierserver: `info`-Zeilen (auch `currmove`) für Tiefen unter dem Wert werden nicht ausgegeben. Vor
`bestmove` gibt SiCE immer mindestens eine Zeile aus, die letzte abgeschlossene, damit die letzte
`pv` mit dem bestmove beginnt. Beispiel: Mit 10 gibt `go depth 12` nur die Tiefen 10 bis 12 aus.
