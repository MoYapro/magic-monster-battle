"""Plague toad (linocut, 2x2): a huge, squat, warty swamp toad crouched in its own slime, acid-green
drool dripping from its wide mouth and a bloated purple throat sac swelling under its chin. The sac is
its own part (`throat_sac`, pivot at the chin) so the rig can puff it. Faces left."""
import math

from helpers_d import arcs, body, gouge
from helpers_h import RimPrint, mid
from helpers_j import oval, slime, spots, warts
from style import EMBER, INK, PAPER, ground, knob, path, rng, sliver, taper

TOAD = "#7f9a55"
SLIME = "#b4cc3e"
SAC = "#9a6fa8"

J = dict(
    head=(430, 600), chin=(320, 676), body=(600, 700),
    sh_far=(236, 690), el_far=(196, 800), wr_far=(150, 900),
    sh_near=(490, 700), el_near=(536, 812), wr_near=(456, 904),
    hip_far=(830, 700), hip_near=(720, 690), knee_near=(840, 860), ankle_near=(700, 920),
)


def drips(p, spots, color=SLIME):
    """Slime drips hanging from (x, y, length, width, sway) spots, each a carved part."""
    for x, y, ln, w, sw in spots:
        polys = slime(x, y, ln, w, sw)
        p.part(polys, marks=[(sliver(x - w * 0.15, y + 4, math.pi / 2, ln * 0.6, w * 0.25), PAPER)], color=color,
               sw=3.5)


def slime_pools(p):
    for cx, cy, rx, ry in ((120, 958, 70, 14), (380, 968, 90, 15), (640, 962, 60, 12), (880, 966, 54, 11)):
        poly = oval(cx, cy, rx, ry, 18)
        p.part([poly], marks=[(path(taper([(cx - rx * 0.6, cy - 3), (cx - rx * 0.1, cy - ry * 0.6)], 5, 1)),
                               PAPER)], color=SLIME, sw=4)


def hand(p, at, color, s=1.0):
    """A splayed toad hand: a small palm and four long fingers ending in round pads, spread on the ground."""
    x, y = at
    polys = [knob(x, y, 22 * s, 7)]
    marks = []
    for i, ang in enumerate((-2.75, -2.35, -1.95 + 3.14 * 0.0, -0.9)):
        a = ang + (math.pi if i == 2 else 0) * 0
        tip = (x + math.cos(a) * 70 * s, y + 26 * s + abs(math.sin(a)) * 4)
        polys.append(taper([(x, y), ((x + tip[0]) / 2, y + 8 * s), tip], 20 * s, 12 * s))
        polys.append(knob(*tip, 9 * s, 7))
        marks.append((path(knob(tip[0] - 2, tip[1] - 2, 3 * s, 5)), PAPER if color == INK else INK))
    body(p, polys, [(x + 30 * s, y - 14 * s), (x, y + 20 * s), (x - 70 * s, y + 34 * s)], color=color, count=3,
         lmin=6, lmax=12, w=4, extra=marks)


def front_leg(p, side, color, s=1.0):
    sh, el, wr = J[f"sh_{side}"], J[f"el_{side}"], J[f"wr_{side}"]
    with p.group(f"upper_arm_{side}", sh):
        poly = taper([sh, mid(sh, el, 14), el], 96 * s, 70 * s)
        marks = warts(*mid(sh, el), 30, 40, 4, 4, 8) if color != INK else []
        body(p, [poly, knob(*el, 36 * s, 8)], [(sh[0] + 40, sh[1]), (el[0] + 30, el[1]), (el[0], el[1] + 40)],
             color=color, count=3, lmin=8, lmax=16, w=5, extra=marks)
    with p.group(f"forearm_{side}", el):
        poly = taper([el, mid(el, wr, 10), wr], 66 * s, 44 * s)
        marks = warts(*mid(el, wr), 20, 30, 3, 4, 7) if color != INK else []
        body(p, poly, [(el[0] + 34, el[1]), (wr[0] + 22, wr[1])], color=color, count=3, lmin=6, lmax=14, w=5,
             extra=marks)
    with p.group(f"hand_{side}", wr):
        hand(p, wr, color, s * 1.35)


def far_hind(p):
    with p.group("haunch_far", J["hip_far"]):
        poly = oval(860, 800, 120, 130, 18, 0.3)
        foot = [(760, 930), (880, 900), (960, 920), (990, 950), (900, 958), (770, 956)]
        p.part([poly, foot], marks=[(gouge((800, 720), (860, 700), (920, 740), 6), PAPER),
                                    (gouge((900, 940), (940, 930), (970, 944), 4), PAPER)], color=INK, sw=6)


def torso(p):
    with p.group("body", J["body"]):
        hull = [(330, 470), (430, 400), (560, 360), (700, 370), (820, 430), (900, 540), (930, 660), (900, 790),
                (820, 880), (680, 930), (520, 930), (380, 880), (300, 780), (280, 640)]
        ridge = [(gouge((470, 420), (600, 380), (760, 410), 8), PAPER), (gouge((520, 450), (640, 420), (780, 450), 5),
                                                                        PAPER)]
        belly = arcs(470, 800, 130, 110, math.pi * 0.45, math.pi * 1.0, n=3, step=22, w=6)
        bumps = warts(640, 560, 250, 170, 44, 6, 18)
        bumps += warts(760, 760, 120, 110, 14, 6, 12)
        blotch = spots(620, 520, 220, 120, 10, 10, 20, color=INK)
        body(p, hull, [(760, 380), (830, 560), (800, 780), (660, 900), (420, 916)], color=TOAD, count=16,
             lmin=12, lmax=30, w=7, extra=ridge + belly + blotch + bumps)
        drips(p, [(600, 560, 110, 20, 0.05), (720, 600, 80, 16, -0.04), (850, 640, 130, 20, 0.08)])


def near_hind(p):
    hip, kn, an = J["hip_near"], J["knee_near"], J["ankle_near"]
    with p.group("thigh_near", hip):
        haunch = [(640, 640), (740, 600), (840, 640), (890, 740), (880, 850), (820, 900), (720, 900), (650, 830),
                  (620, 740)]
        fold = [(gouge((660, 860), (760, 890), (860, 850), 7), INK), (gouge((680, 680), (760, 640), (840, 680), 6),
                                                                      PAPER)]
        body(p, haunch, [(820, 630), (880, 760), (820, 900), (700, 900)], color=TOAD, count=6, lmin=10, lmax=22,
             w=6, extra=fold + warts(750, 740, 90, 90, 12, 6, 13))
    with p.group("foot_near", an):
        foot = [(560, 930), (640, 900), (760, 890), (840, 906), (860, 940), (760, 958), (600, 962), (530, 958)]
        toes = [taper([(600, 940), (520, 950), (470, 952)], 22, 12), taper([(620, 936), (560, 930), (510, 928)], 18,
                                                                           10)]
        pads = [knob(470, 952, 10, 7), knob(510, 928, 9, 7)]
        body(p, [foot] + toes + pads, [(840, 908), (740, 950), (560, 962)], color=TOAD, count=4, lmin=6, lmax=12,
             w=5, extra=[(path(knob(468, 950, 3, 5)), INK), (path(knob(508, 926, 3, 5)), INK)])


def eye(p, cx, cy, r, name):
    """A raised eye dome with a big ember eye and a horizontal pupil slit."""
    with p.group(name, (cx, cy + r * 0.6)):
        dome = oval(cx, cy, r * 1.35, r * 1.1, 16)
        lid = [(path(taper([(cx - r * 1.3, cy - r * 0.2), (cx, cy - r * 0.95), (cx + r * 1.3, cy - r * 0.1)], 8, 3)),
                INK)]
        body(p, dome, [(cx + r * 1.2, cy - r * 0.6), (cx + r * 0.6, cy + r * 0.9), (cx - r, cy + r * 1.1)],
             color=TOAD, count=3, lmin=5, lmax=10, w=4, extra=lid + warts(cx + r * 0.3, cy - r * 0.7, r * 0.5, r * 0.2, 2, 3, 5))
        p.fill(path(oval(cx - r * 0.1, cy + r * 0.05, r * 0.85, r * 0.62, 14)), INK)
        p.fill(path(oval(cx - r * 0.1, cy + r * 0.05, r * 0.66, r * 0.46, 14)), EMBER)
        p.fill(path([(cx - r * 0.7, cy + r * 0.05), (cx - r * 0.1, cy - r * 0.12), (cx + r * 0.5, cy + r * 0.05),
                     (cx - r * 0.1, cy + r * 0.2)]), INK)
        p.fill(path(knob(cx - r * 0.35, cy - r * 0.15, r * 0.1, 5)), PAPER)


def head(p):
    with p.group("head", J["head"]):
        eye(p, 440, 404, 40, "eye_far")
        skull = [(150, 560), (170, 500), (230, 450), (330, 420), (440, 410), (530, 440), (580, 520), (570, 620),
                 (510, 680), (420, 706), (300, 708), (200, 680), (150, 630)]
        mouth = [(path(taper([(150, 594), (220, 612), (320, 622), (420, 618), (500, 594), (530, 560)], 10, 5)), INK),
                 (path(taper([(500, 594), (510, 620), (500, 640)], 6, 2)), INK)]
        lip = [(gouge((170, 584), (300, 606), (440, 600), 5), PAPER)]
        nostril = [(path(oval(176, 520, 7, 4, 8, -0.4)), INK)]
        cheek = [(gouge((440, 460), (520, 500), (540, 580), 6), PAPER)]
        bumps = warts(400, 500, 140, 60, 18, 5, 12, keep=lambda x, y: y < 570)
        jaw = [(gouge((220, 660), (340, 690), (470, 660), 6), INK)]
        body(p, skull, [(500, 430), (540, 560), (480, 670), (300, 700)], color=TOAD, count=9, lmin=10, lmax=22,
             w=6, extra=mouth + lip + nostril + cheek + jaw + bumps)
        drips(p, [(180, 612, 100, 20, -0.05), (250, 626, 150, 24, 0.0), (470, 616, 130, 22, 0.04),
                  (522, 590, 80, 16, 0.08)])
        gland = oval(500, 470, 70, 40, 16, 0.5)
        body(p, gland, [(560, 470), (520, 510), (450, 500)], color=TOAD, count=3, lmin=6, lmax=12, w=4,
             extra=warts(490, 460, 50, 24, 6, 4, 8))
        eye(p, 300, 426, 46, "eye_near")


def throat_sac(p):
    with p.group("throat_sac", J["chin"]):
        sac = oval(330, 770, 150, 118, 24, 0.08)
        shine = [(path(oval(270, 720, 34, 18, 12, -0.5)), PAPER), (path(knob(320, 702, 8, 6)), PAPER),
                 (gouge((210, 760), (240, 830), (310, 870), 6), PAPER)]
        veins = [(path(taper([(380, 690), (420, 740), (440, 800)], 4, 1)), INK),
                 (path(taper([(330, 700), (360, 770), (350, 850)], 3.5, 1)), INK)]
        body(p, sac, [(430, 680), (480, 780), (400, 870), (260, 890)], color=SAC, count=6, lmin=10, lmax=22, w=6,
             extra=shine + veins)
        drips(p, [(300, 884, 60, 18, 0.0), (396, 862, 44, 14, 0.06)])


def build():
    p = RimPrint(TOAD, w=1024, h=1024, seed=151, shift=(0, 0))
    with p.group("ground", (512, 960)):
        ground(p, 40, 1000, 950)
        slime_pools(p)
    far_hind(p)
    front_leg(p, "far", INK, 0.9)
    torso(p)
    near_hind(p)
    head(p)
    throat_sac(p)
    front_leg(p, "near", TOAD, 1.0)
    return p


if __name__ == "__main__":
    build().save("plague_toad")
