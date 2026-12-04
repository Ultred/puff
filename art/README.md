Art sources and the scripts that build game/assets. Every third-party asset is logged in CREDITS.md.

- `puff/`: Puff's vector rig parts (SVG sources built by `puff/make_parts.py`), locked palette and skins, rig layout, the rig reference (`rig.js`) and preview; see `puff/README.md`.
- `ui_kit/`: the UI pieces cut from the approved ChatGPT UI kit and HUD sheets (`ui_kit/cut_ui.py` writes `cut/`, `game/assets/ui_kit/` and its manifest `ui_kit.json`; `contact.png` shows every cut on dark, blue and white).
- `puff_raster/`: Puff's raster rig parts cut from the approved ChatGPT renders (`puff_raster/cut_parts.py` writes `game/assets/puff_raster/` and `parts.json`); see `puff_raster/README.md`.
- `cast_raster/`: every cast pose (Puff, Crab, Chef, Blitz) cut from the approved ChatGPT character sheets in `cast_raster/approved/` (`cast_raster/cut_poses.py` writes `game/assets/cast/` and `poses.json`); see `cast_raster/README.md`.
- `sprites/`: Puff's frame animations (puff-up, swim loop) cut and aligned from the approved sprite sheets in `approved/sprites/` (`sprites/cut_sprites.py` writes `game/assets/cast/puff_anim/` and `anims.json`, the consistency report and preview GIFs); see `sprites/README.md`.
- `hazard_anims/`: the hazards' frame animations and pieces (jellyfish swim, the Chef's trap and its cage, the net pieces, the clam chomp) cut from `approved/sprites/` (`hazard_anims/cut_hazard_anims.py` writes `game/assets/hazards/anim/` and `anims.json`); see `hazard_anims/README.md`.
- `faces/`: Puff's expressions as eyes and mouth overlays cut from the approved faces and fitted onto each body, plus an underpaint, the blink and idle mouths (`faces/make_faces.py` writes `game/assets/cast/puff_faces/` and `faces.json`); see `faces/README.md`.
- `approved/`: the approved ChatGPT sheets; `approved/cut_assets.py` cuts hazards, pickups, effects and skins into `game/assets/` and `assets.json`; see `approved/README.md`.
- `world/`: the world layers (far, mid strip, near props, sand band, occluders, pearl mounds) cut from the approved background renders (`world/cut_world.py` writes `game/assets/world/<biome>/` and `world.json`); see `world/README.md`.
- `tools/`: shared Python helpers for the cutting scripts (`tools/matting.py`, `tools/godot_import.py`).
