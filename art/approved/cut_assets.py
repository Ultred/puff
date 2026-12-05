"""Cuts the hazards, pickups, effects and skins out of the approved ChatGPT sheets here and writes cut/, the game copies,
game/assets/assets.json and cut_contact.png.

Usage: python art/approved/cut_assets.py   (needs Pillow, numpy, scipy)

Only cuts: the painted pixels are kept as they are, and each item gets an alpha matte against its sheet's own background.
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "art" / "tools"))
import matting  # noqa: E402
from godot_import import set_import  # noqa: E402

OUT = HERE / "cut"
GAME = ROOT / "game" / "assets"
PAD = 3
GAP = 4  # marks closer than this belong to one piece
TRIM_ALPHA = 8  # a transparent render is trimmed to its paint above this alpha; fainter is the render's haze

# Per sheet: grid (cols, rows), matting settings, and per cell the items cut from it in grid order.
# An item keeps "all" marks in its cell, only the "main" piece (detached bubbles, sparkles and motion lines dropped),
# or the pieces nearest the given sheet points. "logic" is the size the game draws it at on the 960 x 540 grid.
# On paper, gaps enclosed by an item that are the paper's own colour are see-through, except at the "fill" points
# (eye whites, teeth and a fortune slip painted in exactly the paper's colour) and small specks ringed by ink.
SPECK = 120  # px; paper-coloured specks this small and ringed by ink are paint (tooth tips, highlights)
CREAM = {"weak": 6.0, "seed": 40.0, "reach": 8, "solid_at": 70.0, "hole_paint": 6.0, "hole_frac": 0.5}
TEAL = {"weak": 8.0, "seed": 40.0, "reach": 40, "solid_at": 110.0, "hole_paint": 30.0, "hole_frac": 0.9}
# Glassy paint: only the outline is solid; the pastel sheen keeps its colour with a soft alpha (matting.glass).
SHEEN = {"glass": 90.0}
SHEETS = {
    "hazards.png": {"kind": "hazards", "grid": (4, 2), "matte": CREAM, "cells": [
        [("shark", "main", 110, {"fill": [(323, 167), (377, 161), (304, 271), (299, 249)]})],
        [("moray", "main", 200, {"fill": [(760, 215)]})],
        [("seagull", [(1180, 200)], 80, {"fill": [(1169, 233)]}), ("seagull_shadow", [(1120, 370)], 80, {"soft": True})],
        [("tiger_shark", "main", 140, {"fill": [(1429, 227), (1375, 226), (1391, 296)]})],
        [("clam", "main", 110)],
        [("net", "main", 120)],
        [("jellyfish", "main", 70, {"fill": [(1072, 543), (1147, 522)]})],
        [("sand_pearl", "all", None)],
    ]},
    "pickups.png": {"kind": "pickups", "grid": (4, 2), "matte": CREAM, "cells": [
        [("bubbles", "all", 22)],
        [("pearl", "main", 14)],
        [("pearl_trail", "main", None)],
        [("o2_tank", "all", 36)],
        [("shield", "all", 36)],
        [("mega", "all", 36)],
        [("magnet", "all", 36)],
        [("fortune_cookie", "all", 36, {"fill": [(1602, 598)]})],
    ]},
    "vfx.png": {"kind": "vfx", "grid": (4, 3), "matte": TEAL, "cells": [
        [("bubble_trail", "all", None)],
        [("gulp_burst", "all", None)],
        [("air_jet", "all", None)],
        [("splash", "all", None)],
        [("bonk", "all", None)],
        [("sparkles", "all", None)],
        [("sand_puff", "all", None)],
        [("fever_aura", "all", None)],
        [("mega_ring", "all", None)],
        [],
        [("jelly_zap", "all", None)],
        [("dizzy", "all", None)],
    ]},
    # The painted shield bubble: worn, a blocked hit, popped; its clear middle is cut see-through.
    "sprites/shield_bubble.png": {"kind": "vfx", "grid": (3, 1), "matte": CREAM, "cells": [
        [("shield_bubble", "all", 40, SHEEN)],
        [("shield_hit", "all", 40, SHEEN)],
        [("shield_pop", "all", 40, SHEEN)],
    ]},
    # Strips played as animations (FrameAnim "vfx.<anim>", assets/vfx/anims.json): one frame per cell, each hung on its
    # cell's centre, as the renders are drawn registered to it.
    "sprites/shield_break.png": {"kind": "vfx", "grid": (6, 1), "matte": CREAM, "pivot": "cell",
                                 "anim": {"name": "shield_break", "fps": 14, "loop": False},
                                 "cells": [[(f"shield_break_{i}", "all", 40, SHEEN)] for i in range(6)]},
    # White foam inside its outlines is paint (only the outside is clear), kept a little see-through.
    # Arrived transparent: cut with its own alpha (cut_transparent).
    "sprites/water_boost_trail_v2.png": {"kind": "vfx", "grid": (4, 1), "matte": CREAM, "pivot": "cell",
                                         "anim": {"name": "water_boost_trail", "fps": 11, "loop": True},
                                         "cells": [[(f"water_boost_trail_{i}", "all", 70)] for i in range(4)]},
    # Eight speed streaks stacked in rows (head on the right), each its own piece for the screen-edge speed lines.
    "sprites/speed_streaks.png": {"kind": "vfx", "grid": (1, 8), "matte": CREAM, "pieces": 30,
                                  "cells": [[(f"speed_streak_{i}", "all", None)] for i in range(8)]},
    # Soft glows close to the paper's white keep their light colour with an alpha that fades with them (matting.glass).
    "sprites/mega_powerup.png": {"kind": "vfx", "grid": (6, 1), "matte": CREAM, "pivot": "cell",
                                 "anim": {"name": "mega_powerup", "fps": 14, "loop": False},
                                 "cells": [[(f"mega_powerup_{i}", "all", 100, {"glass": 110.0})] for i in range(6)]},
    "skins.png": {"kind": "skins", "grid": (3, 2), "matte": CREAM, "cells": [
        [("sunny", "main", None, {"fill": [(312, 193), (400, 175), (396, 267)]})],
        [("blush", "main", None, {"fill": [(818, 193), (905, 175), (901, 266)]})],
        [("lagoon", "main", None, {"fill": [(1328, 193), (1416, 175), (1412, 267)]})],
        [("mint", "main", None, {"fill": [(312, 696), (400, 677), (396, 769)]})],
        [("grape", "main", None, {"fill": [(818, 697), (905, 678), (902, 770)]})],
        [("golden", "main", None)],
    ]},
}


def pick(cell: np.ndarray, d: np.ndarray, how, m: dict) -> np.ndarray:
    """The item's marks: pieces are found on clear paint (seed), then faint edges and glows within reach of a kept
    piece join it; faint specks of paper texture farther from every piece are dropped."""
    strong = cell & (d > m["seed"])
    lab, n = matting.groups(strong, GAP)
    if how == "all":
        keep = strong
    elif how == "main":
        sizes = nd.sum(strong, lab, range(1, n + 1))
        keep = lab == int(np.argmax(sizes)) + 1
    else:
        _, (iy, ix) = nd.distance_transform_edt(lab == 0, return_indices=True)
        keep = np.isin(lab, [int(lab[iy[y, x], ix[y, x]]) for x, y in how])
    to_keep = nd.distance_transform_edt(~keep)
    near = to_keep <= m["reach"]
    others = strong & ~keep
    if others.any():
        # A faint edge pixel nearer a dropped piece than a kept one belongs to the dropped piece.
        near &= to_keep <= nd.distance_transform_edt(~others)
    return cell & (near | nd.binary_fill_holes(keep))


def cut_transparent(sheet: str, spec: dict, img: Image.Image) -> list[dict]:
    """A sheet that arrived on a transparent background: each item's paint as it is (its own alpha, only trimmed and
    its edge colour decontaminated). Items are the grid's cells, hung on the cell's centre, or with "pieces" the
    sheet's separate pieces (each with the specks within "pieces" px of it), top to bottom, hung on their middle."""
    rgba = np.asarray(img.convert("RGBA"))
    h, w = rgba.shape[:2]
    cols, rows = spec["grid"]
    boxes = []
    if "pieces" in spec:
        lab, _ = matting.groups(rgba[..., 3] > TRIM_ALPHA, int(spec["pieces"]))
        sizes = np.bincount(lab.ravel())
        sizes[0] = 0
        keep = list(np.argsort(sizes)[::-1][:len(spec["cells"])])
        for k in sorted(keep, key=lambda k: np.nonzero(lab == k)[0].min()):
            ys, xs = np.nonzero(lab == k)
            boxes.append((lab == k, ys.min(), xs.min(), ys.max() + 1, xs.max() + 1, None))
    else:
        for c in range(1, len(spec["cells"]) + 1):
            col, row = (c - 1) % cols, (c - 1) // cols
            y0, x0, y1, x1 = row * h // rows, col * w // cols, (row + 1) * h // rows, (col + 1) * w // cols
            mask = np.zeros((h, w), bool)
            mask[y0:y1, x0:x1] = True
            ys, xs = np.nonzero(mask & (rgba[..., 3] > TRIM_ALPHA))
            boxes.append((mask, ys.min(), xs.min(), ys.max() + 1, xs.max() + 1, ((col + 0.5) * w / cols, (row + 0.5) * h / rows)))
    out = []
    for items, (mask, t, l, b, r) in zip(spec["cells"], [box[:5] for box in boxes]):
        hang = boxes[len(out)][5]
        t, l, b, r = max(t - PAD, 0), max(l - PAD, 0), min(b + PAD, h), min(r + PAD, w)
        sub = rgba[t:b, l:r].copy()
        sub[~mask[t:b, l:r]] = 0
        sub = matting.decontaminate(sub)
        name, _, logic = items[0][:3]
        rel = f"{spec['kind']}/{name}.png"
        (OUT / spec["kind"]).mkdir(parents=True, exist_ok=True)
        Image.fromarray(sub, "RGBA").save(OUT / rel, optimize=True)
        bys, bxs = np.nonzero(sub[..., 3] > 128)
        pivot = [round(hang[0] - l, 1), round(hang[1] - t, 1)] if hang else [round((r - l) / 2, 1), round((b - t) / 2, 1)]
        out.append({"kind": spec["kind"], "name": name, "texture": f"res://assets/{rel}",
                    "size": [int(sub.shape[1]), int(sub.shape[0])], "pivot": pivot,
                    "source_sheet": f"art/approved/{sheet}", "source_rect": [int(l), int(t), int(r), int(b)],
                    "_visible": [int(np.ptp(bxs)) + 1, int(np.ptp(bys)) + 1], "_logic": logic, "_err": 0.0,
                    "_anim": spec.get("anim")})
        print(f"{rel}: {tuple(out[-1]['size'])} (own alpha)")
    return out


def cut_sheet(sheet: str, spec: dict) -> list[dict]:
    img = Image.open(HERE / sheet)
    if img.mode == "RGBA" and img.getextrema()[3][0] == 0:
        return cut_transparent(sheet, spec, img)
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    h, w, _ = a.shape
    m = spec["matte"]
    # A sheet whose corners are painted (a band running off its edges) names its bare background colour.
    bg = matting.background(a, med=np.array(spec["bare"], np.float32) if "bare" in spec else None)
    d = np.abs(a - bg).max(axis=2)
    lab, n = matting.components(a, bg, m["weak"])
    cols, rows = spec["grid"]
    cents = nd.center_of_mass(np.ones((h, w)), lab, range(1, n + 1))
    cell_of = np.zeros(n + 1, np.int32)
    for i, (cy, cx) in enumerate(cents, 1):
        cell_of[i] = min(int(cy * rows / h), rows - 1) * cols + min(int(cx * cols / w), cols - 1) + 1
    owner = cell_of[lab] * (lab > 0)
    out = []
    for c, items in enumerate(spec["cells"], 1):
        cell = owner == c
        if spec.get("pivot") == "cell":
            # A registered strip's frame is everything inside its cell, so a soft glow spanning two cells is split.
            col, row = (c - 1) % cols, (c - 1) // cols
            cell = np.zeros_like(cell)
            cell[row * h // rows:(row + 1) * h // rows, col * w // cols:(col + 1) * w // cols] = True
            cell &= lab > 0
        for item in items:
            name, how, logic = item[:3]
            opts = item[3] if len(item) > 3 else {}
            mask = pick(cell, d, how, m)
            ys, xs = np.nonzero(nd.binary_dilation(mask, iterations=PAD + 2))
            t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            clear = None
            if m is CREAM and not opts.get("soft"):
                _, gaps, info = matting.paper_holes(a[t:b, l:r], bg[t:b, l:r], mask[t:b, l:r], m["solid_at"])
                # An eye white is often split in two by its pupil, so a fill point takes every gap within 12 px.
                fill = {int(k) for x, y in opts.get("fill", []) for k in np.unique(gaps[max(y - t - 12, 0):y - t + 13, max(x - l - 12, 0):x - l + 13])} - {0}
                fill |= {k for k, (area, ring) in info.items() if area < SPECK and ring >= 0.7}
                clear = (gaps > 0) & ~np.isin(gaps, list(fill))
            # A blurred piece's core is only its clear paint, so its soft edge fades instead of filling in.
            solid = mask[t:b, l:r] & (d[t:b, l:r] > opts["solid_core"]) if "solid_core" in opts else None
            if solid is not None and opts.get("solid_fill"):
                solid = nd.binary_fill_holes(solid)
            if "glass" in opts:
                sub = matting.glass(a[t:b, l:r], bg[t:b, l:r], mask[t:b, l:r], opts["glass"],
                                    shine=opts.get("shine", 0.85), open_share=opts.get("open_share", 0.02))
            else:
                sub = matting.matte(a[t:b, l:r], bg[t:b, l:r], mask[t:b, l:r], m["solid_at"], m["hole_paint"],
                                    m["hole_frac"], opts.get("soft", False), clear, solid)
            # Nothing of a neighbouring piece leaks in through the dilated zone.
            sub[(lab[t:b, l:r] > 0) & ~mask[t:b, l:r]] = 0
            ys, xs = np.nonzero(sub[..., 3])
            t2, b2, l2, r2 = max(ys.min() - PAD, 0), min(ys.max() + PAD + 1, sub.shape[0]), max(xs.min() - PAD, 0), min(xs.max() + PAD + 1, sub.shape[1])
            rgba = sub[t2:b2, l2:r2]
            img = Image.fromarray(rgba, "RGBA")
            rel = f"{spec['kind']}/{name}.png"
            (OUT / spec["kind"]).mkdir(parents=True, exist_ok=True)
            img.save(OUT / rel, optimize=True)
            al = rgba[..., 3].astype(np.float32)
            cy, cx = nd.center_of_mass(al)
            if spec.get("pivot") == "cell":
                col, row = (c - 1) % cols, (c - 1) // cols
                cx, cy = (col + 0.5) * w / cols - (l + l2), (row + 0.5) * h / rows - (t + t2)
            body = al > 128 if (al > 128).any() else al > 0
            bys, bxs = np.nonzero(body)
            visible = [int(bxs.max() - bxs.min() + 1), int(bys.max() - bys.min() + 1)]
            # Reconstruction on the sheet's own background must give back the sheet's pixels.
            a3 = (al / 255.0)[..., None]
            back = rgba[..., :3] * a3 + bg[t:b, l:r][t2:b2, l2:r2] * (1 - a3)
            orig = np.where(mask[t:b, l:r][t2:b2, l2:r2][..., None] | (a3 > 0), a[t:b, l:r][t2:b2, l2:r2], bg[t:b, l:r][t2:b2, l2:r2])
            err = np.abs(back - orig).max(axis=2)
            out.append({"kind": spec["kind"], "name": name, "texture": f"res://assets/{rel}", "size": list(img.size),
                        "pivot": [round(float(cx), 1), round(float(cy), 1)], "source_sheet": f"art/approved/{sheet}",
                        "source_rect": [int(l + l2), int(t + t2), int(l + r2), int(t + b2)],
                        "_visible": visible, "_logic": logic, "_err": float(np.percentile(err, 99.9)),
                        "_anim": spec.get("anim")})
            e = out[-1]
            need = f" need {3 * logic}" if logic else ""
            print(f"{rel}: {img.size} visible {visible}{need} recon err99.9={e['_err']:.1f}")
    return out


BLUE = (58, 110, 165, 255)
DARK = (24, 22, 30, 255)
WHITE = (255, 255, 255, 255)
CROPS = ["shark", "seagull_shadow", "net", "jellyfish", "bubbles", "o2_tank", "fever_aura", "mega_ring", "shield_bubble", "air_jet", "golden", "pearl"]


def contact(entries: list[dict]) -> None:
    """Every item on mid-blue with its name and pivot, then 100% crops of edges on dark, mid-blue and white."""
    thumb, gap, label, cols, cw = 260, 12, 16, 8, 200
    rows = -(-len(entries) // cols)
    crops = [e for e in entries if e["name"] in CROPS]
    w = cols * (thumb + gap) + gap
    h = rows * (thumb + label + gap) + gap + 30 + len(crops) // 6 * 3 * (cw + gap) + 3 * (cw + gap) * (len(crops) % 6 > 0)
    sheet = Image.new("RGBA", (w, h), BLUE)
    d = ImageDraw.Draw(sheet)
    for n, e in enumerate(entries):
        img = Image.open(OUT / f"{e['kind']}/{e['name']}.png")
        k = min(thumb / img.width, thumb / img.height, 1.0)
        t = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
        x, y = gap + (n % cols) * (thumb + gap), gap + (n // cols) * (thumb + label + gap)
        ox, oy = x + (thumb - t.width) // 2, y + (thumb - t.height) // 2
        sheet.alpha_composite(t, (ox, oy))
        px, py = ox + e["pivot"][0] * k, oy + e["pivot"][1] * k
        d.line((px - 5, py, px + 5, py), fill=WHITE)
        d.line((px, py - 5, px, py + 5), fill=WHITE)
        d.text((x, y + thumb + 2), f"{e['kind']}/{e['name']} {e['size'][0]}x{e['size'][1]}", fill=WHITE)
    y0 = gap + rows * (thumb + label + gap) + 8
    d.text((gap, y0), "100% crops of edges on dark, mid-blue and white:", fill=WHITE)
    y0 += 20
    for n, e in enumerate(crops):
        img = Image.open(OUT / f"{e['kind']}/{e['name']}.png")
        box = (max(0, img.width // 4 - cw // 2), max(0, img.height // 3 - cw // 2))
        crop = img.crop((box[0], box[1], box[0] + cw, box[1] + cw))
        for j, colour in enumerate((DARK, BLUE, WHITE)):
            tile = Image.new("RGBA", (cw, cw), colour)
            tile.alpha_composite(crop)
            sheet.alpha_composite(tile, (gap + (n % 6) * (cw + gap), y0 + ((n // 6) * 3 + j) * (cw + gap)))
        d.text((gap + (n % 6) * (cw + gap) + 4, y0 + (n // 6) * 3 * (cw + gap) + 4), e["name"], fill=WHITE)
    sheet.convert("RGB").save(HERE / "cut_contact.png", optimize=True)


def write_anims(entries: list[dict]) -> None:
    """The strips as FrameAnim manifests, assets/<kind>/anims.json: {anim: {frames, fps, loop, size}}, size the median
    frame's, so every frame of a strip keeps one scale."""
    anims: dict = {}
    for e in entries:
        if e["_anim"]:
            spec = e["_anim"]
            entry = {"frames": [], "fps": spec["fps"], "loop": spec["loop"]}
            anim = anims.setdefault(e["kind"], {}).setdefault(spec["name"], entry)
            anim["frames"].append({k: e[k] for k in ("texture", "size", "pivot", "source_rect")})
    for kind, table in anims.items():
        for anim in table.values():
            sizes = np.array([f["size"] for f in anim["frames"]])
            anim["size"] = [int(np.median(sizes[:, 0])), int(np.median(sizes[:, 1]))]
        (GAME / kind / "anims.json").write_text(json.dumps(table, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    entries = []
    for sheet, spec in SHEETS.items():
        entries += cut_sheet(sheet, spec)
    contact(entries)
    manifest = {}
    for e in entries:
        manifest.setdefault(e["kind"], {})[e["name"]] = {k: e[k] for k in ("texture", "size", "pivot", "source_sheet", "source_rect")}
    for kind in manifest:
        dest = GAME / kind
        dest.mkdir(parents=True, exist_ok=True)
        for old in dest.glob("*.png"):
            if old.stem not in manifest[kind]:
                old.unlink()
                Path(f"{old}.import").unlink(missing_ok=True)
        for f in (OUT / kind).glob("*.png"):
            shutil.copy2(f, dest / f.name)
            set_import(dest / f"{f.name}.import")
    (GAME / "assets.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    write_anims(entries)
    print("\nsize check (visible px vs 3x logic):")
    for e in entries:
        if e["_logic"]:
            long = max(e["_visible"])
            print(f"  {e['kind']}/{e['name']}: {long} px vs {3 * e['_logic']} -> {'ok' if long >= 3 * e['_logic'] else 'SHORT'} ({long / e['_logic']:.1f}x)")


if __name__ == "__main__":
    main()
