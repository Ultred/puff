`cut_world.py` cuts the world layers out of the approved background renders in `art/approved/` (bg-shallows-far, bg-shallows-mid, props-near, seabed-strips, occluders) into `game/assets/world/<biome>/` and the manifest `game/assets/world/world.json` (group `world`, ids `<biome>_<piece>`; the sand strips also carry `sand_top`, the sand surface in source px), plus `contact.png` (every cut on blue and dark).

- `python art/world/cut_world.py` (Pillow, numpy, scipy). Only cuts: alpha matting against the render's white (`art/tools/matting.py` through `art/approved/cut_assets.py`'s `cut_sheet`); the blurred occluders and the soft sand ends keep their fades (`solid_core`), the far layer is copied whole.
- Imports: lossless with mipmaps; the far layer VRAM-compressed (DECISION-LOG 2026-12-04). A render not in `art/approved/` yet is skipped.
- The mid strip keeps its full width; the game repeats it with a mirrored copy, so the join always matches.
