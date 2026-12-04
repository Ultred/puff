# Calm backgrounds, Puff first

Researched 2026-12-05 for STYLE.md's "Calm world, Puff first": the developer wants the background "not too bright, low-key, subtle and relaxing" so that Puff, the bright yellow pufferfish, is the star. This builds on `docs/research/depth-and-atmosphere.md` (the layer stack, `scroll_scale` speeds, the shared haze shader, no screen-reading shaders) and `docs/research/character-design.md` (F12, the greyscale check). It doesn't repeat them. Game facts used: 960 × 540 field, Puff fixed at x = 230, surface y = 58, floor y = 468, GL Compatibility, 60 fps on the Redmi.

Confidence: **high** = official docs or two independent sources; **medium** = one good first-hand source; **low** = secondary, old or contested. *(mine)* marks my own conclusions. Every number in the recipe is a **proposal to tune on the Redmi**, not a measured value. No source I opened gives a published percentage for how far to desaturate or darken background layers.

## Recipe (read this first)

**The rule** *(mine, from F1–F6)*: the background sits in a narrow, darker, greyer, cooler band. Puff alone gets the lightest values, the strongest saturation and the warmest hue. Hazards and pickups come next. The background never goes lighter than Puff's darker body tones behind the play lane.

**The contrast target** *(mine, from F5)*: Xbox's guideline asks for **3:1** between a large important element and what's behind it. Take Puff's body mid-tone from the approved art and compute its relative luminance `Lp`. The background behind the lane must then stay at or below `Lb = (Lp + 0.05) / 3 − 0.05`. For a yellow of about sRGB (240, 200, 60), Lp is about 0.60, so Lb is about 0.17. That's roughly an sRGB grey of 115/255 (45%). Measure the real Puff colour before using this number.

| Layer | `scroll_scale.x` (from the depth doc) | Brightness (multiply) | Saturation (× of original) | Contrast (toward the layer's mean) | Haze amount toward the haze colour | Notes |
|---|---|---|---|---|---|---|
| 0 Far water | 0.10 | 0.75 | 0.40 | 0.50 | 0.60 | Softest. Light shafts at 10–20% alpha, swaying over 8–12 s |
| 1 Far-mid (optional) | 0.25 | 0.75 | 0.50 | 0.60 | 0.45 | Big shapes only, no small detail |
| 2 Mid | 0.45 | 0.80 | 0.60 | 0.70 | 0.30 | Props sit low (bottom third) or high (top edge), not across the lane |
| 3 Near-back | 0.70 | 0.85 | 0.75 | 0.80 | 0.15 | Full paint, but fewer and darker than the cast |
| 4 Seabed strip | 1.00 | 0.85 | 0.75 | 0.80 | 0.10 | Quiet sand. Caustics at ≤ 15% additive |
| 6 Foreground occluders | 1.5–1.8 | 0.45 | 0.50 | 0.60 | 0 (tinted toward the floor haze colour instead) | Rare, dark, soft. Fade to ~40% over Puff (depth doc) |
| Puff, hazards, pickups | 1.00 | 1.0 | 1.0 | 1.0 | 0 | Untouched (STYLE) |

- **Haze colour**, a vertical gradient *(mine, checked against the 3:1 target above)*: about `#3F7A85` at the surface (relative luminance ≈ 0.17) down to about `#24505C` at the floor (≈ 0.07). Cool blue-green, lowest in red (F9). The first draft used `#4E8A94` at the surface; at ≈ 0.22 it fails 3:1 against a 0.60 yellow, so it's too light.
- **Saturation**: also lower the red channel a little more than the others in layers 0–2 (F9). It cools them and leaves the warm hues to Puff.
- **Vignette**: corners darkened to about 0.85, centre untouched, never over the HUD strip.
- **Quiet stretches**: at least one screen in three has nothing but layer 0 and the seabed (F7, F8).
- **Motion**: background loops are slow (6–12 s periods, small amplitudes), and nothing new starts moving at the screen edges (F11). Add a "Calm background" setting that raises the haze and stills ambient loops; it's one uniform (F12).
- **Test**: take a greyscale screenshot on the phone, then squint (F2, F3). Puff must be the lightest shape on screen, and nothing in the background may out-contrast him.

## Findings

### Value: the background in a narrow, darker band; the character in the light values

| # | Claim | Conf. | Source (date) | Quote |
|---|---|---|---|---|
| F1 | Plan the value split. When the background, enemies and walkable surfaces share one value, darken the background and brighten the character | medium (background, 2016; still widely cited) | [Peter Angstadt, Reducing Visual Confusion, 2016-05-11](https://icewyrmgames.github.io/research/reducing-visual-confusion-in-your-game) | "We darkened the background, increased the brightness on the walk-able surfaces, and pumped up the character's brightness a little." / "The key idea is to come up with a plan for organizing your values within the scene." |
| F2 | The desaturation test: greyscale the screenshot and check it reads at once | high (F1, and character-design.md F12 uses it) | same | "Take a screenshot, desaturate it, and see if you can immediately and easily understand the image." |
| F3 | The squint test: squint until only light and dark masses remain, or blur the image | medium | [GB Studio Central, Gumpy Function, 2022-03-15](https://gbstudiocentral.com/?p=2094) | "Squint your eyes until most of the detail is lost, and all that is left is a vague suggestion of light and dark areas." |
| F4 | A shipped 2025 game set fixed value ranges for every art element so the player could stay in flow | medium | [Unity blog, Hugh Trieu (PlaySide), KILL KNIGHT, 2025-10-28](https://unity.com/blog/how-playside-studios-built-kill-knight-visual-identity) | "We put heavy emphasis on set value ranges across all elements of the art." / "Any confusion whether from cluttered effects, unclear silhouettes, or poor contrast would instantly break that flow." |
| F5 | Large important visual elements should meet 3:1 contrast against their background (7:1 in a high-contrast mode). Eagle Island lets players dim the backdrop | high (official guideline) | [Xbox Accessibility Guideline 102, ms.date 2026-11-13](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102) | "Large-scale text and large-scale visual elements should meet a minimum contrast of **3:1** against their background." / "In Eagle Island, players can choose to dim their backdrop in the settings menu." |
| F6 | Ori's artists balanced contrast against making the scene feel "gamey" | medium | [TheGamer, Ori art interview (van Leeuwen, Gritton), 2020-10-08](https://www.thegamer.com/ori-and-the-will-of-the-wisps-art-interview/) | "We try to strike a balance between making a composition with leading lines that will nudge you to focus on something and get the right contrast" |

*(mine)* F5 is written for HUD and gameplay elements, not as an art rule. I use it only as a measurable floor for "Puff pops", not as the target look. Puff's dark-brown outline adds separation the luminance maths doesn't count.

### Saturation and temperature: muted world, saturated hero

| # | Claim | Conf. | Source (date) | Quote |
|---|---|---|---|---|
| F7 | Dead Cells: backgrounds blend with no hard breaks; enemies and projectiles get high saturation, contrast and brightness | medium (first-hand, 2018) | [Game Developer, Gwenaël Massé (Motion Twin), 2018-04-03](https://gamedeveloper.com/production/art-design-deep-dive-giving-back-colors-to-cryptic-worlds-in-i-dead-cells-i-) | "the colors used to design the background have to fade into each other, creating no discernible rupture" / "The enemies, their projectiles and any spells they may eventually cast are treated with high levels of saturation, contrast and brightness" |
| F8 | Each plane further back is less saturated and less contrasted, and closer to the sky colour. Backgrounds may be muted or simplified so sprites read, even at some cost to realism. Each scene uses 15 colours | high (with F9 and the depth doc's NOAA finding) | [Raymond Schlitter, Pixelblog 62, 2026-05-27](https://www.slynyrd.com/blog/2026/5/27/pixelblog-62-landscape-backgrounds) | "The closest plane is the most saturated with strongest contrast between light and shadow." / "may need to be muted, or simplified to ensure sprites are clearly contrasted on them, even if it comes at the cost of some visual disconnect." |
| F9 | Underwater, red goes first and the far things lose almost all contrast, nearly matching the water | medium (background, 2010; agrees with NOAA in the depth doc) | [James Gurney, Color Underwater, 2010-01](https://gurneyjourney.blogspot.com/2010/01/color-underwater.html) | "Red is mostly absorbed at ten feet." / "The far sea creatures have lost almost all contrast, and nearly match the background color." |

*(mine)* Cool water against a warm yellow fish is the temperature split that physics already hands us (F9). Keeping reds and oranges out of layers 0–2 keeps the warm end for Puff and the hazards. I found no first-hand game source that states "cool background, warm character" as a rule; the pages that did were AI-style blogs, and I didn't use them.

### Atmosphere and detail density

| # | Claim | Conf. | Source (date) | Quote |
|---|---|---|---|---|
| F10 | Abzû: how far you can see into the murk changes the player's mood | medium (background, 2016) | [80.lv, interview with Matt Nava, 2016-12-09](https://80.lv/articles/interview-with-the-creative-director-of-abzu/) | "even simply adjusting the distance you can see into the murk can have a huge effect on the player's emotional state." / "We relied heavily on lighting, atmospheric density, and color to convey the mood" |
| F7b | Rayman Legends Retold: keep the background simple where the gameplay is complex, and give quiet places to look | medium | [TechRadar, Tanova and Pisoni (Ubisoft), 2026-06-02](https://www.techradar.com/gaming/we-dont-use-ai-in-the-project-everything-is-handcrafted-rayman-legends-retold-artists-on-the-platforming-classics-makeover) | "When you have parts with completely complicated gameplay, we try to keep the background as simple as possible." / "keep the balance between the background and the playground, because it has to be very readable." |
| F1b | Detail can stay if its light-dark range is small | medium | Angstadt (F1) | "While the ground has detail, its difference between it's light and dark values is small so as not to draw attention." |
| F13 | Alto: calm comes from stripping away noise | medium (background, 2018) | [Pocket Gamer, Nesbitt and Cash, 2018-03-13](https://www.pocketgamer.com/altos-odyssey/interview-a-closer-look-at-team-altos-stunning-sequel-altos-odyssey) | "By stripping away the noise and reducing elements down to their simplest components you can build towards an overall more immersive experience." / "the feeling of calm and relaxation that came from the game's art & music." |

*(mine)* For Puff, this means: (a) contrast compression (the "contrast" column) keeps the painted detail but shrinks its light-dark range, as in F1b. (b) Busy pieces go low (seabed, bottom third) or high (surface edge), away from the lane Puff swims through. (c) Quiet stretches come from the seeded layout: one screen in three gets no mid or near props. When hazards bunch up, the layout spawns fewer props (F7b).

### Motion

| # | Claim | Conf. | Source (date) | Quote |
|---|---|---|---|---|
| F11 | Background movement can hide gameplay elements, especially for players with attention conditions; games offer a switch to still it | high (two guideline sets) | [Game Accessibility Guidelines, background movement](https://gameaccessibilityguidelines.com/provide-an-option-to-turn-off-hide-background-movement/) (undated); [Xbox Accessibility Guideline 117, ms.date 2026-11-13](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117) | "Background animation can distract greatly from elements that are important to gameplay, particularly for attention related cognitive conditions such as ADHD." / "Avoid any repetitive side-to-side or up-and-down on-screen movement, except that which is core to game play." |
| F12 | A backdrop-dim or background-motion setting is an accepted pattern (Eagle Island, HyperDot) | high | XAG 102 (F5), XAG 117 | "In HyperDot, players are given the option to turn off the 'Animate Background' setting." |

*(mine)* Speeds stay as in the depth doc (far layers are already slow). Ambient loops (kelp sway, light-shaft breathing, motes) run on long periods with small amplitudes and different phases, so nothing pulses in sync. No background element should *start* moving suddenly near the screen edge: in a runner, that's where hazards come from. The research on motion onsets capturing attention (Franconeri & Simons, 2003) only reached me through search snippets; the paper didn't load, so it's unverified here.

### Godot 4.7, Compatibility, mobile

| # | Claim | Conf. | Source | Quote |
|---|---|---|---|---|
| G1 | `modulate` tints a node and its children; `self_modulate` tints the node only | high | [Godot class ref, CanvasItem](https://docs.godotengine.org/en/stable/classes/class_canvasitem.html) | "This property does affect child CanvasItems, unlike self_modulate which only affects the node itself." |
| G2 | The modulate colour reaches a canvas_item shader inside `COLOR`, so a tint and the shader combine | high | [Godot docs 4.7, CanvasItem shaders](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/canvas_item_shader.html) | "COLOR contains the color from the vertex primitive multiplied by the CanvasItem's modulate multiplied by the CanvasItem's self_modulate." |
| G3 | `CanvasModulate` tints the whole canvas; only one per canvas, and CanvasLayers render separately | high | [Godot class ref, CanvasModulate](https://docs.godotengine.org/en/stable/classes/class_canvasmodulate.html) | "Only one can be used to tint a canvas, but CanvasLayers can be used to render things independently." |
| G4 | Environment Adjustments (brightness, contrast, saturation) are supported in Compatibility; the table doesn't say they apply per 2D layer | high (support) / not found (per layer) | [Godot docs, Renderers (4.7)](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) | "Adjustments ✔️ Supported." |
| G5 | On mobile: simplest shaders, as few texture reads as possible, watch overdraw | high | [Godot docs, GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html) | "When targeting mobile devices, consider using the simplest possible shaders you can reasonably afford to use." / "Try to use algorithms that require as few texture reads as possible." |

**How to build it *(mine)*:**
1. **Extend the one haze shader from the depth doc**, with per-layer uniforms (`haze`, `brightness`, `saturation`, `contrast`, `red_cut`) and two global ones (the haze colours at the surface and the floor, and a `calm` amount for the setting). It's maths on the texture's own colour: luminance via `dot(c, vec3(0.2126, 0.7152, 0.0722))`, `mix` toward the luminance for saturation, `mix` toward the layer's mean for contrast, `mix` toward the gradient colour for haze. No extra texture reads, no screen read (G5).
2. **Per-layer `modulate` for quick darkening** while tuning: it costs nothing extra and multiplies in before the shader (G1, G2).
3. **Don't use `CanvasModulate` or the Environment adjustments** for this: both tint Puff too (G3, G4). A `CanvasModulate` would only work with the cast moved to its own CanvasLayer, which buys nothing over step 1.
4. **Gradient-map LUT** (a 256 × 1 texture that maps luminance to a colour ramp): one extra texture read per background pixel. Keep it as an option per biome (the glow cave in violet) if the plain maths can't get the look. Not needed for the shallows.
5. **Vignette**: one `ColorRect` over the background layers only (below the play layer), with a radial alpha shader that reads no screen texture. It adds one full screen of transparent overdraw, so count it in the depth doc's budget.
6. **Batching**: whether pieces sharing one `ShaderMaterial` but with different per-node uniforms still batch in 4.7 isn't checked (the batching doc page returned 404). Give each layer one material shared by all its props, and check the draw calls in the Monitor.
7. **Tuning**: add a debug panel with the recipe's columns as sliders on the PC, then take greyscale and squint screenshots on the Redmi (F2, F3) in the shallows, the darkest biome and the brightest surface stretch.

### Asking ChatGPT for calm renders

| # | Claim | Conf. | Source (date) | Quote |
|---|---|---|---|---|
| P1 | Name the light, colour and atmosphere concretely instead of using mood words | high (two OpenAI pages) | [OpenAI, image prompting guide (GPT Image 2.5/2.6)](https://developers.openai.com/api/docs/guides/image-prompting.md); [OpenAI Academy, 2026-04-10](https://openai.com/academy/image-generation) | "specify scale, atmosphere, and color instead of relying on mood words alone"; "'soft natural light from a window on the left' will usually be more reliable than something vague like 'beautiful lighting.'" |
| P2 | For edits: "change only X", list what stays, and repeat that list on every pass | high (same two) | same | "For edits, say 'change only X' and list the details to preserve, such as identity, geometry, layout, lighting, or labels." / "adjust one element at a time" |

**Prompt wording *(mine, built on P1, P2 and the STYLE block)*:** Ask ChatGPT for quiet **content and shapes**, and do most of the dimming in the shader, where it's adjustable and can't drift. Darkening the render itself bakes in a value that can't be tuned, and ChatGPT tends to "fix" dark images with glossy highlights, which breaks STYLE.
- New background layer, after the style block: "Wide underwater background layer, calm and quiet. Large simple shapes with soft edges, few small details, no bright highlights, no pure white, nothing glowing. Low contrast between light and shadow, all values in the middle and darker range. Colours greyed toward deep teal blue-green, no red or orange. Gentle even light from above. The middle band, left to right, is open water with no objects. No characters, no fish, no text."
- Fixing a render that came out too loud: "Change only the brightness and contrast: make it quieter and lower in contrast, remove the brightest highlights and any white, grey the colours slightly toward teal. Keep the composition, every shape, the ink lines, the paper grain and the brush texture exactly the same."
- Props for the mid and near layers: the same block plus "fewer details than the reference hazards, slightly muted colours, the same dark-brown ink", on flat white for cutting, as in the existing pipeline.

## The examples asked about

| Game | What it does (what I could verify) | Conf. |
|---|---|---|
| Dead Cells | Backgrounds blend into each other; everything that hurts is saturated, contrasted and bright (F7) | medium |
| Rayman Legends Retold (2026) | Simplifies the background where the gameplay gets complex, and adds animated background detail elsewhere (F7b) | medium |
| Ori and the Will of the Wisps | Balances leading lines and contrast so the scene reads without feeling "gamey"; each region has its own palette (F6) | medium |
| Hollow Knight | Lit with soft transparent shapes (depth doc). The claim that enemies are brighter than the environment came only from search snippets, so it's unverified | medium / unverified |
| Abzû | Sets the mood through how far you can see into the murk, plus lighting and atmospheric density (F10) | medium |
| Alto's Odyssey | Calm through stripping away noise to the simplest parts (F13) | medium |
| Eagle Island, HyperDot | Settings that dim the backdrop or still its animation (F5, F12) | high |
| KILL KNIGHT (2025) | Fixed value ranges across all the art (F4) | medium |
| Gris, Behind the Frame, Kirby, Plants vs Zombies, Jetpack Joyride | **Not found**: the interviews I opened (MCV's Gris piece, Iwata Asks results, PC Gamer's PvZ making-of results, Jetpack Joyride search results) say nothing on background value or colour choices | n/a |

## Disagreements and gaps
- **No published numbers** for how far to desaturate or darken background layers. Every percentage in the recipe is mine; tune it on the phone.
- **"Low-key" against "lighter with distance":** Pixelblog (F8) and atmospheric perspective lift the value of far layers, while the developer wants the background darker. My resolution: lift far layers toward the haze colour, but keep that haze colour itself dark enough to pass the 3:1 target. So far layers are "lighter than near ones" only within a dark band. The developer should confirm by eye.
- **The 3:1 figure** is an accessibility rule for important elements (F5), not an art direction rule; I use it as a floor. Puff's real body colour wasn't measured.
- Not verified (snippet only, or the page wouldn't load): Franconeri & Simons 2003 on motion onsets; Hollow Knight's "brighter enemies"; Abzû's GDC 2017 talk content (80.lv and Game Developer pages carry no text); the Unreal Abzû interview (403); Medium's "Art of Hollow Knight" (403); Godot's 2D batching page (404); Sessions College's value-key page (no content); the bugnet.io "readable game art" post (the page showed only the blog index).
- Temperature advice ("warm character, cool background") appeared only on AI-style blogs; I left it out as a sourced rule and lean on underwater physics instead (F9).

## Sources
- [Angstadt, Reducing Visual Confusion, 2016](https://icewyrmgames.github.io/research/reducing-visual-confusion-in-your-game)
- [GB Studio Central, contrast and the squint test, 2022](https://gbstudiocentral.com/?p=2094)
- [Unity blog, KILL KNIGHT visual identity, 2025-10-28](https://unity.com/blog/how-playside-studios-built-kill-knight-visual-identity)
- [Xbox Accessibility Guideline 102](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102), [117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)
- [Game Accessibility Guidelines, background movement](https://gameaccessibilityguidelines.com/provide-an-option-to-turn-off-hide-background-movement/)
- [TheGamer, Ori art interview, 2020](https://www.thegamer.com/ori-and-the-will-of-the-wisps-art-interview/)
- [Game Developer, Dead Cells art deep dive, 2018](https://gamedeveloper.com/production/art-design-deep-dive-giving-back-colors-to-cryptic-worlds-in-i-dead-cells-i-)
- [Slynyrd, Pixelblog 62, 2026](https://www.slynyrd.com/blog/2026/5/27/pixelblog-62-landscape-backgrounds)
- [Gurney, Color Underwater, 2010](https://gurneyjourney.blogspot.com/2010/01/color-underwater.html)
- [80.lv, Abzû creative director interview, 2016](https://80.lv/articles/interview-with-the-creative-director-of-abzu/)
- [TechRadar, Rayman Legends Retold artists, 2026-06-02](https://www.techradar.com/gaming/we-dont-use-ai-in-the-project-everything-is-handcrafted-rayman-legends-retold-artists-on-the-platforming-classics-makeover)
- [Pocket Gamer, Alto's Odyssey interview, 2018](https://www.pocketgamer.com/altos-odyssey/interview-a-closer-look-at-team-altos-stunning-sequel-altos-odyssey)
- Godot docs: [CanvasItem](https://docs.godotengine.org/en/stable/classes/class_canvasitem.html), [CanvasModulate](https://docs.godotengine.org/en/stable/classes/class_canvasmodulate.html), [CanvasItem shaders 4.7](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/canvas_item_shader.html), [Renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html), [GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html)
- OpenAI: [Image prompting guide](https://developers.openai.com/api/docs/guides/image-prompting.md), [Academy, image generation, 2026-04-10](https://openai.com/academy/image-generation)
