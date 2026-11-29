"""Toll king (linocut v2, 2x2): a heavy ogre warlord in battered plate, hung with chains of toll
coins, seated on a carved stone throne with a spiked club planted upright in his near fist."""
import math

from helpers_d import arcs, body, gouge, wart
from helpers_h import RimPrint, crack, mid, rivet, slab, strap
from helpers_k import armour, cap, coin, coin_chain, pauldron, seam
from style import EMBER, INK, PAPER, ground, knob, path, rng, sliver, strand

IRON = "#8b9196"    # the warlord's plate
STONE = "#b4ab99"   # the throne
SKIN = "#a39582"    # grey ogre hide
GOLD = "#d6a64a"    # toll coins

J = dict(
    neck=(500, 370), hip=(580, 690),
    sh_near=(404, 430), el_near=(318, 560), wr_near=(258, 610),
    sh_far=(724, 420), el_far=(796, 572), wr_far=(744, 664),
    hip_near=(536, 712), kn_near=(372, 726), an_near=(376, 902),
    hip_far=(660, 702), kn_far=(516, 716), an_far=(536, 896),
)
GRIP = (246, 612)


def edge_of(poly, lean=0.4):
    """A shadow curve down a block's right side (see stone_giant)."""
    xs, ys = [q[0] for q in poly], [q[1] for q in poly]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    w = x1 - x0
    return [(x0 + w * (0.55 + lean), y0 - 10), (x0 + w * (0.62 + lean * 0.5), (y0 + y1) / 2), (x0 + w * (0.4 + lean), y1 + 10)]


def block(p, poly, cracks=1, count=4, extra=(), color=STONE):
    slab(p, poly, edge_of(poly), color, cracks=cracks, count=count, extra=extra)


# ---------------------------------------------------------------- throne (static base layer)

def carving(x0, y0, x1, y1):
    """A carved panel: an inked frame with a diamond and a coin boss cut into it."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    frame = path([(x0, y0), (x1, y0), (x1, y1), (x0, y1)]) + path(
        [(x0 + 8, y1 - 8), (x1 - 8, y1 - 8), (x1 - 8, y0 + 8), (x0 + 8, y0 + 8)])
    rx, ry = (x1 - x0) * 0.3, (y1 - y0) * 0.32
    diamond = path([(cx, cy - ry), (cx + rx, cy), (cx, cy + ry), (cx - rx, cy)])
    return [(frame, INK), (diamond, INK), (path(knob(cx, cy, min(rx, ry) * 0.45, 8)), PAPER)]


def throne(p):
    """A tall carved back slab with a stepped crest, two posts with finials, armrest, seat and steps."""
    back = [(400, 230), (470, 170), (560, 150), (650, 170), (720, 230), (740, 700), (390, 700)]
    crest = [(path([(470, 200), (560, 176), (650, 200), (640, 220), (560, 200), (480, 222)]), INK)]
    block(p, back, cracks=2, count=6, extra=crest + carving(470, 250, 660, 400) + carving(490, 430, 640, 560))
    for x, top in ((356, 300), (760, 270)):
        post = [(x - 34, top), (x + 34, top), (x + 40, 720), (x - 40, 720)]
        block(p, post, cracks=1, count=4,
              extra=[(path([(x - 34, top + 40 + k * 120), (x + 34, top + 40 + k * 120), (x + 36, top + 52 + k * 120),
                            (x - 36, top + 52 + k * 120)]), INK) for k in range(3)])
        block(p, [(x - 46, top - 10), (x - 30, top - 50), (x, top - 70), (x + 30, top - 50), (x + 46, top - 10),
                  (x + 30, top + 6), (x - 30, top + 6)], cracks=0, count=2)
    arm = [(720, 600), (880, 590), (890, 640), (730, 660)]
    block(p, arm, cracks=0, count=3)
    block(p, [(840, 630), (884, 630), (880, 860), (846, 860)], cracks=1, count=3)
    seat = [(330, 690), (860, 676), (870, 860), (330, 880)]
    block(p, seat, cracks=1, count=6, extra=carving(620, 730, 840, 840))
    steps = [(250, 870), (950, 860), (970, 920), (230, 930)]
    block(p, steps, cracks=2, count=6)
    block(p, [(210, 920), (990, 912), (1000, 972), (196, 978)], cracks=2, count=8)


def coin_pile(p):
    """Spilled toll coins heaped on the steps at the throne's far side."""
    for (x, y), r in zip(((830, 914), (872, 906), (914, 914), (852, 888), (894, 886), (874, 866), (952, 920)),
                         (22, 24, 22, 22, 22, 20, 20)):
        coin(p, x, y, r, GOLD)


# ---------------------------------------------------------------- body

def leg(p, side, toe):
    hp, kn, an = J[f"hip_{side}"], J[f"kn_{side}"], J[f"an_{side}"]
    with p.group(f"thigh_{side}", hp):
        armour(p, hp, kn, 150, 124, IRON, seams=(0.42, 0.78), frac=0.25)
    with p.group(f"shin_{side}", kn):
        armour(p, kn, an, 118, 100, IRON, seams=(0.32, 0.64))
        cap(p, kn, 58, IRON)
    with p.group(f"foot_{side}", an):
        x, y = an
        boot = [(x + 52, y - 24), (x + 56, y + 52), (toe[0], toe[1] + 10), (toe[0] - 10, toe[1] - 14),
                (x - 40, y + 4), (x - 48, y - 24)]
        marks = [seam((x - 24, y), (x - 14, y + 50), 0.5, 50), seam((x - 64, y + 12), (x - 54, y + 56), 0.5, 46)]
        body(p, boot, [(x + 56, y - 24), (x + 30, y + 30), (x - 70, y + 62)], color=IRON, count=4, lmin=6,
             lmax=14, w=5, extra=marks + rivet(x + 14, y + 6, 5) + rivet(x - 30, y + 20, 4))


def far_arm(p):
    sh, el, wr = J["sh_far"], J["el_far"], J["wr_far"]
    with p.group("upper_arm_far", sh):
        armour(p, sh, el, 100, 84, IRON, seams=(0.5,))
    with p.group("forearm_far", el):
        cap(p, el, 50, IRON)
        armour(p, el, wr, 86, 92, IRON, seams=(0.4, 0.72))
    with p.group("hand_far", wr):
        x, y = wr[0] - 10, wr[1] + 26
        fist = [(x - 46, y - 34), (x + 36, y - 40), (x + 56, y), (x + 40, y + 46), (x - 24, y + 54), (x - 58, y + 18)]
        creases = [(sliver(x - 40 + i * 22, y + 8 + i * 3, 1.25, 34, 7), INK) for i in range(4)]
        body(p, fist, [(x + 54, y - 34), (x + 18, y + 24), (x - 46, y + 56)], color=SKIN, count=3, lmin=6,
             lmax=12, w=4, extra=creases + wart(x - 6, y - 16, 6))


def torso(p):
    with p.group("torso", J["hip"]):
        hull = [(380, 420), (470, 384), (580, 376), (700, 392), (770, 450), (780, 580), (750, 680),
                (660, 724), (520, 728), (400, 706), (346, 640), (338, 540), (352, 466)]
        ridge = [(gouge((470, 400), (420, 530), (450, 690), 8), PAPER)]
        belly = arcs(470, 600, 120, 110, math.pi * 0.55, math.pi * 1.1, n=3, step=22, w=6)
        marks = ridge + belly + rivet(390, 470, 6) + rivet(740, 460, 6) + rivet(380, 640, 6) + rivet(730, 650, 6)
        marks += [(crack((560, 450), (620, 520), kinks=2, w=4, jag=8), INK),
                  (gouge((400, 424), (500, 400), (600, 398), 6), PAPER)]
        body(p, hull, [(650, 386), (680, 560), (600, 740)], color=IRON, count=9, extra=marks)
        belt = strap((350, 690), (760, 700), 46)
        body(p, belt, [(760, 680), (560, 720), (350, 716)], color=INK, count=3, lmin=6, lmax=10, w=4,
             extra=[(gouge((360, 680), (550, 684), (750, 690), 4), PAPER)])
        buckle = [(430, 664), (500, 662), (504, 720), (434, 722)]
        p.part([buckle], marks=[(path([(446, 678), (488, 676), (490, 706), (448, 708)]), INK)], color=GOLD, sw=4)
        tassets = [[(370 + i * 96, 716), (456 + i * 96, 720), (452 + i * 96, 790), (378 + i * 96, 786)] for i in range(3)]
        tmarks = [(path([(372 + i * 96, 750), (454 + i * 96, 752), (454 + i * 96, 758), (372 + i * 96, 756)]), INK)
                  for i in range(3)]
        tmarks += [r for i in range(3) for r in rivet(412 + i * 96, 734, 5)]
        body(p, tassets, [(620, 710), (640, 760), (600, 800)], color=IRON, count=4, lmin=6, lmax=12, w=4,
             extra=tmarks)


def chains(p):
    with p.group("chains", (560, 520)):
        coin_chain(p, (420, 440), (720, 660), 40, 14, 9, color=PAPER,
                   medallions=((0.3, 20), (0.55, 22), (0.8, 20)), med_color=GOLD)
        coin_chain(p, (380, 600), (740, 600), 70, 16, 8, color=PAPER,
                   medallions=((0.25, 18), (0.5, 30), (0.75, 18)), med_color=GOLD)


def head(p):
    with p.group("head", J["neck"]):
        neck = [(430, 330), (580, 320), (600, 410), (420, 420)]
        body(p, neck, [(560, 320), (580, 380), (540, 424)], color=SKIN, count=2, lmin=6, lmax=10, w=4)
        skull = [(420, 220), (470, 172), (550, 164), (612, 196), (632, 260), (624, 330), (590, 380),
                 (520, 404), (450, 400), (404, 370), (384, 320), (390, 270), (372, 250)]
        brow = [(path([(372, 250), (500, 240), (530, 256), (492, 268), (384, 272)]), INK)]
        sockets = [(path(knob(422, 288, 15, 6, 0.2)), INK), (path(knob(478, 284, 14, 6, 0.2)), INK)]
        mouth = [(path([(396, 350), (440, 356), (486, 346), (494, 360), (444, 372), (400, 366)]), INK)]
        lip = [(gouge((400, 374), (444, 384), (490, 370), 5), INK)]
        scars = [(crack((520, 190), (560, 250), kinks=2, w=4, jag=6), INK),
                 (gouge((546, 280), (580, 320), (570, 370), 7), PAPER),
                 (gouge((440, 380), (490, 392), (540, 380), 5), INK)]
        jowl = [(gouge((560, 300), (600, 330), (590, 376), 8), INK)]
        warts = wart(560, 220, 7) + wart(590, 290, 5) + wart(452, 384, 5)
        body(p, skull, [(580, 176), (626, 280), (560, 400)], color=SKIN, count=6, lmin=8, lmax=18, w=5,
             extra=brow + sockets + mouth + lip + scars + jowl + warts)
        p.eye(424, 290, 8)
        p.eye(480, 286, 7)
        with p.group("nose", (446, 300)):
            nose = [(440, 290), (460, 306), (462, 330), (440, 342), (410, 340), (400, 324), (420, 306)]
            body(p, nose, [(460, 300), (450, 334), (420, 348)], color=SKIN, count=2, lmin=5, lmax=10, w=4,
                 extra=[(path(knob(418, 332, 5, 5)), INK), (path(knob(444, 334, 4, 5)), INK)])
        for side, x in (("far", 482), ("near", 412)):
            with p.group(f"tusk_{side}", (x, 362)):
                strand(p, (x, 368), (x - 10, 350), (x - 4, 330), 18, 3, color=PAPER, shade=False)
        with p.group("ear", (606, 290)):
            ear = [(596, 262), (650, 250), (660, 290), (640, 326), (604, 320)]
            body(p, ear, [(650, 252), (650, 300), (620, 330)], color=SKIN, count=2, lmin=5, lmax=10, w=4,
                 extra=[(gouge((612, 276), (640, 280), (630, 312), 6), INK)])
        with p.group("crown", (500, 180)):
            band = [(408, 196), (596, 180), (604, 216), (406, 230)]
            spikes = [[(412 + k * 38, 198), (420 + k * 38, 140 + abs(k - 2.5) * 10), (438 + k * 38, 194)]
                      for k in range(5)]
            marks = rivet(430, 214, 4) + rivet(570, 202, 4) + [(gouge((410, 202), (500, 194), (596, 188), 4), PAPER)]
            body(p, [band] + spikes, [(560, 140), (600, 190), (590, 230)], color=IRON, count=3, lmin=6, lmax=12,
                 w=4, extra=marks)
            coin(p, 492, 210, 18, GOLD)


def pauldrons(p):
    with p.group("pauldron_far", J["sh_far"]):
        pauldron(p, (660, 392), (800, 420), 3, 34, 44, IRON)
    with p.group("pauldron_near", J["sh_near"]):
        pauldron(p, (316, 432), (486, 388), 3, 38, 50, IRON)


def club(p):
    """A knotted log planted upright, banded with iron and studded with spikes at its head."""
    with p.group("club", GRIP):
        a, b = (232, 950), (216, 330)
        shaft = [(a[0] - 24, a[1]), (a[0] + 24, a[1]), (b[0] + 36, b[1]), (b[0] - 36, b[1])]
        grain = [(gouge((228, 900), (232, 700), (222, 460), 5), INK), (gouge((214, 880), (212, 700), (204, 480), 4), PAPER)]
        body(p, shaft, [(236, 330), (244, 640), (250, 950)], color=PAPER, count=5, lmin=6, lmax=12, w=4, extra=grain)
        head = [(170, 340), (160, 270), (176, 200), (216, 170), (262, 186), (280, 250), (272, 330), (240, 360)]
        bands = [(path([(162, 300 - k * 70), (278, 300 - k * 70), (276, 318 - k * 70), (164, 318 - k * 70)]), INK)
                 for k in range(2)]
        knots = [(path(knob(200, 260, 7, 5)), INK), (path(knob(236, 210, 6, 5)), INK)]
        body(p, head, [(262, 180), (276, 270), (240, 366)], color=PAPER, count=4, lmin=6, lmax=14, w=5,
             extra=bands + knots + rivet(240, 236, 5) + rivet(186, 310, 5))
        for x, y, ang in ((160, 240, -2.8), (176, 180, -2.2), (232, 156, -1.5), (282, 214, -0.5), (288, 290, 0.0),
                          (152, 320, 3.0)):
            p.part([[(x - 10 * math.sin(ang), y + 10 * math.cos(ang)), (x + 34 * math.cos(ang), y + 34 * math.sin(ang)),
                     (x + 10 * math.sin(ang), y - 10 * math.cos(ang))]], color=IRON, sw=4)


def near_arm(p):
    sh, el, wr = J["sh_near"], J["el_near"], J["wr_near"]
    with p.group("upper_arm_near", sh):
        armour(p, sh, el, 104, 88, IRON, seams=(0.5,))
    with p.group("forearm_near", el):
        armour(p, el, wr, 88, 90, IRON, seams=(0.4, 0.72))
        cap(p, el, 52, IRON)
    with p.group("hand_near", wr):
        x, y = GRIP
        fist = [(x - 44, y - 44), (x + 34, y - 50), (x + 54, y - 8), (x + 42, y + 36), (x - 32, y + 42), (x - 52, y)]
        creases = [(sliver(x - 40, y - 28 + i * 18, 0.05, 64, 7), INK) for i in range(4)]
        body(p, fist, [(x + 50, y - 40), (x + 14, y + 10), (x - 40, y + 44)], color=SKIN, count=3, lmin=6, lmax=12,
             w=4, extra=creases + wart(x + 10, y - 30, 5))


def build():
    p = RimPrint(IRON, w=1024, h=1024, seed=307, zoom=1.0, shift=(-10, 4))
    throne(p)
    coin_pile(p)
    with p.group("ground", (600, 990)):
        ground(p, 150, 1010, 976)
    far_arm(p)
    leg(p, "far", (440, 952))
    torso(p)
    chains(p)
    leg(p, "near", (270, 960))
    pauldrons(p)
    head(p)
    club(p)
    near_arm(p)
    return p


if __name__ == "__main__":
    build().save("toll_king")
