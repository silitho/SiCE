# SiCE

SiCE ist eine klassische UCI-Schach-Engine in C++17 für macOS, Linux und Windows.
Ihre Bewertung ist von Hand geschrieben und kommt ohne neuronales Netz aus. Sie spielt
standardmäßig mit voller Stärke und lässt sich mit Rodent-Persönlichkeitsprofilen menschlicher
einstellen. Sie kombiniert bewährte Open-Source-Bausteine mit eigener Suche und Bewertung.

**Spielstärke:** 3003 auf der `UCI_Elo`-Skala von Stockfish 19 (Bereich 2986 bis 3021, Version 0.3.64, 1000 Partien
mit 10 s + 0,1 s). Das ist eine eigene Messung, keine Wertung aus einer Liste wie der CCRL.

**Webseite:** [silitho.github.io/SiCE/de](https://silitho.github.io/SiCE/de/)

**Gleich spielen:** [gegen SiCE im Browser](https://silitho.github.io/SiCE/de/play.html), ohne Installation,
mit Tipps, Analyse deiner Partie und deiner Bilanz je Gegner

**Zuschauen:** [die laufende Partie des SiCE-Bots](https://silitho.github.io/SiCE/de/live.html), live von Lichess

**Community:** [Discord](https://discord.gg/cTgZWJwtKd) · [Bluesky](https://bsky.app/profile/silitho-chess.bsky.social)

**Download:** Programme für macOS, Linux und Windows liegen auf der
[Release-Seite](https://github.com/silitho/SiCE/releases). Sie können älter sein als der Quellcode;
die aktuelle Version bekommst du, wenn du [SiCE selbst kompilierst](#sice-kompilieren).

**Mehr:** [Hilfe mit allen Befehlen und Optionen](help_de.md), auch als
[Wiki](https://github.com/silitho/SiCE/wiki/Startseite) ·
[Changelog](https://github.com/silitho/SiCE/blob/main/docs/CHANGELOG.md) · [Spezifikation](https://github.com/silitho/SiCE/blob/main/docs/SPEC.md) ·
[Problem melden oder Funktion vorschlagen](https://github.com/silitho/SiCE/issues/new/choose)

*English version: [README.md](README.md)*

## Architektur

| Schicht | Komponente | Basis | Aufgabe |
| :-- | :-- | :-- | :-- |
| 1. Steuerung | `main.cpp`, `uci.cpp`, `xboard.cpp`, `cli.cpp`, `pgngame.cpp`, `profile_parser.cpp` | Eigenbau | UCI- und XBoard-Protokoll, Konsolenmodus, Eröffnungsbuch, Iterative Deepening, Lazy SMP, Rodent-Persönlichkeitsprofile |
| 2. Brett | `chess-library` | Open Source (MIT), C++17 | 64-Bit-Bitboards, Zobrist-Hash, Make/Unmake, Chess960 |
| 3. Zuggenerator | `chess-library` + eigene Zugsortierung | Open Source | Nur legale Züge; gestufte Zugauswahl: TT-Zug, gute Schläge (SEE, Capture History), Killer-Züge, Counter Move, ruhige Züge nach History und Continuation History, schlechte Schläge |
| 4. Suche | `search.cpp`, `mcts.cpp`, `matesolver.cpp` | Eigenbau | Principal Variation Search, geteilte lock-freie Transposition Table, LMR, Null Move Pruning mit Verifikation, Futility Pruning, Razoring, zusätzliche Erweiterungen, Singular Extensions mit Multi-Cut, ProbCut, Internal Iterative Reduction, Correction Histories (Bauernstruktur, Figuren je Farbe, Leichtfiguren, letzte Züge), Erkennung kommender Wiederholungen (Cuckoo-Tabellen), ttPv, Abstimmung der Threads in Lazy SMP, Syzygy DTZ an der Wurzel |
| 5. Bewertung | `evaluate.cpp` | Eigenbau | Syzygy WDL, Ruhesuche, Material, Piece-Square Tables, Mobilität, Königssicherheit, Bauernstruktur, Freibauern, Turmendspiele, Drohungen, Raum, Vorposten, offene Linien, Figurenmuster, Komplexität und Remis-Skalierung im Endspiel mit Rodent-kompatiblen Namen; Caches für Bauernstruktur, Material und Bewertung je Thread |
| Werkzeuge | `book.cpp`, `bookmaker.cpp`, `annotate.cpp`, `openings.cpp`, `bitbase.cpp`, `datagen.cpp`, `tuner.cpp`, `tools/spsa/spsa.py`, `tools/elo-calibration/`, `tools/sprt/` | Polyglot, `Fathom` | Eröffnungsbuch lesen und erzeugen, PGN-Kommentierung, Eröffnungsnamen, Syzygy-Anbindung, eingebaute Bitbases (bis 4 Steine), Offline-Texel-Tuning (lokale Suche oder Adagrad) mit Selbstspieldaten (`datagen`), SPSA-Tuning der Suchkonstanten, Elo-Kalibrierung der `UCI_Elo`-Stufen, SPRT-Matches zwischen zwei Builds |

## Funktionen

- UCI-Engine für Oberflächen wie Arena oder Cute Chess
- Chess960 (UCI-Option `UCI_Chess960`; im Konsolenmodus lost `new 960` eine Grundstellung aus)
- Polyglot-Eröffnungsbücher (`.bin`): erst Leitbuch, dann Hauptbuch, Auswahl zufällig nach Gewicht;
  `makebook` erzeugt eigene Bücher aus PGN-Partien, auf Wunsch nur aus den Zügen eines Spielers
- Spielerstil aus PGN-Partien (`playerstyle`): Stilkennzahlen und die ähnlichsten Persönlichkeitsprofile
- PGN-Kommentierung (`annotate`): Bewertung je Zug, Fehler mit besserer Fortsetzung, Zusammenfassung je Seite (mittlerer Verlust, `?` und `??`), dasselbe je Partiephase, Bedenkzeiten bei Uhrzeiten in der PGN, geschätzte Leistung eines Spielers ab 10 Partien
- Eröffnungsnamen mit ECO-Code in der Konsole (`opening`), in gespeicherten und in kommentierten Partien (Namen auf Englisch)
- Puzzle-Export (`puzzles`): Trainingsaufgaben mit einem einzigen guten Zug aus eigenen Partien, als EPD
- Endspieltraining in der Konsole (`new endgame KBNK`): zufällige gewonnene Stellungen, SiCE verteidigt
- Stellung in Worten (`explain`): wer besser steht und warum, von der Königssicherheit bis zur schlechtesten Figur
- Gestufte Tipps (`hint 1`, `hint 2`, `hint 3`): erst das Thema, dann die Figur, dann der Zug
- Erklärungen und Tipps auf Deutsch: Option `Language` auf `German` stellen (Standard ist Englisch), in der Konsole mit `setoption name Language value German`, dauerhaft mit `Language = German` in der `sice.ini`
- Mattlöser (`go mate <n>`): Proof-Number-Suche, die das Matt gegen jede Verteidigung beweist oder zeigt, dass es in n Zügen keines gibt
- Mehrkern-Suche (Lazy SMP)
- Syzygy-Endspieltabellen bis 7 Steine (über `SyzygyPath`), Zugriffe steuerbar mit
  `SyzygyProbeDepth` (weniger Zugriffe auf langsamen Laufwerken), `SyzygyProbeLimit` und `Syzygy50MoveRule`
- Eingebaute Bitbases für alle Endspiele bis 4 Steine, im Speicher berechnet, ohne Dateien (`Bitbases`)
- Rodent-Persönlichkeitsprofile (`PersonalityFile`, Auswahlliste `Personality` mit Rodents Persönlichkeits-Sets aus `basic.ini`); vorhandene Rodent-IV-Profile funktionieren unverändert; [ein Steckbrief zu jedem der 40 Profile](https://silitho.github.io/SiCE/de/docs.html#opponent-profiles)
- Stilregler `Dynamism`: ein Gewicht für den dynamischen Teil der Bewertung (Mobilität, Königssicherheit, Drohungen, Raum), von ruhigem bis zu aktivem Spiel
- Weitere Rodent-Optionen: `UseBook`, `VerboseBook`, `PrintPv`, `CastleNotation`, `Taunting`, dazu `BookDepth`
- Rodent-IV-kompatible Bewertung: alle Bewertungsparameter sind UCI-Optionen mit Rodent-Namen, die Standardwerte sind Rodents Werte nach Texel-Tuning auf SiCE-Selbstspielpartien und Anpassung an Bewertungen von Stockfish; `eval` zeigt die Bewertung je Term (siehe `help_de.md`)
- Analyse-Schalter als UCI-Optionen: `Tactical Mode`, `Tactical Threads`, `Use LMR`, `Null Move Pruning`, `Reduction`
- Begrenzte Spielstärke (`UCI_LimitStrength`, `UCI_Elo`, Stufen gegen Stockfish gemessen) mit menschlicher Bedenkzeit, kurz bei einfachen und länger bei schwierigen Zügen (`SimulateThinkingTime`), und auf Wunsch menschlichen Fehlern, in Zeitnot mehr davon (`HumanErrors`, `MoveError`, `BlunderError`, `BlunderPercent`)
- Adaptive Spielstärke während der Partie (`Adaptive Strength`: schwächer bei klarem Vorteil, stärker bei Nachteil) und von Partie zu Partie (`Adapt Between Games`: nach einem Sieg schwächer, nach einer Niederlage stärker)
- Zugvielfalt bei voller Stärke (`Variety`: zufällige Wahl unter fast gleichwertigen Zügen)
- Schwächung durch Auswahl unter mehreren Varianten (`Skill Level`)
- Buch-Lernen (`BookLearning`): erfolgreiche Eröffnungen werden häufiger gespielt
- Stellungslernen (`PositionLearning`): Stellungen, in denen SiCEs Bewertung abfiel, werden gespeichert und in späteren Partien gemieden
- Armageddon-Modus (`Armageddon`: Remis zählt für Weiß oder Schwarz als Verlust)
- Gegnerabhängiger Contempt (`UCI_Opponent`, `UCI_RatingAdv`)
- Analysemodus ohne Buch und Contempt (`UCI_AnalyseMode`), Gewinn-, Remis- und Verlustquote in der Ausgabe (`UCI_ShowWDL`), kalibrierte Bewertung (`NormalizeEval`: +1.00 = 50 % Gewinnchance), Analyseoptionen `MultiPV_cp`, `FiftyMoveDistance` und `White Contempt`, Hinweis auf eine mögliche Festung (`Detect Fortress`), Varianten ohne Hin- und Herziehen in gewonnenen Stellungen (`Avoid Repetitions`)
- Version, Autor, Lizenz und Projektseite für die GUI (`UCI_EngineAbout`)
- Zeitmanagement mit Reserve für sehr kurze Bedenkzeiten (Bullet)
- Large Pages für die Hashtabelle und NUMA-Bindung der Suchthreads auf großen Rechnern (`Large Pages`, `NumaPolicy`)
- Persistenter Hash: Hashtabelle speichern und laden (`Hash File`, `Save Hash to File`, `Load Hash from File`, `Never Clear Hash`)
- Reproduzierbare Tests mit Zeitkontrolle über `nodestime` (Knoten statt Echtzeit); `Minimum Thinking Time`
- XBoard/CECP-Protokoll (Version 2) zusätzlich zu UCI, für WinBoard, XBoard und ältere Oberflächen
- Reduzierte Suchausgabe für langsame GUIs (`Minimal Reporting`)
- Zuschaltbare Monte-Carlo-Baumsuche (`Use MCTS`, `MCTS Explore`, `MCTS Hash`) als alternativer Suchmodus
- Optionale Online-Dienste (Build-Option `SICE_ONLINE`, standardmäßig aus): Eröffnungszüge von chessdb.cn und Tablebase-Züge bis 7 Steine von der Lichess-Tablebase-API

## SiCE kompilieren

Voraussetzungen: ein C++17-Compiler und CMake 3.16 oder neuer. Fremdcode (chess-library, Fathom)
liegt im Quellbaum; beim Bauen wird nichts heruntergeladen.

| System | Werkzeuge installieren |
| :-- | :-- |
| macOS | `xcode-select --install` (Clang), dann `brew install cmake` ([Homebrew](https://brew.sh)) |
| Linux (Debian/Ubuntu) | `sudo apt install build-essential cmake` |
| Linux (Fedora) | `sudo dnf install gcc-c++ cmake make` |
| Windows | Visual Studio 2022 mit „Desktopentwicklung mit C++“ (enthält MSVC und CMake) oder MSYS2/MinGW mit `pacman -S mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-cmake` |

Im SiCE-Ordner bauen:

```sh
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release
```

Das Programm liegt in `build/sice` (Windows mit Visual Studio: `build\Release\sice.exe`),
daneben das eigene Tuning-Werkzeug `tuner`. Der Build kopiert die Persönlichkeitsprofile nach
`build/profiles/`, sodass die Auswahlliste `Personality` sofort funktioniert. Prüfen lässt sich der Build mit `build/sice bench`:
die letzte Zeile `Nodes: <n>` ist auf jedem Rechner gleich.

Standardmäßig wird SiCE für den Rechner optimiert, auf dem gebaut wird
(`-march=native`). Ein solches Programm läuft auf anderen Rechnern oft nicht.
Für einen portablen Build wählt man das CPU-Ziel mit `-DSICE_ARCH=<Wert>`:

| Wert | Läuft auf |
| :-- | :-- |
| `native` (Standard) | nur dem Build-Rechner (am schnellsten) |
| `apple-silicon` | allen Macs mit Apple Silicon |
| `x86-64-avx2` | x86-64-Rechnern mit AVX2 (Intel ab Haswell, AMD ab Zen) |
| `generic` | jedem 64-Bit-Rechner (am langsamsten) |

Beispiel: `cmake -B build-generic -DCMAKE_BUILD_TYPE=Release -DSICE_ARCH=generic`.

**Ein Programm für alle x86-64-Prozessoren** (Linux, und Windows mit MinGW-w64):

```sh
tools/universal-build.sh      # erzeugt build-universal/sice
```

Das Programm enthält die Engine zweimal, für `x86-64-avx2` und für `generic`, und wählt beim
Start die passende. Beide sind so schnell wie die getrennt gebauten Programme und liefern
dieselbe `bench`-Knotenzahl. `sice --cpu` zeigt, welche läuft; mit der Umgebungsvariable
`SICE_CPU=generic` läuft die langsamere auch auf neuen Prozessoren. Nötig sind GCC ab Version 12
und GNU binutils, für den Trainingslauf außerdem ein Rechner mit AVX2 (`PGO=0` baut ohne
Training).

**Ein Programm für Macs mit Apple Silicon und Intel:** `tools/macos-universal-build.sh` erzeugt
`build-universal/sice` als Universal-Programm für macOS. Nötig sind ein Mac mit Apple Silicon und
Rosetta.

Release-Builds nutzen Link-Time-Optimierung, wo der Compiler sie unterstützt (etwa +4 % Knoten
pro Sekunde auf Apple Silicon, gleiche `bench`-Knotenzahl). `-DSICE_LTO=OFF` schaltet sie ab;
Sanitizer-Builds nutzen sie nie.

### Profilgeführter Build (PGO)

Ein profilgeführter Build ist etwas schneller. Als Trainingslauf dient `bench`. Nur mit GCC
und Clang/AppleClang (nicht MSVC); Clang braucht `llvm-profdata`, das unter macOS mit Xcode
kommt.

```sh
tools/pgo-build.sh            # erzeugt build-pgo/sice
```

Mit einem vorhandenen Build-Ordner macht `cmake --build build --target profile-build` (oder
`make profile-build` im SiCE-Ordner) dasselbe in `<build>/build-pgo`. Weitere CMake-Argumente
werden weitergereicht, z. B. `tools/pgo-build.sh build-pgo -DSICE_ARCH=apple-silicon`. Die
Schritte gehen auch einzeln mit `-DSICE_PGO=GENERATE`, `sice bench` und `-DSICE_PGO=USE`
(Profilordner `-DSICE_PGO_DIR`, Standard `<build>/pgo`). Der Gewinn hängt von Compiler und
CPU ab; `bench` zeigt dieselben `Nodes` wie der normale Build. Gemessen: Apple Clang 21 auf
einem iMac etwa +9 % Knoten pro Sekunde, GCC unter Linux etwa +1 % bis +6 %. Die Release-Pakete
für Linux und macOS werden so gebaut, das Windows-Paket ohne Trainingslauf.

### Tuning-Build

`-DSICE_TUNE=ON` zeigt die tunebaren Suchkonstanten als UCI-Optionen an, für SPSA-Tuning mit
OpenBench oder `tools/spsa/spsa.py` (siehe `help_de.md`, *Die Suche tunen*). Zum Spielen den
normalen Build verwenden.

### Zwei Builds vergleichen

`python3 tools/sprt/sprt.py start --new build/sice --base <alter Build>/sice` lässt den neuen
Build mit fastchess gegen den alten spielen, bis ein statistischer Test (SPRT) entscheidet, ob
die Änderung ein Gewinn ist (siehe `help_de.md`, *Eine Änderung testen*).

Eine Seite für das Heimnetz zeigt die laufenden Tests mit Live-Brettern: siehe
[`tools/watch/README.md`](tools/watch/README.md).

### Sanitizer-Build

`-DSICE_SANITIZE=address,undefined` baut SiCE mit AddressSanitizer und
UndefinedBehaviorSanitizer (jede `-fsanitize=`-Liste ist möglich, z. B. `thread`). Die Schalter
`USE_ADDRESS_SANITIZER`, `USE_UNDEFINED_SANITIZER`, `USE_THREAD_SANITIZER` und
`USE_MEMORY_SANITIZER` (`=ON`) bewirken dasselbe. Der gesamte Engine-Code wird instrumentiert
(Kernbibliothek, Fathom und Programm). MemorySanitizer braucht clang unter Linux; sonst bricht
CMake mit einer klaren Meldung ab (Apple clang hat keinen MemorySanitizer). Einen eigenen Build-Ordner verwenden und vom
Projektverzeichnis aus konfigurieren:

```sh
cmake -B build-asan -DCMAKE_BUILD_TYPE=Debug -DSICE_ARCH=generic -DSICE_SANITIZE=address,undefined
cmake --build build-asan -j
```

### Selbstprüfung der Zugsortierung

Mit `-DSICE_CHECK_MOVEPICKER=ON` vergleicht jeder Knoten der Suche die Züge aus der Zugsortierung
mit den legalen Zügen: Keiner darf illegal sein, doppelt kommen oder fehlen. Ein Fehler wird mit
Stellung und Zug gemeldet und beendet das Programm mit Exit-Code 1. `bench` zeigt dieselben
`Nodes` wie der normale Build und endet mit einer Zusammenfassung. Nur zum Testen, etwa 30 % langsamer.

### Statische Analyse

Für die statische Analyse mit clang-tidy schreibt `cmake -DCMAKE_EXPORT_COMPILE_COMMANDS=ON` die
Datei `compile_commands.json`. Auf macOS kommt clang-tidy mit `brew install llvm`. Homebrew
verlinkt es nicht nach `/opt/homebrew/bin` (llvm ist „keg-only“), daher
`/opt/homebrew/opt/llvm/bin` in den `PATH` aufnehmen. Die Zeile
`export PATH="/opt/homebrew/opt/llvm/bin:$PATH"` gehört in `~/.zshenv` statt in `~/.zshrc`,
damit auch Skripte und Werkzeuge ohne interaktive Shell es finden. Alternativ einmal verlinken:
`ln -s /opt/homebrew/opt/llvm/bin/clang-tidy /opt/homebrew/bin/clang-tidy`.

### Optionale Online-Dienste

`-DSICE_ONLINE=ON` fügt die UCI-Optionen `OnlineBook`, `OnlineBookLimit` und `OnlineSyzygy`
hinzu (Eröffnungsdatenbank chessdb.cn und Lichess-Tablebase-API, alle standardmäßig aus; siehe
`help_de.md`). Dieser Build braucht libcurl mit TLS: unter macOS ist es Teil des Systems, unter
Debian/Ubuntu das Paket `libcurl4-openssl-dev` installieren. Der Standard-Build
(`SICE_ONLINE=OFF`) enthält keinen Netzwerkcode.

```sh
cmake -B build-online -DCMAKE_BUILD_TYPE=Release -DSICE_ONLINE=ON
cmake --build build-online -j
```

## SiCE installieren

SiCE braucht kein Installationsprogramm. Programm und Datenordner kommen in einen gemeinsamen Ordner, zum Beispiel:

```
SiCE/
  sice            (Windows: sice.exe)
  sice.ini        optional: eigene Standardwerte, siehe „Startdatei“
  profiles/       Rodent-Persönlichkeitsprofile (*.txt) und basic.ini
  books/          Polyglot-Eröffnungsbücher (*.bin)
```

- **Profile:** Ein Dateiname in `PersonalityFile` wird wie angegeben gesucht, dann relativ zum
  Arbeitsverzeichnis, dann in `profiles/` neben dem Programm. Rodent-IV-Profile funktionieren unverändert.
  Alle `*.txt`-Dateien in `profiles/` erscheinen außerdem in der Auswahlliste `Personality`.
  Neben den Rodent-IV-Profilen gibt es mit `antihuman.txt` ein eigenes Profil von SiCE für
  Partien gegen Menschen (offene, taktische Stellungen, wenig frühe Abtausche und Remisen).
  `endgame.txt` sucht Abtausch und Vereinfachung, `swindler.txt` spekulative Verwicklungen.
- **Bücher:** `MainBookFile` und `GuideBookFile` werden wie angegeben gesucht, dann in `books/` und
  neben dem Programm. Mit `OwnBook` = true werden sie benutzt.
- **Endspieltabellen:** Die Syzygy-Dateien (`*.rtbw`, `*.rtbz`) in einen beliebigen Ordner legen und
  `SyzygyPath` darauf setzen (mehrere Ordner mit `:` trennen, unter Windows mit `;`).

### Erster Start nach dem Download

Die Download-Pakete sind nicht signiert, deshalb kann dein Rechner einmal warnen:

- **macOS** sperrt das heruntergeladene Programm („sice“ nicht geöffnet, oder der Start bleibt einfach
  hängen). Starte `sice` einmal, schließe die Meldung mit **Fertig**, öffne dann
  **Systemeinstellungen → Datenschutz & Sicherheit** und klicke weiter unten auf **Dennoch öffnen**.
  Oder hebe die Sperre im Terminal auf: `cd ` tippen (mit Leerzeichen), den entpackten Ordner in das
  Fenster ziehen, Eingabetaste drücken und einmal `xattr -d com.apple.quarantine sice` ausführen.
- **Windows** zeigt beim Doppelklick auf `sice.exe` möglicherweise „Der Computer wurde durch Windows
  geschützt“. Wähle **Weitere Informationen** und dann **Trotzdem ausführen**.

Ein Fenster von `sice`, in dem nichts steht, ist normal: SiCE wartet auf eine Schach-Oberfläche oder auf
einen Befehl wie `new`.

### SiCE in einer Schach-Oberfläche eintragen

SiCE als UCI-Engine in der Schach-Oberfläche eintragen:

- **Arena:** Engines → Neue Engine installieren → `sice` wählen, Typ UCI.
- **Cute Chess:** Tools → Settings → Engines → `+`, Command `sice`, Protocol UCI.
- **BanksiaGUI:** Engines → Add engine → `sice` wählen.
- **WinBoard / XBoard:** `sice` als Engine mit Protokollversion 2 (XBoard-Protokoll) eintragen; in XBoard z. B. `xboard -fcp sice`.

Danach die UCI-Optionen in den Engine-Einstellungen der Oberfläche setzen (`Hash`, `Threads`,
`PersonalityFile`, `OwnBook`, `MainBookFile`, `SyzygyPath`, …). Unter macOS läuft ein selbst
gebautes Programm sofort; ein kopiertes braucht eventuell `xattr -d com.apple.quarantine sice`.

## Verwendung

Die Datei `sice` als UCI-Engine in der Schach-Oberfläche eintragen. Ohne Argumente
gestartet wartet SiCE still auf eine Eingabe: `uci` startet das UCI-Protokoll, `xboard` das
XBoard-Protokoll (WinBoard, XBoard), jeder
andere Befehl (z. B. `new`) den Kommandozeilenmodus zum Spielen ohne GUI, mit Zügen in SAN
oder UCI, Zugvorschlag (`hint`, gestuft mit `hint 1` bis `hint 3`), Drohung des Gegners (`threat`), Buchzüge der Stellung (`book`), Name der Eröffnung (`opening`), Stellung in Worten (`explain`),
Daueranalyse (`analyze`), Chess960-Partien (`new 960`), Vorgabepartien (`new odds queen`), Endspieltraining (`new endgame KRK`), einem Trainingsmodus, der schwache Züge meldet (`train on`), und `why`, das erklärt, welche
Bewertungsterme den besten Zug besser machen als einen anderen. Partien lassen sich als PGN
speichern und laden (`savegame`, `loadgame`, `autosave`); SiCE bietet Remis an, nimmt es an
oder lehnt ab und gibt mit `Can resign` verlorene Partien auf (auch im XBoard-Modus, der nach
`hard` jetzt pondert). UCI-Optionen und Details stehen in [help_de.md](help_de.md). Für öffentliche Partien auf
Lichess mit gewähltem Profil und Elo-Stufe läuft SiCE über lichess-bot (siehe help_de.md,
*Playing on Lichess*).

### Kommandozeilenparameter

```
sice [Optionen] [Befehl [Argumente]]
```

| Option | Wirkung |
| :-- | :-- |
| `-h`, `--help` | Gebrauchsanweisung zeigen und beenden. |
| `-v`, `--version` | `SiCE <Version>` zeigen und beenden. |
| `--hash <MB>` | Größe der Transposition Table (`Hash`). |
| `--threads <n>` | Such-Threads (`Threads`). |
| `--profile <Datei>` | Persönlichkeitsprofil laden (`PersonalityFile`). |
| `--book <Datei>` | Eröffnungsbuch (`MainBookFile`, setzt `OwnBook` = true). |
| `--syzygy <Pfad>` | Ordner der Syzygy-Tabellen (`SyzygyPath`). |
| `--option "<Name>=<Wert>"` | Beliebige UCI-Option setzen; mehrfach möglich. |
| `--config <Datei>` | Diese Startdatei statt `sice.ini` / `~/.sice.ini` lesen; Exit-Code 2, wenn sie nicht lesbar ist. |
| `--no-ini` | Startdatei `sice.ini` (neben dem Programm) bzw. `~/.sice.ini` nicht lesen. |

| Befehl | Wirkung |
| :-- | :-- |
| `bench [Tiefe]` | Benchmark (Standardtiefe 13), endet mit `Nodes:`, `NPS:`, `Time:`. |
| `speedtest [Sekunden]` | Knoten pro Sekunde mit 1 Thread und mit allen Threads (`Threads`) samt Beschleunigung; Standard 10 s je Durchlauf. |
| `perft <Tiefe> [FEN]`, `divide <Tiefe> [FEN]` | Prüfung des Zuggenerators. |
| `eval [FEN]` | Statische Bewertung je Term (ohne FEN: Startstellung). |
| `explain [FEN]` | Stellung in Worten nach der Bewertung, geprüft durch eine kurze Suche (ohne FEN: Startstellung). |
| `epd <Datei> [ms]` | EPD-Testsuite (`bm`/`am`), `ms` je Stellung (Standard 1000), endet mit `Solved: <n>/<Anzahl>`. |
| `makebook <pgn> <bin> [plies n] [min n] [side white\|black\|both] [player Name]` | Polyglot-Buch aus PGN-Partien erzeugen, gewichtet nach Ergebnis; mit `player` nur aus den Zügen dieses Spielers. |
| `annotate <pgn> <out> [time ms] [margin cp]` | PGN-Partien kommentieren: Bewertung je Zug, Fehler mit `?`/`??` und besserer Fortsetzung, Zusammenfassung je Seite am Ende, auch je Phase und mit Bedenkzeiten, Eröffnungsname, geschätzte Leistung (Elo) für Spieler mit mindestens 10 Partien. |
| `puzzles <pgn> <out> [time ms] [margin cp]` | Trainingsaufgaben aus PGN-Partien als EPD mit `bm`: Wendepunkte, an denen ein Zug klar besser ist als alle anderen. |
| `datagen <out> <games> [depth n] [random n] [seed n] [threads n]` | Trainingsdaten für den Tuner aus Selbstspielpartien (EPD mit Ergebnis und Suchbewertung). `threads` spielt mehrere Partien gleichzeitig; Endspiele werden nach Syzygy oder den eingebauten Bitbases gewertet. |
| `tune` | Tunebare Suchkonstanten im SPSA-Format von OpenBench. |
| `checkprofile <Datei>` | Persönlichkeitsprofil prüfen, ohne es zu laden: unbekannte Optionen (mit dem ähnlichsten gültigen Namen), Werte außerhalb des Bereichs, doppelte Einträge, unlesbare Zeilen. |
| `fingerprint <Profil> [games n] [depth n] [seed n]` | Stil-Fingerabdruck: Kennzahlen eines Profils aus Selbstspielpartien (Partielänge, Remisen, Abtausch, Schachgebote, Bauernstürme, Opfer, Rochade) und Aggressivitätswerte nach dem EAS-Tool (Opfersiege, frühe Opfer, Kurzsiege, unnötige Remis, Länge der Gewinnpartien) neben den Standardwerten. |
| `playerstyle <pgn> <Spieler> [positions n] [depth n]` | Spielerstil aus PGN-Partien: Stilkennzahlen neben denen der Gegner und die Persönlichkeitsprofile, die am häufigsten dieselben Züge wählen. |

Die Optionen werden von links nach rechts ausgeführt, danach läuft der Befehl und SiCE beendet
sich. Ohne Befehl startet SiCE normal mit diesen Einstellungen; eine Oberfläche kann sie also als
Engine-Argumente übergeben, z. B. `sice --hash 256 --threads 4 --profile aggressive.txt`.
Exit-Codes: 0 Erfolg, 1 Befehl fehlgeschlagen, 2 ungültiger Aufruf.

`montecarlo [games n] [depth n] [seed n]` gibt es nur in der Konsole und im UCI-Modus, nicht als
direkten Aufruf: Der Befehl spielt viele schnelle Selbstspielpartien ab der aktuellen Stellung und
zeigt Gewinn-, Remis- und Verlustquote und die häufigsten Fortsetzungen.

## Startdatei (sice.ini)

SiCE kann seine Einstellungen beim Start aus einer Textdatei lesen. Das ist praktisch ohne
Oberfläche oder um in jeder Oberfläche dieselben Standardwerte zu haben.
[sice.example.ini](sice.example.ini) ist eine Vorlage mit allen Optionen, jeweils mit kurzer
Erklärung (auf Englisch), Standardwert und Bereich. Alle Einstellungen darin sind auskommentiert.
Die Datei ändert also nichts, solange man sie nicht bearbeitet, und unter diesem Namen lädt SiCE
sie nie von selbst.

1. `sice.example.ini` als `sice.ini` in den Ordner des Programms kopieren (bei einem selbst
   gebauten SiCE ist das `build/`) oder als `~/.sice.ini` ins Benutzerverzeichnis (Windows:
   `%USERPROFILE%\sice.ini`). SiCE liest nur die erste dieser Dateien, die es findet.
2. Das `;` vor einer Einstellung entfernen und den Wert ändern:

   ```ini
   Hash = 256
   Threads = 4
   SyzygyPath = /pfad/zu/syzygy
   ;Contempt = 0
   ```

3. SiCE neu starten. `uci` zeigt die eigenen Werte jetzt als Standardwerte.

Die Vorlage ist in diese Abschnitte gegliedert:

| Abschnitt | Inhalt |
| :-- | :-- |
| Personality profile | `Personality`, `PersonalityFile`. Bleibt am Anfang, weil das Laden eines Profils andere Optionen zurücksetzt. |
| Memory, processor, saved hash table | `Hash`, `Threads`, große Speicherseiten, Speichern und Laden der Hashtabelle |
| Time management | Zeiteinteilung: `Move Overhead`, `SlowMover`, `Ponder` und weitere |
| Playing strength and style | Spielstärke und Stil: `UCI_Elo`, `Skill Level`, menschliche Fehler, `Contempt`, `Dynamism`, `Variety` und weitere |
| Opponent, opening book, position learning | Angaben zum Gegner, Buchdateien und Buchauswahl, Lerndateien |
| Endgame tablebases, online services | `SyzygyPath` und Abfrage, eingebaute Bitbases, Online-Abfragen (nur mit `SICE_ONLINE`) |
| Analysis, protocol and output | `MultiPV`, `Detect Fortress`, `Avoid Repetitions`, Chess960, Ausgabeformat, Protokolldatei |
| Search | Reduktionen, Null Move, Monte-Carlo-Baumsuche |
| Evaluation parameters | Figurenwerte, Gewichte und Bauernterme mit den Namen aus Rodent IV |
| For developers | interne Bewertungswerte und Suchkonstanten für das Tuning |

- **Format:** `<Name> = <Wert>` oder `setoption name <Name> value <Wert>`, je Zeile eine
  Einstellung. Zeilen mit `;` oder `#` am Anfang werden ignoriert. Ein Kommentar hinter einem Wert
  ist nicht möglich.
- **Reihenfolge:** Spätere Zeilen gewinnen. Kommandozeilenparameter gehen vor der Datei, und
  Einstellungen der Oberfläche gehen vor beidem.
- **Mehrere Einstellungen:** `sice --config analyse.ini` liest stattdessen die angegebene Datei.
- **Matches und Tests:** `sice --no-ini` ignoriert jede Startdatei, damit eine persönliche
  `sice.ini` das Ergebnis nicht beeinflussen kann.

## Tests und Tuning

Was es schon gibt, um SiCE zu prüfen und abzustimmen. Alle Befehle laufen nach dem Bauen im
Projektordner; Einzelheiten stehen in der [Hilfe](help_de.md#tests-und-tuning-im-überblick) und in
[`tests/README.md`](tests/README.md). Getestet wird SiCE mit [BenchLab](https://silitho.github.io/BenchLab/de/index.html), freien
Testwerkzeugen für UCI-Engines.

| Was | Was es prüft oder tut | Aufruf |
| :-- | :-- | :-- |
| Perft | Zuggenerator: Knotenzahlen gegen Referenzwerte, auch die Kiwipete-Stellung | `build/sice perft 5`, `tests/core/perft/run_perft_tests.sh` |
| `bench` | Fingerabdruck der Suche (`Nodes`) und Tempo (`NPS`) | `build/sice bench` |
| Fuzzing | 10 000 zufällige, teils ungültige Eingabezeilen dürfen SiCE nicht abstürzen lassen | `tests/tools/fuzz/fuzz_test.sh` |
| Zeit-Tests | `go`-Parameter, Zeitgrenzen, Move Overhead, sehr knappe Uhr | `tests/core/timing/run_all_timing_tests.sh` |
| Matt-Tests | Mattbewertungen und Mattlöser (`go mate <n>`) | `tests/core/search/test_src_05_mate_values.sh`, `test_ext_83_mate_solver.sh` |
| SPRT | Ist ein geändertes SiCE stärker als das alte? | `python3 tools/sprt/sprt.py start …` |
| SPSA | Stimmt die Suchkonstanten ab (Build mit `-DSICE_TUNE=ON`) | `python3 tools/spsa/spsa.py …` |
| Texel-Tuning | Stimmt die Bewertungsparameter an Stellungen mit bekanntem Ausgang ab | `tuner`, Trainingsdaten aus `build/sice datagen …` |
| Win at Chess | 300 Taktikstellungen; zuletzt 289 gelöst bei 1 s je Stellung ([Teststatus](tests/TEST_STATUS.md)) | `build/sice epd tests/data/wac.epd 1000` |

## Automatische Builds

Der GitHub-Actions-Workflow `.github/workflows/ci.yml` läuft bei jedem Pull Request, bei jedem Push
auf `main`, bei Tags `v*` und jede Nacht. Er baut SiCE für Linux
und Windows (je ein Programm für alle x86-64-Prozessoren), für Linux auf ARM64 (statisch gelinkt,
zum Beispiel Raspberry Pi 4 und 5) und für macOS (ein Programm für Apple Silicon und Intel), führt
`perft 5` und `bench` aus und prüft, dass die Bench-Signatur auf allen Plattformen gleich ist.
Jeder Build bleibt als Download erhalten (Programm, Profile, Dokumentation und Lizenzen). Bei einem Tag
`v*` werden die vier Pakete als Zip-Dateien an ein GitHub-Release angehängt. Derselbe Workflow
führt danach die Testsuiten aus `tests/` mit den gebauten Programmen aus.

Der Job *All checks passed* fasst das Ergebnis zusammen. Ist er grün, kann ein Pull Request nach
`main` gemergt werden. Von Hand startest du den Workflow auf GitHub unter *Actions*, *SiCE CI*,
*Run workflow*; die Schalter dort wählen die zusätzlichen Tests. Hat GitHub für einen Job keinen
freien Rechner, startet `.github/workflows/rerun.yml` ihn neu. Seine Stufen:

1. **Build** auf den drei Plattformen (bei Pull Requests ohne macOS), jeweils mit Prüfung `perft 5` (4.865.609 Knoten) und `bench`.
2. **Signatur:** Die `bench`-Knotenzahl muss auf allen Plattformen gleich sein.
3. **Funktionstests** auf Linux und macOS: Perft, UCI, Suche, Bewertung, Buch, Syzygy,
   Kommandozeile, Profile und Zeitsteuerung.
4. **Security- und Windows-Tests.**
5. **Zusätzliche Tests**, jede Nacht oder auf Wunsch: EXT-Merkmale, Fuzzing, Valgrind, Performance
   (NPS, Determinismus, Speicher) und Langläufer.
6. **Release:** Nur bei einem Tag `v*` werden die Pakete als Zip-Dateien veröffentlicht.
   Danach kündigt `.github/workflows/bluesky.yml` das Release auf
   [Bluesky](https://bsky.app/profile/silitho-chess.bsky.social) an, und `.github/workflows/discord.yml`
   übernimmt jeden Bluesky-Beitrag auf den Discord-Server von SiCE.

Lokal listet `make -f Makefile.qa help` Kurzbefehle zum Bauen und für die Testsuiten
(zum Beispiel `make -f Makefile.qa test`).

## Lizenz

GPL-3, siehe [LICENSE](LICENSE). Fremdcode: chess-library und Fathom (beide MIT, gepinnte Commits) sowie Bewertungstabellen und -parameter aus Rodent IV (GPL-3); Einzelheiten in [THIRD_PARTY.md](THIRD_PARTY.md).
