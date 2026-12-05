"""Cleans the white fringe off already-cut PNGs in place (matting.decontaminate): edge pixels that still carry the sheet's
white take the paint beside them, loose pale flecks go, and fully transparent pixels carry the neighbouring colour.

Usage: python art/tools/defringe.py <folder or png> [...]   (needs Pillow, numpy, scipy)

New cuts get this from matting.matte already; this is for pieces cut before that, when a full re-cut would also move
other work. A piece the clean-up would shrink by more than SHRINK (a glassy, white-edged one) is left as it was.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import matting  # noqa: E402

SHRINK = 0.03


def defringe(path: Path) -> str:
    img = Image.open(path).convert("RGBA")
    before = np.asarray(img)
    after = matting.decontaminate(before.copy())
    solid_before = int((before[..., 3] >= 128).sum())
    solid_after = int((after[..., 3] >= 128).sum())
    if solid_before and (solid_before - solid_after) / solid_before > SHRINK:
        return f"{path.name}: left as it was (would lose {100 * (solid_before - solid_after) / solid_before:.1f}% of its body)"
    Image.fromarray(after, "RGBA").save(path, optimize=True)
    return f"{path.name}: {int((before != after).any(axis=2).sum())} px cleaned"


def main() -> None:
    for arg in sys.argv[1:]:
        target = Path(arg)
        for png in sorted(target.rglob("*.png")) if target.is_dir() else [target]:
            print(defringe(png))


if __name__ == "__main__":
    main()
