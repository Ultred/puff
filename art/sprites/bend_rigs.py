"""Measures the bend rig (tail, fins, cheek, eyes, body wave) of every by-size frame of Puff's strips and writes it to
game/data/bend.json "poses" as "puff/<anim>_<n>", so the size drawings bend like the hand-set poses. Then bake the weight
maps: godot --headless --path game -s res://tools/bend_weights.gd

Usage: python art/sprites/bend_rigs.py   (after cut_sprites.py; needs Pillow, numpy, scipy)

Measured from the frame's own paint, nothing drawn: fins and the tail curl are the orange pieces (the tail is the one
farthest behind the ball, the top fin the one above it, the far fin the one past its front), eyes the two largest eye
whites. Each piece turns about its point nearest the ball centre. Sizes scale with the frame's ball radius; the
fractions below were read off the hand-set small and half poses.
"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art" / "faces"))
from face_data import BODIES  # noqa: E402
CAST = ROOT / "game" / "assets" / "cast"
BEND = ROOT / "game" / "data" / "bend.json"
ANIMS = ("puffup", "boost")

MIN_PIECE = 0.004  # an orange piece smaller than this share of the body is a speck, not a fin
CHEEK = (0.1, 0.3, 0.45, 0.35)  # centre (x, y), radius and softness as shares of the ball radius
WAVE_HEAD = 0.35  # the body wave starts this far ahead of the ball centre and fades out at the tail end
WAVE_TAIL = 0.4
EYE_PAD = 6
# Tail: shape centre and root as shares of how far the silhouette runs behind the ball, its radius as a share of that
# too, kept between two shares of the ball radius (read off the hand-set small, half and full poses).
TAIL = (0.4, 0.65, 0.31, 0.15, 0.36)


def orange(rgb: np.ndarray) -> np.ndarray:
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > 190) & (g > 80) & (g < 178) & (b < 110)


def eye_whites(rgb: np.ndarray, inside: np.ndarray, pivot: tuple, radius: float) -> list[tuple[float, float, float]]:
    """The two largest eye whites above the ball centre (a squint has none)."""
    luma = rgb @ np.array([0.299, 0.587, 0.114])
    white = (luma > 215) & ((rgb.max(axis=2) - rgb.min(axis=2)) < 45) & inside
    lab, n = nd.label(white)
    if n == 0:
        return []
    sizes = nd.sum(white, lab, range(1, n + 1))
    out = []
    for k in np.argsort(sizes)[::-1][:2]:
        ys, xs = np.nonzero(nd.binary_fill_holes(lab == k + 1))
        if sizes[k] < 0.008 * inside.sum() or ys.mean() > pivot[1] - 0.1 * radius:
            continue
        out.append(((xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2, max(np.ptp(xs), np.ptp(ys)) / 2 + EYE_PAD))
    return sorted(out)


def rig(texture: Path, pivot: tuple[float, float], radius: float, weights: str, eyes: list | None) -> dict:
    """eyes: (x, y, r) in texture px when measured elsewhere (the face fitting's), else found from the eye whites."""
    rgba = np.asarray(Image.open(texture).convert("RGBA")).astype(float)
    rgb, alpha = rgba[..., :3], rgba[..., 3] > 200
    inside = nd.binary_erosion(alpha, iterations=4)
    px, py = pivot
    soft = round(radius * 0.13)
    # The tail is the silhouette's back end (its curl is sometimes yellow, not orange), sized by how far the
    # silhouette runs behind the ball: a long torpedo has a big tail, a spiky ball a small curl.
    xs = np.nonzero(alpha.any(axis=0))[0]
    behind = max(px - radius - xs.min(), 0.0)
    r = float(np.clip(TAIL[2] * behind, TAIL[3] * radius, TAIL[4] * radius))
    at_x = xs.min() + max(TAIL[0] * behind, r * 0.8)
    band = alpha & (np.abs(np.arange(alpha.shape[1]) - at_x) < r)
    ty = float(np.nonzero(band)[0].mean())
    tail = {"at": (at_x, ty), "root": (max(xs.min() + TAIL[1] * behind, at_x + r * 0.9), ty), "r": r}
    # Fins are the orange pieces with the tail's zone cut out, so a fin touching the curl doesn't swing it.
    yy, xx = np.mgrid[: alpha.shape[0], : alpha.shape[1]]
    tail_zone = np.hypot(xx - at_x, yy - ty) < r * 1.6
    pieces, n = nd.label(nd.binary_opening(orange(rgb) & alpha & ~tail_zone, iterations=2))
    found = []
    for k in range(1, n + 1):
        m = pieces == k
        if m.sum() < MIN_PIECE * alpha.sum():
            continue
        ys, xs_ = np.nonzero(m)
        near = np.argmin((xs_ - px) ** 2 + (ys - py) ** 2)
        found.append({"at": (xs_.mean(), ys.mean()), "root": (float(xs_[near]), float(ys[near])),
                      "r": float(np.sqrt(m.sum() / np.pi)) * 1.25})
    fins = []
    for p in sorted(found, key=lambda p: -p["r"]):
        dx, dy = p["at"][0] - px, p["at"][1] - py
        slot = "top" if dy < -0.6 * radius else ("far" if dx > 0.45 * radius else "near")
        if any(f["slot"] == slot for f in fins) or len(fins) == 3:
            continue
        fins.append({"slot": slot, "root": _pt(p["root"]), "shapes": [{"at": _pt(p["at"]), "r": round(p["r"]), "soft": soft}]})
    cx, cy, cr, cs = CHEEK
    eyes = eyes if eyes is not None else eye_whites(rgb, inside, pivot, radius)
    return {
        "weights": weights,
        "tail": {"root": _pt(tail["root"]), "shapes": [{"at": _pt(tail["at"]), "r": round(tail["r"]), "soft": round(soft * 2)}]},
        "fins": fins,
        "cheek": [{"at": _pt((px + cx * radius, py + cy * radius)), "r": round(cr * radius), "soft": round(cs * radius)}],
        "rigid": [{"at": _pt((x, y)), "r": round(r), "soft": 8, "eye": True} for x, y, r in eyes],
        "wave": {"head_x": round(px + WAVE_HEAD * radius), "tail_x": round(xs.min() + WAVE_TAIL * radius)},
    }


def measured_eyes(key: str, frame: dict) -> list | None:
    """The eyes the face fitting measured on this frame (art/faces/face_data.py), in texture px, if any."""
    spec = BODIES.get(key)
    if spec is None:
        return None
    l, t = frame["source_rect"][:2]
    return [(x - l, y - t, max(rx, ry) + EYE_PAD) for x, y, rx, ry in spec["eyes"]]


def _pt(p: tuple) -> list[int]:
    return [int(round(p[0])), int(round(p[1]))]


def main() -> None:
    anims = json.loads((CAST / "puff_anim" / "anims.json").read_text(encoding="utf-8"))
    rigs = {}
    for name in ANIMS:
        for n, frame in enumerate(anims[name]["frames"]):
            key = f"{name}_{n}"
            texture = CAST / frame["texture"].replace("res://assets/cast/", "")
            weights = f"res://assets/cast/bend/puff/{key}.png"
            rigs[f"puff/{key}"] = rig(texture, frame["pivot"], frame["radius"], weights, measured_eyes(key, frame))
            print(f"puff/{key}: {len(rigs[f'puff/{key}']['fins'])} fins, {len(rigs[f'puff/{key}']['rigid'])} eyes")
    # Only these poses' blocks are rewritten; the hand-set ones and the rest of the file keep their text.
    text = BEND.read_text(encoding="utf-8")
    for key in rigs:
        text = re.sub(r',?\n    "' + re.escape(key) + r'": \{.*?\n    \}', "", text, flags=re.S)
    end = text.rindex("\n  }\n}")
    blocks = ",\n".join(block(key, entry) for key, entry in rigs.items())
    BEND.write_text(text[:end] + ",\n" + blocks + text[end:], encoding="utf-8")
    json.loads(BEND.read_text(encoding="utf-8"))


def one(v) -> str:
    """One line, in bend.json's hand-written style."""
    if isinstance(v, dict):
        return "{ " + ", ".join(f'"{k}": {one(x)}' for k, x in v.items()) + " }"
    if isinstance(v, list):
        return "[" + ", ".join(one(x) for x in v) + "]"
    return json.dumps(v)


def block(key: str, entry: dict) -> str:
    lines = [f'    "{key}": {{', f'      "weights": {one(entry["weights"])},', f'      "tail": {one(entry["tail"])},']
    for name in ("fins", "cheek", "rigid"):
        items = ",\n".join(f"        {one(x)}" for x in entry[name])
        lines.append(f'      "{name}": [\n{items}\n      ],' if items else f'      "{name}": [],')
    lines.append(f'      "wave": {one(entry["wave"])}')
    return "\n".join(lines) + "\n    }"


if __name__ == "__main__":
    main()
