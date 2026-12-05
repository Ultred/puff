"""Measuring the Chef's trap frames: the jaws' teeth lines, the open water between them, the knot and the bite, and the
open and snapped jaws cut apart. trap_pieces.py builds the cage pieces and the manifest entry from these."""
import numpy as np

import trap_joins
from cut_sprites import PAD

SOLID = 128
TEETH_SHARE = 0.5  # the teeth line is read across the middle half of a jaw (the side posts stand taller)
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
