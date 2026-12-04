"""The consistency report for the cut frames: size, colour and line weight per frame, and how much each frame differs
from the next once both are aligned and scaled to the same ball (a near copy reads as a jump or a twitch, not motion)."""
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from skimage.color import deltaE_ciede2000, rgb2lab

LUMA = np.array([0.299, 0.587, 0.114], np.float32)


def line_weight(rgba: np.ndarray) -> float:
    """The outline ink's typical stroke width in px: twice the median distance to its edge along the stroke's ridge."""
    c = rgba[..., :3].astype(np.float32)
    ink = (rgba[..., 3] > 200) & (c @ LUMA < 100)
    edt = nd.distance_transform_edt(ink)
    ridge = ink & (edt >= nd.grey_dilation(edt, size=3)) & (edt > 1)
    return float(2 * np.median(edt[ridge]) - 1) if ridge.any() else 0.0


def body_colour(rgba: np.ndarray) -> np.ndarray:
    """The median of the yellow body paint (not ink, spots, fins or highlights)."""
    c = rgba[..., :3].astype(np.float32)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    yellow = (rgba[..., 3] == 255) & (r > 200) & (g > 165) & (g < 235) & (b < 120)
    return np.median(c[yellow], axis=0)


def placed(f: dict, scale: float, size: int) -> np.ndarray:
    """The frame scaled by `scale`, its pivot at the centre of a size x size canvas (float RGBA, premultiplied resize)."""
    img = Image.fromarray(f["rgba"], "RGBA").convert("RGBa")
    w, h = img.size
    img = img.resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.LANCZOS).convert("RGBA")
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(img, (round(size / 2 - f["pivot"][0] * scale), round(size / 2 - f["pivot"][1] * scale)))
    return np.asarray(canvas).astype(np.float32)


def difference(f: dict, g: dict) -> tuple[float, float]:
    """1 - IoU of the silhouettes and the mean luma change inside them (0..1), with g scaled to f's ball radius."""
    size = int(max(f["rgba"].shape[:2]) * 2.2)
    p, q = placed(f, 1.0, size), placed(g, f["radius"] / g["radius"], size)
    a, b = p[..., 3] > 128, q[..., 3] > 128
    union = a | b
    lp = (p[..., :3] * p[..., 3:] / 255 + 128 * (1 - p[..., 3:] / 255)) @ LUMA
    lq = (q[..., :3] * q[..., 3:] / 255 + 128 * (1 - q[..., 3:] / 255)) @ LUMA
    return 1 - (a & b).sum() / union.sum(), float(np.abs(lp - lq)[union].mean() / 255)


def report(every: dict, kept: dict, anims: dict) -> str:
    out = ["Consistency of the cut frames (source frames numbered 1.., in sheet px; written by cut_sprites.py)", ""]
    for name, frames in every.items():
        drop = anims[name]["drop"]
        lab = rgb2lab(np.array([[body_colour(f["rgba"]) / 255 for f in frames]]))[0]
        ref = lab.mean(axis=0)
        lw = [line_weight(f["rgba"]) for f in frames]
        radii = [f["radius"] for f in frames]
        out.append(f"== {name}  (median ball radius {np.median(radii):.1f} px, median line {np.median(lw):.1f} px)")
        out.append("frame  ball r  size      area px  line px  body colour (RGB)  dE vs mean  eyes offset   kept")
        for i, f in enumerate(frames):
            area = int((f["rgba"][..., 3] > 128).sum())
            rgb = tuple(int(v) for v in body_colour(f["rgba"]).round())
            de = float(deltaE_ciede2000(lab[i], ref))
            out.append(f"{f['source_frame']:>5}  {f['radius']:6.1f}  {f['rgba'].shape[1]:>3}x{f['rgba'].shape[0]:<4}  {area:>7}  "
                       f"{lw[i]:7.1f}  {str(rgb):<17}  {de:10.1f}  {str(f['offset']):<12}  "
                       f"{'dropped' if f['source_frame'] in drop else 'yes'}")
        shown = [f for f in kept[name] if "model_radius" in f]
        if shown:
            out.append("outline width on screen when each kept frame is scaled to its model radius (logic px at 1x): " +
                       "  ".join(f"{f['source_frame']}: {lw[f['source_frame'] - 1] * f['model_radius'] / f['radius']:.2f}"
                                 for f in shown))
        if anims[name]["align"] == "face":
            out.append("ball centre vs face-registered pivot (how far the body moves under the aligned face), px:")
            out.append("  " + "  ".join(f"{f['source_frame']}:({f['ball_centre'][0] - f['pivot'][0]:+.1f},"
                                        f"{f['ball_centre'][1] - f['pivot'][1]:+.1f})" for f in frames))
            out.append("drawn bob (ball centre height in the sheet vs frame 1), px: " +
                       " ".join(f"{f['sheet_ball'][1] - frames[0]['sheet_ball'][1]:+.0f}" for f in frames))
        for label, seq in (("all source frames", frames), ("kept frames", kept[name])):
            pairs = list(zip(seq, seq[1:])) + ([(seq[-1], seq[0])] if anims[name]["loop"] else [])
            out.append(f"neighbour differences, {label} (scaled to the same ball, aligned on the pivot):")
            out.append("  pair    r ratio  shape 1-IoU  luma change")
            for f, g in pairs:
                shape, luma = difference(f, g)
                out.append(f"  {f['source_frame']}->{g['source_frame']}   {g['radius'] / f['radius']:7.3f}  {shape:11.3f}  {luma:11.3f}")
        out.append("")
    return "\n".join(out) + "\n"
