# Puff: vector rig parts

Clean vector parts for Puff's layered cut-out rig (`docs/research/character-animation.md`), redrawn from the locked concepts `docs/art/references/puff-base.jpg` and `puff-actions.jpg`. v2; not signed off yet.

- `parts/*.svg`: 87 parts, one per file. **Built by `make_parts.py`; edit the code and re-run** (`python art/puff/make_parts.py`), never the SVGs by hand. The code: `ink.py` (palette, skins, brush primitives), `shapes.py` (body, fins, tail, spikes, marks), `face.py` (eyes, lids, special eyes, brows, mouths, tooth), `rig.js` (the rig as the preview runs it: the reference for Godot's Puff rig).
- The build also writes `layout.json`, `palette.json` and `preview.html` (from `preview.template.html` with `rig.js` and every part inlined, so it is one local file).
- `python art/puff/make_parts.py --skin mega` (or `rage`) writes a recoloured copy to `parts-<skin>/` for a skin atlas.
- `preview.png` is a 3x screenshot of the preview, `preview-crop.png` shows three sizes at exactly the in-game 3x density, and `compare.png` puts v1 above v2 at that density.

## Conventions
- **Units:** 1 SVG unit = 1 logic px of the 960x540 grid. Puff faces right.
- **Pivot:** every part's (0,0) is its pivot; `layout.json` → `parts.<name>.pivot_px` gives it in px from the file's top-left at scale 1.
- **Outline (locked):** one colour `#4A2412`, one weight **3.0 logic px** (9 px at 3x) on every part, drawn as a slightly breathing brush ribbon with tapered open ends. No part is shown below 0.75 or above 1.0 of its drawn size, so the shown weight stays 2.25 to 3.0 logic px at every size and in every state.
- **Size keys:** the body has 9 keys a small step apart (r 18, 21, 25, 29, 33, 38, 44, 51, 58), so neighbours barely differ and the 120 ms cross-fade never shows a second outline. Fins, tail and face parts have 3 (`lg` 1.0, `md` 0.75, `sm` 0.5625 of full size). Spikes only show when the attachment scale is above 0.75, so they have one size; pupil, spots and blush have no outline and scale freely.
- **Paint (no blur, all vector):** a flat base; two cel tones on the side away from a top-left light (`body_shade`, then a thin `body_deep` band); hand-placed brush-dab shapes along the shadow edge; a soft rim light in two opacity steps on the lit edge; a couple of light dabs. Fins, tail and spikes get one cel tone and a rim.
- **Half-stage cheeks** are in the body outline: keys 3 to 8 swell at the far cheek (most at r 33), and keys 4 to 6 draw the near cheek's crease left of the mouth.

## Parts
`<k>` = `lg | md | sm`. Driven by: `r` = radius 14 to 58 (from the model's size `a`), `f = 0.25 + 0.75 r/58` (face scale), `g = 0.5 + 0.5 r/58` (attachment scale). Z-order is back (1) to front (13).

| Part | Files | Pivot | Z | Driven by |
|---|---|---|---|---|
| Tail (the outline itself curls) | `tail_<k>` | root at the body | 1 | `g`; sway, phase-lagged |
| Back fin (far pectoral) | `fin_back_<k>` | root | 2 | `g`; flutter rate from swim, puff, FLOW |
| Dorsal fin | `fin_dorsal_<k>` | root | 3 | `g`; sinks into the body as the spikes rise |
| Spikes x15 | `spike_folded`, `spike_half`, `spike_erect_a/b/c` (three lengths, tips swept back) | base centre | 4 | `a`: shown from 0.45, erect at 0.7; spring lag; mirror x on the lower half; angles and variants in `layout.json` → `spikes.ring` |
| Body | `body_k1`..`body_k9` | body centre | 5 | `r`: key + scale r/R; 120 ms cross-fade (the upper key fades over the lower, which stays opaque); 3% hysteresis |
| Spots x4 | `spot_a`, `spot_b` | centre | 6 | `r` (scale 0.35 + 0.65 r/58) |
| Blush (far, near) | `blush` | centre | 7, 11 | `f`; gulp, rage |
| Front fin (near pectoral) | `fin_front_<k>` | root | 8 | `g`; flutter |
| Eye white (far, near) | `eye_white_<k>` (taller oval) | eye centre | 9, 10 | `f` |
| Pupil | `pupil` | centre | 9, 10 | `f` x pupil size; look target |
| Special eyes | `eye_star_<k>`, `eye_spiral_<k>`, `eye_x_<k>`, `eye_flame_<k>` | eye centre | 9, 10 | replace the pupil: star (story beat 2), spiral (bonk; spin it), X (faint), flame (FEVER) |
| Upper lid | `lid_25_<k>`, `lid_50_`, `lid_75_`, `lid_100_` | eye centre | 9, 10 | blink frames; drift (50) |
| Brow | `brow_arch_<k>`, `brow_determined_`, `brow_raised_` | brow centre (mirror x on the far eye, inset 3 px toward the face) | 9, 10 | face channel |
| Mouth | `mouth_grin_<k>`, `_o_`, `_determined_`, `_gulp_` (stuffed cheeks), `_scream_`, `_tongue_` | top-lip centre | 12 | face channel; gulp, boost, faint |
| Buck tooth | `tooth_<k>` | top centre, at the mouth pivot | 13 | shown with grin, determined, scream |

Anchors (where each part sits) are per body key in `layout.json` → `body_keys[i].anchors` as `[u, v]`, scaled by that key's half-length `a` and half-height `b`, and lerped by `r` so nothing jumps at a seam.

## Palette (`palette.json`, locked 2026-12-04)
ink `#4A2412` · body `#FCC220` / shade `#EBA41D` / deep `#D4861A` / rim `#FFE9A6` · belly `#FDDB7C` · spot `#E3911A` · fin `#F98A14` / shade `#DC690F` · spike `#FCE08E` / shade `#EFBC50` · eye `#FFF5DD` / shade `#EDDCB6` · mouth `#9A2E1A` · tongue `#EC6F5A` · tooth `#FFF8EA` · blush `#F2873A` · flame `#F2581E`.

**Skins** recolour only the body family; ink, eyes, mouth and tooth never change.
- **Mega gold:** body `#FFCF2E` / `#F0A815` / `#CF8410`, rim `#FFF6C9`, belly `#FFE99A`, fins `#F7B21E` / `#D58A12`, spikes `#FFF1B5` / `#F5C844`. The glow and god-rays are FX, not part of the skin.
- **Rage red:** body `#EE6A48` / `#D85238` / `#B63C2A`, rim `#FFB59C`, belly `#F6977A`, spots `#BF4128`, fins `#E1512E` / `#B73B22`, spikes `#F7B39A` / `#E08466`.

## Export for Godot
- Import each SVG at **scale 3** (or rasterize to PNG at 3x), so 1 logic px = 3 texture px. Checked: Godot 4.7.2's `Image.load_svg_from_string(svg, 3.0)` renders the body, curled tail, fins, curved spikes, lids and all four special eyes correctly.
- Pack Puff's parts into one atlas per skin (about 1024x1024 at 3x), 2 px padding, 1 px extrude.
- Texture filter **Linear with mipmaps**; compression **Lossless** for the character atlases.
- Sprites at scale **1/3**, `centered = false`, `offset = parts.<name>.offset` x 3 (texture px), so the node origin is the pivot.

## Building the rig in Godot
1. A Puff rig scene: a `Squash` root (code-only scale and rotation) and one `Sprite2D` per part in the z-order above, all from one atlas and one material; a skin swaps the atlas.
2. Port `rig.js`'s `Rig.update`: it reads the smoothed model values, picks keys with hysteresis and places every part from `layout.json`.
3. Cross-fade as `rig.js`'s `Fader` does: the upper key fades over the lower, which stays opaque. Face keys and expressions change only on a blink's closed frame (R9).
4. Springs for squash, spike lag and fin lean; phase accumulators for breath, flutter, tail and pupils (R3, R6); then the pop test (R14) on the Redmi.
