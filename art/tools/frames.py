"""Helpers shared by the frame-animation cutters (sprites, hazard_anims, cast_raster): grey windows, registration by
phase correlation, Puff's ball, and copying the staged frames into game/assets."""
import json
import shutil
from pathlib import Path

import numpy as np
from scipy import ndimage as nd
from skimage.registration import phase_cross_correlation

import matting
from godot_import import set_import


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


def register_to(ref: dict, frames: list[dict], box: tuple[int, int, int, int]) -> None:
    """Moves every frame's pivot onto the point that matches the reference frame's, by phase correlation on the part of
    the drawing inside `box` (x0, y0, x1, y1 around the pivot)."""
    hann = np.outer(np.hanning(box[3] - box[1]), np.hanning(box[2] - box[0]))
    ref_win = window(grey(ref["rgba"]), ref["pivot"], box) * hann
    for f in frames:
        start = (round(f["pivot"][0]), round(f["pivot"][1]))
        shift, _, _ = phase_cross_correlation(ref_win, window(grey(f["rgba"]), start, box) * hann, upsample_factor=20)
        f["pivot"] = (start[0] - float(shift[1]), start[1] - float(shift[0]))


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


def copy_to_game(manifest: dict, out: Path, game: Path) -> None:
    """Copies each animation's staged frames from `out` into `game` (dropping stale ones), imports them lossless with
    mipmaps and writes the manifest as game/anims.json."""
    for name in manifest:
        dest = game / name
        dest.mkdir(parents=True, exist_ok=True)
        for old in dest.glob("*.png"):
            if not (out / name / old.name).exists():
                old.unlink()
                Path(f"{old}.import").unlink(missing_ok=True)
        for f in sorted((out / name).glob("*.png")):
            shutil.copy2(f, dest / f.name)
            set_import(dest / f"{f.name}.import")
    (game / "anims.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8", newline="\n")
