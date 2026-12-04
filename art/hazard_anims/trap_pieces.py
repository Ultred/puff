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
from cut_sprites import PAD
from tiles import seamless

SOLID = 128
TEETH_SHARE = 0.5  # the teeth line is read across the middle half of a jaw (the side posts stand taller)
FULL = 0.95  # a row this share of the widest is part of the full-width body (a rim)
TOOTH = 25  # rows: about one tooth's height in the trap's frames
OPEN = 0.7  # a row across the jaws' middle this empty is open water between them
MOUND_FADE = 40  # rows the sand mound fades out over at its foot
SAND_FLARE = 1.15  # the foot's sand disc starts where a row is this much wider than the foot's body


def trim(rgba: np.ndarray) -> tuple[np.ndarray, int, int]:
    """rgba cut to its drawn pixels plus PAD px of clear border, and the cut's top-left in rgba."""
    ys, xs = np.nonzero(rgba[..., 3])
    t, l = max(ys.min() - PAD, 0), max(xs.min() - PAD, 0)
    return rgba[t:ys.max() + PAD + 1, l:xs.max() + PAD + 1], int(l), int(t)


def spans(rgba: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Per row: the drawn width (first to last drawn px, 0 when empty) and its middle."""
    drawn = rgba[..., 3] >= SOLID
    width, mid = np.zeros(len(drawn)), np.zeros(len(drawn))
    for y, row in enumerate(drawn):
        xs = np.nonzero(row)[0]
        if len(xs):
            width[y], mid[y] = xs.max() - xs.min() + 1, (xs.max() + xs.min()) / 2
    return width, mid


def teeth(rgba: np.ndarray, down: bool) -> int:
    """The teeth tips' row across the middle of a jaw: the lowest drawn row of a top jaw, the highest of a bottom one."""
    drawn = rgba[..., 3] >= SOLID
    xs = np.nonzero(drawn.any(axis=0))[0]
    span = xs.max() - xs.min()
    cols = slice(int(xs.min() + span * (1 - TEETH_SHARE) / 2), int(xs.max() - span * (1 - TEETH_SHARE) / 2))
    rows = np.nonzero(drawn[:, cols].any(axis=1))[0]
    return int(rows.max() if down else rows.min())


def dome(width: np.ndarray, start: int, end: int, wide: float) -> int:
    """The first row in [start, end) at least `wide` across (else the widest row): where a jaw's rounded top is as wide
    as the cage section behind it, so the section's sides stay hidden."""
    reached = np.nonzero(width[start:end] >= wide)[0]
    return start + int(reached[0] if len(reached) else np.argmax(width[start:end]))


def open_rows(rgba: np.ndarray) -> int:
    """How many empty rows lie between a frame's first and last drawn row (0 when its jaws overlap)."""
    empty = ~(rgba[..., 3] >= SOLID).any(axis=1)
    drawn = np.nonzero(~empty)[0]
    return int(empty[drawn.min():drawn.max()].sum())


def split_row(rgba: np.ndarray) -> int:
    """The middle of the widest run of empty rows between the two open jaws."""
    empty = ~(rgba[..., 3] >= SOLID).any(axis=1)
    drawn = np.nonzero(~empty)[0]
    best, run, start = (0, 0), 0, 0
    for y, e in enumerate(empty):
        if y < drawn.min() or y > drawn.max():
            continue
        if e:
            start = y if run == 0 else start
            run += 1
            if run > best[0] and start > 0:
                best = (run, start)
        else:
            run = 0
    assert best[0] > 4, "the open trap's jaws should be drawn apart"
    return best[1] + best[0] // 2


def knot(rgba: np.ndarray) -> int:
    """The row the rope's knot starts at: the first row much wider than the rope at the top."""
    width, _ = spans(rgba)
    top = int(np.nonzero(width)[0].min())
    thin = float(np.median(width[top + 2:top + 22]))
    y = top + 2
    while width[y] < thin * 1.6:
        y += 1
    return y


def open_bottom(frame: dict) -> tuple[np.ndarray, int, int, int]:
    """The open frame's bottom jaw (its sand included), its left in the frame, its teeth row and the row its rim
    slat's bottom outline starts."""
    rgba = frame["rgba"]
    full, left, _ = trim(rgba[split_row(rgba):])
    tips = teeth(full, False)
    return full, left, tips, trap_joins.plank_outline(full, tips)


def jaws(frame: dict, section_w: float) -> dict:
    """The open frame's two jaws: the top one from its knot down (the cage meets it where its dome is as wide as a
    section), the bottom one down to the outline under its rim slat, that edge feathered."""
    rgba = frame["rgba"]
    top, l, _ = trim(rgba[knot(rgba) - 4:split_row(rgba)])
    width, _ = spans(top)
    tips = teeth(top, True)
    join = dome(width, 0, tips, section_w)
    full, bl, bottom_tips, outline = open_bottom(frame)
    bottom = trap_joins.feather(full[:outline + trap_joins.OUTLINE_PX], False, True)
    # Both jaws keep the open frame's own line-up: their centre is the frame's base middle, in each piece's px.
    centre = frame["pivot"][0]
    return {
        "top_jaw": (top, {"teeth_y": tips, "join_y": join, "centre_x": round(centre - l, 1),
                          "rope_x": trap_joins.rope_x(top[join:])}),
        "bottom_jaw": (bottom, {"teeth_y": bottom_tips, "join_y": outline, "centre_x": round(centre - bl, 1),
                                "width": int(spans(full)[0][:outline].max()), "rope_x": trap_joins.rope_x(bottom)}),
    }


def bite(rgba: np.ndarray, start: int, end: int) -> float:
    """Where the jaws meet: in a bounce frame, the middle of the open gap still between them (the emptiest row
    across the middle); in a shut one, the rows that flip most often between pale wood and dark shadow (the zigzag of
    interlocked teeth), smoothed over a tooth's height."""
    drawn = rgba[..., 3] >= SOLID
    xs = np.nonzero(drawn.any(axis=0))[0]
    span = xs.max() - xs.min()
    cols = slice(int(xs.min() + span * 0.25), int(xs.max() - span * 0.25))
    cover = np.convolve(drawn[:, cols].mean(axis=1), np.ones(5) / 5, "same")
    if cover[start:end].min() < OPEN:
        return float(start + np.argmin(cover[start:end]))
    luma = rgba[:, cols, :3].astype(np.float32) @ trap_joins.LUMA
    light = luma > np.median(luma[start:end])
    flips = np.abs(np.diff(light.astype(np.int8), axis=1)).sum(axis=1).astype(np.float64)
    smooth = np.convolve(flips, np.ones(TOOTH) / TOOTH, "same")
    return float(start + np.argmax(smooth[start:end]))


def snapped(frame: dict, section_w: float) -> tuple[np.ndarray, dict]:
    """A shut frame cut from its knot to the outline under its bottom jaw's rim slat (feathered), with its joins, its
    bite (bite()) and its rope."""
    rgba = frame["rgba"]
    cut, l, _ = trim(rgba[knot(rgba) - 4:])
    width, _ = spans(cut)
    top_join = dome(width, 0, len(width) // 2, section_w)
    at = bite(cut, top_join, int(len(width) * 0.62))
    bottom_join = trap_joins.plank_outline(cut, int(at) + TOOTH)
    cut = trap_joins.feather(cut[:bottom_join + trap_joins.OUTLINE_PX], False, True)
    return cut, {"top_join": top_join, "bottom_join": bottom_join, "bite_y": at,
                 "centre_x": round(frame["pivot"][0] - l, 1), "rope_x": trap_joins.rope_x(cut[top_join:])}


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
