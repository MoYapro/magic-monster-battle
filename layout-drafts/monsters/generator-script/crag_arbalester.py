"""Crag arbalester (linocut v2): an armoured crossbowman in a sallet and bevor, kneeling behind
a boulder with his crossbow laid over its top, aiming left at the mages."""
import math

from helpers_a import form, ink_line, paper_line
from helpers_d import body, gouge
from helpers_e import joint_cap, plated, rivets, scratches, torn_hem
from helpers_h import RimPrint, boulder, crack, mid, rivet, slab, strap
from helpers_l import bevor, lame, prod, sallet, sallet_marks, stock
from style import INK, PAPER, eyes, ground, knob, path, sliver

SLATE = "#7d93a8"    # cool slate blue-grey steel
LEATHER = "#a87a50"
STONE = "#b7ad97"

J = dict(
    neck=(318, 196), hip=(370, 328),
    sh_near=(322, 214), el_near=(286, 272), wr_near=(222, 246),
    sh_far=(364, 206), el_far=(398, 258), wr_far=(352, 254),
    hip_near=(380, 332), kn_near=(394, 440), an_near=(452, 446),
    hip_far=(350, 330), kn_far=(286, 336),
)
HELM = (300, 170)


def far_arm(p):
    sh, el, wr = J["sh_far"], J["el_far"], J["wr_far"]
    with p.group("upper_arm_far", sh):
        plated(p, sh, el, 30, 26, seams=(0.5,), color=INK)
    with p.group("forearm_far", el):
        plated(p, el, wr, 26, 22, seams=(0.4,), color=INK)
    with p.group("hand_far", wr):
        gauntlet(p, wr, INK)


def gauntlet(p, at, color):
    x, y = at
    fist = [(x - 14, y - 12), (x + 8, y - 16), (x + 18, y - 4), (x + 14, y + 14), (x - 6, y + 16), (x - 18, y + 4)]
    marks = [ink_line((x - 12, y - 2), (x - 2, y + 2), (x + 10, y), 2.5),
             ink_line((x - 10, y + 7), (x, y + 10), (x + 10, y + 8), 2.5)]
    form(p, [fist], ((x + 2, y - 18), (x + 14, y), (x + 2, y + 18)), toward=(1, 0.5), marks=marks,
         color=color, sw=4, rows=0, count=2, lmin=3, lmax=6, w=2.5)


def far_leg(p):
    with p.group("thigh_far", J["hip_far"]):
        plated(p, J["hip_far"], J["kn_far"], 44, 36, seams=(0.55,), color=INK)
        joint_cap(p, J["kn_far"], 20, color=INK)


def near_leg(p):
    hp, kn, an = J["hip_near"], J["kn_near"], J["an_near"]
    with p.group("thigh_near", hp):
        plated(p, hp, kn, 50, 40, seams=(0.5,), color=SLATE)
    with p.group("shin_near", kn):
        plated(p, kn, an, 36, 30, seams=(0.35, 0.7), color=SLATE)
        joint_cap(p, kn, 22, color=SLATE)
    with p.group("foot_near", an):
        x, y = an
        boot = [(x - 10, y - 18), (x + 16, y - 14), (x + 26, y + 6), (x + 30, y + 24), (x + 8, y + 26),
                (x - 8, y + 12)]
        marks = [ink_line((x + 2, y + 6), (x + 12, y + 10), (x + 24, y + 12), 2.5)]
        form(p, [boot], ((x + 6, y - 18), (x + 24, y + 4), (x + 18, y + 28)), toward=(1, 0.4), marks=marks,
             color=LEATHER, sw=4, rows=0, count=2, lmin=4, lmax=8, w=3)


def skirt(p):
    with p.group("skirt", J["hip"]):
        top_l, top_r = (334, 312), (418, 318)
        rag = [top_l, top_r] + torn_hem((424, 330), (328, 324), 5, 52, lean=(0.5, 1.0))
        folds = [paper_line((350, 326), (352, 346), (348, 364), 3), paper_line((380, 330), (384, 350), (382, 368), 3)]
        form(p, [rag], ((372, 310), (406, 336), (384, 384)), toward=(1, 0.4), color=LEATHER, sw=4.5,
             marks=folds + [ink_line((340, 340), (370, 344), (410, 342), 2.5)], count=5, lmin=6, lmax=14, w=4)


def torso(p):
    with p.group("torso", J["hip"]):
        plate = [(300, 222), (330, 198), (372, 192), (402, 214), (412, 262), (414, 304), (398, 330),
                 (356, 334), (334, 316), (316, 278), (298, 252)]
        marks = [ink_line((310, 250), (350, 232), (402, 240), 3),
                 ink_line((322, 286), (362, 272), (410, 280), 3),
                 ink_line((334, 306), (370, 298), (410, 304), 2.5),
                 paper_line((318, 236), (326, 214), (346, 202), 3, 1)]
        marks += rivets([(318, 260), (334, 294), (398, 250), (404, 288), (362, 210)], 2.6)
        marks += scratches(352, 250, 22, 26, 4)
        form(p, [plate], ((374, 186), (404, 260), (368, 340)), toward=(1, 0.35), marks=marks, sw=5, rows=2,
             count=7, lmin=8, lmax=18, w=5, gap=10, color=SLATE)
    with p.group("belt", J["hip"]):
        belt = strap((330, 314), (416, 322), 16)
        body(p, belt, [(416, 312), (370, 326), (330, 324)], color=LEATHER, count=2, lmin=4, lmax=8, w=3,
             extra=rivet(352, 316, 4) + [(path(knob(392, 320, 7, 4, 0.78)), INK)])


def gorget(p):
    with p.group("gorget", J["neck"]):
        g = [(296, 192), (344, 186), (356, 210), (322, 220), (294, 214)]
        form(p, [g], ((330, 184), (352, 200), (334, 222)), toward=(1, 0.4), color=SLATE,
             marks=[ink_line((298, 204), (324, 208), (352, 202), 2.5)], sw=4, rows=0, count=3, lmin=4,
             lmax=8, w=3)


def helm(p):
    x, y = HELM
    with p.group("helm", J["neck"]):
        form(p, [bevor(x, y)], ((x + 10, y + 8), (x + 30, y + 26), (x + 14, y + 50)), toward=(1, 0.4),
             color=SLATE, marks=[ink_line((x - 34, y + 26), (x - 4, y + 30), (x + 26, y + 26), 2.5)]
             + rivets([(x - 22, y + 18), (x + 12, y + 20)], 2.4), sw=4.5, rows=0, count=3, lmin=4, lmax=9, w=3)
        form(p, [sallet(x, y)], ((x + 18, y - 48), (x + 46, y - 10), (x + 30, y + 22)), toward=(1, 0.35),
             color=SLATE, marks=sallet_marks(x, y) + rivets([(x + 34, y - 4), (x + 50, y + 4)], 2.4)
             + scratches(x, y - 22, 14, 10, 3), sw=4.5, rows=2, count=6, lmin=6, lmax=14, w=4, gap=8)
        eyes(p, [(x - 30, y - 3), (x - 14, y - 4)], 3)


def pauldron(p):
    x, y = J["sh_near"]
    with p.group("pauldron_near", J["sh_near"]):
        for i in range(3):
            band = lame(x - 30 + i * 2, y - 14 + i * 15, 64 - i * 6, 18, tilt=0.18)
            xs, ys = [q[0] for q in band], [q[1] for q in band]
            cx, cy = sum(xs) / len(xs), sum(ys) / len(ys)
            form(p, [band], ((cx + 8, min(ys) - 4), (max(xs) + 2, cy), (cx + 6, max(ys) + 4)), toward=(1, 0.4),
                 color=SLATE, marks=rivets([(cx - 14, cy), (cx + 14, cy + 3)], 2.2), sw=4, rows=0, count=2,
                 lmin=4, lmax=8, w=3)


def near_arm(p):
    sh, el, wr = J["sh_near"], J["el_near"], J["wr_near"]
    with p.group("upper_arm_near", sh):
        plated(p, sh, el, 32, 28, seams=(0.5,), color=SLATE)
    with p.group("forearm_near", el):
        plated(p, el, wr, 28, 24, seams=(0.35, 0.7), color=SLATE)
        joint_cap(p, el, 17, color=SLATE)
    with p.group("hand_near", wr):
        gauntlet(p, wr, SLATE)


def crossbow(p):
    """Tiller from the shoulder to the prod, a drawn string, a loaded bolt and the stirrup."""
    tip = (128, 252)
    with p.group("crossbow", J["wr_far"]):
        up, down = prod(tip, 58, 30, w=15)
        p.part([up, down], color=INK, sw=3.5, reg=(1, 1),
               marks=[(gouge((tip[0] + 3, tip[1] - 8), (tip[0] + 6, tip[1] - 30), (tip[0] + 18, tip[1] - 44), 2.5), PAPER)])
        for end in ((tip[0] + 30, tip[1] - 58), (tip[0] + 30, tip[1] + 58)):
            p.fill(path([end, (246, 240), (246, 244), (end[0], end[1] + 2)]), INK)
        tiller = stock((372, 230), tip, 28)
        grain = [ink_line((180, 246), (260, 240), (340, 232), 2.5, 1), ink_line((200, 256), (280, 252), (350, 250), 2, 1)]
        body(p, tiller, [(372, 226), (300, 252), (180, 262)], color=LEATHER, count=4, lmin=4, lmax=9, w=3,
             extra=grain + rivet(248, 244, 4) + rivet(330, 238, 4))
        bolt = [(92, 244), (112, 236), (110, 242), (238, 236), (238, 242), (110, 248), (112, 254)]
        p.part([bolt], color=PAPER, sw=3)
        stirrup = [(126, 236), (104, 238), (98, 252), (104, 266), (126, 268), (122, 260), (108, 258), (106, 248), (122, 244)]
        p.part([stirrup], color=INK, sw=3, reg=(1, 1))
        p.part([[(306, 256), (314, 256), (318, 284), (308, 284)]], color=INK, sw=3, reg=(1, 1))


def rock(p):
    with p.group("boulder", (196, 466)):
        hull = [(52, 466), (58, 404), (88, 330), (140, 278), (206, 262), (262, 278), (304, 318), (322, 380),
                (318, 440), (300, 470)]
        cracks = [(crack((150, 300), (176, 380), kinks=3, w=5, jag=10), INK),
                  (crack((176, 380), (126, 450), kinks=2, w=4, jag=8), INK),
                  (crack((176, 380), (266, 420), kinks=2, w=4, jag=8), INK),
                  (crack((236, 290), (250, 350), kinks=1, w=3, jag=6), INK)]
        chips = [(gouge((96, 360), (118, 318), (150, 292), 5), PAPER), (gouge((80, 420), (88, 390), (104, 370), 4), PAPER)]
        slab(p, hull, [(260, 270), (290, 360), (250, 470)], STONE, cracks=0, count=7, extra=cracks + chips)
        for x, y, r in ((52, 462, 16), (330, 462, 14)):
            slab(p, boulder(x, y, r, n=6, squash=0.7), [(x + r * 0.2, y - r), (x + r * 0.4, y + r)], STONE,
                 cracks=0, count=2)


def build():
    p = RimPrint(SLATE, seed=97, zoom=1.04, shift=(-10, -24))
    with p.group("ground", (256, 470)):
        ground(p, 36, 460, 468)
    far_arm(p)
    far_leg(p)
    near_leg(p)
    skirt(p)
    torso(p)
    gorget(p)
    helm(p)
    rock(p)
    crossbow(p)
    pauldron(p)
    near_arm(p)
    return p


if __name__ == "__main__":
    build().save("crag_arbalester")
