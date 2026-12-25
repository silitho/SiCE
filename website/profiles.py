"""The opponent profiles for the documentation page (build.py) and the wiki (wiki.py).

NUMBERS: from "sice fingerprint <name> games 200 depth 6" (version 0.3.77), per profile the sacrifices
per 100 plies, the draw rate in %, the share of sides that castled in % and the game length in moves.
Measure again after a change to the evaluation or to a profile."""
DEFAULT = (3.0, 18, 55, 52)

# symbol, German group, English group, then per profile: file, nickname (de, en), style (de, en),
# challenge (de, en)
GROUPS = [
    ('♞', 'Angreifer', 'Attackers', [
        ('tal', 'Opfert zuerst, rechnet später', 'Sacrifices first, counts later', 'Stellt den Angriff auf deinen König weit über alles andere und rochiert selbst selten.', 'Puts the attack on your king far above everything else and rarely castles.', 'Nimm die Opfer an, tausch Figuren und bring deinen König früh in Sicherheit.', 'Accept the sacrifices, trade pieces and get your king to safety early.'),
        ('topalov', 'Immer auf dem Gaspedal', 'Foot on the gas', 'Will Aktivität, Angriff und vorrückende Bauern und remisiert von allen Profilen am seltensten.', 'Wants activity, attack and advancing pawns and draws less often than any other profile.', 'Halte die Stellung geschlossen und warte, bis der Angriff Material gekostet hat.', 'Keep the position closed and wait until the attack has cost material.'),
        ('bosboom', 'Der Zauberkünstler', 'The conjurer', 'Gewichtet Material gering und Bauernstürme sehr hoch; Partien werden schnell scharf.', 'Counts material for little and pawn storms for a lot; games get sharp quickly.', 'Rechne jedes Schlagen nach und gib lieber etwas zurück, um Figuren zu tauschen.', 'Check every capture and rather give something back to trade pieces.'),
        ('kasparov', 'Initiative um fast jeden Preis', 'The initiative at almost any price', 'Aktiv, angriffslustig, tauscht selten und nimmt sich in Uhrenpartien viel Bedenkzeit.', 'Active and aggressive, trades rarely and takes plenty of time in clocked games.', 'Tausch die Damen und spiel ein Endspiel; achte auf die Uhr, denn oft wird die Zeit knapp.', 'Trade queens and play an endgame; watch the clock, as time often gets short for it.'),
        ('alekhine', 'Kombiniert aus jeder Lage', 'Combines from anywhere', 'Aktiv und angriffsfreudig, mit einer Vorliebe für Läufer.', 'Active and keen to attack, with a liking for bishops.', 'Nimm ihm ein Läuferpaar, bevor die Stellung sich öffnet.', 'Take away a bishop of the pair before the position opens.'),
        ('marshall', 'Lieber Angriff als Ruhe', 'Attack rather than calm', 'Hoher Wert auf eigenen Angriff und eigene Beweglichkeit, opferbereit.', 'Values its own attack and mobility highly and is ready to sacrifice.', 'Verteidige ruhig, tausch die Angreifer und zähl am Ende das Material.', 'Defend calmly, trade the attackers and count the material at the end.'),
        ('morphy', 'Entwicklung und offene Linien', 'Development and open lines', 'Gibt Material leicht für Aktivität und spielt ungern auf Remis.', 'Gives material for activity easily and is reluctant to draw.', 'Entwickle erst alle Figuren, bevor du etwas einsammelst.', 'Develop all your pieces before you grab anything.'),
        ('anderssen', 'Die romantische Schule', 'The romantic school', 'Sorgt sich wenig um deinen Angriff und drückt gern gegen deine Figuren.', 'Cares little about your attack and likes to put pressure on your pieces.', 'Greif selbst an; der Gegenangriff ist oft mehr wert als die Verteidigung.', 'Attack yourself; the counterattack is often worth more than defence.'),
        ('amanda', 'Erst angreifen, dann beweglich werden', 'Attack first, mobility second', 'Schätzt den eigenen Angriff hoch und die eigene Beweglichkeit gleich danach.', 'Rates its own attack highly and its own mobility right after it.', 'Nimm ihren Figuren Felder und tausch die aktivste zuerst.', 'Take squares from its pieces and trade the most active one first.'),
        ('ampere', 'Angriff mit sauberen Bauern', 'Attack with a tidy pawn structure', 'Greift an, achtet dabei aber auf die Bauernstruktur und Freibauern.', 'Attacks but keeps an eye on the pawn structure and passed pawns.', 'Stoppe Freibauern früh und such Gegenspiel am anderen Flügel.', 'Stop passed pawns early and look for counterplay on the other wing.'),
        ('dynamic', 'Alles muss sich bewegen', 'Everything must move', 'Beweglichkeit beider Seiten zählt viel, dazu etwas Opferlust und Läufer.', 'Mobility of both sides counts for a lot, with some taste for sacrifices and bishops.', 'Bau dir feste Vorposten, die seine Figuren nicht vertreiben können.', 'Build firm outposts that its pieces cannot chase away.'),
        ('partisan', 'Aus dem Hinterhalt', 'From ambush', 'Sehr hoher Wert auf den Angriff auf deinen König, sonst unauffällig.', 'Puts a lot of weight on attacking your king and is unremarkable otherwise.', 'Zieh den König rechtzeitig weg und tausch seine Angreifer.', 'Move your king out of the way in time and trade its attackers.'),
        ('fischer', 'Klar, aktiv, kein Remis', 'Clear, active, no draws', 'Aktiv und ausgewogen im Angriff, mit deutlicher Abneigung gegen Remis.', 'Active and balanced in attack, with a clear dislike of draws.', 'Halte solide dagegen; wer das Remis nicht will, überzieht manchmal.', 'Stand firm; a player who refuses the draw sometimes overreaches.'),
    ]),
    ('♝', 'Trickser', 'Tricksters', [
        ('swindler', 'Macht es unübersichtlich', 'Makes a mess of it', 'Sucht spekulative Verwicklungen, behält die Figuren auf dem Brett und opfert mehr als üblich.', 'Looks for speculative complications, keeps the pieces on and sacrifices more than usual.', 'Vereinfache, sobald du vorne bist, und lass dich nicht zu schnellen Zügen verleiten.', 'Simplify as soon as you are ahead and do not be rushed into quick moves.'),
        ('antihuman', 'Gegen Menschen gebaut', 'Built to play people', 'SiCEs eigenes Profil: offene, taktische Stellungen, wenig Remis, Damen und Türme bleiben lange.', 'SiCE’s own profile: open, tactical positions, few draws, queens and rooks stay on.', 'Such ruhige Stellungen und tausch die Schwerfiguren ab.', 'Aim for quiet positions and trade the heavy pieces.'),
        ('strangler', 'Schnürt den König ein', 'Tightens the noose', 'Sehr hoher Wert auf Angriff und darauf, deine Figuren einzuschränken.', 'Puts a very high value on attack and on restricting your pieces.', 'Befreie dich früh mit einem Bauernhebel, bevor der Platz ausgeht.', 'Free yourself early with a pawn break before you run out of room.'),
        ('larsen', 'Abseits der Lehrbücher', 'Off the beaten path', 'Stellt Druck gegen Figuren und Vorposten über den direkten Königsangriff.', 'Puts pressure on pieces and outposts above a direct attack on the king.', 'Halte alle Figuren gedeckt und bleib beim einfachen Plan.', 'Keep every piece protected and stick to a simple plan.'),
        ('spitfire', 'Bissig und vorsichtig zugleich', 'Snappish and careful at once', 'Nimmt deinen Angriff sehr ernst, meidet Remis und behält gern die Dame.', 'Takes your attack very seriously, avoids draws and likes to keep the queen.', 'Spiel am Flügel, wo sein König nicht steht, und biete den Damentausch an.', 'Play on the wing away from its king and offer a queen trade.'),
        ('grumpy', 'Der Griesgram', 'The grouch', 'Mag verrammelte Stellungen, will kein Remis und denkt in Uhrenpartien etwas länger.', 'Likes blocked positions, wants no draw and thinks a bit longer in clocked games.', 'Öffne die Stellung mit Bauernzügen, wenn deine Figuren besser stehen.', 'Open the position with pawn moves when your pieces stand better.'),
        ('pawnsacker', 'Ein Bauer mehr oder weniger', 'A pawn here or there', 'Nah an der Standardeinstellung: Material zählt etwas weniger, dazu etwas Raumdrang.', 'Close to the default settings: material counts a little less, with some appetite for space.', 'Nimm angebotene Bauern und tausch ab; im Endspiel zählen sie.', 'Take offered pawns and trade down; they count in the endgame.'),
    ]),
    ('♜', 'Verteidiger', 'Defenders', [
        ('petrosian', 'Lässt nichts zu', 'Allows nothing', 'Achtet stark auf deinen Angriff und deine Beweglichkeit und hält Vorposten in Ehren.', 'Watches your attack and your mobility closely and values outposts.', 'Hab Geduld, verbessere Figur um Figur und erzwing nichts.', 'Be patient, improve one piece at a time and force nothing.'),
        ('defender', 'Die Mauer', 'The wall', 'Zurückhaltend und materialbewusst, mit einem leichten Hang zum Remis.', 'Restrained and careful with material, with a slight leaning towards the draw.', 'Spiel auf zwei Flügeln, damit die Mauer sich strecken muss.', 'Play on both wings so that the wall has to stretch.'),
        ('deborah', 'Sicherheit und Läufer', 'Safety and bishops', 'Defensiv, mit Freude an Läufern und am Druck gegen ungedeckte Figuren.', 'Defensive, fond of bishops and of pressing on loose pieces.', 'Deck alles und nimm dir mit den Bauern langsam Raum.', 'Protect everything and take space slowly with your pawns.'),
        ('pedrita', 'Bauern vor allem', 'Pawns above all', 'Zurückhaltend, mit Gewicht auf Königsschutz, Bauern und Freibauern.', 'Restrained, with weight on king shelter, pawns and passed pawns.', 'Greif die Bauernkette an ihrer Basis an.', 'Attack the pawn chain at its base.'),
        ('kortchnoi', 'Der Gegenangreifer', 'The counterattacker', 'Nimmt Angriffe ernst und hält dagegen, bei ausgewogenem Spiel sonst.', 'Takes attacks seriously and fights back, balanced otherwise.', 'Greif nur an, wenn die Figuren wirklich bereitstehen.', 'Only attack when your pieces are really ready.'),
        ('lasker', 'Der Praktiker', 'The practical one', 'Sucht nicht den Königsangriff, sondern solides Spiel mit Sinn für Material.', 'Does not look for a king attack but plays solidly with an eye on material.', 'Entwickle zügig und nutze die Zeit, die es sich lässt.', 'Develop briskly and use the time it gives you.'),
        ('steinitz', 'Eng, aber fest', 'Cramped but solid', 'Nimmt enge Stellungen in Kauf, zählt Material hoch und meidet Remis.', 'Accepts cramped positions, rates material highly and avoids draws.', 'Sammle Entwicklungsvorsprung und öffne Linien, bevor es sich entfaltet.', 'Build a lead in development and open lines before it unfolds.'),
    ]),
    ('♛', 'Strategen', 'Strategists', [
        ('karpov', 'Langsam zudrücken', 'The slow squeeze', 'Bauernstruktur, Freibauern und Vorposten zählen mehr als wilder Angriff.', 'Pawn structure, passed pawns and outposts count for more than a wild attack.', 'Halte deine Bauern heil und such aktives Figurenspiel.', 'Keep your pawns intact and look for active piece play.'),
        ('botvinnik', 'Nach Plan', 'By the plan', 'Ausgewogen, mit Gewicht auf gesunden Bauern und Freibauern.', 'Balanced, with weight on sound and passed pawns.', 'Bring Bewegung ins Spiel, wo sein Plan Ruhe braucht.', 'Stir things up where its plan needs calm.'),
        ('nimzowitsch', 'Blockade', 'The blockade', 'Überdeckt, blockiert und drückt: Vorposten und Bauernmassen zählen, Remis weniger.', 'Overprotects, blockades and presses: outposts and pawn masses count, draws less so.', 'Untergrabe die Vorposten mit Bauern, bevor sie fest stehen.', 'Undermine the outposts with pawns before they are settled.'),
        ('reti', 'Druck aus der Ferne', 'Pressure from afar', 'Freibauern, Bauernschwächen und Druck gegen Figuren zählen mehr als der Königsangriff.', 'Passed pawns, pawn weaknesses and pressure on pieces count for more than a king attack.', 'Besetz das Zentrum und halte es gedeckt.', 'Occupy the centre and keep it protected.'),
        ('spassky', 'Raum und Vorsicht', 'Space and care', 'Defensiv veranlagt, mit Sinn für Bauernstruktur und deinen Angriff.', 'Defensive by nature, mindful of pawn structure and of your attack.', 'Kämpf um Raum; eingeengt fühlt sich dieser Stil nicht wohl.', 'Fight for space; this style is less at home when cramped.'),
        ('tarrasch', 'Freiheit für die Figuren', 'Freedom for the pieces', 'Offenes Spiel, Beweglichkeit und Läufer.', 'Open play, mobility and bishops.', 'Halte die Stellung geschlossen und setz auf deine Springer.', 'Keep the position closed and rely on your knights.'),
        ('cloe', 'Hinter verschlossenen Türen', 'Behind closed doors', 'Mag geschlossene Stellungen, Bauernketten und einen gut geschützten König.', 'Likes closed positions, pawn chains and a well sheltered king.', 'Brich die Kette auf, bevor sie ganz steht.', 'Break the chain before it is complete.'),
        ('preston', 'Der Kassierer', 'The cashier', 'Materialistisch, mit mäßigem Angriff und Druck gegen deine Figuren; meidet Remis.', 'Materialistic, with a moderate attack and pressure on your pieces; avoids draws.', 'Opfere gezielt für Aktivität, es gibt Material ungern zurück.', 'Sacrifice with purpose for activity; it is slow to give material back.'),
        ('anand', 'Der Schnelle', 'The quick one', 'Opfert etwas öfter als der Standard und spielt in Uhrenpartien etwas schneller.', 'Sacrifices a little more often than the default and moves a bit faster in clocked games.', 'Stell früh Probleme, die sich nicht auf den ersten Blick lösen.', 'Set problems early that cannot be solved at a glance.'),
    ]),
    ('♟', 'Endspieler', 'Endgame players', [
        ('endgame', 'Alles abtauschen', 'Trade it all off', 'SiCEs eigenes Profil: sucht Damen- und Figurentausch und setzt auf Freibauern. Gutes Endspieltraining.', 'SiCE’s own profile: seeks queen and piece trades and relies on passed pawns. Good endgame practice.', 'Behalte die Damen, wenn du angreifen willst, oder schlag es im Endspiel.', 'Keep the queens if you want to attack, or beat it in the endgame.'),
        ('rubinstein', 'Feine Türme', 'Fine rooks', 'Klassisch und leicht defensiv, liebt Turmspiel und steuert auf das Endspiel zu.', 'Classical and slightly defensive, loves rook play and heads for the endgame.', 'Such die Entscheidung im Mittelspiel.', 'Seek the decision in the middlegame.'),
        ('simple', 'Schnörkellos', 'No frills', 'Ein abgespecktes Profil: ohne Wert für Beweglichkeit, Vorposten und Königsnähe.', 'A stripped-down profile: no value for mobility, outposts or closeness to the king.', 'Stell deine Figuren aktiv und pflanz einen Springer auf einen Vorposten.', 'Place your pieces actively and plant a knight on an outpost.'),
        ('swapper', 'Tauscht gern', 'Happy to swap', 'Tauscht lieber ab, opfert von allen Profilen mit am seltensten und hat nichts gegen Remis.', 'Prefers to trade, is among the least likely to sacrifice and does not mind a draw.', 'Weiche Abtauschen aus und halte Spannung.', 'Avoid trades and keep the tension.'),
    ]),
]

NUMBERS = {
    'tal': (8.3, 7, 26, 45),
    'topalov': (9.4, 4, 36, 45),
    'bosboom': (8.4, 6, 38, 49),
    'kasparov': (7.2, 7, 32, 52),
    'alekhine': (4.1, 12, 46, 51),
    'marshall': (3.6, 14, 54, 53),
    'morphy': (3.7, 10, 46, 58),
    'anderssen': (3.5, 16, 51, 53),
    'amanda': (3.5, 12, 46, 51),
    'ampere': (3.8, 14, 50, 50),
    'dynamic': (3.4, 15, 54, 56),
    'partisan': (4.0, 21, 44, 51),
    'fischer': (3.5, 12, 48, 56),
    'swindler': (4.9, 6, 35, 51),
    'antihuman': (3.6, 10, 52, 53),
    'strangler': (5.5, 9, 43, 48),
    'larsen': (3.9, 18, 49, 51),
    'spitfire': (3.2, 14, 50, 53),
    'grumpy': (2.9, 14, 44, 56),
    'pawnsacker': (3.2, 18, 54, 53),
    'petrosian': (3.7, 16, 55, 51),
    'defender': (2.8, 18, 53, 52),
    'deborah': (3.0, 20, 55, 52),
    'pedrita': (2.7, 19, 52, 56),
    'kortchnoi': (3.3, 18, 56, 52),
    'lasker': (3.0, 19, 56, 54),
    'steinitz': (3.0, 16, 48, 58),
    'karpov': (3.4, 13, 46, 54),
    'botvinnik': (3.4, 14, 48, 51),
    'nimzowitsch': (3.1, 14, 47, 56),
    'reti': (4.1, 14, 53, 49),
    'spassky': (3.5, 18, 53, 50),
    'tarrasch': (3.8, 14, 52, 51),
    'cloe': (3.3, 19, 46, 48),
    'preston': (2.8, 13, 55, 56),
    'anand': (3.9, 14, 54, 53),
    'endgame': (2.3, 18, 39, 49),
    'rubinstein': (3.3, 15, 50, 52),
    'simple': (3.1, 19, 54, 52),
    'swapper': (2.5, 17, 54, 53),
}


def title(name):
    return name.capitalize()


def text(lang):
    """The profiles as Markdown in German ('de') or English ('en'), group headings at level 3."""
    de = lang == 'de'

    def line(sac, draws, castled, moves):
        if de:
            return f'Opfer {sac:.1f}'.replace('.', ',') + f' · Remis {draws} % · rochiert {castled} % · {moves} Züge'
        return f'Sacrifices {sac:.1f} · draws {draws} % · castles {castled} % · {moves} moves'

    out = [('Alle 40 Profile von SiCE in fünf Gruppen. Du wählst einen Gegner mit der Option `Personality` '
            '(in deiner Schach-App) oder im Konsolenmodus mit `profile <name>.txt`; `swapper` steht nicht in der '
            'Liste und wird nur so geladen.' if de else
            'All 40 profiles of SiCE in five groups. Choose an opponent with the option `Personality` '
            '(in your chess app) or in console mode with `profile <name>.txt`; `swapper` is not in the list and '
            'can only be loaded this way.'),
           ('Die Profile sind Einstellungen. Die Beschreibungen sagen, was diese Einstellungen tun, und behaupten '
            'nicht, dass SiCE wie die Person gleichen Namens spielt.' if de else
            'The profiles are settings. The descriptions say what these settings do and do not claim that SiCE '
            'plays like the person of the same name.'),
           (f'Die Zahlen stammen aus 200 Partien jedes Profils gegen sich selbst bei Tiefe 6: Opfer je 100 '
            f'Halbzüge, Remisquote, wie oft rochiert wird und Partielänge. Ohne Profil: **{line(*DEFAULT)}**. '
            f'Kleine Unterschiede sind Zufall.' if de else
            f'The numbers come from 200 games of each profile against itself at depth 6: sacrifices per 100 '
            f'plies, draw rate, how often a side castles and game length. Without a profile: '
            f'**{line(*DEFAULT)}**. Small differences are chance.')]
    for symbol, group_de, group_en, rows in GROUPS:
        out.append(f'### {symbol} {group_de if de else group_en}')
        for name, nick_de, nick_en, style_de, style_en, task_de, task_en in rows:
            out += [f'#### {title(name)}: {nick_de if de else nick_en}',
                    style_de if de else style_en,
                    f'**{"Deine Aufgabe" if de else "Your challenge"}:** {task_de if de else task_en}',
                    f'*{line(*NUMBERS[name])}*']
    return '\n\n'.join(out) + '\n'

