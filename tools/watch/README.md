# Zuschauerseite für die Tests (ME-445)

Zeigt im Heimnetz, was der Testrechner gerade tut: die laufende Lichess-Partie von SiCE,
den Stand der fastchess-Matches und SPRTs, beendete Partien zum Nachspielen und die Warteschlange.
Nur Python-Standardbibliothek, keine externen Ressourcen. Die Figuren und Farben kommen aus `website/src`.

    nice -n 15 python3 tools/watch/server.py --root <Testordner> --queue <queue.json> --cache <archiv.json> --port 8765

Dann `http://<Rechnername>.local:8765/` öffnen. Anfragen von außerhalb privater Netze werden abgewiesen.
Nichts davon gehört ins Internet (keine Portfreigabe, kein Tunnel).

Der Server liest nur: höchstens alle 2 Sekunden, nur den Zuwachs der Dateien, und, bis auf den Blick für die
Meldungen, nur, wenn jemand die Seite offen hat.

## Sprache

Die Seite gibt es auf Deutsch und Englisch. Ohne Wahl gilt die Sprache des Browsers (Deutsch, sonst Englisch); der Knopf oben wechselt und der Browser merkt sich das, `?lang=de` oder `?lang=en` in der Adresse legt es fest. Die Texte des Servers stehen in `i18n.py`; die Mitteilung am Rechner bleibt deutsch.

## Woher die Daten kommen

- Matches: Ordner mit `match.pgn` + `match.log` oder `games.pgn` + `output.txt` (`sprt.py`),
  bis vier Ebenen unter `--root`, geändert in den letzten drei Tagen.
- Lichess-Partie: das Debug-Protokoll von lichess-bot (`lichess_bot_auto_logs/lichess-bot.log`).
- Warteschlange: füllt sich selbst. Vorbereitete (`sprt.py start --dry-run`), laufende und frisch
  beendete Läufe sowie laufende Abstimmungen erscheinen von allein, mit Titel und Text aus `--title`
  und `--text`. Eine JSON-Datei (`queue.example.json`) ist nur noch für Ergänzungen da: Reihenfolge,
  Tests ohne Ordner, Notizen. Ein Eintrag findet seinen Lauf über `folder` oder die ME-Nummer im Titel.
- Parameter-Abstimmung: die Ausgabe von `tools/spsa/spsa.py` in einer `.log`-, `.txt`- oder `.out`-Datei.

## Zahlen je Test und Archiv

Partien je Minute und voraussichtliches Ende, Partiepaare, LOS, Remisquote, Warnung bei
Zeitüberschreitungen, Abstürzen und illegalen Zügen (aus dem Protokoll von fastchess),
Testbedingungen, Elo- und LLR-Verlauf, Ergebnisse nach Farbe und Eröffnung, Partielänge,
Auslastung des Rechners und ein Archiv aller Tests, deren Partien noch unter `--root` liegen.

`sprt.py` merkt sich den Commit der Arbeitsordner, aus denen die Programme stammen (oder `--new-rev`,
`--base-rev`); die Seite verlinkt dann den Vergleich auf GitHub. In der Warteschlange von Hand:
`"code": {"base": "<commit>", "new": "<commit>"}`. Die SPRT-Eröffnungen in `openings.epd` haben fast
nie einen Eröffnungsnamen.

Außerdem: nElo, eine Hochrechnung des SPRT-Endes, wie die Partien endeten, auffällige Partien,
Suchtiefe und Tempo je Version, der Fortschritt über alle SPRT-Tests, PGN-Download und ein Großbild.
Zugzeiten, Tiefe und Bewertungen fehlen in Läufen, die vor dem 26.12.2026 mit `sprt.py` gestartet
wurden (PGN ohne Kommentare).

Dazu die Zeit je Zug nach Zugnummer (beim Nachspielen als Diagramm), der Ausgang der Partiepaare und
eine Eröffnungsbilanz über alle Partien: welche Startstellungen fast nur remis oder einseitig
ausgehen. Die Namen dort sind ungefähr (nächstliegende bekannte Stellung aus `src/openings_data.h`).

## Meldungen

Hört ein Match oder eine Abstimmung auf zu laufen oder meldet fastchess Abstürze, Hänger, illegale
Züge oder Zeitüberschreitungen, erscheint das oben auf der Seite und unter macOS als Mitteilung. Der
Server sieht dafür einmal je Minute nach, auch wenn niemand die Seite offen hat, und merkt sich die
Meldungen in `events.json` neben `--cache` (oder `--events <Datei>`).

## Autostart (macOS)

    python3 tools/watch/autostart.py install --root <Testordner> --queue <queue.json> --cache <archiv.json> --port 8765
    python3 tools/watch/autostart.py remove

Vorher den von Hand gestarteten Server beenden. Die Seite startet dann nach der Anmeldung des
Benutzers (nach einem Neustart also erst, wenn jemand angemeldet ist) und nach einem Absturz neu.
Ausgaben stehen in `~/Library/Logs/sice-watch.log`.

## Rangliste (Ordo)

Ist [Ordo](https://github.com/michiguel/Ordo) (GPL 3, nicht Teil von SiCE) vorhanden, zeigt die Seite
eine Rangliste aus allen gespeicherten Partien, höchstens alle 10 Minuten neu und nie während einer
Tempomessung. Gesucht wird `--ordo`, dann `PATH`, dann `<Testordner>/tools/Ordo/ordo`
(`git clone https://github.com/michiguel/Ordo tools/Ordo && make -C tools/Ordo`).

Während einer erkannten Tempomessung (`sice … bench`) werden alte Matches nicht neu gelesen.

## Zeiten in der Warteschlange

Laufende Tests: aus dem gemessenen Tempo. Wartende: Partienzahl, Bedenkzeit und gleichzeitige Partien
aus der vorbereiteten Konfiguration im Ordner des Eintrags (sonst aus `plan`), Sekunden je Partie aus dem
Lauf mit der ähnlichsten Bedenkzeit, immer als Schätzung gekennzeichnet. Fertig ist ein Eintrag, wenn sein
Lauf entschieden ist oder alle Partien gespielt sind. Ohne Testordner hilft nur `"done": true`
(mit `actual_minutes`). Weitere Felder: `plan` (`games`, `tc`, `concurrency`, `sprt`, `adjudication`,
`minutes`, `kind`), `note`, `assumption`, `not_before`.

## Live-Bretter der Testpartien

`tools/sprt/sprt.py` lässt fastchess die Engines mitprotokollieren (`fastchess.log`, etwa 1 MB je
Partie, abschaltbar mit `--no-live`). Daraus liest die Seite Brett, Uhren, letzten Zug, Bewertung,
Tiefe, Knoten/s und Zugfolge. Andere Match-Skripte brauchen dafür
`-log file=<Ordner>/live.log level=trace engine=true realtime=true`. Ohne Protokoll zeigt die Seite
nur, welche Partien laufen.

In beendeten Partien fehlen Hauptvariante und Restzeit; dafür bräuchte es
`-pgnout ... pv=true timeleft=true`.
