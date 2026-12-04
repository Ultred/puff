"""Measurements on cut UI pieces (RGBA arrays): nails, 9-slice margins, fill spans and pivots. Used by cut_ui.py."""
import numpy as np
from scipy import ndimage as nd

NAIL_PAD = 8  # 9-slice margins end this far past a nail or a rounded end


def nails(rgba: np.ndarray) -> list[tuple]:
    """Boxes of the grey iron nails (low saturation, mid grey, about round) in a piece."""
    rgb = rgba[..., :3].astype(np.float32)
    grey = (rgb.max(axis=2) - rgb.min(axis=2) < 35) & (rgb.mean(axis=2) > 50) & (rgb.mean(axis=2) < 215)
    lab, _ = nd.label(nd.binary_closing(grey & (rgba[..., 3] > 250), iterations=2))
    boxes = [(s[1].start, s[0].start, s[1].stop, s[0].stop) for s in nd.find_objects(lab)]
    return [b for b in boxes if b[2] - b[0] >= 8 and b[3] - b[1] >= 8 and 0.5 < (b[2] - b[0]) / (b[3] - b[1]) < 2]


def nail_reach(rgba: np.ndarray) -> tuple[int, int]:
    """How far in from the nearest side the nails reach, across and down; the same on both sides, since a nail
    the detector misses on one side sits about where its partner does on the other."""
    h, w = rgba.shape[:2]
    boxes = nails(rgba)
    across = max(b[2] if b[0] < w / 2 else w - b[0] for b in boxes)
    down = max(b[3] if b[1] < h / 2 else h - b[1] for b in boxes)
    return int(across), int(down)


def water(rgba: np.ndarray) -> np.ndarray:
    """0..1 per pixel: how much a pixel is blue water (not the ticks or the outline)."""
    rgb = rgba[..., :3].astype(np.float32)
    return np.clip((rgb[..., 2] - rgb[..., 0] - 40.0) / 40.0, 0.0, 1.0) * (rgba[..., 3] / 255.0)


def nine(rgba: np.ndarray, kind: str) -> tuple[list[int], list[int] | None]:
    """9-slice margins [left, top, right, bottom] in source px, and for a meter the fill's span [x0, x1].
    nails: corners nailed, stretches both ways. bar: the O2 bar (its water span, rounded ends and nails).
    pill: a rounded bar."""
    h, w = rgba.shape[:2]
    if kind == "nails":
        across, down = nail_reach(rgba)
        return [across + NAIL_PAD, down + NAIL_PAD] * 2, None
    if kind == "bar":
        wet = water(rgba)
        cols = np.nonzero(wet.sum(axis=0) > 0.3 * wet.sum(axis=0).max())[0]
        rows = np.nonzero(wet.sum(axis=1) > 0.3 * wet.sum(axis=1).max())[0]
        cap = (rows[-1] - rows[0]) // 2
        across = max(nail_reach(rgba)[0], cols[0] + cap, w - cols[-1] + cap) + NAIL_PAD
        return [int(across), h // 2, int(across), h - h // 2], [int(cols[0]), int(cols[-1] + 1)]
    solid = np.nonzero((rgba[..., 3] > 128).any(axis=0))[0]
    cap = h // 2 + NAIL_PAD
    edge = h // 6  # the outline's thickness, so the fill starts inside it
    return [cap, h // 2, cap, h - h // 2], [int(solid[0] + edge), int(solid[-1] + 1 - edge)]


def pivot(rgba: np.ndarray, hanging: bool) -> list[float]:
    """The middle of the opaque paint, or for a hanging piece the top of its rope."""
    solid = rgba[..., 3] > 128
    cy, cx = nd.center_of_mass(solid)
    if hanging:
        return [round(float(cx), 1), float(np.nonzero(solid.any(axis=1))[0][0])]
    return [round(float(cx), 1), round(float(cy), 1)]
