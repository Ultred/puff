"""The Chef's trap in pieces, all in texture px.

From chef_trap.png: the open frame's top jaw (with its knot and bandana) and bottom jaw (without its sand), and the
snapped and bounce frames cut to the same two joins. From chef_trap_ext.png: the cage section (a seamless tile), the
top cap (the beam at the surface) and the base's foot (in the sand). The view stacks them by the core's live gap: cap at
the surface + sections + top jaw (teeth on the gap's top edge); bottom jaw (teeth on its bottom edge) + sections + foot
on the floor. Each piece records its teeth line or joins, its centre across, and its scale against the jaws.
"""
from pathlib import Path

import numpy as np
from PIL import Image

from cut_sprites import PAD
from tiles import seamless

SOLID = 128
TEETH_SHARE = 0.5  # the teeth line is read across the middle half of a jaw (the side posts stand taller)
FULL = 0.95  # a row this share of the widest is part of the full-width body (a dome's shoulders, a rim)
TOOTH = 25  # rows: about one tooth's height in the trap's frames
OPEN = 0.7  # a row across the jaws' middle this empty is open water between them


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


def dome(width: np.ndarray, start: int, end: int) -> int:
    """The first row in [start, end) at full width: where a top jaw's dome is wide enough for the sections to meet."""
    full = width[start:end].max() * FULL
    return start + int(np.argmax(width[start:end] >= full))


def bowl(width: np.ndarray, start: int) -> int:
    """The narrowest row of a bowl below start (its widest rim), before the sand flares out under it."""
    rim = start + int(np.argmax(width[start:int(len(width) * 0.6)]))
    end = int(len(width) * 0.92)
    return rim + int(np.argmin(width[rim:end]))


def split_row(rgba: np.ndarray) -> int:
    """The middle of the widest run of empty rows between the two open jaws."""
    empty = ~(rgba[..., 3] >= SOLID).any(axis=1)
    best, run, start = (0, 0), 0, 0
    for y, e in enumerate(empty):
        if e:
            start = y if run == 0 else start
            run += 1
            if run > best[0] and start > 0:
                best = (run, start)
        else:
            run = 0
    assert best[0] > 10, "the open trap's jaws should be drawn apart"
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


def jaws(frame: dict) -> dict:
    """The open frame's two jaws: the top one from its knot down, the bottom one down to its bowl's narrowest row."""
    rgba = frame["rgba"]
    split = split_row(rgba)
    top, l, _ = trim(rgba[knot(rgba) - 4:split])
    width, _ = spans(top)
    teeth_y = teeth(top, True)
    join = dome(width, 0, teeth_y)
    bottom_full, bl, _ = trim(rgba[split:])
    bwidth, _ = spans(bottom_full)
    bjoin = bowl(bwidth, 0)
    bottom = bottom_full[:bjoin + 1]
    bwidth, _ = spans(bottom)
    # Both jaws keep the open frame's own line-up: their centre is the frame's base middle, in each piece's px.
    centre = frame["pivot"][0]
    return {
        "top_jaw": (top, {"teeth_y": teeth_y, "join_y": join, "centre_x": round(centre - l, 1)}),
        "bottom_jaw": (bottom, {"teeth_y": teeth(bottom, False), "join_y": bjoin, "centre_x": round(centre - bl, 1),
                                "width": int(bwidth.max())}),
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
    luma = rgba[:, cols, :3].astype(np.float32) @ np.array([0.299, 0.587, 0.114], np.float32)
    light = luma > np.median(luma[start:end])
    flips = np.abs(np.diff(light.astype(np.int8), axis=1)).sum(axis=1).astype(np.float64)
    smooth = np.convolve(flips, np.ones(TOOTH) / TOOTH, "same")
    return float(start + np.argmax(smooth[start:end]))


def snapped(frame: dict) -> tuple[np.ndarray, dict]:
    """A shut frame cut from its knot to its bowl's narrowest row, with its joins and its bite (bite())."""
    rgba = frame["rgba"]
    cut, l, _ = trim(rgba[knot(rgba) - 4:])
    width, _ = spans(cut)
    top_join = dome(width, 0, len(width) // 2)
    # The bowl's narrowest row above the sand (a bounce frame's open bite is narrower still, higher up).
    low = int(len(width) * 0.62)
    bottom_join = low + int(np.argmin(width[low:int(len(width) * 0.92)]))
    cut = cut[:bottom_join + 1]
    return cut, {"top_join": top_join, "bottom_join": bottom_join, "bite_y": bite(cut, top_join, bottom_join),
                 "centre_x": round(frame["pivot"][0] - l, 1)}


def ext(pieces: list[np.ndarray], jaw_width: int) -> dict:
    """chef_trap_ext.png's section (a seamless tile), cap and foot, scaled so the section's slats are the jaws' width."""
    section, cap, base = pieces
    tile, start, period, diff = seamless(section, 60, 300)
    width, mid = spans(tile)
    scale = jaw_width / float(width.max())
    cwidth, cmid = spans(cap)
    beam = np.nonzero(cwidth >= cwidth.max() * 0.9)[0]
    cap_join = int(np.nonzero(cwidth >= cwidth.max() * 0.5)[0].max()) - 4
    # The rim is the first solid row across: the teeth and corner posts above it span as wide but leave gaps.
    cover = (base[..., 3] >= SOLID).sum(axis=1)
    top_rows = int(len(cover) * 0.6)
    rim = int(np.argmax(cover[:top_rows] >= cover[:top_rows].max() * FULL))
    foot, _, _ = trim(base[rim:])
    fwidth, fmid = spans(foot)
    return {
        "section": (tile, {"period": period, "seam_diff": round(diff, 4), "source_row": start,
                           "centre_x": round(float(np.median(mid[width > 0])), 1), "scale": round(scale, 4)}),
        "cap": (cap, {"surface_y": round(float(beam.mean()), 1), "join_y": cap_join,
                      "centre_x": round(float(cmid[int(beam.mean())]), 1), "scale": round(scale, 4)}),
        "foot": (foot, {"join_y": 6, "floor_y": int(np.nonzero(fwidth)[0].max()) - 12,
                        "centre_x": round(float(fmid[6]), 1), "scale": round(scale, 4)}),
    }


def cut_trap(frames: list[dict], ext_pieces: list[np.ndarray] | None, out: Path, name: str, snap: list[int]) -> dict:
    """Saves the trap's pieces as <out>/<name>/<piece>.png and returns their manifest entries."""
    pieces = jaws(frames[0])
    bottom = pieces["bottom_jaw"][1]
    for k in snap:
        pieces[f"snap_{k}"] = snapped(frames[k])
    if ext_pieces is not None:
        pieces.update(ext(ext_pieces, bottom["width"]))
    (out / name).mkdir(parents=True, exist_ok=True)
    entries = {}
    for key, (img, info) in pieces.items():
        Image.fromarray(np.ascontiguousarray(img), "RGBA").save(out / name / f"{key}.png", optimize=True)
        entries[key] = {"texture": f"res://assets/hazards/anim/{name}/{key}.png",
                        "size": [img.shape[1], img.shape[0]], **info}
    entries["snap"] = [f"snap_{k}" for k in snap]
    return entries
