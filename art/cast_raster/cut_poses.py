"""Cuts every pose out of the approved ChatGPT character sheets in approved/ and stages the cuts and a contact sheet in build/art/cast_raster/ and writes game/assets/cast/poses.json.

Usage: python art/cast_raster/cut_poses.py   (needs Pillow, numpy, scipy)

Only cuts: the painted pixels are kept as they are, and each pose gets an alpha matte against the sheet's own cream.
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from godot_import import set_import  # noqa: E402
import contact as contact_sheet  # noqa: E402
from frames import ball  # noqa: E402
from main_marks import drop_bridged_marks, main_piece  # noqa: E402
from matting import background, grow  # noqa: E402
from pose_sheets import SHEETS  # noqa: E402
from paths import build_dir, cut_all  # noqa: E402

HERE = Path(__file__).resolve().parent
SRC = HERE / "approved"
BUILD = build_dir("cast_raster")
OUT = BUILD / "poses"
GAME = HERE.parents[1] / "game" / "assets" / "cast"

WEAK = 6.0  # a pixel this far from the local cream (max channel) is painted; the paper noise is about 0.5
SEED = 40.0  # pose seeds are drawn at this strength, so faint haze between two poses never joins them
SOLID = 70.0  # paint this strong (or dark ink) is opaque, as is everything it encloses
INK_LUMA = 120.0
NOISE = 2.0  # channel differences this small are paper, not paint
RIM = 6  # px from the opaque core where alpha also follows the nearest solid paint
MIN_ALPHA = 0.02
MERGE = 160  # marks farther than this from every pose are stray specks and dropped
PAD = 3
MODEL_RADIUS = {"small": 17, "half": 33, "full": 58}
# A squashed pose has no round ball to measure, so it is sized by its body's area at the half pose's area-to-ball ratio.
AREA_TO_BALL: dict[str, float] = {}

def segment(a: np.ndarray, bg: np.ndarray, spec: dict) -> tuple[np.ndarray, list[str]]:
    """A label per pixel (0 = paper, i = the i-th pose in grid order)."""
    h, w, _ = a.shape
    d = np.abs(a - bg).max(axis=2)
    cols, rows = spec["grid"]
    strong, sn = nd.label(d > SEED)
    ones = np.ones_like(d)
    sizes = nd.sum(ones, strong, range(1, sn + 1))
    cents = nd.center_of_mass(ones, strong, range(1, sn + 1))
    seeds = np.zeros((h, w), np.int32)
    for i in range(cols * rows):
        r, c = divmod(i, cols)
        best = None
        for j, (cy, cx) in enumerate(cents):
            if int(cx * cols / w) == c and int(cy * rows / h) == r and (best is None or sizes[j] > sizes[best]):
                best = j
        seeds[strong == best + 1] = i + 1
    # A prop drawn apart from its pose (the sushi conveyor) is given to it by a box around the prop.
    names = [n for n, _ in spec["poses"]]
    for (x0, y0, x1, y1), name in spec.get("assign", []):
        for j, (cy, cx) in enumerate(cents):
            if sizes[j] >= 50 and x0 <= cx < x1 and y0 <= cy < y1:
                seeds[strong == j + 1] = names.index(name) + 1
    weak, _ = nd.label(d > WEAK)
    dist, (iy, ix) = nd.distance_transform_edt(seeds == 0, return_indices=True)
    nearest = seeds[iy, ix]
    labels = np.zeros((h, w), np.int32)
    dropped = []
    for k, sl in enumerate(nd.find_objects(weak), 1):
        comp = weak[sl] == k
        inside = np.unique(seeds[sl][comp])
        inside = inside[inside > 0]
        if len(inside) > 1:
            grown = grow(seeds[sl], comp)
            labels[sl][comp] = np.where(grown > 0, grown, nearest[sl])[comp]
            continue
        dd = np.where(comp, dist[sl], np.inf)
        y, x = np.unravel_index(np.argmin(dd), dd.shape)
        if dd[y, x] > MERGE:
            if comp.sum() > 40:
                dropped.append(f"{comp.sum()} px at {(sl[1].start, sl[0].start)}")
            continue
        labels[sl][comp] = nearest[sl][y, x]
    # Marks that sit nearer a neighbour than their own pose (splash drops under the cape, a crack spark).
    if spec.get("marks"):
        _, (wy, wx) = nd.distance_transform_edt(weak == 0, return_indices=True)
        for (x, y), name in spec["marks"]:
            labels[weak == weak[wy[y, x], wx[y, x]]] = names.index(name) + 1
    return labels, dropped


def matte(a: np.ndarray, bg: np.ndarray, mask: np.ndarray, panel: bool) -> np.ndarray:
    """Straight-alpha RGBA for one pose: opaque inside its outlines, soft edges and glows unmixed from the cream."""
    d = np.abs(a - bg).max(axis=2)
    luma = a @ np.array([0.299, 0.587, 0.114], np.float32)
    inky = luma < INK_LUMA
    # Gaps of plain paper ringed by ink (the tail curl, between legs) stay see-through; paper-pale specks inside
    # pale paint (eye whites, the chef's hat) are paint.
    body = nd.binary_fill_holes(mask)
    holes, _ = nd.label(body & ~mask)
    for k, sl in enumerate(nd.find_objects(holes), 1):
        hole = holes[sl] == k
        ring = nd.binary_dilation(hole, iterations=3) & ~hole
        if hole.sum() > 30 and inky[sl][ring].mean() > 0.3:
            body[sl] &= ~hole
    solid = body & (inky | (d > SOLID) | ((d > 12) if panel else False))
    filled = nd.binary_fill_holes(nd.binary_closing(solid, iterations=4)) & body
    core = nd.binary_erosion(filled, iterations=2)
    zone = nd.binary_dilation(body, iterations=2)
    # Only paint darker than the paper counts: the renders' sharpening leaves a ring brighter than the paper
    # around the ink, which would show as a white fringe on a dark background.
    diff = a - bg
    over = np.maximum(-diff - NOISE, 0.0)
    a_min = (over / np.maximum(bg, 1.0)).max(axis=2)
    rimd, (iy, ix) = nd.distance_transform_edt(~core, return_indices=True)
    f = a[iy, ix]
    bf = bg - f
    a_proj = np.where(rimd <= RIM, ((bg - a) * bf).sum(axis=2) / np.maximum((bf * bf).sum(axis=2), 1.0), 0.0)
    alpha = np.maximum(a_min, a_proj).clip(0.0, 1.0)
    alpha[core] = 1.0
    alpha[~zone] = 0.0
    alpha[alpha < MIN_ALPHA] = 0.0
    colour = bg + np.minimum(diff, 0.0) / np.maximum(alpha, 1e-6)[..., None]
    # Rim pixels that are mostly the neighbouring paint take its colour, so no cream survives at the edge.
    use_f = (a_proj >= a_min)[..., None]
    colour = np.where(use_f, f, colour)
    # Rim pixels as dark as the paint beside them are paint (the sharpened ink edge) and keep their own colour.
    keep = core | (a_proj >= 0.98)
    colour[keep] = a[keep]
    colour[alpha == 0] = 0.0
    return np.dstack([colour.clip(0, 255), alpha * 255.0]).round().astype(np.uint8)


def cut_sheet(sheet: str, spec: dict) -> list[dict]:
    a = np.asarray(Image.open(SRC / sheet).convert("RGB")).astype(np.float32)
    bg = background(a, corners=2)
    labels, dropped = segment(a, bg, spec)
    for msg in dropped:
        print(f"  {sheet}: dropped a stray mark of {msg}")
    out = []
    for i, (name, opts) in enumerate(spec["poses"], 1):
        mask = labels == i
        if spec.get("main_only") and not opts.get("with_prop"):
            mask = main_piece(mask, opts["ball"], f"{spec['char']}/{name}")
        full = np.zeros(a.shape[:2] + (4,), np.uint8)
        ys, xs = np.nonzero(nd.binary_dilation(mask, iterations=PAD + 2))
        t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        others = (labels[t:b, l:r] > 0) & ~mask[t:b, l:r]
        sub = matte(a[t:b, l:r], bg[t:b, l:r], mask[t:b, l:r], opts.get("panel", False))
        sub[others] = 0
        full[t:b, l:r] = sub
        ys, xs = np.nonzero(full[..., 3])
        t, b, l, r = max(ys.min() - PAD, 0), min(ys.max() + PAD + 1, a.shape[0]), max(xs.min() - PAD, 0), min(xs.max() + PAD + 1, a.shape[1])
        # Trimmed after the canvas is fixed, so pivots, face layers and bend maps keep their coordinates.
        if spec.get("main_only") and not opts.get("with_prop"):
            mask &= drop_bridged_marks(full, opts["ball"], f"{spec['char']}/{name}")
        img = Image.fromarray(full[t:b, l:r], "RGBA")
        rel = f"{spec['char']}/{name}.png"
        (OUT / spec["char"]).mkdir(parents=True, exist_ok=True)
        img.save(OUT / rel, optimize=True)
        entry = {"name": name, "char": spec["char"], "texture": f"res://assets/cast/{rel}", "size": list(img.size),
                 "facing": opts.get("facing", "right"), "with_prop": opts.get("with_prop"), "source": sheet,
                 "source_rect": [int(l), int(t), int(r), int(b)]}
        if "ball" in opts:
            (cx, cy), rad, area_r = ball(a, full, opts["ball"], opts.get("clip", 400))
            if name == "half":
                AREA_TO_BALL[spec["char"]] = rad / area_r
            if opts.get("fit") == "area":
                rad = area_r * AREA_TO_BALL[spec["char"]]
            stage = opts["stage"]
            entry.update({"pivot": [round(cx - l, 1), round(cy - t, 1)], "radius": round(rad, 1), "stage": stage,
                          "model_radius": MODEL_RADIUS[stage], "scale": round(MODEL_RADIUS[stage] / rad, 5),
                          "angle": float(opts.get("angle", 0))})
        elif "body" in opts:
            entry.update({"pivot": [float(opts["body"][0] - l), float(opts["body"][1] - t)], "radius": float(opts["radius"])})
        else:
            solid = full[t:b, l:r, 3] > 128
            cy, cx = nd.center_of_mass(solid)
            ys = np.nonzero(solid.any(axis=1))[0]
            entry.update({"pivot": [round(cx, 1), round(cy, 1)], "radius": round((ys.max() - ys.min() + 1) / 2, 1)})
        # Reconstruction on the sheet's own cream must give back the sheet's pixels.
        al = full[t:b, l:r, 3:4] / 255.0
        back = full[t:b, l:r, :3] * al + bg[t:b, l:r] * (1 - al)
        orig = np.where(mask[t:b, l:r, None] | (al > 0), a[t:b, l:r], bg[t:b, l:r])
        err = np.abs(back - orig).max(axis=2)
        entry["_err"] = (float(np.percentile(err, 99.9)), float(err.max()))
        print(f"{rel}: {img.size} err99.9={entry['_err'][0]:.1f} max={entry['_err'][1]:.1f}" +
              (f" ball r={entry['radius']} ({entry['stage']})" if "stage" in entry else ""))
        out.append(entry)
    return out




def contact(entries: list[dict]) -> None:
    """build/art/cast_raster/poses_contact.png: every pose on mid-blue with its pivot and ball, then edge crops."""
    crops = ("full", "mega", "story_crack_puff", "oh_no", "soaked", "tv_wink", "crying", "boost")
    items = []
    for e in entries:
        items.append({"image": Image.open(OUT / e["texture"].removeprefix("res://assets/cast/")).convert("RGBA"),
                      "label": f"{e['char']}/{e['name']}" + (" [prop]" if e["with_prop"] else ""),
                      "pivot": e.get("pivot"), "radius": e.get("radius"), "crop": e["name"] in crops})
    contact_sheet.labelled(items, BUILD / "poses_contact.png", thumb=300, crop_px=260, crop_cols=5)


def main() -> None:
    entries = cut_all(OUT, SHEETS, cut_sheet)
    manifest = {}
    for e in entries:
        e.pop("_err")
        manifest.setdefault(e.pop("char"), {})[e.pop("name")] = e
    contact([{**v, "char": c, "name": n} for c, ps in manifest.items() for n, v in ps.items()])
    # Only the characters cut here: game/assets/cast/ also holds other tools' folders (puff_anim, bend).
    for char in manifest:
        for old in (GAME / char).glob("*.png") if (GAME / char).exists() else []:
            if not (OUT / old.relative_to(GAME)).exists():
                old.unlink()
                Path(f"{old}.import").unlink(missing_ok=True)
    for f in OUT.rglob("*.png"):
        dest = GAME / f.relative_to(OUT)
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(f, dest)
        set_import(Path(f"{dest}.import"))
    (GAME / "poses.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
