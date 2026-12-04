"""Shape primitives for the Painted Planks UI art. Units are logic px of the 960x540 grid; colours come from game/data/theme.json."""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
THEME = json.loads((ROOT / "game/data/theme.json").read_text(encoding="utf-8"))
C = THEME["colors"]
INK_W = THEME["outline"]["art"]


def n(v: float) -> str:
    return f"{v:.2f}".rstrip("0").rstrip(".")


def svg(w: float, h: float, body: str) -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{n(w)}" height="{n(h)}" viewBox="0 0 {n(w)} {n(h)}">'
            f"{body}</svg>\n")


def wonky_rect(x: float, y: float, w: float, h: float, radii: tuple) -> str:
    """Rounded rect whose four corners have their own radius, so planks look hand-cut; the straight edges stay straight for 9-slicing."""
    tl, tr, br, bl = radii
    return (f"M{n(x + tl)},{n(y)} H{n(x + w - tr)} Q{n(x + w)},{n(y)} {n(x + w)},{n(y + tr)} "
            f"V{n(y + h - br)} Q{n(x + w)},{n(y + h)} {n(x + w - br)},{n(y + h)} H{n(x + bl)} "
            f"Q{n(x)},{n(y + h)} {n(x)},{n(y + h - bl)} V{n(y + tl)} Q{n(x)},{n(y)} {n(x + tl)},{n(y)}Z")


def shape(d: str, fill: str, stroke: str = "", width: float = INK_W, extra: str = "") -> str:
    s = f' stroke="{stroke}" stroke-width="{n(width)}" stroke-linejoin="round" stroke-linecap="round"' if stroke else ""
    return f'<path d="{d}" fill="{fill}"{s}{extra}/>'


def circle(cx: float, cy: float, r: float, fill: str, stroke: str = "", width: float = INK_W, extra: str = "") -> str:
    s = f' stroke="{stroke}" stroke-width="{n(width)}"' if stroke else ""
    return f'<circle cx="{n(cx)}" cy="{n(cy)}" r="{n(r)}" fill="{fill}"{s}{extra}/>'


def line(x1: float, y1: float, x2: float, y2: float, color: str, width: float, opacity: float = 1.0) -> str:
    return (f'<path d="M{n(x1)},{n(y1)} L{n(x2)},{n(y2)}" stroke="{color}" stroke-width="{n(width)}" '
            f'stroke-linecap="round" opacity="{n(opacity)}" fill="none"/>')


def wave(x1: float, x2: float, y: float, amp: float, color: str, width: float, opacity: float) -> str:
    """A grain line: a gentle S across the board."""
    mid = (x1 + x2) / 2
    return (f'<path d="M{n(x1)},{n(y)} Q{n((x1 + mid) / 2)},{n(y - amp)} {n(mid)},{n(y)} T{n(x2)},{n(y)}" '
            f'stroke="{color}" stroke-width="{n(width)}" fill="none" stroke-linecap="round" opacity="{n(opacity)}"/>')


def nail(cx: float, cy: float, r: float = 3.2) -> str:
    return circle(cx, cy, r, C["nail"], C["ink"], 1.6) + circle(cx - r * 0.3, cy - r * 0.3, r * 0.35, C["nail_shine"])


def chip(cx: float, cy: float, r: float, color: str, seed: str) -> str:
    """A flake of chipped paint: an irregular blob."""
    rnd = random.Random(seed)
    pts = []
    for i in range(7):
        a = math.tau * i / 7
        rr = r * rnd.uniform(0.55, 1.0)
        pts.append((cx + math.cos(a) * rr * 1.4, cy + math.sin(a) * rr * 0.8))
    d = f"M{n(pts[0][0])},{n(pts[0][1])} " + " ".join(f"L{n(x)},{n(y)}" for x, y in pts[1:]) + "Z"
    return shape(d, color, extra=' opacity="0.9"')


def arc_band(cx: float, cy: float, r_out: float, r_in: float, a0: float, a1: float, fill: str) -> str:
    """A ring segment between two radii, from angle a0 to a1 (radians, clockwise from +x)."""
    def p(r: float, a: float) -> str:
        return f"{n(cx + r * math.cos(a))},{n(cy + r * math.sin(a))}"
    big = 1 if a1 - a0 > math.pi else 0
    d = (f"M{p(r_out, a0)} A{n(r_out)},{n(r_out)} 0 {big} 1 {p(r_out, a1)} "
         f"L{p(r_in, a1)} A{n(r_in)},{n(r_in)} 0 {big} 0 {p(r_in, a0)}Z")
    return shape(d, fill)


def star(cx: float, cy: float, r_out: float, r_in: float) -> str:
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = r_out if i % 2 == 0 else r_in
        pts.append(f"{n(cx + r * math.cos(a))},{n(cy + r * math.sin(a))}")
    return "M" + " L".join(pts) + "Z"


def rope_wrap(cx: float, y0: float, y1: float, w: float) -> str:
    """A rope lashed round a board: a band with diagonal twists."""
    out = shape(wonky_rect(cx - w / 2, y0, w, y1 - y0, (3, 3, 3, 3)), C["rope"], C["ink"], 2.4)
    step = 4.0
    y = y0 + 2
    while y < y1 - 2:
        out += line(cx - w / 2 + 1.5, y + step * 0.8, cx + w / 2 - 1.5, y, C["rope_shade"], 1.4)
        y += step
    return out
