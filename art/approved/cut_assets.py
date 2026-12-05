"""Cuts the hazards, pickups, effects and skins out of the approved ChatGPT sheets here and writes cut/, the game copies,
game/assets/assets.json and cut_contact.png.

Usage: python art/approved/cut_assets.py   (needs Pillow, numpy, scipy)

Only cuts: the painted pixels are kept as they are, and each item gets an alpha matte against its sheet's own background.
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
sys.path.insert(0, str(ROOT / "art" / "tools"))
import contact as contact_sheet  # noqa: E402
import sheet_cut  # noqa: E402
from godot_import import set_import  # noqa: E402
from sheet_cut import CREAM, TEAL, cut_sheet  # noqa: E402
from paths import build_dir, cut_all  # noqa: E402

BUILD = build_dir("approved")
OUT = BUILD / "cut"
sheet_cut.configure(HERE, OUT)
GAME = ROOT / "game" / "assets"

# Per sheet: grid (cols, rows), matting settings, and per cell the items cut from it in grid order.
# An item keeps "all" marks in its cell, only the "main" piece (detached bubbles, sparkles and motion lines dropped),
# or the pieces nearest the given sheet points. "logic" is the size the game draws it at on the 960 x 540 grid.
# On paper, gaps enclosed by an item that are the paper's own colour are see-through, except at the "fill" points
# (eye whites, teeth and a fortune slip painted in exactly the paper's colour) and small specks ringed by ink.
SHEETS = {
    "hazards.png": {"kind": "hazards", "grid": (4, 2), "matte": CREAM, "cells": [
        [("shark", "main", 110, {"fill": [(323, 167), (377, 161), (304, 271), (299, 249)]})],
        [("moray", "main", 200, {"fill": [(760, 215)]})],
        [("seagull", [(1180, 200)], 80, {"fill": [(1169, 233)]}), ("seagull_shadow", [(1120, 370)], 80, {"soft": True})],
        [("tiger_shark", "main", 140, {"fill": [(1429, 227), (1375, 226), (1391, 296)]})],
        [], [], [], [],
    ]},
    "pickups.png": {"kind": "pickups", "grid": (4, 2), "matte": CREAM, "cells": [
        [("bubbles", "all", 22)],
        [],
        [],
        [("o2_tank", "all", 36)],
        [("shield", "all", 36)],
        [("mega", "all", 36)],
        [("magnet", "all", 36)],
        [("fortune_cookie", "all", 36, {"fill": [(1602, 598)]})],
    ]},
    "vfx.png": {"kind": "vfx", "grid": (4, 3), "matte": TEAL, "cells": [
        [("bubble_trail", "all", None)],
        [("gulp_burst", "all", None)],
        [("air_jet", "all", None)],
        [("splash", "all", None)],
        [("bonk", "all", None)],
        [("sparkles", "all", None)],
        [("sand_puff", "all", None)],
        [], [], [],
        [("jelly_zap", "all", None)],
        [("dizzy", "all", None)],
    ]},
    # Strips played as animations (FrameAnim "vfx.<anim>", assets/vfx/anims.json): one frame per cell, each hung on its
    # cell's centre, as the renders are drawn registered to it. An empty cell is a drawing left out.
    # The Bubble Shield, arrived transparent: the clean ring's idle wobble (row 1; row 2 is a wrong render), the hit
    # and break (row 2: dent, bulge and crack, burst, last droplets; row 1 is reference only), one rim bubble wobbling,
    # and the speed teardrop (front on the right).
    "sprites/shield_ring_idle.png": {"kind": "vfx", "grid": (4, 2), "pivot": "cell",
                                     "anim": {"name": "shield_ring", "fps": 8, "loop": True},
                                     "cells": [[(f"shield_ring_{i}", "all", 80)] for i in range(4)] + [[]] * 4},
    "sprites/shield_painted_v2.png": {"kind": "vfx", "grid": (4, 2), "pivot": "cell",
                                      "anim": {"name": "shield_break", "fps": 12, "loop": False},
                                      "cells": [[]] * 4 + [[(f"shield_break_{i}", "all", 80)] for i in range(4)]},
    "sprites/shield_rim_bubble.png": {"kind": "vfx", "grid": (4, 1), "pivot": "cell",
                                      "anim": {"name": "shield_rim_bubble", "fps": 8, "loop": True},
                                      "cells": [[(f"shield_rim_bubble_{i}", "all", 8)] for i in range(4)]},
    "sprites/shield_speed.png": {"kind": "vfx", "grid": (4, 1), "pivot": "cell",
                                 "anim": {"name": "shield_speed", "fps": 10, "loop": True},
                                 "cells": [[(f"shield_speed_{i}", "all", 100)] for i in range(4)]},
    # Ring to teardrop in six drawings (row 1) and the bow wave in front of the speed teardrop (row 2, a loop): spaced
    # unevenly, so each row's drawings are found as blobs; each hung on its front (right) edge; the glow haze dropped.
    "sprites/shield_speed_transition.png": {"kind": "vfx", "grid": (6, 2), "blobs": 3, "alpha_floor": 40, "hang": "front",
                                            "anim": [{"name": "shield_to_speed", "fps": None, "loop": False},
                                                     {"name": "shield_bow", "fps": 11, "loop": True}],
                                            "cells": [[(f"shield_to_speed_{i}", "all", 72)] for i in range(6)]
                                            + [[(f"shield_bow_{i}", "all", 80)] for i in range(4)] + [[]] * 2},
    # The shield's own bow wave (shield_bow_wide.png is the approved look; this is its eight-frame seamless loop): a wide
    # soft arc of pushed water with a foam lip, its inner side fading out; two rows of four equal cells, each hung on its
    # inner edge so the loop never jitters; a low alpha floor keeps the soft fade.
    "sprites/shield_bow_wide_loop.png": {"kind": "vfx", "grid": (4, 2), "hang": "inner", "alpha_floor": 20,
                                         "anim": {"name": "shield_bow_wide", "fps": 11, "loop": True},
                                         "cells": [[(f"shield_bow_wide_{i}", "all", 80)] for i in range(8)]},
    # The shield bow wave's way out (shield_bow_breakup.png): the intact arc, its lip curling forward, splitting into pieces
    # and droplets that travel right, tiny bubbles fading. The first two hang on their inner edge as the loop does, the
    # rest keep the second's place in their cell, so the arc breaks up in place. Played once.
    "sprites/shield_bow_breakup.png": {"kind": "vfx", "grid": (4, 2), "hang": "inner", "inner_frames": 2, "alpha_floor": 20,
                                       "anim": {"name": "shield_bow_breakup", "fps": 22, "loop": False},
                                       "cells": [[(f"shield_bow_breakup_{i}", "all", 80)] for i in range(8)]},
    # The lit pickups, transparent, six equal cells a row, each drawing hung on its cell's centre: the pearl's looping
    # shimmer, the air bubble's looping wobble, then the pearl's collect pop (3) and the air bubble's burst (3). Per
    # cell anims, since one row holds two.
    "sprites/pickups_lit.png": {"kind": "vfx", "grid": (6, 3), "pivot": "cell", "alpha_floor": 40,
                                "anim": [{"name": "pearl_shimmer", "fps": 8, "loop": True}] * 6
                                + [{"name": "air_bubble", "fps": 8, "loop": True}] * 6
                                + [{"name": "pearl_pop", "fps": 14, "loop": False}] * 3
                                + [{"name": "bubble_burst", "fps": 14, "loop": False}] * 3,
                                "cells": [[(f"pearl_shimmer_{i}", "all", 26)] for i in range(6)]
                                + [[(f"air_bubble_{i}", "all", 22)] for i in range(6)]
                                + [[(f"pearl_pop_{i}", "all", None)] for i in range(3)]
                                + [[(f"bubble_burst_{i}", "all", None)] for i in range(3)]},
    # Eight speed streaks stacked in rows (head on the right), each its own piece for the screen-edge speed lines.
    "sprites/speed_streaks.png": {"kind": "vfx", "grid": (1, 8), "matte": CREAM, "pieces": 30,
                                  "cells": [[(f"speed_streak_{i}", "all", None)] for i in range(8)]},
    # Soft glows close to the paper's white keep their light colour with an alpha that fades with them (matting.glass).
    "sprites/mega_powerup.png": {"kind": "vfx", "grid": (6, 1), "matte": CREAM, "pivot": "cell",
                                 "anim": {"name": "mega_powerup", "fps": 14, "loop": False},
                                 "cells": [[(f"mega_powerup_{i}", "all", 100, {"glass": 110.0})] for i in range(6)]},
    "skins.png": {"kind": "skins", "grid": (3, 2), "matte": CREAM, "cells": [
        [("sunny", "main", None, {"fill": [(312, 193), (400, 175), (396, 267)]})],
        [("blush", "main", None, {"fill": [(818, 193), (905, 175), (901, 266)]})],
        [("lagoon", "main", None, {"fill": [(1328, 193), (1416, 175), (1412, 267)]})],
        [("mint", "main", None, {"fill": [(312, 696), (400, 677), (396, 769)]})],
        [("grape", "main", None, {"fill": [(818, 697), (905, 678), (902, 770)]})],
        [("golden", "main", None)],
    ]},
}


CROPS = ["shark", "seagull_shadow", "bubbles", "o2_tank", "shield_ring_0", "air_jet", "golden"]


def contact(entries: list[dict]) -> None:
    """build/art/approved/cut_contact.png: every item on mid-blue with its name and pivot, then edge crops."""
    items = []
    for e in entries:
        img = Image.open(OUT / f"{e['kind']}/{e['name']}.png").convert("RGBA")
        items.append({"image": img, "label": f"{e['kind']}/{e['name']} {e['size'][0]}x{e['size'][1]}",
                      "pivot": e["pivot"], "crop": e["name"] in CROPS})
    contact_sheet.labelled(items, BUILD / "cut_contact.png")


def write_anims(entries: list[dict]) -> None:
    """The strips as FrameAnim manifests, assets/<kind>/anims.json: {anim: {frames, fps, loop, size}}, size the median
    frame's, so every frame of a strip keeps one scale."""
    anims: dict = {}
    for e in entries:
        if e["_anim"]:
            spec = e["_anim"]
            entry = {"frames": [], "fps": spec["fps"], "loop": spec["loop"]}
            anim = anims.setdefault(e["kind"], {}).setdefault(spec["name"], entry)
            anim["frames"].append({k: e[k] for k in ("texture", "size", "pivot", "source_rect")})
    for kind, table in anims.items():
        for anim in table.values():
            sizes = np.array([f["size"] for f in anim["frames"]])
            anim["size"] = [int(np.median(sizes[:, 0])), int(np.median(sizes[:, 1]))]
        (GAME / kind / "anims.json").write_text(json.dumps(table, indent=2) + "\n", encoding="utf-8", newline="\n")


def main() -> None:
    entries = cut_all(OUT, SHEETS, cut_sheet)
    contact(entries)
    manifest = {}
    for e in entries:
        manifest.setdefault(e["kind"], {})[e["name"]] = {k: e[k] for k in ("texture", "size", "pivot", "source_sheet", "source_rect")}
    for kind in manifest:
        dest = GAME / kind
        dest.mkdir(parents=True, exist_ok=True)
        for old in dest.glob("*.png"):
            if old.stem not in manifest[kind]:
                old.unlink()
                Path(f"{old}.import").unlink(missing_ok=True)
        for f in (OUT / kind).glob("*.png"):
            shutil.copy2(f, dest / f.name)
            set_import(dest / f"{f.name}.import")
    (GAME / "assets.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8", newline="\n")
    write_anims(entries)
    print("\nsize check (visible px vs 3x logic):")
    for e in entries:
        if e["_logic"]:
            long = max(e["_visible"])
            print(f"  {e['kind']}/{e['name']}: {long} px vs {3 * e['_logic']} -> {'ok' if long >= 3 * e['_logic'] else 'SHORT'} ({long / e['_logic']:.1f}x)")


if __name__ == "__main__":
    main()
