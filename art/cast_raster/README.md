# Cast poses (raster)

Every character pose cut straight out of the approved ChatGPT character sheets, so the cast in game is pixel-identical to what was approved: the painted, sketchy marker-and-brush look is kept as is. Never redraw, smooth, enhance or re-generate these; only re-cut. Built by `cut_poses.py`; edit the code and re-run, never the PNGs by hand.

## Sources (`approved/`)

Lossless PNG originals on a cream background (see `docs/art/CHARACTERS.md` for the poses):

- `puff-base.png` (1672 × 941): small, half, full.
- `puff-actions.png` (1672 × 941, 4 × 2): swim up, drift, gulp, boost, bonk, Mega, FEVER, faint.
- `puff-story.png` (1774 × 887, 4 × 2): tank bonk, star eyes, cape dream, scream, crack puff, flight, splash, rage.
- `crab.png`, `chef.png`, `blitz.png` (1536 × 1024, 3 × 2 each).
- `puff-base-v1.png` is the rejected first try and is not cut.

`crab/source/` holds the Crab production sources (separate work).

## Re-run

```
python art/cast_raster/cut_poses.py
```

Needs Pillow, numpy and scipy (about 30 s). It stages `poses/<char>/<pose>.png` and `poses_contact.png` in `build/art/cast_raster/` (not in git) and writes `poses.json`, then copies the PNGs and `poses.json` into `game/assets/cast/` and sets each texture's import to lossless with mipmaps (`art/tools/godot_import.py`; the project's default filter is Linear Mipmap). It only replaces the folders of the characters it cuts (`puff`, `crab`, `chef`, `blitz`), so other tools' folders in `game/assets/cast/` (`puff_anim`, `bend`) are left alone.

How a pose is cut:

1. **Paper.** The sheet's cream is estimated at every pixel from the bare paper (the sheets are a little uneven, blue channel 219–237).
2. **Poses.** Strong paint is labelled; per grid cell the largest piece is that pose's seed. Every other painted piece (stars, sweat, "!" marks, sparkles, motion lines, flames, splashes, confetti) goes to the pose it touches through paint, else the nearest pose. Exceptions are listed per sheet in `SHEETS`: `assign` (a prop drawn apart from its pose, the sushi conveyor) and `marks` (a mark nearer a neighbour: the splash drops under the cape, a crack spark, the chef's net swoosh).
   Puff's sheets are `main_only`: a Puff pose without a prop keeps only the piece of paint that holds his ball, so detached marks (shock dashes over his head, speed lines, sparkles, stars, sweat) are dropped and the game draws its own effects; the dropped marks are logged. Poses with a prop keep everything.
3. **Alpha.** Everything enclosed by the ink outlines is opaque and keeps its exact source pixels, except gaps of plain paper ringed by ink (the tail curl, between legs). Outside it, alpha is unmixed from the local cream: edge pixels next to paint take that paint's colour (no cream halo), soft glows (Mega, Crab's "oh no") stay translucent in their own colour. Only paint darker than the paper counts, so the light ring the renders' sharpening left around the ink is dropped (it showed as a white fringe on dark). On the cream the cut reproduces the sheet within a few levels except that ring.
4. Full source resolution, trimmed with 3 px of clear border.

## Manifest (`poses.json`)

`{ "<char>": { "<pose>": {...} } }` for `puff`, `crab`, `chef`, `blitz`. Pixel positions are in the pose texture (origin top-left, y down).

- `texture`: `res://assets/cast/<char>/<pose>.png`; `size`: its pixel size.
- `pivot`: the body centre. For Puff the centre of his ball (the largest circle inside his body with its outline, measured); for others the centre of the opaque silhouette, or for a pose with a prop a hand-placed point on the character.
- `radius`: for Puff the ball radius in texture px (measured; the squashed bonk has no round ball, so its radius is the circle of its body's area times the half pose's ball-to-area ratio); for others half the opaque height, or for a prop pose a hand estimate of the character's half-height.
- `facing`: `right` or `left` (front views are marked by their lean or gaze).
- `angle` (Puff): the body's heading in the drawing, degrees clockwise (nose down) from level, measured by eye; the rig turns each pose back by it so a swap keeps the heading. Faint is belly up with the face on the right, so it is marked a left-facing body at 180.
- `with_prop`: `null`, or the prop cut with the pose (`tank`, `counter`, `chalkboard`, `tv`, `cracked glass`, `sushi conveyor`, `ocean`).
- `source`, `source_rect`: the sheet and the cut's box in it.
- Puff only: `stage` (`small`, `half`, `full`, which body the pose stands for), `model_radius` (17, 33, 58 logic px) and `scale` = `model_radius / radius`, so his ball matches the model whatever the pose.

## Contact sheet (`build/art/cast_raster/poses_contact.png`)

Every pose on mid-blue with its name, pivot and radius circle, then 100% crops of edges on dark, mid-blue and white.
