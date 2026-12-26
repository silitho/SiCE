"""The running games of a fastchess match, from its log written with engine communication (ME-453)."""

import re
import time

import chessmini
import sources

LIMIT = 24 * 2**20  # bytes: about the last two dozen games; anything older cannot be running
TRACE = re.compile(r"^\[TRACE ?\] \[([\d:.]+)\] <\s*(\w*)> fastchess --- Game (\d+) between (.+) and (.+) (starting|finished)$")
ENGINE = re.compile(r"^\[Engine\] \[([\d:.]+)\] <\s*(\w+)>\s+(.+?) (<---|--->) (.*)$")
POSITION = re.compile(r"^position (?:startpos|fen (.+?))(?: moves (.*))?$")
GO = re.compile(r"\b([wb]time) (-?\d+)")


def seconds_since(clock):
    """Seconds since a time of day written by fastchess on this computer."""
    h, m, s = clock.split(":")
    now = time.time()
    local = time.localtime(now)
    today = local.tm_hour * 3600 + local.tm_min * 60 + local.tm_sec + now % 1
    return (today - (int(h) * 3600 + int(m) * 60 + float(s))) % 86400


def parse_info(text):
    """The numbers of one "info" line, or None for lines without a score of the first variation."""
    words, out = text.split(), {}
    if "string" in words or "score" not in words:
        return None
    for i, word in enumerate(words[:-1]):
        if word in ("depth", "nodes", "nps", "multipv"):
            out[word] = int(words[i + 1])
        elif word == "score" and i + 2 < len(words):
            out["mate" if words[i + 1] == "mate" else "score"] = int(words[i + 2])
        elif word == "pv":
            out["pv"] = words[i + 1:i + 13]
            break
    return out if out.pop("multipv", 1) == 1 else None


class Game:
    def __init__(self, number, white, black):
        self.number, self.white, self.black = number, white, black
        self.fen, self.moves, self.clock, self.go = None, [], {}, None
        self.info, self.last, self.curve = {}, {}, {}
        self.cache = None  # (fen, moves applied, board before the last move, board)

    def board(self):
        """(board, last move in SAN, last move as squares)."""
        c = self.cache
        if not c or c[0] != self.fen or c[1] != self.moves[:len(c[1])]:
            start = chessmini.Board(self.fen or chessmini.START)
            c = (self.fen, [], None, start)
        _, applied, before, board = c
        for uci in self.moves[len(applied):]:
            before, board = board, board.after(board.from_uci(uci))
        self.cache = (self.fen, list(self.moves), before, board)
        if not self.moves:
            return board, None, None
        move = before.from_uci(self.moves[-1])
        return board, before.san(move), chessmini.name(move[0]) + chessmini.name(move[1])

    def white_to_move(self):
        first = not self.fen or self.fen.split()[1] == "w"
        return first == (len(self.moves) % 2 == 0)


class LiveLog:
    def __init__(self, path):
        self.tail = sources.Tail(path, LIMIT)
        self.games, self.threads = {}, {}

    def update(self):
        try:  # nobody watched for a long time: skip ahead instead of reading gigabytes
            if sources.os.path.getsize(self.tail.path) - self.tail.offset > LIMIT:
                self.tail.inode = None
        except OSError:
            return
        lines, restarted = self.tail.read()
        if restarted:
            self.games, self.threads = {}, {}
        for line in lines:
            self.line(line.rstrip("\r"))

    def line(self, line):
        if line.startswith("[TRACE"):
            m = TRACE.match(line)
            if m:
                number = int(m.group(3))
                if m.group(6) == "starting":
                    self.games[number] = self.threads[m.group(2)] = Game(number, m.group(4), m.group(5))
                else:
                    self.games.pop(number, None)
            return
        if not line.startswith("[Engine"):
            return
        m = ENGINE.match(line)
        game = m and self.threads.get(m.group(2))
        if not game:
            return
        clock, name, direction, text = m.group(1), m.group(3), m.group(4), m.group(5)
        if direction == "<---":
            if text.startswith("position"):
                p = POSITION.match(text)
                if p:
                    game.fen, game.moves = p.group(1), (p.group(2) or "").split()
            elif text.startswith("go "):
                game.clock = {k[0]: int(v) / 1000 for k, v in GO.findall(text)}
                game.go = (clock, name, len(game.moves))
                game.info.pop(name, None)
            return
        if text.startswith("info "):
            if "score " in text:
                game.info[name] = text  # parsed only when somebody looks
        elif text.startswith("bestmove"):
            info = parse_info(game.info.get(name, ""))
            if info:
                sign = 1 if game.white_to_move() else -1
                ply = len(game.moves) + 1
                game.curve[ply] = ({"ply": ply, "mate": sign * info["mate"]} if "mate" in info
                                   else {"ply": ply, "score": sign * info.get("score", 0) / 100})
                game.last[name] = info
            game.go = None

    def state(self, number):
        g = self.games.get(number)
        if not g or not g.clock:
            return None
        try:
            board, san, squares = g.board()
        except (ValueError, IndexError):
            return None
        turn = "w" if g.white_to_move() else "b"
        search = {}
        for colour, name in (("w", g.white), ("b", g.black)):
            thinking = g.go and g.go[1] == name
            info = parse_info(g.info.get(name, "")) if thinking else None
            fresh = info is not None
            info = info or g.last.get(name)
            if not info:
                continue
            out = {k: info.get(k) for k in ("depth", "nodes", "nps", "score", "mate")}
            if out["score"] is not None:
                out["score"] /= 100
            if fresh:  # the variation belongs to the position on the board
                line, position = [], board
                try:
                    for uci in info.get("pv", []):
                        move = position.from_uci(uci)
                        if not position.b[move[0]]:
                            break
                        line.append(("%d. " % position.full if position.white else
                                     "%d... " % position.full if not line else "") + position.san(move))
                        position = position.after(move)
                except (ValueError, IndexError):
                    pass
                out["pv"] = " ".join(line)
            search[colour] = out
        return {"fen": board.fen(), "san": san, "lm": squares, "plies": len(g.moves),
                "clock": {"w": g.clock.get("w"), "b": g.clock.get("b"), "turn": turn,
                          "age": round(seconds_since(g.go[0]), 1) if g.go else None},
                "search": search, "curve": [g.curve[p] for p in sorted(g.curve)]}
