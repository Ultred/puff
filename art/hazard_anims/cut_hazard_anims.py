"""Cuts the hazards' animation frames out of the approved ChatGPT sprite sheets, aligns them and writes frames/, the game
copies, game/assets/hazards/anim/anims.json and a preview GIF per animation at the game's size.

Usage: python art/hazard_anims/cut_hazard_anims.py   (needs Pillow, numpy, scipy, scikit-image)

Only cuts: the painted pixels are kept as they are, and each frame gets an alpha matte against the sheet's own white.
A sheet that isn't in art/approved/sprites/ yet is skipped and its animation left out of the manifest.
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
sys.path.insert(0, str(ROOT / "art" / "sprites"))
sys.path.insert(0, str(HERE))
import matting  # noqa: E402
import net_pieces  # noqa: E402
import trap_pieces  # noqa: E402
from cut_sprites import SEED, WEAK, cut, grey, window  # noqa: E402
from godot_import import set_import  # noqa: E402

SRC = ROOT / "art" / "approved" / "sprites"
OUT = HERE / "frames"
GAME = ROOT / "game" / "assets" / "hazards" / "anim"
HAZARDS = json.loads((ROOT / "game" / "data" / "hazards.json").read_text(encoding="utf-8"))["kinds"]
VIEWS = json.loads((ROOT / "game" / "data" / "views.json").read_text(encoding="utf-8"))["hazards"]

MIN_PIECE = 300  # a piece of strong paint smaller than this (px) is a speck, not part of a frame
SPECK = 40  # a loose mark handed to a frame by box (extras) must still be bigger than this
ALIGN_SHARE = 0.4  # the share of the frame's height registered on (its base or its top)

# Per animation: the sheet, its frame count (one row), playback, what stays still between frames ("bottom": the base a
# clam sits on; "top": a jellyfish's bell), what is measured, and the logic height a preview is drawn at. open: the
# holes in a lattice or mesh are cut see-through. trap / net: cut into pieces (trap_pieces.py, net_pieces.py).
ANIMS = {
    "clam_chomp": {"sheet": "clam_chomp.png", "count": 6, "fps": 14, "loop": False, "align": "bottom",
                   "measure": "lips", "close": [1, 2, 3, 4], "snap": [5, 6],
                   "preview_mouth_px": HAZARDS["clam"]["open_gap"]},
    "chef_trap": {"sheet": "chef_trap.png", "count": 5, "fps": 12, "loop": False, "align": "bottom", "open": True,
                  "extras": {4: [[1270, 400, 1345, 560]]}, "trap": {"snap": [4, 5], "ext": "chef_trap_ext.png", "inbetweens": "trap_close_inbetweens.png",
                           "mound": "trap_sand_mound.png"}},
    "trap_smash": {"sheet": "trap_smash.png", "count": 4, "fps": 9, "loop": False, "align": "bottom", "open": True,
                   "min_piece": 60, "register": False, "preview_height_px": 260,
                   "between": "trap_smash_inbetweens.png", "order": ["a0", "b0", "a1", "b1", "a2", "b2", "b3", "a3"]},
    "jelly_swim": {"sheet": "jelly_swim.png", "count": 8, "fps": 10, "loop": True, "align": "top",
                   "preview_height_px": HAZARDS["jelly"]["bell_px"] + HAZARDS["jelly"]["tentacles_px"]},
    "net_pieces": {"sheet": "net_pieces.png", "count": 4, "net": True},
}


def find_frames(a: np.ndarray, bg: np.ndarray, count: int, extras: dict, min_piece: int = MIN_PIECE) -> list[np.ndarray]:
    """Each frame's mask, left to right: every piece of strong paint bigger than a speck goes to the frame nearest it
    across (a tentacle strand drawn apart from the bell too), then grows through the faint paint joined to it. extras
    {frame (1-based): [[x0, y0, x1, y1], ...]} hands small loose marks in those sheet boxes to that frame (splinters
    drawn halfway to the next frame)."""
    d = np.abs(a - bg).max(axis=2)
    strong, n = nd.label(d > SEED)
    sizes = nd.sum(np.ones_like(d), strong, range(1, n + 1))
    xs = [c[1] for c in nd.center_of_mass(np.ones_like(d), strong, range(1, n + 1))]
    # The frames are the biggest pieces at least half a frame's width apart: a loose tentacle can outweigh a small bell.
    centres: list[float] = []
    for k in np.argsort(sizes)[::-1]:
        if all(abs(xs[k] - c) > a.shape[1] / count / 2 for c in centres):
            centres.append(xs[k])
        if len(centres) == count:
            break
    centres = np.array(sorted(centres))
    ys = [c[0] for c in nd.center_of_mass(np.ones_like(d), strong, range(1, n + 1))]
    seeds = np.zeros(d.shape, np.int32)
    for k in range(n):
        boxed = [f for f, boxes in extras.items() for x0, y0, x1, y1 in boxes
                 if x0 <= xs[k] < x1 and y0 <= ys[k] < y1 and sizes[k] >= SPECK]
        if boxed:
            seeds[strong == k + 1] = boxed[0]
        elif sizes[k] >= min_piece:
            seeds[strong == k + 1] = int(np.argmin(np.abs(centres - xs[k]))) + 1
    grown = matting.grow(seeds, d > WEAK)
    return [grown == k + 1 for k in range(count)]


def anchor(rgba: np.ndarray, align: str) -> tuple[float, float]:
    """The frame's still point before registration: the middle of its base or of its top."""
    ys, xs = np.nonzero(rgba[..., 3] > 128)
    y = ys.max() if align == "bottom" else ys.min()
    row = xs[ys == y]
    return float(row.mean()), float(y)


def register(frames: list[dict], align: str) -> None:
    """Moves every frame's pivot onto the point that matches frame 1's, by phase correlation on the still part (the
    base's or the top's share of the frame)."""
    ref = frames[0]
    h, w = ref["rgba"].shape[:2]
    reach = int(h * ALIGN_SHARE)
    box = (-w // 2, -reach, w // 2, 4) if align == "bottom" else (-w // 2, -4, w // 2, reach)
    hann = np.outer(np.hanning(box[3] - box[1]), np.hanning(box[2] - box[0]))
    ref_win = window(grey(ref["rgba"]), ref["pivot"], box) * hann
    for f in frames:
        start = (round(f["pivot"][0]), round(f["pivot"][1]))
        shift, _, _ = phase_cross_correlation(ref_win, window(grey(f["rgba"]), start, box) * hann, upsample_factor=20)
        f["pivot"] = (start[0] - float(shift[1]), start[1] - float(shift[0]))


def cream(col: np.ndarray) -> np.ndarray:
    """The shells' pale lip paint (bright and creamy; the glowing inside and the pink flesh have less green or blue)."""
    return (col[:, 0] > 235) & (col[:, 1] > 195) & (col[:, 2] > 150) & (col[:, 3] > 200)


def lips(rgba: np.ndarray) -> tuple[float, float]:
    """The mouth's opening (px) and its middle (y): from the lower lip (the lowest cream band) up to the next cream band
    above it (the upper lip; when wide open, the rim of the upper shell), the median over the columns around the
    middle, since the lips are scalloped."""
    w = rgba.shape[1]
    gaps, mids = [], []
    for x in range(w // 2 - 24, w // 2 + 25, 4):
        on = cream(rgba[:, x].astype(int))
        runs, y = [], 0
        while y < len(on):
            if on[y]:
                s = y
                while y < len(on) and on[y]:
                    y += 1
                if y - s >= 4:
                    runs.append((s, y))
            y += 1
        if len(runs) < 2:
            continue
        lower = runs[-1][0]
        above = [r for r in runs[:-1] if r[1] <= lower - 6]
        if above:
            gaps.append(lower - above[-1][1])
            mids.append((lower + above[-1][1]) / 2)
    return float(np.median(gaps)), float(np.median(mids))


def sheet_pieces(sheet: str, count: int, extras: dict | None = None,
                 min_piece: int = MIN_PIECE) -> tuple[np.ndarray, np.ndarray, list[np.ndarray]]:
    """The sheet, its white and the masks of its count pieces left to right."""
    a = np.asarray(Image.open(SRC / sheet).convert("RGB")).astype(np.float32)
    bg = matting.background(a)
    return a, bg, find_frames(a, bg, count, extras or {}, min_piece)


def cut_anim(spec: dict) -> list[dict]:
    a, bg, masks = sheet_pieces(spec["sheet"], spec["count"], spec.get("extras"), spec.get("min_piece", MIN_PIECE))
    frames = []
    for n, mask in enumerate(masks, 1):
        rgba, (l, t) = net_pieces.matte_piece(a, bg, mask) if spec.get("open") else cut(a, bg, mask)
        frames.append({"source_frame": n, "rgba": rgba, "pivot": anchor(rgba, spec["align"]),
                       "source_rect": [l, t, l + rgba.shape[1], t + rgba.shape[0]]})
    if spec.get("register", True):
        register(frames, spec["align"])
    if spec.get("between"):
        # In-betweens from a second sheet, cut the same way, woven in by spec["order"] (a = this sheet, b = the other).
        rest = {k: v for k, v in spec.items() if k not in ("between", "order")}
        sets = {"a": frames, "b": cut_anim(dict(rest, sheet=spec["between"]))}
        frames = [sets[o[0]][int(o[1:])] for o in spec["order"]]
    if spec.get("measure") == "lips":
        for f in frames:
            f["mouth_px"], f["mouth_y"] = lips(f["rgba"])
    return frames


def write(name: str, spec: dict, frames: list[dict]) -> dict:
    """Saves the frames as frames/<anim>/<n>.png and returns the anim's manifest entry."""
    (OUT / name).mkdir(parents=True, exist_ok=True)
    entry = {"frames": [], "fps": spec["fps"], "loop": spec["loop"]}
    if "trap" in spec:
        ext = None
        if (SRC / spec["trap"]["ext"]).exists():
            a, bg, masks = sheet_pieces(spec["trap"]["ext"], 3)
            ext = [net_pieces.matte_piece(a, bg, m)[0] for m in masks]
        between = None
        if (SRC / spec["trap"]["inbetweens"]).exists():
            between = cut_anim({"sheet": spec["trap"]["inbetweens"], "count": 4, "align": "bottom", "open": True})
        mound = None
        if (SRC / spec["trap"]["mound"]).exists():
            a, bg, masks = sheet_pieces(spec["trap"]["mound"], 1)
            mound = net_pieces.matte_piece(a, bg, masks[0])[0]
        entry.update(trap_pieces.cut_trap(frames, ext, OUT, name, [k - 1 for k in spec["trap"]["snap"]], between, mound))
    for n, f in enumerate(frames):
        Image.fromarray(f["rgba"], "RGBA").save(OUT / name / f"{n}.png", optimize=True)
        item = {"texture": f"res://assets/hazards/anim/{name}/{n}.png", "size": [f["rgba"].shape[1], f["rgba"].shape[0]],
                "pivot": [round(f["pivot"][0], 1), round(f["pivot"][1], 1)], "source_frame": f["source_frame"],
                "source_rect": f["source_rect"]}
        if "mouth_px" in f:
            item.update({"mouth_px": round(f["mouth_px"], 1), "mouth_y": round(f["mouth_y"], 1)})
        entry["frames"].append(item)
    # One size for the whole animation, so the drawings' own small size changes don't boil on screen.
    entry["size"] = [int(np.median([f["rgba"].shape[1] for f in frames])), int(np.median([f["rgba"].shape[0] for f in frames]))]
    for key in ("close", "snap"):
        if key in spec:
            entry[key] = [k - 1 for k in spec[key]]
    entry["source"] = f"art/approved/sprites/{spec['sheet']}"
    return entry


def preview(name: str, spec: dict, entry: dict) -> None:
    """preview_<anim>.gif: the animation at the game's logic size (1x, 960 x 540) on the game's water."""
    try:
        from sprite_previews import WATER, sprite, stamp  # reads the Puff rig, which can be mid-edit
    except (ImportError, KeyError) as err:
        print(f"{name}: preview skipped ({err!r})")
        return
    frames = [Image.open(OUT / name / f"{n}.png") for n in range(len(entry["frames"]))]
    if "preview_mouth_px" in spec:
        scale = spec["preview_mouth_px"] / entry["frames"][0]["mouth_px"]
    elif "bottom_jaw" in entry:
        scale = VIEWS["clam"]["width_px"] / entry["bottom_jaw"]["width"]
    else:
        scale = spec["preview_height_px"] / entry["size"][1]
    big = max(max(im.size) for im in frames) * scale
    side = int(big * 1.3)
    shots = []
    for im, f in zip(frames, entry["frames"]):
        canvas = Image.new("RGBA", (side, side), WATER)
        img, piv = sprite(im, f["pivot"], scale)
        at_y = side * 0.9 if spec["align"] == "bottom" else side * 0.1
        stamp(canvas, img, piv, (side / 2, at_y))
        shots.append(canvas.convert("RGB"))
    order = list(range(len(shots)))
    if not spec["loop"]:
        order = [0] * 6 + order + [len(shots) - 1] * 6
    ms = round(1000 / spec["fps"])
    shots[0].save(HERE / f"preview_{name}.gif", save_all=True, append_images=[shots[i] for i in order[1:]],
                  duration=ms, loop=0)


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
    if OUT.exists():
        shutil.rmtree(OUT)
    manifest = {}
    for name, spec in ANIMS.items():
        if not (SRC / spec["sheet"]).exists():
            print(f"{name}: {spec['sheet']} isn't in {SRC} yet, skipped")
            continue
        if spec.get("net"):
            manifest[name] = net_pieces.cut_net(*sheet_pieces(spec["sheet"], spec["count"]), OUT, name)
            print(f"{name}: " + ", ".join(f"{k} {v['size']} x{v['scale']}" for k, v in manifest[name].items()))
            continue
        frames = cut_anim(spec)
        manifest[name] = write(name, spec, frames)
        preview(name, spec, manifest[name])
        for n, f in enumerate(manifest[name]["frames"]):
            extra = f"  mouth {f['mouth_px']} px at y {f['mouth_y']}" if "mouth_px" in f else ""
            print(f"{name} {n}: {f['size'][0]}x{f['size'][1]} pivot {f['pivot']}{extra}")
    copy_to_game(manifest)


if __name__ == "__main__":
    main()
