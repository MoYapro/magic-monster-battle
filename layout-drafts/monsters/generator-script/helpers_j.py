"""Linocut helpers for the thorn stag, the plague toad and the tadpole.

- Shapes: ovals, lily pads with a notch, forked antler tines, bramble vines with thorns.
- Marks: spots and warts scattered inside an ellipse, slime drips as polygon pairs.
- `puddle`: a black water ground with ripple cuts, the swamp version of `style.ground`.
"""
import math

from helpers_d import gouge
from helpers_h import ellipse_pts
from style import INK, PAPER, bezier, knob, path, rng, rough, sliver, taper


# ---------------------------------------------------------------- geometry (pure)

def oval(cx, cy, rx, ry, n=20, rot=0.0):
    """A closed ellipse polygon, rotated by rot."""
    c, s = math.cos(rot), math.sin(rot)
    return [(cx + rx * math.cos(a) * c - ry * math.sin(a) * s, cy + rx * math.cos(a) * s + ry * math.sin(a) * c)
            for a in (i * 2 * math.pi / n for i in range(n))]


def lily_pad(cx, cy, rx, ry, notch=0.0, gap=0.35):
    """A flat round leaf seen at an angle, with a wedge cut out towards angle `notch`."""
    pts = [(cx, cy)]
    for i in range(19):
        a = notch + gap / 2 + (2 * math.pi - gap) * i / 18
        pts.append((cx + rx * math.cos(a), cy + ry * math.sin(a)))
    return pts


def fork_line(a, b, bend=0.12):
    """A gently curved polyline from a to b (a tine or branch spine)."""
    (x1, y1), (x2, y2) = a, b
    L = math.hypot(x2 - x1, y2 - y1) or 1
    nx, ny = -(y2 - y1) / L, (x2 - x1) / L
    c = ((x1 + x2) / 2 + nx * L * bend, (y1 + y2) / 2 + ny * L * bend)
    return bezier(a, c, b, 10)


def tine(a, b, w1, w2=2.0, bend=0.12):
    """A tapered, pointed antler tine from a to b."""
    return taper(fork_line(a, b, bend), w1, w2)


def point_on(line, t):
    """The point at share t along a polyline (by index, good enough for evenly sampled curves)."""
    k = t * (len(line) - 1)
    i = min(int(k), len(line) - 2)
    f = k - i
    (x1, y1), (x2, y2) = line[i], line[i + 1]
    return x1 + (x2 - x1) * f, y1 + (y2 - y1) * f


def wavy(a, b, amp, waves, n=30, phase=0.0):
    """A sine-wave polyline from a to b: vines winding around a beam, ripples."""
    (x1, y1), (x2, y2) = a, b
    L = math.hypot(x2 - x1, y2 - y1) or 1
    nx, ny = -(y2 - y1) / L, (x2 - x1) / L
    out = []
    for i in range(n):
        t = i / (n - 1)
        o = math.sin(phase + t * waves * 2 * math.pi) * amp
        out.append((x1 + (x2 - x1) * t + nx * o, y1 + (y2 - y1) * t + ny * o))
    return out


def thorns(line, n, length, w=6, every_side=True):
    """Small hooked thorn triangles along a polyline, alternating sides."""
    out = []
    for i in range(n):
        t = (i + 0.5) / n
        x, y = point_on(line, t)
        x2, y2 = point_on(line, min(1, t + 0.02))
        ang = math.atan2(y2 - y, x2 - x)
        side = (1 if i % 2 else -1) if every_side else -1
        a = ang + side * 1.1
        L = length * rng.uniform(0.75, 1.2)
        tip = (x + math.cos(a) * L + math.cos(ang) * L * 0.4, y + math.sin(a) * L + math.sin(ang) * L * 0.4)
        out.append([(x - math.cos(ang) * w / 2, y - math.sin(ang) * w / 2), tip,
                    (x + math.cos(ang) * w / 2, y + math.sin(ang) * w / 2)])
    return out


def bramble(line, w, n_thorns, thorn_len):
    """A thin vine along a polyline plus thorns: a list of polygons for one part."""
    return [taper(line, w, w * 0.5)] + thorns(line, n_thorns, thorn_len, w * 0.9)


# ---------------------------------------------------------------- marks (pure)

def spots(cx, cy, rx, ry, n, rmin, rmax, color=PAPER, keep=None):
    """Round spots scattered inside an ellipse; `keep(x, y)` can reject spots."""
    out, tries = [], 0
    while len(out) < n and tries < n * 40:
        tries += 1
        u, v = rng.uniform(-1, 1), rng.uniform(-1, 1)
        if u * u + v * v > 1:
            continue
        x, y = cx + u * rx, cy + v * ry
        if keep and not keep(x, y):
            continue
        out.append((path(knob(x, y, rng.uniform(rmin, rmax), 7, rng.uniform(0, 1))), color))
    return out


def warts(cx, cy, rx, ry, n, rmin, rmax, keep=None):
    """Raised warts (ink bump + cream catch-light) scattered inside an ellipse."""
    out, tries = [], 0
    while len(out) < n * 2 and tries < n * 40:
        tries += 1
        u, v = rng.uniform(-1, 1), rng.uniform(-1, 1)
        if u * u + v * v > 1:
            continue
        x, y = cx + u * rx, cy + v * ry
        if keep and not keep(x, y):
            continue
        r = rng.uniform(rmin, rmax)
        out += [(path(knob(x, y, r, 7, rng.uniform(0, 1))), INK),
                (path(knob(x - r * 0.3, y - r * 0.32, r * 0.4, 5, 0.4)), PAPER)]
    return out


def slime(x, y, length, w, sway=0.0):
    """A slime drip: a strand narrowing to a neck and swelling into a hanging drop."""
    pts = [(x + sway * length * t * t + math.sin(t * 6) * w * 0.15, y + length * t) for t in (i / 8 for i in range(9))]
    strand = taper(pts, w, w * 0.38)
    tx, ty = pts[-1]
    drop = oval(tx, ty + w * 0.55, w * 0.62, w * 0.8, 12)
    return [strand, drop]


# ---------------------------------------------------------------- body-part primitives

def puddle(p, cx, cy, rx, ry, ripples=6):
    """A black puddle ground (rim, ink pool, cream ripple arcs and glints)."""
    pool = rough(ellipse_pts(cx, cy, rx, ry, 0, 2 * math.pi, 28)[:-1], amp=3)
    d = path(pool)
    p.rim(d, 14)
    p.fill(d)
    for i in range(ripples):
        rr = 0.35 + 0.6 * (i + rng.uniform(0, 0.6)) / ripples
        a0 = rng.uniform(0.1, 0.5) * math.pi
        a1 = a0 + rng.uniform(0.25, 0.45) * math.pi
        arc = ellipse_pts(cx + rng.uniform(-rx, rx) * 0.15, cy, rx * rr, ry * rr, a0, a1, 10)
        p.fill(path(taper(arc, 4, 0.8)), PAPER)
    for _ in range(int(rx / 30)):
        x = rng.uniform(cx - rx * 0.8, cx + rx * 0.6)
        y = cy + rng.uniform(-ry * 0.5, ry * 0.6)
        p.fill(sliver(x, y, rng.uniform(-0.08, 0.08), rng.uniform(14, 32), 3.5), PAPER)


def ripple_marks(cx, cy, rx, ry, n=3):
    """Cream ripple arcs around something sitting in the water, as marks."""
    out = []
    for i in range(n):
        k = 1 + i * 0.28
        out.append((path(taper(ellipse_pts(cx, cy, rx * k, ry * k, 0.15 * math.pi, 0.85 * math.pi, 12), 4, 0.8)),
                    PAPER))
    return out


def antler_polys(beam, w1, w2, tines):
    """An antler: a tapered main beam (polyline) plus pointed tines branching off it.

    tines: (t, angle, length, bend) with t the share along the beam and angle absolute (radians).
    Returns (polys, tine_lines) so callers can wind vines or cut grain along them.
    """
    polys = [taper(beam, w1, w2)]
    lines = []
    for t, ang, length, bend in tines:
        x, y = point_on(beam, t)
        w = (w1 + (w2 - w1) * t) * 0.85
        tip = (x + math.cos(ang) * length, y + math.sin(ang) * length)
        line = fork_line((x, y), tip, bend)
        polys.append(taper(line, w, 2.0))
        lines.append(line)
    return polys, lines


__all__ = ["oval", "lily_pad", "fork_line", "tine", "point_on", "wavy", "thorns", "bramble", "spots", "warts",
           "slime", "puddle", "ripple_marks", "gouge", "antler_polys"]
