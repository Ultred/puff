"""The fishing net in pieces (art/approved/sprites/net_pieces.png): a top rope with floats and the bandana, a mesh tile
that repeats down, a bottom edge with weights, and the bulged mesh for a hit. The mesh's holes are cut see-through.

The tile is cut between two knot rows exactly one repeat apart (the rows that match best), so a stack of tiles has no
seam; the other pieces get the scale that makes their mesh pitch the tile's and where they join it, in texture px.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import matting
from cut_sprites import PAD
from tiles import seamless

PIECES = ["top", "tile", "bottom", "bulge"]  # left to right on the sheet
# The rows of each piece that are plain mesh (the top's floats and rope, the bottom's weights left out), as shares.
MESH_ROWS = {"top": (0.65, 1.0), "tile": (0.0, 1.0), "bottom": (0.0, 0.4), "bulge": (0.0, 1.0)}
CREAM = {"solid_at": 70.0, "hole_paint": 6.0, "hole_frac": 0.5}
SOLID = 128


def matte_piece(a: np.ndarray, bg: np.ndarray, mask: np.ndarray) -> tuple[np.ndarray, tuple[int, int]]:
    """The piece's RGBA with every enclosed gap of plain paper (a mesh's or lattice's holes) see-through, trimmed with
    PAD px, and its top-left in the sheet."""
    ys, xs = np.nonzero(nd.binary_dilation(mask, iterations=PAD + 2))
    t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    aa, bb, mm = a[t:b, l:r], bg[t:b, l:r], mask[t:b, l:r]
    _, gaps, _ = matting.paper_holes(aa, bb, mm, CREAM["solid_at"])
    sub = matting.matte(aa, bb, mm, CREAM["solid_at"], CREAM["hole_paint"], CREAM["hole_frac"], clear=gaps > 0)
    ys, xs = np.nonzero(sub[..., 3])
    t2, l2 = max(ys.min() - PAD, 0), max(xs.min() - PAD, 0)
    return sub[t2:ys.max() + PAD + 1, l2:xs.max() + PAD + 1], (int(l + l2), int(t + t2))


def left_edge(rgba: np.ndarray) -> float:
    """The median first drawn column over the drawn rows: the mesh's left side, which the bulge keeps flat."""
    drawn = rgba[..., 3] >= SOLID
    return float(np.median([np.argmax(row) for row in drawn if row.any()]))


def phase(piece: np.ndarray, tile: np.ndarray) -> int:
    """The row of the tile's repeat that the piece's first row matches (on the piece's flat left half), so the piece
    sits on the tile grid."""
    period = tile.shape[0]
    half = min(piece.shape[1], tile.shape[1]) // 2
    p = piece[:, :half, 3].astype(np.float32) / 255.0
    t = tile[:, :half, 3].astype(np.float32) / 255.0
    rows = min(len(p), period * 2)
    diffs = [float(np.abs(p[:rows] - t[(np.arange(rows) + o) % period]).mean()) for o in range(period)]
    return int(np.argmin(diffs))


def mesh_pitch(img: np.ndarray, key: str) -> float:
    """One diamond's width: the spacing whose first three multiples line up best with the coverage's autocorrelation
    (a single peak is ambiguous: knots sit at half a diamond on alternate rows, and weights or floats add their own)."""
    lo, hi = MESH_ROWS[key]
    rows = img[int(len(img) * lo):int(len(img) * hi), :, 3]
    # The bulge's right side curves away, so only its flat left half is read.
    rows = rows[:, :img.shape[1] // 2] if key == "bulge" else rows
    profile = (rows >= SOLID).sum(axis=0).astype(np.float64)
    profile -= profile.mean()
    corr = np.correlate(profile, profile, "full")[len(profile) - 1:]
    corr /= corr[0]
    spacings = np.arange(60.0, 120.0, 0.25)
    reach = [k for k in (1, 2, 3) if 120 * k < len(corr)]
    score = [np.mean([np.interp(k * s, np.arange(len(corr)), corr) for k in reach]) for s in spacings]
    return float(spacings[int(np.argmax(score))])


def cut_net(a: np.ndarray, bg: np.ndarray, masks: list[np.ndarray], out: Path, name: str) -> dict:
    """The four pieces' masks left to right. Saves <out>/<name>/<piece>.png and a 6-tile stack check, and returns
    their manifest entries: each piece's scale makes its mesh pitch across the tile's; left_x lines the pieces' left sides
    up; the bulge's phase puts it on the tile grid."""
    cut = {key: matte_piece(a, bg, m)[0] for key, m in zip(PIECES, masks)}
    tile, start, period, diff = seamless(cut["tile"])
    cut["tile"] = tile
    across = mesh_pitch(tile, "tile")
    entries = {}
    (out / name).mkdir(parents=True, exist_ok=True)
    for key, img in cut.items():
        Image.fromarray(np.ascontiguousarray(img), "RGBA").save(out / name / f"{key}.png", optimize=True)
        own = mesh_pitch(img, key)
        entries[key] = {"texture": f"res://assets/hazards/anim/{name}/{key}.png", "size": [img.shape[1], img.shape[0]],
                        "pitch_px": round(float(own), 1), "scale": round(float(across / own), 3),
                        "left_x": round(left_edge(img), 1)}
    entries["tile"].update({"period": period, "seam_diff": round(diff, 4), "source_row": start})
    entries["bulge"]["phase"] = phase(cut["bulge"], tile)
    Image.fromarray(np.concatenate([tile] * 6), "RGBA").save(out / f"{name}_tile_stack.png")
    return entries
