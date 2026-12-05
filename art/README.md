Art sources and the scripts that build game/assets. Every third-party asset is logged in CREDITS.md.

- `ui_kit/`: the UI pieces cut from the approved ChatGPT UI kit and HUD sheets (`ui_kit/cut_ui.py` writes `game/assets/ui_kit/` and its manifest `ui_kit.json`).
- `cast_raster/`: every cast pose (Puff, Crab, Chef, Blitz) cut from the approved ChatGPT character sheets in `cast_raster/approved/` (`cast_raster/cut_poses.py` writes `game/assets/cast/` and `poses.json`); see `cast_raster/README.md`.
- `sprites/`: Puff's frame animations (puff-up, swim loop) cut and aligned from the approved sprite sheets in `approved/sprites/` (`sprites/cut_sprites.py` writes `game/assets/cast/puff_anim/` and `anims.json`, the consistency report and preview GIFs go to `build/art/`); see `sprites/README.md`.
- `hazard_anims/`: the hazards' frame animations and pieces (jellyfish swim, the Chef's trap and its cage, the net pieces, the clam chomp) cut from `approved/sprites/` (`hazard_anims/cut_hazard_anims.py` writes `game/assets/hazards/anim/` and `anims.json`); see `hazard_anims/README.md`.
- `approved/`: the approved ChatGPT sheets; `approved/cut_assets.py` cuts hazards, pickups, effects and skins into `game/assets/` and `assets.json`; see `approved/README.md`.
- `world/`: the world layers (far, mid strip, near props, sand band, occluders, pearl mounds) cut from the approved background renders (`world/cut_world.py` writes `game/assets/world/<biome>/` and `world.json`); see `world/README.md`.
- `tools/`: shared Python helpers for the cutting scripts (`tools/matting.py`, `tools/godot_import.py`, `tools/paths.py`).

Every cutter's staging copies, contact sheets and preview GIFs are written to `build/art/<tool>/` (gitignored), never beside the sources.
