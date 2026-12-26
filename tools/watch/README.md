# Zuschauerseite für die Tests (ME-445)

Zeigt im Heimnetz, was der Testrechner gerade tut: die laufende Lichess-Partie von SiCE,
den Stand der fastchess-Matches und SPRTs, beendete Partien zum Nachspielen und die Warteschlange.
Nur Python-Standardbibliothek, keine externen Ressourcen. Die Figuren und Farben kommen aus `website/src`.

    nice -n 15 python3 tools/watch/server.py --root <Testordner> --queue <queue.json> --port 8765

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

## Was bei Testpartien fehlt

fastchess schreibt eine Partie erst nach ihrem Ende. Für laufende Partien gibt es deshalb weder
Brett noch Uhren, letzten Zug, Bewertung, Tiefe, Knoten/s oder Hauptvariante. Künftige Läufe
bräuchten dafür (in `tools/sprt/sprt.py` noch nicht gesetzt):

- live: `-log file=<Datei> level=trace engine=true realtime=true`, dann stehen `position`, `go` und
  `info` während der Partie im Protokoll (große Dateien; die Seite müsste das Format noch lesen),
- in beendeten Partien zusätzlich Knoten/s, Hauptvariante und Restzeit:
  `-pgnout ... nodes=true nps=true pv=true timeleft=true`; in `sprt.py` entsprechend
  `track_nodes`, `track_nps`, `track_pv`, `track_timeleft` und `min: false` (sonst fehlen auch
  Bewertung und Eröffnungsname in SPRT-Partien).

Eine fertige Alternative mit Live-Brettern ist fastchess-gui (ME-427).
