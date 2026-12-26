"""Just enough chess to show games: legal moves, SAN both ways, FEN. Standard chess only."""

START = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
KNIGHT = ((1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2))
ROOK = ((1, 0), (-1, 0), (0, 1), (0, -1))
BISHOP = ((1, 1), (1, -1), (-1, 1), (-1, -1))
RAYS = {"b": BISHOP, "r": ROOK, "q": ROOK + BISHOP}


def name(sq):
    return "abcdefgh"[sq % 8] + str(8 - sq // 8)


def square(text):
    return (8 - int(text[1])) * 8 + ord(text[0]) - 97


def step(sq, dx, dy):
    x, y = sq % 8 + dx, sq // 8 + dy
    return y * 8 + x if 0 <= x < 8 and 0 <= y < 8 else None


class Board:
    def __init__(self, fen=START):
        parts = fen.split()
        self.b = []
        for c in parts[0]:
            if c.isdigit():
                self.b += [""] * int(c)
            elif c != "/":
                self.b.append(c)
        self.white = len(parts) < 2 or parts[1] == "w"
        self.castle = parts[2] if len(parts) > 2 else "-"
        self.ep = square(parts[3]) if len(parts) > 3 and parts[3] != "-" else None
        self.half = int(parts[4]) if len(parts) > 4 else 0  # plies without capture or pawn move
        self.full = int(parts[5]) if len(parts) > 5 else 1

    def fen(self):
        rows = []
        for y in range(8):
            row, gap = "", 0
            for c in self.b[y * 8:y * 8 + 8]:
                if c:
                    row += (str(gap) if gap else "") + c
                    gap = 0
                else:
                    gap += 1
            rows.append(row + (str(gap) if gap else ""))
        return "%s %s %s %s %d %d" % ("/".join(rows), "w" if self.white else "b", self.castle or "-",
                                      "-" if self.ep is None else name(self.ep), self.half, self.full)

    def attacked(self, sq, by_white):
        def has(t, kinds):
            p = self.b[t] if t is not None else ""
            return p and p.isupper() == by_white and p.lower() in kinds
        dy = 1 if by_white else -1
        if has(step(sq, -1, dy), "p") or has(step(sq, 1, dy), "p"):
            return True
        if any(has(step(sq, *d), "n") for d in KNIGHT) or any(has(step(sq, *d), "k") for d in ROOK + BISHOP):
            return True
        for dirs, kinds in ((ROOK, "rq"), (BISHOP, "bq")):
            for d in dirs:
                t = step(sq, *d)
                while t is not None and not self.b[t]:
                    t = step(t, *d)
                if has(t, kinds):
                    return True
        return False

    def in_check(self, white):
        return self.attacked(self.b.index("K" if white else "k"), not white)

    def pseudo(self):
        for s, p in enumerate(self.b):
            if not p or p.isupper() != self.white:
                continue
            k = p.lower()
            if k == "p":
                dy = -1 if self.white else 1
                targets = []
                one = step(s, 0, dy)
                if one is not None and not self.b[one]:
                    targets.append(one)
                    if s // 8 == (6 if self.white else 1) and not self.b[step(one, 0, dy)]:
                        targets.append(step(one, 0, dy))
                for dx in (-1, 1):
                    t = step(s, dx, dy)
                    if t is not None and (t == self.ep or self.b[t] and self.b[t].isupper() != self.white):
                        targets.append(t)
                for t in targets:
                    for promo in ("qrbn" if t // 8 in (0, 7) else [""]):
                        yield s, t, promo
            elif k in "nk":
                for d in (KNIGHT if k == "n" else ROOK + BISHOP):
                    t = step(s, *d)
                    if t is not None and (not self.b[t] or self.b[t].isupper() != self.white):
                        yield s, t, ""
                if k == "k":
                    home = 60 if self.white else 4
                    if s != home or self.attacked(home, not self.white):
                        continue
                    for flag, empty, safe, to in (("K", (1, 2), 1, 2), ("Q", (-1, -2, -3), -1, -2)):
                        if ((flag if self.white else flag.lower()) in self.castle
                                and not any(self.b[home + i] for i in empty)
                                and not self.attacked(home + safe, not self.white)):
                            yield s, home + to, ""
            else:
                for d in RAYS[k]:
                    t = step(s, *d)
                    while t is not None:
                        if not self.b[t] or self.b[t].isupper() != self.white:
                            yield s, t, ""
                        if self.b[t]:
                            break
                        t = step(t, *d)

    def after(self, move):
        s, t, promo = move
        n = Board.__new__(Board)
        n.b = self.b[:]
        p = n.b[s]
        n.b[t], n.b[s] = p, ""
        n.ep = None
        n.half = 0 if p.lower() == "p" or self.b[t] else self.half + 1
        if p.lower() == "p":
            if t == self.ep:
                n.b[t + (8 if self.white else -8)] = ""
            if abs(t - s) == 16:
                n.ep = (s + t) // 2
            if promo:
                n.b[t] = promo.upper() if self.white else promo
        if p.lower() == "k" and abs(t - s) == 2:
            rook, to = (s + 3, s + 1) if t > s else (s - 4, s - 1)
            n.b[to], n.b[rook] = n.b[rook], ""
        castle = self.castle
        for sq, flags in ((60, "KQ"), (4, "kq"), (63, "K"), (56, "Q"), (7, "k"), (0, "q")):
            if sq in (s, t):
                castle = "".join(c for c in castle if c not in flags)
        n.castle = castle or "-"
        n.white = not self.white
        n.full = self.full + (0 if self.white else 1)
        return n

    def legal(self, move):
        return not self.after(move).in_check(self.white)

    def san(self, move):
        s, t, promo = move
        p = self.b[s].lower()
        capture = bool(self.b[t]) or (p == "p" and t == self.ep)
        if p == "k" and abs(t - s) == 2:
            text = "O-O" if t > s else "O-O-O"
        elif p == "p":
            text = (name(s)[0] + "x" if capture else "") + name(t) + ("=" + promo.upper() if promo else "")
        else:
            others = [m[0] for m in self.pseudo()
                      if m[1] == t and m[0] != s and self.b[m[0]] == self.b[s] and self.legal(m)]
            hint = ""
            if others:
                if all(o % 8 != s % 8 for o in others):
                    hint = name(s)[0]
                elif all(o // 8 != s // 8 for o in others):
                    hint = name(s)[1]
                else:
                    hint = name(s)
            text = p.upper() + hint + ("x" if capture else "") + name(t)
        n = self.after(move)
        if n.in_check(n.white):
            text += "#" if not any(n.legal(m) for m in n.pseudo()) else "+"
        return text

    def from_uci(self, text):
        s, t, promo = square(text[:2]), square(text[2:4]), text[4:]
        # Lichess may write castling as "king takes own rook".
        if self.b[s].lower() == "k" and self.b[t] and self.b[t].isupper() == self.white:
            t = s + (2 if t > s else -2)
        return s, t, promo

    def from_san(self, text):
        text = text.rstrip("+#!?").replace("0", "O")
        if text in ("O-O", "O-O-O"):
            s = 60 if self.white else 4
            return s, s + (2 if text == "O-O" else -2), ""
        promo = ""
        if "=" in text:
            text, promo = text.split("=")
        piece = text[0].lower() if text[0] in "NBRQK" else "p"
        body = (text[1:] if piece != "p" else text).replace("x", "")
        target, hint = square(body[-2:]), body[:-2]
        found = [m for m in self.pseudo()
                 if m[1] == target and m[2] == promo.lower() and self.b[m[0]].lower() == piece
                 and all(c in name(m[0]) for c in hint) and self.legal(m)]
        if len(found) != 1:
            raise ValueError("cannot read move " + text)
        return found[0]
