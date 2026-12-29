"""German and English for the texts the server makes. German is the source; a text is a `Msg`, a
string that reads German and remembers its template, so that it can be given out in English too.
Titles, names and notes written by people stay as they are."""

LANGUAGES = ("de", "en")


class Msg(str):
    def __new__(cls, template, *args):
        self = str.__new__(cls, template % args if args else template)
        self.template, self.args = template, args
        return self

    def english(self):
        text = EN[self.template]
        return text % tuple(translate(a, "en") for a in self.args) if self.args else text


class Both(Msg):
    """A text already made in both languages, as kept in a file."""

    def __new__(cls, german, english):
        self = str.__new__(cls, german)
        self.other = english
        return self

    def english(self):
        return self.other


class Dec(str):
    """A number with a decimal point in English and a decimal comma in German."""

    def __new__(cls, form, value):
        self = str.__new__(cls, (form % value).replace(".", ","))
        self.plain = form % value
        return self


def translate(value, lang):
    """A copy of JSON-like data in the language; German data is returned as it is."""
    if lang != "en":
        return value
    if isinstance(value, Msg):
        return value.english()
    if isinstance(value, Dec):
        return value.plain
    if isinstance(value, dict):
        return {translate(k, lang): translate(v, lang) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [translate(v, lang) for v in value]
    return value


EN = {
    # how games ended
    'Matt': 'Mate',
    'Stellungswiederholung': 'Repetition',
    '50-Züge-Regel': 'Fifty-move rule',
    'zu wenig Material': 'Insufficient material',
    'Patt': 'Stalemate',
    'Zeit abgelaufen': 'Time forfeit',
    'vorzeitig gewertet': 'Adjudicated',
    'Absturz oder Hänger': 'Crash or hang',
    'illegaler Zug': 'Illegal move',
    'unbekannt': 'Unknown',
    # game pairs
    'beide Remis': 'both drawn',
    'Weiß gewann beide (Stellung einseitig)': 'White won both (one-sided position)',
    'Schwarz gewann beide (Stellung einseitig)': 'Black won both (one-sided position)',
    'ein Programm gewann beide': 'one program won both',
    'ein Sieg, ein Remis': 'one win, one draw',
    # striking games
    'Weiß': 'White',
    'Schwarz': 'Black',
    '%s sah sich klar im Vorteil (%+.1f) und gewann nicht': '%s saw a clear advantage (%+.1f) and did not win',
    'Bewertung von %s springt von %+.1f auf %s': 'Score of %s jumps from %+.1f to %s',
    'ab %d': '%d and more',
    'Zug %s nicht lesbar': 'Move %s cannot be read',
    # conditions of a test
    'Neu': 'New',
    'Vergleich': 'Base',
    '%s (Programm %s)': '%s (program %s)',
    'Bedenkzeit': 'Time control',
    'Eröffnungen': 'Openings',
    'keine Datei (Buch der Engines)': "no file (the engines' books)",
    'Gleichzeitige Partien': 'Games at the same time',
    'Vorzeitige Wertung': 'Adjudication',
    'Remis und Aufgabe durch fastchess': 'draw and resign by fastchess',
    'aus': 'off',
    'SPRT': 'SPRT',
    '[%g, %g] normalisierte Elo, alpha %g, beta %g': '[%g, %g] normalized Elo, alpha %g, beta %g',
    # pace and estimates
    'Endzeiten der letzten Partien': 'end times of the latest games',
    'von dieser Seite beobachtet': 'observed by this page',
    'seit dem Start von fastchess': 'since fastchess started',
    'Start bis letzte Partie': 'start to latest game',
    'Partienzahl, Bedenkzeit oder gleichzeitige Partien nicht bekannt': 'number of games, time control or games at the same time unknown',
    'kein früherer Lauf mit gemessenem Tempo': 'no earlier run with a measured speed',
    '%d Partien, %s s + %s s, %d gleichzeitig; %s s je Partie gemessen in „%s“ (%s s + %s s)': '%d games, %s s + %s s, %d at the same time; %s s per game measured in "%s" (%s s + %s s)',
    '%d Partien, %s s + %s s, %d gleichzeitig; %s s je Partie hochgerechnet aus „%s“ (%s s + %s s)': '%d games, %s s + %s s, %d at the same time; %s s per game scaled from "%s" (%s s + %s s)',
    # queue
    'Automatisch aus dem Testordner erkannt.': 'Found in the test folder.',
    'gemessenes Tempo: %s Partien je Minute (%s)': 'measured speed: %s games per minute (%s)',
    'tatsächlich, aus dem Testordner': 'actual, from the test folder',
    'Dauer nicht erkennbar (unterbrochen oder ohne Zeitstempel)': 'duration unknown (interrupted or without time stamps)',
    'von Hand als erledigt eingetragen': 'entered as done by hand',
    'ein späterer Test läuft schon; hier liegt kein Testordner vor': 'a later test is already running; there is no test folder for this one',
    'Dauer nicht festgelegt, von Hand angesetzt': 'duration not fixed, set by hand',
    'Parameter-Abstimmung (SPSA) %s': 'Parameter tuning (SPSA) %s',
    'Iteration %d von %d.': 'Iteration %d of %d.',
    'bisheriges Tempo der Abstimmung': 'speed of the tuning so far',
    '%s; %s': '%s; %s',
    # computer
    'Testpartien (Engines und fastchess)': 'Test games (engines and fastchess)',
    'Lichess-Bot': 'Lichess bot',
    'Zuschauerseite': 'Spectator page',
    'Alles andere': 'Everything else',
    # approximate openings
    'ähnlich %s': 'like %s',
    'Endspiel': 'Endgame',
    'Offene Stellung (e4 e5)': 'Open position (e4 e5)',
    'Sizilianischer Aufbau': 'Sicilian structure',
    'e4-Aufbau': 'e4 structure',
    'Damenbauern-Aufbau (d4 d5)': "Queen's pawn structure (d4 d5)",
    'd4-Aufbau': 'd4 structure',
    'Englischer Aufbau': 'English structure',
    'Flankenaufbau': 'Flank structure',
    # messages
    'läuft nicht mehr, ohne eine gespielte Partie (Absturz oder angehalten).': 'is no longer running and has not played a game (crash or stopped).',
    ' %d %s%s.': ' %d %s%s.',
    'Partie': 'game',
    'Partien': 'games',
    ', %+.1f ± %.1f Elo': ', %+.1f ± %.1f Elo',
    'ist beendet: angenommen.': 'has ended: accepted.',
    'ist beendet: abgelehnt.': 'has ended: rejected.',
    'ist beendet: alle Partien gespielt.': 'has ended: all games played.',
    'läuft nicht mehr, ohne Ergebnis (abgestürzt oder angehalten).': 'is no longer running, without a result (crashed or stopped).',
    '%s%s': '%s%s',
    '„%s“ %s': '"%s" %s',
    'Die Parameter-Abstimmung (%s) läuft nicht mehr.': 'The parameter tuning (%s) is no longer running.',
    'Abstürze': 'crashes',
    'Hänger': 'hangs',
    'illegale Züge': 'illegal moves',
    'Zeitüberschreitungen': 'time forfeits',
    'Achtung, „%s“ meldet %s.': 'Attention, "%s" reports %s.',
}
