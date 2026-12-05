"""Cuts items out of an approved ChatGPT sheet (a grid of cells on paper, or a transparent render): finds each item's
marks, mattes them against the sheet's own background and returns the cuts with their pivots. Used by cut_assets.py and
cut_world.py, which say where the sheets are and where the cuts go (configure)."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import matting

PAD = 3
GAP = 4  # marks closer than this belong to one piece
TRIM_ALPHA = 8  # a transparent render is trimmed to its paint above this alpha; fainter is the render's haze
SPECK = 120  # px; paper-coloured specks this small and ringed by ink are paint (tooth tips, highlights)
CREAM = {"weak": 6.0, "seed": 40.0, "reach": 8, "solid_at": 70.0, "hole_paint": 6.0, "hole_frac": 0.5}
TEAL = {"weak": 8.0, "seed": 40.0, "reach": 40, "solid_at": 110.0, "hole_paint": 30.0, "hole_frac": 0.9}

SRC = Path()  # where the sheets are
OUT = Path()  # where the cuts are staged


def configure(src: Path, out: Path) -> None:
    global SRC, OUT
    SRC, OUT = src, out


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
    sheet's separate pieces (each with the specks within "pieces" px of it), top to bottom, hung on their middle. An
    empty cell (a drawing or row of the render left out) is skipped. Options: "alpha_floor" drops a glow haze fainter
    than it; "blobs" (px) finds each row's drawings as runs of painted columns (closer runs join) for a render whose
    drawings aren't evenly spaced, the n-th run being the row's n-th cell; "hang": "front" hangs each drawing on its
    paint's right edge at its middle height (a drawing registered on its front), "inner" on the left edge of its solid
    middle band at its cell's middle height (a crescent registered on its concave side; with "inner_frames" n, the later cells keep
    the nth's place in their cell, as the arc breaks up and drifts); "anim" may be a list, one per row or one per cell."""
    rgba = np.asarray(img.convert("RGBA")).copy()
    carry = 0.0
    if "alpha_floor" in spec:
        rgba[rgba[..., 3] < spec["alpha_floor"]] = 0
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
            if "blobs" in spec:
                runs = _runs(rgba[y0:y1, :, 3] > TRIM_ALPHA, int(spec["blobs"]))
                x0, x1 = runs[col] if col < len(runs) else (0, 0)
            mask[y0:y1, x0:x1] = True
            ys, xs = np.nonzero(mask & (rgba[..., 3] > TRIM_ALPHA))
            if not ys.size:
                ys, xs = np.array([y0, y1 - 1]), np.array([x0, x1 - 1])
            boxes.append((mask, ys.min(), xs.min(), ys.max() + 1, xs.max() + 1, ((col + 0.5) * w / cols, (row + 0.5) * h / rows)))
    out = []
    for c, (items, (mask, t, l, b, r, hang)) in enumerate(zip(spec["cells"], boxes)):
        anim = spec.get("anim")
        if isinstance(anim, list):
            anim = anim[c] if len(anim) == len(spec["cells"]) else anim[c // cols]
        if not items:
            continue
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
        if spec.get("hang") == "front":
            pivot = [float(bxs.max() + 1), round((bys.min() + bys.max() + 1) / 2, 1)]
        elif spec.get("hang") == "inner":
            if c < int(spec.get("inner_frames", len(spec["cells"]))):
                band = sub[len(sub) // 2 - 20:len(sub) // 2 + 20, :, 3] > 128
                inner = float(np.nonzero(band.mean(axis=0) > 0.9)[0].min())
                carry = l + inner - hang[0]
                pivot = [inner, pivot[1]]
            else:
                pivot = [hang[0] + carry - l, pivot[1]]
        out.append({"kind": spec["kind"], "name": name, "texture": f"res://assets/{rel}",
                    "size": [int(sub.shape[1]), int(sub.shape[0])], "pivot": pivot,
                    "source_sheet": f"art/approved/{sheet}", "source_rect": [int(l), int(t), int(r), int(b)],
                    "_visible": [int(np.ptp(bxs)) + 1, int(np.ptp(bys)) + 1], "_logic": logic, "_err": 0.0,
                    "_anim": anim})
        print(f"{rel}: {tuple(out[-1]['size'])} (own alpha)")
    return out


def _runs(painted: np.ndarray, gap: int) -> list[tuple[int, int]]:
    """The [start, end) x spans of a band's painted columns, spans closer than `gap` px joined, left to right."""
    lab, n = nd.label(nd.binary_dilation(painted.any(axis=0), iterations=gap))
    w = painted.shape[1]
    return [(int(sl[0].start) + gap if sl[0].start > 0 else 0, int(sl[0].stop) - gap if sl[0].stop < w else w)
            for sl in nd.find_objects(lab)]


def cut_sheet(sheet: str, spec: dict) -> list[dict]:
    img = Image.open(SRC / sheet)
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
