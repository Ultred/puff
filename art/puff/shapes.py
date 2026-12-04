"""Puff's body, fins, tail, spikes and marks. Every function returns SVG content with the pivot at (0,0), in 2x design numbers."""
import math

from ink import PAL, TAU, clip, crescent, ell, fill, ink_line, ink_ring, paint, rot, smooth, swept, wob

def body(R, t, cheek, mouth_uv, pid):
    """t: 0 torpedo to 1 ball. cheek: 0-1, swells the silhouette at both cheeks and draws the near cheek's crease."""
    a = R * (1 + 0.26 * (1 - t))
    b = R * (1 - 0.2 * (1 - t))
    pinch = 0.55 * (1 - t) ** 1.1
    nz = wob(pid)
    pts = []
    n = 96
    for i in range(n):
        th = TAU * i / n
        c, s = math.cos(th), math.sin(th)
        x, y = a * c, b * s
        if c < 0:
            y *= 1 - pinch * (-c) ** 2.2
            x *= 1 + 0.05 * (1 - t) * (-c) ** 3
        bump = cheek * 0.085 * math.exp(-((th - 0.3) / 0.32) ** 2)
        m = (1 + 0.012 * nz(th)) * (1 + bump)
        pts.append((x * m, y * m))
    inner = (fill(pts, PAL["body"], track=False)
             + fill(ell(0.14 * a, 0.62 * b, 0.92 * a, 0.55 * b, pid + "belly", amp=0.03), PAL["belly"], track=False)
             + paint(a, b, pid, light_dabs=2 + int(t * 2), dark_dabs=3 + int(t * 2)))
    out = clip(pid, "c", pts, inner) + ink_ring(pts, pid)
    if cheek >= 0.6:
        mx, my = mouth_uv[0] * a, mouth_uv[1] * b
        rr = 0.2 * R
        crease = ell(mx - 0.2 * a, my + 0.02 * b, rr, rr * 1.1, pid + "k", n=20, t0=math.radians(70), t1=math.radians(195), closed=False)
        out += ink_line(crease, pid + "k", taper=(0.25, 0.3))
    return out, (a, b)


def _fan(length, width, rays, g):
    """A rounded fan pointing left from a pinched root at (0,0), softly scalloped along its far edge."""
    L, w = length * g, width * g
    pts = []
    n = 64
    for i in range(n):
        th = TAU * i / n
        x = -L * (1 - math.cos(th)) / 2
        y = w * math.sin(th) * (0.35 + 0.65 * (1 - math.cos(th)) / 2)
        far = smooth(min(1.0, max(0.0, (-x / L - 0.45) / 0.35)))
        k = 1 + far * 0.08 * abs(math.sin((th - math.pi) * (rays + 1) * 0.75)) ** 0.7
        cx = -0.5 * L
        pts.append((cx + (x - cx) * k, y * k))
    lines = []
    for j in range(1, rays + 1):
        th = math.pi + (j - (rays + 1) / 2) / (rays + 1) * 2.6
        tip = (-L * (1 - math.cos(th)) / 2, w * math.sin(th) * (0.35 + 0.65 * (1 - math.cos(th)) / 2))
        lines.append([(-0.12 * L + (tip[0] + 0.12 * L) * t, tip[1] * t) for t in (0.0, 0.45, 0.82)])
    return pts, lines


def fin(kind, g, pid):
    if kind == "front":
        pts, rays = _fan(46, 24, 3, g)
        pts, rays = rot(pts, -10), [rot(r, -10) for r in rays]
    elif kind == "back":
        pts, rays = _fan(34, 16, 2, g)
        pts = [(-x, y) for x, y in pts]
        rays = [[(-x, y) for x, y in r] for r in rays]
    else:
        pts, rays = _fan(28, 17, 2, g)
        pts, rays = rot(pts, 62), [rot(r, 62) for r in rays]
    cx = sum(x for x, _ in pts) / len(pts)
    cy = sum(y for _, y in pts) / len(pts)
    rr = max(math.hypot(x - cx, y - cy) for x, y in pts)
    inner = (fill(pts, PAL["fin"], track=False)
             + crescent(cx - 0.22 * rr, cy - 0.3 * rr, rr * 1.02, rr * 1.02, pid, PAL["fin_shade"], 0.85 if kind == "back" else 0.7, amp=0.04)
             + crescent(cx + 0.15 * rr, cy + 0.2 * rr, rr * 1.02, rr * 1.02, pid + "r", PAL["rim"], 0.45, amp=0.04))
    for i, r in enumerate(rays):
        inner += ink_line(r, f"{pid}r{i}", w=4.4, taper=(0.5, 0.4), color=PAL["fin_shade"])
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid)


def tail(g, pid):
    """A curl whose own outline spirals: a neck, then a stroke that winds inward and thins to a round tip."""
    rho0 = 21 * g
    nx = 16 * g
    c = (-nx, -rho0)
    phi_max = 1.72 * math.pi
    centre = [(-nx * k / 5, 0.0) for k in range(5)]
    widths = [20 * g] * 5
    for i in range(1, 41):
        phi = phi_max * i / 40
        rho = rho0 * (1 - 0.66 * phi / phi_max)
        th = math.pi / 2 + phi
        centre.append((c[0] + rho * math.cos(th), c[1] + rho * math.sin(th)))
        widths.append(g * (20 - 11 * phi / phi_max))
    pts = swept(centre, widths, pid, caps=(False, True))
    inner = (fill(pts, PAL["fin"], track=False)
             + crescent(c[0] - 0.3 * rho0, c[1] - 0.35 * rho0, rho0 * 1.5, rho0 * 1.5, pid, PAL["fin_shade"], 0.75, amp=0.04)
             + crescent(c[0] + 0.25 * rho0, c[1] + 0.3 * rho0, rho0 * 1.55, rho0 * 1.55, pid + "r", PAL["rim"], 0.4, amp=0.04))
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid)


SPIKES = {"erect_a": (50, 21, -7), "erect_b": (40, 19, -5), "erect_c": (60, 22, -11), "half": (32, 19, -4), "folded": (16, 17, -12)}


def spike(kind, pid):
    """Points up, tip swept back toward the tail (local -x); pivot at the base centre, tucked under the body edge."""
    L, hw, bend = SPIKES[kind]
    n = 14
    left, right, mid, lit = [], [], [], []
    for i in range(n + 1):
        u = i / n
        y = 10 - (L + 10) * u
        xc = bend * u * u
        w = hw * (1 - u) ** 0.85
        left.append((xc - w, y))
        right.append((xc + w, y))
        mid.append((xc + 0.15 * w, y))
        lit.append((xc - 0.55 * w, y))
    pts = left + right[::-1][1:]
    inner = (fill(pts, PAL["spike"], track=False) + fill(mid + right[::-1], PAL["spike_shade"], 0.85, track=False)
             + fill(left[2:-2] + lit[2:-2][::-1], PAL["rim"], 0.5, track=False))
    return clip(pid, "c", pts, inner) + ink_ring(pts, pid)


def spot(kind, pid):
    pts = ell(0, 0, 12, 11, pid, amp=0.08) if kind == "a" else ell(0, 0, 9, 6.5, pid, amp=0.1)
    return fill(pts, PAL["spot"])


def blush(pid):
    return fill(ell(0, 0, 18, 10, pid, amp=0.03), PAL["blush"], 0.3) + fill(ell(-1, 0.5, 11, 6, pid + "i", amp=0.03), PAL["blush"], 0.35)
