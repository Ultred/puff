"""Builds Puff's face overlays: every approved face cut into an eyes layer and a mouth layer and fitted onto each body.

Usage: python art/faces/make_faces.py   (needs Pillow, numpy, scipy; reads the cut poses in game/assets/cast/puff/)

Only cuts and composites approved pixels: soft masks, scale/rotate/flip, a gentle per-channel gain in the feathered
edge, and an underpaint copied from the same body's own skin to hide its drawn face. Nothing is drawn or generated.
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE.parent / "tools"))
sys.path.insert(0, str(HERE))
from godot_import import set_import  # noqa: E402
from face_data import BLINK, BODIES, FACES, IDLE_MOUTHS, REJECT, SKIPPED  # noqa: E402

CAST = ROOT / "game" / "assets" / "cast"
OUT = HERE / "out"
GAME_OUT = CAST / "puff_faces"
LUMA = np.array([0.299, 0.587, 0.114], np.float32)
INK = 112  # luma below this is outline ink, pupils or a dark mouth
FEATHER = 2.6  # gaussian sigma of the mask edge at the target's size: about 7 px from opaque to clear
EYE_COVER = 1.06  # eyes are fitted a little larger than the body's own, so its eyeballs don't peek out
GAIN_LIMIT = (0.8, 1.25)  # the per-channel gain on a patch's feathered skin never goes past this


def load_poses() -> dict:
    """The cut poses plus the puff-up strip's frames as poses "puffup_<n>" (game/assets/cast/puff_anim)."""
    poses = json.loads((CAST / "poses.json").read_text(encoding="utf-8"))["puff"]
    anims = json.loads((CAST / "puff_anim" / "anims.json").read_text(encoding="utf-8"))
    for n, frame in enumerate(anims["puffup"]["frames"]):
        poses[f"puffup_{n}"] = {**frame, "facing": "right", "scale": frame["model_radius"] / frame["radius"]}
    return poses


def pose_rgba(name: str) -> np.ndarray:
    texture = load_poses()[name]["texture"].replace("res://assets/cast/", "")
    return np.asarray(Image.open(CAST / texture).convert("RGBA")).astype(np.float32)


def ellipse(shape: tuple, cx: float, cy: float, rx: float, ry: float) -> np.ndarray:
    y, x = np.ogrid[: shape[0], : shape[1]]
    return ((x - cx) / max(rx, 1)) ** 2 + ((y - cy) / max(ry, 1)) ** 2 <= 1.0


def features(rgba: np.ndarray, region: np.ndarray) -> np.ndarray:
    """The drawn face inside region: its ink and everything the ink encloses (eye whites, lids, mouths, teeth)."""
    ink = ((rgba[..., :3] @ LUMA) < INK) & (rgba[..., 3] > 128) & region
    ink = nd.binary_closing(ink, iterations=3) & region
    return nd.binary_fill_holes(ink)


def connected(mask: np.ndarray, seed: np.ndarray) -> np.ndarray:
    """The pieces of mask that touch seed."""
    lab, _ = nd.label(mask)
    keep = np.unique(lab[seed & mask])
    return np.isin(lab, keep[keep > 0])


def soft(mask: np.ndarray, sigma: float) -> np.ndarray:
    """A feathered alpha that stays opaque over mask's core and fades out about 3 sigma past its edge."""
    grown = nd.binary_dilation(mask, iterations=max(1, int(sigma)))
    return np.maximum(nd.gaussian_filter(grown.astype(np.float32), sigma), nd.binary_erosion(mask, iterations=1)).clip(0, 1)


class Face:
    """One approved face in its own pose, in pose texture px, flipped to read right-facing and upright."""

    def __init__(self, name: str, spec: dict, poses: dict):
        meta = poses[spec["pose"]]
        self.name, self.spec, self.meta = name, spec, meta
        img = pose_rgba(spec["pose"])
        ox, oy = meta["source_rect"][:2]
        h, w = img.shape[:2]
        flip = spec.get("flip", "h" if meta["facing"] == "left" else "")

        def at(x: float, y: float) -> tuple:
            x, y = x - ox, y - oy
            return (w - 1 - x if flip == "h" else x, h - 1 - y if flip == "v" else y)

        if flip == "h":
            img = img[:, ::-1]
        elif flip == "v":
            img = img[::-1]
        self.img = np.ascontiguousarray(img)
        self.eyes = [(*at(cx, cy), rx, ry) for cx, cy, rx, ry in spec["eyes"]]
        if flip == "h":
            self.eyes = self.eyes[::-1]
        self.brows = [[(*at(cx, cy), rx, ry) for cx, cy, rx, ry in b] for b in spec.get("brows", [[], []])]
        self.exclude = [(*at(cx, cy), rx, ry) for cx, cy, rx, ry in spec.get("exclude", [])]
        self.mouth = at(*spec["mouth"]) if spec.get("mouth") else None
        self.mouth_region = [(*at(cx, cy), rx, ry) for cx, cy, rx, ry in spec.get("mouth_region", [])]

    def _keep_out(self) -> np.ndarray:
        out = np.zeros(self.img.shape[:2], bool)
        for e in self.exclude:
            out |= ellipse(out.shape, *e)
        return out

    def eyes_mask(self) -> np.ndarray:
        """Both eyes with their brows: the drawn pieces that touch an eyeball or lie in a brow's ellipse."""
        shape = self.img.shape[:2]
        region, seed = np.zeros(shape, bool), np.zeros(shape, bool)
        for i, (cx, cy, rx, ry) in enumerate(self.eyes):
            region |= ellipse(shape, cx, cy, rx * 1.25, ry * 1.25)
            seed |= ellipse(shape, cx, cy, rx * 0.9, ry * 0.9) & (self.img[..., 3] > 128)
            for br in self.brows[i] if i < len(self.brows) else []:
                brow = ellipse(shape, *br)
                region |= brow
                seed |= brow & ((self.img[..., :3] @ LUMA) < INK)
        return connected(features(self.img, region & ~self._keep_out()), seed) | seed

    def mouth_mask(self) -> np.ndarray:
        """The mouth: the drawn pieces inside its region that reach its middle (not cheek lines or the body outline
        beyond the region)."""
        shape = self.img.shape[:2]
        region, seed = np.zeros(shape, bool), np.zeros(shape, bool)
        for cx, cy, rx, ry in self.mouth_region:
            region |= ellipse(shape, cx, cy, rx * 1.15, ry * 1.15)
            seed |= ellipse(shape, cx, cy, rx * 0.45, ry * 0.45)
        return connected(features(self.img, region & ~self._keep_out()), seed)

    def eye_line(self) -> float:
        (x1, y1, *_), (x2, y2, *_) = self.eyes
        return float(np.degrees(np.arctan2(y2 - y1, x2 - x1)))


def place(img: np.ndarray, mask: np.ndarray, src: tuple, dst: tuple, scale: float, angle: float, size: tuple) -> tuple:
    """Moves img's masked pixels so src lands on dst, scaled and turned (degrees, clockwise), onto a canvas of size (w, h).
    Returns (premultiplied rgba float, feature core 0..1). Scaling uses Lanczos on premultiplied colour (no fringes)."""
    ys, xs = np.nonzero(nd.binary_dilation(mask, iterations=int(FEATHER * 3 / scale) + 3))
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    a = soft(mask[y0:y1, x0:x1], FEATHER / scale) * img[y0:y1, x0:x1, 3] / 255.0
    pm = np.dstack([img[y0:y1, x0:x1, :3] * a[..., None], a * 255.0, mask[y0:y1, x0:x1] * 255.0])
    w, h = max(1, round((x1 - x0) * scale)), max(1, round((y1 - y0) * scale))
    chans = [np.asarray(Image.fromarray(pm[..., c].astype(np.float32), "F").resize((w, h), Image.LANCZOS)) for c in range(5)]
    sx, sy = (src[0] - x0) * w / (x1 - x0), (src[1] - y0) * h / (y1 - y0)
    t = np.radians(angle)
    c, s = np.cos(t), np.sin(t)
    out_w, out_h = size
    yy, xx = np.mgrid[:out_h, :out_w].astype(np.float32)
    dx, dy = xx - dst[0], yy - dst[1]
    u = c * dx + s * dy + sx
    v = -s * dx + c * dy + sy
    res = [nd.map_coordinates(ch, [v, u], order=3, mode="constant", cval=0.0) for ch in chans]
    alpha = (res[3] / 255.0).clip(0, 1)
    rgb = np.dstack(res[:3]).clip(0, None)
    rgb = np.minimum(rgb, alpha[..., None] * 255.0)
    return np.dstack([rgb, alpha]), (res[4] / 255.0).clip(0, 1)


def over(dst: np.ndarray, src: np.ndarray) -> np.ndarray:
    """Premultiplied 'over'."""
    return src + dst * (1 - src[..., 3:4])


def to_straight(pm: np.ndarray) -> np.ndarray:
    a = pm[..., 3]
    rgb = pm[..., :3] / np.maximum(a, 1e-6)[..., None]
    rgb[a <= 1e-6] = 0
    return np.dstack([rgb.clip(0, 255), (a * 255).clip(0, 255)]).round().astype(np.uint8)


def norm_blur(img: np.ndarray, known: np.ndarray, sigma: float) -> np.ndarray:
    """img's colour smoothed from the known pixels only (normalised convolution), so it fills the gaps between them."""
    w = nd.gaussian_filter(known.astype(np.float32), sigma)
    return np.dstack([nd.gaussian_filter(img[..., c] * known, sigma) for c in range(3)]) / np.maximum(w, 1e-4)[..., None]


class Body:
    """A base body, its own face, and an underpaint that hides that face with skin copied from the same body."""

    def __init__(self, name: str, poses: dict):
        self.name, self.meta = name, poses[name]
        spec = dict(BODIES[name], pose=name)
        self.face = Face(name, spec, poses)
        self.img = self.face.img
        self.h, self.w = self.img.shape[:2]
        self.radius = self.meta["radius"]
        self.outline = max(8, round(0.05 * self.radius))
        self.inside = nd.binary_erosion(self.img[..., 3] > 250, iterations=self.outline)
        self.eye_feat = self.face.eyes_mask()
        self.mouth_feat = self.face.mouth_mask()
        self.zone = nd.binary_dilation(self.eye_feat | self.mouth_feat, iterations=6) & self.inside
        self.blank = self._underpaint()

    def _underpaint(self) -> np.ndarray:
        """Fills the face zone with tiles of this body's own plain skin, picked to match the shading around them, then
        a gentle gain so the low-frequency shading follows the skin around the zone. Returns premultiplied rgba."""
        rgb = self.img[..., :3]
        luma = rgb @ LUMA
        ink = nd.binary_dilation(luma < 130, iterations=8)
        busy = nd.binary_dilation(np.abs(rgb - nd.gaussian_filter(rgb, (5, 5, 0))).max(axis=2) > 26, iterations=5)
        skin = self.inside & ~ink & ~busy & (rgb[..., 1] > 150) & (luma > 150)
        known = skin & ~nd.binary_dilation(self.zone, iterations=4)
        tile = max(16, round(0.19 * self.radius)) // 2 * 2
        pool = nd.binary_erosion(known, iterations=tile // 2)
        sigma = 0.14 * self.radius
        shade = norm_blur(rgb, known, sigma)
        box = np.dstack([nd.uniform_filter(rgb[..., c], tile) for c in range(3)])
        cand = np.argwhere(pool)
        if len(cand) == 0:
            raise RuntimeError(f"{self.name}: no plain skin to copy for the underpaint")
        rng = np.random.default_rng(7)
        target = nd.binary_dilation(self.zone, iterations=12)
        acc = np.zeros((self.h, self.w, 3), np.float32)
        wsum = np.zeros((self.h, self.w), np.float32)
        win = np.outer(np.hanning(tile + 2)[1:-1], np.hanning(tile + 2)[1:-1]).astype(np.float32)
        half = tile // 2
        ys, xs = np.nonzero(target)
        for cy in range(ys.min() - half, ys.max() + half, int(tile * 0.45)):
            for cx in range(xs.min() - half, xs.max() + half, int(tile * 0.45)):
                y0, x0 = cy - half, cx - half
                if y0 < 0 or x0 < 0 or y0 + tile > self.h or x0 + tile > self.w or not target[y0:y0 + tile, x0:x0 + tile].any():
                    continue
                pick = cand[rng.choice(len(cand), min(300, len(cand)), replace=False)]
                err = np.abs(box[pick[:, 0], pick[:, 1]] - shade[cy, cx]).sum(axis=1)
                py, px = pick[int(np.argmin(err))]
                acc[y0:y0 + tile, x0:x0 + tile] += rgb[py - half:py - half + tile, px - half:px - half + tile] * win[..., None]
                wsum[y0:y0 + tile, x0:x0 + tile] += win
        filled = acc / np.maximum(wsum, 1e-6)[..., None]
        have = wsum > 1e-3
        gain = (shade / np.maximum(norm_blur(filled, have, sigma * 0.5), 1.0)).clip(*GAIN_LIMIT)
        filled = (filled * gain).clip(0, 255)
        alpha = soft(self.zone, FEATHER) * (nd.gaussian_filter(self.inside.astype(np.float32), 1.0)) * have
        return np.dstack([filled * alpha[..., None], alpha])


def colour_match(patch: np.ndarray, core: np.ndarray, under: np.ndarray) -> tuple:
    """A gentle per-channel gain on the patch's skin (the feathered edge, not the features) toward the paint beneath.
    Returns (patch, {gain: the median wanted gain per channel, before it is clipped to GAIN_LIMIT})."""
    a = patch[..., 3]
    skin = (a > 0.25) & (core < 0.5)
    if skin.sum() < 30:
        return patch, {"gain": [1.0, 1.0, 1.0]}
    straight = patch[..., :3] / np.maximum(a, 1e-6)[..., None]
    below = under[..., :3] / np.maximum(under[..., 3], 1e-6)[..., None]
    ok = skin & (under[..., 3] > 0.5)
    if ok.sum() < 30:
        return patch, {"gain": [1.0, 1.0, 1.0]}
    raw = norm_blur(below, ok, 10) / np.maximum(norm_blur(straight, ok, 10), 1.0)
    med = [round(float(np.median(raw[..., c][ok])), 2) for c in range(3)]
    weight = (1.0 - nd.gaussian_filter(core, 1.5)).clip(0, 1)[..., None]
    gain = 1.0 + (raw.clip(*GAIN_LIMIT) - 1.0) * weight
    rgb = (straight * gain).clip(0, 255) * a[..., None]
    return np.dstack([rgb, a]), {"gain": med}


def fit(face: Face, body: Body) -> dict:
    """Fits face's eyes (each eye onto the body's eye, sized to cover it) and mouth (upper lip on upper lip, scaled like
    the eyes so the face keeps its drawn proportions), both turned by the eye-line difference. Returns the layers and how well they fit."""
    size = (body.w, body.h)
    turn = body.face.eye_line() - face.eye_line()
    out = {"turn": round(turn, 1)}
    under = body.blank + np.dstack([body.img[..., :3] * (body.img[..., 3:4] / 255.0), body.img[..., 3] / 255.0]) * (1 - body.blank[..., 3:4])
    same = face.name == BODIES[body.name]["default"]
    scales, gains = [], []
    # Both eyes move as one piece (they often touch), centre to centre, sized to the body's eyes.
    ratio = [np.sqrt(brx * bry / (frx * fry)) for (_, _, frx, fry), (_, _, brx, bry) in zip(face.eyes, body.face.eyes)]
    s = 1.0 if same else float(np.mean(ratio)) * EYE_COVER
    mid = lambda eyes: (float(np.mean([e[0] for e in eyes])), float(np.mean([e[1] for e in eyes])))  # noqa: E731
    p, core = place(face.img, face.eyes_mask(), mid(face.eyes), mid(body.face.eyes), s, 0.0 if same else turn, size)
    if not same:
        p, g = colour_match(p, core, under)
        gains.append(g)
    # Off the body only the drawn eye shows, never a halo of the source's skin over the water.
    layer = p * np.where(body.img[..., 3] > 128, 1.0, core.clip(0, 1))[..., None]
    scales.append(round(s, 3))
    out["eyes"] = layer
    cover = layer[..., 3] > 0.9
    peek = body.eye_feat & ~body.zone & ~cover
    out["eyes_fit"] = {"scale": scales, "peek_px": int(peek.sum()), "colour": gains,
                       "outside_px": int(((layer[..., 3] > 0.5) & (body.img[..., 3] < 128)).sum())}
    if face.mouth is not None:
        s = 1.0 if same else float(np.mean(scales)) / EYE_COVER
        p, core = place(face.img, face.mouth_mask(), face.mouth, body.face.mouth, s, 0.0 if same else turn, size)
        p = p * (body.img[..., 3:4] / 255.0)
        med = {"gain": [1.0, 1.0, 1.0]}
        if not same:
            p, med = colour_match(p, core, under)
        cover = p[..., 3] > 0.9
        out["mouth"] = p
        out["mouth_fit"] = {"scale": round(s, 3), "peek_px": int((body.mouth_feat & ~body.zone & ~cover).sum()),
                            "colour": med,
                            "clipped_px": int(((p[..., 3] < 0.05) & (core > 0.5)).sum())}
    return out


def save(pm: np.ndarray, body: str, name: str) -> dict:
    """Writes the full-canvas overlay to out/ and a trimmed copy to the game, returning its manifest entry."""
    img = to_straight(pm)
    (OUT / body).mkdir(parents=True, exist_ok=True)
    Image.fromarray(img, "RGBA").save(OUT / body / f"{name}.png", optimize=True)
    ys, xs = np.nonzero(img[..., 3])
    x0, y0, x1, y1 = max(xs.min() - 2, 0), max(ys.min() - 2, 0), xs.max() + 3, ys.max() + 3
    dest = GAME_OUT / body / f"{name}.png"
    dest.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(img[y0:y1, x0:x1], "RGBA").save(dest, optimize=True)
    set_import(dest.with_suffix(".png.import"))
    return {"texture": f"res://assets/cast/puff_faces/{body}/{name}.png", "offset": [int(x0), int(y0)], "scale": 1.0}


def build() -> tuple:
    poses = load_poses()
    shutil.rmtree(OUT, ignore_errors=True)
    shutil.rmtree(GAME_OUT, ignore_errors=True)
    faces = {n: Face(n, s, poses) for n, s in FACES.items()}
    manifest, report, layers = {}, {}, {}
    for bname in BODIES:
        body = Body(bname, poses)
        entry = {"body": body.meta["texture"], "body_source_rect": body.meta["source_rect"], "pivot": body.meta["pivot"], "default": BODIES[bname]["default"],
                 "underpaint": save(body.blank, bname, "underpaint"), "eyes": {}, "mouth": {}}
        report[bname], layers[bname] = {}, {"default": BODIES[bname]["default"], "underpaint": body.blank, "body": body.img, "eyes": {}, "mouth": {}}
        for fname, face in faces.items():
            r = fit(face, body)
            report[bname][fname] = {k: v for k, v in r.items() if k.endswith("_fit") or k == "turn"}
            if usable(bname, "eyes", fname):
                entry["eyes"][fname] = save(r["eyes"], bname, f"eyes_{fname}")
                layers[bname]["eyes"][fname] = r["eyes"]
            if "mouth" in r and usable(bname, "mouth", FACES[fname].get("mouth_name", fname)):
                mname = FACES[fname].get("mouth_name", fname)
                entry["mouth"][mname] = save(r["mouth"], bname, f"mouth_{mname}")
                layers[bname]["mouth"][mname] = r["mouth"]
        entry["blink"] = [entry["default"]] + [n for n in BLINK if n in entry["eyes"]]
        entry["idle_mouths"] = {k: v for k, v in IDLE_MOUTHS.items() if v in entry["mouth"]}
        manifest[bname] = entry
    manifest["_missing"] = {"idle_mouths": [k for k, v in IDLE_MOUTHS.items() if v is None], "skipped": SKIPPED}
    (GAME_OUT / "faces.json").write_text(json.dumps(manifest, indent=1), encoding="utf-8")
    (OUT / "report.json").write_text(json.dumps(report, indent=1), encoding="utf-8")
    return manifest, report, layers


def usable(body: str, layer: str, face: str) -> bool:
    """A layer is kept unless it was judged by eye not to fit (REJECT in face_data.py)."""
    return (body, layer, face) not in REJECT


if __name__ == "__main__":
    m, rep, lay = build()
    import previews
    previews.make_all(lay, m, load_poses())
    for b, faces_ in rep.items():
        print(b)
        for f, r in faces_.items():
            print(f"  {f:10} {json.dumps(r)}")
