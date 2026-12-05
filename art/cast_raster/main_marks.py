"""Which marks of a pose stay: the piece holding Puff's ball, and no thin-necked streaks or arcs attached to it."""
import numpy as np
from scipy import ndimage as nd

from matting import groups

MAIN_GAP = 0  # with main_only, marks within this many px of Puff's body stay with it (sharpening specks at the edge)
BRIDGE = 6  # with main_only, paint joined to the body only through a neck thinner than 2 x this is a mark, not body
MARK_MIN = 220  # such a mark is dropped from this many px; smaller ones (spike and fin tips) stay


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
