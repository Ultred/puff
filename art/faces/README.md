# Puff's faces (overlays on a fixed body)

Puff's body never swaps for a mood: each size drawing (small, half, full, and the six puff-up frames `puffup_0..5` from `art/approved/sprites/puff_puffup.png`, which the game blends by size) keeps its one approved body, and only the face changes. The deflate flipbook (`boost`) has no overlays: its own drawn faces show for its half second. Every face is cut from the approved sheets in `../cast_raster/approved/` (through the cut poses in `game/assets/cast/puff/`), split into an **eyes** layer (eyes and brows) and a **mouth** layer, and fitted onto each body. Nothing is drawn or generated: soft masks, flip/scale/turn, a gentle per-channel gain on the feathered skin edge, and an underpaint copied from the same body's own skin.

## Re-run

```
python art/faces/make_faces.py
```

About a minute (Pillow, numpy, scipy). Re-run whenever `art/cast_raster/cut_poses.py` re-cuts Puff: the overlays sit on the body textures' own canvas, so a new trim moves them (`faces.json` keeps each body's `body_source_rect` to tell).

## Files

- `face_data.py`: where every face is in the sheets (eyeballs, brows, upper lip, mouth region), measured by eye in sheet px; what was skipped (`SKIPPED`) and what was rejected by eye (`REJECT`), with the reason; the blink and the idle mouths.
- `make_faces.py`: cuts, fits and writes the layers. `previews.py`: the previews.
- `out/<body>/`: every layer on the body's full canvas (`underpaint.png`, `eyes_<name>.png`, `mouth_<name>.png`) and `out/report.json` (scale, turn, gain per fit).
- `game/assets/cast/puff_faces/<body>/`: the same layers trimmed, lossless with mipmaps, and `faces.json`:
  `{body: {body, body_source_rect, pivot, default, underpaint, eyes: {name: {texture, offset, scale}}, mouth: {...}, blink: [open, half, closed], idle_mouths: {idle name: mouth}}}`. `offset` is the layer's top-left in the body texture's px; `scale` is 1 (draw it with the body's transform).
- `contact.png` (every body with every eyes and every mouth), `seam_crop.png` (100% crops, the plain body then a transplant), `preview.gif` (each body through every expression at game size and 2x, 80 ms face-only cross-fade), `blink_<body>.gif` (idle: blinks every 2–5 s, some doubles, ~150 ms, and a mouth change now and then).

## How it's drawn in game

Body, then the underpaint, then a mouth, then eyes. With the body's own face (eyes = mouth = `default`) nothing is drawn on top. Any other face draws all three, using the body's own `eyes_<default>` or `mouth_<default>` for the half that doesn't change. Keep the underpaint fully on while cross-fading between two faces; fading it too lets the drawn face ghost through.

## How a face is fitted

1. **Cut.** Inside a face's eye or mouth region, the drawn face is its ink plus everything the ink encloses (whites, lids, mouths, teeth), keeping only the pieces that reach the eyeballs, brows or mouth middle (so cheek lines and the body outline mostly stay behind); feathered about 7 px.
2. **Fit.** Both eyes move as one piece, eye-pair centre to eye-pair centre, sized to the body's eyeballs (×1.06 to cover them), turned by the difference in eye lines. The mouth goes upper lip to upper lip at the eyes' scale (so the face keeps its drawn proportions), clipped to the body. Off the body only the drawn eye shows, never a halo of the source's skin.
3. **Colour.** The patch's skin edge gets a per-channel gain toward the paint beneath, limited to 0.8–1.25 and faded out over the features.
4. **Underpaint.** The body's own face is covered with tiles of its own plain skin (picked to match the local shading, blended with soft windows), then a gentle gain so it follows the shading around it.
