"""Builds the Painted Planks UI pieces as SVG into art/ui/svg/. Usage: python art/ui/make_ui.py

Then rasterize at 3x into game/assets/ui/: godot --headless --path game -s res://tools/raster_ui.gd
"""
import math
from pathlib import Path

from brush import C, INK_W, arc_band, chip, circle, line, nail, n, rope_wrap, shape, star, svg, wave, wonky_rect

OUT = Path(__file__).parent / "svg"
H = INK_W / 2


def plank(w: float, h: float, fill: str, chip_color: str, seed: str, nails: bool = True, ropes: bool = False) -> str:
    """A painted board for 9-slicing: grain and chips sit inside the margin bands so stretching keeps them clean."""
    outline = wonky_rect(H, H, w - INK_W, h - INK_W, (11, 8, 10, 12))
    s = shape(outline, fill)
    s += shape(f"M{n(H + 4)},{n(h - 10)} H{n(w - H - 4)} V{n(h - H - 2)} H{n(H + 4)}Z", C["dark_wood"], extra=' opacity="0.22"')
    for y, amp in ((h * 0.33, 1.6), (h * 0.7, -1.4)):
        s += wave(8, w - 8, y, amp, C["grain"], 1.3, 0.3)
    s += shape(wonky_rect(H + 3, H + 3, w - INK_W - 6, h * 0.38, (8, 6, 2, 2)), C["cream"], extra=' opacity="0.1"')
    s += line(10, 6.5, w - 10, 6.5, C["cream"], 2.2, 0.35)
    for i, (cx, cy, r) in enumerate(((w - 22, 7, 3.2), (15, h - 8, 2.8), (w - 9, h - 15, 2.2), (8, 19, 2.0))):
        s += chip(cx, cy, r, chip_color, f"{seed}{i}")
    if ropes:
        s += rope_wrap(14, 1.5, h - 1.5, 11) + rope_wrap(w - 14, 1.5, h - 1.5, 11)
    s += shape(outline, "none", C["ink"])
    if nails:
        for cx, cy in ((10, 10), (w - 10, 10), (10, h - 10), (w - 10, h - 10)):
            s += nail(cx, cy)
    return svg(w, h, s)


def pill(w: float, h: float, fill: str, stroke: str, width: float, shine: str = "") -> str:
    r = min(w, h) / 2 - (width / 2 if stroke else 0)
    inset = width / 2 if stroke else 0
    s = shape(wonky_rect(inset, inset, w - 2 * inset, h - 2 * inset, (r, r, r, r)), fill, stroke, width)
    if shine:
        s += line(h * 0.45, h * 0.3, w - h * 0.45, h * 0.3, shine, max(1.5, h * 0.2), 0.8)
    return svg(w, h, s)


def life_ring(size: float) -> str:
    c, r_out, r_in = size / 2, size / 2 - 3, size * 0.27
    s = circle(c, c, r_out, C["cream"])
    for i in range(4):
        a0 = i * math.pi / 2 + math.pi / 8
        s += arc_band(c, c, r_out, r_in, a0, a0 + math.pi / 4, C["red"])
    s += arc_band(c, c, r_out, r_in, math.pi * 0.15, math.pi * 0.85, C["ink"]).replace("/>", ' opacity="0.14"/>')
    s += arc_band(c, c, r_out - 6, r_out - 13, math.pi * 1.1, math.pi * 1.45, "#FFFFFF").replace("/>", ' opacity="0.5"/>')
    for i in range(4):
        a = math.degrees(i * math.pi / 2 + math.pi / 4) + 90
        s += f'<g transform="rotate({n(a)} {n(c)} {n(c)})">{rope_wrap(c, c - r_out - 1, c - r_in + 1, 13)}</g>'
    s += circle(c, c, r_in, C["cream"], C["ink"], INK_W + 0.5)
    s += circle(c, c, r_in - 6, "none", C["plank_light"], 2, ' opacity="0.7"')
    s += circle(c, c, r_out, "none", C["ink"], INK_W + 0.5)
    return svg(size, size, s)


def buoy(size: float) -> str:
    c, r = size / 2, size / 2 - 3
    s = f'<defs><clipPath id="b"><circle cx="{n(c)}" cy="{n(c)}" r="{n(r)}"/></clipPath></defs>'
    s += circle(c, c, r, C["cream"])
    s += f'<g clip-path="url(#b)"><rect x="0" y="{n(c - r * 0.32)}" width="{n(size)}" height="{n(r * 0.64)}" fill="{C["red"]}"/>'
    s += f'<rect x="0" y="{n(c + r * 0.55)}" width="{n(size)}" height="{n(r)}" fill="{C["ink"]}" opacity="0.12"/></g>'
    s += line(c - r * 0.32, c - r * 0.32, c + r * 0.32, c - r * 0.32, C["ink"], 2.2)
    s += line(c - r * 0.32, c + r * 0.32, c + r * 0.32, c + r * 0.32, C["ink"], 2.2)
    s += arc_band(c, c, r - 4, r - 9, math.pi * 1.1, math.pi * 1.45, "#FFFFFF").replace("/>", ' opacity="0.6"/>')
    s += circle(c, c, r, "none", C["ink"])
    return svg(size, size, s)


def bubble(size: float, fill: str, shine: str, ring: str = C["ink"]) -> str:
    c, r = size / 2, size / 2 - 2.2
    s = circle(c, c, r, fill, ring, 2.8)
    s += circle(c - r * 0.32, c - r * 0.34, r * 0.28, shine, extra=' opacity="0.9"')
    s += arc_band(c, c, r - 2, r - 4.5, math.pi * 0.2, math.pi * 0.7, C["ink"]).replace("/>", ' opacity="0.18"/>')
    return svg(size, size, s)


def pearl(size: float) -> str:
    c = size / 2
    s = circle(c, c, c - 1, C["sticker"], C["ink"], 1.5)
    s += circle(c, c, c - 5, C["pearl"], C["ink"], 2.2)
    s += arc_band(c, c, c - 6, c - 10, math.pi * 0.05, math.pi * 0.95, C["pearl_shade"])
    s += circle(c - 3.5, c - 3.5, 2.6, "#FFFFFF")
    return svg(size, size, s)


def star_icon(size: float) -> str:
    c = size / 2
    s = shape(star(c, c + 1, c - 1, c * 0.5), C["sticker"], C["sticker"], 4)
    s += shape(star(c, c + 1, c - 3.5, c * 0.4), C["gold"], C["ink"], 2.2)
    s += circle(c - 2.5, c - 1.5, 2, C["gold_shine"])
    return svg(size, size, s)


def rope_tile(w: float, h: float) -> str:
    s = f'<rect x="1.5" y="0" width="{n(w - 3)}" height="{n(h)}" fill="{C["rope"]}"/>'
    for y in (0, h / 2, h):
        s += line(2, y + 2, w - 2, y - 2, C["rope_shade"], 1.4)
    s += line(1.2, 0, 1.2, h, C["ink"], 1.6) + line(w - 1.2, 0, w - 1.2, h, C["ink"], 1.6)
    return svg(w, h, s)


def warn_ring(size: float) -> str:
    c = size / 2
    s = circle(c, c, c - 8, "none", C["warn"], 10, ' opacity="0.3"')
    s += circle(c, c, c - 8, "none", C["warn"], 3.5)
    return svg(size, size, s)


def pause_icon(size: float) -> str:
    bar = size * 0.24
    s = ""
    for x in (size * 0.22, size * 0.54):
        s += shape(wonky_rect(x, size * 0.12, bar, size * 0.76, (2.5, 2.5, 2.5, 2.5)), C["ink"])
    return svg(size, size, s)


def pieces() -> dict:
    return {
        "plank_wood": plank(96, 48, C["plank_board"], C["plank_light"], "w"),
        "plank_light": plank(96, 48, C["plank_light"], C["cream"], "l", nails=False),
        "plank_red": plank(96, 48, C["red"], C["plank_light"], "r"),
        "plank_rope": plank(128, 48, C["plank_board"], C["plank_light"], "p", nails=False, ropes=True),
        "life_ring": life_ring(160),
        "float": buoy(64),
        "nail": svg(12, 12, nail(6, 6, 4.4)),
        "rope_v": rope_tile(8, 12),
        "bar_track": pill(48, 20, C["track"], C["ink"], 3),
        "bar_water": pill(40, 14, C["water"], "", 0, C["water_shine"]),
        "bar_warn": pill(40, 14, C["warn"], "", 0, C["cream"]),
        "bar_track_thin": pill(48, 12, C["dark_wood"], C["ink"], 2.5),
        "bar_gold": pill(40, 8, C["gold"], "", 0, C["gold_shine"]),
        "tick": pill(4, 10, C["ink"], "", 0),
        "pip_off": bubble(28, C["dark_wood"], C["plank"]),
        "pip_on": bubble(28, C["water"], C["water_shine"]),
        "pip_fever": bubble(28, C["gold"], C["gold_shine"]),
        "icon_star": star_icon(28),
        "icon_pause": pause_icon(24),
        "pearl": pearl(32),
        "ring_warn": warn_ring(128),
    }


def main() -> None:
    OUT.mkdir(exist_ok=True)
    for old in OUT.glob("*.svg"):
        old.unlink()
    for name, text in pieces().items():
        (OUT / f"{name}.svg").write_text(text, encoding="utf-8")
    print(f"wrote {len(pieces())} SVGs to {OUT}")


if __name__ == "__main__":
    main()
