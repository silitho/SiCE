# Zuschauerseite für die Tests (ME-445)

Zeigt im Heimnetz, was der Testrechner gerade tut: die laufende Lichess-Partie von SiCE,
den Stand der fastchess-Matches und SPRTs, beendete Partien zum Nachspielen und die Warteschlange.
Nur Python-Standardbibliothek, keine externen Ressourcen. Die Figuren und Farben kommen aus `website/src`.

    nice -n 15 python3 tools/watch/server.py --root <Testordner> --queue <queue.json> --cache <archiv.json> --port 8765

Dann `http://<Rechnername>.local:8765/` öffnen. Anfragen von außerhalb privater Netze werden abgewiesen.
Nichts davon gehört ins Internet (keine Portfreigabe, kein Tunnel).

Der Server liest nur: höchstens alle 2 Sekunden, nur den Zuwachs der Dateien, und nur, wenn jemand
die Seite offen hat.

## Woher die Daten kommen

- Matches: Ordner mit `match.pgn` + `match.log` oder `games.pgn` + `output.txt` (`sprt.py`),
  bis drei Ebenen unter `--root`, geändert in den letzten drei Tagen.
- Lichess-Partie: das Debug-Protokoll von lichess-bot (`lichess_bot_auto_logs/lichess-bot.log`).
- Warteschlange: eine von Hand gepflegte JSON-Datei, siehe `queue.example.json`. `folder` verbindet
  einen Eintrag mit dem Ordner eines Matches.

## Zahlen je Test und Archiv

Partien je Minute und voraussichtliches Ende, Partiepaare, LOS, Remisquote, Warnung bei
Zeitüberschreitungen, Abstürzen und illegalen Zügen (aus dem Protokoll von fastchess),
Testbedingungen, Elo- und LLR-Verlauf, Ergebnisse nach Farbe und Eröffnung, Partielänge,
Auslastung des Rechners und ein Archiv aller Tests, deren Partien noch unter `--root` liegen.

`sprt.py` speichert keinen Commit. Ein Warteschlangen-Eintrag kann ihn von Hand nennen:
`"code": {"base": "<commit>", "new": "<commit>"}`; die Seite verlinkt dann den Vergleich auf GitHub.
Eröffnungsnamen und Zugzeiten fehlen in Läufen mit `min: true` (`sprt.py`).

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

In beendeten Partien fehlen Knoten/s, Hauptvariante und Restzeit; dafür bräuchte es
`-pgnout ... nodes=true nps=true pv=true timeleft=true`.
