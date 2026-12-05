"""Measures the bend rig (tail, fins, cheek, the rigid face, body wave) of every by-size frame of Puff's strips and writes it to
game/data/bend.json "poses" as "puff/<anim>_<n>", so the size drawings bend with a measured rig. Then bake the weight
maps: godot --headless --path game -s res://tools/bend_weights.gd

Usage: python art/sprites/bend_rigs.py   (after cut_sprites.py; needs Pillow, numpy, scipy)

Measured from the frame's own paint, nothing drawn: fins and the tail curl are the orange pieces (the tail is the one
farthest behind the ball, the top fin the one above it, the far fin the one past its front), the face (kept rigid, so
no bend ever moves eyes, brows or mouth) the two largest eye whites plus one circle over every face mark: the ink,
whites and mouth reds inside the body, in front of the fins. Each piece turns about its point nearest the ball centre. Sizes scale with the frame's ball radius; the
fractions below were read off the first hand-set poses (since retired).
"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
CAST = ROOT / "game" / "assets" / "cast"
BEND = ROOT / "game" / "data" / "bend.json"
ANIMS = ("puffup", "boost", "fierce", "charge", "fever", "fever_big", "charge_fierce", "fever_puffup", "fever_boost",
         "fever_fierce", "fever_charge", "fever_charge_fierce")

MIN_PIECE = 0.004  # an orange piece smaller than this share of the body is a speck, not a fin
CHEEK = (0.1, 0.3, 0.45, 0.35)  # centre (x, y), radius and softness as shares of the ball radius
WAVE_HEAD = 0.35  # the body wave starts this far ahead of the ball centre and fades out at the tail end
WAVE_TAIL = 0.4
EYE_PAD = 6
# A fin much longer than the full puff-up's, at the same size, swings through this share of the drive's angle, so its
# tip moves no faster: the charge's swept-back fin reaches 0.85 of the ball radius vs 0.61.
FIN_SHARE = {"charge_0": {"near": 0.7}}
# Orange paint the fin finder takes for a fin that isn't one, per frame, with the measured reason.
FIN_DROP: dict = {}  # none needed now: the fin colour test (weights.fin.piece_g) leaves blush and mouth out
FACE_CELL = 0.16  # the face's marks are covered in squares this share of the ball radius wide, one circle each
FACE_MARGIN = 0.05  # each circle reaches this share of the ball radius past its marks
FACE_LOW = 0.58  # face marks end this share of the ball radius below its centre (the belly marks start below)
FACE_EDGE = 0.1  # marks this close to the silhouette (shares of the ball radius) are the outline, not the face
# Tail: shape centre and root as shares of how far the silhouette runs behind the ball, its radius as a share of that
# too, kept between two shares of the ball radius (read off the first hand-set poses).
TAIL = (0.4, 0.65, 0.31, 0.15, 0.36)


def orange(rgb: np.ndarray) -> np.ndarray:
    """Fin paint, by the same colour test the game's weight maps use (data/bend.json "weights.fin.colour")."""
    c = json.loads(BEND.read_text(encoding="utf-8"))["weights"]["fin"]["colour"]
    r, g, b = rgb[..., 0] / 255.0, rgb[..., 1] / 255.0, rgb[..., 2] / 255.0
    return (r > c["r_min"]) & (g > c["g"][0]) & (g < c["g"][1]) & (b < c["b_max"])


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


def face(rgb: np.ndarray, alpha: np.ndarray, fins: np.ndarray, pivot: tuple, radius: float) -> list:
    """Small circles (x, y, r) over the face's own marks only (dark ink, eye and tooth whites, mouth reds well inside
    the silhouette, in front of the tail, away from the fins and the body's spots): the marks are tiled in squares of
    FACE_CELL of the ball radius and each square's marks get one circle reaching FACE_MARGIN past them, so the rigid
    face hugs the eyes, brows and mouth and a fin beside it stays free to swing."""
    luma = rgb @ np.array([0.299, 0.587, 0.114])
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    inside = nd.distance_transform_edt(alpha) > FACE_EDGE * radius
    white = (luma > 215) & ((rgb.max(axis=2) - rgb.min(axis=2)) < 45)
    red = (r > 150) & (g < 120) & (b < 130) & (r - g > 70)
    marks = (luma < 90) | white | red
    yy, xx = np.mgrid[: alpha.shape[0], : alpha.shape[1]]
    marks &= inside & ~nd.binary_dilation(fins, iterations=6) & (xx > pivot[0] - 0.2 * radius)
    # The belly's marks (the V and curls under the mouth) are body, not face.
    marks &= yy < pivot[1] + FACE_LOW * radius
    marks = nd.binary_opening(marks, iterations=1)
    lab, n = nd.label(marks)
    if n == 0:
        return []
    # Only the marks of a size to be features; specks of paint texture don't count.
    sizes = nd.sum(marks, lab, range(1, n + 1))
    keep = nd.binary_fill_holes(np.isin(lab, [k + 1 for k, size in enumerate(sizes) if size > 0.0015 * alpha.sum()]))
    ys, xs = np.nonzero(keep)
    cell = max(FACE_CELL * radius, 4.0)
    circles = []
    for key in set(zip((ys // cell).astype(int), (xs // cell).astype(int))):
        inside_cell = ((ys // cell).astype(int) == key[0]) & ((xs // cell).astype(int) == key[1])
        if inside_cell.sum() < 0.1 * cell * cell:
            continue
        cy, cx = ys[inside_cell].mean(), xs[inside_cell].mean()
        reach = float(np.hypot(xs[inside_cell] - cx, ys[inside_cell] - cy).max())
        circles.append((cx, cy, reach + FACE_MARGIN * radius))
    return sorted(circles)


def rig(texture: Path, pivot: tuple[float, float], radius: float, weights: str, drop: tuple = (),
        share: dict | None = None) -> dict:
    """drop: fin slots that are not fins (FIN_DROP); share: a fin slot's swing share (FIN_SHARE)."""
    share = share or {}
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
    # A fin's painted ribs split its orange into strips; closing over them first keeps each fin one piece.
    fin_paint = nd.binary_closing(orange(rgb) & alpha, structure=np.ones((5, 5))) & alpha
    pieces, n = nd.label(nd.binary_opening(fin_paint & ~tail_zone, iterations=2))
    found = []
    for k in range(1, n + 1):
        m = pieces == k
        if m.sum() < MIN_PIECE * alpha.sum():
            continue
        # A fin is mid orange: paler orange is the body's shading, redder is the mouth.
        g_low, g_high = json.loads(BEND.read_text(encoding="utf-8"))["weights"]["fin"]["piece_g"]
        if not g_low <= rgb[..., 1][m].mean() / 255.0 <= g_high:
            continue
        ys, xs_ = np.nonzero(m)
        near = np.argmin((xs_ - px) ** 2 + (ys - py) ** 2)
        found.append({"at": (xs_.mean(), ys.mean()), "root": (float(xs_[near]), float(ys[near])),
                      "r": float(np.sqrt(m.sum() / np.pi)) * 1.25})
    fins = []
    for p in sorted(found, key=lambda p: -p["r"]):
        dx, dy = p["at"][0] - px, p["at"][1] - py
        slot = "top" if dy < -0.6 * radius else ("far" if dx > 0.45 * radius else "near")
        if any(f["slot"] == slot for f in fins) or len(fins) == 3 or slot in drop:
            continue
        fin = {"slot": slot, "root": _pt(p["root"]), "shapes": [{"at": _pt(p["at"]), "r": round(p["r"]), "soft": soft}]}
        if slot in share:
            fin["share"] = share[slot]
        fins.append(fin)
    cx, cy, cr, cs = CHEEK
    eyes = eye_whites(rgb, inside, pivot, radius)
    fin_mask = np.zeros_like(alpha)
    for f in fins:
        for c in f["shapes"]:
            fin_mask |= np.hypot(xx - c["at"][0], yy - c["at"][1]) < c["r"]
    rigid = [(x, y, r) for x, y, r in eyes] + face(rgb, alpha, fin_mask, pivot, radius)
    return {
        "weights": weights,
        "tail": {"root": _pt(tail["root"]), "shapes": [{"at": _pt(tail["at"]), "r": round(tail["r"]), "soft": round(soft * 2)}]},
        "fins": fins,
        "cheek": [{"at": _pt((px + cx * radius, py + cy * radius)), "r": round(cr * radius), "soft": round(cs * radius)}],
        "rigid": [{"at": _pt((x, y)), "r": round(r), "soft": 8} for x, y, r in rigid],
        "wave": {"head_x": round(px + WAVE_HEAD * radius), "tail_x": round(xs.min() + WAVE_TAIL * radius)},
    }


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
            rigs[f"puff/{key}"] = rig(texture, frame["pivot"], frame["radius"], weights, FIN_DROP.get(key, ()),
                                  FIN_SHARE.get(key))
            print(f"puff/{key}: {len(rigs[f'puff/{key}']['fins'])} fins, {len(rigs[f'puff/{key}']['rigid'])} rigid face circles")
    # Only these poses' blocks are rewritten; the rest of the file keeps its text.
    text = BEND.read_text(encoding="utf-8")
    for key in rigs:
        text = re.sub(r',?\n    "' + re.escape(key) + r'": \{.*?\n    \}', "", text, flags=re.S)
    end = text.rindex("\n  }\n}")
    blocks = ",\n".join(block(key, entry) for key, entry in rigs.items())
    lead = "\n" if text[:end].rstrip().endswith("{") else ",\n"
    BEND.write_text(text[:end] + lead + blocks + text[end:], encoding="utf-8", newline="\n")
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
