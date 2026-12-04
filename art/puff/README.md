# Puff: vector rig parts

Clean vector parts for Puff's layered cut-out rig (`docs/research/character-animation.md`), redrawn from the locked concept `docs/art/references/puff-base.jpg`. Not signed off yet.

- `parts/*.svg`: 72 parts, one per file. **Built by `make_parts.py`; edit the script and re-run it** (`python art/puff/make_parts.py`), never the SVGs by hand. It also writes `layout.json`, `palette.json` and `preview.html` (from `preview.template.html`).
- `preview.html`: the rig assembled live (stages, expressions, a size slider). `preview.png` is a 3x screenshot; `preview-crop.png` shows three sizes at exactly the in-game 3x density.

## Conventions
- **Units:** 1 SVG unit = 1 logic px of the 960x540 grid. Puff faces right.
- **Pivot:** every part's (0,0) is its pivot; `layout.json` → `parts.<name>.pivot_px` gives it in px from the file's top-left (at scale 1).
- **Outline:** one colour `#4A2412`, one weight **3.0 logic px** (9 px at 3x) on every part, drawn as a slightly breathing brush ribbon with tapered open ends. No part is ever shown below 0.75 or above 1.0 of its drawn size, so the shown weight stays 2.25 to 3.0 logic px at every size and in every state.
- **Size keys:** the body has 5 keys drawn at the top of their range (r 18, 25, 33, 44, 58); fins, tail and face parts have 3 (`lg` 1.0, `md` 0.75, `sm` 0.5625 of full size). Spikes, pupil, spots and blush have one: spikes only show when the attachment scale is above 0.75, and the other three have no outline, so they scale freely.
- **Fills:** flat, one soft shade per colour on the side away from a top-left light, a few faint brush dabs on the body. No gradients, filters, blur or embedded bitmaps.

## Parts
`<k>` = `lg | md | sm`. Driven by: `r` = radius 14 to 58 (from the model's size `a`), `f = 0.3 + 0.7 r/58` (face scale), `g = 0.5 + 0.5 r/58` (attachment scale). Z-order is back (1) to front (14).

| Part | Files | Pivot | Z | Driven by |
|---|---|---|---|---|
| Tail with curl | `tail_<k>` | root at the body | 1 | `g`; sway (phase-lagged) |
| Back fin (far pectoral) | `fin_back_<k>` | root | 2 | `g`; flutter rate from swim, puff, FLOW |
| Dorsal fin | `fin_dorsal_<k>` | root (bottom) | 3 | `g`; sinks into the body as the spikes rise |
| Spikes x11 | `spike_folded`, `spike_half`, `spike_erect` | base centre | 4 | `a`: shown from 0.45, erect at 0.7; spring lag; mirror x on the lower half |
| Body | `body_k1`..`body_k5` | body centre | 5 | `r`: key + scale r/R, 120 ms cross-fade, 3% hysteresis; breath on the Squash root |
| Spots x4 | `spot_a`, `spot_b` | centre | 6 | `r` (scale 0.35 + 0.65 r/58) |
| Blush (far, near) | `blush` | centre | 7, 11 | `f`; gulp, rage |
| Front fin (near pectoral) | `fin_front_<k>` | root | 8 | `g`; flutter |
| Eye white (far, near) | `eye_white_<k>` | eye centre | 9, 10 | `f` |
| Pupil | `pupil` | centre | 9, 10 | `f` x pupil size; look target (threats, finger) |
| Upper lid | `lid_25_<k>`, `lid_50_`, `lid_75_`, `lid_100_` | eye centre | 9, 10 | blink frames; drift (50), strain |
| Brow | `brow_arch_<k>`, `brow_determined_`, `brow_raised_` | brow centre (mirror x on the far eye) | 9, 10 | face channel |
| Cheek bulge | `cheek_bulge_<k>` | centre (mirror x for the far one) | 12 | determined face, half size |
| Mouth | `mouth_grin_<k>`, `_o_`, `_determined_`, `_gulp_` (stuffed cheeks), `_scream_`, `_tongue_` | top-lip centre | 13 | face channel; gulp, boost, faint |
| Buck tooth | `tooth_<k>` | top centre, placed at the mouth pivot | 14 | shown with grin, determined, scream |

Anchors (where each part sits on the body) are in `layout.json` as `[u, v]` per body key, scaled by that key's half-length `a` and half-height `b`, and lerped by `r` so nothing jumps at a key seam.

## Palette (`palette.json`, locked 2026-12-04)
ink `#4A2412` · body `#FCC220` / shade `#E9A11B` · belly `#FDDB7C` · spot `#E3911A` · fin `#F98A14` / shade `#DC690F` · spike `#FCE08E` / shade `#EFBC50` · eye `#FFF5DD` / shade `#EDDCB6` · mouth `#9A2E1A` · tongue `#EC6F5A` · tooth `#FFF8EA` · blush `#F2873A`. Sampled from the concept and rounded.

## Export for Godot
- Import each SVG at **scale 3** (or rasterize to PNG at 3x), so 1 logic px = 3 texture px. Checked: Godot 4.7.2's `Image.load_svg_from_string(svg, 3.0)` renders every part type (clip paths, ribbons, strokes) correctly.
- Pack Puff's parts into one atlas (about 1024x1024 at 3x is enough), 2 px padding, 1 px extrude.
- Texture filter **Linear with mipmaps**; compression **Lossless** for the character atlas.
- Sprites at scale **1/3**, `centered = false`, `offset = parts.<name>.offset` from `layout.json` (in logic px, times 3 at the texture's scale), so the node origin is the pivot.

## Building the rig in Godot (next step)
1. A `PuffRig` scene: a `Squash` root (code-only scale and rotation) and one `Sprite2D` per part in the z-order above, all from the one atlas and one material.
2. A script reads the smoothed model values each physics step, picks keys with hysteresis and places parts from `layout.json` exactly as `preview.html`'s `Rig.update` does (port that function; it is the reference).
3. Cross-fades: the upper of two keys fades over the lower one, which stays opaque, so the body never goes see-through. Face keys and expressions change only on a blink's closed frame (R9).
4. Springs for squash, spike lag and fin lean; phase accumulators for breath, flutter, tail and pupils (R3, R6); then the pop test (R14) on the Redmi.
