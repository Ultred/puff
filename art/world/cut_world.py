"""Cuts the world layers out of the approved ChatGPT renders and writes game/assets/world/<biome>/, the manifest
game/assets/world/world.json ({"world": {id: {texture, size, pivot, source_sheet, source_rect, ...}}}) and contact.png
(every cut on mid-blue and dark, to check the edges).

Usage: python art/world/cut_world.py   (needs Pillow, numpy, scipy)

Only cuts: the painted pixels are kept as they are, and each piece gets an alpha matte against its sheet's own white
background (art/tools/matting.py, through cut_assets.cut_sheet). The far layer is opaque, so it is copied whole and
imported VRAM-compressed (DECISION-LOG 2026-12-04); everything else is lossless with mipmaps. A render that isn't in
art/approved/ yet (the occluders may come later) is skipped.
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
APPROVED = ROOT / "art" / "approved"
sys.path.insert(0, str(APPROVED))
sys.path.insert(0, str(ROOT / "art" / "tools"))
import cut_assets  # noqa: E402
from godot_import import set_import  # noqa: E402

BIOME = "shallows"
GAME = ROOT / "game" / "assets" / "world"
SCRATCH = ROOT / "build" / "world_cut"
# Soft edges (the sand band's wavy top) and out-of-focus edges (the occluders) fade far from the clear paint, so faint
# marks join a piece from farther away than on the cast sheets.
SOFT = dict(cut_assets.CREAM, seed=30.0, reach=40)
BLUR = {"solid_core": 70.0}
SAND = dict(BLUR, solid_fill=True)
# The sand band's pale hilltops sit close to the white, but the white around it is flat (2 at most), so a low line
# keeps the whole body opaque.
BAND = {"solid_core": 20.0, "solid_fill": True}
FAR = "bg-shallows-far.png"
# Per render: grid (cols, rows), matting, and per cell the pieces in grid order (name, how, logic px or None).
# A biome's pieces go to world/<biome>/ with ids <biome>_<name>; "biome": "" marks pieces every biome shares.
SHEETS = {
    "bg-shallows-mid.png": {"grid": (1, 1), "matte": cut_assets.CREAM, "cells": [[("mid", "all", None)]]},
    "props-near.png": {"grid": (3, 2), "matte": cut_assets.CREAM, "cells": [
        [("brain_coral", "all", 50)], [("sponge_rock", "all", 50)], [("kelp", "all", 50)],
        [("mossy_rock", "all", 50)], [("sea_fan", "all", 50)], [("starfish_rock", "all", 50)],
    ]},
    "seabed_coral_strip.png": {"grid": (1, 1), "matte": SOFT, "bare": (255, 255, 255), "cells": [[("sand", "all", None, BAND)]]},
    "occluders.png": {"grid": (5, 1), "matte": SOFT, "cells": [
        [("occluder_coral", "all", None, BLUR)], [("occluder_kelp", "all", None, BLUR)], [("occluder_rock", "all", None, BLUR)],
        [("occluder_fan", "all", None, BLUR)], [("occluder_grass", "all", None, BLUR)],
    ]},
    "sprites/pearl_mound.png": {"grid": (3, 1), "matte": SOFT, "biome": "", "cells": [
        [("pearl_mound_idle", "all", 34, SAND)], [("pearl_mound_near", "all", 34, SAND)],
        [("pearl_mound_open", "all", 34, SAND)],
    ]},
}
BLUE = (58, 110, 165, 255)
DARK = (24, 22, 30, 255)


def sand_top(path: Path) -> int:
    """The sand's surface in a strip: the median top of its opaque columns away from the soft ends (plants poke above
    it in a few columns only)."""
    alpha = np.asarray(Image.open(path))[..., 3] > 200
    cols = [c for c in range(alpha.shape[1] // 6, alpha.shape[1] * 5 // 6) if alpha[:, c].any()]
    return int(np.median([int(np.argmax(alpha[:, c])) for c in cols]))


def contact(paths: list[Path]) -> None:
    thumb, gap = 300, 10
    w = gap + len(paths) * (thumb + gap)
    sheet = Image.new("RGBA", (w, 2 * (thumb + gap) + gap), BLUE)
    for n, p in enumerate(paths):
        img = Image.open(p).convert("RGBA")
        k = min(thumb / img.width, thumb / img.height)
        t = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
        for row, colour in enumerate((BLUE, DARK)):
            tile = Image.new("RGBA", (thumb, thumb), colour)
            tile.alpha_composite(t, ((thumb - t.width) // 2, (thumb - t.height) // 2))
            sheet.alpha_composite(tile, (gap + n * (thumb + gap), gap + row * (thumb + gap)))
    sheet.convert("RGB").save(HERE / "contact.png", optimize=True)


def main() -> None:
    if SCRATCH.exists():
        shutil.rmtree(SCRATCH)
    cut_assets.OUT = SCRATCH
    entries = []
    for sheet, spec in SHEETS.items():
        if not (APPROVED / sheet).exists():
            print(f"skipped {sheet}: not in art/approved yet")
            continue
        biome = spec.get("biome", BIOME)
        kind = f"world/{biome}" if biome else "world"
        for e in cut_assets.cut_sheet(sheet, dict(spec, kind=kind)):
            entries.append(dict(e, biome=biome))
    keep = {f"{e['kind']}/{e['name']}.png" for e in entries} | {f"world/{BIOME}/far.png"}
    for old in GAME.rglob("*.png"):
        if old.relative_to(GAME.parent).as_posix() not in keep:
            old.unlink()
            Path(f"{old}.import").unlink(missing_ok=True)
    group = {}
    for e in entries:
        src = SCRATCH / e["kind"] / f"{e['name']}.png"
        dest = GAME.parent / e["kind"]
        dest.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dest / src.name)
        set_import(dest / f"{src.name}.import")
        entry = {k: e[k] for k in ("texture", "size", "pivot", "source_sheet", "source_rect")}
        if e["name"] == "sand":
            entry["sand_top"] = sand_top(src)
        group[f"{e['biome']}_{e['name']}" if e["biome"] else e["name"]] = entry
        if e["_logic"] and max(e["_visible"]) < 3 * e["_logic"]:
            print(f"  {e['name']}: {max(e['_visible'])} px is under 3x its {e['_logic']} px")
    far = Image.open(APPROVED / FAR)
    assert far.mode == "RGB", "the far layer is opaque"
    dest = GAME / BIOME
    shutil.copy2(APPROVED / FAR, dest / "far.png")
    set_import(dest / "far.png.import", vram=True)
    group[f"{BIOME}_far"] = {"texture": f"res://assets/world/{BIOME}/far.png", "size": list(far.size),
                             "pivot": [far.width / 2, far.height / 2], "source_sheet": f"art/approved/{FAR}",
                             "source_rect": [0, 0, far.width, far.height]}
    (GAME / "world.json").write_text(json.dumps({"world": group}, indent=2) + "\n", encoding="utf-8")
    contact([SCRATCH / e["kind"] / f"{e['name']}.png" for e in entries])
    shutil.rmtree(SCRATCH)


if __name__ == "__main__":
    main()
