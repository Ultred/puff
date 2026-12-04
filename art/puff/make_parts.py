"""Builds Puff's vector rig parts, palette, layout and preview. Usage: python art/puff/make_parts.py

Design numbers below are written at 2x and multiplied by U on output, so every SVG is in logic px
(1 unit = 1 px of the 960x540 grid) and imports into Godot at scale 3.
"""
import json
import math
import random
from pathlib import Path

HERE = Path(__file__).parent
PARTS = HERE / "parts"
U = 0.5
INK_W = 6.0  # 3.0 logic px drawn; every part is only ever shown at 0.75-1.0 of its drawn size
TAU = math.tau

PAL = {
    "ink": "#4A2412",
    "body": "#FCC220",
    "body_shade": "#E9A11B",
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
}

BODY_KEYS = [(36, 0.0), (50, 0.4), (66, 0.72), (88, 0.9), (116, 1.0)]  # (R at 2x, roundness)
SIZE_KEYS = {"lg": 1.0, "md": 0.75, "sm": 0.5625}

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


def _normals(pts, closed):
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
    for i, (p, nn) in enumerate(zip(pts, _normals(pts, True))):
        hw = w * (1 + 0.14 * nz(TAU * i / n)) / 2
        outer.append((p[0] + nn[0] * hw, p[1] + nn[1] * hw))
        inner.append((p[0] - nn[0] * hw, p[1] - nn[1] * hw))
    col = color or PAL["ink"]
    # The stroke underneath fills any gap the ribbon leaves where it folds over itself in a tight curve.
    base = f'<path fill="none" stroke="{col}" stroke-width="{w * 0.86 * U:.2f}" stroke-linejoin="round" d="{path(pts, track=False)}"/>'
    return base + f'<path fill="{col}" d="{path(outer)}{path(inner[::-1])}"/>'


def ink_line(pts, seed, w=INK_W, taper=(0.35, 0.35), color=None, opacity=None) -> str:
    """Open stroke with tapered ends and round caps."""
    nz = wob(seed + "l", 3)
    n = len(pts)
    left, right, hws = [], [], []
    for i, (p, nn) in enumerate(zip(pts, _normals(pts, False))):
        u = i / (n - 1)
        t = 1.0
        if taper[0]:
            t = min(t, taper[0] + (1 - taper[0]) * _smooth(min(1.0, u / 0.3)))
        if taper[1]:
            t = min(t, taper[1] + (1 - taper[1]) * _smooth(min(1.0, (1 - u) / 0.3)))
        hw = w * t * (1 + 0.1 * nz(TAU * u)) / 2
        hws.append(hw)
        left.append((p[0] + nn[0] * hw, p[1] + nn[1] * hw))
        right.append((p[0] - nn[0] * hw, p[1] - nn[1] * hw))
    nrm = _normals(pts, False)

    def cap(p, nn, hw, start):
        th = math.atan2(nn[1], nn[0]) + (math.pi if start else 0)
        return [(p[0] + hw * math.cos(th - k * math.pi / 6), p[1] + hw * math.sin(th - k * math.pi / 6)) for k in range(1, 6)]

    poly = left + cap(pts[-1], nrm[-1], hws[-1], False) + right[::-1] + cap(pts[0], nrm[0], hws[0], True)
    op = f' opacity="{opacity}"' if opacity is not None else ""
    return f'<path fill="{color or PAL["ink"]}"{op} d="{path(poly)}"/>'


def _smooth(x):
    return x * x * (3 - 2 * x)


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


def crescent(cx, cy, rx, ry, seed, color, opacity=None) -> str:
    """Region outside an offset ellipse: clipped to a shape it reads as a soft shade on the far side from the light."""
    big = [(-400, -400), (400, -400), (400, 400), (-400, 400)]
    op = f' opacity="{opacity}"' if opacity is not None else ""
    d = f"M{f(big[0])}L{f(big[1])}L{f(big[2])}L{f(big[3])}Z" + path(ell(cx, cy, rx, ry, seed, amp=0.02), track=False)
    return f'<path fill="{color}" fill-rule="evenodd"{op} d="{d}"/>'


# ---------- parts ----------

def body(R, t, pid):
    a = R * (1 + 0.26 * (1 - t))
    b = R * (1 - 0.2 * (1 - t))
    pinch = 0.55 * (1 - t) ** 1.1
    nz = wob(pid)
    pts = []
    n = 84
    for i in range(n):
        th = TAU * i / n
        c, s = math.cos(th), math.sin(th)
        x, y = a * c, b * s
        if c < 0:
            y *= 1 - pinch * (-c) ** 2.2
            x *= 1 + 0.05 * (1 - t) * (-c) ** 3
        m = 1 + 0.012 * nz(th)
        pts.append((x * m, y * m))
    rnd = random.Random(pid + "dabs")
    dabs = ""
    for i in range(14):
        ang = rnd.uniform(0, TAU)
        rr = rnd.uniform(0.25, 0.78)
        cx, cy = a * rr * math.cos(ang), b * rr * math.sin(ang)
        ln = R * rnd.uniform(0.08, 0.14)
        tang = ang + math.pi / 2 + rnd.uniform(-0.4, 0.4)
        dx, dy = math.cos(tang) * ln / 2, math.sin(tang) * ln / 2
        light = cx + cy < -0.2 * R
        col = PAL["belly"] if light else PAL["body_shade"]
        dabs += ink_line([(cx - dx, cy - dy), (cx, cy + 0.6), (cx + dx, cy + dy)], f"{pid}d{i}", w=5, taper=(0.3, 0.3), color=col, opacity=0.3 if light else 0.22)
    inner = (
        fill(pts, PAL["body"], track=False)
        + fill(ell(0.14 * a, 0.62 * b, 0.92 * a, 0.55 * b, pid + "belly", amp=0.03), PAL["belly"], track=False)
        + dabs
        + crescent(-0.15 * a, -0.2 * b, 1.02 * a, 1.0 * b, pid + "s2", PAL["body_shade"], 0.45)
        + crescent(-0.07 * a, -0.09 * b, 1.0 * a, 0.98 * b, pid + "s1", PAL["body_shade"], 0.8)
    )
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid), (a, b)


def eye_circle(r, seed, n=56):
    return ell(0, 0, r, r, seed, n=n, amp=0.012)


def eye_white(g, pid):
    r = 30 * g
    pts = eye_circle(r, "eye")
    inner = fill(pts, PAL["eye"], track=False) + crescent(-0.14 * r, -0.16 * r, r, r, pid, PAL["eye_shade"], 0.9)
    return clip(pid, "c", pts, inner) + ink_ring(pts, "eye")


def lid(g, frac, pid):
    r = 30 * g
    nz = wob("eye")
    if frac >= 1:
        pts = eye_circle(r, "eye")
        lash = lip(-0.82 * r, 0.02 * r, 0.82 * r, -0.04 * r, 0.22 * r)
        inner = fill(pts, PAL["body"], track=False) + crescent(-0.1 * r, -0.3 * r, r, r, pid, PAL["body_shade"], 0.6)
        return clip(pid, "c", pts, inner) + ink_ring(pts, "eye") + ink_line(lash, pid, taper=(0.4, 0.4))
    bow = 0.15 * r

    def edge(x):
        return -r + 2 * r * frac + bow * (1 - (x / r) ** 2)

    xs = [x / 400 * 2 * r - r for x in range(401)]
    inside = [x for x in xs if x * x + edge(x) ** 2 < (r * 0.995) ** 2]
    xl, xr = inside[0], inside[-1]
    thr, thl = math.atan2(edge(xr), xr), math.atan2(edge(xl), xl)
    while thl > thr:
        thl -= TAU
    arc = []
    for i in range(1, 31):
        th = thr + (thl - thr) * i / 31
        k = r * (1 + 0.012 * nz(th))
        arc.append((k * math.cos(th), k * math.sin(th)))
    ed = [(xl + (xr - xl) * i / 20, edge(xl + (xr - xl) * i / 20)) for i in range(21)]
    pts = ed + arc
    band = [(x, y - 0.22 * r) for x, y in ed]
    inner = fill(pts, PAL["body"], track=False) + fill(ed[::-1] + band, PAL["body_shade"], 0.55, track=False)
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid)


def pupil(pid):
    pts = ell(0, 0, 13, 13, pid, amp=0.02)
    return fill(pts, PAL["ink"]) + fill(ell(-4.5, -5, 4.4, 4.0, pid + "h"), PAL["tooth"])


def brow(kind, g, pid):
    if kind == "arch":
        pts = lip(-22, 5, 22, 3, -10)
    elif kind == "determined":
        pts = lip(-24, -12, 17, 3, -4) + [(20, 6), (22, 10)]
    else:
        pts = lip(-20, 2, 20, 0, -13)
    return ink_line(scaled(pts, g), pid, w=INK_W * 1.35, taper=(0.3, 0.5))


def mouth(kind, g, pid):
    """Pivot (0,0) is the top-lip centre, where the buck tooth hangs."""
    if kind == "grin":
        top = lip(-30, -3, 28, -7, 4)
        bot = lip(28, -7, -30, -3, 36)
        shape = top + bot[1:-1]
        tongue = ell(0, 27, 17, 10, pid + "t")
        groove = lip(1, 23, 2, 31, 0, n=4)
        return _open_mouth(shape, tongue, groove, g, pid, shift=(1, 1))
    if kind == "o":
        shape = ell(0, 15, 11, 15, pid, n=40, amp=0.03)
        tongue = ell(1, 26, 8, 5, pid + "t")
        return _open_mouth(shape, tongue, None, g, pid)
    if kind == "scream":
        top = lip(-24, 0, 22, -2, -3)
        right = [(25, 8), (28, 20), (30, 32)]
        bot = lip(30, 42, -32, 44, 14)
        left = [(-31, 32), (-29, 18), (-26, 7)]
        tongue = ell(-1, 48, 20, 11, pid + "t")
        groove = lip(-1, 42, 0, 52, 0, n=4)
        return _open_mouth(top + right + bot + left, tongue, groove, g, pid, shift=(1, 1.5))
    if kind == "determined":
        line = lip(-26, -1, 24, -7, 7)
        tick = [(21, -10), (25, -7), (27, -2)]
        crease = [(-29, -5), (-27, -1), (-24, 3)]
        s = (1, -3)
        return (ink_line(scaled(line, g, *[v * g for v in s]), pid)
                + ink_line(scaled(tick, g, *[v * g for v in s]), pid + "k", w=INK_W * 0.8)
                + ink_line(scaled(crease, g, *[v * g for v in s]), pid + "c", w=INK_W * 0.8))
    if kind == "tongue":
        line = scaled(lip(-24, -2, 22, -6, 9), g, 1 * g, -5 * g)
        cy = -1 * g
        tg = ell(8 * g, cy, 11 * g, 24 * g, pid + "t", n=24, t0=-0.15, t1=math.pi + 0.15, closed=False)
        tongue = [(x, max(y, cy)) for x, y in tg]
        groove = scaled(lip(8, 6, 8.5, 16, 0, n=4), g)
        return (fill(tongue, PAL["tongue"]) + ink_ring(tongue, pid + "t")
                + ink_line(groove, pid + "g", w=INK_W * 0.5, color=PAL["mouth"]) + ink_line(line, pid))
    if kind == "gulp":
        pk = ell(18 * g, 20 * g, 4.5 * g, 6 * g, pid + "p", n=24)
        return (_cheek(30 * g, 10 * g, 20 * g, pid + "far", blush=True)
                + fill(pk, PAL["mouth"]) + ink_ring(pk, pid + "p", w=INK_W * 0.8)
                + _cheek(-12 * g, 16 * g, 27 * g, pid + "near", blush=True))
    raise ValueError(kind)


def _open_mouth(shape, tongue, groove, g, pid, shift=(0, 0)):
    sx, sy = shift[0] * g, shift[1] * g
    shape = scaled(shape, g, sx, sy)
    inner = fill(shape, PAL["mouth"], track=False) + fill(scaled(tongue, g, sx, sy), PAL["tongue"], track=False)
    if groove:
        inner += ink_line(scaled(groove, g, sx, sy), pid + "g", w=INK_W * 0.5, color=PAL["mouth"])
    return clip(pid, "c", shape, inner) + ink_ring(shape, pid)


def _cheek(cx, cy, r, pid, blush=False, open_top=False):
    pts = ell(cx, cy, r, r, pid, n=40, amp=0.02)
    inner = fill(pts, PAL["body"], track=False) + crescent(cx - 0.18 * r, cy - 0.22 * r, r, r, pid, PAL["body_shade"], 0.25 if open_top else 0.7)
    if blush:
        inner += fill(ell(cx - 0.1 * r, cy + 0.15 * r, 0.6 * r, 0.36 * r, pid + "b"), PAL["blush"], 0.4, track=False)
    out = clip(pid, "c", pts, inner)
    if open_top:
        arc = ell(cx, cy, r, r, pid, n=30, t0=math.radians(75), t1=math.radians(215), closed=False)
        return out + ink_line(arc, pid, taper=(0.25, 0.25))
    return out + ink_ring(pts, pid)


def cheek_bulge(g, pid):
    return _cheek(0, 0, 24 * g, pid, open_top=True)


def tooth(g, pid):
    pts = []
    for i in range(40):
        th = TAU * i / 40
        c, s = math.cos(th), math.sin(th)
        pts.append((9 * g * math.copysign(abs(c) ** 0.5, c), 10 * g + 10.5 * g * math.copysign(abs(s) ** 0.5, s)))
    shade = [(3.5 * g, -1 * g), (10 * g, -1 * g), (10 * g, 22 * g), (3.5 * g, 22 * g)]
    inner = fill(pts, PAL["tooth"], track=False) + fill(shade, PAL["eye_shade"], 0.8, track=False)
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid, w=INK_W * 0.85)


def fan(length, spread, lobes, g, seed):
    L, bw = length * g, 9 * g
    pts = [(0, -bw)]
    n = 48
    for i in range(n + 1):
        u = i / n
        ang = math.radians(180 + spread / 2 - spread * u)
        rr = L * (0.9 + 0.1 * abs(math.sin(math.pi * u * lobes)) ** 0.7)
        pts.append((rr * math.cos(ang), rr * math.sin(ang)))
    pts.append((0, bw))
    ribs = []
    for k in range(1, lobes):
        ang = math.radians(180 + spread / 2 - spread * k / lobes)
        ribs.append([(0.18 * L * math.cos(ang), 0.18 * L * math.sin(ang)), (0.5 * L * math.cos(ang), 0.5 * L * math.sin(ang)), (0.76 * L * math.cos(ang), 0.76 * L * math.sin(ang))])
    return pts, ribs


def fin(kind, g, pid):
    if kind == "front":
        pts, ribs = fan(44, 66, 4, g, pid)
        pts, ribs = rot(pts, -8), [rot(r, -8) for r in ribs]
    elif kind == "back":
        pts, ribs = fan(36, 60, 3, g, pid)
        pts = [(-x, y) for x, y in pts]
        ribs = [[(-x, y) for x, y in r] for r in ribs]
    else:
        pts, ribs = fan(28, 110, 3, g, pid)
        pts, ribs = rot(pts, 65), [rot(r, 65) for r in ribs]
    cy = max(y for _, y in pts)
    lower = [(-200, 3 * g), (200, 3 * g), (200, 200), (-200, 200)] if kind != "dorsal" else [(0, -200), (200, -200), (200, 200), (0, 200)]
    inner = fill(pts, PAL["fin"], track=False) + fill(lower, PAL["fin_shade"], 0.7 if kind == "back" else 0.5, track=False)
    for i, r in enumerate(ribs):
        inner += ink_line(r, f"{pid}r{i}", w=4.8, taper=(0.5, 0.3), color=PAL["fin_shade"])
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid)


def tail(g, pid):
    cx, cy, r = -30 * g, -2 * g, 22 * g
    dp = math.hypot(cx, cy)
    thp = math.atan2(-cy, -cx)
    nz = wob(pid)
    pts = []
    for i in range(64):
        th = TAU * i / 64
        ext = (dp - r + 2 * g) * max(0.0, math.cos(th - thp)) ** 6
        k = (r + ext) * (1 + 0.015 * nz(th))
        pts.append((cx + k * math.cos(th), cy + k * math.sin(th)))
    phi_max = TAU * 1.3
    th_end = math.radians(-55)
    sp = []
    for i in range(41):
        phi = phi_max * i / 40
        rr = (2.5 + 14.5 * i / 40) * g
        th = th_end - (phi_max - phi)
        sp.append((cx + 1.5 * g + rr * math.cos(th), cy + 1 * g + rr * math.sin(th)))
    inner = (fill(pts, PAL["fin"], track=False)
             + crescent(cx - 0.2 * r, cy - 0.25 * r, r * 1.02, r * 1.02, pid, PAL["fin_shade"], 0.6))
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid) + ink_line(sp, pid + "s", taper=(0.3, 0.5))


def spike(kind, pid):
    L, hw, lean = {"erect": (50, 24, 3), "half": (32, 21, 2), "folded": (16, 17, -12)}[kind]
    n = 12
    left = [(-hw + (lean + hw) * i / n + 0.07 * hw * math.sin(math.pi * i / n), 9 - (L + 9) * i / n) for i in range(n + 1)]
    right = [(lean + (hw - lean) * i / n - 0.07 * hw * math.sin(math.pi * i / n), -L + (L + 9) * i / n) for i in range(1, n + 1)]
    base = [(hw * 0.5, 11), (-hw * 0.5, 11)]
    pts = left + right + base
    shade = [(lean * 0.2, 12), (lean, -L - 2), (hw + 4, 12)]
    inner = fill(pts, PAL["spike"], track=False) + fill(shade, PAL["spike_shade"], 0.8, track=False)
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid)


def spot(kind, pid):
    pts = ell(0, 0, 12, 11, pid, amp=0.08) if kind == "a" else ell(0, 0, 9, 6.5, pid, amp=0.1)
    return fill(pts, PAL["spot"])


def blush(pid):
    return fill(ell(0, 0, 18, 10, pid, amp=0.03), PAL["blush"], 0.3) + fill(ell(-1, 0.5, 11, 6, pid + "i", amp=0.03), PAL["blush"], 0.35)


# ---------- output ----------

def write(name, content, note):
    xs = [p[0] * U for p in _bbox]
    ys = [p[1] * U for p in _bbox]
    _bbox.clear()
    x0, y0 = math.floor(min(xs)) - 1, math.floor(min(ys)) - 1
    x1, y1 = math.ceil(max(xs)) + 1, math.ceil(max(ys)) + 1
    w, h = x1 - x0, y1 - y0
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x0} {y0} {w} {h}">\n'
           f'<!-- Puff rig part "{name}": {note}. Pivot = (0,0) here = ({-x0},{-y0}) px from the top-left. 1 unit = 1 logic px; import at scale 3. -->\n'
           f'<g id="{name}">{content}</g>\n</svg>\n')
    (PARTS / f"{name}.svg").write_text(svg, encoding="utf-8")
    return {"file": f"parts/{name}.svg", "size": [w, h], "pivot_px": [-x0, -y0], "offset": [x0, y0], "note": note}, content


def build():
    PARTS.mkdir(exist_ok=True)
    for old in PARTS.glob("*.svg"):
        old.unlink()
    meta, defs = {}, {}

    def add(name, content, note):
        meta[name], defs[name] = write(name, content, note)

    keys = []
    for i, (R, t) in enumerate(BODY_KEYS, 1):
        _bbox.clear()
        content, (a, b) = body(R, t, f"body_k{i}")
        add(f"body_k{i}", content, f"body key {i}, drawn at radius {R * U:g}; pivot = body centre")
        keys.append({"id": f"body_k{i}", "R": R * U, "a": round(a * U, 2), "b": round(b * U, 2), "roundness": t})
    for sk, g in SIZE_KEYS.items():
        add(f"eye_white_{sk}", eye_white(g, f"eye_white_{sk}"), "eye white; pivot = eye centre")
        for frac in (25, 50, 75, 100):
            add(f"lid_{frac}_{sk}", lid(g, frac / 100, f"lid_{frac}_{sk}"), f"upper lid {frac}% closed; pivot = eye centre")
        for kind in ("arch", "determined", "raised"):
            add(f"brow_{kind}_{sk}", brow(kind, g, f"brow_{kind}_{sk}"), "brow; pivot = brow centre; mirror x for the far eye")
        for kind in ("grin", "o", "determined", "gulp", "scream", "tongue"):
            add(f"mouth_{kind}_{sk}", mouth(kind, g, f"mouth_{kind}_{sk}"), "mouth; pivot = top-lip centre (tooth anchor)")
        add(f"tooth_{sk}", tooth(g, f"tooth_{sk}"), "buck tooth; pivot = top centre, at the mouth pivot")
        add(f"cheek_bulge_{sk}", cheek_bulge(g, f"cheek_bulge_{sk}"), "cheek bulge, ink on the lower outer side; pivot = centre; mirror x for the far cheek")
        for kind in ("front", "back", "dorsal"):
            add(f"fin_{kind}_{sk}", fin(kind, g, f"fin_{kind}_{sk}"), "fin; pivot = root where it joins the body")
        add(f"tail_{sk}", tail(g, f"tail_{sk}"), "curled tail; pivot = root where it joins the body")
    for kind in ("erect", "half", "folded"):
        add(f"spike_{kind}", spike(kind, f"spike_{kind}"), "spike pointing up; pivot = base centre (tucked under the body edge)")
    add("pupil", pupil("pupil"), "pupil with highlight, no outline (scales freely); pivot = centre")
    add("spot_a", spot("a", "spot_a"), "body spot, no outline; pivot = centre")
    add("spot_b", spot("b", "spot_b"), "small body spot, no outline; pivot = centre")
    add("blush", blush("blush"), "cheek blush, no outline; pivot = centre")

    layout = {
        "units": "logic px of the 960x540 grid; SVGs import at scale 3, sprites at scale 1/3",
        "outline_logic_px": INK_W * U,
        "body_keys": keys,
        "size_keys": SIZE_KEYS,
        "face_scale": "f = 0.3 + 0.7 * r / 58",
        "attach_scale": "g = 0.5 + 0.5 * r / 58",
        "anchors_note": "each anchor is [u, v] per body key: position = (u * a, v * b) of that key scaled by r / R; lerp between keys by r",
        "anchors": {
            "eye_near": [[0.3, -0.7], [0.30, -0.48], [0.25, -0.36], [0.28, -0.32], [0.30, -0.30]],
            "eye_far": [[0.84, -0.62], [0.79, -0.43], [0.68, -0.33], [0.70, -0.30], [0.72, -0.28]],
            "mouth": [[0.62, 0.02], [0.6, 0.17], [0.52, 0.2], [0.51, 0.24], [0.5, 0.26]],
            "blush_near": [[0.3, -0.12], [0.26, 0.1], [0.16, 0.12], [0.16, 0.12], [0.17, 0.12]],
            "blush_far": [[0.95, -0.14], [0.92, 0.04], [0.86, 0.07], [0.85, 0.07], [0.85, 0.07]],
            "fin_front": [[-0.08, 0.52], [-0.14, 0.45], [-0.24, 0.36], [-0.3, 0.3], [-0.35, 0.25]],
            "fin_back": [[0.3, 0.84], [0.66, 0.66], [0.88, 0.42], [0.94, 0.34], [0.96, 0.3]],
            "fin_dorsal": [[-0.22, -0.82], [-0.22, -0.86], [-0.26, -0.88], [-0.3, -0.9], [-0.3, -0.9]],
            "tail": [[-0.92, -0.04], [-0.92, -0.03], [-0.93, -0.02], [-0.94, 0.0], [-0.95, 0.02]],
        },
        "spots": [[-0.42, -0.42, 1.0, "spot_a"], [-0.12, 0.56, 0.8, "spot_b"], [-0.68, 0.14, 0.6, "spot_a"], [0.02, -0.72, 0.55, "spot_b"]],
        "spot_scale": "0.35 + 0.65 * r / 58",
        "face_offsets_logic_px": {"brow_arch": [1, -21], "brow_determined": [2, -14], "brow_raised": [1, -24], "cheek_near": [-17, 7], "cheek_far": [19, 2]},
        "spikes": {"angles_deg": [-152, -124, -96, -68, -40, -12, 40, 68, 96, 124, 152], "ring_folded": 0.8, "ring_erect": 0.93, "show_from_a": 0.45, "erect_at_a": 0.7},
        "z_order": ["tail", "fin_back", "fin_dorsal", "spikes", "body", "spots", "blush_far", "fin_front", "eye_far (white, pupil, lid, brow)", "eye_near (white, pupil, lid, brow)", "blush_near", "cheek_bulges", "mouth", "tooth"],
        "parts": meta,
    }
    (HERE / "layout.json").write_text(json.dumps(layout, indent=1), encoding="utf-8")
    (HERE / "palette.json").write_text(json.dumps({
        "locked": "2026-12-04",
        "outline": {"color": PAL["ink"], "width_logic_px": INK_W * U, "width_at_3x_px": INK_W * U * 3, "rule": "every part drawn with this one weight; shown at 0.75-1.0 of drawn size"},
        "colors": PAL,
    }, indent=1), encoding="utf-8")
    return layout, defs


def preview(layout, defs):
    tpl = (HERE / "preview.template.html").read_text(encoding="utf-8")
    symbols = "\n".join(f'<g id="{k}">{v}</g>' for k, v in defs.items())
    out = tpl.replace("/*LAYOUT*/", json.dumps(layout)).replace("<!--DEFS-->", symbols)
    (HERE / "preview.html").write_text(out, encoding="utf-8")


if __name__ == "__main__":
    lay, d = build()
    preview(lay, d)
    print(f"{len(d)} parts written to {PARTS}")
