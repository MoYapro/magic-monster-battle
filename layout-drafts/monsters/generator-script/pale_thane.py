"""Pale thane (linocut v2, 2x2): a skeletal undead king in frosted plate armour and a ragged black
cloak, crowned, seated on a jagged ice throne with a long sword planted point-down before him."""
import math

from helpers_d import body, gouge, sinew
from helpers_h import RimPrint, crack, mid, rivet
from helpers_k import armour, cap, frost, icicles, pauldron, seam, shard
from style import INK, PAPER, claw, ground, knob, path, rng, sliver

FROST = "#86abc9"   # the thane's frosted steel
ICE = "#c3dbe6"     # the throne
BONE = "#ddd6bf"

J = dict(
    neck=(540, 340), hip=(570, 650),
    sh_near=(446, 392), el_near=(372, 516), wr_near=(300, 590),
    sh_far=(676, 386), el_far=(730, 526), wr_far=(712, 618),
    hip_near=(520, 664), kn_near=(370, 690), an_near=(384, 900),
    hip_far=(630, 654), kn_far=(500, 676), an_far=(520, 892),
)
GRIP = (290, 600)


# ---------------------------------------------------------------- throne (static base layer)

def throne(p):
    """Jagged ice spires behind the king, a frozen seat block and a stepped ice plinth."""
    spires = [((420, 700), (360, 250), 90), ((860, 700), (930, 230), 90), ((470, 640), (440, 150), 110),
              ((800, 640), (850, 140), 110), ((560, 620), (540, 70), 130), ((700, 620), (730, 60), 130),
              ((630, 600), (640, 20), 150), ((380, 760), (300, 420), 70), ((900, 760), (980, 420), 70)]
    for base, tip, w in spires:
        poly = shard(base, tip, w, 0.25)
        x, y = mid(base, tip, t=0.5)
        marks = [(gouge(mid(base, tip, -w * 0.15, 0, 0.2), (x - w * 0.12, y), mid(base, tip, -w * 0.05, 0, 0.8), 5),
                  PAPER),
                 (crack(mid(base, tip, w * 0.1, 0, 0.3), mid(base, tip, w * 0.05, 0, 0.65), kinks=2, w=4, jag=8), INK)]
        body(p, poly, [mid(base, tip, w * 0.16, 0, 1.0), mid(base, tip, w * 0.14, 0, 0.5),
                       mid(base, tip, w * 0.2, 0, 0.0)], color=ICE, count=4, lmin=8, lmax=18, w=5, extra=marks)
    seat = [(380, 640), (880, 610), (910, 660), (900, 860), (390, 880), (360, 760)]
    top = [(path([(380, 640), (880, 610), (900, 640), (392, 670)]), PAPER)]
    cracks = [(crack((600, 700), (660, 840), kinks=3, w=4, jag=10), INK),
              (crack((780, 690), (760, 820), kinks=2, w=4, jag=8), INK)]
    body(p, seat, [(890, 616), (880, 760), (906, 880)], color=ICE, count=6, extra=top + cracks)
    p.part(icicles((392, 872), (900, 856), 14, 60), color=ICE, sw=4)
    plinth = [(250, 880), (960, 860), (990, 960), (230, 970)]
    body(p, plinth, [(900, 850), (920, 920), (960, 980)], color=ICE, count=7,
         extra=[(crack((420, 900), (520, 950), kinks=2, w=4, jag=8), INK),
                (crack((760, 890), (820, 950), kinks=2, w=4, jag=8), INK)] + frost(600, 920, 300, 30, 10))


# ---------------------------------------------------------------- body

def cloak(p):
    with p.group("cloak", (600, 380)):
        poly = [(470, 380), (600, 350), (720, 372), (770, 470), (800, 620), (820, 760), (840, 860),
                (790, 842), (760, 880), (720, 846), (680, 888), (640, 850), (600, 600), (520, 560)]
        folds = [(gouge((640, 420), (690, 600), (720, 820), 6), PAPER), (gouge((700, 420), (750, 600), (780, 820), 5), PAPER),
                 (gouge((600, 440), (640, 560), (660, 780), 5), PAPER)]
        body(p, poly, [(760, 380), (800, 620), (850, 880)], color=INK, count=5, extra=folds)


def far_arm(p):
    sh, el, wr = J["sh_far"], J["el_far"], J["wr_far"]
    with p.group("upper_arm_far", sh):
        armour(p, sh, el, 70, 60, FROST, seams=(0.45,))
    with p.group("forearm_far", el):
        cap(p, el, 40, FROST)
        armour(p, el, wr, 60, 56, FROST, seams=(0.35, 0.7))
    with p.group("hand_far", wr):
        claw(p, (wr[0] - 4, wr[1] + 12), math.pi * 0.62, fingers=4, length=58, spread=0.9, w=10, palm=24,
             curl=0.35, color=BONE)


def leg(p, side, color, toe):
    hp, kn, an = J[f"hip_{side}"], J[f"kn_{side}"], J[f"an_{side}"]
    with p.group(f"thigh_{side}", hp):
        armour(p, hp, kn, 112, 92, color, seams=(0.4, 0.75), frac=0.25)
    with p.group(f"shin_{side}", kn):
        armour(p, kn, an, 84, 70, color, seams=(0.3, 0.62))
        cap(p, kn, 46, color)
    with p.group(f"foot_{side}", an):
        x, y = an
        sab = [(x + 36, y - 20), (x + 40, y + 44), (toe[0], toe[1] + 8), (toe[0] - 8, toe[1] - 6), (x - 30, y + 10),
               (x - 36, y - 20)]
        marks = [seam((x - 20, y), (x - 10, y + 44), 0.5, 40), seam((x - 50, y + 10), (x - 40, y + 50), 0.5, 36)]
        body(p, sab, [(x + 40, y - 20), (x + 20, y + 30), (x - 60, y + 56)], color=color, count=3, lmin=6,
             lmax=12, w=4, extra=marks + rivet(x + 10, y + 4, 4))


def torso(p):
    with p.group("torso", J["hip"]):
        gorget = [(470, 350), (540, 330), (620, 344), (640, 392), (560, 410), (476, 398)]
        chest = [(440, 390), (540, 372), (660, 380), (700, 440), (690, 540), (640, 600), (560, 614),
                 (480, 600), (440, 530), (428, 450)]
        ridge = [(gouge((520, 392), (500, 480), (520, 590), 7), PAPER)]
        marks = ridge + rivet(462, 420, 5) + rivet(660, 414, 5) + rivet(470, 560, 5) + rivet(650, 560, 5)
        marks += [(gouge((450, 470), (510, 450), (580, 462), 5), PAPER)] + frost(520, 450, 70, 50, 10)
        marks += [(crack((600, 420), (640, 520), kinks=2, w=4, jag=8), INK)]
        body(p, [gorget, chest], [(610, 376), (640, 500), (570, 620)], color=FROST, count=7, extra=marks)
        faulds = []
        for i in range(3):
            y = 600 + i * 28
            faulds.append([(456 - i * 6, y), (650 + i * 4, y - 6), (660 + i * 4, y + 30), (452 - i * 6, y + 36)])
        fmarks = [(path([(452 - i * 6, 600 + i * 28 + 28), (660 + i * 4, 600 + i * 28 + 22),
                         (660 + i * 4, 600 + i * 28 + 28), (452 - i * 6, 600 + i * 28 + 34)]), INK) for i in range(3)]
        fmarks += [r for i in range(3) for r in rivet(480 + i * 70, 612 + i * 4, 4)]
        body(p, faulds, [(640, 596), (650, 650), (620, 700)], color=FROST, count=4, lmin=6, lmax=12, w=4,
             extra=fmarks)
        p.part(icicles((470, 690), (650, 682), 9, 40), color=ICE, sw=3)


def head(p):
    with p.group("head", J["neck"]):
        mand = [(468, 330), (552, 330), (590, 316), (602, 338), (576, 366), (524, 380), (482, 374), (466, 352)]
        lower = [(sliver(478 + i * 12, 338, -math.pi / 2, 12, 7), PAPER) for i in range(6)]
        body(p, mand, [(596, 320), (570, 360), (520, 388)], color=BONE, count=2, lmin=6, lmax=10, w=4,
             extra=[(path([(468, 330), (556, 330), (552, 342), (470, 344)]), INK)] + lower)
        skull = [(468, 236), (494, 194), (550, 180), (602, 198), (622, 248), (614, 296), (594, 318),
                 (562, 326), (540, 334), (468, 334), (458, 300), (450, 266)]
        sockets = [(path([(462, 258), (494, 250), (504, 282), (486, 300), (460, 290)]), INK),
                   (path([(518, 252), (554, 246), (564, 278), (546, 300), (522, 294)]), INK)]
        nose = [(path([(480, 300), (498, 298), (494, 320), (482, 320)]), INK)]
        upper = [(sliver(478 + i * 12, 324, math.pi / 2, 12, 7), INK) for i in range(6)]
        cheek = [(gouge((566, 300), (592, 290), (610, 262), 6), INK), (gouge((520, 198), (560, 192), (598, 212), 5), PAPER),
                 (gouge((506, 306), (530, 312), (556, 310), 5), INK)]
        body(p, skull, [(580, 186), (604, 256), (560, 336)], color=BONE, count=5, lmin=8, lmax=16, w=5,
             extra=sockets + nose + upper + cheek + frost(540, 222, 40, 18, 4))
        p.eye(484, 276, 9)
        p.eye(538, 272, 8)
        with p.group("crown", (540, 196)):
            band = [(458, 206), (612, 196), (618, 232), (456, 242)]
            spikes = [[(462 + k * 30, 210), (470 + k * 30 + (k - 2) * 3, 120 + abs(k - 2.4) * 18), (486 + k * 30, 208)]
                      for k in range(6)]
            marks = [(path(knob(478 + k * 30, 222, 6, 5)), INK) for k in range(5)]
            marks += [(gouge((462, 214), (530, 208), (610, 206), 4), PAPER)]
            body(p, [band] + spikes, [(560, 120), (612, 190), (600, 244)], color=PAPER, count=4, lmin=6, lmax=12,
                 w=4, extra=marks)
            for k in (1, 3):
                p.eye(474 + k * 30, 222, 6, "#5e8db5")


def sword(p):
    """A long frost-rimed sword planted point-down, its grip in the thane's near hand."""
    with p.group("sword", GRIP):
        x, y = GRIP
        blade = [(x - 22, y + 46), (x + 16, y + 46), (x + 6, y + 330), (x - 10, y + 360), (x - 26, y + 330)]
        fuller = [(gouge((x - 4, y + 60), (x - 6, y + 180), (x - 8, y + 300), 5), PAPER)]
        nicks = [(path([(x + 14, y + 140), (x + 2, y + 150), (x + 12, y + 160)]), INK)]
        body(p, blade, [(x + 2, y + 40), (x + 4, y + 200), (x - 4, y + 360)], color=ICE, count=4, lmin=6, lmax=12,
             w=4, extra=fuller + nicks + frost(x - 6, y + 220, 10, 80, 5))
        guard = [(x - 80, y + 26), (x + 72, y + 22), (x + 66, y + 48), (x - 74, y + 50)]
        grip = [(x - 12, y - 50), (x + 6, y - 50), (x + 8, y + 26), (x - 14, y + 26)]
        p.part([guard, grip, knob(x - 3, y - 62, 18, 7)], color=INK, sw=4,
               marks=[(gouge((x - 70, y + 34), (x, y + 30), (x + 60, y + 32), 4), PAPER)])


def near_arm(p):
    sh, el, wr = J["sh_near"], J["el_near"], J["wr_near"]
    with p.group("upper_arm_near", sh):
        armour(p, sh, el, 76, 62, FROST, seams=(0.5,))
    with p.group("forearm_near", el):
        armour(p, el, wr, 62, 56, FROST, seams=(0.35, 0.7))
        cap(p, el, 42, FROST)
    with p.group("hand_near", wr):
        x, y = GRIP
        fist = [(x - 34, y - 34), (x + 26, y - 40), (x + 40, y - 6), (x + 30, y + 26), (x - 26, y + 30), (x - 40, y)]
        knuckles = [(sliver(x - 30, y - 22 + i * 14, 0.05, 50, 6), INK) for i in range(4)]
        body(p, fist, [(x + 36, y - 30), (x + 10, y + 10), (x - 30, y + 32)], color=BONE, count=2, lmin=5, lmax=10,
             w=4, extra=knuckles)


def pauldrons(p):
    with p.group("pauldron_far", J["sh_far"]):
        pauldron(p, (630, 360), (740, 380), 3, 26, 34, FROST, extra=frost(690, 380, 40, 20, 3))
        p.part(icicles((636, 446), (744, 460), 6, 36), color=ICE, sw=3)
    with p.group("pauldron_near", J["sh_near"]):
        pauldron(p, (380, 386), (520, 352), 3, 30, 40, FROST, extra=frost(450, 380, 50, 20, 4))
        p.part(icicles((384, 480), (520, 450), 7, 44), color=ICE, sw=3)


def build():
    p = RimPrint(FROST, w=1024, h=1024, seed=211, zoom=1.0, shift=(-44, 6))
    throne(p)
    with p.group("ground", (600, 985)):
        ground(p, 150, 1010, 970)
    cloak(p)
    far_arm(p)
    leg(p, "far", FROST, (420, 950))
    torso(p)
    leg(p, "near", FROST, (290, 958))
    pauldrons(p)
    head(p)
    sword(p)
    near_arm(p)
    return p


if __name__ == "__main__":
    build().save("pale_thane")
