# Depth and atmosphere: making the painted sea feel 3D

Researched 2026-12-04 for the background and prop renders, before they're ordered from ChatGPT. Fits `docs/art/STYLE.md` (far soft, near fully painted), `docs/art/DIRECTION.md`, `docs/research/animation-feel.md` and the art rules in `CLAUDE.md` (all art from ChatGPT, cut out, never redrawn; code only lays out, tints, animates and adds effects). Game facts used: 960 × 540 field, Puff fixed at x = 230, surface y = 58, floor y = 468, the world scrolls past (`docs/game/RULES.md`); GL Compatibility, 60 fps on the Redmi.

Confidence: **high** = official docs or two independent sources; **medium** = one good first-hand source; **low** = secondary, old or contested. Lines marked *(mine)* are my conclusions, not a source's. Every number marked *proposal* is to be measured on the Redmi.

## Recommendation (read this)

1. **Stay in 2D with `Parallax2D`, not a 3D scene with painted cards.** Puff's camera never moves vertically or zooms, so a perspective camera would buy little; Compatibility has a "low base cost, but high scaling cost", and 3D transparent cards sort per node and go wrong when they overlap. *(mine, from the findings below; medium)*
2. **Depth comes from five things, in this order of value:** (a) 6 layers at geometric scroll speeds, (b) one shared "water haze" shader that pushes each layer toward a depth colour (blue-green, warm reds gone first, lighter and flatter with distance), (c) rare dark, soft foreground occluders passing in front of Puff, (d) particles at three depths, (e) painted light (moving light shafts and a caustic pattern on the seabed, plus a soft contact shadow under Puff and hazards). Dynamic 2D lights with generated normal maps are **not** in v1.
3. **No screen-reading shaders** (each one costs a full-screen copy on the phone) and no `PointLight2D` in v1. Blur is either painted in by ChatGPT (far and foreground renders asked for soft) or done with a mipmap bias on the layer's own texture.
4. **Ask ChatGPT for separate renders, not finished scenes:** the layer list is next. Additive pieces (light shafts, caustics) must be painted **on black** and used with additive blending; they can't be cut out of white. That is an exception to the "flat white, then cut" pipeline and needs the developer's yes.

### The layer stack (back to front), with what to render

| # | Layer | Content | `scroll_scale.x` *(proposal)* | Haze *(proposal)* | ChatGPT render |
|---|---|---|---|---|---|
| 0 | Far water | Surface ripples, painted rays, hazy coral silhouettes | 0.10 | baked in | **Done:** `art/approved/bg-shallows-far.png` (soft, opaque, no cut) |
| 1 | Far-mid | Hazy reef masses, a little more shape than layer 0 | 0.25 | 50% | One wide soft render on white, cut; *optional, try without it first* |
| 2 | Mid | Rock and reef clumps, kelp groups, a sunken lantern or crate: 6–10 separate pieces per biome | 0.45 | 30% | A sheet of separate props on white, painted but less ink than the cast |
| 3 | Near-back | Big coral, rocks, kelp behind the play lane, fully painted | 0.70 | 10% | A sheet of separate props on white, full style |
| 4 | Seabed strip | Sand, pebbles, shells along the floor (y ≈ 468 down) | 1.00 | 0 | 3–4 chunks on white that overlap at their ends (no seamless tiling needed) |
| 5 | Play | Puff, hazards, pickups, contact shadows | 1.00 | 0 | Done (cast, hazards, pickups); one soft brushy **shadow smudge** to add |
| 6 | Foreground occluders | Dark, soft, out-of-focus coral, kelp and rock shapes at the bottom edge, rare | 1.5–1.8 | darkened, cooler | A sheet on white, **asked for soft/out of focus** like `frame-blitz-race.jpg`'s bottom corners |
| FX | Light shafts | 3–4 painted rays, swaying slowly | 0.2–0.3 | n/a | Painted **on black**, additive |
| FX | Caustics | A painted caustic net pattern, tileable or large | 1.0 | n/a | Painted **on black**, additive, scrolled twice |
| FX | Particles | Far motes, mid plankton/marine snow, near big bubbles | 0.25 / 0.7 / 1.3 | far fogged | Reuse `art/approved/cut/pickups/bubbles.png` and `cut/vfx/sparkles.png`; one plankton fleck sheet if they don't read |
| FX | Vignette | Soft darker corners, paper-edge feel | screen | n/a | One render, or a shader tint *(decide)* |

The same set repeats for the kelp forest, the wreck and the glow cave (`art/approved/environments.png`); build the shallows first. The speeds follow a pinhole camera: a layer twice as far scrolls half as fast, so the steps 0.10 → 0.25 → 0.45 → 0.70 → 1.0 → 1.6 are roughly even in depth *(mine)*.

## Findings

### 1. Parallax

| Claim | Conf. | Source | Quote |
|---|---|---|---|
| `Parallax2D` is the all-in-one replacement for `ParallaxBackground`/`ParallaxLayer`; the old nodes kept for now | high | [Godot, Parallax progress report, 2024-04-02](https://godotengine.org/article/parallax-progress-report/) | "a new node intended as an all-in-one replacement for `ParallaxBackground` and `ParallaxLayer`" |
| `scroll_scale` < 1 reads as far, > 1 as closer | high | [Godot docs, 2D Parallax (4.7)](https://docs.godotengine.org/en/stable/tutorials/2d/2d_parallax.html) | "scroll-speed multiplier, allowing layers to move at a different speed than the camera for each axis set" |
| Repeats need the texture's top-left at (0,0) and a texture as wide as or wider than the viewport; `repeat_times` covers zoom-out | high | same; and the progress report | "the top left of the textures used are at the `(0, 0)` crossing"; "When you zoom out and the repeat size becomes smaller than the screen, the effect is broken" |
| `ignore_camera_scroll` and `scroll_offset` let code drive a layer without a moving camera | high | [Godot class ref, Parallax2D](https://docs.godotengine.org/en/stable/classes/class_parallax2d.html) | "If `true`, Parallax2D's position is not affected by the position of the camera."; `scroll_offset`: "will not be overridden" |
| Mobile can't show textures over 4096 px a side | high | [Godot docs, Importing images](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html) | "mobile/web platforms (as these usually can't display textures larger than 4096×4096)" |
| Mipmaps blending a transparent edge with an opaque one make a ghost line on repeated textures | medium | [Godot forum, Oct 2024](https://forum.godotengine.org/t/top-edge-ghost-on-tiled-texture/85604) | "mipmaps blending the top edge, which was transparent, and the bottom edge which was not" |
| Closer planes: more saturation and contrast; farther: lighter, less saturated, hue toward the sky (water) colour | high | [Raymond Schlitter, Pixelblog 62, 2026](https://www.slynyrd.com/blog/2026/5/27/pixelblog-62-landscape-backgrounds) + NOAA below | "saturation reduces with each receding plane, while lightness increases when under the circumstances of daylight, and atmospheric haze" |
| Layer speeds step up from the farthest; loop wide images at the seams *(background, 2019)* | medium | [Pixelblog 23, 2019-11-12](https://www.slynyrd.com/blog/2019/11/12/pixelblog-23-parallax-scrolling) | "each layer that gets closer to the viewer scrolls at the next faster perfect rate" |
| Hollow Knight and Silksong put 2D sprites at depths in a 3D scene; the camera's perspective makes the parallax | medium | [80.lv, 2025-09-09](https://80.lv/articles/hollow-knight-silksong-s-game-world-isn-t-actually-2d) (sammwy via UnityExplorer); [Unity, Made with: Hollow Knight](https://unity.com/madewith/hollow-knight) | "built levels with 2D assets layered in a 3D environment" |
| Foreground over a character: most players prefer the object fading; silhouettes are cheapest but less intuitive | medium | [AUTOMATON, 2026-11-16](https://automaton-media.com/en/news/do-you-make-the-tree-fade-or-show-the-characters-silhouette-game-developers-discuss-best-way-to-depict-foreground-objects/) (read through its wp-json) | the 3D artist "often end[s] up settling for 'Fade' or 'Dither'" |

**For Puff *(mine)*:**
- Drive every layer from the model's distance, not a camera: `ignore_camera_scroll = true`, `scroll_offset.x = -distance × scroll_scale` each frame. It keeps the scene a reader of the pure core and needs no Camera2D.
- **Don't tile ChatGPT renders.** Mid, near and foreground layers are scattered separate props placed by a seeded layout (with `repeat_size` 0), so there are no seams and no visible repeat. Only layer 0 repeats: put a mirrored copy next to it, or overlap two copies and fade the join in a shader (an effect, not a redraw). Split any render wider than 4096 px into pieces.
- **Foreground occluders** sit only in the bottom ~60 px (and briefly), one every 2–3 screens, and fade to about 40% while their box overlaps Puff or a hazard's warning (the AUTOMATON consensus is "fade"). Keep them out of the HUD strip.
- **Vertical parallax without moving the play field:** the camera is fixed, so shift only the background layers by a fraction of Puff's height offset (e.g. layer 0 by 2%, layer 2 by 5%, layer 3 by 8%, foreground by −12% of `(puff_y − 263)`). It gives the "camera follows him" feel with no change to hit boxes. Proposal, tune by feel.

### 2. Atmospheric perspective under water

| Claim | Conf. | Source | Quote |
|---|---|---|---|
| Water filters red first; blue then green go deepest | high | [NOAA Ocean Explorer, red colour](https://oceanexplorer.noaa.gov/facts/red-color.html); [NOAA, animal colour](https://oceanexplorer.noaa.gov/facts/animal-color.html) | "Red light is quickly filtered from water as depth increases"; "Blue light penetrates best, green light is second, yellow light is third, followed by orange light and red light." |
| Haze that hides the distance is a main atmosphere tool (Dredge) | medium | [Unity, Crafting DREDGE (Black Salt Games)](https://unity.com/resources/crafting-dredge-cozy-atmospheric-horror), date not shown | "A lot of the effects and visuals that were put into the game were to obscure vision and create atmosphere." |
| Inside controls detail by distance from the camera *(background, 2016)* | medium | [Playdead, The Lighting of INSIDE](https://blog.playdead.com/articles/the_lighting_of_inside/lighting_of_inside.html) | "modeling (and gameplay) detail had to be controlled very precisely depending on distance from the camera" |
| Compatibility has no depth-of-field blur | high | [Godot docs, Renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) | "Depth of field blur ❌ Not supported" |
| A screen-reading shader in 2D costs a full-screen copy; blur can come from mipmaps via `textureLod` | high | [Godot docs, Screen-reading shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html) | "Godot does a full-screen copy to a back-buffer"; blur by increasing "the third parameter of `textureLod`" |

**For Puff *(mine)*:** one `canvas_item` shader on every background piece: mix the painted colour toward a **vertical haze gradient** (lighter turquoise near the surface, deeper blue-green near the floor), pull saturation down and lift value, both by a per-layer `haze` amount (table above). Reds go first: lower the red channel a little more than the others in far layers. The cast, hazards and pickups get no haze (STYLE: what you play with stays fully painted). The same shader retints a biome (kelp greener, glow cave dark violet) without new art. Blur for a near foreground piece: sample `TEXTURE` with a mip bias of 1–2 in its own shader (one texture read, no screen copy); far layers are already painted soft, as `bg-shallows-far.png` shows. Pre-blurring art in an editor breaks STYLE rule 4 ("never smooth"), so the blur is either painted or a runtime effect.

### 3. Light and volume

| Claim | Conf. | Source | Quote |
|---|---|---|---|
| 2D normal maps can be generated, and lights look weaker until `Height` is raised; bigger lights cost more | high | [Godot docs, 2D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html) | "Larger lights have a higher performance cost as they affect more pixels on screen"; additive Sprite2D is a faster alternative |
| About 15–16 lights can touch one canvas item; the cap is fixed for mobile shader speed | medium | [godot-proposals #9336](https://github.com/godotengine/godot-proposals/discussions/9336) (Calinou, maintainer) | "This is done to ensure the shader can run as fast as possible (since it targets mobile devices)" |
| Quick generated normals on 2D art look poor; good ones were hand-painted, 3 man-months *(background, 2018)* | medium | [Game Developer, The Siege and the Sandfox, 2018-01-16](https://gamedeveloper.com/art/adding-depth-to-2d-with-hand-drawn-normal-maps-in-i-the-siege-and-the-sandfox-i-) | "Quickly made normals on 2D art, especially pixel art, generally look poor." |
| Hollow Knight lit with soft transparent shapes, not 3D lights | medium | [Unity, Made with: Hollow Knight](https://unity.com/madewith/hollow-knight) | "Rather than using complex 3D lighting systems, they handled lighting with soft transparent shapes." |
| Inside's light is hand-placed layers: bounce, rim, AO, cookies, shadow decals *(background, 2016)* | medium | [Playdead, The Lighting of INSIDE](https://blog.playdead.com/articles/the_lighting_of_inside/lighting_of_inside.html) | cookies "added some texture to our very simple scenes" |
| SpriteIlluminator 3 generates normal maps with an AI model and supports Godot; $49.99 | medium | [CodeAndWeb, SpriteIlluminator](https://www.codeandweb.com/spriteilluminator) | "Generate uses an AI model that recognizes what your sprite shows ... and gives each part the volume it would have in 3D." |
| Laigter: free GPL source, binaries $4.99+ on itch; normal, specular, parallax and AO maps | medium | [Laigter on itch.io](https://azagaya.itch.io/laigter) | "Specially designed for Sprites in 2D games." |
| A free CC0 god-ray shader exists (noise, no textures), made for Godot 3; the Godot 4 port reads the screen texture *(2021)* | medium | [godotshaders.com, God rays (pend00)](https://godotshaders.com/shader/god-rays/) | page notes the 4.x change to a `SCREEN_TEXTURE` uniform |

**For Puff *(mine)*:**
- **No normal-mapped lighting in v1.** The ChatGPT art already has its light painted in (DIRECTION: "painted shading from one light"); a moving dynamic light over baked shading fights it, and generated normals are the risky kind. If wanted later: one A/B on a single rock with SpriteIlluminator's generator and a weak `DirectionalLight2D`, judged at 100% on the Redmi against the anchor.
- **Light shafts:** painted rays (on black) drawn with additive blend, swaying ±3° and breathing in alpha over 6–10 s. Not the screen-reading god-ray port.
- **Caustics:** a painted caustic pattern (on black), drawn twice at different scales and speeds, added onto the seabed strip and the lower half of near props. On Puff and hazards: the same texture sampled in world space inside their shader, masked by the sprite's alpha, at low strength, brighter near the surface (y close to 58) and fading by the floor. One extra texture read per sprite.
- **Rim light:** none needed by code; the cast's renders carry it. A faint additive top-edge glow on Puff only during Mega/FEVER at most.
- **Contact shadow:** a soft painted smudge on the seabed under Puff and under hazards near the floor, its scale and alpha falling with the height above y = 468 (full at the floor, gone 150 px up). Cheapest volume cue there is. The seagull already has a cut shadow (`art/approved/cut/hazards/seagull_shadow.png`).
- **Vignette:** subtle, corners only, never darkening the HUD strip.

### 4. Motion and camera

| Claim | Conf. | Source | Quote |
|---|---|---|---|
| Zoom and forward focus are standard side-scroller camera tools; lerp smoothing is standard; visual-vestibular conflict causes discomfort in 2D too *(background, 2015)* | medium | [Itay Keren, Scroll Back, Game Developer](https://www.gamedeveloper.com/design/scroll-back-the-theory-and-practice-of-cameras-in-side-scrollers) | "conflicting sensory signals (Visual vs. Vestibular) may lead to discomfort and nausea, and though it's worse in 3D (especially VR), it is still very much in effect in 2D games" |
| Use `GPUParticles2D` unless there's a reason; `CPUParticles2D` may do better on low-end or GPU-bound devices | high | [Godot docs, 2D particle systems](https://docs.godotengine.org/en/stable/tutorials/2d/particle_systems_2d.html) | "CPUParticles2D may perform better on low-end systems or in GPU-bottlenecked situations" |

**For Puff *(mine)*:** the play field must not zoom or tilt (warnings, hit boxes and the HUD are laid out on the fixed 960 × 540). So "speed" is sold on the background only: scale layers 0–3 up by 1–3% around Puff's point as speed rises and boost kicks, foreground occluders and near bubbles move faster, and particles stretch along x. No camera tilt or bob on the play field (Keren's comfort warning); a 1–2 px background bob at most. **Things entering from depth:** the seabird shadow grows from 0.7 to 1.0 scale and sharpens over its 0.8 s warning; Blitz can appear first on layer 2 (small, hazed, at mid speed), then swell and lose the haze over ~0.6 s as he joins the play layer. Both are presentation only; the model's timings don't change. **Particles at three depths:** far motes inside layer 1's `Parallax2D` (tiny, slow, hazed), mid plankton in layer 3's, near bubbles in front at 1.3 (large, mip-blurred, few). Counts as proposals: ~30 / ~40 / ~10.

### 5. Fake 3D and the 2D vs 3D question

| Claim | Conf. | Source | Quote |
|---|---|---|---|
| Ori: each graphic gets its own light, colour and movement; over 7,000 hand-painted graphics *(background)* | medium | [Xbox Wire, The Art of Ori](https://news.xbox.com/en-us/?p=4339) | "we can give each graphic different lighting, color, and movement sets" |
| Transparent 3D objects sort by node position and often overlap out of order; alpha scissor avoids it but is all-or-nothing alpha | high | [Godot docs, 3D rendering limitations](https://docs.godotengine.org/en/stable/tutorials/3d/3d_rendering_limitations.html) | "overlapping objects may often be sorted out of order" |
| Compatibility: low base cost, high scaling cost | high | [Godot docs, Renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) | "Rendering cost: Low base cost, but high scaling cost" |
| Transparency is hard on fill rate; every transparent item is drawn even if covered | high | [Godot docs, GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html) | "Transparent objects are also particularly bad for fill rate" |

**Verdict *(mine, medium)*:** keep Puff 2D. Silksong's 3D-cards trick pays off because its camera roams and zooms; Puff's never does, so `Parallax2D` with the speeds above gives the same picture with draw order fully under our control and no sorting bugs on soft painted edges (alpha scissor would cut the brush edges the style depends on). What sells "3D" in the games above is layered painted planes, haze by distance, light laid on by hand and things crossing in front, all of which work in 2D. Rayman, Alto's Odyssey and Badland: no first-hand technical source opened (see gaps).

## The plan

### Build order
1. **Test scene first, with what exists** (half a day): `bg-shallows-far.png` as layer 0, cut hazards and pickups as stand-in props on layers 2, 3 and 6, Puff in the middle, the world scrolling at run speed. Keys 1–9 toggle each effect (speeds, haze, occluders, particles, shafts, caustics, shadows, background drift, vignette) for A/B on the PC.
2. **Haze shader** shared by all background pieces, with per-layer amounts and the vertical gradient.
3. **Order the shallows renders** (the table) once the test shows which layers earn their place: mid props, near props, seabed chunks, foreground occluders, shadow smudge, then light shafts and caustics on black (needs the developer's yes on the black-background exception).
4. Particles at three depths. 5. Light shafts and caustics. 6. Contact shadows. 7. Foreground occluders with fade-on-overlap and mip blur. 8. Background drift with Puff's height and the speed scale. 9. Vignette. 10. *Optional:* one normal-map A/B.

### Mobile budget *(proposals, measure on the Redmi with frame times from logcat)*
- Background and effects ≤ ~5 ms of GPU time of the 16.7 ms frame.
- At most ~5 full-screen-equivalents of transparent pixels (layer 0 counts 1; keep props sparse); no screen-reading shader; no `PointLight2D`; at most ~80 particles alive.
- Textures ≤ 4096 px a side. A full 3x screen (2880 × 1620) lossless with mipmaps is about 24 MiB (Godot's own figure: 5.33 MiB for 1024² lossless with mipmaps), so a biome's background set should stay under ~100 MiB. Layer 0 is soft by design: importing it at 2x, or VRAM-compressed (a quarter of the memory per Godot's import doc), would save the most, but CLAUDE.md says game art is 3x and lossless, so that's the developer's call.

## Disagreements and gaps
- **Pipeline exception:** additive renders on black break the "white, then cut" rule; and whether procedural caustics or god rays count as "effects" or "code-drawn art" under CLAUDE.md is the developer's call. My plan uses painted textures, animated by code.
- **Lossless 3x vs memory** for soft far layers: unresolved, needs a decision and a Redmi memory reading.
- Not found or not opened: first-hand technical sources for Rayman Legends/UbiArt depth, Alto's Odyssey layering (the MacStories interview loaded without its text), Badland, Limbo, Sky, and recent mobile runners; the Unity Dragon Crashers 2D lighting blog returned 404. Laigter's "invert Y for Godot" came from a search snippet only, unverified.
- The 2D light cap (15 vs 16 per item) is from a discussion, not the docs; irrelevant if v1 uses no 2D lights.
- Whether a `GPUParticles2D` inside a `Parallax2D` behaves with `repeat_size` 0 on 4.7: not checked; test it in the scene.
- Every speed, haze amount, count and ms budget above is my proposal, not a measured number.
- The Redmi's GPU model wasn't checked; budgets assume a mid-range Adreno/Mali class device.

## Sources
- Godot docs (stable, 4.7, read 2026-12-04): [2D Parallax](https://docs.godotengine.org/en/stable/tutorials/2d/2d_parallax.html), [Parallax2D](https://docs.godotengine.org/en/stable/classes/class_parallax2d.html), [2D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html), [Renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html), [GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html), [Screen-reading shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html), [2D particles](https://docs.godotengine.org/en/stable/tutorials/2d/particle_systems_2d.html), [Importing images](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html), [3D rendering limitations](https://docs.godotengine.org/en/stable/tutorials/3d/3d_rendering_limitations.html)
- [Godot, Parallax progress report, 2024-04-02](https://godotengine.org/article/parallax-progress-report/)
- [godot-proposals discussion #9336](https://github.com/godotengine/godot-proposals/discussions/9336)
- [Godot forum, tiled texture ghost edge, Oct 2024](https://forum.godotengine.org/t/top-edge-ghost-on-tiled-texture/85604)
- [80.lv, Silksong's world isn't actually 2D, 2025-09-09](https://80.lv/articles/hollow-knight-silksong-s-game-world-isn-t-actually-2d)
- [Unity, Made with: Hollow Knight](https://unity.com/madewith/hollow-knight)
- [Xbox Wire, The Art of Ori and the Blind Forest](https://news.xbox.com/en-us/?p=4339)
- [Playdead, The Lighting of INSIDE, 2016](https://blog.playdead.com/articles/the_lighting_of_inside/lighting_of_inside.html)
- [Unity, Crafting DREDGE's cozy atmospheric horror](https://unity.com/resources/crafting-dredge-cozy-atmospheric-horror)
- [NOAA, Why is red absent in the deep](https://oceanexplorer.noaa.gov/facts/red-color.html), [NOAA, animal colour and depth](https://oceanexplorer.noaa.gov/facts/animal-color.html)
- [Raymond Schlitter, Pixelblog 62, 2026](https://www.slynyrd.com/blog/2026/5/27/pixelblog-62-landscape-backgrounds); [Pixelblog 23, 2019](https://www.slynyrd.com/blog/2019/11/12/pixelblog-23-parallax-scrolling)
- [Game Developer, hand-drawn normal maps in The Siege and the Sandfox, 2018](https://gamedeveloper.com/art/adding-depth-to-2d-with-hand-drawn-normal-maps-in-i-the-siege-and-the-sandfox-i-)
- [CodeAndWeb, SpriteIlluminator](https://www.codeandweb.com/spriteilluminator); [Laigter](https://azagaya.itch.io/laigter)
- [godotshaders.com, God rays (pend00), 2021](https://godotshaders.com/shader/god-rays/)
- [AUTOMATON, foreground objects: fade or silhouette, 2026-11-16](https://automaton-media.com/en/news/do-you-make-the-tree-fade-or-show-the-characters-silhouette-game-developers-discuss-best-way-to-depict-foreground-objects/)
- [Itay Keren, Scroll Back, 2015](https://www.gamedeveloper.com/design/scroll-back-the-theory-and-practice-of-cameras-in-side-scrollers)
