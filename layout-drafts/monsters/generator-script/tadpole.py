"""Tadpole (linocut, 1x1): a fat, spotted swamp tadpole wallowing in a black puddle among lily pads,
its finned tail curling up behind it. Faces left."""
import math

from helpers_d import body, chain, edge_gouges, curve_shade, offset, swell
from helpers_h import RimPrint
from helpers_j import gouge, lily_pad, puddle, ripple_marks, spots
from style import INK, PAPER, knob, path, rng, sliver, taper

FROG = "#86a65a"

J = dict(head=(214, 372), tail=(262, 352), tail_tip=(372, 286))

TAIL = [(250, 356), (292, 332), (330, 302), (370, 286), (406, 290), (436, 278), (456, 246)]


def pads(p):
    for cx, cy, rx, ry, notch in ((110, 424, 50, 15, -0.6), (380, 432, 56, 17, 3.6), (290, 456, 36, 10, 1.2)):
        poly = lily_pad(cx, cy, rx, ry, notch)
        veins = [(sliver(cx, cy, a, rx * 0.8, 3), INK) for a in (0.5, 1.6, 2.6, 3.9, 5.0)]
        marks = [(path(taper([(cx - rx * 0.7, cy - ry * 0.2), (cx - rx * 0.2, cy - ry * 0.65)], 4, 1)), PAPER)]
        body(p, poly, [(cx - rx, cy + ry * 0.3), (cx, cy + ry * 0.55), (cx + rx, cy + ry * 0.1)], color=FROG,
             count=2, lmin=3, lmax=6, w=3, extra=veins + marks)


def reeds(p):
    for x, h, lean in ((70, 70, -0.15), (84, 92, 0.05), (98, 58, 0.25), (424, 60, 0.2), (438, 44, -0.1)):
        tip = (x + lean * h, 404 - h)
        p.part([taper([(x, 408), ((x + tip[0]) / 2 - lean * 6, 404 - h / 2), tip], 8, 1.2)], color=INK, sw=3)


def ground(p):
    with p.group("ground", (256, 420)):
        puddle(p, 252, 420, 210, 50, ripples=7)
        reeds(p)
        pads(p)


def fin_part(p, line, fin_w, core_w, sw=5):
    """A tail piece: a pale fin membrane with ink rays, the green muscle core on top of it."""
    fin = swell(line, fin_w)
    rays = []
    for i in range(1, len(line) - 1, 2):
        (x, y), (x2, y2) = line[i], line[i + 1]
        a = math.atan2(y2 - y, x2 - x)
        w = (fin_w[0] + (fin_w[-1] - fin_w[0]) * i / len(line)) * 0.45
        for side in (-1, 1):
            rays.append((sliver(x, y, a + side * 1.9, w, 4), INK))
    edge = offset(line, (0.3, 1), max(fin_w) * 0.3)
    p.part([fin], curve_shade(edge, (0.3, 1)), rays + edge_gouges(edge, (0.3, 1), 3, 5, 10, 3), color=PAPER,
           sw=sw)
    core = swell(line, core_w)
    sp = [(path(knob(x + rng.uniform(-4, 4), y + rng.uniform(-4, 4), rng.uniform(3, 5), 6)), INK)
          for x, y in line[2:-2:3]]
    cedge = offset(line, (0.3, 1), max(core_w) * 0.12)
    p.part([core], curve_shade(cedge, (0.3, 1)), sp + [(path(taper(offset(line, (0, -1), max(core_w) * 0.2)[1:-2],
                                                                     3, 1)), PAPER)],
           color=FROG, sw=sw - 1)


def tail(p):
    line = chain(TAIL, 8)
    k = len(line) // 2
    with p.group("tail", J["tail"]):
        fin_part(p, line[:k + 2], [60, 70, 76, 74], [56, 40, 30, 24])
        with p.group("tail_tip", J["tail_tip"]):
            fin_part(p, line[k:], [74, 66, 52, 30, 4], [24, 18, 12, 6, 2], sw=4.5)


def head(p):
    with p.group("head", J["head"]):
        tail(p)
        hull = [(108, 360), (118, 326), (148, 300), (196, 290), (244, 300), (276, 324), (288, 356), (276, 388),
                (240, 404), (186, 410), (138, 402), (110, 384)]
        mouth = [(path(taper([(110, 372), (126, 376), (146, 374)], 4, 1.5)), INK)]
        brow = [(gouge((150, 312), (172, 302), (198, 302), 5), PAPER)]
        sp = spots(208, 334, 64, 26, 9, 4, 7, color=PAPER, keep=lambda x, y: x > 178)
        sp += spots(230, 372, 46, 22, 6, 3, 6, color=INK, keep=lambda x, y: x > 200)
        belly = [(gouge((132, 392), (180, 404), (232, 398), 5), PAPER)]
        body(p, hull, [(258, 306), (270, 362), (212, 396), (124, 398)], color=FROG, count=6, lmin=8, lmax=16,
             w=5, extra=mouth + brow + sp + belly + ripple_marks(200, 404, 96, 14, 2))
        p.fill(path(knob(160, 330, 15, 9, 0.2)), INK)
        p.eye(158, 330, 9)
        p.fill(path(knob(154, 326, 3, 5)), PAPER)
        p.fill(path(knob(124, 346, 3, 5)), INK)


def build():
    p = RimPrint(FROG, seed=131, zoom=1.16, shift=(-36, -72))
    ground(p)
    head(p)
    return p


if __name__ == "__main__":
    build().save("tadpole")
