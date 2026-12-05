"""Shared alpha matting for cutting painted items off a flat sheet background (cream paper or a dark colour).

Only cuts: painted pixels are kept as they are; edges and glows get alpha unmixed from the sheet's own background.
Needs Pillow, numpy, scipy.
"""
import numpy as np
from scipy import ndimage as nd

NOISE = 2.0  # channel differences this small are background, not paint
RIM = 6  # px from the opaque core where alpha also follows the nearest solid paint
MIN_ALPHA = 0.02
HALO_REACH = 3  # px from the solid paint where an edge pixel's colour is taken from that paint
HALO_LIFT = 24.0  # an edge pixel this much brighter than the solid paint beside it is paper, not paint
CLEAR = 0.15  # glass: alpha under this is a see-through gap; one enclosed by paint is a highlight
LUMA = np.array([0.299, 0.587, 0.114], np.float32)


def background(full: np.ndarray, flat: float = 12.0, med: np.ndarray | None = None, corners: int = 4) -> np.ndarray:
    """The sheet's background colour at every pixel, smoothed from the bare areas around the items (sheets are a little uneven).
    med: the bare background colour, for a sheet whose corners are covered by items (else taken from the corners:
    all 4, or `corners` = 2 for the top-left and bottom-right only)."""
    a = full[::4, ::4]
    if med is None:
        patches = [a[:30, :30], a[-30:, -30:], a[:30, -30:], a[-30:, :30]][:corners]
        med = np.median(np.concatenate([p.reshape(-1, 3) for p in patches]), axis=0)
    bare = np.abs(a - med).max(axis=2) < flat
    bg = np.empty_like(a)
    for _ in range(3):
        good = None
        for sigma, fallback in ((10, None), (50, med)):
            w = nd.gaussian_filter(bare.astype(np.float32), sigma)
            est = np.dstack([nd.gaussian_filter(a[..., c] * bare, sigma) for c in range(3)]) / np.maximum(w, 1e-6)[..., None]
            if fallback is None:
                bg[:] = est
                good = w > 0.05
            else:
                far = ~good
                bg[far] = est[far]
                bg[far & (w <= 1e-3)] = fallback
        bare = np.abs(a - bg).max(axis=2) < 5
    zoom = (full.shape[0] / bg.shape[0], full.shape[1] / bg.shape[1], 1)
    return nd.zoom(bg, zoom, order=1)[: full.shape[0], : full.shape[1]]


def decontaminate(rgba: np.ndarray) -> np.ndarray:
    """Straight-alpha RGBA cut off a light sheet, cleaned of the white it was cut against: an edge pixel within
    HALO_REACH of the solid paint that is paler than that paint (or paper white) takes the paint's colour and keeps its
    alpha, so no pale fringe survives at the edge; every fully transparent pixel carries the nearest solid colour
    instead of black or white, so Linear filtering and mipmaps pull in the neighbouring paint; and the faintest alpha
    (a trace of the paper) is dropped, tightening the edge by about a pixel. Pieces with no solid body are left alone."""
    alpha = rgba[..., 3].astype(np.float32)
    rgb = rgba[..., :3].astype(np.float32)
    # Paper-white specks left in the outermost pixels of the body are not solid paint (a stray one is dropped below,
    # the rest take the paint beside).
    inside = nd.distance_transform_edt(alpha >= 128.0)
    speck = (alpha >= 128.0) & (inside <= HALO_REACH - 0.5) & (rgb.min(axis=2) > 215.0)
    core = (alpha >= 230.0) & ~speck
    if core.sum() < 64:
        return rgba
    dist, (iy, ix) = nd.distance_transform_edt(~core, return_indices=True)
    near = rgb[iy, ix]
    pale = (rgb @ LUMA) > (near @ LUMA) + HALO_LIFT
    paper = rgb.min(axis=2) > 232.0
    edge = ~core & (dist <= HALO_REACH) & (pale | paper)
    out = rgba.copy()
    out[edge, :3] = near[edge].round().astype(np.uint8)
    clear = alpha < 1.0
    out[clear, :3] = near[clear].round().astype(np.uint8)
    beside = nd.uniform_filter(core.astype(np.float32), 3) * 9.0
    out[speck & (beside < 4.5), 3] = 0
    # Pale flecks farther out are loose paper, not paint.
    loose = ~core & (dist > HALO_REACH) & (alpha > 0.0) & (rgb.min(axis=2) > 200.0)
    out[loose, 3] = 0
    out[loose, :3] = near[loose].round().astype(np.uint8)
    faint = (alpha > 0.0) & (alpha < 14.0)
    out[faint, 3] = 0
    out[faint, :3] = near[faint].round().astype(np.uint8)
    return out


def is_dark(bg: np.ndarray) -> bool:
    return float(np.median(bg.reshape(-1, 3) @ LUMA)) < 128


def ink(a: np.ndarray, bg: np.ndarray) -> np.ndarray:
    """The brown-black outline ink: dark on paper; on a dark background, warmer than it with less green and blue."""
    if not is_dark(bg):
        return (a @ LUMA) < 120
    diff = a - bg
    return (diff[..., 0] > 30) & (diff[..., 1] < -8) & (diff[..., 2] < -25)


def paper_holes(a: np.ndarray, bg: np.ndarray, mask: np.ndarray, solid_at: float, flat: float = 10.0) -> tuple[np.ndarray, np.ndarray, dict]:
    """The item's body (its marks with every enclosed gap filled), a label per enclosed gap of plain background, and
    per gap label its area and how much of the ring around it is outline ink."""
    d = np.abs(a - bg).max(axis=2)
    inky = ink(a, bg)
    solid = mask & (inky | (d > solid_at))
    body = nd.binary_fill_holes(mask)
    gaps, _ = nd.label(body & ~nd.binary_dilation(solid, iterations=1))
    out = np.zeros_like(gaps)
    info = {}
    for k, sl in enumerate(nd.find_objects(gaps), 1):
        g = gaps[sl] == k
        if g.sum() <= 20 or np.median(d[sl][g]) >= flat:
            continue
        out[sl][g] = k
        big = tuple(slice(max(s.start - 5, 0), s.stop + 5) for s in sl)
        gg = gaps[big] == k
        ring = nd.binary_dilation(gg, iterations=4) & ~nd.binary_dilation(gg, iterations=1)
        info[k] = (int(g.sum()), float(inky[big][ring].mean()))
    return body, out, info


def matte(a: np.ndarray, bg: np.ndarray, mask: np.ndarray, solid_at: float, hole_paint: float, hole_frac: float,
          soft: bool = False, clear: np.ndarray | None = None, solid: np.ndarray | None = None) -> np.ndarray:
    """Straight-alpha RGBA for one item: opaque inside its outlines, soft edges and glows unmixed from the background.

    solid_at: paint this far from the background (max channel) is opaque, as is the outline ink.
    On paper, everything inside the outlines is paint (eye whites and teeth are often exactly the paper's colour);
    clear marks the enclosed gaps that are see-through instead (a net's mesh, gaps between tentacles or seaweed).
    On a dark sheet a gap enclosed by paint is opaque only when more than hole_frac of it is over hole_paint from the
    background; otherwise it is unmixed like a glow, so the background and haze inside rings stay see-through.
    soft: no opaque core at all (a cast shadow), only the unmix.
    solid: on paper, the opaque body itself (instead of mask with its gaps filled), for out-of-focus paint whose wide
    blur (in mask) and blurred gaps must stay an unmixed fade rather than fill in as opaque.
    The unmix only counts paint on the far side of the background (darker on paper, lighter on a dark sheet): the
    renders' sharpening leaves a ring on the near side that would otherwise show as a fringe.
    """
    d = np.abs(a - bg).max(axis=2)
    dark = is_dark(bg)
    if soft:
        core = np.zeros_like(mask)
    elif dark:
        solid = mask & (ink(a, bg) | (d > solid_at))
        filled = nd.binary_fill_holes(nd.binary_closing(solid, iterations=3)) & nd.binary_dilation(mask, iterations=1)
        holes, _ = nd.label(filled & ~solid)
        for k, sl in enumerate(nd.find_objects(holes), 1):
            hole = holes[sl] == k
            if (d[sl][hole] > hole_paint).mean() <= hole_frac:
                filled[sl] &= ~hole
        core = nd.binary_erosion(filled, iterations=2)
    else:
        body = nd.binary_fill_holes(mask) if solid is None else solid
        if clear is not None:
            body &= ~clear
            mask = mask & ~clear
        core = nd.binary_erosion(body, iterations=2)
    zone = nd.binary_dilation(mask | core, iterations=2)
    diff = a - bg
    if dark:
        over = np.maximum(diff - NOISE, 0.0)
        room = 255.0 - bg
    else:
        over = np.maximum(-diff - NOISE, 0.0)
        room = bg
    a_min = (over / np.maximum(room, 1.0)).max(axis=2)
    if core.any():
        rimd, (iy, ix) = nd.distance_transform_edt(~core, return_indices=True)
        f = a[iy, ix]
        bf = f - bg
        a_proj = np.where(rimd <= RIM, (diff * bf).sum(axis=2) / np.maximum((bf * bf).sum(axis=2), 1.0), 0.0)
    else:
        f = a
        a_proj = np.zeros_like(a_min)
    alpha = np.maximum(a_min, a_proj).clip(0.0, 1.0)
    alpha[core] = 1.0
    alpha[~zone] = 0.0
    alpha[alpha < MIN_ALPHA] = 0.0
    side = np.maximum(diff, 0.0) if dark else np.minimum(diff, 0.0)
    colour = bg + side / np.maximum(alpha, 1e-6)[..., None]
    # Rim pixels that are mostly the neighbouring paint take its colour, so no background survives at the edge.
    colour = np.where((a_proj >= a_min)[..., None], f, colour)
    keep = core | (a_proj >= 0.98)
    colour[keep] = a[keep]
    colour[alpha == 0] = 0.0
    out = np.dstack([colour.clip(0, 255), alpha * 255.0]).round().astype(np.uint8)
    return out if dark else decontaminate(out)


def glass(a: np.ndarray, bg: np.ndarray, mask: np.ndarray, full_at: float, from_d: float = 6.0,
          shine: float = 0.85, open_share: float = 0.02) -> np.ndarray:
    """Straight-alpha RGBA for see-through paint on paper (a bubble's pastel sheen): the painted colour is kept as
    drawn and its alpha grows with how far it is from the paper (from from_d, the paper's own grain, to 1 at full_at,
    max channel), so a clear middle stays clear and the sheen fades softly into it; the outline ink
    is opaque. Unmixing pastel from white would turn it dark, so this keeps the drawing's light colours instead. A paper-
    white spot enclosed by paint (a highlight), unlike the big clear middle, is kept as white paint at alpha shine."""
    d = np.abs(a - bg).max(axis=2)
    alpha = np.clip((d - from_d) / (full_at - from_d), 0.0, 1.0)
    alpha[ink(a, bg)] = 1.0
    alpha[~nd.binary_dilation(mask, iterations=1)] = 0.0
    lab, n = nd.label(alpha < CLEAR)
    if n:
        sizes = nd.sum(np.ones_like(alpha), lab, range(1, n + 1))
        edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        # The outside and the clear middle are the big open areas; every smaller spot the paint encloses is a highlight.
        open_ = edge | {k + 1 for k, size in enumerate(sizes) if size > open_share * alpha.size}
        spots = (lab > 0) & ~np.isin(lab, list(open_))
    else:
        spots = np.zeros_like(mask)
    alpha[spots] = np.maximum(alpha[spots], shine)
    alpha[alpha < MIN_ALPHA] = 0.0
    colour = np.where(alpha[..., None] > 0, a, 0.0)
    return np.dstack([colour.clip(0, 255), alpha * 255.0]).round().astype(np.uint8)


def components(a: np.ndarray, bg: np.ndarray, weak: float) -> tuple[np.ndarray, int]:
    """Labels every mark that differs from the background by more than weak (max channel)."""
    return nd.label(np.abs(a - bg).max(axis=2) > weak)


def groups(mask: np.ndarray, gap: int) -> tuple[np.ndarray, int]:
    """Labels the marks of mask that sit within gap px of each other as one group."""
    lab, n = nd.label(nd.binary_dilation(mask, iterations=gap) if gap else mask)
    return np.where(mask, lab, 0), n


def grow(seeds: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """Spreads each seed label through the mask one pixel per step, so a faint mark goes to the item it is joined to."""
    lab = np.where(mask, seeds, 0)
    while True:
        g = nd.grey_dilation(lab, size=3)
        new = (lab == 0) & mask & (g > 0)
        if not new.any():
            return lab
        lab[new] = g[new]
