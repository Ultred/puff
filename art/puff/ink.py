"""Palette and brush primitives for Puff's parts. Design numbers are at 2x; U converts them to logic px on output."""
import math
import random

U = 0.5
INK_W = 6.0  # 3.0 logic px drawn; every part is only ever shown at 0.75-1.0 of its drawn size
TAU = math.tau

PAL = {
    "ink": "#4A2412",
    "body": "#FCC220",
    "body_shade": "#EBA41D",
    "body_deep": "#D4861A",
    "rim": "#FFE9A6",
    "belly": "#FDDB7C",
    "spot": "#E3911A",
    "fin": "#F98A14",
    "fin_shade": "#DC690F",
    "spike": "#FCE08E",
    "spike_shade": "#EFBC50",
    "eye": "#FFF5DD",
    "eye_shade": "#EDDCB6",
    "mouth": "#9A2E1A",
    "tongue": "#EC6F5A",
    "tooth": "#FFF8EA",
    "blush": "#F2873A",
    "flame": "#F2581E",
}

# Skins recolour only the body family; ink, eyes, mouth and tooth stay the same on every skin.
SKINS = {
    "mega": {"body": "#FFCF2E", "body_shade": "#F0A815", "body_deep": "#CF8410", "rim": "#FFF6C9", "belly": "#FFE99A",
             "spot": "#DE9A12", "fin": "#F7B21E", "fin_shade": "#D58A12", "spike": "#FFF1B5", "spike_shade": "#F5C844", "blush": "#F5A23A"},
    "rage": {"body": "#EE6A48", "body_shade": "#D85238", "body_deep": "#B63C2A", "rim": "#FFB59C", "belly": "#F6977A",
             "spot": "#BF4128", "fin": "#E1512E", "fin_shade": "#B73B22", "spike": "#F7B39A", "spike_shade": "#E08466", "blush": "#C8382A"},
}

_bbox: list = []


def wob(seed: str, n: int = 4):
    rnd = random.Random(seed)
    terms = [(k, rnd.uniform(0.4, 1.0) / k, rnd.uniform(0, TAU)) for k in range(2, 2 + n)]
    norm = sum(t[1] for t in terms)
    return lambda x: sum(a * math.sin(k * x + p) for k, a, p in terms) / norm


def f(p) -> str:
    return f"{p[0] * U:.2f},{p[1] * U:.2f}".replace(".00", "")


def path(pts, closed=True, track=True) -> str:
    if track:
        _bbox.extend(pts)
    n = len(pts)
    d = f"M{f(pts[0])}"
    for i in range(n if closed else n - 1):
        p0 = pts[(i - 1) % n] if (closed or i > 0) else pts[0]
        p1, p2 = pts[i], pts[(i + 1) % n]
        p3 = pts[(i + 2) % n] if (closed or i + 2 < n) else pts[-1]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        d += f"C{f(c1)} {f(c2)} {f(p2)}"
    return d + ("Z" if closed else "")


def normals(pts, closed):
    n = len(pts)
    out = []
    for i in range(n):
        a = pts[(i - 1) % n] if closed else pts[max(i - 1, 0)]
        b = pts[(i + 1) % n] if closed else pts[min(i + 1, n - 1)]
        tx, ty = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(tx, ty) or 1.0
        out.append((-ty / ln, tx / ln))
    return out


def ink_ring(pts, seed, w=INK_W, color=None) -> str:
    """Closed outline as a filled ribbon whose width breathes a little, like a brush line."""
    nz = wob(seed + "w", 4)
    n = len(pts)
    outer, inner = [], []
    for i, (p, nn) in enumerate(zip(pts, normals(pts, True))):
        hw = w * (1 + 0.14 * nz(TAU * i / n)) / 2
        outer.append((p[0] + nn[0] * hw, p[1] + nn[1] * hw))
        inner.append((p[0] - nn[0] * hw, p[1] - nn[1] * hw))
    col = color or PAL["ink"]
    # The stroke underneath fills any gap the ribbon leaves where it folds over itself in a tight curve.
    base = f'<path fill="none" stroke="{col}" stroke-width="{w * 0.86 * U:.2f}" stroke-linejoin="round" d="{path(pts, track=False)}"/>'
    return base + f'<path fill="{col}" d="{path(outer)}{path(inner[::-1])}"/>'


def smooth(x):
    return x * x * (3 - 2 * x)


def swept(pts, widths, seed="", caps=(True, True)):
    """Outline polygon of a thick stroke along pts with per-point widths and round caps."""
    nz = wob(seed + "sw", 3)
    n = len(pts)
    nrm = normals(pts, False)
    hws = [w * (1 + 0.08 * nz(TAU * i / n)) / 2 for i, w in enumerate(widths)]
    left = [(p[0] + nn[0] * h, p[1] + nn[1] * h) for p, nn, h in zip(pts, nrm, hws)]
    right = [(p[0] - nn[0] * h, p[1] - nn[1] * h) for p, nn, h in zip(pts, nrm, hws)]

    def cap(p, nn, hw, start):
        th = math.atan2(nn[1], nn[0]) + (math.pi if start else 0)
        return [(p[0] + hw * math.cos(th - k * math.pi / 6), p[1] + hw * math.sin(th - k * math.pi / 6)) for k in range(1, 6)]

    end = cap(pts[-1], nrm[-1], hws[-1], False) if caps[1] else []
    start = cap(pts[0], nrm[0], hws[0], True) if caps[0] else []
    return left + end + right[::-1] + start


def ink_line(pts, seed, w=INK_W, taper=(0.35, 0.35), color=None, opacity=None) -> str:
    """Open stroke with tapered ends and round caps."""
    n = len(pts)
    widths = []
    for i in range(n):
        u = i / (n - 1)
        t = 1.0
        if taper[0]:
            t = min(t, taper[0] + (1 - taper[0]) * smooth(min(1.0, u / 0.3)))
        if taper[1]:
            t = min(t, taper[1] + (1 - taper[1]) * smooth(min(1.0, (1 - u) / 0.3)))
        widths.append(w * t)
    op = f' opacity="{opacity}"' if opacity is not None else ""
    return f'<path fill="{color or PAL["ink"]}"{op} d="{path(swept(pts, widths, seed + "l"))}"/>'


def fill(pts, color, opacity=None, track=True) -> str:
    op = f' opacity="{opacity}"' if opacity is not None else ""
    return f'<path fill="{color}"{op} d="{path(pts, track=track)}"/>'


def ell(cx, cy, rx, ry, seed, n=48, amp=0.012, t0=0.0, t1=TAU, closed=True):
    nz = wob(seed)
    m = n if closed else n + 1
    out = []
    for i in range(m):
        t = t0 + (t1 - t0) * i / n
        k = 1 + amp * nz(t)
        out.append((cx + rx * math.cos(t) * k, cy + ry * math.sin(t) * k))
    return out


def lip(x0, y0, x1, y1, sag, n=16):
    return [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n + sag * math.sin(math.pi * i / n)) for i in range(n + 1)]


def scaled(pts, g, dx=0.0, dy=0.0):
    return [(x * g + dx, y * g + dy) for x, y in pts]


def rot(pts, deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return [(x * c - y * s, x * s + y * c) for x, y in pts]


def clip(pid, name, pts, inner) -> str:
    cid = f"{pid}-{name}"
    return f'<clipPath id="{cid}"><path d="{path(pts)}"/></clipPath><g clip-path="url(#{cid})">{inner}</g>'


def crescent(cx, cy, rx, ry, seed, color, opacity=None, amp=0.02) -> str:
    """Region outside an offset ellipse; clipped to a shape it reads as a cel band on the side away from the offset."""
    big = [(-400, -400), (400, -400), (400, 400), (-400, 400)]
    op = f' opacity="{opacity}"' if opacity is not None else ""
    d = f"M{f(big[0])}L{f(big[1])}L{f(big[2])}L{f(big[3])}Z" + path(ell(cx, cy, rx, ry, seed, amp=amp), track=False)
    return f'<path fill="{color}" fill-rule="evenodd"{op} d="{d}"/>'


def dab(cx, cy, length, width, angle, seed, color, opacity=None) -> str:
    """A hand-placed brush dab: a lopsided leaf shape, fat at one end."""
    nz = wob(seed, 3)
    pts = []
    for i in range(24):
        t = TAU * i / 24
        k = 1 + 0.18 * nz(t)
        x = length / 2 * math.cos(t) * k
        y = width / 2 * math.sin(t) * k * (0.75 + 0.25 * math.cos(t))
        pts.append((x, y))
    return fill([(cx + x, cy + y) for x, y in rot(pts, angle)], color, opacity, track=False)


def paint(a, b, seed, light_dabs=3, dark_dabs=4, cx=0.0, cy=0.0) -> str:
    """Painted look without blur: two cel tones on the far side, brush dabs along the terminator, a soft rim light."""
    rnd = random.Random(seed + "paint")
    sh, dp, rim = PAL["body_shade"], PAL["body_deep"], PAL["rim"]
    out = crescent(cx - 0.1 * a, cy - 0.13 * b, 1.0 * a, 0.99 * b, seed + "c1", sh, amp=0.035)
    out += crescent(cx - 0.035 * a, cy - 0.045 * b, 1.0 * a, 1.0 * b, seed + "c2", dp, amp=0.03)
    for i in range(dark_dabs):
        th = rnd.uniform(0.0, 1.9)
        rr = rnd.uniform(0.78, 0.86)
        out += dab(cx + a * rr * math.cos(th), cy + b * rr * math.sin(th), rnd.uniform(0.18, 0.3) * a, rnd.uniform(0.06, 0.09) * b,
                   math.degrees(th) + 90 + rnd.uniform(-15, 15), f"{seed}dd{i}", sh)
    out += crescent(cx + 0.07 * a, cy + 0.09 * b, 1.0 * a, 1.0 * b, seed + "r1", rim, 0.35, amp=0.03)
    out += crescent(cx + 0.035 * a, cy + 0.045 * b, 1.0 * a, 1.0 * b, seed + "r2", rim, 0.55, amp=0.03)
    for i in range(light_dabs):
        th = rnd.uniform(3.6, 4.5)
        rr = rnd.uniform(0.55, 0.72)
        out += dab(cx + a * rr * math.cos(th), cy + b * rr * math.sin(th), rnd.uniform(0.12, 0.2) * a, rnd.uniform(0.05, 0.07) * b,
                   math.degrees(th) + 90 + rnd.uniform(-20, 20), f"{seed}ld{i}", rim, 0.6)
    return out
