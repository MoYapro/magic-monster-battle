"""Helpers for the crag arbalester (linocut v2): a sallet helm with bevor, lamed pauldrons and a crossbow.

Pure shape builders; the arbalester script draws them with `form` / `body` from the other helpers.
"""
import math

from helpers_a import ink_line
from helpers_d import gouge
from style import INK, PAPER, bezier, path, sliver, taper


def sallet(cx, cy, s=1.0):
    """Side view of a sallet facing left: a keeled skull, a pointed visor and a long flared tail."""
    pts = [(-36, 10), (-52, -4), (-40, -20), (-28, -36), (-4, -48), (24, -46), (46, -34), (58, -14), (80, 6),
           (96, 20), (66, 18), (46, 12), (30, 16), (-8, 14)]
    return [(cx + x * s, cy + y * s) for x, y in pts]


def bevor(cx, cy, s=1.0):
    """The chin and throat plate under the sallet: an angular wedge jutting forward."""
    pts = [(-36, 8), (24, 10), (34, 26), (22, 44), (-8, 46), (-30, 34), (-40, 20)]
    return [(cx + x * s, cy + y * s) for x, y in pts]


def sallet_marks(cx, cy, s=1.0):
    """Keel ridge, visor slit with breaths, brow plate seam and the tail's turned edge."""
    def at(x, y):
        return cx + x * s, cy + y * s
    slit = path([at(-46, -8), at(10, -10), at(12, -2), at(-42, 0)])
    marks = [(slit, INK),
             ink_line(at(-26, -32), at(4, -48), at(40, -34), 3.5, 1.5),
             ink_line(at(-50, -4), at(-30, 4), at(-6, 12), 3, 1.5),
             ink_line(at(-40, -20), at(-4, -24), at(22, -16), 3, 1),
             ink_line(at(-32, 10), at(20, 12), at(58, 14), 3, 1.5),
             (gouge(at(-14, -32), at(8, -38), at(30, -32), 3), PAPER)]
    marks += [(sliver(*at(-28 + i * 7, 4), math.pi / 2 + 0.2, 6 * s, 3), INK) for i in range(4)]
    return marks


def lame(x, y, w, h, tilt=0.0):
    """One curved plate band of a pauldron or fauld, its lower edge sagging."""
    dx, dy = math.cos(tilt), math.sin(tilt)
    top = [(x + dx * w * t, y + dy * w * t - math.sin(math.pi * t) * h * 0.3) for t in (i / 6 for i in range(7))]
    bot = [(px - dy * h, py + dx * h + math.sin(math.pi * i / 6) * h * 0.25) for i, (px, py) in enumerate(top)]
    return top + bot[::-1]


def prod(tip, length, back, w=8):
    """A crossbow prod seen in three-quarter view: two limbs bowing back from the tip."""
    tx, ty = tip
    up = taper(bezier((tx, ty), (tx + back * 0.2, ty - length * 0.7), (tx + back, ty - length), 8), w, 3)
    down = taper(bezier((tx, ty), (tx + back * 0.2, ty + length * 0.7), (tx + back, ty + length), 8), w, 3)
    return up, down


def stock(butt, tip, w):
    """A crossbow tiller with a dropping butt: thick at the butt, thinner towards the prod."""
    (bx, by), (tx, ty) = butt, tip
    return [(bx + 6, by - w * 0.4), (bx - 30, by - w * 0.45), (tx, ty - w * 0.22), (tx - 4, ty + w * 0.18),
            (bx - 50, by + w * 0.28), (bx - 30, by + w * 1.1), (bx + 4, by + w * 1.2), (bx + 12, by + w * 0.6)]
