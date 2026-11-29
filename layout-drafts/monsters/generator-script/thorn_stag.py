"""Thorn stag (linocut, 1x2): a gaunt, mossy king stag standing in profile, head held high under a
huge crown of sharp, many-tined antlers with thorny brambles winding through them. Moss hangs from
its back, belly and antlers. Faces left."""
import math

from helpers_d import body, chain, curve_shade, edge_gouges, gouge, grain, offset, swell
from helpers_g import leaf, weed
from helpers_h import RimPrint, fur, mid
from helpers_i import hoof
from helpers_j import antler_polys, bramble, oval, point_on, wavy
from style import INK, PAPER, SHADOW, auto_cut, ground, knob, path, rng, sliver, taper

MOSS = "#7f9152"

J = dict(
    neck=(206, 596), head=(170, 404), body=(310, 640), tail=(452, 590),
    sh_near=(196, 640), hip_near=(410, 628), sh_far=(236, 640), hip_far=(384, 640),
)

LEGS = {
    # name: (joints top -> hoof, widths per segment (top, bottom), colour)
    "leg_front_far": ([(236, 640), (232, 768), (222, 862), (226, 938)], [(64, 26), (22, 16), (16, 13)], INK),
    "leg_hind_far": ([(384, 630), (402, 760), (436, 834), (420, 938)], [(96, 34), (28, 18), (16, 13)], INK),
    "leg_front_near": ([(192, 636), (182, 770), (192, 868), (186, 944)], [(78, 30), (26, 18), (18, 14)], None),
    "leg_hind_near": ([(424, 620), (442, 766), (472, 840), (456, 946)], [(120, 38), (32, 20), (18, 14)], None),
}


def leg_part(p, a, b, w1, w2, bend, color, cap=False):
    """One leg segment with a curved shadow; the top segment gets a rounded shoulder or haunch cap."""
    line = chain([a, mid(a, b, bend), b])
    polys = [swell(line, [w1, w1 * (0.9 if cap else 1), (w1 + w2) / 2, w2])]
    if cap:
        polys.append(oval(a[0], a[1], w1 * 0.5, w1 * 0.42, 16))
    else:
        polys.append(knob(*a, w1 * 0.62, 8))
    edge = offset(line, SHADOW, max(w1, w2) * 0.16)
    marks = edge_gouges(edge, SHADOW, 3 if cap else 2, 4, 12 if cap else 7, max(3, w2 * 0.2))
    if cap:
        marks.append((gouge((a[0] - w1 * 0.3, a[1] - w1 * 0.2), (a[0], a[1] - w1 * 0.36),
                            (a[0] + w1 * 0.3, a[1] - w1 * 0.25), 4), PAPER))
    p.part(polys, curve_shade(edge, SHADOW), marks, color=color, sw=4)


def leg(p, name, joints, widths, color):
    names = ("upper", "lower", "cannon")
    for i, ((a, b), (w1, w2)) in enumerate(zip(zip(joints, joints[1:]), widths)):
        with p.group(f"{name}_{names[i]}", a):
            leg_part(p, a, b, w1, w2, (-6, 4, -2)[i], color, cap=i == 0)
    hoof(p, f"{name}_hoof", (joints[-1][0], joints[-1][1] + 4), size=14, color=INK)


def hanging_moss(p, spots):
    """Strands of moss hanging from (x, y, length, width, sway)."""
    for x, y, ln, w, sw in spots:
        strands = [taper([(x + dx, y), (x + dx + sw * ln * 0.5, y + ln * k * 0.5), (x + dx + sw * ln, y + ln * k)],
                         w * 0.8, 1.5) for dx, k in ((-w * 0.4, 1.0), (w * 0.4, 0.7))]
        p.part(strands, marks=[(sliver(x, y + 4, math.pi / 2, ln * 0.5, 3), INK)], color=MOSS, sw=3)


def torso(p):
    with p.group("body", J["body"]):
        hull = [(168, 590), (214, 548), (280, 556), (350, 562), (420, 556), (462, 576), (480, 620), (470, 670),
                (430, 690), (370, 686), (310, 676), (250, 690), (200, 700), (166, 668), (156, 626)]
        ribs = [(gouge((260 + i * 26, 610), (270 + i * 26, 640), (262 + i * 26, 670), 4), INK) for i in range(4)]
        shoulder = [(gouge((186, 600), (214, 630), (210, 676), 6), PAPER), (gouge((396, 590), (428, 620), (430, 670),
                                                                                  6), PAPER)]
        hair = grain(chain([(200, 590), (320, 580), (450, 600)]), 30, n=4, color=INK, width=3)
        body(p, hull, [(440, 580), (460, 660), (380, 712), (200, 706)], color=MOSS, count=8, lmin=8, lmax=18, w=5,
             extra=ribs + shoulder + hair)
        mat = [(206, 552), (260, 538), (330, 548), (400, 540), (446, 560), (430, 580), (400, 572), (370, 586),
               (330, 574), (290, 588), (250, 576), (214, 584)]
        p.part([mat], marks=[(sliver(230 + i * 36, 556 + (i % 2) * 6, 0.05, 26, 3.5), INK) for i in range(6)],
               color=MOSS, sw=3.5)
        hanging_moss(p, [(256, 690, 44, 9, 0.1), (300, 680, 58, 10, -0.1), (346, 684, 36, 8, 0.2)])


def tail(p):
    with p.group("tail", J["tail"]):
        p.part([taper([(452, 586), (478, 594), (486, 620)], 22, 6)], marks=[(sliver(462, 590, 0.6, 18, 4), INK)],
               color=PAPER, sw=4)


def neck(p):
    with p.group("neck", J["neck"]):
        mane = []
        for i in range(6):
            x, y = mid((140, 470), (172, 610), t=i / 5)
            L = rng.uniform(70, 96)
            mane.append(taper([(x + 26, y - 20), (x - 6, y + L * 0.45), (x - 26 + rng.uniform(-8, 8), y + L)], 40, 2))
        p.part(mane, marks=[(sliver(*mid((140, 470), (172, 610), 6, 0, i / 5), 1.75, 40, 3), PAPER) for i in range(6)],
               color=INK, sw=3.5)
        poly = [(146, 424), (196, 400), (214, 460), (244, 540), (260, 600), (230, 640), (170, 640), (156, 560),
                (136, 480)]
        body(p, poly, [(204, 410), (230, 520), (240, 630)], color=MOSS, count=5, lmin=6, lmax=14, w=4,
             extra=grain(chain([(166, 450), (186, 540), (200, 620)]), 36, n=4, color=INK, width=3))



def vines(p, polys):
    """Green bramble vines with thorns, carved and outlined on top of the antler."""
    p.part(polys, color=MOSS, sw=2.5, reg=(2, 2))


def deg(d):
    return math.radians(d)


def antler(p, name, base, beam_pts, tines, w, vine_amp, phase):
    with p.group(name, base):
        beam = chain(beam_pts, 8)
        polys, lines = antler_polys(beam, w, w * 0.32, [(t, deg(a), ln, bd) for t, a, ln, bd in tines])
        polys.append(knob(*base, w * 0.72, 9))
        edge = offset(beam, SHADOW, w * 0.12)
        shade = curve_shade(edge, SHADOW)
        marks = edge_gouges(edge, SHADOW, 6, 5, 12, 4)
        marks += grain(beam, w * 0.5, n=3, color=INK, width=3)
        marks += [(path(taper(ln[1:-3], 3, 1)), INK) for ln in lines]
        burr = [(sliver(base[0] + math.cos(a) * w * 0.4, base[1] + math.sin(a) * w * 0.4, a, w * 0.45, 4), INK)
                for a in (i * 0.9 for i in range(7))]
        p.part(polys, shade, marks + burr, color=PAPER, sw=4.5)
        vine = wavy(point_on(beam, 0.04), point_on(beam, 0.78), vine_amp, 3.2, 44, phase)
        vines(p, bramble(vine, 10, 14, 17))
        swag = wavy(point_on(lines[1], 0.55), point_on(lines[2], 0.5), 8, 1.0, 16, phase)
        swag = [(x, y + 22 * math.sin(math.pi * i / (len(swag) - 1))) for i, (x, y) in enumerate(swag)]
        vines(p, bramble(swag, 8, 7, 13))
        for t, ang in ((0.2, -40),):
            x, y = point_on(beam, t)
            lf = leaf(x, y, 22, 12, deg(ang))
            p.part([lf], marks=[(sliver(x, y, deg(ang), 16, 2.5), INK)], color=MOSS, sw=3)
        hanging_moss(p, [(base[0] + 4, base[1] - 6, 34, 9, 0.1), (*point_on(beam, 0.3), 28, 7, -0.1)])


def far_antler(p):
    base = (196, 350)
    beam = [base, (262, 318), (338, 262), (408, 182), (452, 74)]
    tines = [(0.08, 262, 96, 0.12), (0.22, 288, 118, -0.12), (0.38, 300, 116, 0.14), (0.52, 250, 92, 0.1),
             (0.66, 312, 96, -0.12), (0.80, 262, 78, 0.14), (0.92, 330, 58, -0.15)]
    antler(p, "antler_far", base, beam, tines, 38, 10, 0.8)


def near_antler(p):
    base = (164, 356)
    beam = [base, (112, 318), (66, 248), (44, 160), (62, 58)]
    tines = [(0.06, 214, 92, -0.18), (0.20, 248, 120, 0.12), (0.36, 270, 118, -0.12), (0.50, 226, 84, -0.15),
             (0.64, 290, 98, 0.14), (0.80, 232, 70, -0.15), (0.93, 296, 56, 0.15)]
    antler(p, "antler_near", base, beam, tines, 42, 11, 0.0)


def head(p):
    with p.group("head", J["head"]):
        far_antler(p)
        skull = [(196, 360), (214, 392), (206, 430), (170, 452), (120, 470), (76, 486), (50, 478), (44, 456),
                 (70, 430), (110, 394), (150, 362)]
        nose = [(path([(44, 456), (58, 452), (66, 470), (52, 480)]), INK)]
        mouth = [(path(taper([(54, 478), (80, 482), (100, 476)], 4, 1.5)), INK)]
        cheek = [(gouge((150, 400), (180, 420), (186, 446), 5), PAPER), (gouge((90, 430), (120, 420), (150, 410), 4),
                                                                         PAPER)]
        brow = [(path(taper([(104, 392), (126, 386), (150, 390)], 7, 2)), INK)]
        body(p, skull, [(206, 380), (196, 440), (120, 470), (60, 486)], color=MOSS, count=4, lmin=6, lmax=12, w=4,
             extra=nose + mouth + cheek + brow)
        p.fill(path(knob(126, 402, 9, 7, 0.3)), INK)
        p.eye(126, 402, 6)
        with p.group("ear", (200, 372)):
            ear = [(196, 364), (246, 330), (262, 336), (236, 372), (206, 388)]
            body(p, ear, [(254, 334), (220, 384)], color=MOSS, count=2, lmin=5, lmax=10, w=4,
                 extra=[(gouge((206, 372), (226, 356), (248, 340), 5), INK)])
        near_antler(p)


def build():
    p = RimPrint(MOSS, w=512, h=1024, seed=171, zoom=1.0, shift=(10, 0))
    with p.group("ground", (256, 960)):
        ground(p, 40, 490, 950)
    for name in ("leg_front_far", "leg_hind_far"):
        leg(p, name, *LEGS[name])
    tail(p)
    torso(p)
    neck(p)
    for name in ("leg_hind_near", "leg_front_near"):
        leg(p, name, *LEGS[name])
    head(p)
    return p


if __name__ == "__main__":
    build().save("thorn_stag")
