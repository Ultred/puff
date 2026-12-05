"""Cuts every UI piece out of the approved ChatGPT UI kit (art/approved/ui-kit-planks.png; the menus and the HUD share
these pieces) and its HUD icons (hud-icons.png: the O2 bubbles, the Mega star, the low-O2 bubbles), and writes cut/, game/assets/ui_kit/ (lossless, mipmapped imports), the manifest
game/assets/ui_kit/ui_kit.json and contact.png (every piece on dark, blue and white).

Usage: python art/ui_kit/cut_ui.py   (needs Pillow, numpy, scipy)

Only cuts: the painted pixels are kept as they are, and each piece gets an alpha matte against its sheet's own
background (art/tools/matting.py). The manifest gives each piece its size and pivot in source px, 9-slice margins
measured past the nails and rounded ends (measure.py) so the middle stretches without bending them, and a meter's
fill span (the O2 bar's water and the gold bar are revealed by amount in code, meter_fill.gdshader).
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "art" / "tools"))
sys.path.insert(0, str(HERE))
import matting  # noqa: E402
import measure  # noqa: E402

OUT = HERE / "cut"
GAME = ROOT / "game" / "assets" / "ui_kit"
RES = "res://assets/ui_kit/"
WEAK = 6.0
STRONG = 40.0
PALE_SEED = 15.0
PAD = 4
FADE = 4  # rows over which a tag's cut rope strand fades out
IMPORT = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\n'

# The gauge's inner shapes in its own cut px (measured on gauge.png): the O2 tube and the Mega groove as boxes, the
# porthole as [centre x, centre y, inner radius]. The HUD lays the fill strips over them.
GAUGE = {"tube": [554, 103, 1967, 217], "groove": [604, 272, 1738, 332], "porthole": [267.5, 201.5, 121]}

# Per sheet: a strip of bare background, then tight boxes (sheet px) whose strong paint seeds each piece; faint paint
# goes to the piece it is joined to. "skip" boxes seed repeats that are dropped. A "pale" piece (the pearl's white
# sticker, paler than the paper) seeds from faint paint inside its circle, minus ink near the rim (a button's).
# "holes" pieces have see-through gaps; "nine" names how its 9-slice margins are measured (measure.nine).
SHEETS = {
    "ui-kit-planks.png": {"bare": (300, 598, 600, 606), "skip": [(801, 497, 899, 591), (1021, 497, 1120, 591),
                                                                  (1131, 497, 1231, 591)], "pieces": {
        "panel": {"box": (8, 13, 733, 268), "nine": "nails"}, "sign": {"box": (748, 45, 1064, 231), "nine": "nails"},
        "life_ring": {"box": (1066, 5, 1328, 269), "holes": True},
        "float": {"box": (1331, 8, 1524, 262), "hanging": True, "holes": True},
        "tags_rope": {"box": (25, 271, 621, 595), "hanging": True, "holes": True,
                      "tags": {"tag_light": (35, 215), "tag_red": (232, 412), "tag_cream": (428, 610)}},
        "bar_o2": {"box": (623, 276, 1513, 431), "nine": "bar"},
        "bar_gold": {"box": (649, 442, 1281, 484), "nine": "pill"},
        "pip_on": {"box": (692, 497, 789, 591)}, "pip_off": {"box": (910, 497, 1010, 591)},
        "pearl": {"box": (1300, 430, 1490, 614), "pale": ((1395, 520), 96)},
        "btn_pause": {"box": (67, 609, 278, 810)}, "btn_play": {"box": (304, 608, 514, 810)},
        "btn_back": {"box": (541, 609, 748, 810)}, "btn_settings": {"box": (776, 607, 986, 808)},
        "btn_sound_on": {"box": (1015, 608, 1224, 808)}, "btn_sound_off": {"box": (1246, 614, 1482, 810)},
        "btn_vibration": {"box": (16, 813, 227, 1013)}, "btn_trophy": {"box": (238, 813, 441, 1013)},
        "btn_lock": {"box": (450, 812, 654, 1014)}, "btn_help": {"box": (663, 814, 865, 1013)},
        "btn_home": {"box": (874, 813, 1080, 1014)}, "btn_check": {"box": (1085, 813, 1293, 1013)},
        "btn_cross": {"box": (1301, 812, 1513, 1014)},
    }},
    "hud-icons.png": {"bare": (0, 0, 2172, 30), "skip": [], "pieces": {
        "icon_o2": {"box": (22, 52, 709, 695)}, "icon_star": {"box": (755, 52, 1406, 676)},
        "icon_o2_low": {"box": (1450, 48, 2156, 700)},
    }},
    # The one-piece air gauge (plank with a porthole, the O2 tube and the Mega groove, both empty), the two fill
    # strips and the bubble icons; and the six FLOW pip drawings (empty, half, full, squash, FEVER glow, burst).
    "ui/o2_gauge.png": {"bare": (0, 0, 2172, 12), "skip": [], "pieces": {
        "gauge": {"box": (38, 22, 2129, 407), "holes": True, "geometry": GAUGE}, "gauge_water": {"box": (85, 489, 1403, 600)},
        "gauge_gold": {"box": (100, 630, 1244, 679)}, "gauge_icon": {"box": (1504, 472, 1749, 652)},
        "gauge_icon_low": {"box": (1824, 478, 2074, 657)},
    }},
    "ui/flow_pips.png": {"bare": (0, 0, 2172, 12), "skip": [], "pieces": {
        "flow_1": {"box": (54, 223, 320, 483), "holes": True}, "flow_2": {"box": (396, 250, 684, 478), "holes": True},
        "flow_3": {"box": (744, 206, 1037, 510)}, "flow_4": {"box": (1080, 185, 1401, 500)},
        "flow_5": {"box": (1433, 152, 1792, 543)}, "flow_6": {"box": (1819, 206, 2128, 500)},
    }},
}


def label_pieces(a: np.ndarray, bg: np.ndarray, spec: dict) -> dict[str, np.ndarray]:
    """Each piece's paint: its seeds grown through the faint paint joined to them."""
    d = np.abs(a - bg).max(axis=2)
    luma = a @ matting.LUMA
    seeds = np.zeros(d.shape, np.int32)
    named = list(spec["pieces"].items()) + [(None, {"box": b}) for b in spec["skip"]]
    yy, xx = np.mgrid[: d.shape[0], : d.shape[1]]
    rim_ink = np.zeros(d.shape, bool)
    for i, (_, opts) in enumerate(named, 1):
        x0, y0, x1, y1 = opts["box"]
        paint = d[y0:y1, x0:x1] > STRONG
        if "pale" in opts:
            (cx, cy), r = opts["pale"]
            far = (xx[y0:y1, x0:x1] - cx) ** 2 + (yy[y0:y1, x0:x1] - cy) ** 2
            ink = luma[y0:y1, x0:x1] < 150
            paint = (d[y0:y1, x0:x1] > PALE_SEED) & ((far < (r - 8) ** 2) | ((far < r * r) & ~ink))
            rim_ink[y0:y1, x0:x1] |= (far > (r - 8) ** 2) & ink
        seeds[y0:y1, x0:x1][paint] = i
    labels = matting.grow(seeds, d > WEAK)
    return {name: (labels == i) & ~(rim_ink & ("pale" in opts))
            for i, (name, opts) in enumerate(named[: len(spec["pieces"])], 1)}


def crop(rgba: np.ndarray) -> np.ndarray:
    ys, xs = np.nonzero(rgba[..., 3])
    return rgba[max(ys.min() - PAD, 0):ys.max() + PAD + 1, max(xs.min() - PAD, 0):xs.max() + PAD + 1]


def tidy(sub: np.ndarray) -> None:
    """Drops specks beside a piece (sparkle marks, a neighbour's faint edge): only what lies within a few px of the
    piece's big solid parts is kept."""
    lab, n = nd.label(sub[..., 3] > 128)
    if n == 0:
        return
    sizes = nd.sum(np.ones(lab.shape), lab, range(1, n + 1))
    big = np.isin(lab, 1 + np.nonzero(sizes >= 0.02 * sizes.max())[0])
    sub[~nd.binary_dilation(big, iterations=3)] = 0


def cut_tags(full: np.ndarray, box: tuple, tags: dict) -> dict[str, np.ndarray]:
    """Each tag hanging from its knot, cut under the long rope (the cut strands fade over a few rows)."""
    out = {}
    for name, (c0, c1) in tags.items():
        part = full[box[1] - PAD:box[3] + PAD, c0:c1].copy()
        rope_end = 0
        for strip in (part[:, 8:28, 3], part[:, -28:-8, 3]):
            side = strip.max(axis=1) > 128
            first = np.nonzero(side)[0][0]
            rope_end = max(rope_end, first + int(np.argmin(side[first:])))
        alpha = part[..., 3].astype(np.float32)
        alpha[:rope_end] = 0.0
        alpha[rope_end:rope_end + FADE] *= np.linspace(0.0, 1.0, FADE + 2)[1:-1, None]
        part[..., 3] = alpha.round().astype(np.uint8)
        part[part[..., 3] == 0] = 0
        out[name] = crop(part)
    return out


def cut_sheet(sheet: str, spec: dict) -> dict[str, np.ndarray]:
    a = np.asarray(Image.open(ROOT / "art" / "approved" / sheet).convert("RGB")).astype(np.float32)
    x0, y0, x1, y1 = spec["bare"]
    bg = matting.background(a, med=np.median(a[y0:y1, x0:x1].reshape(-1, 3), axis=0))
    pieces = {}
    for name, mask in label_pieces(a, bg, spec).items():
        opts = spec["pieces"][name]
        if "pale" not in opts:
            # Paper-bright flecks the renders' sharpening leaves along an edge aren't paint (enclosed ones come back
            # when the matte fills the piece's body).
            mask = mask & ~((a - bg).min(axis=2) > -matting.NOISE)
        ys, xs = np.nonzero(nd.binary_dilation(mask, iterations=PAD + 2))
        t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        _, gaps, info = matting.paper_holes(a[t:b, l:r], bg[t:b, l:r], mask[t:b, l:r], STRONG)
        # In a piece with holes, gaps of bare background ringed by outline (the life ring's middle, a tag's rope hole)
        # are see-through; elsewhere a background-white patch is paint (a highlight).
        holes = [k for k, (area, ring) in info.items() if ring > 0.3 and area > 30] if opts.get("holes") else []
        clear = np.isin(gaps, holes)
        sub = matting.matte(a[t:b, l:r], bg[t:b, l:r], mask[t:b, l:r], STRONG, 0.0, 0.0, clear=clear)
        sub[~nd.binary_dilation(nd.binary_fill_holes(mask[t:b, l:r]) & ~clear, iterations=3)] = 0
        tidy(sub)
        full = np.zeros(a.shape[:2] + (4,), np.uint8)
        full[t:b, l:r] = sub
        if "tags" in opts:
            pieces.update(cut_tags(full, opts["box"], opts["tags"]))
        pieces[name] = crop(full)
        al = sub[..., 3:4] / 255.0
        back = sub[..., :3] * al + bg[t:b, l:r] * (1 - al)
        err = np.abs(back - np.where(al > 0, a[t:b, l:r], bg[t:b, l:r])).max(axis=2)
        print(f"{name}: {pieces[name].shape[1]}x{pieces[name].shape[0]} err99.9={np.percentile(err, 99.9):.1f}")
    return pieces


def manifest(pieces: dict[str, np.ndarray]) -> dict:
    opts = {n: o for spec in SHEETS.values() for n, o in spec["pieces"].items()}
    out = {}
    for name, rgba in sorted(pieces.items()):
        o = opts.get(name, {"hanging": True})
        entry = {"texture": f"{RES}{name}.png", "size": [rgba.shape[1], rgba.shape[0]],
                 "pivot": measure.pivot(rgba, o.get("hanging", False))}
        if "geometry" in o:
            entry.update(o["geometry"])
        if "nine" in o:
            entry["nine"], span = measure.nine(rgba, o["nine"])
            if span is not None:
                entry["fill"] = span
        out[name] = entry
    return out


def write(pieces: dict[str, np.ndarray], data: dict) -> None:
    for folder in (OUT, GAME):
        if folder.exists():
            for old in folder.glob("*.png"):
                old.unlink()
                Path(f"{old}.import").unlink(missing_ok=True)
        folder.mkdir(parents=True, exist_ok=True)
    for name, rgba in pieces.items():
        Image.fromarray(rgba, "RGBA").save(OUT / f"{name}.png", optimize=True)
        shutil.copy2(OUT / f"{name}.png", GAME / f"{name}.png")
        (GAME / f"{name}.png.import").write_text(IMPORT, encoding="utf-8")
    (GAME / "ui_kit.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def contact(pieces: dict[str, np.ndarray]) -> None:
    names = sorted(pieces)
    cell, cols = 220, 4
    sheet = Image.new("RGBA", (cell * cols * 3, cell * -(-len(names) // cols)), (0, 0, 0, 255))
    for n, name in enumerate(names):
        img = Image.fromarray(pieces[name], "RGBA")
        img.thumbnail((cell - 16, cell - 16), Image.LANCZOS)
        for j, colour in enumerate([(24, 22, 30, 255), (58, 110, 165, 255), (255, 255, 255, 255)]):
            tile = Image.new("RGBA", (cell, cell), colour)
            tile.alpha_composite(img, ((cell - img.width) // 2, (cell - img.height) // 2))
            sheet.alpha_composite(tile, (((n % cols) * 3 + j) * cell, (n // cols) * cell))
    sheet.convert("RGB").save(HERE / "contact.png", optimize=True)


def main() -> None:
    pieces = {}
    for sheet, spec in SHEETS.items():
        pieces.update(cut_sheet(sheet, spec))
    data = manifest(pieces)
    write(pieces, data)
    contact(pieces)
    for name, e in data.items():
        extra = {k: e[k] for k in ("nine", "fill") if k in e}
        if extra:
            print(f"{name}: {extra}")


if __name__ == "__main__":
    main()
