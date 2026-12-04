# UI art: Painted Planks

Vector sources for the UI pieces in `docs/art/DIRECTION.md` (direction A). **Built by `make_ui.py`; edit the script and re-run it, never the SVGs by hand.** Colours come from `game/data/theme.json` (the one source), shapes from `brush.py`.

- `svg/*.svg`: one piece per file, 1 unit = 1 logic px of the 960x540 grid. Planks (`plank_wood`, `plank_light`, `plank_red`, `plank_rope`) and bars are 9-slices whose margins are `theme.json` → `art.nine`; grain, chips and nails sit inside the margin bands so stretching keeps them clean.
- Pieces: four planks, `life_ring`, `float` (+ `icon_pause`), `nail` and `rope_v` (a vertical rope tile) for hanging tags, `bar_track` / `bar_water` / `bar_warn` / `tick` (O2), `bar_track_thin` / `bar_gold` + `icon_star` (Mega), `pip_off` / `pip_on` / `pip_fever` (FLOW), `pearl` (white sticker border), `ring_warn` (low O2 round Puff).

## Build
```
python art/ui/make_ui.py
godot --headless --path game -s res://tools/raster_ui.gd
godot --headless --path game --import
```
The second step rasterizes every SVG at `art.scale` (3x) into `game/assets/ui/*.png` and sets each import to lossless with mipmaps. In the game, `UiArt` (`game/ui/theme/ui_art.gd`) loads them as textures sized in logic px, so they draw at 1/3 and stay sharp on 1440p phones.

Check the look with `godot --path game res://ui/components/gallery.tscn` and `res://ui/hud/hud_preview.tscn` (add `-- --shot=../build/ui/<name>.png` to save a screenshot, `--low` on the HUD preview for the low-O2 state).
