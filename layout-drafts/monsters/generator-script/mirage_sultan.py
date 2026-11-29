"""Mirage Sultan (linocut v2, 2x2): a giant desert scorpion king with a spiked crown of carapace, a
blazing sun-disc crest raised on its back and heat shimmer rising around it. Faces left.

`build(mirage=True)` draws the same pose as the Mirage Double: a faded, washed-out heat mirage
that dissolves towards the ground (see mirage_double.py).
"""
import math

from helpers_b import wave
from helpers_d import body, gouge
from helpers_g import plate, ridge
from helpers_h import RimPrint
from scorpion import leg, pincer
from style import EMBER, INK, OUT, PAPER, bar_cut, bezier, ground, knob, path, rng, sliver, taper
import subprocess

SAND = "#dc8f45"
SUN = "#f2b33c"
K, DX, DY = 1.75, 70, 120   # the 512 scorpion layout, scaled up onto the 1024 canvas


def M(x, y):
    return x * K + DX, y * K + DY


def Ms(pts):
    return [M(*q) for q in pts]


FAR_LEGS = [
    ("far_1", M(238, 322), M(186, 250), M(170, 432)),
    ("far_2", M(270, 316), M(250, 232), M(254, 434)),
    ("far_3", M(304, 314), M(336, 230), M(342, 434)),
    ("far_4", M(338, 316), M(404, 244), M(432, 432)),
]
NEAR_LEGS = [
    ("near_4", M(344, 370), M(432, 312), M(474, 462)),
    ("near_3", M(308, 380), M(356, 310), M(384, 466)),
    ("near_2", M(272, 382), M(232, 308), M(206, 466)),
    ("near_1", M(238, 380), M(170, 318), M(132, 462)),
]
TAIL = Ms([(372, 330), (420, 296), (452, 236), (458, 166), (436, 100), (392, 64), (338, 62), (300, 84)])


def mesosoma(p):
    """The broad armoured back: seven ridged plates, each with a raised spine along its crest."""
    with p.group("body", M(300, 344)):
        xs = [218, 246, 274, 302, 330, 356, 378]
        plates = []
        for i, x in enumerate(xs):
            h = 104 - abs(i - 2.5) * 6
            plates.append(Ms([(x - 4, 344 - h / 2 - 4), (x + 30, 344 - h / 2 + 2), (x + 34, 344 + h / 2 - 2),
                              (x - 2, 344 + h / 2 + 4)]))
        hull = Ms([(212, 300), (260, 284), (330, 286), (394, 306), (410, 344), (394, 384), (320, 398),
                   (250, 398), (212, 384)])
        spines = [Ms([(x + 6, 300 + abs(i - 3) * 2), (x + 16, 284 + abs(i - 3) * 3), (x + 26, 302 + abs(i - 3) * 2)])
                  for i, x in enumerate(xs[1:])]
        seams = [(gouge(M(x + 30, 316), M(x + 36, 344), M(x + 32, 376), 9), INK) for x in xs[:-1]]
        hi = [(sliver(*M(x + 4, 316 + abs(i - 3) * 2), 0.08, 34, 8), PAPER) for i, x in enumerate(xs)]
        dots = [(path(knob(*M(x + 16, 334), 5, 5)), INK) for x in xs[1:-1]]
        rows = [(gouge(M(x + 6, 360), M(x + 16, 366), M(x + 28, 362), 5), PAPER) for x in xs[:4]]
        body(p, [hull] + plates + spines, Ms([(214, 352), (300, 358), (402, 338)]), color=SAND, count=9,
             lmin=12, lmax=26, w=8, extra=seams + hi + dots + rows)


def head(p):
    """The carapace head with a jagged crown of horns, four ember eyes and mandibles."""
    with p.group("head", M(222, 344)):
        shell = Ms([(124, 344), (146, 304), (196, 292), (238, 302), (248, 346), (236, 386), (186, 394), (138, 380)])
        crown = [Ms([(150 + i * 18, 302 - i * 1.5), (158 + i * 18, 270 - (i % 2) * 10 - i * 2),
                     (168 + i * 18, 300 - i * 1.5)]) for i in range(4)]
        marks = [(gouge(M(158, 322), M(190, 312), M(228, 318), 8), PAPER),
                 (gouge(M(166, 354), M(198, 362), M(230, 352), 8), INK),
                 (gouge(M(140, 370), M(170, 382), M(206, 384), 6), INK)]
        marks += [(sliver(*M(158 + i * 18, 296), -1.57, 22, 6), PAPER) for i in range(4)]
        body(p, [shell] + crown, Ms([(148, 360), (200, 366), (242, 338)]), color=SAND, count=5, lmin=10,
             lmax=18, w=6, extra=marks)
        for x, y, r in ((154, 326, 11), (176, 318, 10), (196, 316, 6), (142, 336, 6)):
            p.eye(*M(x, y), r)
        mandibles = [taper(bezier(M(132, 360), M(112, 368), M(108, 386), 8), 22, 2),
                     taper(bezier(M(142, 372), M(124, 386), M(128, 402), 8), 18, 2)]
        p.part(mandibles, color=SAND, sw=5)


def tail(p):
    """Seven ridged segments arching high over the back, then the bulb and the hooked stinger."""
    segs = list(zip(TAIL, TAIL[1:]))
    widths = [72, 68, 63, 58, 54, 50, 46]
    for i, ((a, b), w) in enumerate(zip(segs, widths)):
        with p.group(f"tail_{i + 1}", a):
            poly = plate(a, b, w, w * 0.9, 0.3)
            shade, marks = bar_cut(*a, *b, w * 1.15, frac=0.12, count=3)
            marks += [ridge(a, b, w, -1), (path(knob(*b, 6, 5)), INK)]
            p.part([poly, knob(*b, w * 0.42, 7)], shade, marks, color=SAND, sw=6)
    with p.group("stinger", TAIL[-1]):
        bx, by = TAIL[-1]
        bulb = [(bx + 14, by - 36), (bx - 42, by - 34), (bx - 70, by + 6), (bx - 54, by + 46), (bx + 8, by + 42)]
        sting = taper(bezier((bx - 58, by + 14), (bx - 116, by + 32), (bx - 108, by + 100), 8), 26, 2)
        shade, marks = bar_cut(bx, by - 18, bx - 70, by + 36, 70, frac=0.15, count=3)
        marks.append((gouge((bx - 14, by - 18), (bx - 42, by - 22), (bx - 60, by), 7), PAPER))
        marks += [(path(knob(bx - 30 + i * 18, by + 18 - i * 6, 4, 5)), INK) for i in range(3)]
        p.part([bulb, sting], shade, marks, color=SAND, sw=6)


def sun_crest(p):
    """A sun disc raised on the carapace behind the head, ringed by carved flame rays."""
    cx, cy, r = M(256, 222)[0], M(256, 222)[1], 104
    with p.group("crest", M(250, 300)):
        stalk = [M(236, 300), M(242, 262), M(258, 262), M(266, 300)]
        rays = []
        for i in range(16):
            a = i * 2 * math.pi / 16 + 0.1
            L = r + (44 if i % 2 == 0 else 26)
            w = 0.16 if i % 2 == 0 else 0.12
            rays.append([(cx + math.cos(a - w) * (r - 6), cy + math.sin(a - w) * (r - 6)),
                         (cx + math.cos(a) * L, cy + math.sin(a) * L),
                         (cx + math.cos(a + w) * (r - 6), cy + math.sin(a + w) * (r - 6))])
        p.part(rays + [stalk], color=SUN, sw=5)
        disc = knob(cx, cy, r, 28, 0)
        rings = [(path(taper([(cx + rr * math.cos(t), cy + rr * math.sin(t))
                              for t in (math.pi * (0.75 + 0.55 * j / 12) for j in range(13))], 9, 1)), PAPER)
                 for rr in (r * 0.78, r * 0.56)]
        glyph = [(path(knob(cx + 6, cy + 6, r * 0.24, 10, 0)), INK), (path(knob(cx + 2, cy + 2, r * 0.13, 8, 0)), EMBER)]
        body(p, disc, [(cx + r * 0.95, cy - r * 0.55), (cx + r * 0.62, cy + r * 0.42), (cx + r * 0.05, cy + r * 1.05)],
             color=SUN, count=6, lmin=12, lmax=24, w=7, extra=rings + glyph)


def heat(p):
    """Heat shimmer: wavy carved strands rising from the sand and off the sun disc."""
    with p.group("shimmer", (512, 900)):
        lines = []
        for x, y, h in ((70, 700, 130), (120, 590, 100), (950, 800, 150), (985, 620, 110), (690, 330, 90),
                        (330, 330, 110), (380, 200, 90)):
            pts = wave((x, y), (x + rng.uniform(-10, 10), y - h), 9, waves=1.6, phase=rng.uniform(0, 3))
            lines.append(taper(pts, 9, 2))
        p.part(lines, color=EMBER, sw=3)


def build(mirage=False):
    p = (MiragePrint if mirage else RimPrint)(SAND, w=1024, h=1024, seed=97)
    with p.group("ground", (512, 930)):
        ground(p, 40, 990, 916)
    heat(p)
    pincer(p, "far", M(204, 318), M(170, 268), M(146, 232), INK, 1.45)
    for name, *pts in FAR_LEGS:
        leg(p, name, *pts, 28, INK)
    tail(p)
    mesosoma(p)
    sun_crest(p)
    for name, *pts in NEAR_LEGS:
        leg(p, name, *pts, 34, SAND)
    head(p)
    pincer(p, "near", M(176, 380), M(130, 410), M(110, 392), SAND, 1.75)
    return p


# ---------------------------------------------------------------- mirage variant

FADE = {INK: "#9c8a72", SAND: "#ecc89a", SUN: "#f4d79a", EMBER: "#f3c27a"}


def mirage_svg(svg, w, h):
    """The print faded and dissolving: washed-out colours, see-through, wavy gaps near the ground."""
    for old, new in FADE.items():
        svg = svg.replace(old, new)
    bands = "".join(f'<path d="{path(taper(wave((0, y), (w, y + rng.uniform(-8, 8)), 6, waves=5, phase=y), t, t))}" '
                    f'fill="black" fill-opacity="0.85"/>'
                    for y, t in ((640, 5), (712, 7), (770, 8), (822, 10), (866, 12), (900, 13)))
    mask = (f'<linearGradient id="fadeg" x1="0" y1="0" x2="0" y2="1">'
            f'<stop offset="0.15" stop-color="white" stop-opacity="0.85"/>'
            f'<stop offset="1" stop-color="white" stop-opacity="0.35"/></linearGradient>'
            f'<mask id="mirage" maskUnits="userSpaceOnUse" x="0" y="0" width="{w}" height="{h}">'
            f'<rect width="{w}" height="{h}" fill="url(#fadeg)"/>{bands}</mask>')
    svg = svg.replace("<defs>", "<defs>" + mask, 1)
    head, _, rest = svg.partition("</defs>")
    return f'{head}</defs><g mask="url(#mirage)">{rest.removesuffix("</svg>")}</g></svg>'


class MiragePrint(RimPrint):
    def save(self, name):
        super().save(name)
        src = OUT / f"{name}.svg"
        src.write_text(mirage_svg(src.read_text(), self.w, self.h))
        subprocess.run(["rsvg-convert", str(src), "-o", str(OUT / f"{name}.png")], check=True)


if __name__ == "__main__":
    build().save("mirage_sultan")
