# SiCE - Fuzz-Test (ERR-07)

SPEC ERR-07: 10 000 zufällige, teils ungültige Befehlszeilen führen zu keinem Absturz, danach antwortet `isready` mit `readyok`.

| Datei | Inhalt |
| :-- | :-- |
| `fuzz_test.sh [Anzahl]` | der Test, Standard 10 000 Zeilen, wenige Sekunden |
| `generate_random_uci.sh [Anzahl]` | erzeugt die Befehlszeilen: gültige Befehle, Optionen, Stellungen, zufällige Zeichenketten |
| `run_all_fuzz_tests.sh` | Startskript des Ordners |
