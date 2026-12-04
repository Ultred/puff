"""TEST ONLY: stand-in props for the depth test scene (game/tools/depth_test.tscn), cut from props.png with the same
matting as cut_assets.py, plus one plain crop of the shallows sand strip from environments.png. Replaced when the
shallows layer renders arrive (docs/research/depth-and-atmosphere.md). Usage: python art/approved/cut_depth_test.py
Writes game/assets/depth_test/*.png (lossless, mipmapped) and manifest.json {name: {texture, size, pivot}}."""
import json
import shutil
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cut_assets  # noqa: E402

HERE = cut_assets.HERE
DEST = cut_assets.GAME / "depth_test"
SCRATCH = cut_assets.ROOT / "build" / "depth_test_cut"
# props.png is a 4 x 3 grid; an empty cell is skipped. The bottom row's faint sand marks join, so its centre cell holds the arch and the helmet, picked by point.
PROPS = {"kind": "depth_test", "grid": (4, 3), "matte": cut_assets.CREAM, "cells": [
    [], [], [], [("crates", "all", None)],
    [], [], [("clam_rock", "all", None)], [("anchor", "all", None)],
    [], [("coral_arch", [(545, 880)], None), ("helmet", [(915, 870)], None)], [], [],
]}
# The sand along the bottom of the shallows panel, inside its painted frame (an opaque rectangle, so no matte).
SAND = ("sand_strip", "environments.png", (40, 368, 850, 426))
# The approved far layer, copied whole; soft far layers import VRAM-compressed (CLAUDE.md).
FAR = "bg-shallows-far.png"


def main() -> None:
    if SCRATCH.exists():
        shutil.rmtree(SCRATCH)
    cut_assets.OUT = SCRATCH
    entries = cut_assets.cut_sheet("props.png", PROPS)
    name, sheet, box = SAND
    (SCRATCH / "depth_test").mkdir(parents=True, exist_ok=True)
    strip = Image.open(HERE / sheet).convert("RGB").crop(box)
    strip.save(SCRATCH / "depth_test" / f"{name}.png", optimize=True)
    entries.append({"name": name, "texture": f"res://assets/depth_test/{name}.png", "size": list(strip.size),
                    "pivot": [strip.size[0] / 2, strip.size[1] / 2]})
    if DEST.exists():
        for old in DEST.glob("*.png"):
            old.unlink()
    DEST.mkdir(parents=True, exist_ok=True)
    manifest = {}
    for e in entries:
        src = SCRATCH / "depth_test" / f"{e['name']}.png"
        shutil.copy2(src, DEST / src.name)
        cut_assets.set_import(DEST / f"{src.name}.import")
        manifest[e["name"]] = {k: e[k] for k in ("texture", "size", "pivot")}
    shutil.copy2(HERE / FAR, DEST / "far.png")
    vram = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\nmipmaps/generate=true\n'
    if not (DEST / "far.png.import").exists():
        (DEST / "far.png.import").write_text(vram, encoding="utf-8")
    manifest["far"] = {"texture": "res://assets/depth_test/far.png", "size": [1774, 887], "pivot": [887, 443.5]}
    (DEST / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    (DEST / "README.md").write_text("TEST ONLY: stand-in props for tools/depth_test.tscn, made by "
                                    "art/approved/cut_depth_test.py. Never use them in the game.\n", encoding="utf-8")
    shutil.rmtree(SCRATCH)


if __name__ == "__main__":
    main()
