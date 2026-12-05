"""The Chef's trap in pieces, all in texture px.

From chef_trap.png: the open frame's top jaw (with its knot and bandana) and bottom jaw (cut under its rim slat), and
the snapped and bounce frames cut the same way. From chef_trap_ext.png: the cage section (a seamless tile), the top cap
(the beam at the surface) and the base's foot (in the sand). The view stacks them by the core's live gap: cap at the
surface + sections + top jaw (teeth on the gap's top edge); bottom jaw (teeth on its bottom edge) + sections + foot on
the floor. Each piece records its teeth line or joins, its centre across, its rope and its scale against the jaws;
where the pieces meet is trap_joins.py.
"""
from pathlib import Path

import numpy as np
from PIL import Image

import trap_joins
from trap_jaws import SOLID, jaws, open_bottom, open_rows, snapped, spans
from tiles import seamless

FULL = 0.95  # a row this share of the widest is part of the full-width body (a rim)
MOUND_FADE = 40  # rows the sand mound fades out over at its foot
SAND_FLARE = 1.15  # the foot's sand disc starts where a row is this much wider than the foot's body


def section(piece: np.ndarray, rim: float) -> tuple[np.ndarray, dict]:
    """The cage section as a seamless tile, scaled so its width at its slat's foot is the bottom jaw's rim there (rim,
    jaw px); outline_row is where that slat's bottom outline starts, the row a join under a slat lines up with."""
    tile, start, period, diff = seamless(piece, 60, 300)
    outline = trap_joins.tile_outline(tile)
    width, mid = spans(tile)
    scale = rim / float(width[outline - 1])
    return tile, {"period": period, "seam_diff": round(diff, 4), "source_row": start, "outline_row": outline,
                  "centre_x": round(float(np.median(mid[width > 0])), 1), "scale": round(scale, 4),
                  "rope_x": trap_joins.rope_x(tile)}


def cap(piece: np.ndarray, scale: float) -> tuple[np.ndarray, dict]:
    """The top cap cut under its beam (its lattice skirt left off, the cut feathered); the beam's middle sits on the
    surface and the sections run up behind it."""
    cover, _, width = trap_joins.rows(piece)
    beam = np.nonzero((cover >= trap_joins.PLANK_COVER) & (width >= width.max() * 0.9))[0]
    end = int(beam.max()) + 1
    out = trap_joins.feather(piece[:end + trap_joins.FEATHER], False, True)
    _, mid = spans(out)
    return out, {"surface_y": round(float(beam.mean()), 1), "join_y": end - trap_joins.FEATHER,
                 "centre_x": round(float(mid[int(beam.mean())]), 1), "scale": scale}


def foot(base: np.ndarray, scale: float) -> tuple[np.ndarray, dict]:
    """The base's foot: from the outline over its rim slat (the teeth and posts above it left off) down to where the
    pale sand disc flares out under it, both cuts feathered; floor_y is its bottom, set on the floor."""
    cover, _, width = trap_joins.rows(base)
    top_rows = int(len(cover) * 0.6)
    # The rim is the first solid row across: the teeth and corner posts above it span as wide but leave gaps.
    rim = int(np.argmax((cover[:top_rows] >= FULL) & (width[:top_rows] >= width[:top_rows].max() * 0.9)))
    top = trap_joins.outline_above(base, rim)
    body = float(np.median(width[rim:top_rows]))
    sand = rim + int(np.argmax(width[rim:] > body * SAND_FLARE))
    out = trap_joins.feather(base[top:sand], True, True)
    _, mid = spans(out)
    solid = rim - top + trap_joins.FEATHER
    return out, {"join_y": solid, "floor_y": len(out) - 1, "centre_x": round(float(mid[solid]), 1),
                 "scale": scale, "rope_x": trap_joins.rope_x(out)}


def mound(piece: np.ndarray) -> tuple[np.ndarray, dict]:
    """The sand mound kept as cut (its thin edges stay soft): trough_x/trough_y are the lowest point of its dip (the
    middle between the humps) in px, bottom_y its lowest solid row; the trap's foot is set into the dip."""
    drawn = piece[..., 3] >= SOLID
    cols = np.nonzero(drawn.any(axis=0))[0]
    top = np.where(drawn.any(axis=0), drawn.argmax(axis=0), 0).astype(np.float32)
    span = cols.max() - cols.min()
    lo, hi = int(cols.min() + span * 0.3), int(cols.max() - span * 0.3)
    smooth = np.convolve(top[lo:hi], np.ones(31) / 31, "same")[15:-15]
    at = lo + 15 + int(np.argmax(smooth))
    rows = np.nonzero(drawn.any(axis=1))[0]
    # The painting's pale paper fringe along its foot melts away over MOUND_FADE rows instead of ending in a line.
    piece = piece.copy()
    low = int(rows.max())
    ramp = np.linspace(1.0, 0.0, MOUND_FADE)
    piece[low - MOUND_FADE + 1:low + 1, :, 3] = (piece[low - MOUND_FADE + 1:low + 1, :, 3] * ramp[:, None]).astype(np.uint8)
    piece[low + 1:, :, 3] = 0
    return piece, {"trough_x": at, "trough_y": int(top[at]), "bottom_y": int(rows.max())}


def cut_trap(frames: list[dict], ext_pieces: list[np.ndarray] | None, out: Path, name: str, snap: list[int],
             between: list[dict] | None = None, mound_piece: np.ndarray | None = None) -> dict:
    """Saves the trap's pieces as <out>/<name>/<piece>.png and returns their manifest entries. between: the closing
    in-betweens, in order; those with open water between the jaws give more top jaws (top_jaw_1, ... the view picks by
    the live gap), the ones whose teeth already overlap give snapped-style pairs (approach_1, ...) that play just before
    the snap."""
    full, _, _, outline = open_bottom(frames[0])
    rim = float(spans(full)[0][outline - 1])
    pieces = {}
    section_w = rim
    if ext_pieces is not None:
        pieces["section"] = section(ext_pieces[0], rim)
        scale = pieces["section"][1]["scale"]
        pieces["cap"] = cap(ext_pieces[1], scale)
        pieces["foot"] = foot(ext_pieces[2], scale)
    pieces.update(jaws(frames[0], section_w))
    for k in snap:
        pieces[f"snap_{k}"] = snapped(frames[k], section_w)
    if mound_piece is not None:
        pieces["mound"] = mound(mound_piece)
    closing, approach = ["top_jaw"], []
    for frame in between or []:
        if open_rows(frame["rgba"]) > 4 and not approach:
            closing.append(f"top_jaw_{len(closing)}")
            piece, info = jaws(frame, section_w)["top_jaw"]
            # The in-betweens are drawn a little bigger than the open frame: fit shrinks them to its rim.
            below, _, _, outline = open_bottom(frame)
            pieces[closing[-1]] = (piece, {**info, "fit": round(rim / float(spans(below)[0][outline - 1]), 4)})
        else:
            approach.append(f"approach_{len(approach) + 1}")
            piece, info = snapped(frame, section_w)
            pieces[approach[-1]] = (piece, {**info, "fit": round(rim / float(spans(piece)[0][info["bottom_join"] - 1]), 4)})
    (out / name).mkdir(parents=True, exist_ok=True)
    entries = {}
    for key, (img, info) in pieces.items():
        Image.fromarray(np.ascontiguousarray(img), "RGBA").save(out / name / f"{key}.png", optimize=True)
        entries[key] = {"texture": f"res://assets/hazards/anim/{name}/{key}.png",
                        "size": [img.shape[1], img.shape[0]], **info}
    entries["snap"] = [f"snap_{k}" for k in snap]
    entries["closing"] = closing
    entries["approach"] = approach
    return entries
