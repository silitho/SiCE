"""An approximate name for a test's start position: the named position (src/openings_data.h) it is
closest to. The start positions of the SPRT openings almost never occur in an opening list themselves."""

import os
import re

import chessmini
from i18n import Msg

DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir, os.pardir, "src", "openings_data.h")
LINE = re.compile(r'\s*\{"\w+", "(.*?)", "(.*?)"\},')
PIECES = "PNBRQKpnbrqk"
NEAR = 6  # bits: at most three pieces stand elsewhere

_known, _cache = [], {}
_ones = getattr(int, "bit_count", lambda x: bin(x).count("1"))  # Python 3.10, else slower


def bits(board):
    """A board as one number, 64 bits for each kind of piece."""
    out, square = 0, 0
    for c in board:
        if c.isdigit():
            square += int(c)
        elif c != "/":
            out |= 1 << (64 * PIECES.index(c) + square)
            square += 1
    return out


def known():
    if not _known:
        seen = set()
        try:
            with open(DATA, encoding="utf-8") as f:
                for line in f:
                    m = LINE.match(line)
                    if not m:
                        continue
                    board = chessmini.Board()
                    for san in re.sub(r"\d+\.", "", m.group(2)).split():
                        board = board.after(board.from_san(san))
                        placement = board.fen().split()[0]
                        if placement not in seen:  # the first and shortest name of a position
                            seen.add(placement)
                            _known.append((bits(placement), m.group(1).split(":")[0]))
        except OSError:
            pass
    return _known


def shape(placement):
    """What the middle pawns say, when no named position is near."""
    b = chessmini.Board(placement + " w - - 0 1").b
    if sum(1 for p in b if p and p.lower() != "p") <= 6:
        return Msg("Endspiel")
    at = lambda name: b[chessmini.square(name)]
    if at("e4") == "P":
        return Msg("Offene Stellung (e4 e5)") if at("e5") == "p" else Msg("Sizilianischer Aufbau") \
            if at("c5") == "p" else Msg("e4-Aufbau")
    if at("d4") == "P":
        return Msg("Damenbauern-Aufbau (d4 d5)") if at("d5") == "p" else Msg("d4-Aufbau")
    return Msg("Englischer Aufbau") if at("c4") == "P" else Msg("Flankenaufbau")


def label(fen):
    placement = fen.split()[0]
    if placement not in _cache:
        here = bits(placement)
        distance, name = min(((_ones(here ^ k), name) for k, name in known()), default=(99, ""))
        _cache[placement] = name if distance == 0 else Msg("ähnlich %s", name) if distance <= NEAR else shape(placement)
    return _cache[placement]
