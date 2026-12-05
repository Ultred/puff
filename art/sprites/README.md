# Puff's animation frames

Puff's frame animations cut straight out of the approved ChatGPT sprite sheets in `art/approved/sprites/` (white background, one row each). Never redraw, smooth or regenerate a frame here; only re-cut. Built by `cut_sprites.py`; edit the code and re-run, never the PNGs by hand.

```
python art/sprites/cut_sprites.py
```

Needs Pillow, numpy, scipy and scikit-image (about 15 s). It writes:

- `build/art/sprites/frames/<anim>/<n>.png` (not in git): the kept frames, numbered from 0 in play order, full source resolution, 3 px of clear border.
- `game/assets/cast/puff_anim/<anim>/<n>.png`, imported lossless with mipmaps (`art/tools/godot_import.py`), and the manifest `game/assets/cast/puff_anim/anims.json`.
- `build/art/sprites/consistency.txt`: per frame size, body colour, line weight and drift, and how much each frame differs from the next.
- `build/art/sprites/preview_puffup.gif` (ping-pong, slow), `preview_swim.gif` (12 fps loop), each at 1x (the 960 x 540 logic grid) and 2x on the game's water.
- `build/art/sprites/contact.png`: every source frame (dropped ones marked x) with its pivot and ball circle, and an onion skin of the kept frames on their pivot.

## Animations

- `puffup` (`puff_puffup_smooth.png`, one painting, 10 drawings in two rows of 5, small torpedo to full spiky ball with the face changing step by step: grin, smile, lips pressed, small "o", big "o"). All 10 are kept, spaced evenly over the size ("even"); the game cross-fades neighbours by the model's size (`PuffBody`, `StageBlend`). Only drawings from this one painting are used, so the face never jumps. The size drives the frame (no fps).
- `boost` (`puff_boost_smooth.png`, the same painting as the puff-up the other way: 10 drawings in two rows of 5, big spiky "o" to small grinning Puff, face going big "o", pursed kiss, small "o", grin). The render's faint glow haze is dropped (alpha under "alpha_floor") before the cut. Spaced evenly over the size and played as a flipbook following the shrinking size the moment a big puff is let go.
- `swim` (`puff_swim.png`, 8 drawings of small Puff), a 12 fps loop cut and kept as a spare (the game doesn't play it yet). All 8 are kept: no two neighbours are near copies (see `consistency.txt`).
- `fierce` (`puff_full_fierce.png`) and `charge` (`puff_full_charge.png`): one whole drawing each, swapped in for the whole body while Mega is held (fierce) or Puff blasts (charge), by `data/puff_rig.json` "poses.swaps". Each is drawn at the model radius by its own ball, so it lands registered on the full puff-up drawing.
- `fever` (`puff_fever.png` and `puff_fever_inbetweens*.png`, 16 drawings in the order listed in `cut_sprites.py`): small Puff's FEVER wiggle with star eyes, a 15 fps loop swapped in while FEVER is on and Puff is small or half ("poses.swaps", with a "glide" of tilt, bob and squash on top so it moves smoothly). A loop's frames are drawn at one size: the loop's median ball radius scaled by each frame's body area against the median, so the drawings don't pulse.
- `fever_big` (`puff_full_fever.png`, 4 drawings): big spiky Puff's bouncy FEVER loop at 12 fps, swapped in while FEVER is on and Puff is big (size 0.6 and up); the small and big FEVER loops hand over through the swaps with the glide picked up at the same point.
- `charge_fierce` (`puff_charge_to_fierce.png`, 5 drawings): the hand-over between the charging and the fierce Puff, played once at 15 fps forward on charge to fierce and backwards on the way back (`data/puff_rig.json` "poses.bridges"), its stretch easing from the charge's to the fierce's.
- Renders that arrive on a transparent background (real alpha) are cut with their own alpha: only trimmed, the near-opaque body made solid, and the edge colour cleaned (`matting.decontaminate`). White-background sheets are matted as below.

`bend_rigs.py` then measures each frame's bend rig (tail, fins, cheek, and the face circles kept rigid so no bend moves eyes, brows or mouth) into `game/data/bend.json` "poses" (`puff/<anim>_<n>`); bake the weight maps after it with `godot --headless --path game -s res://tools/bend_weights.gd`.

`shield_fit.py` measures what the Bubble Shield is sized by into `game/assets/cast/shield_fit.json`: how far every Puff drawing's paint reaches from its pivot in each direction (spikes, fins and tail included), and the shield drawings' rim outer edge per direction (a spike may sit in the tube, never past its outline). Re-run it after any cut of Puff or of the shield art (about 3 s); `tests/scenes/test_shield_fit.gd` fails on a shown drawing it never measured.

## How a frame is cut

1. **Frames.** The sheet's white is estimated at every pixel (`art/tools/matting.py`). The `count` largest pieces of strong paint, left to right, are the frames. Each keeps only its body's connected paint, so detached marks (dashes, specks) are dropped, and only the solid paint and ink with everything inside it, plus a 2 px soft rim. Without that, pale specks the render's sharpening left near the outline would be filled in as opaque white.
2. **Alpha.** `matting.matte`: everything inside the outlines is opaque and keeps its exact source pixels (eye whites and teeth are paper white); the edge is unmixed from the white.
3. **Ball.** The largest circle inside the body (`ball` from `art/cast_raster/cut_poses.py`, as for the cast poses).
4. **Alignment.** `puffup`: the pivot is the ball centre. `swim`: every frame is registered to frame 1 by phase correlation on the face (eyes, brow, mouth, with the tail and back fin left out), so the face holds still while the fins, tail and body move under it. The eye whites' centre is then measured on its own as a check, and its leftover offset against frame 1 is the frame's `offset`.

## Manifest (`anims.json`)

`{ "<anim>": { "frames": [ ... ], "fps", "loop", ... } }`. Pixel positions are in the frame's texture (origin top-left, y down).

- Per frame: `texture`, `size`, `pivot` (draw the frame with this point on Puff's position), `radius` (the ball's, texture px), `offset` (the eye check's leftover misalignment against frame 1, px; 0 for `puffup`), `source_frame` (1-based in the sheet), `source_rect`.
- `puffup` frames also have `size_range` (the model size a, 0..1, the frame is shown for) and `model_radius` (the radius it stands for). Each frame stands for the a its ball radius draws (first frame a = 0, last a = 1, linear in radius between), or with "even" an equal share each, and covers a halfway to each neighbour. Scale a frame by the model's radius over its `radius`, so the ball matches the model whatever frame shows.
- `swim` has `fps` 12, `loop` true and `radius`, the loop's median ball radius: scale every frame by the model radius over this one number, not per frame, or the drawings' own small size changes boil.
- `dropped_frames`: source frames left out and why.
