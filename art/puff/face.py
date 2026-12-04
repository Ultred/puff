"""Puff's face parts: eyes, lids, special eyes, brows, mouths, tooth. Pivot at (0,0), 2x design numbers."""
import math

from ink import INK_W, PAL, TAU, clip, crescent, ell, fill, ink_line, ink_ring, lip, paint, scaled, wob

EX, EY = 0.88, 1.04  # eyes are slightly taller than wide


def _eye_pts(r, n=56):
    return [(x * EX, y * EY) for x, y in ell(0, 0, r, r, "eye", n=n, amp=0.012)]


def eye_white(g, pid):
    r = 30 * g
    pts = _eye_pts(r)
    inner = fill(pts, PAL["eye"], track=False) + crescent(-0.14 * r * EX, -0.16 * r * EY, r * EX, r * EY, pid, PAL["eye_shade"], 0.9)
    return clip(pid, "c", pts, inner) + ink_ring(pts, "eye")


def lid(g, frac, pid):
    r = 30 * g
    nz = wob("eye")
    squash = lambda pts: [(x * EX, y * EY) for x, y in pts]  # noqa: E731
    if frac >= 1:
        pts = _eye_pts(r)
        lash = squash(lip(-0.82 * r, 0.02 * r, 0.82 * r, -0.04 * r, 0.22 * r))
        inner = fill(pts, PAL["body"], track=False) + crescent(-0.1 * r, -0.3 * r, r * EX, r * EY, pid, PAL["body_shade"], 0.6)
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
    pts = squash(ed + arc)
    band = squash([(x, y - 0.22 * r) for x, y in ed])
    inner = fill(pts, PAL["body"], track=False) + fill(squash(ed)[::-1] + band, PAL["body_shade"], 0.55, track=False)
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid)


def pupil(pid):
    pts = ell(0, 0, 13, 14, pid, amp=0.02)
    return fill(pts, PAL["ink"]) + fill(ell(-4.5, -5.5, 4.4, 4.2, pid + "h"), PAL["tooth"])


def special_eye(kind, g, pid):
    """Drawn over the eye white in place of the pupil."""
    if kind == "star":
        pts = []
        for i in range(10):
            r0 = (17 if i % 2 == 0 else 7.5) * g
            r1 = (17 if (i + 1) % 2 == 0 else 7.5) * g
            a0, a1 = -math.pi / 2 + i * math.pi / 5, -math.pi / 2 + (i + 1) * math.pi / 5
            for k in range(4):
                u = k / 4
                rr = r0 + (r1 - r0) * u
                aa = a0 + (a1 - a0) * u
                pts.append((rr * math.cos(aa), 1.5 * g + rr * math.sin(aa)))
        inner = fill(pts, PAL["body"], track=False) + fill([(0, 1.5 * g), (30 * g, -30 * g), (30 * g, 30 * g)], PAL["body_shade"], 0.8, track=False)
        return clip(pid, "c", pts, inner) + ink_ring(pts, pid)
    if kind == "spiral":
        sp = []
        turns = 2.3
        for i in range(61):
            u = i / 60
            th = TAU * turns * u
            rr = (1.5 + 18 * u) * g
            sp.append((rr * math.cos(th) * EX, rr * math.sin(th) * EY))
        return ink_line(sp, pid, taper=(0.4, 0.5))
    if kind == "x":
        k = 11 * g
        return ink_line(lip(-k, -k, k, k, 0, n=8), pid + "a") + ink_line(lip(k, -k, -k, k, 0, n=8), pid + "b")
    if kind == "flame":
        outer = [(-13, 4), (-12, -4), (-9, -12), (-6, -6), (-3, -16), (0, -24), (3, -12), (6, -16), (10, -10), (13, -2), (13, 6), (9, 13), (0, 16), (-9, 13)]
        core = [(-6, 6), (-5, -1), (-2, -8), (0, -3), (3, -9), (6, -1), (6, 7), (0, 10)]
        pts, cp = scaled(outer, g), scaled(core, g)
        inner = fill(pts, PAL["flame"], track=False) + fill(cp, PAL["body"], track=False)
        return clip(pid, "c", pts, inner) + ink_ring(pts, pid)
    raise ValueError(kind)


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
        shape = lip(-30, -3, 28, -7, 4) + lip(28, -7, -30, -3, 36)[1:-1]
        return _open_mouth(shape, ell(0, 27, 17, 10, pid + "t"), lip(1, 23, 2, 31, 0, n=4), g, pid, shift=(1, 1))
    if kind == "o":
        return _open_mouth(ell(0, 15, 11, 15, pid, n=40, amp=0.03), ell(1, 26, 8, 5, pid + "t"), None, g, pid)
    if kind == "scream":
        shape = lip(-24, 0, 22, -2, -3) + [(25, 8), (28, 20), (30, 32)] + lip(30, 42, -32, 44, 14) + [(-31, 32), (-29, 18), (-26, 7)]
        return _open_mouth(shape, ell(-1, 48, 20, 11, pid + "t"), lip(-1, 42, 0, 52, 0, n=4), g, pid, shift=(1, 1.5))
    if kind == "determined":
        s = (1 * g, -3 * g)
        return (ink_line(scaled(lip(-26, -1, 24, -7, 7), g, *s), pid)
                + ink_line(scaled([(21, -10), (25, -7), (27, -2)], g, *s), pid + "k", w=INK_W * 0.8)
                + ink_line(scaled([(-29, -5), (-27, -1), (-24, 3)], g, *s), pid + "c", w=INK_W * 0.8))
    if kind == "tongue":
        line = scaled(lip(-24, -2, 22, -6, 9), g, 1 * g, -5 * g)
        cy = -1 * g
        tg = ell(8 * g, cy, 11 * g, 24 * g, pid + "t", n=24, t0=-0.15, t1=math.pi + 0.15, closed=False)
        tongue = [(x, max(y, cy)) for x, y in tg]
        return (fill(tongue, PAL["tongue"]) + ink_ring(tongue, pid + "t")
                + ink_line(scaled(lip(8, 6, 8.5, 16, 0, n=4), g), pid + "g", w=INK_W * 0.5, color=PAL["mouth"]) + ink_line(line, pid))
    if kind == "gulp":
        pk = ell(18 * g, 20 * g, 4.5 * g, 6 * g, pid + "p", n=24)
        return (_cheek(30 * g, 10 * g, 20 * g, pid + "far") + fill(pk, PAL["mouth"]) + ink_ring(pk, pid + "p", w=INK_W * 0.8)
                + _cheek(-12 * g, 16 * g, 27 * g, pid + "near"))
    raise ValueError(kind)


def _open_mouth(shape, tongue, groove, g, pid, shift=(0, 0)):
    sx, sy = shift[0] * g, shift[1] * g
    shape = scaled(shape, g, sx, sy)
    inner = fill(shape, PAL["mouth"], track=False) + fill(scaled(tongue, g, sx, sy), PAL["tongue"], track=False)
    if groove:
        inner += ink_line(scaled(groove, g, sx, sy), pid + "g", w=INK_W * 0.5, color=PAL["mouth"])
    return clip(pid, "c", shape, inner) + ink_ring(shape, pid)


def _cheek(cx, cy, r, pid):
    pts = ell(cx, cy, r, r, pid, n=40, amp=0.02)
    inner = (fill(pts, PAL["body"], track=False) + paint(r, r, pid, light_dabs=1, dark_dabs=1, cx=cx, cy=cy)
             + fill(ell(cx - 0.1 * r, cy + 0.15 * r, 0.6 * r, 0.36 * r, pid + "b"), PAL["blush"], 0.4, track=False))
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid)


def tooth(g, pid):
    pts = []
    for i in range(40):
        th = TAU * i / 40
        c, s = math.cos(th), math.sin(th)
        pts.append((9 * g * math.copysign(abs(c) ** 0.5, c), 10 * g + 10.5 * g * math.copysign(abs(s) ** 0.5, s)))
    shade = [(3.5 * g, -1 * g), (10 * g, -1 * g), (10 * g, 22 * g), (3.5 * g, 22 * g)]
    inner = fill(pts, PAL["tooth"], track=False) + fill(shade, PAL["eye_shade"], 0.8, track=False)
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid, w=INK_W * 0.85)
