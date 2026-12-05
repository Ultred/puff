"""Cuts Puff's animation frames out of the approved ChatGPT sprite sheets, aligns them and writes frames/, the game copies,
game/assets/cast/puff_anim/anims.json, the consistency report and the previews.

Usage: python art/sprites/cut_sprites.py   (needs Pillow, numpy, scipy, scikit-image)

Only cuts: the painted pixels are kept as they are, and each frame gets an alpha matte against the sheet's own white.
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd
from skimage.registration import phase_cross_correlation

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "art" / "tools"))
sys.path.insert(0, str(ROOT / "art" / "cast_raster"))
import matting  # noqa: E402
from cut_poses import ball  # noqa: E402
from godot_import import set_import  # noqa: E402

SRC = ROOT / "art" / "approved" / "sprites"
OUT = HERE / "frames"
GAME = ROOT / "game" / "assets" / "cast" / "puff_anim"
PUFF = json.loads((ROOT / "game" / "data" / "puff.json").read_text(encoding="utf-8"))["size"]

WEAK = 6.0  # a pixel this far from the local white (max channel) is painted
SEED = 40.0  # each frame's body is found at this strength
SOLID = 70.0  # paint this strong (or dark ink) is opaque, as is everything inside the outlines
GAP = 3  # marks within this many px of each other are one piece when finding which piece is the body
PAD = 3
RIM = 2  # px of soft edge kept outside the solid body
OPAQUE = 248  # a transparent render's alpha from here up is the solid body

# Per animation: the sheet, its frame count (one row), playback, how frames are aligned, and the source frames left
# out (1-based) with the measured reason. Frames are written 0.. in the order kept. "more" adds sheets whose frames
# number on from the first's; "by_size" anims are shown by the model's size, so their frames are sorted small to big
# and each gets the size range its ball radius stands for.
ANIMS = {
    "puffup": {"sheet": "puff_puffup.png", "count": 6, "fps": None, "loop": False, "align": "ball",
               "drop": {}, "by_size": True},
    "boost": {"sheet": "puff_boost_deflate.png", "count": 6, "more": [("puff_deflate_inbetweens.png", 6)],
              "fps": None, "loop": False, "align": "ball", "by_size": True, "drop": {
                  5: "a near copy of 6 (ball radius within 3%); the strip ends on one small drawing",
                  11: "a near copy of 6 (ball radius within 3%), with a different grin, so it would flicker the face",
                  12: "a near copy of 6 (ball radius within 3%)",
                  7: "a near copy of 1 (ball radius 145 vs 146)",
                  9: "a near copy of 3 (ball radius 104 vs 103, shape differs by 6%)"}},
    "swim": {"sheet": "puff_swim.png", "count": 8, "fps": 12, "loop": True, "align": "face", "drop": {}},
    # Whole-body drawings swapped in for the full size (data/puff_rig.json "poses.swaps"); "clip" reaches the whole
    # ball of a drawing this much bigger than the strips' frames.
    # Big Puff in FEVER: a bouncy loop of the full spiky ball with star eyes.
    "fever_big": {"sheet": "puff_full_fever.png", "count": 4, "fps": 12, "loop": True, "align": "ball", "drop": {}, "clip": 900},
    # Charge to fierce (spikes swinging out, a tall overshoot in 3): played as a one-shot bridge between the two swaps.
    "charge_fierce": {"sheet": "puff_charge_to_fierce.png", "count": 5, "fps": 15, "loop": False, "align": "ball", "drop": {},
                      "clip": 900},
    "fierce": {"sheet": "puff_full_fierce.png", "count": 1, "fps": None, "loop": False, "align": "ball", "drop": {},
               "clip": 900},
    # FEVER: small Puff's happy wiggle with star eyes, a loop swapped in for the small and half sizes.
    # Four sheets of four, played in "order" (source frames numbered on across the sheets: A 1-4, B 5-8, C 9-12,
    # D 13-16), so the tilt and tail move on smoothly: A1 C1 B1 C2 A2 C3 B2 C4 A3 D1 B3 D2 A4 D3 B4 D4.
    "fever": {"sheet": "puff_fever.png", "count": 4, "more": [("puff_fever_inbetweens.png", 4),
              ("puff_fever_inbetweens_2.png", 4), ("puff_fever_inbetweens_3.png", 4)],
              "order": [1, 9, 5, 10, 2, 11, 6, 12, 3, 13, 7, 14, 4, 15, 8, 16],
              "fps": 15, "loop": True, "align": "ball", "drop": {}},
    "charge": {"sheet": "puff_full_charge.png", "count": 1, "fps": None, "loop": False, "align": "ball", "drop": {},
               "clip": 900},
}


def find_frames(a: np.ndarray, bg: np.ndarray, count: int) -> tuple[list[np.ndarray], list[str]]:
    """Each frame's mask, left to right: the body's piece only, so detached marks (dashes, specks) are dropped."""
    d = np.abs(a - bg).max(axis=2)
    strong, n = nd.label(d > SEED)
    sizes = nd.sum(np.ones_like(d), strong, range(1, n + 1))
    top = list(np.argsort(sizes)[::-1][:count] + 1)
    top.sort(key=lambda k: nd.center_of_mass(strong == k)[1])
    pieces, _ = matting.groups(d > WEAK, GAP)
    masks, dropped = [], []
    for k in top:
        piece = np.bincount(pieces[strong == k]).argmax()
        # Only the body's own connected paint: the pale specks the render's sharpening left near the outline are
        # separate pieces, and as pieces of their own they would turn opaque.
        lab, _ = nd.label(pieces == piece)
        masks.append(lab == np.bincount(lab[strong == k]).argmax())
    kept = np.any(masks, axis=0)
    gone, gn = nd.label((pieces > 0) & ~kept)
    for j, sl in enumerate(nd.find_objects(gone), 1):
        px = int((gone[sl] == j).sum())
        if px > 40:
            dropped.append(f"{px} px at {(sl[1].start, sl[0].start)}")
    return masks, dropped


def cut(a: np.ndarray, bg: np.ndarray, mask: np.ndarray) -> tuple[np.ndarray, tuple[int, int]]:
    """The frame's RGBA trimmed with PAD px of clear border, and its top-left in the sheet."""
    ys, xs = np.nonzero(nd.binary_dilation(mask, iterations=PAD + 2))
    t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    aa, bb, mm = a[t:b, l:r], bg[t:b, l:r], mask[t:b, l:r]
    # The body is its solid paint and ink with everything inside filled, plus a thin rim for the soft edge; pale
    # sharpening specks that touch the outline through faint haze would otherwise be filled in as opaque white.
    solid = mm & (matting.ink(aa, bb) | (np.abs(aa - bb).max(axis=2) > SOLID))
    body = nd.binary_fill_holes(nd.binary_closing(solid, iterations=2))
    sub = matting.matte(aa, bb, mm & nd.binary_dilation(body, iterations=RIM), SOLID, 0.0, 0.0)
    ys, xs = np.nonzero(sub[..., 3])
    t2, l2 = max(ys.min() - PAD, 0), max(xs.min() - PAD, 0)
    return sub[t2:ys.max() + PAD + 1, l2:xs.max() + PAD + 1], (int(l + l2), int(t + t2))


def grey(rgba: np.ndarray) -> np.ndarray:
    """Luma over mid-grey, so the registration sees the drawing, not the cut edge."""
    al = rgba[..., 3:4] / 255.0
    return ((rgba[..., :3] * al + 128.0 * (1 - al)) @ matting.LUMA).astype(np.float32)


def window(img: np.ndarray, centre: tuple[float, float], box: tuple[int, int, int, int]) -> np.ndarray:
    """img[centre + box] (x0, y0, x1, y1 relative to the centre), mid-grey where it runs off the texture."""
    cx, cy = int(round(centre[0])), int(round(centre[1]))
    x0, y0, x1, y1 = box
    out = np.full((y1 - y0, x1 - x0), 128.0, np.float32)
    sy, sx = slice(max(cy + y0, 0), min(cy + y1, img.shape[0])), slice(max(cx + x0, 0), min(cx + x1, img.shape[1]))
    out[sy.start - (cy + y0):sy.stop - (cy + y0), sx.start - (cx + x0):sx.stop - (cx + x0)] = img[sy, sx]
    return out


def face_box(r: float) -> tuple[int, int, int, int]:
    """The face and front of the body around the ball centre (eyes, brow, mouth); leaves out the tail and back fin."""
    return int(-0.2 * r), int(-1.05 * r), int(1.35 * r), int(0.75 * r)


def eyes(rgba: np.ndarray) -> tuple[float, float] | None:
    """The centre of the two eye whites (an independent landmark to check the registration by)."""
    c = rgba[..., :3].astype(np.float32)
    white = (rgba[..., 3] == 255) & (c @ matting.LUMA > 215) & (c.max(axis=2) - c.min(axis=2) < 45)
    lab, n = nd.label(white)
    if n < 2:
        return None
    sizes = nd.sum(white, lab, range(1, n + 1))
    two = np.argsort(sizes)[::-1][:2] + 1
    cy, cx = nd.center_of_mass(np.isin(lab, two))
    return float(cx), float(cy)


def register(frames: list[dict]) -> None:
    """Moves every frame's pivot onto the point that matches frame 1's ball centre, by phase correlation on the face,
    then measures the eye whites' residual offset against frame 1 after that alignment."""
    ref = frames[0]
    box = face_box(ref["radius"])
    hann = np.outer(np.hanning(box[3] - box[1]), np.hanning(box[2] - box[0]))
    ref_win = window(grey(ref["rgba"]), ref["pivot"], box) * hann
    ref_eye = eyes(ref["rgba"])
    for f in frames:
        start = (round(f["pivot"][0]), round(f["pivot"][1]))
        shift, _, _ = phase_cross_correlation(ref_win, window(grey(f["rgba"]), start, box) * hann, upsample_factor=20)
        f["ball_centre"] = f["pivot"]
        f["pivot"] = (start[0] - float(shift[1]), start[1] - float(shift[0]))
        e = eyes(f["rgba"])
        f["offset"] = [0.0, 0.0] if e is None or ref_eye is None else [
            round((e[0] - f["pivot"][0]) - (ref_eye[0] - ref["pivot"][0]), 1),
            round((e[1] - f["pivot"][1]) - (ref_eye[1] - ref["pivot"][1]), 1)]


def size_ranges(frames: list[dict]) -> None:
    """By size: sorted small to big, each frame stands for the model size a its ball radius draws (smallest a=0,
    biggest a=1, linear in radius between), and covers a up to halfway to each neighbour."""
    frames.sort(key=lambda f: f["radius"])
    r0, r1 = frames[0]["radius"], frames[-1]["radius"]
    for f in frames:
        f["a"] = (f["radius"] - r0) / (r1 - r0)
    for i, f in enumerate(frames):
        lo = 0.0 if i == 0 else (frames[i - 1]["a"] + f["a"]) / 2
        hi = 1.0 if i == len(frames) - 1 else (f["a"] + frames[i + 1]["a"]) / 2
        f["size_range"] = [round(lo, 3), round(hi, 3)]
        f["model_radius"] = round(PUFF["radius_min"] + (PUFF["radius_max"] - PUFF["radius_min"]) * f["a"], 1)


def cut_anim(name: str, spec: dict) -> list[dict]:
    frames = []
    for sheet, count in [(spec["sheet"], spec["count"])] + spec.get("more", []):
        frames += cut_sheet(name, sheet, count, len(frames), spec.get("clip", 300))
    if spec["align"] == "face":
        register(frames)
    else:
        for f in frames:
            f["offset"] = [0.0, 0.0]
    return frames


def has_alpha(img: Image.Image) -> bool:
    """True for a render that arrived on a transparent background (real alpha), cut as it is."""
    return img.mode == "RGBA" and img.getextrema()[3][0] == 0


def alpha_frames(rgba: np.ndarray, count: int) -> tuple[list[np.ndarray], list[str]]:
    """find_frames for a transparent sheet: the `count` biggest solid pieces left to right, each with the faint paint
    joined to it; loose marks are dropped."""
    al = rgba[..., 3]
    strong, n = nd.label(al > 128)
    sizes = nd.sum(np.ones_like(al), strong, range(1, n + 1))
    top = list(np.argsort(sizes)[::-1][:count] + 1)
    top.sort(key=lambda k: nd.center_of_mass(strong == k)[1])
    pieces, _ = matting.groups(al > 8, GAP)
    masks = [pieces == np.bincount(pieces[strong == k]).argmax() for k in top]
    kept = np.any(masks, axis=0)
    gone, _ = nd.label((pieces > 0) & ~kept)
    dropped = [f"{int((gone[sl] == j).sum())} px at {(sl[1].start, sl[0].start)}"
               for j, sl in enumerate(nd.find_objects(gone), 1) if (gone[sl] == j).sum() > 40]
    return masks, dropped


def cut_alpha(rgba: np.ndarray, mask: np.ndarray) -> tuple[np.ndarray, tuple[int, int]]:
    """A transparent sheet's frame as it is (only trimmed, with its edge colour decontaminated) and its top-left."""
    ys, xs = np.nonzero(mask)
    t, l = max(ys.min() - PAD, 0), max(xs.min() - PAD, 0)
    sub = rgba[t:ys.max() + PAD + 1, l:xs.max() + PAD + 1].copy()
    sub[~mask[t:ys.max() + PAD + 1, l:xs.max() + PAD + 1]] = 0
    # The renders leave the body at 251-254 alpha; a body must be fully solid, or the drawings behind ghost through.
    sub[..., 3][sub[..., 3] >= OPAQUE] = 255
    return matting.decontaminate(sub), (int(l), int(t))


def cut_sheet(name: str, sheet: str, count: int, first: int, clip: int) -> list[dict]:
    img = Image.open(SRC / sheet)
    transparent = has_alpha(img)
    whole = np.asarray(img.convert("RGBA"))
    a = whole[..., :3].astype(np.float32)
    bg = None if transparent else matting.background(a)
    masks, dropped = alpha_frames(whole, count) if transparent else find_frames(a, bg, count)
    for msg in dropped:
        print(f"  {name}: dropped a loose mark of {msg}")
    frames = []
    for n, mask in enumerate(masks, first + 1):
        rgba, (l, t) = cut_alpha(whole, mask) if transparent else cut(a, bg, mask)
        cy, cx = nd.center_of_mass(mask)
        full = np.zeros(a.shape[:2] + (4,), np.uint8)
        full[t:t + rgba.shape[0], l:l + rgba.shape[1]] = rgba
        (bx, by), rad, _ = ball(a, full, (int(cx), int(cy)), clip)
        frames.append({"source_frame": n, "rgba": rgba, "pivot": (bx - l, by - t), "radius": rad,
                       "source_rect": [l, t, l + rgba.shape[1], t + rgba.shape[0]], "sheet_ball": (bx, by),
                       "sheet": sheet})
    return frames


def write(name: str, spec: dict, frames: list[dict]) -> dict:
    """Saves the kept frames as frames/<anim>/<n>.png and returns the anim's manifest entry."""
    (OUT / name).mkdir(parents=True, exist_ok=True)
    entry = {"frames": [], "fps": spec["fps"], "loop": spec["loop"]}
    for n, f in enumerate(frames):
        Image.fromarray(f["rgba"], "RGBA").save(OUT / name / f"{n}.png", optimize=True)
        item = {"texture": f"res://assets/cast/puff_anim/{name}/{n}.png", "size": [f["rgba"].shape[1], f["rgba"].shape[0]],
                "pivot": [round(f["pivot"][0], 1), round(f["pivot"][1], 1)], "radius": round(f["radius"], 1),
                "offset": f["offset"], "source_frame": f["source_frame"], "source_rect": f["source_rect"],
                "sheet": f"art/approved/sprites/{f['sheet']}"}
        if "size_range" in f:
            item.update({"size_range": f["size_range"], "model_radius": f["model_radius"]})
        entry["frames"].append(item)
    if spec["loop"]:
        # One scale for the whole loop, so the drawings' own small size changes don't boil on screen.
        entry["radius"] = round(float(np.median([f["radius"] for f in frames])), 1)
        # Each frame is drawn the same size as the others: by the loop's radius, scaled with the square root of the
        # frame's body area against the median, so a drawing painted a little bigger doesn't pulse (its own ball radius
        # is kept as "ball_radius").
        areas = [float((f["rgba"][..., 3] > 128).sum()) for f in frames]
        for item, area in zip(entry["frames"], areas):
            scale = float(np.sqrt(area / np.median(areas)))
            item["ball_radius"], item["radius"] = item["radius"], round(entry["radius"] * scale, 1)
    entry["source"] = f"art/approved/sprites/{spec['sheet']}"
    entry["dropped_frames"] = {str(k): v for k, v in spec["drop"].items()}
    return entry


def copy_to_game(manifest: dict) -> None:
    for name in manifest:
        dest = GAME / name
        dest.mkdir(parents=True, exist_ok=True)
        for old in dest.glob("*.png"):
            if not (OUT / name / old.name).exists():
                old.unlink()
                Path(f"{old}.import").unlink(missing_ok=True)
        for f in sorted((OUT / name).glob("*.png")):
            shutil.copy2(f, dest / f.name)
            set_import(dest / f"{f.name}.import")
    (GAME / "anims.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    import sprite_previews
    import sprite_report
    if OUT.exists():
        shutil.rmtree(OUT)
    manifest, every, kept = {}, {}, {}
    for name, spec in ANIMS.items():
        frames = cut_anim(name, spec)
        every[name] = frames
        kept[name] = [f for f in frames if f["source_frame"] not in spec["drop"]]
        if "order" in spec:
            at = {f["source_frame"]: f for f in kept[name]}
            kept[name] = [at[k] for k in spec["order"] if k in at]
        if spec.get("by_size"):
            size_ranges(kept[name])
        manifest[name] = write(name, spec, kept[name])
    copy_to_game(manifest)
    report = sprite_report.report(every, kept, ANIMS)
    (HERE / "consistency.txt").write_text(report, encoding="utf-8")
    print(report)
    sprite_previews.previews(every, kept, manifest, PUFF)


if __name__ == "__main__":
    sys.path.insert(0, str(HERE))
    main()
