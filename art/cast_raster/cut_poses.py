"""Cuts every pose out of the approved ChatGPT character sheets in approved/ and writes poses/, poses.json and the contact sheet.

Usage: python art/cast_raster/cut_poses.py   (needs Pillow, numpy, scipy)

Only cuts: the painted pixels are kept as they are, and each pose gets an alpha matte against the sheet's own cream.
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from godot_import import set_import  # noqa: E402
from matting import groups  # noqa: E402

HERE = Path(__file__).resolve().parent
SRC = HERE / "approved"
OUT = HERE / "poses"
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
MAIN_GAP = 0  # with main_only, marks within this many px of Puff's body stay with it (sharpening specks at the edge)
BRIDGE = 6  # with main_only, paint joined to the body only through a neck thinner than 2 x this is a mark, not body
MARK_MIN = 220  # such a mark is dropped from this many px; smaller ones (spike and fin tips) stay
MODEL_RADIUS = {"small": 17, "half": 33, "full": 58}
# A squashed pose has no round ball to measure, so it is sized by its body's area at the half pose's area-to-ball ratio.
AREA_TO_BALL: dict[str, float] = {}

# Per sheet, the poses in grid order (rows top to bottom, left to right). Per pose: facing, with_prop, and for Puff
# the stage, a point inside his ball (sheet px) where the ball is measured, and the angle: the body's heading in the
# drawing, degrees clockwise (nose down) from level, measured by eye (the rig turns it back so a swap keeps the heading).
# main_only: keep only the piece holding the ball, so detached marks (stars, sweat, dashes, speed lines, sparkles) are
# dropped and the game draws its own effects; poses with a prop keep everything.
SHEETS = {
    "puff-base.png": {"char": "puff", "grid": (3, 1), "main_only": True, "poses": [
        ("small", {"stage": "small", "ball": (300, 515), "angle": -5}),
        ("half", {"stage": "half", "ball": (790, 500)}),
        ("full", {"stage": "full", "ball": (1340, 470)}),
    ]},
    "puff-actions.png": {"char": "puff", "grid": (4, 2), "main_only": True, "poses": [
        ("swim_up", {"stage": "half", "ball": (270, 230), "angle": -40}),
        ("drift", {"stage": "half", "ball": (615, 270), "angle": 30}),
        ("gulp", {"stage": "half", "ball": (1060, 270), "facing": "left"}),
        ("boost", {"stage": "half", "ball": (1530, 240), "angle": -20}),
        ("bonk", {"stage": "half", "ball": (190, 730), "fit": "area"}),
        ("mega", {"stage": "full", "ball": (600, 690), "angle": -10}),
        ("fever", {"stage": "half", "ball": (1110, 710), "angle": -12}),
        # Belly up with the face on the right: a left-facing body rolled over.
        ("faint", {"stage": "half", "ball": (1460, 740), "facing": "left", "angle": 180}),
    ]},
    "puff-story.png": {"char": "puff", "grid": (4, 2), "main_only": True, "assign": [((440, 700, 860, 880), "story_flight")],
                         "marks": [((1182, 482), "story_splash"), ((1137, 514), "story_splash"), ((1001, 521), "story_splash"),
                                   ((920, 547), "story_splash"), ((398, 745), "story_crack_puff")], "poses": [
        ("story_tank_bonk", {"stage": "small", "ball": (300, 290), "with_prop": "tank", "clip": 110}),
        ("story_star_eyes", {"stage": "half", "ball": (660, 260)}),
        ("story_cape_dream", {"stage": "half", "ball": (1090, 230)}),
        ("story_scream", {"stage": "half", "ball": (1560, 230)}),
        ("story_crack_puff", {"stage": "full", "ball": (200, 660), "with_prop": "cracked glass", "panel": True}),
        ("story_flight", {"stage": "small", "ball": (690, 590), "with_prop": "sushi conveyor"}),
        ("story_splash", {"stage": "small", "ball": (1100, 620), "with_prop": "ocean"}),
        ("story_rage", {"stage": "full", "ball": (1580, 660)}),
    ]},
    "crab.png": {"char": "crab", "grid": (3, 2), "poses": [
        ("neutral", {}),
        ("sigh_tank", {"with_prop": "tank", "body": (790, 360), "radius": 125}),
        ("oh_no", {}),
        ("blasted", {}),
        ("shop_counter", {"with_prop": "counter", "body": (770, 790), "radius": 120}),
        ("impressed", {}),
    ]},
    "chef.png": {"char": "chef", "grid": (3, 2), "marks": [((124, 550), "net_miss")], "poses": [
        ("arms_crossed", {}),
        ("chalkboard", {"with_prop": "chalkboard", "body": (650, 300), "radius": 220}),
        ("knife_point", {}),
        ("net_miss", {}),
        ("soaked", {}),
        ("offering", {"with_prop": "counter", "body": (1200, 750), "radius": 190}),
    ]},
    "blitz.png": {"char": "blitz", "grid": (3, 2), "poses": [
        ("smug", {}),
        ("rocket_wink", {}),
        ("tv_wink", {"with_prop": "tv", "body": (1270, 280), "radius": 170}),
        ("crying", {}),
        ("laughing", {}),
        ("glide_by", {}),
    ]},
}


def background(full: np.ndarray, med: np.ndarray | None = None) -> np.ndarray:
    """The sheet's cream at every pixel, smoothed from the bare paper around the poses (the sheets are a little uneven).
    `med` is the paper colour when the sheet's corners aren't bare paper."""
    a = full[::4, ::4]
    if med is None:
        med = np.median(np.concatenate([a[:30, :30].reshape(-1, 3), a[-30:, -30:].reshape(-1, 3)]), axis=0)
    paper = np.abs(a - med).max(axis=2) < 12
    for _ in range(3):
        bg = np.empty_like(a)
        for sigma, fallback in ((10, None), (50, med)):
            w = nd.gaussian_filter(paper.astype(np.float32), sigma)
            est = np.dstack([nd.gaussian_filter(a[..., c] * paper, sigma) for c in range(3)]) / np.maximum(w, 1e-6)[..., None]
            if fallback is None:
                bg[:] = est
                good = w > 0.05
            else:
                far = ~good
                bg[far] = est[far]
                bg[far & (w <= 1e-3)] = fallback
        paper = np.abs(a - bg).max(axis=2) < 5
    zoom = (full.shape[0] / bg.shape[0], full.shape[1] / bg.shape[1], 1)
    return nd.zoom(bg, zoom, order=1)[: full.shape[0], : full.shape[1]]


def grow(seeds: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """Spreads each seed label through the mask one pixel per step, so a piece goes to the pose it is joined to by paint."""
    lab = np.where(mask, seeds, 0)
    while True:
        g = nd.grey_dilation(lab, size=3)
        new = (lab == 0) & mask & (g > 0)
        if not new.any():
            return lab
        lab[new] = g[new]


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


def ball(a: np.ndarray, rgba: np.ndarray, hint: tuple, clip: int = 400) -> tuple[tuple[float, float], float, float]:
    """Puff's ball: the largest circle inside his warm body (with its outline) nearest the hint, in sheet px, and the
    radius of a circle with the body's area."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    luma = a @ np.array([0.299, 0.587, 0.114], np.float32)
    body = (((r > 140) & (r - b > 60)) | (luma < 110)) & (rgba[..., 3] > 128)
    yy, xx = np.mgrid[: body.shape[0], : body.shape[1]]
    body &= (yy - hint[1]) ** 2 + (xx - hint[0]) ** 2 < clip ** 2
    body = nd.binary_fill_holes(nd.binary_closing(body, iterations=2))
    lab, _ = nd.label(body)
    body = lab == lab[hint[1], hint[0]]
    edt = nd.distance_transform_edt(body)
    near = (yy - hint[1]) ** 2 + (xx - hint[0]) ** 2 < 90 ** 2
    y, x = np.unravel_index(np.argmax(np.where(near, edt, 0)), edt.shape)
    return (float(x), float(y)), float(edt[y, x]), float(np.sqrt(body.sum() / np.pi))


def main_piece(mask: np.ndarray, hint: tuple, name: str) -> np.ndarray:
    """The piece of the pose's marks that holds the ball at hint; every detached mark is dropped (and logged)."""
    lab, _ = groups(mask, MAIN_GAP)
    ys, xs = np.nonzero(mask)
    k = lab[ys[np.argmin((ys - hint[1]) ** 2 + (xs - hint[0]) ** 2)], xs[np.argmin((ys - hint[1]) ** 2 + (xs - hint[0]) ** 2)]]
    keep = lab == k
    gone, n = nd.label(mask & ~keep)
    big = [int(s) for s in nd.sum(np.ones_like(gone), gone, range(1, n + 1)) if s > 40]
    if big:
        print(f"  {name}: dropped {len(big)} detached marks ({', '.join(map(str, sorted(big, reverse=True)))} px)")
    return keep


def disk(r: int) -> np.ndarray:
    yy, xx = np.mgrid[-r : r + 1, -r : r + 1]
    return xx * xx + yy * yy <= r * r


def drop_bridged_marks(rgba: np.ndarray, hint: tuple, name: str) -> np.ndarray:
    """Clears marks the body touches only by a thin neck (speed streaks, motion arcs): the solid body opened by
    BRIDGE keeps its main piece; paint farther than that from it, in pieces over MARK_MIN px, goes. Returns the kept
    mask. Only alpha is cleared; no pixel is drawn."""
    paint = rgba[..., 3] > 0
    opened = nd.binary_opening(rgba[..., 3] > 128, structure=disk(BRIDGE))
    lab, _ = nd.label(opened)
    ys, xs = np.nonzero(opened)
    k = np.argmin((ys - hint[1]) ** 2 + (xs - hint[0]) ** 2)
    near = nd.binary_dilation(lab == lab[ys[k], xs[k]], structure=disk(BRIDGE + 2))
    rest, n = nd.label(paint & ~near, structure=np.ones((3, 3)))
    sizes = nd.sum(np.ones_like(rest), rest, range(1, n + 1))
    gone = np.isin(rest, [i + 1 for i, size in enumerate(sizes) if size > MARK_MIN])
    keep = paint & ~gone
    # Whatever the cut left floating on its own goes too.
    lab, _ = nd.label(keep, structure=np.ones((3, 3)))
    keep = lab == lab[int(hint[1]), int(hint[0])] if lab[int(hint[1]), int(hint[0])] else keep
    dropped = [int(s) for s in sizes if s > MARK_MIN]
    if dropped:
        print(f"  {name}: trimmed {len(dropped)} bridged marks ({', '.join(map(str, sorted(dropped, reverse=True)))} px)")
    rgba[~keep] = 0
    return keep


def cut_sheet(sheet: str, spec: dict) -> list[dict]:
    a = np.asarray(Image.open(SRC / sheet).convert("RGB")).astype(np.float32)
    bg = background(a)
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


BLUE = (58, 110, 165, 255)
DARK = (24, 22, 30, 255)
WHITE = (255, 255, 255, 255)


def contact(entries: list[dict]) -> None:
    """Every pose on mid-blue with its name, then 100% crops of edges on dark, blue and white."""
    thumb, gap, label = 300, 12, 16
    cols = 8
    rows = -(-len(entries) // cols)
    crops = [e for e in entries if e["name"] in ("full", "mega", "story_crack_puff", "oh_no", "soaked", "tv_wink", "crying", "boost")]
    cw = 260
    w = cols * (thumb + gap) + gap
    h = rows * (thumb + label + gap) + gap + 30 + 3 * (cw + gap) * ((len(crops) + 4) // 5)
    sheet = Image.new("RGBA", (w, h), BLUE)
    d = ImageDraw.Draw(sheet)
    for n, e in enumerate(entries):
        img = Image.open(OUT / e["texture"].removeprefix("res://assets/cast/"))
        k = min(thumb / img.width, thumb / img.height)
        t = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
        x, y = gap + (n % cols) * (thumb + gap), gap + (n // cols) * (thumb + label + gap)
        sheet.alpha_composite(t, (x + (thumb - t.width) // 2, y + (thumb - t.height) // 2))
        if "pivot" in e:
            px, py = x + (thumb - t.width) // 2 + e["pivot"][0] * k, y + (thumb - t.height) // 2 + e["pivot"][1] * k
            rad = e["radius"] * k
            d.ellipse((px - rad, py - rad, px + rad, py + rad), outline=(255, 255, 255, 160))
            d.line((px - 4, py, px + 4, py), fill=(255, 255, 255, 255))
            d.line((px, py - 4, px, py + 4), fill=(255, 255, 255, 255))
        d.text((x, y + thumb + 2), f"{e['char']}/{e['name']}" + (" [prop]" if e["with_prop"] else ""), fill=(255, 255, 255, 255))
    y0 = gap + rows * (thumb + label + gap) + 10
    d.text((gap, y0), "100% crops of the edges on dark, mid-blue and white:", fill=(255, 255, 255, 255))
    y0 += 20
    for n, e in enumerate(crops):
        img = Image.open(OUT / e["texture"].removeprefix("res://assets/cast/"))
        cx, cy = img.width // 2, img.height // 3
        box = (max(0, cx - img.width // 3 - cw // 2), max(0, cy - cw // 2))
        crop = img.crop((box[0], box[1], box[0] + cw, box[1] + cw))
        for j, colour in enumerate((DARK, BLUE, WHITE)):
            tile = Image.new("RGBA", (cw, cw), colour)
            tile.alpha_composite(crop)
            sheet.alpha_composite(tile, (gap + (n % 5) * (cw + gap) * 1, y0 + ((n // 5) * 3 + j) * (cw + gap)))
    sheet.convert("RGB").save(HERE / "poses_contact.png", optimize=True)


def main() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    entries = []
    for sheet, spec in SHEETS.items():
        entries += cut_sheet(sheet, spec)
    manifest = {}
    for e in entries:
        e.pop("_err")
        manifest.setdefault(e.pop("char"), {})[e.pop("name")] = e
    (HERE / "poses.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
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
    shutil.copy2(HERE / "poses.json", GAME / "poses.json")


if __name__ == "__main__":
    main()
