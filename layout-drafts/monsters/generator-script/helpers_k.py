"""Helpers for the seated kings: the pale thane and the toll king (linocut v2, 2x2).

Shapes for angular plate armour (segments with seams and rivets, layered pauldrons, faulds),
jagged ice shards and icicles for a frozen throne, coins and chain links for the toll theme.
"""
import math

from helpers_d import body, gouge, sinew
from helpers_h import mid, rivet
from style import INK, PAPER, knob, path, rng, sliver


# ---------------------------------------------------------------- geometry (pure)

def unit(a, b):
    """Length, unit tangent and unit normal of the segment a-b."""
    L = math.dist(a, b) or 1
    tx, ty = (b[0] - a[0]) / L, (b[1] - a[1]) / L
    return L, (tx, ty), (-ty, tx)


def shard(base, tip, w, kink=0.3):
    """A jagged ice shard standing on base, pointing at tip, w wide at its foot."""
    L, (tx, ty), (nx, ny) = unit(base, tip)
    k = rng.uniform(-kink, kink) * w
    return [(base[0] + nx * w / 2, base[1] + ny * w / 2),
            (base[0] + tx * L * 0.55 + nx * (w * 0.32 + k), base[1] + ty * L * 0.55 + ny * (w * 0.32 + k)),
            tip,
            (base[0] + tx * L * 0.4 - nx * (w * 0.36 - k), base[1] + ty * L * 0.4 - ny * (w * 0.36 - k)),
            (base[0] - nx * w / 2, base[1] - ny * w / 2)]


def icicles(a, b, n, length, w=None):
    """Pointed icicles hanging below the line a-b, each a triangle of uneven length."""
    w = w or math.dist(a, b) / n * 0.9
    out = []
    for i in range(n):
        x, y = mid(a, b, t=(i + 0.5) / n)
        L = length * rng.uniform(0.45, 1.1)
        out.append([(x - w / 2, y - 4), (x + w / 2, y - 4), (x + rng.uniform(-0.15, 0.15) * w, y + L)])
    return out


def lames(a, b, n, depth, w, droop=0.25):
    """n overlapping armour bands (pauldron or fauld lames) stacked from the line a-b along `depth`."""
    L, (tx, ty), (nx, ny) = unit(a, b)
    if ny < 0:
        nx, ny = -nx, -ny
    out = []
    for i in range(n):
        o = i * depth
        ax, ay = a[0] + nx * o, a[1] + ny * o
        bx, by = b[0] + nx * o, b[1] + ny * o
        sag = L * droop
        top = [(ax, ay), (ax + tx * L * 0.5 + nx * sag * 0.4, ay + ty * L * 0.5 + ny * sag * 0.4), (bx, by)]
        low = [(bx + nx * w, by + ny * w), (ax + tx * L * 0.5 + nx * (w + sag), ay + ty * L * 0.5 + ny * (w + sag)),
               (ax + nx * w, ay + ny * w)]
        out.append(top + low)
    return out


def links(a, b, n, r):
    """Chain links along a-b, alternating face-on rings and edge-on bars."""
    L, (tx, ty), (nx, ny) = unit(a, b)
    out = []
    for i in range(n):
        x, y = mid(a, b, t=(i + 0.5) / n)
        if i % 2 == 0:
            out.append([(x + tx * r * 1.3 * math.cos(q) + nx * r * 0.8 * math.sin(q),
                         y + ty * r * 1.3 * math.cos(q) + ny * r * 0.8 * math.sin(q))
                        for q in (k * math.pi / 4 for k in range(8))])
        else:
            out.append([(x - tx * r * 1.4 + nx * r * 0.3, y - ty * r * 1.4 + ny * r * 0.3),
                        (x + tx * r * 1.4 + nx * r * 0.3, y + ty * r * 1.4 + ny * r * 0.3),
                        (x + tx * r * 1.4 - nx * r * 0.3, y + ty * r * 1.4 - ny * r * 0.3),
                        (x - tx * r * 1.4 - nx * r * 0.3, y - ty * r * 1.4 - ny * r * 0.3)])
    return out


def sag_line(a, b, sag, n=9):
    """Points along a chain hanging between a and b, sagging `sag` pixels in the middle."""
    return [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + sag * 4 * t * (1 - t))
            for t in (i / (n - 1) for i in range(n))]


# ---------------------------------------------------------------- marks (pure)

def seam(a, b, t, w, width=4):
    """An ink seam across a segment at t, slightly curved, as a mark."""
    L, (tx, ty), (nx, ny) = unit(a, b)
    x, y = mid(a, b, t=t)
    p0 = (x + nx * w / 2, y + ny * w / 2)
    p1 = (x - nx * w / 2, y - ny * w / 2)
    c = (x + tx * w * 0.18, y + ty * w * 0.18)
    return (gouge(p0, c, p1, width), INK)


def frost(cx, cy, rx, ry, n, color=PAPER):
    """Frost crystals: tiny crossed cream cuts scattered in an ellipse."""
    marks = []
    for _ in range(n):
        u, v = rng.uniform(-1, 1), rng.uniform(-1, 1)
        if u * u + v * v > 1:
            continue
        x, y, a = cx + u * rx, cy + v * ry, rng.uniform(0, math.pi)
        for k in range(3):
            marks.append((sliver(x, y, a + k * math.pi / 3, rng.uniform(6, 10), 3), color))
            marks.append((sliver(x, y, a + k * math.pi / 3 + math.pi, rng.uniform(6, 10), 3), color))
    return marks


def coin_marks(x, y, r):
    """Ink rim, a struck sigil and a cream glint on a coin."""
    return [(path([(x + r * 0.78 * math.cos(q), y + r * 0.78 * math.sin(q)) for q in
                   (k * math.pi / 5 for k in range(10))]) + path(
        [(x + r * 0.6 * math.cos(-q), y + r * 0.6 * math.sin(-q)) for q in (k * math.pi / 5 for k in range(10))]), INK),
            (path(knob(x + r * 0.05, y + r * 0.05, r * 0.28, 4, 0.78)), INK),
            (sliver(x - r * 0.5, y - r * 0.3, -0.9, r * 0.6, r * 0.25), PAPER)]


# ---------------------------------------------------------------- parts

def armour(p, a, b, w1, w2, color, seams=(0.3, 0.68), bulge=1.08, extra=(), frac=0.2):
    """An armoured limb segment: a plate with seams across it and a rivet beside each seam."""
    marks = [seam(a, b, t, (w1 + (w2 - w1) * t) * 1.1) for t in seams]
    _, _, (nx, ny) = unit(a, b)
    for t in seams:
        x, y = mid(a, b, t=t + 0.07)
        w = (w1 + (w2 - w1) * t) * 0.3
        marks += rivet(x - abs(nx) * w, y - abs(ny) * w, 4)
    wm = max(w1, w2) * bulge
    sinew(p, [a, mid(a, b), b], [w1, wm, (wm + w2) / 2, w2], color=color, frac=frac, extra=list(extra) + marks,
          lmin=8, lmax=18)


def cap(p, at, r, color):
    """A couter or poleyn: a faceted round joint plate with a ridge and a rivet."""
    x, y = at
    marks = [(gouge((x - r * 0.8, y + r * 0.1), (x, y - r * 0.55), (x + r * 0.8, y + r * 0.1), 4), INK)]
    marks += rivet(x - r * 0.2, y + r * 0.3, 4)
    body(p, knob(x, y, r, 8, 0.2), [(x + r * 0.2, y - r), (x + r * 0.7, y), (x, y + r)], color=color,
         count=2, lmin=5, lmax=10, w=4, extra=marks)


def pauldron(p, a, b, n, depth, w, color, extra=()):
    """A shoulder guard of n overlapping lames, the top one carrying a rivet row."""
    polys = lames(a, b, n, depth, w)
    marks = []
    for i in range(1, n):
        q = polys[i]
        marks.append((path([q[0], q[1], q[2], (q[2][0], q[2][1] + 6), (q[1][0], q[1][1] + 6),
                            (q[0][0], q[0][1] + 6)]), INK))
    for t in (0.25, 0.5, 0.75):
        x, y = mid(a, b, t=t)
        marks += rivet(x, y + w * 0.4 + depth * 0.2, 4)
    xs = [q[0] for poly in polys for q in poly]
    ys = [q[1] for poly in polys for q in poly]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    body(p, polys, [(x0 + (x1 - x0) * 0.7, y0 - 6), (x0 + (x1 - x0) * 0.78, (y0 + y1) / 2), (x0 + (x1 - x0) * 0.5, y1 + 8)],
         color=color, count=4, lmin=8, lmax=16, w=5, extra=marks + list(extra))


def coin(p, x, y, r, color):
    """A loose gold coin as its own carved part."""
    p.part([knob(x, y, r, 10, 0.1)], marks=coin_marks(x, y, r), color=color, sw=3)


def coin_chain(p, a, b, sag, n, r, color=PAPER, medallions=(), med_color=None):
    """A sagging chain of links from a to b, with coin medallions hung at fractions along it."""
    pts = sag_line(a, b, sag, n + 1)
    polys = [q for s, e in zip(pts, pts[1:]) for q in links(s, e, 1, r)]
    alt = [q for s, e in zip(pts, pts[1:]) for q in links(s, e, 2, r)[1:]]
    p.part(polys + alt, color=color, sw=3)
    for t, rr in medallions:
        x, y = pts[min(len(pts) - 1, int(t * (len(pts) - 1)))]
        coin(p, x, y + rr * 0.9, rr, med_color)


__all__ = ["shard", "icicles", "lames", "links", "sag_line", "seam", "frost", "coin_marks", "armour", "cap",
           "pauldron", "coin", "coin_chain", "unit"]
