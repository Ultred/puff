"""Measures what the Bubble Shield needs to fit Puff and writes game/assets/cast/shield_fit.json:

- "puff": per Puff drawing (keyed by its texture), how far its paint reaches from the pivot (the ball centre) in each of
  BINS directions, texture px: spikes, fins and tail included, so the bubble can be sized round the whole silhouette.
- "shield": per shield drawing (ring, the in-betweens one by one, the teardrop), how far the rim's outer edge is from
  the bubble's middle in each direction, in the drawing's ring radii (the shield's size unit), the least over a loop's
  frames. Spikes may sit in the translucent tube but never past its outline; the ring is painted wider than tall.

Usage: python art/sprites/shield_fit.py   (after cut_sprites.py, cut_poses.py or cut_assets.py; needs Pillow, numpy)
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "game"
OUT = GAME / "assets" / "cast" / "shield_fit.json"
BINS = 72
PAINT_ALPHA = 64  # Puff's soft outline counts from here
RIM_ALPHA = 96  # the rim's tube and outline; the faint film inside it is lower
GAP_PX = 3
RAY_STEP = 0.5


def _load(texture: str) -> np.ndarray:
    return np.asarray(Image.open(GAME / texture.replace("res://", "")).convert("RGBA"))[:, :, 3]


def reach(texture: str, pivot: list) -> list:
    """The farthest paint from the pivot in each direction (bin i covers angle i * 360 / BINS onward), texture px."""
    alpha = _load(texture)
    ys, xs = np.nonzero(alpha >= PAINT_ALPHA)
    # Each pixel's four corners, so the reach is never short by the pixel's own size.
    out = np.zeros(BINS)
    for cx, cy in ((0, 0), (1, 0), (0, 1), (1, 1)):
        dx = xs + cx - float(pivot[0])
        dy = ys + cy - float(pivot[1])
        dist = np.hypot(dx, dy)
        bins = (np.floor(np.mod(np.arctan2(dy, dx), 2 * math.pi) / (2 * math.pi) * BINS)).astype(int) % BINS
        np.maximum.at(out, bins, dist)
    return [round(float(v), 1) for v in out]


def outer(texture: str, centre: tuple, ring_px: float) -> list:
    """The rim's outer edge from the bubble's middle along each bin's middle ray, in ring radii: out through the first
    stretch of rim paint (gaps of up to GAP_PX allowed), or the drawing's edge where the ray meets no rim."""
    alpha = _load(texture)
    h, w = alpha.shape
    out = []
    for i in range(BINS):
        angle = (i + 0.5) / BINS * 2 * math.pi
        way = (math.cos(angle), math.sin(angle))
        r, edge, inside = 0.0, None, False
        while True:
            x, y = centre[0] + way[0] * r, centre[1] + way[1] * r
            if not (0 <= x < w and 0 <= y < h):
                break
            if alpha[int(y), int(x)] >= RIM_ALPHA:
                inside, edge = True, r
            elif inside and r - edge > GAP_PX:
                break
            r += RAY_STEP
        out.append(round((edge if edge is not None else r) / ring_px, 4))
    return out


def _least(profiles: list) -> list:
    return [min(p[i] for p in profiles) for i in range(BINS)]


def shield_profiles() -> dict:
    cfg = json.loads((GAME / "data" / "puff_rig.json").read_text(encoding="utf-8"))["shield"]
    anims = json.loads((GAME / "assets" / "vfx" / "anims.json").read_text(encoding="utf-8"))
    out = {}
    for key in ("ring", "speed"):
        look = cfg[key]
        anim = anims[look["anim"].split(".")[1]]
        ring_px = float(look["ring"]) * float(anim["size"][0])
        profiles = []
        for frame in anim["frames"]:
            centre = (frame["pivot"][0] + look["centre"][0] * ring_px, frame["pivot"][1] + look["centre"][1] * ring_px)
            profiles.append(outer(frame["texture"], centre, ring_px))
        out[key] = _least(profiles)
    look = cfg["to_speed"]
    anim = anims[look["anim"].split(".")[1]]
    out["to_speed"] = []
    for frame, ring_px in zip(anim["frames"], look["radii_px"]):
        centre = (frame["pivot"][0] + look["centre"][0] * ring_px, frame["pivot"][1] + look["centre"][1] * ring_px)
        out["to_speed"].append(outer(frame["texture"], centre, float(ring_px)))
    return out


def puff_reaches() -> dict:
    out = {}
    poses = json.loads((GAME / "assets" / "cast" / "poses.json").read_text(encoding="utf-8"))["puff"]
    anims = json.loads((GAME / "assets" / "cast" / "puff_anim" / "anims.json").read_text(encoding="utf-8"))
    entries = list(poses.values()) + [frame for anim in anims.values() for frame in anim["frames"]]
    for entry in entries:
        out[entry["texture"]] = {"size": entry["size"], "reach": reach(entry["texture"], entry["pivot"])}
    return out


def main() -> None:
    data = {"bins": BINS, "puff": puff_reaches(), "shield": shield_profiles()}
    OUT.write_text(json.dumps(data, separators=(",", ":")) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote {OUT.relative_to(ROOT)}: {len(data['puff'])} Puff drawings")


if __name__ == "__main__":
    main()
