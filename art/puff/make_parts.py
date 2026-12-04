"""Builds Puff's vector rig parts, layout, palette and preview. Usage: python art/puff/make_parts.py [--skin mega|rage]

Design numbers are written at 2x and multiplied by U on output, so every SVG is in logic px
(1 unit = 1 px of the 960x540 grid) and imports into Godot at scale 3. Drawings live in shapes.py,
the palette and brush primitives in ink.py, the face in face.py. --skin writes a recoloured copy of the parts to parts-<skin>/.
"""
import json
import math
import random
import re
import sys
from pathlib import Path

import face
import shapes
from ink import INK_W, PAL, SKINS, U, _bbox

HERE = Path(__file__).parent

# (R at 2x, roundness 0 torpedo - 1 ball, cheek swell): close steps so neighbouring keys barely differ and a cross-fade never shows a ghost.
BODY_KEYS = [(36, 0.0, 0.0), (42, 0.2, 0.0), (50, 0.4, 0.3), (58, 0.58, 0.7), (66, 0.72, 1.0),
             (76, 0.82, 0.7), (88, 0.9, 0.35), (102, 0.96, 0.1), (116, 1.0, 0.0)]
SIZE_KEYS = {"lg": 1.0, "md": 0.75, "sm": 0.5625}

# Anchors are authored at five radii and interpolated to every body key.
ANCHOR_R = [36, 50, 66, 88, 116]
ANCHORS = {
    "eye_near": [[0.3, -0.72], [0.30, -0.5], [0.24, -0.37], [0.27, -0.32], [0.27, -0.29]],
    "eye_far": [[0.84, -0.68], [0.78, -0.45], [0.66, -0.34], [0.67, -0.3], [0.67, -0.27]],
    "mouth": [[0.55, 0.16], [0.6, 0.17], [0.52, 0.21], [0.51, 0.24], [0.5, 0.26]],
    "blush_near": [[0.3, -0.12], [0.26, 0.1], [0.16, 0.12], [0.16, 0.12], [0.17, 0.12]],
    "blush_far": [[0.92, -0.16], [0.9, 0.04], [0.84, 0.07], [0.84, 0.07], [0.84, 0.07]],
    "fin_front": [[-0.08, 0.52], [-0.14, 0.45], [-0.24, 0.36], [-0.3, 0.3], [-0.35, 0.25]],
    "fin_back": [[0.3, 0.84], [0.66, 0.66], [0.9, 0.42], [0.94, 0.34], [0.96, 0.3]],
    "fin_dorsal": [[-0.22, -0.84], [-0.22, -0.88], [-0.26, -0.9], [-0.3, -0.92], [-0.3, -0.92]],
    "tail": [[-0.9, -0.02], [-0.9, -0.02], [-0.91, 0.0], [-0.94, 0.02], [-0.97, 0.05]],
}


def anchors_at(R):
    out = {}
    for name, rows in ANCHORS.items():
        for i in range(len(ANCHOR_R) - 1):
            if ANCHOR_R[i] <= R <= ANCHOR_R[i + 1]:
                w = (R - ANCHOR_R[i]) / (ANCHOR_R[i + 1] - ANCHOR_R[i])
                out[name] = [round(rows[i][k] + (rows[i + 1][k] - rows[i][k]) * w, 4) for k in (0, 1)]
                break
    return out


def spike_ring():
    rnd = random.Random("spikes")
    variants = ["erect_a", "erect_c", "erect_b"]
    ring = []
    for i in range(15):
        ang = -160 + i * 320 / 14 + rnd.uniform(-4, 4)
        ring.append([round(ang, 1), variants[(i + rnd.randint(0, 2)) % 3]])
    return ring


def write(folder, name, content, note, recolor=None):
    xs = [p[0] * U for p in _bbox]
    ys = [p[1] * U for p in _bbox]
    _bbox.clear()
    x0, y0 = math.floor(min(xs)) - 1, math.floor(min(ys)) - 1
    x1, y1 = math.ceil(max(xs)) + 1, math.ceil(max(ys)) + 1
    w, h = x1 - x0, y1 - y0
    if recolor:
        content = re.sub(r"#[0-9A-F]{6}", lambda m: recolor.get(m.group(0), m.group(0)), content)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{x0} {y0} {w} {h}">\n'
           f'<!-- Puff rig part "{name}": {note}. Pivot = (0,0) here = ({-x0},{-y0}) px from the top-left. 1 unit = 1 logic px; import at scale 3. -->\n'
           f'<g id="{name}">{content}</g>\n</svg>\n')
    (folder / f"{name}.svg").write_text(svg, encoding="utf-8")
    return {"file": f"{folder.name}/{name}.svg", "size": [w, h], "pivot_px": [-x0, -y0], "offset": [x0, y0], "note": note}, content


def skin_map(skin):
    return {PAL[k]: v for k, v in SKINS[skin].items()} if skin else None


def build(skin=None):
    folder = HERE / (f"parts-{skin}" if skin else "parts")
    folder.mkdir(exist_ok=True)
    for old in folder.glob("*.svg"):
        old.unlink()
    meta, defs = {}, {}
    recolor = skin_map(skin)

    def add(name, content, note):
        meta[name], defs[name] = write(folder, name, content, note, recolor)

    keys = []
    for i, (R, t, ch) in enumerate(BODY_KEYS, 1):
        _bbox.clear()
        anc = anchors_at(R)
        content, (a, b) = shapes.body(R, t, ch, anc["mouth"], f"body_k{i}")
        add(f"body_k{i}", content, f"body key {i}, drawn at radius {R * U:g}; pivot = body centre")
        keys.append({"id": f"body_k{i}", "R": R * U, "a": round(a * U, 2), "b": round(b * U, 2), "roundness": t, "cheek": ch, "anchors": anc})
    for sk, g in SIZE_KEYS.items():
        add(f"eye_white_{sk}", face.eye_white(g, f"eye_white_{sk}"), "eye white; pivot = eye centre")
        for frac in (25, 50, 75, 100):
            add(f"lid_{frac}_{sk}", face.lid(g, frac / 100, f"lid_{frac}_{sk}"), f"upper lid {frac}% closed; pivot = eye centre")
        for kind in ("star", "spiral", "x", "flame"):
            add(f"eye_{kind}_{sk}", face.special_eye(kind, g, f"eye_{kind}_{sk}"), "special eye drawn over the eye white in place of the pupil; pivot = eye centre")
        for kind in ("arch", "determined", "raised"):
            add(f"brow_{kind}_{sk}", face.brow(kind, g, f"brow_{kind}_{sk}"), "brow; pivot = brow centre; mirror x for the far eye")
        for kind in ("grin", "o", "determined", "gulp", "scream", "tongue"):
            add(f"mouth_{kind}_{sk}", face.mouth(kind, g, f"mouth_{kind}_{sk}"), "mouth; pivot = top-lip centre (tooth anchor)")
        add(f"tooth_{sk}", face.tooth(g, f"tooth_{sk}"), "buck tooth; pivot = top centre, at the mouth pivot")
        for kind in ("front", "back", "dorsal"):
            add(f"fin_{kind}_{sk}", shapes.fin(kind, g, f"fin_{kind}_{sk}"), "fin; pivot = root where it joins the body")
        add(f"tail_{sk}", shapes.tail(g, f"tail_{sk}"), "curled tail; pivot = root where it joins the body")
    for kind in shapes.SPIKES:
        add(f"spike_{kind}", shapes.spike(kind, f"spike_{kind}"), "spike pointing up, tip swept to local -x; pivot = base centre (tucked under the body edge)")
    add("pupil", face.pupil("pupil"), "pupil with highlight, no outline (scales freely); pivot = centre")
    add("spot_a", shapes.spot("a", "spot_a"), "body spot, no outline; pivot = centre")
    add("spot_b", shapes.spot("b", "spot_b"), "small body spot, no outline; pivot = centre")
    add("blush", shapes.blush("blush"), "cheek blush, no outline; pivot = centre")
    if skin:
        return None, defs

    layout = {
        "units": "logic px of the 960x540 grid; SVGs import at scale 3, sprites at scale 1/3",
        "outline_logic_px": INK_W * U,
        "body_keys": keys,
        "size_keys": SIZE_KEYS,
        "face_scale": "f = 0.25 + 0.75 * r / 58",
        "attach_scale": "g = 0.5 + 0.5 * r / 58",
        "anchors_note": "body_keys[i].anchors: [u, v] per part; position = (u * a, v * b) of that key scaled by r / R; lerp between keys by r",
        "spots": [[-0.42, -0.42, 1.0, "spot_a"], [-0.12, 0.56, 0.8, "spot_b"], [-0.68, 0.14, 0.6, "spot_a"], [0.02, -0.72, 0.55, "spot_b"]],
        "spot_scale": "0.35 + 0.65 * r / 58",
        "face_offsets_logic_px": {"brow_arch": [1, -21], "brow_determined": [2, -14], "brow_raised": [1, -23], "far_brow_inset": 3},
        "spikes": {"ring": spike_ring(), "ring_folded": 0.8, "ring_erect": 0.93, "show_from_a": 0.45, "erect_at_a": 0.7},
        "skins": {k: skin_map(k) for k in SKINS},
        "z_order": ["tail", "fin_back", "fin_dorsal", "spikes", "body", "spots", "blush_far", "fin_front",
                    "eye_far (white, pupil or special eye, lid, brow)", "eye_near (same)", "blush_near", "mouth", "tooth"],
        "parts": meta,
    }
    (HERE / "layout.json").write_text(json.dumps(layout, indent=1), encoding="utf-8")
    (HERE / "palette.json").write_text(json.dumps({
        "locked": "2026-12-04",
        "outline": {"color": PAL["ink"], "width_logic_px": INK_W * U, "width_at_3x_px": INK_W * U * 3, "rule": "every part drawn with this one weight; shown at 0.75-1.0 of drawn size"},
        "colors": PAL,
        "skins": SKINS,
    }, indent=1), encoding="utf-8")
    return layout, defs


def preview(layout, defs):
    tpl = (HERE / "preview.template.html").read_text(encoding="utf-8")
    symbols = "\n".join(f'<g id="{k}">{v}</g>' for k, v in defs.items())
    rig = (HERE / "rig.js").read_text(encoding="utf-8")
    out = tpl.replace("/*LAYOUT*/", json.dumps(layout)).replace("/*RIG*/", rig).replace("<!--DEFS-->", symbols)
    (HERE / "preview.html").write_text(out, encoding="utf-8")


if __name__ == "__main__":
    if "--skin" in sys.argv:
        name = sys.argv[sys.argv.index("--skin") + 1]
        _, d = build(name)
        print(f"{len(d)} {name} parts written to {HERE / ('parts-' + name)}")
    else:
        lay, d = build()
        preview(lay, d)
        print(f"{len(d)} parts written to {HERE / 'parts'}")
