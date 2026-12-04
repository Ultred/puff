"""Where the Chef's trap pieces meet, in texture px: the slat bands the joins are cut on, the vertical rope the pieces
line up by, and the feathered cut edges that overlap the piece behind instead of butting against it."""
import numpy as np

SOLID = 128
PLANK_COVER = 0.97  # a plank row is drawn right across the middle of its width
PLANK_LUMA = 100  # brighter than this is plank paint; darker, an ink outline or shadow
PLANK_ROWS = 8  # a plank is at least this tall
OUTLINE_PX = 6  # rows of a slat's ink outline kept under a cut
FEATHER = 5  # rows a cut edge fades over
LUMA = np.array([0.299, 0.587, 0.114], np.float32)


def rows(rgba: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Per row: how much of the middle 80% of its drawn width is drawn, the drawn pixels' mean luma, and the width."""
    drawn = rgba[..., 3] >= SOLID
    luma = rgba[..., :3].astype(np.float32) @ LUMA
    cover, shade, width = np.zeros(len(drawn)), np.zeros(len(drawn)), np.zeros(len(drawn))
    for y, row in enumerate(drawn):
        xs = np.nonzero(row)[0]
        if len(xs) == 0:
            continue
        width[y] = xs.max() - xs.min() + 1
        inner = slice(int(xs.min() + width[y] * 0.1), int(xs.max() - width[y] * 0.1) + 1)
        cover[y] = row[inner].mean() if row[inner].size else 0.0
        shade[y] = luma[y, inner][row[inner]].mean() if row[inner].any() else 0.0
    return cover, shade, width


def plank_outline(rgba: np.ndarray, start: int) -> int:
    """The first row at or below start where a plank (drawn right across, bright, PLANK_ROWS tall) gives way to its
    dark bottom outline: where a join under that slat is cut."""
    cover, shade, _ = rows(rgba)
    run = 0
    for y in range(start, len(cover)):
        if cover[y] >= PLANK_COVER and shade[y] >= PLANK_LUMA:
            run += 1
        elif run >= PLANK_ROWS and shade[y] < PLANK_LUMA:
            return y
        else:
            run = 0
    raise AssertionError("no slat with an outline under it")


def outline_above(rgba: np.ndarray, row: int) -> int:
    """The top of the ink outline over the plank that starts at row (rows drawn mostly across and dark)."""
    cover, shade, _ = rows(rgba)
    y = row
    while y > 0 and cover[y - 1] >= 0.8 and shade[y - 1] < PLANK_LUMA:
        y -= 1
    return y


def tile_outline(tile: np.ndarray) -> int:
    """The row of a cage tile where its slat's bottom outline starts (the tile repeats, so it is searched twice over)."""
    return plank_outline(np.concatenate([tile, tile]), 0) % len(tile)


def feather(rgba: np.ndarray, top: bool, bottom: bool) -> np.ndarray:
    """rgba with its cut top and/or bottom edge fading out over FEATHER rows."""
    out = rgba.copy()
    ramp = (np.arange(1, FEATHER + 1) / (FEATHER + 1))[:, None]
    if top:
        out[:FEATHER, :, 3] = (out[:FEATHER, :, 3] * ramp).astype(np.uint8)
    if bottom:
        out[-FEATHER:, :, 3] = (out[-FEATHER:, :, 3] * ramp[::-1]).astype(np.uint8)
    return out


def rope_x(rgba: np.ndarray) -> float:
    """The vertical rope down the cage's left side: across the left half, the band of columns that stays bright the
    most rows (the rope crosses over every slat and its outlines, which break a plank's columns)."""
    half = rgba[:, :rgba.shape[1] // 2]
    bright = (half[..., :3].astype(np.float32) @ LUMA > 150) & (half[..., 3] > 200)
    score = np.convolve(bright.mean(axis=0), np.ones(9) / 9, "same")
    return float(np.argmax(score))
