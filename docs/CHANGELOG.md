# Changelog

Alle Änderungen an SiCE, die neueste zuerst. *This changelog is in German. For an overview in English see
the [README](../README.md) and the [help](../help.md).*

- `bench` ist die Knotenzahl des eingebauten Benchmarks. Bleibt sie gleich, sucht SiCE wie zuvor.
- Elo-Angaben sind Messungen im Selbstspiel mit Fehlerbereich, wenn nichts anderes dabeisteht.
- `ME-…` und `FR-…` sind interne Nummern von Tickets und Feature-Wünschen. Kürzel wie `EXT-83` oder
  `UCI-04` verweisen auf die Anforderungen in der [Spezifikation](SPEC.md).

## Ohne neue Version – 2027-01-01 – Stufe 2800 gemessen (ME-904)

- **Gemessen:** `UCI_Elo` 2800 spielt mit 2784 ± 48 Elo und bleibt unverändert (200 Partien gegen Stockfish 19, 10 s + 0,1 s). Die Hilfe nennt das Ergebnis.

## 0.3.83 – 2027-01-01 – Chess960-Stellungen auslosen (ME-359, EXT-104)

- **Neu:** Im Konsolenmodus startet `new 960` eine Chess960-Partie mit ausgeloster Grundstellung, `new 960 <Nummer>` mit einer der 960 Stellungen (0 bis 959, 518 ist die normale). `RandomSeed` legt die Auslosung fest. `UCI_Chess960` bleibt unverändert.
- **Behoben:** `savegame` kennzeichnet eine Chess960-Partie, die über `fen` begonnen wurde, jetzt auch bei ausgeschaltetem `UCI_Chess960` mit `Variant "Chess960"`.
- `bench` bleibt 4039486.

## Ohne neue Version – 2027-01-01 – Webseite: Aufgeben und eigene Bilanz (ME-420)

- **Neu auf der Webseite:** Auf [Gegen SiCE spielen](https://silitho.github.io/SiCE/de/play.html) kannst du eine Partie aufgeben, mit Nachfrage. Unter den Zügen steht deine Bilanz je Gegner mit Siegen, Remis und Niederlagen. Sie bleibt nur in deinem Browser (SPEC WEB-12 und WEB-13).

## 0.3.82 – 2026-12-31 – `UCI_Elo` ab 2200 nachgestellt (ME-896, STR-02)

- **Geändert:** Durch die neue Königssicherheit spielten die Stufen ab 2200 rund 70 bis 100 Elo zu stark (ME-739). `NpsLimit` ist jetzt 15000 statt 19500 (2200), 27000 statt 40500 (2400) und 57000 statt 86000 (2600). Die Werte dazwischen folgen mit, auch zwischen 2000 und 2200 und zwischen 2600 und 2800.
- **Gemessen** mit 0.3.81, 10 s + 0,1 s, je 200 Partien gegen Stockfish 19 mit gleicher `UCI_Elo`: 2200 → 2172, 2400 → 2369, 2600 → 2617, je ± 48 Elo.
- Bis 2000 bleiben die Stufen unverändert. 2800 ist weiter nicht gemessen und nicht angepasst.
- `bench` bleibt 4039486. SPEC, help.md, help_de.md und Tests (ME-902).

## 0.3.81 – 2026-12-30 – Zuggedächtnis der Suche neu abgestimmt (ME-817, EXT-26)

- **Geändert:** SiCE merkt sich stärker, welche ruhigen Züge gut oder schlecht waren. Der Bonus ist min(52 · Tiefe², 3188) statt min(16 · Tiefe², 1600). Die Werte stammen aus einer Bayes-Optimierung mit 8.320 Partien (ME-579).
- **Wirkung:** SPRT [0, 10], 10 s + 0,1 s, bestanden: **+19 ± 11 Elo** nach 1.142 Partien. Gemessen auf dem Stand 0.3.77, nicht zusammen mit der neuen Königssicherheit und `LazyEval`.
- `bench` jetzt **4039486**, vorher 4056713. SPEC und Tests (ME-876).
- Der dritte Wert des Laufs, die Schwelle des `HistoryPruning`, bleibt bei 4000: Dieser Schalter ist aus, der Wert hatte also weder im Lauf noch im SPRT eine Wirkung.

## 0.3.80 – 2026-12-30 – Bewertung in klar entschiedenen Stellungen abkürzen (ME-446)

- **Neu:** `LazyEval` ist eingeschaltet, mit Schwelle 400 statt 700 Centipawns: Liegt Material, Stellungstabellen,
  Bauernstruktur und Königsschild schon klar vorn, lässt SiCE die teuren Terme weg. `eval` und `explain` rechnen
  weiter vollständig.
- **Wirkung:** SPRT [−5, 0], 10+0,1, bestanden (10952 Partien, +2 ± 4 Elo, LLR 2,95): nicht schwächer, ein Gewinn
  ist nicht belegt. Gemessen auf dem Stand 0.3.77 (ME-442), nicht gegen die neue Königssicherheit aus 0.3.79.
- `bench` jetzt **4056713**, vorher 3881807. SPEC und Tests (ME-870).

## 0.3.79 – 2026-12-30 – Neue Königssicherheit (ME-342, EXT-103)

- **Anlass:** Im Vergleich mit Stockfish an 565.000 Stellungen war die Königssicherheit die größte Lücke der Bewertung.
- **Neu:** Beim Königsangriff zählen jetzt auch mehrere sichere Schachs, die Zahl der angreifenden Figuren, Angriff und Verteidigung auf dem Flügel des Königs, offene Linien zum König, ein vorgelaufener König und ein fehlender Springer in der Verteidigung. Ein Angriff ohne Dame zählt nun ebenfalls. Alle Bewertungsparameter außer den Gewichten sind neu angepasst.
- **Wirkung:** SPRT mit 10 s + 0,1 s gegen 0.3.78 bestanden, +67 ± 21 Elo nach 370 Partien (ME-738). Weil der Test früh endete, ist der wahre Wert eher kleiner. Eine frühere Messung mit 20 ms je Zug ergab +49 ± 16 Elo (1.200 Partien). Das Rechentempo bleibt fast gleich (etwa 1 bis 2 % weniger Knoten je Sekunde).
- Persönlichkeitsprofile setzen ihre Werte weiter selbst. Für nicht genannte Parameter gelten die neuen Standardwerte.
- `bench` jetzt **3881807**, vorher 4015116. SPEC, help.md, help_de.md und Tests (ME-480).

## Ohne neue Version – 2026-12-29 – Anleitung: erster Start am Mac (ME-754)

- **Neu:** READMEs, Hilfe und Download-Seite nennen auch den Weg ohne Terminal: **Systemeinstellungen → Datenschutz & Sicherheit → Dennoch öffnen**.
- **Behoben:** Die deutsche Download-Seite nennt die Felder in En Croissant wie dessen Oberfläche („Lokal“, „Binärdatei“).

## 0.3.78 – 2026-12-29 – Remisliche Turmendspiele richtiger bewertet (ME-455)

- **Geändert (EXT-101):** Turm und zwei Bauern gegen Turm zählt weniger, wenn die Bauern auf einer Linie stehen oder der verteidigende König vor weit gestellten Bauern steht. Solche Stellungen sind meist remis, SiCE zeigte aber oft drei bis vier Bauern Vorteil. Beispiel: [Partie des Lichess-Bots](https://lichess.org/QYuTSLoJ) ab Zug 73.
- **Gemessen** an den 220 Remisstellungen dieser Partie: Bewertung ohne Suche im Mittel (Median) 1,04 statt 4,16 Bauern.
- **Spielstärke** aus 5.636 Partien ab Turmendspielen, 10 s + 0,1 s: **+0,2 ± 1,3 Elo**, also kein messbarer Unterschied. Der SPRT-Test gegen eine Verschlechterung ist bestanden. Stärkere Abwertungen verloren in Kurzpartien bis zu 12 Elo und sind verworfen.
- `bench` jetzt **4015116**, vorher 4021778. SPEC, help.md, help_de.md und Tests (ME-456).

## Release 0.3.77 – 2026-12-28 – Veröffentlichung

- **Release:** 0.3.77 ist veröffentlicht, mit allem seit 0.3.76 (die Einträge zu „0.3.77“ weiter unten). Vorgezogen wegen des Absturzes unter Windows (ME-686).
- **Neu:** Die Release-Notizen stehen in `docs/releases/`, der Release-Job übernimmt sie von dort.

## Für 0.3.77 – 2026-12-28 – Windows: Ordner mit Umlauten, erster Start (ME-686, ME-677)

- **Behoben (EXT-102):** Unter Windows stürzte SiCE beim Start ab, wenn der Ordnerpfad Umlaute oder Akzente enthielt, zum Beispiel unter `C:\Users\Jörg`. In Ordnern mit anderen Schriften startete es, fand aber vermutlich seine Profile nicht. Betroffen ist auch der Release 0.3.76.
- **Neu:** READMEs, Hilfe und Download-Seite erklären die Warnungen von macOS und Windows beim ersten Start. Die Links der READMEs auf Changelog und Spezifikation funktionieren auch im Download-Paket.
- `bench` unverändert **4021778**.

## Ohne neue Version – 2026-12-28 – Webseite: News zu SiCE live (ME-656)

- **Neu:** Unter Neuigkeiten kündigt die Webseite die Seite „SiCE live“ an.

## Ohne neue Version – 2026-12-27 – BenchLab-Webseite auf Bluesky und Discord (ME-599)

- **Neu:** Ein Bluesky-Beitrag kann Links auf Wörtern und ein eigenes Bild tragen (`[Wörter](https://…)`, `--picture`). Für die Kopie nach `#announcements` lässt sich in `tools/announce/discord.json` ein eigener Text vorgeben.

## Ohne neue Version – 2026-12-27 – Verweis auf BenchLab

- Webseite (bei „Wie stark ist SiCE?“), Hilfe und READMEs nennen [BenchLab](https://silitho.github.io/BenchLab/de/index.html) als Testwerkzeug.

## Für 0.3.77 – 2026-12-27 – Dame gegen Rand- oder Läuferbauer auf der 7. Reihe (ME-571)

- **Geändert (EXT-36):** SiCE erkennt ohne Tablebases, dass Dame gegen einen Rand- oder Läuferbauern auf der 7. Reihe remis ist, wenn der König den Bauern stützt und der andere König zu weit weg ist. Bisher zeigte die Bewertung dort 7 bis 8 Bauern Vorteil.
- **Geprüft** an allen Stellungen mit diesem Material: Von 14.737 so bewerteten Stellungen mit der Dame am Zug sind 99,3 % wirklich remis.
- **Mit Suche** (100.000 Knoten, ohne Bitbases, 200 zufällige Remisstellungen): im Mittel (Median) 1,7 statt 8,4 Bauern. 84 der 200 Stellungen stehen weiter bei mindestens 3 Bauern, vorher 195. 200 gewonnene Stellungen bleiben klar gewonnen.
- In Partien wirkt das nur, bis die eingebauten Bitbases fertig gerechnet sind; danach kennt SiCE das genaue Ergebnis. `bench` unverändert **4021778**. SPEC, Hilfe und Tests (ME-572).

## Ohne neue Version – 2026-12-27 – Zuschauerseite auf Deutsch und Englisch (ME-513)

- **Neu (WATCH-16):** Die Zuschauerseite gibt es auf Deutsch und Englisch. Sie folgt der Sprache des Browsers, ein Knopf oben wechselt, `?lang=de` oder `?lang=en` legt die Sprache fest.

## Ohne neue Version – 2026-12-27 – Zuschauerseite: flache Knöpfe, kleinere Bretter

- **Behoben:** „Großbild“, „Archiv laden“ und die Knöpfe im Großbild haben nicht mehr den erhabenen Rahmen des Browsers.
- Die Bretter der Eröffnungsbilanz sind kleiner, damit man mehr Stellungen auf einmal sieht.

## Ohne neue Version – 2026-12-27 – Zuschauerseite: Seitenstart unter macOS, Ordo-Hänger

- **Behoben:** Die Seite startet unter macOS ohne rund 35 Sekunden Wartezeit.
- **Behoben:** Ordo konnte endlos rechnen, wenn nur eine Seite gewonnen hatte. Programme ohne Wertung fehlen jetzt in der Rangliste, und ein laufendes Ordo endet mit dem Server.

## Ohne neue Version – 2026-12-27 – README und Hilfe: Tests und Tuning im Überblick (ME-486)

- **Dokumentation:** README und Hilfe (Englisch und Deutsch) nennen an einer Stelle, was es zum Prüfen und Abstimmen schon gibt: Perft, `bench`, Fuzzing, Zeit- und Matt-Tests, SPRT, SPSA, Texel-Tuning und Win at Chess.

## Ohne neue Version – 2026-12-26 – Zuschauerseite: Meldungen, Autostart, Eröffnungen, Zugzeiten (ME-474 bis ME-478)

- **Neu:** Meldung auf der Seite und am Rechner, wenn ein Test endet, abbricht oder Partien nicht sauber enden.
- **Neu:** `tools/watch/autostart.py` startet die Seite unter macOS nach der Anmeldung von selbst.
- **Neu:** Eröffnungsbilanz (fast nur remis, einseitig, je Eröffnung mit ungefähren Namen) und Ausgang der Partiepaare.
- **Neu:** Zeit je Zug nach Zugnummer und als Diagramm beim Nachspielen.

## Ohne neue Version – 2026-12-26 – Zuschauerseite: Engine-Namen mit Leerzeichen (ME-473)

- **Behoben (WATCH-03, WATCH-05):** Hatten die Programme in einem Match Namen mit Leerzeichen, fehlten auf der Zuschauerseite die Warnungen (Zeitüberschreitung, Absturz, illegaler Zug) und die laufenden Partien. Läufe von `sprt.py` waren nicht betroffen.

## Ohne neue Version – 2026-12-26 – Zuschauerseite erweitert (ME-458 bis ME-469)

- **Neu:** Die Warteschlange füllt sich selbst aus vorbereiteten, laufenden und beendeten Läufen. `tools/sprt/sprt.py` kennt dafür `--title` und `--text`, merkt sich die Commits beider Programme (oder `--new-rev`, `--base-rev`) und schreibt Bewertung, Tiefe, Zeit und Knoten/s in die PGN.
- **Neu:** Verlauf der Parameter beim Tuning, Fortschritt über alle SPRT-Tests, Rangliste mit Ordo (falls vorhanden).
- **Neu:** je Test nElo, Hochrechnung des SPRT-Endes, wie die Partien endeten, auffällige Partien, Suchtiefe und Tempo je Version.
- **Neu:** Großbild, Material und 50-Züge-Zähler unter den Brettern, PGN herunterladen.

## Ohne neue Version – 2026-12-26 – Bewertung mit mehr Stellungen getunt: kein Gewinn (ME-451)

- **Versuch:** Die Bewertungsparameter wurden mit bis zu 1,55 Mio. statt 181.000 Stellungen neu angepasst. Neu dabei sind Stellungen aus der Bewertungsdatenbank von [Lichess](https://database.lichess.org/#evals) (CC0) und 331.000 aus Kurzpartien von SiCE, bewertet mit Stockfish 17.1.
- **Gemessen** gegen die Bewertung von 0.3.77 mit 2.500 Knoten je Zug:

| Trainingsdaten | Partien | Elo |
| :-- | --: | --: |
| 181.000 bisherige und 331.000 neue aus SiCE-Partien | 2.268 | −1 ± 13 |
| dazu 300.000 von Lichess, Werte um 15 % angehoben | 23.806 | +2 ± 4 |
| stattdessen 1,03 Mio. von Lichess, ebenso angehoben | 4.376 | −13 ± 9 |
| nur Lichess, 1,03 Mio. | 2.020 | −21 ± 14 |

- **Ergebnis:** Mehr Stellungen allein bringen mit den vorhandenen Termen keinen messbaren Gewinn. Ein SPRT-Test auf dem Mac mini entfiel deshalb. Die Bewertung bleibt, wie sie ist, `bench` bleibt 4017203.

## Ohne neue Version – 2026-12-26 – Zuschauerseite zu den Tests im Heimnetz (ME-445, ME-453)

- **Neu:** `tools/watch/` zeigt im Heimnetz, was der Testrechner tut: die Partie des Lichess-Bots, den Stand der Tests (Elo, LLR, Verläufe, Warnungen, Bedingungen), beendete Partien zum Nachspielen, die Auslastung, ein Archiv und die Warteschlange mit Zeitbalken.
- **Neu:** Bretter, Uhren, Bewertung, Tiefe und Zugfolge der laufenden Testpartien. `tools/sprt/sprt.py` protokolliert dafür jetzt die Engines mit (etwa 1 MB je Partie, abschaltbar mit `--no-live`). Gemessen an je 4 × 60 Partien bei 2 s + 0,02 s: kein erkennbarer Unterschied im Tempo, keine Zeitverluste.

## Ohne neue Version – 2026-12-26 – SiCE live: Bewertung, Material und Bilanz (ME-448 bis ME-450)

- **Neu:** SiCE bewertet auf [SiCE live](https://silitho.github.io/SiCE/de/live.html) die Stellungen im Browser mit: Balken neben dem Brett und Kurve über die Partie. Das ist nicht die Bewertung des Bots während der Partie, und man kann es abschalten.
- **Neu:** Bei jedem Spieler stehen die geschlagenen Figuren und der Materialvorsprung.
- **Neu:** Die Namen führen zum Profil auf Lichess. Darunter stehen SiCEs Wertungen und die Bilanz des Tages (UTC).

## Ohne neue Version – 2026-12-26 – SiCE live: Farben erkennbar (ME-447)

- **Behoben:** Auf [SiCE live](https://silitho.github.io/SiCE/de/live.html) steht bei jedem Spieler ein weißer oder schwarzer Punkt und das Wort „Weiß“ oder „Schwarz“.

## Ohne neue Version – 2026-12-26 – Webseite: SiCE live (ME-438)

- **Neu:** Die Seite [SiCE live](https://silitho.github.io/SiCE/de/live.html) zeigt die laufende Partie des Lichess-Bots Silitho auf eigenem Brett, mit Uhren und Zugliste zum Zurückblättern. Spielt der Bot gerade nicht, zeigt sie seine letzte Partie. Lichess gibt die Züge leicht verzögert heraus.
- Die Seite holt die Partie direkt von Lichess. Am Programm und am Bot ändert sich nichts.

## Ohne neue Version – 2026-12-25 – Webseite: Verweise auf Profile und Befehle (ME-434 bis ME-437)

- **Neu auf der Webseite:** Namen von Gegnern führen zum jeweiligen Steckbrief in der Doku, die Einträge auf der Seite zu den Funktionen direkt zum passenden Befehl oder zur Option.
- **Geändert:** Die Seite [Gegen SiCE spielen](https://silitho.github.io/SiCE/de/play.html) hat mehr Platz. Die Namen der Gegner stehen in normaler Schrift.
- Am Programm ändert sich nichts.

## Ohne neue Version – 2026-12-25 – Webseite: Artikel zu den 40 Gegnern (ME-433)

- **Neu:** Unter den [Neuigkeiten](https://silitho.github.io/SiCE/de/news.html) steht ein Beitrag zum Artikel [Die 40 Gegner von SiCE](https://silitho.github.io/SiCE/de/opponents.html), deutsch und englisch, mit Links in die Doku.

## Ohne neue Version – 2026-12-25 – Wiki: Englisch als Standard (ME-432)

- **Geändert:** Die Seitenleiste im [Wiki](https://github.com/silitho/SiCE/wiki) ist englisch und verlinkt die [deutsche Übersetzung](https://github.com/silitho/SiCE/wiki/Startseite). Jede Seite verlinkt ihre Übersetzung.

## Ohne neue Version – 2026-12-25 – Hilfe, Doku und Wiki auf Deutsch (ME-430)

- **Neu:** [help_de.md](../help_de.md) ist die ganze Hilfe auf Deutsch. Die deutsche [Doku-Seite](https://silitho.github.io/SiCE/de/docs.html) ist damit ganz deutsch, und das [Wiki](https://github.com/silitho/SiCE/wiki/Startseite) hat deutsche Seiten neben den englischen.

## Ohne neue Version – 2026-12-25 – Serie zu den Gegnern (ME-431)

- **Neu:** Die Serie „Meet your opponent“ stellt auf Bluesky und in `#general` auf Discord sechs Mal ein Profil vor, dienstags und freitags, je mit Bild (Workflow *Opponent series*, `tools/series/series.json`).

## Ohne neue Version – 2026-12-25 – Steckbriefe der 40 Gegner (ME-351)

- **Neu in der Doku und im Wiki:** Jedes der 40 Profile hat einen Steckbrief mit Beinamen, Stil, Aufgabe für dich und gemessenen Zahlen, in fünf Gruppen, auf Deutsch und Englisch ([Doku](https://silitho.github.io/SiCE/de/docs.html#opponent-profiles), [Wiki](https://github.com/silitho/SiCE/wiki/Gegner-Steckbriefe)).
- Die Doku der Webseite gibt es dafür auch als deutsche Seite. Der übrige Text dort bleibt Englisch.

## Ohne neue Version – 2026-12-25 – Analyse beim Spielen im Browser (ME-412)

- **Neu auf der Webseite:** Auf [Gegen SiCE spielen](https://silitho.github.io/SiCE/de/play.html) zeigt der Knopf „Analyse“ die Bewertung und die 3 besten Varianten, immer mit voller Stärke. Mit Vor und Zurück gehst du durch die laufende Partie, ohne sie zu verändern, und eine eigene Stellung lässt sich als FEN einfügen (SPEC WEB-01 bis WEB-04).
- Der Code von SiCE ist unverändert. Für den Browser ist nur die Ausgabe der Varianten in Kurzschrift dazugekommen (`web/`).

## Ohne neue Version – 2026-12-25 – Webseite: Layout (ME-414, ME-425)

- **Geändert auf der Webseite:** Der Text nutzt die ganze Breite, bevor er umbricht. Auf [Gegen SiCE spielen](https://silitho.github.io/SiCE/de/play.html) ist mehr Platz zwischen Logo und Überschrift.

## Ohne neue Version – 2026-12-25 – Beiträge in die Discord-Kanäle (ME-409)

- **Neu:** Der Workflow *Discord post* schickt vorbereitete Beiträge mit Bild (`tools/discord/posts.json`) in `#welcome`, `#general`, `#help`, `#bugs-and-ideas` und `#games`, je Kanal mit eigenem Webhook.

## Ohne neue Version – 2026-12-25 – Webseite: Neuigkeit zu 0.3.76 (ME-407)

- **Neu auf der Webseite:** Unter den [Neuigkeiten](https://silitho.github.io/SiCE/de/news.html) steht ein Beitrag zu 0.3.76. Die Seite zu den Funktionen nennt jetzt auch die Eröffnungsnamen, die Antworten auf Deutsch (`Language`) und das Spielen im Browser.

## Ohne neue Version – 2026-12-25 – Release-Meldungen mit #ChessSky

- Die Meldung zu einem neuen Release auf Bluesky und Discord trägt jetzt auch den Hashtag `#ChessSky`.

## 0.3.77 – 2026-12-25 – Erklärungen berichtigt (ME-428), `why` ohne Widerspruch, Spielseite merkt sich Einstellungen (ME-387, ME-401)

- **Behoben (EXT-84, ME-428):** `explain` prüft sein Urteil jetzt mit einer kurzen Suche. Hängt eine Figur oder läuft ein Abtausch, folgt eine zweite Zeile wie `A short search sees it differently: Black is slightly better (-0.66).`, bei einem Matt `A short search finds a mate: White mates in 2.` In 300 Stellungen aus Amateurpartien nannte das Urteil vorher 16-mal die falsche Seite, mit der zweiten Zeile in keinem Fall mehr (verglichen mit Stockfish 16).
- **Behoben (EXT-84, ME-428):** Ein Bauer, der frei vorrücken kann, heißt nicht mehr rückständig. Gefesselte Angreifer zählen nicht mehr als Drohung. „Die Freibauern sprechen für Weiß“ erscheint nicht mehr, wenn Weiß gar keinen hat. Auf Deutsch beginnen Sätze nach dem Doppelpunkt groß.
- **Behoben (EXT-52, ME-428):** `why` vergleicht nicht mehr mitten in einem Abtausch. Führt ein Zug ins Matt, nennt SiCE die Mattvariante, zum Beispiel `After Ke8 comes mate in 2: Qg8+ Rf8 Bg6#`.
- **Behoben (EXT-85, ME-428):** `hint 1` sagt nicht mehr „ein Opfer“, wenn SiCE das Material sofort zurückgewinnt.
- **Behoben (EXT-52, ME-387):** `why` nannte manchmal einen „besten“ Zug, der nicht höher bewertet war als der gespielte. Jetzt steht dort `SiCE finds nothing better than Nf3.`, auf Deutsch `SiCE findet nichts Besseres als Nf3.`
- **Behoben auf der Webseite (ME-401):** [Gegen SiCE spielen](https://silitho.github.io/SiCE/de/play.html) behält Gegner, Stufe, Farbe und Bedenkzeit auch dann, wenn du die Seite ohne Zug neu lädst. Ein Patt heißt dort jetzt „Patt. Remis.“ statt nur „Remis.“
- **Neu (EXT-100, ME-410):** Das macOS-Paket ist ein Universal-Programm für Apple Silicon und Intel (`sice-macos-universal.zip`, bisher `sice-macos-apple-silicon.zip`). Selbst bauen: `tools/macos-universal-build.sh`.
- **Neu (EXT-100, ME-410):** Zusätzliches Paket für Linux auf ARM64 (`sice-linux-arm64.zip`), statisch gelinkt, zum Beispiel für Raspberry Pi 4 und 5 mit 64-Bit-System.
- **Behoben (EXT-58, EXT-65, ME-443):** Zwei ausgeschaltete Suchtechniken halten jetzt die Bedingungen der SPEC ein: `HistoryPruning` überspringt im Schach keine Züge mehr, `CounterMovePruning` keine in PV-Knoten. Auf das Spiel wirkt das erst, wenn jemand sie einschaltet. Ein neuer Test prüft die Bedingungen (ME-444).
- **Behoben (STR-02, ME-452):** Mit `UCI_Elo` kommt der Zug bei `go depth` und `go nodes` ohne Uhr jetzt sofort. Bisher bremste die Knotengrenze der Stufe auch dort: Bei Elo 1200 dauerten 1000 Knoten rund 24 s, obwohl derselbe Zug herauskam. Partien mit Uhr und die Option `NpsLimit` bleiben unverändert.
- **Behoben (EXT-60, ME-442):** Ein klar bester Zug, den die Suche um 2 Halbzüge verlängern soll, wurde bei Rochaden, Freibauernvorstößen und manchen Schlagzügen wieder nur um 1 verlängert. Jetzt bleibt es bei 2. Der SPRT-Test gegen Verlust ist nach 4260 Partien bestanden (+2,0 ± 5,9 Elo), ein Gewinn ist damit nicht belegt.
- **Folge für `Detect Fortress` (EXT-74, ME-442):** Der Zeitpunkt der Festungsmeldung kann sich verschieben. In einer Teststellung mit Dame gegen Turm kommt sie bei Tiefe 29 statt 21.
- `bench` jetzt **4021778**. SPEC, help.md und Tests (ME-408, ME-411, ME-444).

## 0.3.76 – 2026-12-25 – XBoard meldet beendete Partien auch ohne eigenen Zug (ME-402 bis ME-404)

- **Behoben (EXT-23, ME-402):** Auf `go` in einer beendeten Partie und auf einen Zug des Gegners, der die Partie beendet, antwortet SiCE im XBoard-Protokoll jetzt mit der Ergebniszeile, zum Beispiel `1-0 {White mates}`. Bisher kam keine Ausgabe.
- **help.md ergänzt (ME-403):** `hint` gibt in XBoard nichts aus, wenn es weder einen erwarteten Antwortzug noch einen Buchzug gibt.
- **Behoben (EXT-99, ME-404):** Das deutsche Thema heißt jetzt `zwangsläufig Material gewinnen`.
- Suche und Spielstärke unverändert, `bench` bleibt 4017203.

## 0.3.75 – 2026-12-24 – Meldung bei leerem oder beschädigtem Eröffnungsbuch (ME-392 bis ME-395)

- **Neu (BOK-09, ME-395):** Ist ein Eröffnungsbuch leer oder beschädigt, meldet SiCE das jetzt (`book is empty` bzw. `book is damaged`) und spielt ohne dieses Buch. Bisher nahm SiCE solche Dateien ohne Hinweis an. Als beschädigt gilt auch ein unvollständig heruntergeladenes Buch, wenn der letzte Eintrag abgeschnitten ist.
- **help.md berichtigt:** Die Beispiele zu `eval` (ME-392) und `explain` (ME-393) zeigen wieder die Ausgabe der aktuellen Version. Beim XBoard-Protokoll sind alle sechs Optionen genannt, die nicht als `feature option` gemeldet werden (ME-394).
- Suche und Spielstärke unverändert, `bench` bleibt 4017203. SPEC und Tests (ME-396).

## Ohne neue Version – 2026-12-24 – Bedenkzeit nach Knotenanteil gemessen (ME-220)

- **Neuer Compile-Schalter `NodeShareTime`, aus:** SiCE denkt damit länger nach, wenn der beste Zug nur einen kleinen Teil der Knoten bekommen hat, und kürzer, wenn er klar ist (FR-157, EXT-71).
- **Kein Gewinn:** Der SPRT-Test gegen 0.3.68 endete nach 6220 Partien mit −0,5 ± 4,9 Elo. Das Programm spielt deshalb unverändert, `bench` bleibt 4017203.

## Ohne neue Version – 2026-12-24 – Tipps beim Spielen im Browser (ME-388)

- **Neu auf der Webseite:** Auf [Gegen SiCE spielen](https://silitho.github.io/SiCE/de/play.html) hilft der Knopf „Tipp“ schrittweise: erst das Thema, dann die Figur, dann der Zug. SiCE rechnet dafür immer mit voller Stärke, auch wenn der Gegner schwächer eingestellt ist.
- Erklärungen, Zugprüfung und Tipps erscheinen auf der deutschen Seite jetzt auf Deutsch (Option `Language` aus 0.3.74).
- Der Code von SiCE ist unverändert.

## 0.3.74 – 2026-12-24 – Erklärungen und Tipps auf Deutsch (FR-193, ME-345)

- **Neu (EXT-99):** Mit der Option `Language` = `German` antworten `explain`, `why` und `hint` (auch `hint 1` bis `hint 3`) auf Deutsch, zum Beispiel `Weiß hat einen Turm mehr (+6.81).` oder `Thema: ein Doppelangriff`. Standard bleibt Englisch.
- In der Konsole schaltet `setoption name Language value German` um, dauerhaft geht es mit `Language = German` in der `sice.ini`.
- Aussagen, Zahlen und Züge sind in beiden Sprachen gleich. Züge bleiben in englischer Kurzschrift (`Nf3`), denn so liest SiCE sie auch ein. Alle anderen Ausgaben bleiben englisch.
- Suche und Spielstärke unverändert, `bench` bleibt 4017203. SPEC, README, help.md und Tests.

## Ohne neue Version – 2026-12-24 – Im Browser gegen SiCE spielen (ME-385, ME-386)

- **Neu auf der Webseite:** Auf [Gegen SiCE spielen](https://silitho.github.io/SiCE/de/play.html) läuft SiCE direkt im Browser, ohne Installation und ohne Konto. Gegner, Stufe, Farbe und Bedenkzeit sind wählbar, dazu erklärt SiCE die Stellung und prüft den letzten eigenen Zug.
- SiCE wird dafür mit Emscripten nach WebAssembly übersetzt (`web/`). Das passiert bei jedem Bau der Webseite. Eine Partie in Chromium, Firefox und WebKit prüft die Seite vor dem Veröffentlichen.
- Der Code von SiCE ist unverändert, `bench` ergibt auch im Browser 4017203. Dort rechnet SiCE mit einem Thread und ohne Bitbases, die Elo-Stufen sind ein Richtwert.
- THIRD_PARTY.md, README, README_de und help.md.

## Ohne neue Version – 2026-12-24 – Release-Meldungen kommen auch in Discord an (ME-363)

- **Behoben:** Die Meldung zu 0.3.69 erschien auf Bluesky, aber nicht in Discord. GitHub startet nach einem Workflow, den ein Release ausgelöst hat, keinen weiteren von selbst. Der Workflow *Bluesky* überträgt den Beitrag jetzt selbst nach Discord und wird rot, wenn das nicht klappt.
- Beiträge aus der Bluesky-App holt weiter ein geplanter Lauf ab, jetzt dreimal statt einmal pro Stunde vorgesehen. GitHub lässt solche Läufe oft aus, es kann also einige Stunden dauern.

## 0.3.73 – 2026-12-24 – Keine simulierte Bedenkzeit bei fester Suchtiefe (ME-381)

- **Behoben (EXT-11):** Mit `UCI_LimitStrength` und Uhr wartete SiCE auch dann mit dem Zug, wenn zusätzlich eine feste Tiefe vorgegeben war (`go wtime … depth …`, in XBoard `sd`). Jetzt kommt der Zug sofort nach der Suche, wie schon bei `nodes`. Das gilt auch für Buchzüge.
- Ohne feste Tiefe oder Knotenzahl ändert sich nichts, `bench` bleibt 4017203. SPEC und help.md.

## 0.3.72 – 2026-12-24 – Aufgegebene und remis vereinbarte Partien werden gespeichert (ME-377, ME-378, ME-379)

- **Behoben (EXT-63):** `autosave` speicherte Partien nicht, die durch Aufgabe von SiCE oder ein vereinbartes Remis endeten. `savegame` schrieb danach das Ergebnis `*`. Beide schreiben jetzt das richtige Ergebnis. `autosave` speichert außerdem auch Partien, die nach einer schon gespeicherten Partie mit `endgame` beginnen.
- **Behoben:** `sice --help` nannte `montecarlo` als direkten Aufruf, den es nicht gibt. Der Befehl wertet die aktuelle Stellung aus und bleibt in der Konsole und im UCI-Modus.
- **Behoben (EXT-85):** `hint 1` nannte `give check`, wenn ein Schachgebot ein drohendes Matt abwehrt. Jetzt heißt es `stop a mate threat`, wie in der SPEC beschrieben.
- Suche und Spielstärke unverändert, `bench` bleibt 4017203. SPEC und help.md.

## 0.3.71 – 2026-12-24 – Buch beachtet `searchmoves`, sehr große Zahlen werden begrenzt (ME-364, ME-365, ME-366)

- **Behoben (UCI-05, BOK-02):** Mit Eröffnungsbuch spielte `go … searchmoves` den Buchzug, auch wenn er nicht in der Liste stand. Mit `searchmoves` wird das Buch jetzt nicht mehr befragt.
- **Behoben (UCI-11):** Sehr große Zahlen bei `spin`-Optionen, zum Beispiel `Threads` mit 16 oder mehr Stellen, wurden als ungültig abgelehnt. Jetzt werden sie wie andere zu große oder zu kleine Werte auf die Grenze gesetzt, mit Warnung.
- **Klargestellt (BOK-08):** Die begrenzte Buchtiefe gilt auch, wenn nur `NpsLimit` (1 bis 100000) gesetzt ist. Das Verhalten ist unverändert, die SPEC nannte es bisher nicht. Der Befehl `book` nennt in diesem Fall jetzt `book depth of the NpsLimit reached` als Grund.
- Suche und Spielstärke unverändert, `bench` bleibt 4017203. SPEC und help.md.

## 0.3.70 – 2026-12-24 – Elo-Stufen neu abgestimmt (ME-330)

- **Die `UCI_Elo`-Stufen treffen ihre Zahl jetzt deutlich genauer (STR-02):** Bisher kamen Tempo und Bewertungsrauschen aus der Formel von Rodent IV. Damit spielten schwache Stufen zu stark und starke zu schwach, zwischen 1200 und 1600 war kein Unterschied messbar. Jetzt stehen gemessene Werte in einer Tabelle.
- **Ursache:** Die erste Suchtiefe läuft immer ungebremst. Bei 10 s + 0,1 s rechneten deshalb alle Stufen von 800 bis 1400 gleich tief. Unterhalb von 1500 trennt sie nun ein stärkeres Rauschen (`EvalBlur`), darüber steigt das Tempo anders als bisher.
- **Gemessen** auf dem Mac mini (M4) mit 0.3.68 und der neuen Tabelle, 10 s + 0,1 s, je 200 Partien gegen Stockfish 19 mit `UCI_Elo`, etwa ± 50 Elo, keine Zeitverluste:

| Stufe | vorher (0.3.65) | jetzt | Abweichung |
| --: | --: | --: | --: |
| 1200 | 1428 | 1181 | −19 |
| 1400 | – | 1416 | +16 |
| 1600 | 1438 | 1539 | −61 |
| 1800 | – | 1776 | −24 |
| 2000 | 1745 | 2021 | +21 |
| 2200 | – | 2193 | −7 |
| 2400 | – | 2456 | +56 |
| 2600 | – | 2653 | +53 |

- **Grenzen:** Die Stufen unter 1200 und über 2600 sind nicht selbst gemessen. Mit längerer Bedenkzeit spielen die Stufen stärker als ihre Zahl.
- Volle Stärke unverändert, `bench` bleibt 4017203. SPEC, help.md, README und README_de.

## 0.3.69 – 2026-12-24 – Eröffnungsnamen, Auswertung nach Phasen und Bedenkzeit (ME-357, ME-355)

- **Neu (EXT-97):** SiCE nennt ECO-Code und Namen der Eröffnung: in der Konsole, sobald sie sich ändert, und mit dem Befehl `opening`, in `savegame` und `autosave` als Tags `ECO` und `Opening`. `annotate` ergänzt fehlende Tags. Die 3865 Namen stammen von Lichess (CC0), sind englisch und im Programm enthalten. Zugumstellungen werden erkannt.
- **Neu (EXT-98):** `annotate` zeigt mittleren Verlust und Fehler getrennt nach Eröffnung, Mittelspiel und Endspiel. Enthält die PGN Uhrzeiten (`%clk`), kommen die Bedenkzeit für gute und für markierte Züge und der längste Denkzug hinzu. Ab 10 Partien eines Spielers folgt sein mittlerer Verlust je Phase über alle Partien.
- Suche und Spielstärke unverändert, `bench` bleibt 4017203. SPEC, README, README_de, help.md, THIRD_PARTY.md und Webseite.

## Ohne neue Version – 2026-12-24 – Spielerprofile aus echten Partien: kein brauchbarer Gewinn (ME-318)

- **Versuch:** Die Bewertungsgewichte wurden so angepasst, dass der gespielte Zug eines Spielers besser abschneidet als die Alternativen. Grundlage waren Partien von Tal, Petrosjan, Karpow und Kasparow aus der Sammlung von PGN Mentor (nicht im Repository). Ein Viertel der Partien diente nur zum Messen.
- **Gleicher Zug wie der Spieler** auf den zurückgehaltenen Partien, Suchtiefe 5, Zahlen in Prozent:

| Spieler | Stellungen | Standardwerte | Rodent-Profil des Spielers | gelerntes Profil des Spielers | gelernte Profile der drei anderen |
| :-- | :-- | :-- | :-- | :-- | :-- |
| Tal | 17.470 | 38,0 | 35,0 | 38,3 | 38,2 bis 38,5 |
| Petrosjan | 12.622 | 34,0 | 34,2 | 34,9 | 34,7 bis 34,8 |
| Karpow | 17.000 | 36,2 | 36,0 | 36,8 | 36,5 bis 36,6 |
| Kasparow | 16.237 | 37,0 | 35,5 | 37,6 | 37,3 bis 37,8 |

- **Ergebnis:** Im Mittel treffen die gelernten Profile 0,6 ± 0,3 Punkte öfter als die Standardwerte, bei Tal ist der Gewinn nicht gesichert (+0,3 ± 0,5). Das Profil des Spielers selbst ist dabei nicht messbar besser als die Profile der drei anderen (+0,1 ± 0,2 Punkte). Gelernt wird also, wie Meister spielen, kaum der Stil eines einzelnen. Die Bewertung allein reicht dafür nicht aus.
- **Gegenprobe:** Mit Zügen des Rodent-Profils `tal` statt echter Partien gewinnt dasselbe Verfahren 2,4 ± 0,9 Punkte. Einen so deutlichen Stil würde es also erkennen.
- **Stil und Stärke:** Im `fingerprint` (400 Partien) liegt das gelernte Tal-Profil nah an den Standardwerten, zum Beispiel 3,0 statt 3,1 Opfer je 100 Halbzüge; das Rodent-Profil `tal` kommt auf 8,2, Tal selbst auf 3,0 je 100 eigene Züge. Gegen die Standardwerte mit 3.000 Knoten je Zug (je 2.000 Partien): gelerntes Profil −6 Elo (−20 bis +8), Rodent-Profil `tal` −250 Elo (−268 bis −232).
- Es kommen keine neuen Profile hinzu, die Rodent-Profile bleiben unverändert. help.md nennt bei `playerstyle` jetzt Messwerte für menschliche Spieler.

## 0.3.68 – 2026-12-24 – Bewertung an Stockfish angepasst, neue Drohungsterme (ME-309)

- **Anlass:** Von 119 Verlusten gegen Arasan (1000 Partien, 0.3.65) kippten 109 mit Damen oder Türmen auf dem Brett. In 57 nachgerechneten Partien sah SiCE den Nachteil im Mittel (Median) erst 5,5 Züge nach Stockfish 17.1. Eine einzelne Lücke war nicht zu finden, die Bewertung lag insgesamt daneben.
- **Neu (EXT-96):** Sechs Terme für Drohungen nach dem Vorbild von Stockfish 11, darunter ungedeckte und mehrfach angegriffene Figuren, Angriffe durch Bauern und durch einen Bauernzug sowie Angriffe auf die Dame. Alle Bewertungsparameter außer den Gewichten sind an 181.000 Selbstspielstellungen mit Stockfish-Bewertung angepasst.
- **Wirkung:** Der Fehler gegenüber Stockfish sinkt bei 32.000 anderen Stellungen um 7,4 %. In den Verlustpartien bleibt ein klarer Nachteil in 30 % statt 44 % der Stellungen unerkannt. SiCE rechnet dafür etwa 8 % weniger Knoten je Sekunde.
- **Spielstärke:** +58 ± 11 Elo gegen 0.3.66 mit 2.500 Knoten je Zug (2.937 Partien, fast gleiche Vorfassung). SPRT mit 6 s + 0,06 s gegen 0.3.67 bestanden: **+28 ± 17 Elo** (672 Partien). Ein so früh beendeter Test überschätzt den Gewinn eher.
- Persönlichkeitsprofile setzen ihre Werte weiter selbst. Für nicht genannte Parameter gelten die neuen Standardwerte.
- `bench` jetzt **4017203**. SPEC, help.md und sice.example.ini.

## 0.3.67 – 2026-12-24 – Taktische Helferthreads (FR-178, ME-245)

- **Neue UCI-Option `Tactical Threads` (EXT-95), Standard 0:** So viele der Threads suchen mit wenig Pruning wie im `Tactical Mode`, die übrigen normal. Der Hauptthread sucht immer normal, die Option braucht also mindestens 2 Threads.
- **Gemessen mit `epd`, 4 Threads, schwere Lichess-Aufgaben ab 2700:** kein Gewinn, die normale Suche löst am meisten.

| Suche | 400 Aufgaben, je 0,1 s, 3 Läufe | 605 Aufgaben, an denen eine kurze Suche scheiterte, je 0,25 s | dieselben 605 Aufgaben, je 1 s, Apple M4 |
| :-- | :-- | :-- | :-- |
| normal | 91,6 % | 76,2 % | 94,2 % |
| `Tactical Threads` 1 | 90,4 % | 73,2 % | 93,7 % |
| `Tactical Threads` 2 | 90,3 % | 70,6 % | – |
| `Tactical Threads` 3 | 89,1 % | 68,8 % | 92,1 % |
| `Tactical Mode` | 88,2 % | 67,9 % | 89,8 % |

- Die Option bleibt für die Analyse einzelner Stellungen, denn manche Aufgaben löst nur die Suche mit weniger Pruning.
- Suche und Spielstärke mit Standardwerten unverändert, `bench` bleibt 4271467. SPEC, README, README_de, help.md und sice.example.ini.

## Ohne neue Version – 2026-12-24 – Selbstprüfung der Zugsortierung (ME-313)

- **Neu (EXT-05):** Mit der CMake-Option `SICE_CHECK_MOVEPICKER=ON` prüft jeder Knoten im Suchbaum, dass die Zugsortierung keinen Zug illegal, doppelt oder gar nicht liefert. Ein Fehler wird mit Stellung und Zug gemeldet und beendet das Programm mit Exit-Code 1. Standard ist aus, am normalen Programm ändert sich nichts.
- **Ergebnis:** kein Fehler. `bench 16` prüft 7,0 Millionen Knoten mit 43,9 Millionen Zügen. Drei absichtlich eingebaute Fehler wurden alle erkannt.
- `bench` bleibt 4271467, auch mit der Prüfung. SPEC, README und README_de.

## 0.3.66 – 2026-12-24 – Festungen mit Dame gegen Turm werden wieder gemeldet (ME-315, ME-317)

- **Behoben (EXT-74):** Seit 0.3.65 fehlte bei `Detect Fortress` oft die Meldung bei Dame gegen Turm, weil die Bewertung durch die neuen Korrekturtabellen langsam weitersteigt. SiCE sieht jetzt auch auf die Hauptvariante: Ändert sich die Bewertung über 10 Tiefen um höchstens 5 % und kommt die stärkere Seite trotz eigener Bauern nicht mit Schlagen oder Bauernzügen voran, folgt die Meldung.
- **Gemessen:** In `6k1/5p2/6r1/8/6PK/8/8/3Q4 w` kommt die Meldung bei `go depth 26` in 18 von 20 Läufen, vorher in 2 von 20. Bei 156 weiteren Stellungen, deren Ergebnis fast immer aus Endspieltabellen bekannt ist, erkennt SiCE 8 statt 6 von 74 Remisstellungen; von 82 gewonnenen behält wie bisher eine die falsche Meldung.
- **Rücknahme:** erst, wenn sich die Bewertung um mehr als 20 cp und mehr als 10 % ändert.
- Die Meldung bleibt ein Hinweis, viele Festungen erkennt SiCE weiterhin nicht. Suche und Spielstärke sind unverändert, `bench` bleibt 4271467. SPEC und help.md.

## Ohne neue Version – 2026-12-23 – Discord-Server verlinkt, Startseite und Download (ME-333, ME-334)

- **Neu:** Der [Discord-Server von SiCE](https://discord.gg/cTgZWJwtKd) ist auf der Webseite, in README und in README_de verlinkt.
- **Geändert auf der Webseite:** „Was ist SiCE?“ steht auf der Startseite weiter oben, unter dem Download-Knopf steht „Kein Konto, keine Werbung, kein Abo, läuft offline“. Die Download-Seite nennt je System die Voraussetzungen.

## Ohne neue Version – 2026-12-23 – Bluesky-Beiträge auch auf Discord (ME-335)

- **Neu:** `.github/workflows/discord.yml` übernimmt jeden Beitrag des Bluesky-Kontos in den Kanal `#announcements` auf Discord, gleich nach dem Workflow *Bluesky* und stündlich für Beiträge aus der Bluesky-App. Jeder Beitrag erscheint nur einmal, Antworten und Reposts bleiben weg.
- Ohne das Secret `DISCORD_WEBHOOK_URL` erscheint nur ein Hinweis.

## Ohne neue Version – 2026-12-23 – Eigene Beiträge auf Bluesky (ME-331)

- Der Workflow *Bluesky* veröffentlicht von Hand auch einen freien Text mit Link-Karte (Titel, Beschreibung und Vorschaubild der verlinkten Seite, sonst die Startseite der Webseite). Derselbe Text erscheint nicht zweimal.

## Ohne neue Version – 2026-12-23 – Startseite mit Beispielpartien (ME-328)

- **Webseite:** Die Startseite zeigt drei Partien von SiCE als Tal, Petrosian und Swindler zum Durchklicken, ein Beispiel für `explain` und Einstiege zum Spielen, Üben und Auswerten eigener Partien. Die Download-Seite führt mit Bildern zur ersten Partie in En Croissant.
- **Spielstärke:** Webseite und README nennen jetzt dieselbe Messung: 3003 (2986 bis 3021) mit 0.3.64 auf der `UCI_Elo`-Skala von Stockfish 19.

## Ohne neue Version – 2026-12-23 – Webseite: Funktionen, Mitmachen, News-Feed (ME-321, ME-325 bis ME-327)

- **Neu auf der Webseite:** Seiten zu den Funktionen und zum Mitmachen, ein News-Feed zum Abonnieren (RSS) und ein Vorschaubild, wenn jemand einen Link teilt. Die Symbole zu GitHub, Bluesky und dem Feed stehen in der Fußzeile.

## Ohne neue Version – 2026-12-23 – Releases erscheinen auf Bluesky (ME-324)

- **Neu:** Nach jedem Release startet der Release-Job den Workflow `.github/workflows/bluesky.yml`. Er veröffentlicht mit `tools/release/bluesky.py` einen Beitrag mit Version und Link auf [Bluesky](https://bsky.app/profile/silitho-chess.bsky.social), je Release höchstens einmal.
- Von Hand startbar, auch als Probelauf ohne Beitrag. Ohne das Secret `BLUESKY_APP_PASSWORD` erscheint nur ein Hinweis, das Release bleibt gültig.

## Ohne neue Version – 2026-12-23 – Neustart, wenn kein Rechner frei ist (ME-316)

- GitHub bricht einen Job nach 15 Minuten ab, wenn kein Rechner frei ist, meist unter macOS. `.github/workflows/rerun.yml` startet solche Läufe neu, höchstens fünf Mal. Echte Fehlschläge bleiben rot.
- Pull Requests werden nur noch unter Linux und Windows geprüft. macOS folgt auf `main`, nachts und vor jedem Release.
- **Behoben:** Das macOS-Paket verlangte macOS 26, weil es auf einem Rechner mit dieser Version gebaut wird. Künftig läuft es ab macOS 13.

## 0.3.65 – 2026-12-23 – Weitere Correction Histories (FR-156, ME-219)

- **Drei neue Korrekturtabellen (EXT-70):** SiCE lernt während der Suche, wo die Bewertung danebenliegt, jetzt nicht mehr nur nach der Bauernstruktur, sondern auch nach den Figuren je Farbe, nach den Leichtfiguren und nach den letzten beiden Zügen. Je Tabelle ein Compile-Schalter: `NonPawnCorrection`, `MinorCorrection`, `ContinuationCorrection`.
- **SPRT gegen 0.3.60 bestanden (6 s + 0,06 s):** +8 ± 6 Elo nach 4.420 Partien (+914 =2693 −813), keine Zeitverluste. Gemessen sind alle drei Tabellen zusammen.
- **Vorauswahl mit 10.000 Knoten je Zug:** alle drei zusammen +29 ± 11 Elo, einzeln +9 bis +22 ± 18 Elo. Die Gewichte stammen aus einer Anpassung an 560.000 Suchergebnisse.
- **Tempo:** etwa 4 % weniger Knoten pro Sekunde unter Linux, im SPRT-Ergebnis schon enthalten.
- **`Detect Fortress` meldet seltener (EXT-74):** Durch die Korrekturen steigt die Bewertung in manchen Festungen langsam weiter. Blockierte Bauernketten erkennt SiCE weiter, zum Teil einige Halbzüge später, manche Festungen mit Dame gegen Turm nicht mehr. Die SPEC nennt dafür eine andere Beispielstellung.
- `bench` jetzt **4271467**. SPEC, README und README_de. Pull Request [#5](https://github.com/silitho/SiCE/pull/5).

## Ohne neue Version – 2026-12-23 – Prüfungen starten automatisch (ME-306)

- **Automatischer Start:** Der Workflow `ci.yml` läuft bei jedem Pull Request nach `main`, bei jedem Push auf `main`, bei Tags `v*` und jede Nacht unter Linux, macOS und Windows. Die langen Tests (EXT, Fuzzing, Valgrind, Leistung, Langläufer) laufen nachts oder auf Wunsch.
- **Pflichtprüfung:** Der Job *All checks passed* fasst alle Ergebnisse zusammen.
- **Sicherheit:** nur Leserechte, keine Geheimnisse für Pull Requests aus Forks, alle Actions auf einen Commit gepinnt.
- **Release-Pakete:** enthalten im Ordner `licenses/` die Lizenztexte von chess-library, Fathom und der MinGW-w64-Laufzeit, die bisher fehlten. Die Programme für Linux und macOS sind nach dem Entpacken direkt ausführbar.
- SPEC (EXT-59), README, README_de, THIRD_PARTY.md. Pull Request [#61](https://github.com/silitho/SiCE/pull/61).

## Ohne neue Version – 2026-12-23 – Wiki aus der help.md (ME-310)

- **Neu:** Das [Wiki](https://github.com/silitho/SiCE/wiki) zeigt die Hilfe auf Englisch, eine Seite je Abschnitt mit Startseite und Seitenleiste, in derselben Reihenfolge wie die Doku der Webseite.
- Gepflegt wird weiter nur die `help.md`. Ändert sie sich auf `main`, baut `.github/workflows/wiki.yml` die Seiten mit `website/wiki.py` neu.
- Wird eine dieser Seiten im Browser geändert, umbenannt oder gelöscht, stellt derselbe Lauf sie wieder her. Ohne `Home` hätte das Wiki keine Startseite.

## Ohne neue Version – 2026-12-23 – Projekt-Webseite und CHANGELOG öffentlich (ME-304, ME-305)

- **Neu:** SiCE hat eine [Webseite](https://silitho.github.io/SiCE/de/) auf Deutsch und Englisch mit Download, Neuigkeiten, Doku aus der `help.md` und Bildern von SiCE in Schachprogrammen. GitHub Pages baut sie neu, wenn sich die Webseite, die `help.md` oder die Versionsnummer ändern.
- **Neu:** Dieses CHANGELOG liegt im Repository. Für Fehler und Wünsche gibt es Formulare unter [Issues](https://github.com/silitho/SiCE/issues/new/choose).
- README und README_de beginnen mit Spielstärke, Download, Hilfe und dem Link zur Webseite.

## 0.3.64 – 2026-12-23 – Mehr Wissen über Turmendspiele (ME-292)

- **Turmendspiele (EXT-94):** Haben beide Seiten nur König, Bauern und gleich viele Türme (einen oder zwei), zählt bei Freibauern zusätzlich, welcher König näher am Umwandlungsfeld steht und ob ein Bauer auf der Nachbarlinie hilft. Randbauern zählen weniger, vom König angegriffene Bauern mehr. Fünf neue Parameter: `RE_PASSED`, `RE_KDIST`, `RE_CONN`, `RE_RPAWN`, `RE_KATT`.
- **Selbstspiel gegen 0.3.63 (4.000 Knoten je Zug):** +19 ± 7 Elo in 2.158 Partien, die im Turmendspiel beginnen. Aus normalen Eröffnungen +1 ± 3 Elo in 10.000 Partien, dort also kein messbarer Unterschied.
- **Gemessen und verworfen:** Turmendspiele nach Bauernzahl und Flügel abwerten (−13 ± 7 und −10 ± 7 Elo), alle Turmendspiele fest abwerten (normal −3 ± 4 Elo), `FiftyMoveDamping` (−6 ± 5 Elo).
- **Neu:** `tools/sprt/rook_endgames.epd` mit 1.079 Turmendspielen als Startstellungen für Messungen.
- `bench` jetzt **4483101**. SPEC, README, README_de und help.md. Pull Request [#65](https://github.com/silitho/SiCE/pull/65).

## 0.3.63 – 2026-12-23 – Material-Hash: rund 2 % mehr Tempo (FR-151, ME-234)

- **Material-Hash (EVL-05):** Jeder Such-Thread merkt sich die Summe der Materialterme je Figurenverteilung (4096 Einträge, 64 KB), ähnlich dem Pawn-Hash. Der Cache leert sich, sobald sich ein Bewertungsparameter ändert.
- **Tempo:** Mac +2,1 ± 0,5 % NPS (`bench 12`, 2 × 30 Paare im Wechsel, Kontrolle bei null). Unter Linux 0,8 % weniger Befehle.
- Bewertung und Spielweise unverändert: Suchausgaben bis Tiefe 10 in 4 Stellungen für alle Profile und geänderte `Keep*`-Werte identisch mit 0.3.62.
- Lohnt sich entgegen der Annahme im Ticket auch ohne zusätzlichen Materialterm; mit eingeschalteten Imbalance-Tabellen (weiter aus) spart er mehr.
- `bench` unverändert **4491014**. README, README_de, SPEC. Pull Request [#34](https://github.com/silitho/SiCE/pull/34).

## 0.3.62 – 2026-12-23 – Kein falsches Remis mehr beim zweiten Vorkommen einer Stellung (ME-291)

- **Behoben:** In verlorenen Stellungen meldete SiCE 0,00 und zog in eine Stellung, die in der Partie erst einmal vorgekommen war. Der Gegner konnte einfach abweichen. Stellungen aus der Partie vor der Wurzel zählen jetzt erst beim dritten Vorkommen als Remis; innerhalb der berechneten Variante (Wurzel eingeschlossen) weiter ab der ersten Wiederholung (SPEC DRW-01, neue Stellungen B12 und B13). Gilt für Alpha-Beta, Quiescence und MCTS.
- **Selbstspiel gegen 0.3.61:** 4000 Partien mit 6000 Knoten je Zug, +1529 =942 −1529, 0 ± 7 Elo. Falsche 0,00 (Gegner sieht davor und danach mindestens 8 Bauern Vorsprung): 82 vorher, 3 jetzt.
- **Abweichung vom Ticket:** Die Fassung ohne die Wurzel (wie Stockfish) brachte +5 ± 7 Elo, änderte aber `bench` und verletzte ein Kriterium der Festungserkennung (EXT-74). Deshalb zählt die Wurzel mit.
- `fingerprint` liefert andere Zahlen als bisher, weil sich die Spielweise in Partien ändert.
- `bench` unverändert **4491014**. SPEC und help.md. Pull Request [#55](https://github.com/silitho/SiCE/pull/55).

## Ohne neue Version – 2026-12-23 – Lazy SMP nach Stockfish 11, ausgeschaltet (FR-148, ME-222)

- **Drei Compile-Schalter in `src/search.cpp` (EXT-93), nur mit `Threads` > 1 wirksam:** `Breadcrumbs` (stärkere Reduktion, wo in den ersten 8 Halbzügen schon ein anderer Thread sucht), `HelpersAllDepths` (Helfer überspringen keine Tiefen), `SharedInstability` (Sollzeit nach den Wechseln des besten Zugs in allen Threads).
- **Alle drei bleiben aus:** Partien mit 4 Threads und 0,6 s + 0,025 s je Zug ergaben −31 ± 27, −20 ± 25 (je 350 Partien) und +1 ± 13 Elo (1.400 Partien). Kombinationen brachten ebenfalls keinen Gewinn.
- SiCE spielt unverändert, `bench` weiterhin **4491014**. SPEC. Pull Request [#56](https://github.com/silitho/SiCE/pull/56).

## 0.3.61 – 2026-12-23 – Geschätzte Leistung in annotate (FR-170, ME-257)

- `annotate` schätzt die Leistung eines Spielers in Elo, sobald die PGN-Datei mindestens 10 Partien von ihm enthält (ME-257, FR-170, SPEC EXT-25): `info string annotate: player <Name> games <n> avg loss <n> cp, performance about <Elo> Elo (+-270)`, ab 20 Partien `+-230`. Außerhalb von 800 bis 2400 heißt es `below 800 Elo` bzw. `above 2400 Elo`.
- Kalibriert mit 2.640 gewerteten Lichess-Partien (Blitz und Rapid) von 132 Spielern. Für eine einzelne Partie gibt es bewusst keine Angabe (Fehler rund 390 Elo). Für Engine-Partien gilt die Kurve nicht, bei verringerter Spielstärke entfällt die Angabe.
- Spielweise unverändert (bench 4491014). Pull Request [#54](https://github.com/silitho/SiCE/pull/54).

## Ohne neue Version – 2026-12-23 – Vier kleine Suchverfeinerungen, ausgeschaltet (FR-158, ME-224)

- **Nach dem Vorbild von Stockfish 15 bis 17 (EXT-92), je ein Compile-Schalter in `src/search.cpp`:** `FailHighBlend` (Fail-High-Wert mit beta mischen), `TtCutoffHistory` (History-Bonus für den TT-Zug bei einem TT-Cutoff), `LowPlyHistory` (eigene History der ersten Halbzüge), `HindsightDepth` (Tiefe nach einer Reduktion anpassen).
- **Alle vier bleiben aus:** Je 4.000 Partien gegen 0.3.60 (6.000 Knoten je Zug) ergaben −4 ± 9, +0,1 ± 9, −1,5 ± 9 und +3 ± 9 Elo. Alle außer `LowPlyHistory` zusammen: −0,1 ± 9 Elo.
- SiCE spielt unverändert, `bench` weiterhin **4491014**. SPEC. Pull Request [#50](https://github.com/silitho/SiCE/pull/50).

## Ohne neue Version – 2026-12-23 – Geschlossenheit als Bewertungsterm, ausgeschaltet (FR-152, ME-223)

- **Bewertungsterm nach Ethereal (EXT-91):** Springer und Türme zählen je nach Geschlossenheit der Bauernstellung mehr oder weniger. Vier Parameter: `N_CLOSED_MG`, `N_CLOSED_EG`, `R_CLOSED_MG`, `R_CLOSED_EG`.
- **Compile-Schalter `ClosednessTerm` bleibt aus:** Drei Parametersätze ergaben in je 4.000 Partien gegen 0.3.60 (6.000 Knoten je Zug) −0,2 ± 9, −3 ± 9 und +1 ± 9 Elo.
- SiCE spielt unverändert, `bench` weiterhin **4491014**. SPEC. Pull Request [#49](https://github.com/silitho/SiCE/pull/49).

## 0.3.60 – 2026-12-23 – Bedenkzeit nach Schwierigkeit des Zugs (ME-235)

- **Neu:** Mit `UCI_LimitStrength` und Uhr verteilt `SimulateThinkingTime` die Zeit nach der Schwierigkeit (FR-168, SPEC EXT-11).
- Einziger legaler Zug, Buchzug und klarer Rückschlag kommen nach 10–30 % der Sollzeit. Beim klaren Rückschlag endet auch die Suche früher.
- Andere Züge dauern wie bisher mindestens 50–100 %. Wechselt der beste Zug oft oder sind mehrere Züge fast gleich gut, kommen bis zu 75 % dazu, höchstens bis zum harten Zeitlimit und nicht in Zeitnot.
- 108 Partien gegen 0.3.59 mit 8 s + 0,25 s (1000, 1600, 2000 Elo): +44 =19 −45, keine Zeitverluste.
- `bench` unverändert **4491014**. Pull Request [#47](https://github.com/silitho/SiCE/pull/47).

## 0.3.59 – 2026-12-23 – Negative Zahlen bei playerstyle, puzzles und annotate (ME-283)

- **Behoben:** `playerstyle`, `puzzles` und `annotate` lehnten negative Zahlen und Zahlen mit mehr als neun Stellen mit der `usage`-Meldung ab. Sie werden jetzt wie in der SPEC beschrieben auf den nächsten erlaubten Wert gesetzt, z. B. `positions -5` auf 0.
- Alles, was keine ganze Zahl ist (`x`, `-`, `1.5`), bleibt ein ungültiges Argument mit Exit-Code 2.
- SPEC EXT-25, EXT-80 und EXT-86 sowie help.md nennen die Regel ausdrücklich.
- `bench` unverändert **4491014**. Pull Request [#45](https://github.com/silitho/SiCE/pull/45).

## 0.3.58 – 2026-12-23 – Spielstärke von Partie zu Partie (FR-181, ME-248)

- **Option `Adapt Between Games` (EXT-90, Standard aus):** wirkt nur mit `UCI_LimitStrength`. Gewinnt SiCE, spielt es in der nächsten Partie 50 Elo schwächer, verliert es, 50 Elo stärker, nach einem Remis gleich stark (800–2800).
- **Option `StrengthFile`** (Standard `sice-strength.lrn`): speichert den Stand. Er gehört zum eingestellten `UCI_Elo`; mit einem anderen Wert beginnt SiCE dort neu. Ohne `Adapt Between Games` entsteht keine Datei.
- **Ergebnis der Partie:** in der Konsole und unter XBoard bekannt. Unter UCI leitet SiCE es bei `ucinewgame` oder `quit` aus der letzten eigenen Suche ab (Matt oder mindestens ±5 Bauern, ab 5 eigenen Zügen).
- **Zusammenspiel:** `Adaptive Strength` wirkt zusätzlich innerhalb der Partie, ausgehend von der angepassten Elo. Auch der gegnerabhängige Contempt und das PGN-Feld `SiCEElo` nutzen die angepasste Elo.
- **Grenze:** Zeitüberschreitung und Aufgabe in unklarer Stellung erkennt SiCE unter UCI nicht.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC, sice.example.ini. Pull Request [#43](https://github.com/silitho/SiCE/pull/43).

## 0.3.57 – 2026-12-23 – Analyse ohne Zugwiederholungen (FR-180, ME-247)

- **Option `Avoid Repetitions` (EXT-89, Standard aus):** wirkt nur in der Analyse. Steht eine Seite mindestens 1,5 Bauern besser, zählt es in der Variante als Remis, wenn sie alle ihre Steine wieder so aufstellt wie früher in der Variante. SiCE sucht dann einen Weg, der vorankommt.
- **Warum mehr als im Ticket:** Echte Stellungswiederholungen zählten in der Suche schon immer als Remis. Störend war das Hin- und Herziehen, während der Gegner Wartezüge macht.
- **Messung** (24 Stellungen, je 5 Mio. Knoten): In drei geschlossenen Stellungen sinkt die Zahl der Rückkehrzüge in der Variante von 4, 3 und 1 auf 0.
- **Grenze:** Gewinne mit Dreiecksmanöver können später gefunden oder übersehen werden, zwei Matts (in 8 und in 16) erschienen bei gleicher Knotenzahl nur als großer Vorteil. Fällt der Vorteil unter 0,75 Bauern, hebt SiCE die Einschränkung für den Rest der Suche auf.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC, sice.example.ini. Pull Request [#40](https://github.com/silitho/SiCE/pull/40).

## 0.3.56 – 2026-12-23 – Ein Programm für alle x86-Prozessoren (FR-179, ME-246)

- **`tools/universal-build.sh` (EXT-88):** baut unter Linux und mit MinGW-w64 für Windows ein Programm, das die Engine für AVX2 und für `generic` enthält und beim Start die passende wählt. `sice --cpu` zeigt, welche läuft; `SICE_CPU=generic` erzwingt die langsamere.
- **Tempo** unter Linux (Median aus 8 Läufen, Knoten je CPU-Sekunde): AVX2 1,39 Mio. (getrennter Build 1,33 Mio.), `generic` 1,20 Mio. (1,18 Mio.), also nicht langsamer als die getrennten Pakete.
- **CI:** je ein Paket für Linux und Windows statt zwei für Linux. Das Windows-Paket entsteht mit MinGW-w64; MSVC wird nur noch als Probe gebaut.
- Der normale Build mit `cmake` und der Code der Engine sind unverändert, auf dem Mac ändert sich nichts.
- **Ungeprüft:** der geänderte CI-Workflow (keine Actions-Minuten) und ein echter Windows-Rechner (nur unter Wine gelaufen).
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#39](https://github.com/silitho/SiCE/pull/39).

## 0.3.55 – 2026-12-23 – Endspiel- und Schwindlerprofil (FR-177, ME-244)

- **`Endgame` (`profiles/endgame.txt`, EXT-87):** sucht Abtausch und Vereinfachung. Bei Zug 30 waren die Damen in 83 % der Partien getauscht, bei `Rubinstein` in 46 %, bei den Standardwerten in 50 %.
- **`Swindler` (`profiles/swindler.txt`, EXT-87):** sucht spekulative Verwicklungen. Je 100 Halbzüge 4,2 statt 2,6 Opfer und 4,5 statt 6,3 Abtausche, Remisquote 11 % statt 19 %.
- Beide stehen in `basic.ini` (Satz `all`) und damit in der Auswahlliste `Personality`. Nur Profildateien, kein neuer Code.
- **Spielstärke** gegen die Standardwerte (je 240 Partien, 4000 Knoten pro Zug, Linux): `Endgame` −81 ± 38 Elo, `Swindler` −29 ± 41 Elo.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC, profiles/README. Pull Request [#38](https://github.com/silitho/SiCE/pull/38).

## 0.3.54 – 2026-12-22 – Spielerstil aus PGN bestimmen (FR-176, ME-243)

- **`playerstyle <pgn> <Spieler> [positions n] [depth n]` (EXT-86):** zeigt die 14 Stilkennzahlen von `fingerprint` für einen Spieler und seine Gegner. Danach nennt es die fünf Persönlichkeitsprofile, die in denselben Stellungen am häufigsten den Zug des Spielers wählen, und sagt, über wie viele Profile der Vorsprung Zufall sein kann.
- **`makebook … player <Name>`:** nur die Züge dieses Spielers kommen ins Buch.
- Namen passen unabhängig von Groß- und Kleinschreibung und Reihenfolge, Initialen gelten (`Tal, M` findet `Tal, Mikhail`).
- Der Zählcode von `fingerprint` liegt jetzt in `style.cpp`, die Ausgabe ist gleich geblieben.
- **Prüfung** (Linux): Acht Profile spielten je 24 Partien. Das richtige von 39 Profilen stand dreimal auf Platz 1 und fünfmal unter den ersten zwei. An Partien von Menschen ist das nicht geprüft. Unter ASan/UBSan kein Befund.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#37](https://github.com/silitho/SiCE/pull/37).

## 0.3.53 – 2026-12-22 – Gestufte Tipps in der Konsole (FR-175, ME-242)

- **`hint 1`, `hint 2`, `hint 3` (EXT-85):** nennen nacheinander das Thema (z. B. `Theme: a double attack`), die Figur mit ihrem Feld und den Zug. Alle Stufen beziehen sich auf denselben Zug, SiCE sucht dafür nur einmal.
- Das Thema wird auf dem Brett oder an der Hauptvariante geprüft. Steckt nichts Besonderes hinter dem Zug, heißt es `improve your position`.
- `hint` ohne Zahl antwortet wie bisher. Ungültige Zusätze wie `hint 4` zeigen jetzt die `Usage:`-Zeile, vorher wurden sie ignoriert.
- **Prüfung** (Linux): In 300 WAC-Stellungen passt die Figur immer zum Zug, unter ASan/UBSan gab es keinen Befund.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#36](https://github.com/silitho/SiCE/pull/36).

## 0.3.52 – 2026-12-22 – Stellung in Worten erklären (FR-174, ME-241)

- **Neuer Befehl `explain` (EXT-84):** Er beschreibt die Stellung in kurzen englischen Sätzen: wer besser steht, welche Bewertungsterme den Ausschlag geben (der schwerste zuerst) und welche Figur jeder Seite am schlechtesten steht. Verfügbar in der Konsole, in UCI und als `sice explain [FEN]`.
- Genannt werden Terme ab 0,15 Bauern, dazu Einzelheiten vom Brett wie Freibauern, schwache Bauern, angegriffene Figuren und offene Linien.
- `explain` sucht nicht und sieht deshalb keine Taktik; dafür gibt es `hint` und `threat`.
- **Prüfung** (Linux): In 300 WAC-Stellungen stimmen Werte und Reihenfolge mit `eval` überein, farbvertauschte Stellungen ergeben dieselben Aussagen.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#35](https://github.com/silitho/SiCE/pull/35).

## 0.3.51 – 2026-12-22 – Mattlöser mit Proof-Number-Suche (FR-165, ME-233)

- **`go mate <n>` (EXT-83):** Sucht mit einer eigenen Proof-Number-Suche statt mit Alpha-Beta. Jede Antwort ist gegen alle Verteidigungen bewiesen: ein Matt in höchstens n Zügen oder `info string no mate in <n>`. Ohne Matt endet die Suche jetzt, bisher lief sie bis `stop`.
- Die Grenze steigt Zug um Zug, das erste Matt ist also das kürzeste. Dauert eine Stufe zu lange, sucht SiCE abwechselnd mit der vollen Grenze und meldet, wenn ein kürzeres Matt nicht ausgeschlossen ist.
- `MultiPV` findet weitere erste Züge (Nebenlösungen). `go mate` läuft immer in voller Stärke, auf einem Thread, ohne Buch und ohne Syzygy an der Wurzel. Zusätzlicher Speicher während der Suche: so viel wie `Hash`, mindestens 64 MB.
- **Prüfung** (Linux): gut 120.000 Zufallsstellungen gegen eine vollständige Suche ohne Unterschied. 150 WAC-Stellungen mit `go mate 8` und 1 s: 39 Matts statt 34 mit 0.3.50; bei Matts, die beide finden, ist 0.3.50 meist etwas schneller.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#33](https://github.com/silitho/SiCE/pull/33).

## 0.3.50 – 2026-12-22 – Buchzüge in der Konsole anzeigen (FR-164, ME-232)

- **Neuer Konsolenbefehl `book` (EXT-82):** Er zeigt die Buchzüge der aktuellen Stellung aus Leit- und Hauptbuch mit Gewicht und Anteil, nach Gewicht sortiert, auch bei `OwnBook false`.
- Würde SiCE das Buch in dieser Stellung nicht fragen, nennt die letzte Zeile den Grund.
- Die Gewichte stehen so in der Datei, also vor `BookFilter` und `BookLearning`.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#31](https://github.com/silitho/SiCE/pull/31).

## 0.3.49 – 2026-12-22 – Endspieltraining in der Konsole (FR-163, ME-231)

- **Neuer Konsolenbefehl `new endgame <Material>` (EXT-81):** Er startet eine zufällige Endspielstellung, z. B. `KRK`, `KQK`, `KBNK` oder `KPK` (3 bis 7 Steine). Der Mensch spielt Weiß, SiCE verteidigt. Syzygy oder die eingebauten Bitbases prüfen, dass Weiß gewinnt; ohne Tabelle meldet SiCE `Result unknown`.
- SiCE gibt im Training nicht auf, auch nicht mit `Can resign`. `train on` meldet Züge, die den Gewinn vergeben.
- **Bitbases in der Konsole (EXT-18):** SiCE berechnet sie jetzt auch vor eigenen Zügen in der Konsole. Bisher geschah das nur in UCI und XBoard.
- Während `analyze` wurde bei `new odds …` der Zusatz ignoriert. Jetzt endet die Analyse und der Befehl wird ausgeführt.
- **Prüfung** (Linux): Sieben Partien (KRK, KBNK, KQKR) gegen eine zweite SiCE-Instanz endeten alle mit Matt.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#29](https://github.com/silitho/SiCE/pull/29).

## 0.3.48 – 2026-12-22 – Puzzle-Export aus PGN (FR-162, ME-230)

- **Neuer Befehl `puzzles <pgn> <out> [time <ms>] [margin <cp>]` (EXT-80):** Er sucht in den Partien einer PGN-Datei Wendepunkte, also Stellungen nach einem Fehler des Gegners oder mit einem verpassten besten Zug. Geschrieben werden als EPD mit `bm` die Stellungen, in denen ein Zug mindestens `margin` cp (Standard 200) besser ist als alle anderen. Verfügbar in UCI, Konsole und auf der Kommandozeile.
- Ausgelassen werden Stellungen, die auch der zweitbeste Zug gewinnt oder die ohnehin verloren sind, außerdem bloßes Zurückschlagen und doppelte Stellungen. Gesucht wird immer mit voller Stärke, auch Chess960 wird unterstützt.
- **Probelauf** (Linux, 200 ms je Suche): 13 Aufgaben aus 12 Selbstspielpartien. `epd` löst alle 13, mit 200 ms und mit 2000 ms.
- **SPEC und help.md geklärt (ME-276):** Bei `annotate` und `puzzles` braucht jede Partie mindestens ein Tag, und Zahlen außerhalb der Bereiche werden auf den nächsten erlaubten Wert gesetzt. Bei `puzzles` zählt die Stellung vor einem illegalen Zug als letzte Stellung. `annotate` selbst ist unverändert.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#24](https://github.com/silitho/SiCE/pull/24).

## 0.3.47 – 2026-12-22 – datagen mit mehreren Threads und Tablebases (FR-160, ME-227)

- **`datagen … threads <n>` (EXT-28):** Spielt n Partien gleichzeitig, jede mit eigener Suche und eigener Hashtabelle von `Hash` MB. Die Datei ist für jedes n gleich.
- **Tablebases:** Eine Partie endet, sobald Syzygy das Ergebnis kennt, sonst über die eingebauten Bitbases bei 3 Steinen oder bei 4 Steinen ohne Bauern. `SyzygyProbeLimit`, `Syzygy50MoveRule` und `Bitbases` gelten. Neue Meldung `tablebase results <n> (syzygy <n>, bitbases <n>)`.
- Hashtabelle und Seite des Programms gehören jetzt zur jeweiligen Suche statt zum ganzen Programm.
- **Prüfung** (Linux): Ohne Tablebases ist die Datei bytegleich mit 0.3.41. 40 Partien mit Tiefe 5 dauern mit 3 Threads 1,2 s statt 4,4 s. Alle 44 mit Syzygy gewerteten Partien stimmen mit python-chess überein.
- **Laufzeit:** Ohne Syzygy werden fehlende Bitbases erst berechnet, einmal je Materialverteilung und Lauf (400 Partien, Tiefe 6: 54 s statt 12 s, mit Syzygy 16 bis 19 s).
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#21](https://github.com/silitho/SiCE/pull/21).

## 2026-12-22 – Smart Syzygy dokumentiert (FR-154, ME-226)

- **Schon vorhanden:** Das Verhalten von Komodos „Smart Syzygy“ gibt es in SiCE seit EXT-27 (ME-67). Stellungen mit weniger Steinen als die größte nutzbare Tabelle werden an allen Tiefen abgefragt, Stellungen mit genau dieser Steinzahl erst ab `SyzygyProbeDepth`. Keine neue Option, kein geänderter Quellcode, daher keine neue Version.
- help.md, `sice.example.ini`, README, README_de und SPEC EXT-27 erklären das und empfehlen `SyzygyProbeDepth` 8 für langsame Laufwerke.
- **Messung** mit Bitbases (bis 4 Steine) statt Syzygy-Tabellen, Limit 1 Mio. Knoten, Wert 8 statt 1: Abfragen der größten Tabellen von 23363 auf 397 (KRN gegen KR) und von 13421 auf 1502 (KRB gegen KN). Echte 6-Steiner auf einer Festplatte sind nicht gemessen.
- Pull Request [#20](https://github.com/silitho/SiCE/pull/20).

## 0.3.46 – 2026-12-22 – Option UCI_EngineAbout (FR-166, ME-229)

- **Option `UCI_EngineAbout` (EXT-79):** GUIs können Version, Autor, Lizenz und Projektseite von SiCE anzeigen. Die Option ist nur zum Lesen da: `setoption`, `--option` und die Startdatei ändern nichts, damit eine GUI keinen Text einer älteren Version zurückschreibt. Im XBoard-Protokoll erscheint sie nicht (EXT-23).
- `sice.example.ini` enthält nur einen Hinweis, warum die Option dort fehlt.
- Aufgefallen, beides auch mit 0.3.42: Die XBoard-Partie im Test endet manchmal durch Zeit (ME-273, offen), und mit `Minimal Reporting` kam die letzte `info`-Zeile selten doppelt (ME-274, behoben in 0.3.43).
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#23](https://github.com/silitho/SiCE/pull/23).

## 0.3.45 – 2026-12-22 – Befehl speedtest (FR-161, ME-228)

- **Neuer Befehl `speedtest [Sekunden]` (EXT-78):** Er misst die Knoten pro Sekunde über die 34 Stellungen von `bench`, erst mit 1 Thread, dann mit allen in `Threads` eingestellten Threads, und gibt die Beschleunigung aus (`Speedup`). Standard sind 10 s je Durchlauf. Verfügbar in UCI, Konsole und auf der Kommandozeile (`sice --threads 4 speedtest`).
- Hash mindestens 256 MB, danach gilt wieder die eigene Einstellung; der Inhalt der Hashtabelle geht verloren. Gesucht wird immer mit voller Stärke, ohne Buch, Tablebases und Bitbases.
- **Messung** (4 Kerne, Linux): 1,17 Mio. NPS mit 1 Thread, 4,74 Mio. mit 4 Threads. Die Werte schwanken um einige Prozent, deshalb kann `Speedup` knapp über der Threadzahl liegen.
- Der Hinweis von `bench` bei `Threads` > 1 verweist jetzt auf `speedtest`. NFR-08 nennt den Befehl als schnellen Überblick.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#22](https://github.com/silitho/SiCE/pull/22).

## 0.3.43 – 2026-12-22 – Unsaubere Thread-Zugriffe behoben (ME-268, ME-274)

- **Fehler behoben (ME-268):** Die Startzeit der Suche wurde bei `ponderhit` geschrieben, während die Suchthreads sie lasen. Der Zugriff ist jetzt atomar.
- **Fehler behoben (ME-268):** Endete die Eingabe im XBoard-Modus mit `hard` kurz nach einem Zug, konnte noch eine Ponder-Suche starten. SiCE beendete sich dann nicht und lastete einen Kern aus.
- **Fehler behoben (ME-274):** Beim Lesen eines Befehls wurde die Ausgabe ohne Sperre geleert. Selten erschien dadurch die letzte `info`-Zeile doppelt.
- Pull Request [#19](https://github.com/silitho/SiCE/pull/19).

## 0.3.42 – 2026-12-22 – XBoard-Ergebnis geht unter Last nicht mehr verloren (ME-267)

- **Fehler behoben (ME-267):** Im XBoard-Modus konnte unter Last `pong` vor `move` oder der Ergebniszeile (z. B. `1-0 {White mates}`) kommen, und nach `force` oder `new` konnte noch ein Zug der alten Suche folgen. Jeder XBoard-Befehl wartet jetzt, bis eine beendete Suche ihre Ausgabe abgeschlossen hat. SPEC EXT-23.
- Partie zweier Instanzen unter Last, je 120 Partien: ohne Antwort 11 mit 0.3.38, 0 mit der Korrektur. Zeitüberschreitungen bleiben auf einem überlasteten Rechner möglich.
- `bench` unverändert **4491014**.

## 2026-12-22 – Beispiel-Startdatei sice.example.ini (ME-269)

- **`sice.example.ini`** im Hauptverzeichnis: Vorlage für die Startdatei mit allen Optionen, je mit kurzer Erklärung, Standardwert und Bereich. Auch die internen Bewertungswerte und Suchkonstanten stehen darin. Alle Einstellungen sind auskommentiert.
- Der Name weicht bewusst von `sice.ini` ab: SiCE lädt die Vorlage nicht von selbst, und die persönliche `sice.ini` bleibt von Git ausgeschlossen.
- **Prüfung** (Linux): Ausgabe von `uci` und `eval` sowie `bench` (**4491014**) sind ohne Datei, mit der Vorlage als `sice.ini` und mit fast allen Einstellungen eingeschaltet gleich.
- README und README_de mit eigenem Abschnitt, help.md ergänzt. Die CI-Pakete enthalten die Datei. Keine Änderung am Programm, daher keine neue Version. Pull Request [#18](https://github.com/silitho/SiCE/pull/18).

## 0.3.41 – 2026-12-22 – Aggressivitätswerte im fingerprint (FR-173, ME-240)

- **`fingerprint` (EXT-76):** Fünf neue Zeilen nach den Definitionen des EAS-Tools V6.0 von Stefan Pohl: Siege mit Opfer, frühe Opfer, Kurzsiege, unnötige Remis und mittlere Länge der Gewinnpartien. Die bisherigen neun Zeilen bleiben unverändert.
- Die Grenzen für „früh“ und „kurz“ folgen aus der mittleren Länge aller Gewinnpartien und stehen in der Tabelle. Bei den frühen Opfern zählt SiCE wie das Skript des EAS-Tools in Halbzügen, dessen Readme spricht von Zügen.
- **Beispiel** (100 Partien, Tiefe 6): Siege mit Opfer 8,6 % mit Standardwerten, 17,2 % mit `tal`.
- **Gegenprobe** mit pgn-extract und den Materialmustern des EAS-Tools (300 Partien): 175 von 176 Opfern erkannt, 3 zusätzliche.
- Die Rundung der mittleren Länge ist in der SPEC präzisiert (ME-264).
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#14](https://github.com/silitho/SiCE/pull/14). Die Nummer 0.3.39 wurde nicht vergeben.

## 0.3.40 – 2026-12-22 – Stilregler Dynamism (FR-153, ME-225)

- **Option `Dynamism` (FR-153, ME-225):** Ein Regler von 0 bis 200 % (Standard 100) gewichtet Mobilität, Königssicherheit, Drohungen und Raum gemeinsam. Material, Piece-Square Tables, Bauern, Freibauern, Figurenmuster, Tempo und Endspielwissen behalten ihr Gewicht. Profile dürfen ihn setzen, ein Profilwechsel setzt ihn auf 100 zurück. help.md, README, README_de, SPEC EXT-77.
- Gegen den Standardwert, je 400 Partien mit 5000 Knoten pro Zug, etwa ± 30 Elo: 0 → −138, 50 → −23, 150 → −19, 200 → −48. Die Werte bei 50 und 150 sind nicht gesichert.
- `bench` unverändert **4491014**.

## 0.3.38 – 2026-12-22 – Bedenkzeit schwacher Stufen (ME-260)

- **Schwache Stufen halten sich an ihre Sollzeit (EXT-75):** Mit `NpsLimit` (auch über `UCI_LimitStrength`) und Uhr endet jetzt auch eine laufende Iteration: in Tiefe 2 nach der Sollzeit, in Tiefe 3 und 4 mit den Faktoren aus TIM-04, ab Tiefe 5 nach dem Doppelten davon. Bisher prüfte SiCE die Sollzeit nur zwischen den Iterationen und rechnete oft bis zum harten Limit, einem Fünftel der Restzeit.
- **Zeit pro Zug** ohne Inkrement (Mittel aus 5 Stellungen, Linux): Elo 800 bei 5 s Restzeit 168 statt 1006 ms, bei 30 s 1001 statt 5045 ms. Elo 1200: 166 statt 931 ms und 1036 statt 4035 ms. Elo 2000 unverändert.
- **Spielstärke** gegen 0.3.36 bei 10 s + 0,1 s (je 160 Partien, Zeitüberschreitungen nicht gewertet, je etwa ±50): 800 −37, 1200 +4, 1600 +35, 2000 +33, 2400 −7. Keine Verschiebung ist gesichert.
- Ohne `NpsLimit`, mit `movetime` oder `infinite` ändert sich nichts.
- Aufgefallen: Eine XBoard-Partie zweier Instanzen endet unter Last manchmal ohne Antwort, auch mit 0.3.36 (ME-267, offen).
- `bench` unverändert **4491014**. help.md, SPEC. Pull Request [#16](https://github.com/silitho/SiCE/pull/16).

## 0.3.37 – 2026-12-22 – Festungserkennung in der Analyse (FR-172, ME-239)

- **Neue Option `Detect Fortress` (EXT-74), Standard aus:** Bleibt ein Vorteil von mindestens 1,00 über 12 Tiefen innerhalb von 10 cp, meldet SiCE ab Tiefe 20 `info string possible fortress: …`. Bewegt sich die Bewertung später um mehr als 20 cp, nimmt SiCE den Hinweis zurück.
- Wirkt nur bei `go infinite`, mit `UCI_AnalyseMode` und im Konsolenbefehl `analyze`. Suche, Bewertung und bester Zug ändern sich nicht.
- War die Stellung schon im Hash, zählen nur tiefere Iterationen, der Hinweis kommt dann später.
- **Versuch** mit wenigen Sekunden je Stellung: 6 von 11 Festungen gemeldet, 1 Fehlalarm bei 12 Gewinnstellungen (später zurückgenommen), keiner bei 37 Stellungen aus Selbstspielpartien. Die Einstufung ist nicht mit Tablebases geprüft.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#13](https://github.com/silitho/SiCE/pull/13).

## 0.3.36 – 2026-12-22 – Mehr Fehler in Zeitnot (FR-169, ME-236)

- **`HumanErrors` achtet auf die Uhr (EXT-73):** Unter 30 s Reserve (eigene Restzeit plus 10 Inkremente) steigt `MoveError` linear bis auf das Doppelte und `BlunderPercent` bis auf das Dreifache. Kurz vor einer Zeitkontrolle (`movestogo`) zählt die Restzeit entsprechend mehr. Meldung nach `go`: `info string time trouble: moveerror <m> blunderpercent <p>`.
- Fest gesetzte Werte für `MoveError` und `BlunderPercent` bleiben unverändert, Matts werden weiterhin nicht verschenkt. Ohne `HumanErrors` oder ohne Uhr ändert sich nichts.
- **Wirkung** gegen dieselbe Stufe ohne den Effekt, beide Seiten dauernd in Zeitnot (je 300 Partien, Linux): Elo 800 −122, 1200 −114, 1600 −57, 2000 −28 (je ±35 bis 40, bei 2000 nicht gesichert).
- Bei `go wtime 0` gilt die volle Zeitnot (ME-261, gefunden durch den Test zu ME-259).
- Aufgefallen: Schwache Stufen verbrauchen ohne Inkrement pro Zug bis zu ein Fünftel der Restzeit (ME-260, behoben in 0.3.38).
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#12](https://github.com/silitho/SiCE/pull/12).

## 0.3.35 – 2026-12-22 – Drohung des Gegners (FR-171, ME-238)

- **`threat` in der Konsole (EXT-72):** Zeigt, was der Gegner spielen würde, wenn er jetzt am Zug wäre, zum Beispiel `Threat: Qxf7# (h5f7), score #1, line Qxf7#`. Bewertung aus Sicht des Gegners, Variante bis 8 Halbzüge, Bedenkzeit nach `level`.
- Die Suche läuft immer in voller Stärke, auch mit `UCI_LimitStrength`, und ohne Buch. Steht die Seite am Zug im Schach, erscheint ein Hinweis.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#11](https://github.com/silitho/SiCE/pull/11).

## 2026-12-22 – Tuner-Ziel aus Ergebnis und Suchbewertung (FR-159, ME-221)

- **`datagen` (EXT-28):** Jede Zeile enthält zusätzlich die Suchbewertung in Centipawns aus Sicht der Seite am Zug: `<FEN> c9 "1-0"; ce 35;`.
- **`tuner --lambda <x>`:** Zielwert je Stellung = x · Ergebnis + (1 − x) · Gewinnquote der Suchbewertung. Standard ist 1, also nur das Ergebnis wie bisher. K wird weiter nur an die Partieergebnisse angepasst.
- Trainingsdaten ohne `ce` bleiben lesbar. Hat keine Stellung ein `ce`, endet `--lambda` unter 1 mit Fehlermeldung und Exit-Code 1.
- Der Gewinn in Elo ist noch nicht gemessen, das folgt mit der nächsten Tuning-Runde.
- `bench` unverändert **4491014**, keine neue Version. help.md, README, README_de, SPEC. Pull Request [#7](https://github.com/silitho/SiCE/pull/7).

## 0.3.34 – 2026-12-22 – Partiebewertung in annotate (FR-170, ME-237)

- **`annotate` (EXT-25):** Am Ende jeder Partie steht je Seite der mittlere Verlust je Zug in Centipawns und die Zahl der mit `?` und `??` markierten Züge, zum Beispiel `{White: avg loss 17 cp, 7 ?, 5 ?? | Black: avg loss 14 cp, 6 ?, 3 ??}`. Dieselbe Zeile erscheint als `info string`.
- Für den mittleren Verlust zählen Bewertungen höchstens ±10 Bauern, auch Matt. Die Regeln für `?` und `??` sind unverändert.
- Die geschätzte Leistung in Elo braucht eine Kalibrierung und folgt mit ME-257.
- `bench` unverändert **4491014**. help.md, README, README_de, SPEC. Pull Request [#9](https://github.com/silitho/SiCE/pull/9).

## 2026-12-22 – SPEC: Kriterien zu TIM-04, OPT-01 und EXT-05 (ME-253)

- **TIM-04:** Der Hinweis-Test vergleicht jetzt Stellungen mit stabilem und mit wechselndem besten Zug statt ruhiger und taktischer.
- **OPT-01:** Zulässig sind auch Optionen, die ein anderer Abschnitt der SPEC mit Namen beschreibt, nicht nur die Rodent-Parameter.
- **EXT-05:** Der `NPS`-Vergleich mit der Version davor entfällt, sie liegt nicht im Repository.
- SiCE selbst ist unverändert, daher keine neue Version. Pull Request [#6](https://github.com/silitho/SiCE/pull/6).

## 2026-12-22 – SPRT-Tests statt fester Partienzahl (FR-155, ME-218)

- **Neues Werkzeug `tools/sprt/sprt.py` (EXT-69):** Es lässt einen neuen SiCE-Build gegen einen alten spielen, bis ein statistischer Test (SPRT) entscheidet. Bisher liefen feste 300 Partien mit etwa ± 28 Elo. Befehle: `start`, `status`, `stop`, `resume`. Der Lauf spielt im Hintergrund weiter, auch wenn das Terminal schließt.
- **Grenzen in normalisierter Elo:** `gain` [0, 10] (Standard), `small` [0, 5], `noloss` [−10, 0], Fehlerwahrscheinlichkeiten je 5 %. Ein Test mit [0, 10] braucht im Mittel etwa 6.400 bis 10.500 Partien, bei deutlichen Unterschieden viel weniger.
- **fastchess statt OpenBench:** fastchess bringt den SPRT mit. OpenBench bleibt als Hinweis in ME-252.
- **Eröffnungen:** `tools/sprt/openings.epd` mit 5000 von SiCE erzeugten Stellungen.
- **Gegenprobe:** gleiches Programm gegen sich selbst, 1200 Partien mit 0,3 s + 0,01 s: +4 ± 17 Elo.
- **Erster echter Lauf:** 0.3.33 gegen 0.3.22 auf dem Mac (6 s + 0,06 s) bestanden nach 576 Partien in 40 Minuten: +162 =320 −94, etwa +41 ± 17 Elo, keine Zeitverluste.
- SiCE selbst ist unverändert, daher keine neue Version. help.md, README, README_de, SPEC. Pull Request [#4](https://github.com/silitho/SiCE/pull/4).

## 0.3.33 – 2026-12-22 – Vier Befunde aus den neuen Tests (ME-213 bis ME-216)

- **XBoard (EXT-23, ME-213):** Ja/Nein-Optionen nehmen `option <Name>=1` und `=0` an, wie XBoard-Oberflächen sie senden. Vorher ging nur `true` und `false`.
- **Hash (EXT-12, ME-214):** Speichern und Laden gelingt direkt nach `bestmove`. Bei ausgelastetem Rechner wurden vorher 39 von 120 Versuchen abgelehnt, jetzt keiner.
- **Spielstärke (STR-02, EXT-13, EXT-16, ME-215):** Der Contempt gegen Gegner rechnet mit `UCI_Elo` ohne die zufällige Streuung. Adaptive Strength meldet die Elo ohne Streuung. Die gestreute Elo bleibt zwischen 800 und 2800.
- **`savegame` (EXT-63):** `SiCEProfile` steht auch dann in der Partie, wenn das Profil über `Personality` gewählt wurde, und enthält nur noch den Dateinamen ohne Ordner.
- **SPEC (ME-216):** EXT-63 (Tags nur mit Profil bzw. Stärkebegrenzung), EXT-16 (Meldung beim nächsten `go`) und EXT-18 (Richtwerte für die Dauer der Bitbase-Berechnung) sind klargestellt.
- bench unverändert 4491014.

## 0.3.32 – 2026-12-22 – Mindestbedenkzeit, SPEC und Makefile.qa (ME-210 bis ME-212)

- **`Minimum Thinking Time` (EXT-10, ME-210):** SiCE hält den Wert jetzt auch ein, wenn Zugstabilität oder Bewertungsverlauf die Sollzeit kürzen. Vorher zog es bei 500 ms teils schon nach 309 bis 398 ms, jetzt in 15 Messungen nach 499 bis 501 ms.
- **SPEC (ME-211):** EXT-15 nennt die Startstellung als Beispiel, das alte traf nicht mehr zu. BLD-03 stellt klar, dass `tune` und `datagen` keine Tuner-Befehle sind.
- **`Makefile.qa` (ME-212):** Die Testziele rufen die heutigen Startskripte in `tests/` auf und enden mit einem Fehler, wenn ein Test fehlschlägt.
- bench unverändert 4491014.

## 0.3.31 – 2026-12-22 – Buchlernen und Speicher unter macOS (ME-201, ME-202)

- **Buchlernen (EXT-43):** Die letzte Suche einer Partie zählt jetzt mit. Zwei eigene Suchen nach dem letzten Buchzug genügen wieder, vorher brauchte SiCE drei.
- **Speicher (NFR-06):** Unter macOS gibt SiCE eine ersetzte Hashtabelle sofort frei. Gemessen 22 / 70 / 262 MB bei Hash 16 / 64 / 256, vorher 86 / 150 / 342 MB.
- Spielweise unverändert, bench 4491014.

## 2026-12-22 – Testordner repariert (ME-200)

- **Tests:** Fast alle Tests in `tests/core`, `tests/features`, `tests/tools` und `tests/performance` sind nach den Akzeptanzkriterien der SPEC neu geschrieben. Viele bestanden vorher in jedem Fall oder fanden SiCE nicht. Gemeinsame Funktionen liegen in `tests/lib`.
- **Startskripte:** Sie finden die Tests ihres Ordners selbst und melden Übersprungenes als übersprungen. Partien laufen nur auf Wunsch (`SICE_LONG=1`).
- **Doku:** `TEST_COVERAGE_MATRIX.md`, `TEST_STATUS.md` und `tests/README.md` neu geschrieben, nur mit Ergebnissen aus echten Läufen.
- **Gefunden, noch nicht behoben:** EXT-43 (Buchlernen erst ab drei Suchen) und NFR-06 (Speicher über Hash + 64 MB unter macOS).
- Die Engine ist unverändert, Version bleibt 0.3.30.

## 2026-12-22 – CI nur noch von Hand (ME-199)

- `ci.yml` startet nicht mehr bei Push, Pull Request oder Tag, sondern nur über *Run workflow*. Für ein Release wird dort das Tag `v*` gewählt.
- Die Schalter beim Start von Hand wirken jetzt. `run_all_tests` und `run_coverage` hatten bisher keine Wirkung, `run_ext_tests` und `run_fuzz_tests` wurden ignoriert.

## 0.3.30 – 2026-12-22 – Buch-Tests, Sammelskripte und Analyse-Meldungen (ME-197)

- **Engine:** Kleine Absicherungen in `bitbase.cpp` und `position.cpp`, damit der Clang Static Analyzer keine Array-Zugriffe mehr meldet (sechs Fehlalarme). Spielweise unverändert, bench 4491014.
- **Buch-Tests:** Projektpfad berichtigt. Fehlen die großen Bücher (GitHub), läuft der Test mit `tests/data/book_e4.bin`, fünf Prüfungen gelten dann als übersprungen. Der makebook-Test scheitert nicht mehr an liegen gebliebenen Temp-Dateien.
- **Sammelskripte:** Acht Skripte in `tests/core/cli` und `tests/features` führen ihre Tests wieder aus und schlagen fehl, wenn ein Testskript fehlt.
- **Turnierskript:** `tools/run_match.py` verlangt jetzt immer `--manager fastchess` oder `--manager banksia` (ME-198). Vorher lief ohne Angabe fastchess.

## 2026-12-21 – Sicherheitstests, Hash-Tests und CI repariert (ME-196)

- **Sicherheitstests** (`tests/validation/security`): Der Runner wertet jetzt den Exit-Code jedes Tests aus, 77 heißt übersprungen. Vorher galt alles als bestanden. Projektpfade berichtigt, FEN-Test nach SPEC ERR-01 mit der echten Engine, Sanitizer-Test für Address, UB und Thread neu geschrieben, clang-tidy urteilt nach dem Static Analyzer in `src/`.
- **Hash-Tests** finden Engine und Tests wieder. Für EXT-12 gibt es noch keinen Test.
- **CI:** alte Testordner in `ci.yml` ersetzt, Valgrind-Sicherheitstests laufen im Valgrind-Job.
- **Fuzz-Test (ERR-07):** Endlosschleife im Generator behoben, alle Befehle laufen jetzt in einer Sitzung. Vorher endete die Engine beim ersten `quit`.
- Der clang-tidy-Bericht (9,8 MB) ist nicht mehr in Git. Unbenutzte Dateien im Turnierordner gelöscht, `.gitignore` bereinigt.
- Die Engine ist unverändert, Version bleibt 0.3.29.

## 2026-12-21 – Turnier-Ordner repariert (ME-195)

- **Ein Startskript:** `tests/validation/tournaments/tools/run_match.py` ersetzt die bisherigen Skripte für fastchess und Banksia. Es kopiert SiCE aus `build/`, bricht bei falscher Version ab, legt jeden Lauf in einem eigenen Ordner ab und rechnet Elo-Differenz samt 95-%-Bereich aus.
- **Bedenkzeit:** überall 10 s + 0,1 s wie in der SPEC. Vorher waren es wegen einer Verwechslung von Sekunden und Millisekunden teils 33 Minuten je Seite, teils 10 ms je Zug.
- **NFR-05 und NFR-09:** Die Tests spielen jetzt 1000 Partien gegen Gegner mit begrenzter Stärke und urteilen nach dem Ergebnis. Bei zu wenigen Partien gibt es kein Urteil.
- **Eröffnungen:** 500 ausgeglichene Stellungen, mit SiCE selbst erzeugt (`openings_500.epd`). Banksia hatte die Eröffnungen bisher ignoriert, weil `"variant": "chess"` fehlte.
- **Doku und Pfade:** unbelegte Ergebnisse zurückgezogen, absolute Pfade und alte Verweise auf `tests/tournaments` ersetzt, überflüssige Dateien gelöscht.
- Die Engine ist unverändert, Version bleibt 0.3.29.

## 2026-12-21 – Version 0.3.29: Startdatei frei wählen

- **`--config <Datei>` (FR-167, ME-191):** SiCE liest die angegebene Startdatei statt `sice.ini` neben dem Programm bzw. `~/.sice.ini`. So lassen sich mehrere Einstellungen nebeneinander halten, zum Beispiel `sice --config analyse.ini`. Format und Vorrang bleiben gleich: Kommandozeilenparameter gelten vor der Datei, `setoption` vor beidem. Ist die Datei nicht lesbar, endet SiCE mit `error: cannot read config file <Datei>` und Exit-Code 2. `--help` und `--version` lesen sie nie. help.md, README, README_de, SPEC EXT-48.
- `bench` unverändert **4491014**.

## 2026-12-21 – Elo-Kalibrierung gegen Stockfish mit Stärkebegrenzung (ME-187)

- SiCE 0.3.28 spielte auf dem iMac je 100 Partien mit 10 s + 0,1 s gegen Stockfish 19 mit `UCI_LimitStrength`. Die Partien liefen mit fastchess, 20 Eröffnungen, ohne Tablebases.

| Stockfish `UCI_Elo` | Ergebnis SiCE | Score | Elo-Differenz | entspricht |
| -- | -- | -- | -- | -- |
| 2700 | +79 =11 −10 | 84,5 % | +295 ± 84 | ≈ 2995 |
| 2900 | +51 =27 −22 | 64,5 % | +104 ± 64 | ≈ 3004 |
| 3100 | +19 =42 −39 | 40,0 % | −70 ± 54 | ≈ 3030 |

- **Schätzung:** etwa **3000 bis 3030** auf Stockfishs UCI_Elo-Skala. Diese Skala lehnt sich an CCRL 40/4 an, ein echtes CCRL-Blitz-Rating ist es nicht. Das Ziel von NFR-09 (≥ 3000) ist damit ungefähr erreicht. SPEC NFR-09.
- **Arasan (ME-190):** Der erste Lauf gegen Arasan 24.2.2 ohne NNUE (`UCI_Elo` 2800) wurde von außen unterbrochen. Die Wiederholung mit 100 Partien endete +94 =6 −0 (97,0 %, etwa +604 ± 173 Elo). Arasans Stärkebegrenzung ist damit deutlich schwächer als ihre Zahl und passt nicht zu Stockfishs Skala. Für die Einordnung zählen deshalb nur die Stockfish-Matches.
- SiCE hat keine Partie auf Zeit verloren, Abstürze gab es keine.

## 2026-12-21 – Version 0.3.28: vier Kandidaten gemessen, PGO in der CI

- **Gemessen und ausgeschaltet gelassen:** Jede Änderung hat einen Compile-Schalter und wurde einzeln in 300 Partien (6 s + 0,06 s) gegen 0.3.27 gemessen. Keine zeigt einen Gewinn.
  - Continuation History vier Halbzüge zurück (FR-147, ME-182): −20 ± 28 Elo.
  - Endspielskalierung nach Stockfish 11 (FR-150, ME-183): ungleichfarbige Läufer mit weiterem Material, wenige Bauern der stärkeren Seite. −4 ± 26 Elo. Das übrige Endspielwissen hatte SiCE schon über Rodents Remis-Faktor und die Bitbases.
  - Transposition Table mit 8 statt 4 Einträgen je Bucket (ME-184): −7 ± 27 Elo.
  - Lazy Eval mit niedrigerer Schwelle 400 statt 700 (ME-185, neue Konstante `LazyMargin`): etwa 9 % weniger Instruktionen je Knoten, aber −4 ± 28 Elo.
- **Schon vorhanden:** Null-Move-Reduktion nach Abstand zu beta (FR-146) und ProbCut mit Quiescence-Vorprüfung (FR-145). Beide waren im Architekturvergleich fälschlich als fehlend geführt.
- **Release-Pakete mit PGO (ME-186):** Unter Linux und macOS baut die CI das Programm jetzt profilgeführt mit `tools/pgo-build.sh`. Unter Linux mit GCC brachte das etwa +6 % Knoten pro Sekunde. Windows bleibt ein normaler Release-Build. README, README_de.
- `bench` unverändert **4491014**, `perft 5` 4865609. SPEC EXT-67, EXT-68.

## 2026-12-21 – Version 0.3.27: schnellere Knoten bei gleicher Suche

- **Schneller bei gleicher Suche (NFR-07, ME-178):** Mehrere Änderungen ohne Einfluss auf das Ergebnis. Sie sparen zusammen etwa 5 % Instruktionen je Knoten (callgrind, `bench 9`):
  - Die Ruhesuche prüft Schachgebote aller ruhigen Züge mit einer einzigen Abfrage der Schachinformation.
  - Die Zugauswahl sucht erst den besten Wert und dann den ersten Zug mit diesem Wert. Die Reihenfolge bleibt dieselbe.
  - Röntgenangriffe auf die Königszone rechnet die Bewertung nur neu, wenn eine eigene Dame oder ein eigener Turm im Strahl steht.
  - Distanz- und Linientabellen entstehen beim Programmstart, statt bei jedem Zugriff ihre Initialisierung zu prüfen.
  - Die Angriffssummen in der Figurenbewertung werden lokal gesammelt.
- **Ergebnis bitgleich:** `bench` unverändert **4491014**, `perft 5` 4865609. Bewertungen aller bench-Stellungen und Suchen mit Spielstärkebegrenzung sind identisch. Gemessen unter Linux etwa +3,5 % NPS. Das Ziel von NFR-07 (3,0 Mio. NPS auf dem Referenzrechner) ist mit signaturneutralen Änderungen allein nicht in Sicht, siehe SPEC NFR-07.

## 2026-12-21 – Version 0.3.26: Piece-Square-Summen inkrementell

- **Schnellere Bewertung (FR-149, ME-176):** `Position::makeMove` führt die Summen der Piece-Square-Tabellen (Primär- und Sekundärstil, je Seite) mit. Die Bewertung liest sie, statt jedes Mal über alle Figuren zu summieren. Die Summen gehören zum aktuellen Parameterstand. Nach `setoption` oder einem Profil rechnet SiCE sie beim nächsten Zug neu, bis dahin summiert die Bewertung wie bisher selbst. Rochaden werden neu summiert. Das Ergebnis ist bitgleich: `bench` unverändert **4491014**, `perft 5` 4865609. Eine Gegenprobe mit Vollsummierung in jeder Bewertung (bench, Chess960, Profilwechsel) fand keine Abweichung. Die Suche braucht etwa 2 % weniger Instruktionen (callgrind, `bench 9`). Die Materialsumme bildet die Bewertung schon aus den Figurenzahlen, sie braucht keine eigene Buchführung.

## 2026-12-21 – Version 0.3.25: zwei Suchtechniken aus dem Architekturvergleich gemessen

- **Bewertung nach dem Nullzug (FR-143, ME-174):** Nach einem Nullzug wird die Bewertung aus der des Elternknotens abgeleitet (Vorzeichen gedreht, zweimal Tempo), wie in Ethereal. Gemessen −7 ± 29 Elo (300 Partien, 6 s + 0,06 s), deshalb über den Compile-Schalter `NullMoveEval` ausgeschaltet.
- **Counter- und Follow-up-Move-Pruning (FR-144, ME-175):** Ruhige Züge mit schlechter Continuation History zum letzten gegnerischen bzw. eigenen vorletzten Zug entfallen bei kleiner Tiefe, wie in Ethereal 12.75. Gemessen +7 ± 28 Elo, kein gesicherter Gewinn, deshalb über `CounterMovePruning` ausgeschaltet.
- Mit beiden Schaltern aus sucht SiCE wie 0.3.24, `bench` unverändert **4491014**. SPEC EXT-65.

## 2026-12-21 – Version 0.3.24: Tuner für große Datenmengen

- **Tuner braucht viel weniger Speicher (ME-171):** Er hält jede Trainingsstellung nur noch als FEN-Zeile und baut das Brett erst beim Bewerten auf, blockweise. Die Ableitungen für `--method adagrad` liegen kompakt in einer einzigen Tabelle. 200.000 Stellungen brauchen jetzt 163 MB statt 1,9 GB, 3,35 Mio. Stellungen etwa 0,7 GB. Eine Adagrad-Iteration ist zudem schneller. Die Ergebnisse sind dieselben. help.md *Tuner*.
- **Zweite Tuning-Runde gemessen, nichts übernommen:** Mit 3,35 Mio. Stellungen (28.000 Partien mit 0.3.22, gut 17.000 mit 0.3.23) sank der Fehler nur von 0,07200 auf 0,07195. Über 600 Partien gegen 0.3.23 ergab das +14 ± 20 Elo, also keinen gesicherten Gewinn. Ein SPSA-Lauf über die 22 Suchkonstanten (1000 Iterationen) ließ alle Werte innerhalb von gut 1 % stehen. Bewertung und Suche bleiben wie in 0.3.23, `bench` unverändert **4491014**.

## 2026-12-21 – Version 0.3.23: getunte Bewertung als Standard

- **Bewertung getunt (ME-168):** Die Standardwerte der Bewertungsparameter sind jetzt Rodents Werte nach Texel-Tuning auf eigenen Selbstspielpartien (28.000 Partien, 1 Mio. Stellungen, Fehler 0,07349 → 0,07263). 121 Parameter haben neue Werte, die Namen und Bereiche bleiben die von Rodent. Gegen 0.3.22: **+49 ± 30 Elo** (300 Partien, 6 s + 0,06 s). Neue `bench`-Signatur **4491014** (`perft 5` unverändert 4865609). SPEC EVL-03, EXT-64; help.md *Evaluation parameters*.
- **Personality-Profile:** Sie setzen ihre Werte wie bisher absolut. Was ein Profil nicht nennt, hat jetzt die getunten Standardwerte.
- **Repository:** Die Ergebnisse der Turniere unter `tests/tournaments/results/` werden nicht mehr versioniert.

## 2026-12-21 – Version 0.3.22: drei weitere Suchtechniken eingeschaltet

- **Eingeschaltet nach Messung:** Doppelerweiterung klar singulärer Züge außerhalb der Hauptvariante (FR-139, ME-130, +13 ± 28 Elo), mehr Bedenkzeit, wenn die Bewertung zwischen den Iterationen oder gegenüber dem vorigen Zug fällt (FR-140, ME-131, +13 ± 28 Elo), und dynamischer Contempt, der der eigenen Bewertung folgt (FR-137, ME-128, +12 ± 29 Elo). Zusammen gegen 0.3.21: **+17 ± 29 Elo** (300 Partien, 6 s + 0,06 s). Neue `bench`-Signatur **4630384** (`perft 5` unverändert 4865609).
- **Gemessen und ausgeschaltet gelassen:** History-Erweiterung (−37 ± 28 Elo), Recapture-Erweiterung (+1 ± 29), Dämpfung mit dem 50-Züge-Zähler (FR-136, ME-127, +4 ± 27) und Lazy Eval (FR-135, ME-126, +5 ± 30). SPEC EXT-60.

## 2026-12-20 – Version 0.3.21: Pondern und Remis im XBoard-Modus, PGN in der Konsole, kürzere Wiederholungssuche an der Wurzel

- **XBoard vervollständigt (FR-141, ME-132):** `hard` schaltet das Pondern ein, `easy` aus. SiCE sucht während der Gegner nachdenkt den erwarteten Antwortzug weiter und spart bei einem Treffer Zeit. `draw` wird angenommen, wenn die eigene Bewertung nicht besser als Remis ist. SiCE bietet selbst Remis an, wenn die Tablebases Remis melden oder ab Zug 40 die Bewertung lange bei 0 liegt. `hint` nennt einen Zugvorschlag, `bk` die Buchzüge mit Anteil. SPEC EXT-61, EXT-62; help.md *XBoard protocol*.
- **Aufgeben (FR-141):** neue Optionen `Can resign` (Standard aus) und `Resign threshold` (Standard 700 cp). SiCE gibt im Konsolen- und XBoard-Modus auf, wenn die letzten drei eigenen Suchen alle mindestens so schlecht standen. Im UCI-Modus entscheidet weiter die GUI.
- **PGN in der Konsole (FR-142, ME-133):** `savegame <datei>` hängt die Partie mit Tags (Profil, Elo-Stufe, bei Vorgabepartien die FEN) an, `loadgame <datei> [n]` stellt eine Partie zum Weiterspielen her, `autosave <datei>|off` speichert jede beendete Partie. In der Konsole bietet SiCE Remis an und beantwortet `draw`. help.md *Console mode*, SPEC EXT-63.
- **Suche (FR-138, ME-129):** Scheitert das Suchfenster an der Wurzel nach oben, rechnet SiCE die Wiederholung mit etwas geringerer Tiefe. Im Selbstspiel +15 ± 27 Elo (300 Partien). Neue `bench`-Signatur **4283658** (`perft 5` unverändert 4865609).
- **Noch ausgeschaltet:** Lazy Eval (ME-126), Dämpfung mit dem 50-Züge-Zähler (ME-127), dynamischer Contempt (ME-128), Doppel-, History- und Recapture-Erweiterung (ME-130) und mehr Bedenkzeit bei fallender Bewertung (ME-131) sind eingebaut, aber über Compile-Schalter aus, bis die laufenden Messungen einen Gewinn zeigen. SPEC EXT-60.
- **Behoben: MultiPV-Ausgabe (ME-153).** Bei `MultiPV` > 1 entfallen die Zwischenzeilen mit `lowerbound`/`upperbound`, so dass jede Tiefe genau eine Zeile je `multipv`-Nummer zeigt. SPEC SRC-09, help.md *Search output*.
- **Prüfung auf ungenügendes Material (ME-158):** Eine zusätzliche eigene Prüfung wurde verworfen, weil chess-library alle Fälle aus DRW-03 bereits erkennt; der Code dokumentiert das jetzt.

## 2026-12-20 – Version 0.3.20: Hinweis bei `bench` mit mehreren Threads (ME-118)

- **`bench` mit `Threads` > 1:** `bench` sucht nach TOOL-01 immer mit einem Thread, damit die Knotenzahl reproduzierbar bleibt. Ist `Threads` höher gesetzt, gibt `bench` jetzt vorab einen Hinweis aus, dass die Einstellung ignoriert wird und wie Lazy SMP gemessen wird (SPEC NFR-08). Die Zeilen `Nodes:` und `NPS:` sind unverändert (`bench` 5544902). help.md *Benchmark*, SPEC TOOL-01.
- **Lazy SMP geprüft:** Die Skalierung arbeitet; mit 4 Threads etwa das 4-Fache an Knoten pro Sekunde. Die Testskripte für NFR-08 maßen mit `bench` und damit immer einen Thread.

## 2026-12-20 – Profile neben dem gebauten Programm

- **Behoben: leere Profilliste bei `build/sice`.** SiCE sucht die Persönlichkeitsprofile im Ordner `profiles/` neben dem Programm. Bei einem Build in einem eigenen Ordner (`cmake -B build`) fehlten sie dort, die Option `Personality` bot dann keine Profile an. CMake kopiert den Ordner jetzt nach jedem Build neben das Programm.
- **Behoben:** In `profiles/basic.ini` hieß ein Eintrag `Bosboom.txt` statt `Bosboom`, dadurch stand er so in der Auswahl.

## 2026-12-20 – Windows-Build behoben

- **Behoben: Build mit MSVC.** `<windows.h>` definierte die Makros `min` und `max`, dadurch brach `std::min` in `profile_parser.cpp` ab. Unter Windows wird jetzt `NOMINMAX` gesetzt. Eine Variable namens `near` in `profile_parser.cpp` heißt jetzt `suggestion`, weil `<windows.h>` `near` ebenfalls als Makro definiert. MSVC liest die Quellen außerdem als UTF-8, damit die Schachsymbole der Konsolen-Brettanzeige ohne Warnung übersetzt werden. Gefunden im ersten Lauf des CI-Workflows.

## 2026-12-20 – CI-Workflows zusammengeführt, Makefile umbenannt (ME-123)

- **Ein CI-Workflow:** `tools/ci/build.yml` (Build auf Linux, macOS und Windows, Bench-Signatur, perft, Release-Pakete) und `.github/workflows/ci.yml` der QA (Testsuiten) sind jetzt ein Workflow `.github/workflows/ci.yml`. Die Testjobs nutzen die Programme aus dem Build-Job, statt selbst noch einmal zu bauen. `tools/ci/` entfällt. README/README_de *Automatic builds*.
- **`Makefile` → `Makefile.qa`:** Ein Build im Hauptordner (`cmake . && make`) erzeugt dort ein eigenes `Makefile` und hätte die Datei überschrieben. Aufruf jetzt `make -f Makefile.qa <Ziel>`. Aufrufe von `make` innerhalb der Datei verweisen auf sie selbst, das Standardziel ist `help`.

## 2026-12-20 – Version 0.3.19: Schnellere Schachprüfung, Link-Time-Optimierung (ME-122)

- **Schneller bei gleicher Suche:** Ein neues Profil von `bench` zeigte, dass die Prüfung „gibt dieser Zug Schach?“ rund 13 % der Laufzeit kostete. chess-library berechnete dafür bei jedem Zug die Angriffe auf den gegnerischen König und die Abzugsschach-Figuren neu. SiCE berechnet beides jetzt einmal pro Stellung und merkt es sich je Halbzug. Das Ergebnis ist identisch (gegen chess-library über 27,6 Mio. Züge geprüft).
- **Link-Time-Optimierung:** Release-Builds werden mit LTO gebaut, wo der Compiler sie unterstützt (etwa +4 %). Abschaltbar mit `-DSICE_LTO=OFF`; Sanitizer-Builds nutzen sie nie. Der PGO-Build funktioniert weiter. README/README_de *Building*.
- Zusammen etwa **+12 bis +15 % Knoten pro Sekunde** (`bench` im direkten Vergleich auf demselben Rechner). Suche und Bewertung sind unverändert (`bench` 5544902, `perft 5` 4865609).
- **Aufgeräumt:** ein verwaister Kommentar in der Suche, ein Ausdruck mit zwei gleichen Zweigen in den Bitbases, `src/README.md` listet alle Quelldateien. `config.json` eines Turniermanagers im Projektordner steht jetzt in `.gitignore`.

## 2026-12-20 – Version 0.3.18: Quellcode durchgesehen, Projektordner bereinigt (ME-121)

- **Quellcode:** Profil und statische Analyse (clang-tidy, erweiterte Warnungen) über alle Quelldateien. Es gibt keine weiteren großen Laufzeit-Hotspots mehr, die Zeit verteilt sich gleichmäßig auf Bewertung, Zuggenerierung und Suche. Bereinigt wurden doppelte Felddefinitionen in der Bewertung, die die gemeinsamen Felder verdeckten, eine unnötige Kopie in der Partieanalyse und eine unnötige Kopie bei den Bewertungsoptionen. Suche und Bewertung sind unverändert (`bench` 5544902).
- **Projektordner:** Abgeschlossene Tuning-Reste (`build-tune/`, SPSA-Protokolle und -Stand), ein leerer Ordner und alte Sicherungskopien wurden entfernt.

## 2026-12-20 – Version 0.3.17: Schnellere Bewertung und Zugsortierung (ME-120)

- **Schneller bei gleicher Suche:** Ein Profil von `bench` zeigte zwei unnötig teure Stellen. Die Komplexitätsbewertung zählte Freibauern mit einer Schleife über alle Felder vor dem Bauern statt mit der vorhandenen Tabelle. Außerdem wurden die Bewertungslisten der Zugsortierung (4 KB je Knoten) bei jedem Aufruf genullt, obwohl jeder Wert vor dem Lesen geschrieben wird. Zusammen braucht `bench` etwa 11 % weniger Prozessorbefehle. Suche und Bewertung sind unverändert (`bench` weiterhin 5544902 Knoten).

## 2026-12-20 – Version 0.3.16: Getunte Suchkonstanten, Absturz beim Beenden behoben (ME-45, ME-119)

- **Behoben: Absturz beim Beenden.** Lief beim Beenden (`quit`) noch die Erzeugung der eingebauten Bitbases im Hintergrund, griff sie auf bereits freigegebenen Speicher zu. SiCE konnte dann mit „stack smashing detected“ oder einem Speicherfehler abbrechen. Das Match-Ergebnis war davon nicht betroffen, die Engine meldete aber einen Absturz. Gefunden mit einem ASan-Build im Selbstspiel.
- **SPSA-Werte übernommen (ME-45):** Die Standardwerte der 22 Suchkonstanten stammen jetzt aus einem SPSA-Lauf mit 1000 Iterationen (600 Partien gegen die alten Werte: +16 ± 20 Elo). help.md *Tuning the search*, SPEC EXT-22.
- **Suchtiefe geprüft (ME-119):** Vier Änderungen lassen SiCE bei gleicher Knotenzahl tiefer rechnen (Ø 16.5 → 17.3 Halbzüge bei 800k Knoten): Schachverlängerung nur für Schachgebote ohne Materialverlust, Reduktion verlierender Schlagzüge, stärkere Reduktion nach einem Schlag als TT-Zug und History-Pruning nahe den Blättern. In 600 Partien brachten sie kein Elo (+13 ± 29, dann −8 ± 27). Sie sind als Compile-Schalter eingebaut und bleiben ausgeschaltet. SPEC EXT-58.

## 2026-12-20 – Version 0.3.15: Sanitizer-Build für alle Engine-Teile (ME-85)

- **Behoben: Sanitizer-Build.** `SICE_SANITIZE` und die `USE_*_SANITIZER`-Schalter instrumentieren jetzt auch die Kernbibliothek und Fathom. Bisher war es nur das Programm selbst, sodass ASan und UBSan den größten Teil des Codes nicht sahen.
- **MemorySanitizer** außerhalb von clang unter Linux bricht jetzt beim Konfigurieren mit einer klaren Meldung ab statt erst beim Bauen.

## 2026-12-20 – Weitere Imbalance-Terme geprüft, nicht übernommen (ME-105, FR-28)

- Die Imbalance-Tabellen zweiter Ordnung aus Stockfish 11 wurden als abschaltbarer Bewertungsterm eingebaut und gemessen. Die vollen Tabellen ergaben −63 ± 58 Elo (100 Partien). Nur Figuren mit halbem Gewicht ergaben −28 ± 31 Elo (300 Partien). Der Term bleibt ausgeschaltet; Bewertung und `bench` (5602325) sind unverändert. Rodents eigene Terme (`ExchangeImbalance`, `MinorVsQueen`, Figurenpaare) bleiben aktiv.

## 2026-12-20 – Version 0.3.14: Anti-Mensch-Profil (ME-113, FR-122)

- **Neu: Profil `antihuman.txt`** (Auswahl `Antihuman`). Es steuert offene, taktische Stellungen mit vielen Figuren an, behält Dame und Türme und meidet Remisen (Contempt 15). Im Selbstspiel halbiert es die Remisquote (10 % statt 20 %), tauscht weniger und opfert öfter. Gegen Engines ist es nicht stärker: In 300 Partien gegen die Standardwerte ergab sich −21 ± 30 Elo. SPEC EXT-57, help.md *Personality profiles*.
- **Profile:** Die Optionen `HumanErrors`, `MoveError`, `BlunderError` und `BlunderPercent` werden beim Laden eines Profils zurückgesetzt (help.md).

## 2026-12-20 – Version 0.3.13: Stellungslernen (ME-111, FR-120)

- **Neu: Option `PositionLearning`.** Fällt SiCEs Bewertung zwischen zwei eigenen Zügen um mindestens `PositionLearnMargin` cp (Standard 50), speichert SiCE die Stellung mit Suchergebnis in `PositionLearnFile` (Standard `sice-positions.lrn`). Vor jeder Suche lädt es die gelernten Stellungen in die Hashtabelle und vermeidet so dieselbe Falle in späteren Partien. SPEC EXT-56, help.md *Position learning*. Die Lerndatei fällt unter das bestehende `.gitignore`-Muster `*.lrn`.

## 2026-12-20 – Version 0.3.12: Menschliche Fehler bei Stärkebegrenzung (ME-112, FR-121)

- **Neu: Option `HumanErrors`.** Bei begrenzter Stärke vergisst SiCE je nach `UCI_Elo` einen Teil seines Positionswissens. Außerdem wählt es Züge mit einem Fehlerfenster, sodass schwache Stufen gelegentlich patzen, statt zufällig zu spielen.
- **Neu: `MoveError`, `BlunderError`, `BlunderPercent`.** Mit diesen Optionen lässt sich das Fehlerfenster direkt einstellen, auch in Profilen. Standardmäßig ist alles aus. SPEC EXT-55, help.md *Playing strength and style*.

## 2026-12-20 – Version 0.3.11: Monte-Carlo-Analyse (ME-110, FR-118)

- **Neu: `montecarlo [games n] [depth n] [seed n]`** (UCI und Konsole). SiCE spielt ab der aktuellen Stellung viele schnelle Selbstspielpartien. Es gibt die Gewinn-, Remis- und Verlustquote und die häufigsten Fortsetzungen mit ihren Ergebnissen aus. Das ist eine zweite Meinung für unklare Stellungen und Eröffnungsvarianten. SPEC EXT-54, help.md.

## 2026-12-20 – Version 0.3.10: Kalibrierte Bewertung (ME-109, FR-117)

- **Neu: Option `NormalizeEval`.** Die ausgegebene Bewertung wird so skaliert, dass +1.00 einer Gewinnchance von 50 % entspricht. Die Suche bleibt unverändert. SPEC EXT-53, help.md.
- **Geändert: `UCI_ShowWDL`** nutzt jetzt ein eigenes Gewinnmodell aus rund 2 600 Selbstspielpartien statt des Modells von Stockfish 12. SPEC EXT-41.

## 2026-12-20 – Version 0.3.9: Zugerklärung und Stil-Fingerabdruck (ME-115, FR-131, FR-132)

- **Neu: `why [<Zug>]`** im Kommandozeilenmodus. SiCE vergleicht den besten mit dem gespielten oder angegebenen Zug und nennt die Bewertungsterme, die den Unterschied machen, z. B. „Material +1.02, Piece-square tables −0.64“.
- **Neu: `fingerprint <Profil>`** (UCI, Konsole, `sice fingerprint …`). Selbstspielpartien messen den Stil eines Profils, z. B. Partielänge, Remisquote, Abtausch, Schachgebote, Bauernstürme, Opfer und Rochade. Die Werte stehen neben denen der Standardeinstellung. SPEC EXT-52, help.md.

## 2026-12-20 – Version 0.3.8: Vorgabepartien und Trainingsmodus (ME-114, FR-123, FR-133)

- **Neu: `new odds queen|rook|knight|pawn`** im Kommandozeilenmodus. SiCE spielt Schwarz ohne Dame, Turm a8, Springer b8 oder Bauer f7 und spielt mit zusätzlichem Contempt auf Gewinn.
- **Neu: `train on|off [ms n] [margin cp]`.** Der Trainingsmodus meldet einen deutlich schwächeren Zug sofort, ohne den besseren zu verraten. Danach nimmt `undo` den Zug zurück und `continue` spielt weiter. SPEC EXT-51, help.md *Console mode*.

## 2026-12-20 – Version 0.3.7: Swindle-Modus (ME-107, FR-113)

- **Neu: Option `Swindle`.** Diese Option gilt in Stellungen, die laut Tablebase remis oder verloren sind. SiCE spielt weiter nur Züge, die das Remis halten bzw. am längsten widerstehen. Unter diesen wählt eine normale Suche ohne Tablebases den Zug mit den meisten praktischen Chancen. Nur in Partien, nicht in der Analyse. SPEC EXT-50, help.md.

## 2026-12-20 – Anleitung für lichess-bot (ME-116, FR-134)

- **help.md, *Playing on Lichess (lichess-bot)*:** Schritte und Beispielkonfiguration, mit der SiCE über lichess-bot auf Lichess spielt, mit Profil, Elo-Stufe und `Move Overhead`. README und README_de verweisen darauf.

## 2026-12-20 – Version 0.3.6: Analyseoptionen (ME-108, FR-115, FR-116, FR-119)

- **Neu: `MultiPV_cp`.** Bei `MultiPV` > 1 werden Zeilen ausgeblendet, die mehr als X cp schlechter sind als die beste.
- **Neu: `FiftyMoveDistance`.** Die 50-Züge-Regel greift in der Suche schon nach weniger Zügen. Das ist für die Analyse gedacht.
- **Neu: `White Contempt`.** Contempt gilt aus Sicht von Weiß und bleibt auch im Analysemodus aktiv.
- Mit den Standardwerten ändert sich nichts. Doku: SPEC EXT-49, help.md *UCI options*.

## 2026-12-20 – Version 0.3.5: Startdatei sice.ini (ME-106, FR-128)

- **Neu: Startdatei.** SiCE liest beim Start `sice.ini` neben dem Programm oder `~/.sice.ini` (Windows `%USERPROFILE%\sice.ini`). Die Zeilen haben die Form `Name = Wert` oder `setoption name … value …`. Die Werte werden Standardwerte; Kommandozeilenparameter und `setoption` haben Vorrang. Neuer Parameter `--no-ini` schaltet die Datei ab. SPEC EXT-48, help.md *Startup file sice.ini*.

## 2026-12-20 – Version 0.3.4: Sichere Schachs in der Königssicherheit (ME-104, FR-25)

- **Königssicherheit:** Schachfelder, die der Verteidiger gar nicht deckt (weder Bauer, Figur noch König), zählen zusätzlich als Angriffseinheiten, je Figurenart mit mindestens einem solchen Feld. Gemessen +13 ± 28 Elo in 300 Partien. Den Pawn Storm hat SiCE schon aus Rodent IV (`PawnStorm`). SPEC EXT-47.
- **Bench-Signatur** jetzt 5602325 (vorher 5727612).

## 2026-12-20 – Automatischer Build auf GitHub (ME-101, FR-126)

- **Neu: `tools/ci/build.yml`** (im GitHub-Repository nach `.github/workflows/` kopieren). Der Workflow baut SiCE mit GitHub Actions für Linux, macOS und Windows, prüft `perft 5` und vergleicht die `bench`-Signatur aller Plattformen. Bei Tags `v*` hängt er die Programmpakete an ein Release. Er wird aktiv, sobald das Projekt auf GitHub liegt. Beschrieben ist er in README/README_de unter *Automatic builds* bzw. *Automatische Builds*.

## 2026-12-20 – Werkzeug zur Elo-Kalibrierung (ME-103, FR-130)

- **Neu: `tools/elo-calibration/elo_calibrate.py`** misst, wie stark die `UCI_Elo`-Stufen wirklich spielen: Partien über fastchess oder cutechess-cli gegen Referenz-Engines mit bekannter Wertung, Bericht mit Performance je Stufe, Fehlerbereich, Abweichung und einer Tabelle „gewünschte Stärke → `UCI_Elo`-Einstellung“. SPEC EXT-46, help.md *Calibrating the Elo levels*.

## 2026-12-20 – Version 0.3.3: Profil-Prüfung (ME-102, FR-129)

- **Neu: `checkprofile <Datei>`** (UCI, Konsole und `sice checkprofile <Datei>`) prüft ein Persönlichkeitsprofil, ohne es zu laden: unbekannte Optionen mit dem ähnlichsten gültigen Namen, Werte außerhalb des Bereichs, ungültige oder fehlende Werte, doppelte Einträge und unlesbare Zeilen. SPEC EXT-45.

## 2026-12-20 – Version 0.3.2

- **Patch-Version 0.3.2** (`id name SiCE 0.3.2`) mit den Fehlerbehebungen ME-79 bis ME-83.
- **Zeitsteuerung mit `movestogo` (ME-79/ME-83):** Die harte Zeitgrenze ist jetzt höchstens 1,75 × Restzeit / movestogo statt 2 × Sollzeit. Mit `wtime 30000 movestogo 40` braucht ein Zug höchstens etwa 1,3 s.
- **Strengere FEN-Prüfung (ME-80/ME-81):** `position fen` lehnt zu lange FENs, unplausible Halbzug- und Zugzähler, ungültige oder unpassende Rochaderechte und En-passant-Felder auf der falschen Reihe mit `info string error: invalid FEN` ab. SPEC ERR-01 nennt die Regeln.
- **SPEC NFR-10:** Vergleichsmatches mit fastchess-cli oder banksia-cli gegen die 5 stärksten frei verfügbaren und auf macOS lauffähigen Engines ohne NNUE.
- **Sanitizer-Build (ME-82, ME-84):** Neue CMake-Option `SICE_SANITIZE` (z. B. `address,undefined`) und die Schalter `USE_ADDRESS_SANITIZER`, `USE_UNDEFINED_SANITIZER`, `USE_THREAD_SANITIZER`, `USE_MEMORY_SANITIZER`; README beschreibt den Build und clang-tidy. ThreadSanitizer-Lauf mit 4 Threads ohne Befund.

## 2026-12-20 – Version 0.3.1

- **Patch-Version 0.3.1** (`id name SiCE 0.3.1`) mit der Fehlerbehebung ME-78. Ab jetzt zählt die letzte Stelle bei Fehlerbehebungen und kleineren Änderungen hoch, die mittlere bei größeren Feature-Blöcken.

## 2026-12-20 – Fehlerbehebung: Absturz auf macOS bei tiefer Suche (ME-78)

- **Absturz behoben:** Auf macOS (und möglicherweise unter Windows) konnte SiCE bei sehr tiefen Suchen abstürzen, weil die Such-Threads nur den kleinen Standard-Stack des Systems hatten (macOS 512 KB). Die Such-Threads laufen jetzt mit 16 MB Stack.

## 2026-12-20 – Version 0.3.0

- **Versionssprung auf 0.3.0** (`id name SiCE 0.3.0`, `CMakeLists.txt`) nach dem P3-Block ME-69 bis ME-76: Erkennung kommender Wiederholungen, Komplexität im Endspiel, Bullet-Korrektur, `UCI_AnalyseMode`, `UCI_ShowWDL`, die restlichen Rodent-Optionen mit `basic.ini` und Taunting, Buch-Lernen und `Skill Level`.
- `bench` Tiefe 13: 5727612.

## 2026-12-20 – Skill Level (ME-76, FR-81)

- **Schwächung über mehrere Varianten:** Neue Option `Skill Level` (0–20, Standard 20 = aus). Darunter sucht SiCE mindestens 4 Varianten bis Tiefe 1 + Level und wählt zufällig, gewichtet nach Bewertung und Level, wie der „Skill Level“ von Stockfish 11. Die Fehler wirken natürlicher als reines Bewertungsrauschen; Matts werden nie verschenkt.
- Selbstspiel gegen volle Stärke (6 s + 0,06 s, je 60 Partien): Level 18 etwa −380 Elo, Level 10 verliert alle Partien.

## 2026-12-20 – Buch-Lernen (ME-75, FR-63)

- **Eröffnungsbuch:** Mit `BookLearning` merkt sich SiCE die Buchzüge einer Partie und bewertet sie mit dem Mittel seiner ersten 6 Suchen nach dem Buch. In späteren Partien werden gut bewertete Züge häufiger gewählt, schlecht bewertete seltener (Gewicht 10 % bis 300 %). Die Daten stehen in `BookLearnFile` (Standard `sice.lrn`, nicht versioniert, `*.lrn` in `.gitignore`).

## 2026-12-20 – UCI_AnalyseMode; Remis-Streuung geprüft, nicht übernommen (ME-72, FR-52, FR-40)

- **Analysemodus:** Mit `UCI_AnalyseMode` (setzen GUIs während einer Analyse) spielt SiCE keinen Buchzug, auch nicht aus dem Online-Buch, und rechnet ohne Contempt, auch ohne den gegnerabhängigen.
- **Remis-Streuung nicht übernommen:** Eine Bewertung von Wiederholungen mit ±1 cp Streuung war im Selbstspiel schwächer (−12 ± 30 und −24 ± 29 Elo, je 300 Partien, 6 s + 0,06 s). SiCE enthält dafür keinen Code; Wiederholungen bleiben exakt beim Remiswert.

## 2026-12-20 – UCI_ShowWDL (ME-73, FR-54)

- **Ausgabe:** Mit `UCI_ShowWDL` enthält jede `info`-Zeile nach dem Score `wdl <Gewinn> <Remis> <Verlust>` in Promille, berechnet aus Bewertung und Zugnummer mit dem Modell von Stockfish 12. Matt ergibt `1000 0 0` bzw. `0 0 1000`.

## 2026-12-20 – Restliche Rodent-Optionen und Taunting (ME-74, FR-56, FR-60, FR-82)

- **Neue Optionen mit Rodent-Namen:** `UseBook` (false sperrt das Buch, auch aus einem Profil), `VerboseBook` (zeigt alle Buchzüge mit Gewicht und Anteil), `PrintPv` (false unterdrückt die `info`-Zeilen), `CastleNotation` (Rochade als `e1g1`, `O-O` oder `e1h1`; die Eingabe versteht alle drei) und `Taunting` (ein kurzer Kommentar zur Partie nach jeder Suche, eigene Texte).
- **`BookDepth`:** begrenzt das Buch auf eine Zahl von Halbzügen, auch bei voller Stärke.
- **`basic.ini`:** Rodents Liste der Persönlichkeits-Sets liegt jetzt in `profiles/`. `Personality` zeigt die Namen des aktiven Sets (`all`, `distinct`, `famous`); mit `GUI_PERSONALITYSET` gibt es die Option `PersonalitySet`. Der Eintrag `Classicist` fehlt, weil Rodent IV die Datei nicht mitliefert.

## 2026-12-20 – Bullet-Korrektur im Zeitmanagement (ME-71, FR-35)

- **Zeitmanagement:** Unter 1,5 Sekunden Restzeit plant SiCE kürzere Züge (bis auf die Hälfte) und begrenzt einen Zug auf ein Achtel der Restzeit plus das halbe Inkrement, damit es in Bullet-Partien nicht auf Zeit verliert.
- Selbstspiel mit 1 s + 0,01 s gegen den Stand ohne Korrektur (je 200 Partien): +26 Elo ± 40, keine Zeitverluste. Eine erste Fassung mit 5 s Schwelle kostete bei 6 s + 0,06 s etwa 21 Elo und wurde verworfen.

## 2026-12-20 – Komplexität im Endspiel (ME-70, FR-27)

- **Bewertung:** Neuer Term `Complexity` (nur Endspiel), angelehnt an die „Initiative“ von Stockfish 11: viele Bauern, Freibauern, Bauern auf beiden Flügeln und aktive Könige machen ein besseres Endspiel leichter zu gewinnen; ein Endspiel ohne Figuren oder ein blockiertes Bauernendspiel schwerer. Der Term ändert das Vorzeichen der Endspielbewertung nie. `eval` zeigt die Zeile `Complexity`.
- Selbstspiel gegen den Stand ohne den Term (300 Partien, 6 s + 0,06 s): −1 Elo ± 30, also neutral. `bench` Tiefe 13: 5727612.

## 2026-12-20 – Erkennung kommender Wiederholungen (ME-69, FR-16)

- **Suche:** SiCE erkennt mit Cuckoo-Tabellen, dass die Seite am Zug mit einem einzigen Zug eine frühere Stellung im Suchbaum wiederholen kann. Der Knoten ist dann mindestens den Remiswert wert (mit Contempt und Armageddon), in Suche und Quiescence. Die Tabellen entstehen beim ersten Aufruf aus den Zobrist-Schlüsseln der chess-library.
- Selbstspiel gegen den Stand ohne Erkennung (300 Partien, 6 s + 0,06 s): −2 Elo ± 29, also neutral. `bench` Tiefe 13: 6192129.

## 2026-12-20 – Version 0.2.0

- **Versionssprung auf 0.2.0** (`id name SiCE 0.2.0`, `CMakeLists.txt`) nach dem P2-Block ME-58 bis ME-68. Seit 0.1.0 kamen die Erweiterungen aus SPEC Abschnitt 21 dazu (EXT-01 bis EXT-36), zuletzt History-Tabellen, Singular Extensions, ProbCut, IIR, Correction History, Drohungen, Figurenterme und Remis-Skalierung.
- Selbstspiel der übernommenen P2-Schritte zusammen (je 300 Partien, 6 s + 0,06 s, jeweils gegen den Vorgänger): ME-58 +23, ME-59 +36, ME-60 +1, ME-61 +6, ME-63 +31, ME-64 +41, ME-65 +42, ME-66 +23 Elo.

## 2026-12-20 – Remis-Skalierung und Matthilfe (ME-66, FR-23, FR-42)

- **Bewertung:** In typischen Remis-Endspielen wird die Bewertung der stärkeren Seite verkleinert (ungleichfarbige Läufer, Turmendspiele ohne Bauern, falscher Läufer mit Randbauer, König vor dem Randbauern, KNNK, KBBK mit gleichfarbigen Läufern, bekannte KRPKR-Remisstellungen, KQKRP-Festung und weitere wie in Rodent IV). `eval` zeigt dann `Draw scale: <n>/64`.
- **Matthilfe:** Gegen den nackten König (oder KQ gegen eine Figur) treibt SiCE den König an den Rand, bei KBNK in die Ecke der Läuferfarbe. `eval` zeigt die Zeile `Mating help`.
- KPK und unzureichendes Material decken weiter die eingebauten Bitbases und chess-library ab.
- Abweichungen von Rodent IV: Die Verteidigung auf der dritten Reihe im KRPKR prüft das Feld des starken Königs relativ zu seiner Seite; die Matthilfe für Schwarz nutzt die Randtabelle des weißen Königs (Rodent nimmt versehentlich den eigenen König).
- Selbstspiel gegen den Stand mit ME-65 (300 Partien, 6 s + 0,06 s): +23 Elo ± 30. `bench` Tiefe 13: 6143391.

## 2026-12-20 – Figurenterme und Muster in der Bewertung (ME-65, FR-24, FR-26)

- **Bewertung:** Die übrigen Figurenterme von Rodent IV wirken jetzt: Vorposten und erreichbare Vorposten von Springer und Läufer, Leichtfigur hinter einem Bauern, Läufer und Bauern auf gleicher Farbe, Türme auf offenen und halboffenen Linien und auf der 7. Reihe, Dame auf der 7. Reihe, Muster wie gefangene Läufer und Springer, Fianchetto, blockierter c-Bauer, König ohne Luft, eingesperrter Turm, Rochaderecht und Fesselungen. Die Rodent-Gewichte `Lines`, `Outposts`, `FianchBase`, `FianchKing`, `ReturningB` und `blockedcpawn` haben damit Wirkung, Profile unterscheiden sich deutlicher. `eval` zeigt die neue Zeile `Pieces`.
- Abweichung von Rodent IV: Beim Vorposten misst SiCE die Entfernung zum gegnerischen König von der Figur aus. Rodent misst sie versehentlich vom Feld a1 bzw. b1, was die Farbsymmetrie bricht.
- Selbstspiel gegen den Stand mit ME-64 (300 Partien, 6 s + 0,06 s): +42 Elo ± 31. `bench` Tiefe 13: 5955849.

## 2026-12-20 – Drohungen und Raum in der Bewertung (ME-64, FR-22, FR-26)

- **Bewertung:** Hängende Figuren, gedeckte, aber von Leichtfiguren oder Türmen angegriffene Figuren und unbewachte Figuren werden wie in Rodent IV bewertet; das Rodent-Gewicht `PiecePressure` wirkt jetzt. Der Raumterm (Rodent-Gewicht `Space`, Standard 0) bewertet Zentrumsfelder, die nur eine Seite kontrolliert. `eval` zeigt die neuen Zeilen `Threats` und `Space`.
- Abweichung von Rodent IV: Rodent zählt beim Raum versehentlich alle vom Gegner nicht angegriffenen Felder; SiCE nur die Zentrumsfelder.
- Selbstspiel gegen den Stand mit ME-63 (300 Partien, 6 s + 0,06 s): +41 Elo ± 29. `bench` Tiefe 13: 5623427.

## 2026-12-20 – Delta Pruning geprüft, nicht übernommen (ME-62, FR-14)

- **Quiescence:** Delta Pruning (Schläge überspringen, die Alpha selbst mit dem Wert der geschlagenen Figur nicht erreichen) war im Selbstspiel in beiden geprüften Fassungen schwächer: eigene Fassung −5 Elo ± 29, Fassung nach Rodent IV −29 Elo ± 28 (je 300 Partien, 6 s + 0,06 s). Das bestehende SEE-Pruning deckt dieselben Schläge schon ab. Der Code ist wieder entfernt, es gibt keine Option `DeltaMargin`.

## 2026-12-20 – Profile und PGN-Testdaten bereitgestellt

- **`profiles/`:** Die 38 Persönlichkeitsprofile von Rodent IV (`personalities/*.txt`, Commit `5760f47`, unverändert) liegen jetzt im Ordner. Bisher enthielt er nur die README; README und THIRD_PARTY.md beschrieben die Profile schon.
- **`tests/data/sice_selfplay.pgn`:** 40 Selbstspielpartien von SiCE (Tiefe 5, je 4 zufällige Eröffnungszüge, 16 × 1-0, 16 × 0-1, 8 × remis) als Eingabe für `makebook` und `annotate`. `makebook tests/data/sice_selfplay.pgn t.bin min 1` schreibt 709 Einträge.

## 2026-12-20 – Correction History (ME-63, FR-15)

- **Suche:** Die statische Bewertung wird anhand früherer Suchergebnisse in derselben Bauernstruktur korrigiert (höchstens ±64 cp). Das hilft Futility Pruning, Null Move und ProbCut, weil die Bewertung systematische Fehler der Stellung nicht mehr wiederholt.
- Selbstspiel gegen den Stand mit ME-61 (300 Partien, 6 s + 0,06 s): +31 Elo ± 28. `bench` Tiefe 13: 6247433.

## 2026-12-19 – Internal Iterative Reduction (ME-61, FR-12)

- **Suche:** Knoten ohne Zug aus der Hash-Tabelle werden ab Resttiefe 4 einen Halbzug weniger tief gesucht. Solche Knoten sind meist neu und schlecht sortiert, die gesparte Zeit geht in wichtigere Linien.
- Selbstspiel gegen den Stand mit ME-60 (300 Partien, 6 s + 0,06 s): +6 Elo ± 28. `bench` Tiefe 13: 6373758.

## 2026-12-19 – ProbCut (ME-60, FR-11)

- **Suche:** Ein guter Schlag, der schon in einer um 4 Halbzüge flacheren Suche deutlich über Beta liegt, schneidet den Knoten früh ab (ProbCut). Die Prüfung entfällt, wenn die Hash-Tabelle aus ähnlicher Tiefe schon einen niedrigeren Wert kennt.
- **Neue SPSA-Optionen** `ProbCutMargin` (190) und `ProbCutImproving` (45); `tune` gibt jetzt 22 Zeilen aus.
- Selbstspiel gegen den Stand mit ME-59 (300 Partien, 6 s + 0,06 s): erste Fassung ohne Hash-Prüfung −10 Elo ± 30 (verworfen), übernommene Fassung +1 Elo ± 29. `bench` Tiefe 13: 9742824.

## 2026-12-19 – Singular Extensions mit Multi-Cut (ME-59, FR-10)

- **Suche:** Ist der Zug aus der Hash-Tabelle deutlich besser als alle anderen Züge, wird er einen Halbzug tiefer gesucht. Erreichen auch die anderen Züge schon den Schnitt, wird der Knoten sofort abgeschnitten (Multi-Cut).
- Selbstspiel gegen den Stand mit ME-58: +36 Elo ± 30 in 300 Partien (6 s + 0,06 s). Die `bench`-Knotenzahl steigt durch die tieferen Linien (Tiefe 13: 11404076).

## 2026-12-19 – Tuner: Trainingsdaten aus Selbstspiel und Adagrad (ME-68, FR-74)

- **Neuer Befehl `datagen <out> <games> [depth <n>] [random <plies>] [seed <n>]`** (UCI, Konsole, `sice datagen …`): spielt Selbstspielpartien und schreibt ruhige Stellungen mit Partieergebnis im Format des Tuners. 300 Partien mit Tiefe 5 ergaben 20 420 Stellungen in 44 s. Neue Quelldatei `src/datagen.cpp`.
- **`tuner --method adagrad`:** Gradientenverfahren auf einer linearisierten Bewertung, mit `--epochs` und `--rate`. Auf 20 000 Stellungen senkte eine Iteration den Fehler in 3 s von 0,0912 auf 0,0858, ein Durchgang der lokalen Suche in 10 s nur auf 0,0900. Die lokale Suche bleibt Standard.

## 2026-12-19 – Syzygy-Steuerung (ME-67, FR-53)

- **Neue Optionen** `SyzygyProbeDepth` (Mindesttiefe für Zugriffe mit der größten Steinzahl), `SyzygyProbeLimit` (höchste Steinzahl, 0 = aus) und `Syzygy50MoveRule` (aus: Gewinne jenseits der 50-Züge-Regel zählen als Gewinn). Nützlich bei langsamen Laufwerken und für Partien ohne 50-Züge-Regel.
- Geprüft mit den 3- bis 6-Steiner-Tabellen: `SyzygyProbeLimit` 0 schaltet die Zugriffe ab, 3 begrenzt sie auf 3 Steine (die eingebauten Bitbases springen ein), die Optionen erscheinen mit Standardwerten. Ohne Tabellen ändert sich nichts.

## 2026-12-19 – Counter Move, Continuation History, Capture History (ME-58, FR-09, FR-13)

- **Zugsortierung:** Der Zug, der zuletzt den letzten gegnerischen Zug widerlegt hat (Counter Move), kommt direkt nach den Killer-Zügen. Ruhige Züge werden zusätzlich nach ihrem Erfolg als Antwort auf die letzten beiden Züge sortiert (Continuation History), Schläge mit gleichem Materialwert nach ihrer bisherigen Wirkung (Capture History). Die Reduktion später Züge (LMR) nutzt die erweiterte History.
- Selbstspiel gegen den vorherigen Stand: +23 Elo ± 29 in 300 Partien (6 s + 0,06 s). Die `bench`-Knotenzahl ändert sich dadurch (Tiefe 13: 6492112).

## 2026-12-19 – Build auf macOS geprüft, P2-Paket eingeplant

- **macOS:** Vollständiger CMake-Build (CMake 4.5.2, Apple Clang 21) ohne Warnungen und Fehler, Bench 6526342. PGO mit `tools/pgo-build.sh` läuft auch mit Apple Clang und bringt dort etwa 9 % mehr Knoten pro Sekunde (unter Linux mit GCC etwa 1 %). README und README_de nennen die Messwerte.
- **Fehlerbehebung Suchausgabe:** In `info`-Zeilen mit `upperbound`/`lowerbound` konnte die Hauptvariante nach dem ersten Zug Züge aus einer veralteten Variante enthalten, die in der Stellung nicht legal sind (GUIs melden dann Fehler). Die Variantenlänge wird jetzt in jedem Knoten zurückgesetzt. 150 Stellungen bis Tiefe 9 geprüft: alle Varianten legal. Bench unverändert 6526342.

## 2026-12-19 – Konsole: hint, analyze, annotate (ME-48, FR-112)

- **`hint`:** Zugvorschlag für die Seite am Zug (Buch oder Suche mit der eingestellten Bedenkzeit), ohne den Zug auszuführen.
- **`analyze`:** Daueranalyse mit einer lesbaren Zeile je Iteration (Tiefe, Bewertung in Bauern, Zeit, Knoten, Hauptvariante in SAN). Züge, `undo` und `new` verändern die Stellung, die Analyse läuft weiter; `exit` beendet sie.
- **`annotate <pgn> <out> [time <ms>] [margin <cp>]`** (Konsole, UCI, `sice annotate …`): kommentiert alle Partien einer PGN-Datei mit Bewertung je Zug, markiert Fehler mit `?`/`??` und gibt die bessere Fortsetzung als Variante an. Neue Quelldatei `src/annotate.cpp`.
- Geprüft: `hint` mit Buch, Suche und Mattstellung; `analyze` mit Zug, `undo`, `exit` und `quit` während der Analyse, Mattstellung ohne Zeilenflut; `annotate` mit Fehlerzug, FEN-Partie und illegalem Zug, Ergebnis von einem unabhängigen PGN-Leser fehlerfrei gelesen; Exit-Codes 0, 1, 2. Bench unverändert 6526342.

## 2026-12-19 – Polyglot-Buch aus PGN (ME-47, FR-111)

- **Neuer Befehl `makebook <pgn> <bin> [plies <n>] [min <n>] [side white|black|both]`** (UCI, Konsole, `sice makebook …`): erzeugt aus PGN-Partien ein Polyglot-Buch, gewichtet nach Ergebnis (2 je Gewinn, 1 je Remis). Damit lassen sich eigene Personality Books bauen. Neue Quelldatei `src/bookmaker.cpp`.
- Geprüft: Bücher aus 3200 Partien (mit Rochaden, Umwandlungen, FEN-Startstellungen, Partien ohne Ergebnis, einer Chess960-Partie und einem illegalen Zug) stimmen für drei Einstellungen Eintrag für Eintrag mit einer unabhängigen Referenz überein; die Skalierung über 65535 und alle Fehlerfälle mit Exit-Code 1 bzw. 2 ebenfalls. SiCE spielt aus dem erzeugten Buch. Bench unverändert 6526342.

## 2026-12-19 – XBoard/CECP-Protokoll (ME-46, FR-110)

- **Zweites Protokoll:** Ist die erste Eingabe `xboard`, spricht SiCE das XBoard-Protokoll Version 2 und läuft damit in WinBoard, XBoard und älteren Oberflächen. Unterstützt sind unter anderem `protover` mit Features und allen UCI-Optionen als `feature option`, `new`, `force`, `go`, `usermove`, `level`, `st`, `sd`, `time`, `otim`, `setboard`, `undo`, `remove`, `analyze`, `ping`, `memory`, `cores`, `egtpath` und Chess960 (`variant fischerandom`). Denkzeilen mit `post` (PV in SAN). Neue Quelldatei `src/xboard.cpp`; die Suche hat dafür eine XBoard-Ausgabe.
- Geprüft: Ablauf mit `protover`, Partiezügen, `ping`, Mattstellung mit Ergebnis, illegalem Zug, `analyze` mit Zugwechsel und Chess960. Zwei SiCE-Instanzen haben über XBoard eine ganze Partie mit Uhr (10 s + 0,1 s) gespielt, ohne illegalen Zug und ohne Zeitüberschreitung. Mit echter WinBoard-/XBoard-Oberfläche noch nicht geprüft. Bench unverändert 6526342.

## 2026-12-19 – SPSA-Tuning der Suchparameter (ME-45, FR-109)

- **20 Suchkonstanten als UCI-Optionen** (Razoring, Reverse Futility, Null Move, Late Move Pruning, Futility, SEE-Pruning, LMR, Aspiration Window; neue Datei `src/tune.h`). Im normalen Build versteckt; die neue CMake-Option `SICE_TUNE=ON` listet sie. Mit den Standardwerten sucht SiCE genau wie bisher und gleich schnell.
- **Neuer Befehl `tune`** (UCI, Konsole, `sice tune`): gibt die Konstanten im SPSA-Format von OpenBench aus.
- **Neues Skript `tools/spsa/spsa.py`**: SPSA-Tuning mit Partien zweier gegensinnig verschobener Engines (python-chess), Stand wird laufend gespeichert und lässt sich fortsetzen. Ein echter Tuning-Lauf braucht viele tausend Partien und steht noch aus.
- Geprüft: Bench unverändert 6526342 (auch im `SICE_TUNE`-Build), keine messbare Verlangsamung; `LmrBase` 500 ändert die Knotenzahl; Probelauf des Skripts mit 3 Iterationen. **.gitignore:** `spsa_state*.json`.

## 2026-12-19 – EPD-Testsuiten in der Engine (ME-44, FR-108)

- **Neuer Befehl `epd <Datei> [ms]`** (UCI, Konsole und `sice epd <Datei> [ms]`): sucht jede EPD-Stellung mit fester Zeit (Standard 1000 ms) und zählt sie als gelöst, wenn der Zug ein `bm`-Zug und kein `am`-Zug ist. Ausgabe je Stellung mit `ok`/`FAIL`, am Ende `Solved: <n>/<Anzahl> (<p> %)`, `Nodes` und `Time`. Fehlerhafte Zeilen werden gemeldet und übersprungen.
- Geprüft: `sice epd tests/data/wac.epd 100` → `Solved: 266/300 (88.7 %)` in 28 s; mehrere `bm`-Züge, `am`, Matt-Zeichen, Kommentarzeilen, ungültige Stellung, illegaler Zug und fehlende Operationen; Exit-Codes 0, 1 und 2. Bench unverändert 6526342.

## 2026-12-19 – NUMA-Bindung und Large Pages (ME-43, FR-107)

- **Neue Option `Large Pages`** (Standard an): Die Hashtabelle liegt, wo das System es anbietet, in großen Speicherseiten. Linux nutzt Transparent Huge Pages, Windows `MEM_LARGE_PAGES` mit dem Recht „Sperren von Seiten im Speicher“, macOS normale Seiten. Meldung `info string large pages: on|off`.
- **Neue Option `NumaPolicy`** (`auto` Standard, `none`): Auf Rechnern mit mehreren NUMA-Knoten wird jeder Suchthread reihum an einen Knoten gebunden. Die Hashtabelle wird von gebundenen Threads geleert. Große Tabellen werden jetzt immer mit `Threads` Threads geleert. Neue Quelldatei `src/sysmem.cpp`.
- Geprüft unter Linux (x86-64): 256 MB Hash belegen 256 MB Huge Pages, ohne Option keine. Mit 1 GB Hash gab es rund 18 % mehr Knoten pro Sekunde (1,40 statt 1,18 Mio.). NUMA-Erkennung meldet auf dem Testrechner 1 Knoten, Bindung aus. Windows- und Mehrknoten-Pfade sind noch ungeprüft. Bench unverändert 6526342.

## 2026-12-19 – PGO-Build (ME-42, FR-106)

- **Profilgeführter Build:** neue CMake-Option `SICE_PGO` (`OFF`, `GENERATE`, `USE`) mit `SICE_PGO_DIR`, Skript `tools/pgo-build.sh` und Ziel `profile-build`. Das Skript baut eine instrumentierte Engine, lässt `bench` als Trainingslauf laufen, führt bei Clang das Profil mit `llvm-profdata` zusammen und baut dann mit dem Profil. Nur GCC und Clang/AppleClang.
- Geprüft mit GCC 13 (x86-64): Skript läuft fehlerfrei durch, `bench` zeigt 6526342 Knoten wie der normale Build; der Gewinn lag dort nur bei rund 1 %. Mit Apple Clang auf dem Mac ist der Ablauf noch nicht geprüft.

## 2026-12-19 – Eingebaute Bitbases bis 4 Steine (ME-41, FR-105)

- **Neue Option `Bitbases`** (Standard an): SiCE kennt das Ergebnis aller Stellungen mit höchstens 4 Steinen, ohne Syzygy-Dateien. Die Tabellen entstehen per Rückwärtsanalyse im Speicher, in einem Hintergrund-Thread, sobald eine Partie höchstens 6 Steine erreicht (3 Steine rund 0,1 s, 4 Steine einige Sekunden bis etwa eine Minute mit Bauern, je 2–4 MB). Bekanntes Remis beendet die Variante, bekannter Gewinn oder Verlust verschiebt die Bewertung um ±1000 cp. Syzygy hat Vorrang. Neue Quelldatei `src/bitbase.cpp`.
- Geprüft: je 20 000 Zufallsstellungen für 25 Materialverteilungen (KPK, KQKR, KRKB, KRKN, KPKP mit en passant, KBPK, KNPK, KPPK, KQKP u. a.) stimmen mit den Syzygy-WDL-Tabellen überein. KPK-Remisstellungen zeigen `cp 0` nach wenigen Knoten. KRK, KQK und KPK werden im Spiel gegen sich selbst mattgesetzt. Bench unverändert 6526342.

## 2026-12-19 – Reduzierte info-Ausgabe (ME-40, FR-104)

- **Neue Option `Minimal Reporting`** (0–100, Standard 0): `info`-Zeilen und `currmove`-Meldungen für Tiefen unter dem Wert entfallen. Vor `bestmove` steht immer mindestens die letzte abgeschlossene Zeile, deren `pv` mit dem `bestmove` beginnt. Gilt auch im MCTS-Modus.
- Geprüft: mit 10 und `go depth 12` nur die Tiefen 10 bis 12; mit 10 und `go depth 6` genau eine Zeile (Tiefe 6); mit 30 und `go movetime 300` genau eine Zeile; MCTS und MultiPV ebenso. Mit 0 ist die Ausgabe unverändert. Bench unverändert 6526342.

## 2026-12-19 – Adaptive Spielstärke (ME-39, FR-103)

- **Neue Option `Adaptive Strength`** (Standard aus, nur mit `UCI_LimitStrength`): Nach jedem eigenen, gesuchten Partiezug passt SiCE die Elo an. Bei mehr als +150 cp wird es 50 Elo schwächer, bei weniger als −150 cp 50 Elo stärker, sonst geht es 25 Elo zurück Richtung `UCI_Elo`. Der Versatz bleibt innerhalb von ±600 Elo, `ucinewgame` setzt ihn zurück. Meldung `info string adaptive strength: …`.
- Geprüft mit `UCI_Elo` 2000: bei drei Damen Vorsprung sinkt die Elo Zug für Zug um je 50 bis zum Versatz −600, bei drei Damen Rückstand steigt sie. Ohne Option keine Änderung. Bench unverändert 6526342.

## 2026-12-19 – Variety (ME-38, FR-102)

- **Neue Option `Variety`** (0–100 cp, Standard 0): Jeder Wurzelzug erhält pro Suche einen zufälligen Bonus bis `Variety` cp; gesucht wird gegen ein entsprechend verschobenes Fenster, damit keine ungenauen Schranken zum besten Zug werden. SiCE wählt so unter fast gleichwertigen Zügen zufällig, auch nach dem Buch. Ausgabe ohne Bonus, reproduzierbar über `RandomSeed`, nur bei `MultiPV` 1.
- Geprüft: nach `e2e4 e7e5 g1f3 b8c6` mit `Variety` 20 und 8 Seeds die Züge `f1c4`, `b1c3`, `d2d4`, `f1b5` (ohne Variety immer `f1b5`); Selfplay `Variety` 20 gegen 0: 16/30, keine messbare Schwächung. Bench unverändert 6526342.

## 2026-12-19 – Armageddon-Modus (ME-37, FR-101)

- **Neue Option `Armageddon`** (combo `Off`, `White Must Win`, `Black Must Win`): Jedes Remis zählt −3000 cp für die Seite, die gewinnen muss, und +3000 cp für die andere; `Contempt` wirkt dann nicht. Gilt in Alpha-Beta und MCTS (MCTS bewertet Remis jetzt allgemein über den Remiswert, also auch mit `Contempt`).
- **MCTS-Fehler behoben:** In Stellungen, in denen alle Züge sofort Remis sind (z. B. K+S gegen K), endete `go nodes` bzw. `go depth` nicht, weil keine Knoten gezählt wurden und die Hauptvariante nicht länger werden konnte. Jetzt zählt jeder Baumdurchlauf als Knoten, und `go depth` endet, sobald die Hauptvariante in einer Endstellung endet.
- Geprüft: B9 mit `go depth 8`: `Off` cp 0, `White Must Win` cp −3000 (Weiß am Zug), `Black Must Win` cp 3000; MCTS mit `go nodes 5000` endet mit cp −3000. Bench unverändert 6526342.

## 2026-12-19 – Gegnerabhängiger Contempt (ME-36, FR-100)

- **Neue Optionen `UCI_Opponent` und `UCI_RatingAdv`:** Aus dem Elo-Vorsprung (direkt aus `UCI_RatingAdv` oder aus der Elo in `UCI_Opponent` gegen die eigene Elo) ergibt sich ein zusätzlicher Contempt von 1 cp je 10 Elo, höchstens ±50 cp. SiCE meidet so Remis gegen schwächere Gegner und nimmt es gegen stärkere eher an. Meldung `info string opponent: rating advantage <a> contempt <±c>`.
- Geprüft mit B9 (Remis): ohne Optionen `cp 0`, Gegner mit 2500 → `cp -30`, `UCI_RatingAdv` −300 → `cp 30`, ohne Elo-Angabe `cp 0`. Bench unverändert 6526342.

## 2026-12-19 – Persistenter Hash (ME-35, FR-99)

- **Neue Optionen:** `Hash File` (Standard `sice.hash`), Buttons `Save Hash to File` und `Load Hash from File`, `Never Clear Hash` (Standard aus). Die Hashtabelle wird komplett in eine Datei geschrieben und wieder gelesen; beim Laden übernimmt die Tabelle die Größe aus der Datei. Mit `Never Clear Hash` bleibt die Tabelle über `ucinewgame` erhalten.
- Geprüft: `go depth 16` aus der Startstellung 900163 Knoten, nach Laden der gespeicherten Tabelle 308209 Knoten; `Never Clear Hash` 335560 → 114728 Knoten nach `ucinewgame`; Fehlermeldungen für fehlende, unbeschreibbare und fremde Dateien. Bench unverändert 6526342.

## 2026-12-19 – Simulierte Bedenkzeit bei Stärkebegrenzung (ME-34, FR-98)

- **Neue Option `SimulateThinkingTime`** (Standard an): Mit `UCI_LimitStrength` und Zeitkontrolle zieht SiCE nicht sofort, sondern wartet vor `bestmove`, bis 50–100 % der Sollzeit vergangen sind (reproduzierbar über `RandomSeed`). Gilt auch für Buchzüge und einzige legale Züge. `stop` beendet die Wartezeit sofort. Ohne Stärkebegrenzung keine Änderung.
- Geprüft: einziger legaler Zug mit Elo 2400 nach 649 ms statt 35 ms, Buchzug nach 827 ms statt 36 ms, `stop` nach 200 ms → `bestmove` nach 206 ms. Bench unverändert 6526342.

## 2026-12-19 – Minimum Thinking Time und nodestime (ME-33, FR-97)

- **`Minimum Thinking Time`** (Standard 20 ms): Bei Zeitkontrolle plant SiCE mindestens so lange pro Zug, soweit die Restzeit reicht; ein einziger legaler Zug wird weiter sofort gespielt.
- **`nodestime`** (Standard 0 = aus): Knoten pro Millisekunde. Bei `wtime`/`btime` misst das Zeitmanagement dann gesuchte Knoten statt Echtzeit; Läufe mit 1 Thread sind damit reproduzierbar (geprüft: zweimal 112054 Knoten, gleicher Zug). Gilt auch im MCTS-Modus.
- Bench unverändert 6526342. TIM-05 geprüft.

## 2026-12-19 – Monte-Carlo-Baumsuche als Suchmodus (ME-32, FR-96)

- **Neuer Suchmodus:** `Use MCTS` (Standard aus) ersetzt die Alpha-Beta-Suche durch eine UCT-Baumsuche auf dem Haupt-Thread (`src/mcts.cpp`). Neue Stellungen werden per Quiescence bewertet, Matts im Baum exakt bewiesen (`score mate`), gespielt wird der meistbesuchte Zug. `MCTS Explore` (Standard 4) steuert die Breite, `MCTS Hash` (Standard 64 MB) den Baumspeicher.
- **Abstimmung:** Explore per Selfplay (je 20 Partien 5 s + 0,05 s): 4 ≈ 2 > 8 > 15 > 25 > 50. Gegen die normale Suche verliert der MCTS-Modus deutlich (0/20); er ist für Analyse und Abwechslung gedacht.
- Bench unverändert 6526342 (Modus standardmäßig aus).

## 2026-12-19 – Testskripte ohne absolute Pfade (ME-49)

- **`tests/run_tests.sh`, `tests/check_status.sh`, `tests/watch_project.sh`:** Das Projektverzeichnis wird relativ zum Skript ermittelt statt als fester Pfad mit Benutzernamen; überschreibbar mit der Umgebungsvariable `SICE_PROJECT_DIR`.
- **`tests/uci/test_uci_basic.sh`, `tests/uci/test_uci_complete.sh`, `tests/perft/test_perft.sh`:** Programm und Ergebnisordner ebenfalls relativ zum Skript statt zum aktuellen Verzeichnis (`SICE_ENGINE` überschreibt das Programm). Dadurch laufen die Skripte auch über `tests/run_tests.sh` und aus jedem Verzeichnis.
- Geprüft aus einem fremden Verzeichnis: `run_tests.sh` 2/2, UCI-Basis 7/7, Perft 9/9, UCI komplett 27 bestanden, 0 fehlgeschlagen, 2 übersprungen.

## 2026-12-19 – Online-Buch und Online-Syzygy, optional (ME-54, FR-62)

- **Neue CMake-Option `SICE_ONLINE`** (Standard OFF, braucht libcurl mit TLS). Nur in solchen Builds gibt es die UCI-Optionen `OnlineBook` (chessdb.cn), `OnlineBookLimit` (Standard 20, 0 = ohne Grenze) und `OnlineSyzygy` (Lichess-Tablebase, bis 7 Steine), alle standardmäßig aus. Der Standard-Build enthält keinen Netzwerkcode und zeigt die Optionen nicht.
- Abgefragt wird nur für Partiezüge (Uhr oder `movetime`; nicht bei `depth`, `nodes`, `mate`, `searchmoves`, `infinite`, `ponder`, MultiPV > 1, Chess960 oder unter 5 s Restzeit). Reihenfolge: lokales Buch, Online-Tablebase (nur wenn lokale Tabellen die Stellung nicht abdecken), Online-Buch, Suche. 1 s Zeitlimit je Anfrage, stiller Rückfall auf die Suche, Wartezeit geht von der Uhr ab, Anfragen nacheinander, 60 s Pause nach HTTP 429.
- **Nutzungsbedingungen geprüft:** Lichess erlaubt API-Nutzung in eigenen Anwendungen im Rahmen angemessener Grenzen (eine Anfrage nach der anderen, eine Minute Pause nach 429); chessdb.cn veröffentlicht keine Bedingungen. Dokumentiert in `help.md` und `THIRD_PARTY.md`.
- Bench unverändert 6526342 (mit und ohne `SICE_ONLINE`).

## 2026-12-19 – Suche bei Eingabeende zu Ende führen (ME-55, ME-50)

- **Fehlerbehebung:** Endet stdin direkt nach `go depth N` (z. B. `printf "uci\nposition startpos\ngo depth 5\n" | sice` ohne `quit`), brach SiCE die Suche bisher ab und gab einen Zug ohne vollständige Suche aus. Jetzt wird eine Suche mit natürlichem Ende (`depth`, `nodes`, `mate`, `movetime`, Zeitkontrolle) zu Ende geführt und `bestmove` ausgegeben; nur `go infinite` und `go ponder` werden bei Eingabeende abgebrochen.
- Bench unverändert 6526342.

## 2026-12-19 – Auswahlliste Personality (ME-53, FR-56)

- **Neue UCI-Option `Personality`** (combo): listet beim Start alle `*.txt`-Profile aus `profiles/` neben dem Programm; die Auswahl lädt das Profil wie `PersonalityFile`. `<none>` (Standard) ändert nichts, damit eine GUI, die alle Optionen schickt, ein über `PersonalityFile` geladenes Profil nicht zurücksetzt. `basic.ini` wird nicht unterstützt.
- **Optionen:** neuer Optionstyp `combo` (Werte ohne Groß-/Kleinschreibung, ungültiger Wert → `info string error: invalid value for …`).
- Bench unverändert 6526342.

## 2026-12-19 – Taktikmodus und Suchschalter (ME-31, FR-95)

- **Neue UCI-Optionen:** `Tactical Mode` (weniger Pruning, mildere LMR, längere Erweiterungen; für Analyse), `Use LMR`, `Null Move Pruning`, `Reduction` (LMR-Stärke 0–200 %).
- **LMR-Tabelle in Ganzzahlen:** Die Tabelle wurde bisher mit Gleitkomma berechnet; je nach Übersetzung (FMA-Zusammenfassung) konnten einzelne Werte anders abgerundet werden, und damit die Bench-Knotenzahl. Jetzt aus gerundeten Logarithmen in Ganzzahlarithmetik, damit `bench` auf allen Plattformen und Builds gleich ist (BLD-05). Geprüft: native und `generic` gleich.
- **Bench-Knotenzahl: 6526342** (vorher 5083101; Ursache ist die neue LMR-Tabelle, die Standardwerte der neuen Optionen ändern nichts).

## 2026-12-19 – Gestufte Zugerzeugung (ME-30, FR-94)

- **`src/movepick.cpp`:** MovePicker in Stufen: TT-Zug ohne Generierung, dann Schläge (`legalCaptures`) plus ruhige Damenumwandlungen, gute Schläge, Killer (einzeln auf Legalität geprüft), ruhige Züge (`legalQuiets`) erst bei Bedarf, schlechte Schläge, Unterverwandlungen. Quiescence: TT-Zug, gute Schläge, ruhige Schachgebote nur in der ersten Ebene, schlechte Schläge; im Schach alle Ausweichzüge wie bisher.
- Eigene Prüfung: Für alle WAC-Stellungen und Umwandlungsstellungen liefert der Picker genau die legalen Züge (Suche und Quiescence). Perft unverändert.
- **Bench-Knotenzahl: 5083101** (vorher 4629872; andere Reihenfolge bei gleichen Bewertungen). NPS im Bench je nach Tiefe 2–9 % höher.

## 2026-12-19 – Syzygy mit echten Tabellen geprüft (ME-17), SPEC B11

- Test mit echten Tabellen: Mit den 3–4-Steinern in der Cloud und mit allen 3–6-Steinern direkt auf dem Mac (Linux-VM, Build mit g++) meldet SiCE `info string syzygy: 510 tables, max 6 pieces`. B10 → `score cp 19999`, `tbhits` > 0; 5- und 6-Steiner-Stellungen (KRR gegen R, KRR gegen RP) werden gefunden.
- B11 war nicht trennscharf: Bei Halbzugzähler 80 gewinnen alle 14 Züge. **SPEC B11 jetzt mit Halbzugzähler 88**: nur `h1h3` und `e1d2` gewinnen noch; SiCE spielt `h1h3`. Akzeptanzkriterium von TB-03 entsprechend angepasst.
- Nebenbefund: Bench auf aarch64-Linux (Mac-VM) = 4629872, gleich wie x86-64 (BLD-05).

## 2026-12-19 – ttPv (ME-29, FR-93)

- **TT:** neues PV-Bit je Eintrag (Bit 63); die Generation hat dafür 5 statt 6 Bit. Gespeichert wird, ob die Stellung in einem PV-Knoten lag (`ttPv = PV || tte.pv`).
- **Suche:** In Nicht-PV-Knoten mit `ttPv` wird LMR um einen Halbzug verringert. Schalter `feature::TtPv`.
- **Bench-Knotenzahl: 4629872** (vorher 4802622).

## 2026-12-19 – Lazy-SMP-Abstimmung (ME-28, FR-92)

- **Suche:** Mit mehreren Threads (MultiPV 1, ohne `go depth`) stimmen alle Threads über den besten Zug ab, gewichtet nach Bewertung und erreichter Tiefe (Stockfish-11-Verfahren). Gewinnt ein Hilfsthread, wird vor `bestmove` seine Zeile ausgegeben, damit die letzte `pv` mit dem `bestmove` beginnt. Schalter `feature::ThreadVoting`.
- Bench unverändert 4802622 (ein Thread).

## 2026-12-19 – Weitere Sucherweiterungen (ME-27, FR-91)

- **Suche:** zusätzlich zur Schach-Erweiterung je ein Halbzug für Rochade, Vorstoß eines Freibauern auf die 6./7. Reihe (wenn erster Killer-Zug) und den Schlag einer Figur, nach dem höchstens zwei Türme an Figurenmaterial übrig bleiben (Stockfish-11-Verfahren). Höchstens eine Erweiterung je Zug, nur bis Ply < 2 × Iterationstiefe. Schalter `feature::CastlingExtension`, `feature::PassedPawnExtension`, `feature::LastCaptureExtension`.
- **Bench-Knotenzahl: 4802622** (vorher 4118123).

## 2026-12-19 – Null-Move-Verifikation (ME-26, FR-90)

- **Suche:** Ein Null-Move-Cutoff ab Resttiefe 13 wird durch eine Suche mit Tiefe `depth − R` bestätigt, in der die verifizierende Seite in den nächsten Halbzügen keinen Null Move machen darf (Stockfish-11-Verfahren, `nmpMinPly`). Schalter `feature::NullMoveVerification`.
- Bench unverändert 4118123 (bei Tiefe 13 greift die Verifikation nicht). Bei Tiefe 18 ändert sich die Knotenzahl leicht (z. B. Italienisch 1 852 740 statt 1 824 802), die Verifikation greift also.

## 2026-12-19 – Suche: Tiefe 1 immer vollständig (ME-50), SPEC C960-02 (ME-25)

- **Suche:** Tiefe 1 wird immer zu Ende gerechnet, auch nach `stop`, `quit` oder Knotenlimit. Vorher konnte `go depth n` gefolgt von `quit` ohne info-Zeile und mit ungesuchtem Zug (`bestmove a2a3`) enden. Bench unverändert 4118123.
- **SPEC 1.1:** neue Chess960-Stellung A8 (`1r4kr/8/8/8/8/8/8/1R4KR w HBhb - 0 1`, Perft d1–d5) mit beiden Rochaden; C960-02 prüft jetzt A8 (`g1h1`, `g1b1`) und A2 (`e1g1`, `e1c1`), weil in A7 keine Rochade möglich ist.

## 2026-12-19 – Taktik-Suite WAC (ME-19), SPEC 1.1

- **`tests/data/wac.epd`:** Win At Chess, 300 Stellungen, überarbeitete Fassung `wacnew.epd` aus Arasan (MIT, Commit `376d474`), unverändert; SHA-256 `9bfb7b42cf5bbc7f3d60ff767ca3be460e0ae4d9110ef9a71ddf0bd7071d4d46`. Alle Stellungen und `bm`-Züge mit python-chess als legal geprüft.
- **SPEC 1.1:** Anhang C mit Quelle, Lizenz, Prüfsumme und Lösungsregel; damit sind SRC-04, SRC-06, EVL-04 und NFR-04 testbar. Version 1.1 enthält außerdem ARG-01 bis ARG-10 (ME-52).
- **THIRD_PARTY.md:** Abschnitt „Test data“.

## 2026-12-19 – Kommandozeilenparameter (ME-52) und README-Abschnitte

- **Neue Parameter:** `-h`/`--help`, `-v`/`--version`, `--hash`, `--threads`, `--profile`, `--book` (setzt `OwnBook`), `--syzygy`, `--option "<Name>=<Wert>"` (wiederholbar). Ausführung von links nach rechts, danach optional ein Befehl: `bench`, `perft`, `divide` und neu `eval [FEN]`. Ohne Befehl startet SiCE normal mit diesen Einstellungen (für Engine-Argumente in GUIs).
- Werte aus der Kommandozeile werden als `default` in der `uci`-Ausgabe gemeldet.
- Ungültiger Aufruf: `error: …` und `try 'sice --help'` auf stderr, Exit-Code 2; fehlgeschlagener Befehl (z. B. ungültige FEN): Exit-Code 1.

## 2026-12-19 – Bench und Tuner (ME-18)

- **`bench [Tiefe]`** (UCI, Konsole und `sice bench [Tiefe]`): 34 feste Stellungen, Standardtiefe 13, Threads 1, Hash 16 MB (danach wiederhergestellt), ohne Buch und Tablebases, TT und History je Stellung geleert. Ausgabe je Stellung, am Ende `Nodes:`, `NPS:`, `Time:` (TOOL-01).
- **Bench-Knotenzahl: 4118123** (Tiefe 13), identisch mit `SICE_ARCH=generic` (BLD-05).
- **`tools/tuner/tuner.cpp`:** eigenes Programm `tuner` (BLD-03), Texel-Tuning mit Quiescence nur über Schläge, K-Anpassung, lokale Suche je Parameter, Ausgabe als Rodent-Profil. Argumente `--data`, `--out`, `--iterations`, `--params`, `--threads`, `--help`.
- **CMake:** gemeinsame Bibliothek `sice_core` (Brett, Optionen, Bewertung, Parameter) für `sice` und `tuner`.
- Eigene Smoke-Checks: zwei Bench-Läufe gleich; Tuner ohne Argumente → Exit 2 mit Hilfe; 1000 Stellungen → Fehler 0,07906 → 0,07837, das erzeugte Profil lädt ohne Warnung.

## 2026-12-19 – Syzygy-Endspieltabellen (ME-17)

- **`src/syzygy.cpp`:** Anbindung von Fathom (unverändert; `src/fathom.cpp` meldet zusätzlich die Zahl der WDL-Tabellen). `SyzygyPath` mit mehreren Ordnern (`:` bzw. `;`), Meldung `info string syzygy: <n> tables, max <k> pieces` oder `info string error: no Syzygy tables found in <Pfad>` (TB-01); `<empty>` schaltet aus.
- **Suche:** WDL ersetzt die Bewertung in Stellungen mit ≤ k Steinen nach Schlag oder Bauernzug (50-Züge-Zähler 0, keine Rochaderechte), Ergebnis in die TT; `tbhits` zählt (TB-02, SRC-08).
- **Wurzel:** DTZ (Fallback WDL) behält nur die Züge mit dem besten Ergebnis unter der 50-Züge-Regel (TB-03); gewonnene Wurzelstellung wird als `score cp 19999` angezeigt, solange die Suche kein Matt findet.
- Ohne `SyzygyPath` gibt es keine Zugriffe (`tbhits 0`, TB-04).
- Eigene Smoke-Checks: Build fehlerfrei; ungültiger Pfad → Fehlermeldung, Suche ohne Zugriffe. Ein Test mit echten Tabellen steht aus, weil in dieser Umgebung keine Syzygy-Dateien verfügbar sind.

## 2026-12-19 – Eröffnungsbuch (ME-16)

- **`src/book.cpp`:** Polyglot-Leser (Binärsuche in der Datei, Zugdekodierung inkl. Umwandlung und Rochade als „König schlägt Turm“), Schlüssel = chess-library-Hash (Polyglot-kompatibel, BOK-01).
- Mit `OwnBook` = true wird vor jeder Suche erst `GuideBookFile`, dann `MainBookFile` befragt; bei Treffer sofort `bestmove` ohne Suche (BOK-02). Nicht bei `go infinite`/`go ponder` und nicht im Chess960-Modus (BOK-07). Auch der Kommandozeilenmodus spielt Buchzüge.
- Auswahl zufällig nach Gewicht, `BookFilter` in % des Gesamtgewichts, `BookBestMove`, reproduzierbar über `RandomSeed` (BOK-03 bis BOK-05). Buchtiefe aus der Stärkebegrenzung (BOK-08).
- `BookFile` als nicht gelisteter Alias von `MainBookFile`. Fehlende Datei: `info string error: book not found: <Name>` (BOK-06); Buchpfade aus Profilen, die es nicht gibt, werden still übergangen (PRF-03).
- Suchpfad: wie angegeben, dann `books/<Name>` und `<Name>` neben dem Programm.
- **`tests/data/book_e4.bin`, `tests/data/book_e4_a3.bin`:** Testbücher (Startstellung → `e2e4` bzw. `e2e4` 90 / `a2a3` 10), Beschreibung in `tests/data/BOOKS.md`.
- Eigene Smoke-Checks: Buchzug ohne `info depth`; 100 Seeds mit `BookFilter` 0 → 86 × `e2e4`, 14 × `a2a3`; mit `BookFilter` 20 nur `e2e4`; `BookBestMove` → `e2e4`; Seed 7 zweimal gleich; Chess960 sucht; Elo 800 → Buchtiefe 0, Suche startet.

## 2026-12-19 – Stärke und Stil (ME-15)

- **`UCI_LimitStrength` + `UCI_Elo`** setzen `NpsLimit`, `EvalBlur` und die Buchtiefe nach den Rodent-IV-Formeln (STR-02); die Elo wird vorher um bis zu ±25 gestreut, reproduzierbar über `RandomSeed`. Beim Setzen erscheint `info string strength: elo <e> nps <n> blur <b> bookdepth <d>` (STR-05). Kalibrierungstabelle 800–2800 in `help.md` (STR-03); monoton in 100er-Schritten geprüft (STR-04).
- **`NpsLimit`** wirkt wie in Rodent ab Wurzeltiefe 2 (Suche dann mit einem Thread). **`EvalBlur`** addiert `blur/2 − ((Schlüssel xor Partie-Seed) mod blur)` zur Bewertung; `eval` zeigt den Versatz (STR-06).
- **`SearchSkill`** schaltet Suchtechniken in Rodents Reihenfolge ab: < 8 ohne Reverse Futility, < 7 ohne Aspiration Windows, < 6 ohne Late Move Pruning, < 5 ohne Futility- und SEE-Pruning, < 4 ohne Razoring, < 3 ohne LMR, < 2 ohne Null Move, 0 ohne TT-Abschneidungen.
- **`Selectivity`** skaliert weiter die LMR-Tabelle und setzt zusätzlich wie Rodent eine History-Grenze: ruhige Züge mit History ≥ (Selectivity − 100) % des Maximums werden weder beschnitten noch reduziert.
- Eigene Smoke-Checks: `RandomSeed` 1, Elo 1500 → nps 193, Elo 2000 → nps 5410 bei `go movetime 3000`; `NpsLimit` 5000 → nps 5001; `EvalBlur` 200 gleich bei gleichem Seed, verschieden bei anderem; `SearchSkill` 0 und 5 suchen fehlerfrei.

## 2026-12-19 – Rodent-Profile (ME-14)

- **`src/profile_parser.cpp`:** eigener Parser für Rodent-IV-Profile im Originalformat (`setoption name … value …` je Zeile, `;`/`#`-Kommentare und Leerzeilen ignoriert), ohne INI-Bibliothek (PRF-01). Alle 38 Profile aus `nescitus/rodent-iv/personalities` laden; Warnungen gibt es nur für die Zeilen ohne Wert in `alekhine.txt` und `topalov.txt`.
- Vor dem Laden werden alle Profiloptionen (Bewertungsparameter sowie `UCI_LimitStrength`, `UCI_Elo`, `NpsLimit`, `EvalBlur`, `SearchSkill`, `Selectivity`, `SlowMover`, `Contempt`, `BookFilter`, `MainBookFile`, `GuideBookFile`) auf Standard gesetzt (PRF-02); später gelesene Werte gewinnen (PRF-04, PRF-08).
- Unbekannte Optionen werden still ignoriert (PRF-03); fehlerhafte Zeilen werden mit `info string warning: <Datei> line <n>: …` übersprungen; fehlende Datei: `info string error: personality file not found: <Datei>`, nichts ändert sich (PRF-09). `PersonalityFile` `<empty>` setzt alles auf Standard (PRF-10).
- Suchpfad: absolut, relativ zum Arbeitsverzeichnis, dann `profiles/` neben dem Programm (PRF-07).
- Die Stärke- und Stiloptionen aus Profilen werden gespeichert; ihre Wirkung in Suche und Steuerung folgt mit ME-15 (Stärke) und ME-16 (Buch).
- `help.md` beschreibt Profile.

## 2026-12-19 – Bewertung nach Rodent IV (ME-13)

- **`src/params.h`, `src/params.cpp`:** tunebare Parameterstruktur `EvalParams` mit allen 152 Rodent-IV-Werten (Reihenfolge, interne Namen, Standardwerte und Bereiche aus Rodent `rodent.h`/`params.cpp`), dazu `Keep*`, PST-Stile und abgeleitete Tabellen. Die 56 Profilnamen von Rodent (`PawnValueMg` … `blockedcpawn`) erscheinen bei `uci` als spin-Optionen (OPT-01, EVL-07); Kurzformen `PawnValue` usw. setzen Mg und Eg (PRF-04); interne Namen (`N_ATT1`, `PMG5` …) sind für das Tuning setzbar, werden aber nicht gelistet.
- **`src/rodent_tables.h`:** PST-Tabellen (5 Stile), Mobilitäts-, Outpost-, Bauernketten-, kRoot- und Tropismustabellen unverändert aus Rodent IV (GPL-3, Commit 5760f47).
- **`src/evaluate.cpp`:** Tapered Eval nach Spielphase (N/B = 1, R = 2, Q = 4, max. 24) mit den Termen Material, Piece-Square Tables (Primär-/Sekundärstil mit Rodents Gewichtsverschiebung), Mobilität, Königssicherheit (Angriffseinheiten mit Rodents Gefahrentabelle, Schach-Drohungen, Tropismus, Bauernschild und -sturm, Bauernketten), Bauernstruktur (Doppel-, Isolani, rückständig, Masse, Kandidaten, Bindungen, Inseln), Freibauern (inkl. unaufhaltsamer Freibauern) und Tempo (EVL-01, EVL-02). Pawn Hash und Eval Cache je Suchthread (FR-21, EVL-05), geleert bei jeder Parameteränderung.
- **Asymmetrie:** `Keep*`, `OwnAttack`/`OppAttack`, `OwnMobility`/`OppMobility` gelten relativ zur Seite, die SiCE spielt (Seite am Zug beim Suchstart; bei `eval` die Seite am Zug).
- **Noch ohne Wirkung (PRF-06):** `PiecePressure`, `Lines`, `Outposts`, `Space`, `PawnStructure` (auch in Rodent IV unbenutzt), `FianchBase`, `FianchKing`, `ReturningB`, `blockedcpawn` – sie werden gespeichert und in einer späteren Version ausgewertet.
- **Abweichungen von Rodent IV** (offensichtliche Fehler im Original): Springerangriffe auf die Königszone vom Feld des Springers statt von a1/b1; Damen-Schachfelder als Turm- **oder** Läufer-Schachfelder (in Rodent immer leer); Gewichtsverschiebung der PST aus Sicht der Seite am Zug statt von Weiß, damit die Bewertung farbsymmetrisch ist (EVL-04).
- **`eval`** zeigt je Term Mg, Eg und gemischten Wert, Summe, Phase, die aktiven Figurenwerte und die Bewertung aus Sicht von Weiß und der Seite am Zug (TOOL-03, EVL-03).
- Eigene Smoke-Checks: Startstellung Material 0/0, Gesamt 14 (Tempo); 58 Zufallsstellungen und ihre Farbspiegelungen liefern identische Bewertungen; `PawnValue 120` + `PawnValueEg 140` ergibt 120/140; `Space` ändert nichts, `OwnAttack` ändert die Königssicherheit.

## 2026-12-19 – Zeitmanagement (ME-12)

- **`src/timeman.cpp`:** Sollzeit = (Restzeit − `Move Overhead`) / Züge bis zur Kontrolle (`movestogo`, sonst 30) + ¾ Inkrement, skaliert mit `SlowMover` (FR-30, TIM-03, TIM-08). Maximalzeit ≤ 1/5 der Restzeit + Inkrement und ≤ Restzeit − `Move Overhead` (FR-31, FR-32, TIM-02, TIM-05); bei `movestogo` > 1 zusätzlich ≤ 2 × Restzeit / movestogo. `movetime` nutzt die vorgegebene Zeit bis auf höchstens 20 ms Sicherheitsabstand.
- **Abbruch:** Die Suche endet hart an der Maximalzeit; nach jeder Iteration endet sie, wenn die Sollzeit × Stabilitätsfaktor erreicht ist (0,6 bei seit 6 Iterationen gleichem bestem Zug bis 1,5 bei gerade gewechseltem, TIM-04). Ein einziger legaler Zug wird nach Tiefe 1 gespielt, ein über zwei Iterationen gleich langes Matt beendet die Suche (FR-34, TIM-06, TIM-07). `depth`, `nodes`, `mate`, `movetime`, `infinite` wirken als feste Grenzen (TIM-01); `ponderhit` startet die Uhr neu.
- Eigene Smoke-Checks: `go wtime 60000` ≈ 1,3 s; `go wtime 1000 winc 0` ≈ 40 ms; `movestogo 10` bei 30 s ≈ 2,2 s; `Move Overhead` 500 bei 2 s ≈ 50 ms; `movetime 1000` ≈ 980 ms; B2 und B1 unter Zeitkontrolle sofort. Kurztest 4 Selbstpartien 10 s + 0,1 s ohne Zeitüberschreitung (der volle 100-Partien-Test folgt mit der Bewertung aus ME-13).

## 2026-12-19 – Schicht 4: Suche (ME-11)

- **Suche (`src/search.cpp`):** Iterative Deepening, Principal Variation Search mit Null-Fenstern, Quiescence Search mit Schlägen, Damenumwandlungen und – in der ersten Quiescence-Ebene – ruhigen Schachgeboten; im Schach alle Ausweichzüge. Geteilte, lock-freie TT für alle Lazy-SMP-Threads (Hilfsthreads überspringen einzelne Tiefen zur Streuung). MultiPV (SRC-09), Ponder (UCI-08), `searchmoves`.
- **Kürzungen und Erweiterungen (SRC-02),** jede einzeln abschaltbar über `namespace feature` am Anfang von `src/search.cpp` (Konstanten `NullMove`, `LMR`, `Futility`, `ReverseFutility`, `Razoring`, `LateMovePruning`, `MateDistancePruning`, `CheckExtension`, `SeePruning`, `AspirationWindows`):
  - Null Move Pruning (R = 3 + Tiefe/4 + Zuschlag nach Eval-Überschuss, nicht zweimal hintereinander, nur mit Figuren).
  - LMR mit Tabelle ln(Tiefe)·ln(Zugnummer)/2,25 (skaliert mit `Selectivity`/175), weniger in PV-Knoten, bei Killern, Schach und guter History, mehr bei „nicht improving“ und Cut-Knoten (FR-06).
  - Futility Pruning (Tiefe ≤ 6), Reverse Futility Pruning (Tiefe ≤ 8, FR-04), Razoring (Tiefe ≤ 3), Late Move Pruning (Tiefe ≤ 8, FR-05), Mate Distance Pruning (FR-07), Schach-Erweiterung um 1 (FR-08, begrenzt auf Ply < 2·Wurzeltiefe), SEE-Pruning für ruhige Züge und Schläge in der Suche sowie Schläge mit SEE < 0 in der Quiescence (FR-02).
  - Aspiration Windows ab Tiefe 5 (FR-03), Fail-low/Fail-high mit `upperbound`/`lowerbound`.
- **Zugsortierung (SRC-03):** TT-Zug, gute Schläge (MVV-LVA, SEE ≥ 0), Killer, History (FR-01, Bonus/Malus nach Tiefe²), schlechte Schläge.
- **Remiserkennung (DRW-01 bis DRW-05):** erste Wiederholung in der Suche, 50-Züge-Regel (außer Matt), ungenügendes Material, Patt; Remiswert −`Contempt` aus Sicht von SiCE.
- Eigene Smoke-Checks: B1, B2, B6 bis B9 wie in Anhang B; zwei Läufe `go depth 12` liefern identische Knotenzahl (SRC-06); 4 Threads ≈ 3,9-fache nps (SRC-07). Die Spielstärke folgt mit der Bewertung (ME-13).

## 2026-12-19 – Kommandozeilenmodus (ME-10)

- **`src/cli.cpp`:** Ist die erste Eingabezeile nicht `uci`, startet SiCE im Kommandozeilenmodus (MOD-03); `uci` wechselt jederzeit ins UCI-Protokoll (MOD-04).
- Befehle `new` (SiCE spielt Schwarz), Züge in SAN und UCI (illegal: `Illegal move: <Eingabe>`), `undo`, `fen [<FEN>]`, `go`, `level <Sekunden>` / `level depth <n>` (Standard 3 s), `d`/`print`, `flip`, `unicode on|off`, `profile <Datei>`, `force`, `help`, `eval`, `perft`, `divide`, `bench`, `quit`.
- Brett nach jedem Zug in ASCII (`KQRBNP`/`kqrbnp`/`.`, Reihen 8–1) oder Unicode, dazu `Fen:`, `Key:` und Seite am Zug. Partieende mit `Result: 1-0`, `0-1` oder `1/2-1/2` und Grund.
- `help.md`, `README.md` und `README_de.md` beschreiben den Modus.

## 2026-12-19 – Schicht 1: UCI-Protokoll, Optionen, Fehlerbehandlung (ME-9)

- **Betriebsarten:** `sice` ohne Argumente gibt nichts aus und wartet auf die erste Zeile; `uci` startet den UCI-Modus (MOD-01, MOD-02). Kommandozeilenaufrufe `sice perft`, `sice divide` (MOD-05); `sice bench` folgt mit ME-18, der Kommandozeilenmodus mit ME-10.
- **UCI (`src/uci.cpp`):** `uci` (`id name SiCE 0.1.0`, `id author Silitho`, alle Optionen, `uciok`), `isready` (auch während der Suche), `ucinewgame` (leert TT, History, Killer, neuer Zufallsstartwert), `position startpos|fen … moves …`, `go` mit allen Parametern aus UCI-05, `stop`, `ponderhit`, `setoption`, `quit` (auch während der Suche). Zusatzbefehle `d`/`print`, `eval` (vorläufig nur Material), `perft`, `divide`.
- **Optionen (`src/options.cpp`):** vollständige Tabelle aus SPEC Abschnitt 5, Namen ohne Groß-/Kleinschreibung, `spin`-Werte werden begrenzt (`info string warning: … out of range, set to …`), `<empty>` = leere Zeichenkette. `Hash` und `Threads` während der Suche wirken ab der nächsten Suche. Buch, Profile, Stärke und Syzygy werden schon angenommen und mit ihren Issues wirksam.
- **Fehlerbehandlung (ERR-01 bis ERR-06):** `info string unknown command: …`, `info string unknown option: …`, `info string error: invalid value for …`, `info string error: invalid FEN` (alte Stellung bleibt), `info string error: illegal move …` (Züge davor werden ausgeführt).
- **`Debug Log File` (VER-03):** protokolliert Ein- (`>>`) und Ausgaben (`<<`) mit Zeitstempel. Ausgaben sind threadsicher und werden sofort geschrieben (`src/output.cpp`).
- **Suchgerüst (Grundlage für ME-11/ME-12):** lock-freie, geteilte TT (`src/tt.cpp`, 4er-Buckets, Key-XOR-Daten), Iterative Deepening mit PVS, Quiescence mit Schlägen und Schachgeboten, Lazy SMP, MultiPV, Ponder, Remiserkennung mit `Contempt`, vollständige `info`-Zeilen mit `seldepth`, `multipv`, `hashfull`, `tbhits`, `lowerbound`/`upperbound`, `currmove` nach 1 s; ohne legalen Zug `info depth 0 score mate 0`/`cp 0` und `bestmove 0000` (UCI-09). Zeitberechnung vorläufig in `src/timeman.cpp`.
- **`help.md`:** Start, UCI-Befehle, Zusatzbefehle, Fehlermeldungen, Optionstabelle, Suchausgabe.

## 2026-12-19 – Schicht 2 und 3: Brett gekapselt, Perft, Zugsortierung (ME-8)

- **`src/position.h/.cpp`:** Klasse `sice::Position` kapselt chess-library (Brett, Make/Unmake, Null-Zug, legale Züge, Zobrist-/Polyglot-Schlüssel, Remiserkennung, UCI- und SAN-Notation). Eigene Plausibilitätsprüfung der FEN (8×8-Feld, genau ein König je Seite, keine Bauern auf Reihe 1/8, Seite nicht am Zug steht nicht im Schach); bei ungültiger FEN bleibt die alte Stellung. Fehlende FEN-Felder werden ergänzt (`-`, `-`, `0`, `1`).
- **Chess960:** X-FEN (`KQkq`) und Shredder-FEN (`HFhf`) werden im Chess960-Modus angenommen; Rochaden in UCI als „König schlägt eigenen Turm“, im Standardmodus als `e1g1`.
- **SEE** (Static Exchange Evaluation, Swap-Algorithmus) für Zugsortierung und späteres SEE-Pruning (FR-02).
- **`src/movepick.h/.cpp`:** Zugsortierung TT-Zug, gute Schläge (MVV-LVA, SEE ≥ 0) und Damenumwandlungen, Killer-Züge, ruhige Züge nach History (FR-01), schlechte Schläge, Unterverwandlungen. Eigener Modus für die Quiescence (Schläge, Damenumwandlungen, optional Schachgebote; im Schach alle Züge).
- **`perft` und `divide`** (FR-71) als Kommandozeilenaufruf `sice perft <Tiefe> [FEN]` bzw. `sice divide <Tiefe> [FEN]`, Ausgabe endet mit `Nodes: <n>`. `help.md` neu angelegt.
- Geprüft: alle Perft-Werte aus SPEC Anhang A bis Tiefe 5 (A7 in X-FEN und Shredder-FEN) und alle Polyglot-Schlüssel aus Anhang D stimmen.
- **SPEC-Hinweis:** Das Akzeptanzkriterium von C960-02 ist in A7 nicht erfüllbar (dort ist keine Rochade legal) (ME-25).

## 2026-12-19 – Schritt 1: chess-library und Fathom eingebunden (ME-7)

- **chess-library** (Disservin, MIT) unverändert unter `include/chess-library/chess.hpp`, gepinnt auf Commit `e6ef6b7a54a38534864f4cdafe8354162cd3e23e` (25.11.2026).
- **Fathom** (MIT) unverändert unter `external/fathom/`, gepinnt auf Commit `c9c6fef0dddc05d2e242c183acf5833149ab676d` (23.12.2025). Gebaut als C++ über `src/fathom.cpp` (Bibliothek `fathom`), damit Clang, GCC und MSVC dieselben Quellen übersetzen.
- **`THIRD_PARTY.md`** neu: Quellen, Commits und Lizenzen beider Bibliotheken (BLD-04).
- **`CMakeLists.txt`:** Version `0.1.0` (VER-01), Makro `SICE_VERSION`, Bibliothek `fathom`, `sice` linkt `fathom`.
- **`src/main.cpp`:** Setup-Prüfung, lädt die Startstellung und gibt die Zahl der legalen Züge aus (20).
- Geprüft: `cmake . && make` und `cmake -B build … && cmake --build build` bauen fehlerfrei mit GCC 13 und Clang 18 (Linux), `SICE_ARCH=native` und `generic`.

## 2026-12-19 – Projektstruktur und CMake-Gerüst

- **Verzeichnisse angelegt:** `src/`, `include/`, `external/fathom/`, `tools/tuner/`, `tests/` (Tests), `profiles/` (Rodent-Profile), `books/` (Polyglot-Bücher), jeweils mit kurzer `README.md` als Platzhalter.
- **`CMakeLists.txt`:** C++17, Release mit `-O3` (MSVC `/O2`), `Threads::Threads`, Option `SICE_ARCH` (`native`, `apple-silicon`, `x86-64-avx2`, `generic`; unbekannte Werte brechen ab), Targets `sice` und `tuner`. Noch ohne Engine-Logik: `src/main.cpp` und `tools/tuner/tuner.cpp` sind leere Platzhalter.
- **Bibliotheken:** chess-library und Fathom noch nicht eingebunden, das folgt in Schritt 1 nach Freigabe der SPEC.

## 2026-12-19 – Wechsel zu chess-library, Chess960, Lizenz, Eval-Umfang, Buchlogik


- **Brettbibliothek:** `libchess` (Mk-Chan) durch `chess-library` (Disservin, MIT, C++17, header-only, `include/chess-library/`, auf Commit gepinnt) ersetzt. Grund: libchess hat die Rochadefelder fest einprogrammiert und kann kein Chess960; letzter Commit Januar 2025.
- **Chess960** wird unterstützt (UCI-Option `UCI_Chess960`, X-FEN/Shredder-FEN). Im Chess960-Modus wird kein Eröffnungsbuch befragt.
- **Polyglot-Hash:** Die Aussage „Bibliotheks-Hash für das Buch nicht verwendbar“ gestrichen. chess-library nutzt die Polyglot-Random-Tabelle; die Kompatibilität wird in Schritt 1 mit Referenzschlüsseln geprüft.
- **Legale Züge:** Beschreibung präzisiert. Die Bibliothek liefert nur legale Züge, die Engine baut keine eigene Legalitätsprüfung.
- **Buchlogik:** erst `GuideBookFile`, dann `MainBookFile`; Auswahl zufällig nach Gewicht; `BookFilter` streicht Züge unter einem Prozentwert; neue Option `BookBestMove` erzwingt den besten Buchzug.
- **Eval Version 1:** Material, PST, Mobilität, Königssicherheit, Bauernstruktur, Freibauern. Übrige Rodent-Profilwerte werden eingelesen und später ausgewertet.
- **Lizenz:** GPL-3. Rodent-Standardwerte und PST-Tabellen dürfen übernommen werden.

## 2026-12-19 – Build-Varianten und Windows-Unterstützung


- **Plattformen:** macOS, Linux und **Windows** (MSVC oder Clang/MinGW). libchess und Fathom müssen auf allen drei bauen.
- **CPU-Ziel per CMake-Option `SICE_ARCH`:** `native` (Standard, `-march=native`, nur für den Build-Rechner), `apple-silicon` (`-mcpu=apple-m1`), `x86-64-avx2` (`-march=x86-64-v3`, MSVC `/arch:AVX2`), `generic` (keine CPU-Flags). Unter MSVC entspricht `native` dem Wert `x86-64-avx2`.
- Threads über CMake `Threads::Threads` statt fest verdrahtetem `-pthread`; MSVC baut mit `/O2`.
- Plattformneutraler Build-Befehl `cmake -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release` ergänzt; `cmake . && make` bleibt für macOS/Linux.

## 2026-12-19 – Rodent-Profile im Originalformat, Zielentscheidung, Futility Pruning und Razoring


- **Ziel festgelegt:** Ohne Profil spielt SiCE mit voller Spielstärke. „Menschliches“ Spiel entsteht nur über geladene Rodent-Profile.
- **Profilformat:** Vorhandene Rodent-IV-Profile werden unverändert gelesen. Format laut Rodent-IV-Quellcode (`personalities/*.txt`, `ReadPersonality()`): je Option eine Zeile `setoption name <Name> value <Wert>`, Kommentarzeilen mit `;`. Eigener Parser statt `inih`. Vor dem Laden werden alle Parameter auf Standardwerte gesetzt, unbekannte Optionen werden ignoriert.
- **Stärke und Stil:** Die Profiloptionen `UCI_LimitStrength`, `UCI_Elo`, `NpsLimit`, `EvalBlur`, `SearchSkill`, `Selectivity`, `SlowMover`, `Contempt`, `BookFilter`, `MainBookFile` und `GuideBookFile` wirken in Steuerung (Schicht 1) und Suche (Schicht 4), nicht nur in der Eval.
- **Suche:** Futility Pruning und Razoring zusätzlich zu LMR und NMP aufgenommen.
- **Suche:** Die Quiescence Search rechnet auch im Ablauf (Schritt 6) Schlagzüge und Schachgebote.
