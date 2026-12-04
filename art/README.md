Art sources and the scripts that build game/assets. Every third-party asset is logged in CREDITS.md.

- `puff/`: Puff's vector rig parts (SVG sources built by `puff/make_parts.py`), locked palette and skins, rig layout, the rig reference (`rig.js`) and preview; see `puff/README.md`.
- `ui/`: the Painted Planks UI pieces (SVG sources built by `ui/make_ui.py`, rasterized into `game/assets/ui/`); see `ui/README.md`.
- `puff_raster/`: Puff's raster rig parts cut from the approved ChatGPT renders (`puff_raster/cut_parts.py` writes `game/assets/puff_raster/` and `parts.json`); see `puff_raster/README.md`.
- `cast_raster/`: every cast pose (Puff, Crab, Chef, Blitz) cut from the approved ChatGPT character sheets in `cast_raster/approved/` (`cast_raster/cut_poses.py` writes `game/assets/cast/` and `poses.json`); see `cast_raster/README.md`.
- `approved/`: the approved ChatGPT sheets; `approved/cut_assets.py` cuts hazards, pickups, effects and skins into `game/assets/` and `assets.json`; see `approved/README.md`.
- `tools/`: shared Python helpers for the cutting scripts (`tools/matting.py`).
