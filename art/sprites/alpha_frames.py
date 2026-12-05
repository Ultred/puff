"""Frames of a sheet that arrived on a transparent background: found by their solid pieces and cut as they are."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import matting  # noqa: E402

PAD = 3
GAP = 3  # marks within this many px of each other are one piece when finding which piece is the frame's own
OPAQUE = 248  # a transparent render's alpha from here up is the solid body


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
