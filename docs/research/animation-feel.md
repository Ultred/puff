# Animation that feels good, with the painted poses kept as they are

Researched 2026-12-04. Question: what is the best way to make Puff (and Crab, Chef, Blitz) move in a way that feels good, when every character is a whole painted pose cut from an approved ChatGPT sheet and must stay pixel-identical to it? Today we swap whole pose images under a squash, with code springs for tilt, bob, breath and squash, and the developer says it "feels like jumping from one picture to another".

How to read this file: **Finding** rows come from pages opened on 2026-12-04, with the supporting sentence. **(mine)** marks my own conclusions and numbers. **(general knowledge, not checked)** marks background I did not verify this session. Confidence: high = primary source or two independent ones; medium = one good first-hand source; low = secondary, old or contested. This file builds on `character-animation.md` (rules R1-R14, "Pose swaps without flicker" P1-P8) and does not repeat it.

---

## Recommendation (first)

1. **Make one painted pose move continuously by deforming it, instead of swapping between pictures.** Put each pose image on a finely divided mesh in Godot (Polygon2D with internal vertices, or a grid mesh with a small vertex shader), and drive the mesh from the model's values: body squash and breath, cheek bulge with `puff`, a tail swish and fin flutter that lag the body, and a whole-body wave while swimming. At rest the mesh shows the exact approved pixels; when it moves, the painting stretches instead of being replaced, which is what removes the "jumping between pictures" feeling. This is what painted-art games have shipped with: Darkest Dungeon (Photoshop art animated in Spine), Rayman's UbiArt (a skeleton deforming scanned paintings), and Square Enix's Emberstoria (Live2D, "You can animate an illustration while keeping its original feel"). **(Confidence: medium-high that the technique fits; whether it feels good on Puff is unproven until the one-day test.)**
2. **Use Godot's own tools, not Spine, Live2D or Rive.** All three can deform raster art, but in December 2026 none has a proven Godot 4.7 Android path. spine-godot's docs name 4.4.1 and need Spine Professional ($379 on sale) for meshes. GDCubism marks Android and iOS as "experimental". godot-rive is "alpha" with macOS binaries only. Godot's Polygon2D deformation is fiddly to set up ("Undo isn't fully implemented") but ships on every platform at no cost. **(high)**
3. **Don't cut the painting into parts at first.** Keep each pose one piece and give regions (tail, side fin, cheeks, eyes) their own weights inside one mesh. A one-piece mesh never opens a hole, so nothing behind a fin has to be painted in. Cutting a fin out would mean painting the body under it, which is new art (ChatGPT's mask edit "may not follow its exact shape"). Only cut a part if the test shows a fin needs to swing more than the rubber sheet allows. **(mine; the inpainting fact is high)**
4. **Keep pose swaps only for changes of kind** (small, half or full body; bonk; boost; Mega; FEVER; faint), and hide each one in a squash-and-pop with a burst of bubbles (P1-P5 in `character-animation.md`). Swim up, drift and gulp become deformation of the current pose. That cuts the number of swaps a player sees from several a second to a few a minute. **(mine)**
5. **Don't use AI image-to-video frames as the base animation.** A video model redraws every frame, which breaks the rule that the art is never re-rendered. Every source, including Kling's own blog, reports drift and flicker ("faces drift off model", "flickering and off-model artifacts"). A 1-second loop at 12-24 frames would also take 12-24 new textures per pose. One possible use, and only if the developer signs the frames off as new art: a short **puff-up transition** (small to full) made with first-and-last-frame video (Veo 3.1 supports it), because no deformation can turn the small fish into the spiky ball. **(high on the drift; the transition idea is mine)**
6. **Responsiveness rules over everything else:** the swim or puff input changes the mesh on the same frame (no anticipation on the player's own action), hit-stop only on bonk, hurt and Mega, and the always-on layer (breath, fin flutter, tail) never stops. **(medium; see F14-F16)**
7. **Prove it in a day before committing** (see "The one-day test"): one 1-second swim loop of `puff/small` made three ways (today's swap, a mesh deform, a Higgsfield clip), shown side by side on the PC and then the Redmi, with a pixel check and a frame-time check.
8. **Effort (mine, unverified):** test 1 day; a reusable `DeformMesh` plus a shader and weight maps for Puff's 11 poses about 1-1.5 part-time weeks; Blitz, Crab and Chef about 2-4 days each, since they need fewer motions.

---

## 1. Deforming the painted image (mesh deformation)

### Findings

| # | Claim | Conf. | Source (date) | Supporting quote |
|---|---|---|---|---|
| F1 | Godot deforms a textured Polygon2D with a Skeleton2D; internal vertices and weight painting are needed for clean bends. The doc page is marked not yet updated for 4.7. | high | [Godot docs 4.7: 2D skeletons](https://docs.godotengine.org/en/4.7/tutorials/animation/2d_skeletons.html) (opened 2026-12-04) | "Add some internal vertices in the regions where you expect the geometry to bend." "Trying to animate bones that bend the polygon will often yield unexpected results". Banner: "not yet updated for Godot 4.7 and may be outdated." |
| F2 | The Polygon2D editor is fragile: no full undo, and topology must be set before weights. | medium (one experienced forum author) | [Godot forum, dandeliondino, 2024-02-06](https://forum.godotengine.org/t/polygon2d-skeleton-deformation-some-tips-tricks/46379) | "Undo isn't fully implemented in the Polygon2D editor"; adding external vertices later "comes at the cost of deleting all your other work"; "the global position of the bone determines the pivot point for the vertices influenced by that bone". |
| F3 | A canvas_item shader can move vertices in local pixel space, so a code-driven deform (squash, bulge, wave) needs no bones at all. | high | [Godot docs: CanvasItem shaders](https://docs.godotengine.org/en/4.6/tutorials/shaders/shader_reference/canvas_item_shader.html) | "Vertex data (VERTEX) is presented in local space (pixel coordinates, relative to the Node2D's origin)." |
| F4 | Spine: meshes need Professional; Enterprise is required above $500k a year in revenue; the licence covers the runtimes. | high (vendor page plus licence text) | [Spine purchase page](https://esotericsoftware.com/spine-purchase) (sale prices, undated); [Spine Runtimes License, updated 2025-04-05](https://raw.githubusercontent.com/EsotericSoftware/spine-runtimes/master/LICENSE) | Essential $69 (from $99), Professional $379 (from $449), Enterprise "$2,499 base + $379 per user annually"; Essential lacks "Meshes and other advanced features". Licence: "each user of the Products must obtain their own Spine Editor license". |
| F5 | spine-godot ships as a GDExtension or an engine module; the docs name Godot 4.4.1 as the newest tested version and say nothing about 4.7. | medium (absence of 4.7 is a gap, not proof) | [spine-godot docs](https://esotericsoftware.com/spine-godot) (opened 2026-12-04) | GDExtension: "A single package you drop into your existing Godot project's bin/ folder. Supports all platforms Godot supports"; build example `setup-extension.sh 4.4.1-stable`. |
| F6 | Spine 4.2 added physics constraints for automatic secondary motion (Professional feature status not stated on the page). | medium | [Spine blog: 4.2 The physics revolution](https://us.esotericsoftware.com/blog/Spine-4.2-The-physics-revolution) (undated) | "Physics reacts fluidly and realistically both across animations and from movement of your character through the game world." |
| F7 | Live2D in Godot: the community GDExtension needs Godot 4.3+, and mobile is experimental. Live2D's publication licence exempts individuals and small enterprises. | medium | [GDCubism 0.9 docs](https://mizunagikb.github.io/gd_cubism/gd_cubism/0.9/en/index.html); [Live2D SDK release licence](https://www.live2d.com/en/sdk/license/) | "available for use with Godot Engine 4.3 and above"; iOS and Android "Marked as experimental". Live2D: "Individuals and Small-Scale Enterprises are exempted from the license and payment (except Expandable Application)." |
| F8 | Rive deforms raster images with meshes, but its Godot integration is a community alpha with macOS binaries only. | high | [Rive vs Spine](https://rive.app/rive-vs-spine) (undated); [godot-rive README](https://github.com/kibble-cabal/godot-rive) | Rive: "Deform images and components; Auto Trace builds the outline." godot-rive: "alpha ... It's untested on many platforms"; "Binaries are only provided for MacOS universal". |
| F9 | Shipped precedent, painted art kept by deformation: Emberstoria (Square Enix, 2025) chose Live2D to keep the illustration's feel, with characters packed onto one or two atlases and rigged by a specialist. | medium (one trade interview) | [AUTOMATON, 2025-09-30](https://automaton-media.com/en/interviews/square-enixs-emberstoria-pushes-live2d-animation-to-its-limits-to-achieve-a-hand-drawn-feel-3d-models-cant-replicate/) (read through its wp-json feed) | Hosoda: "You can animate an illustration while keeping its original feel. That's something 3D just can't replicate." "Orange Cube manages to pack entire characters onto one or two high-resolution texture atlases". |
| F10 | Shipped precedent: Darkest Dungeon's hand-drawn art was drawn in Photoshop and animated in Spine. | medium (trade interview, background, ~2015) | [Game Developer: Road to the IGF, Red Hook](https://www.gamedeveloper.com/audio/road-to-the-igf-red-hook-studios-i-darkest-dungeon-i-) | Spine described as "a versatile 2d animation package"; Bourassa: "Dark pooling blacks, gritty, loose coloring, and a flat overall style". |
| F11 | Ronimo (Blightbound, painted characters) used parts animated in After Effects/Duik; they missed in-game mesh deform and drew deformed versions as extra frames instead; 30 fps keys interpolated to any frame rate. | medium (first-hand engineering post, background) | [Game Developer: Blightbound's 2D toolchain](https://www.gamedeveloper.com/programming/finding-a-suitable-toolchain-for-animating-blightbound-s-2d-characters) | "Being able to deform a part would have helped a lot, but we didn't find the time to implement a good emulation of After Effects' deformation features in-game." |
| F12 | Inpainting the hidden area behind a cut part with GPT Image is approximate: the mask is guidance, not a hard edge. | high (official docs) | [OpenAI: image generation guide](https://developers.openai.com/api/docs/guides/image-generation) | "Masking with GPT Image is entirely prompt-based. The model uses the mask as guidance, but may not follow its exact shape with complete precision." |
| F13 | Rayman Origins' UbiArt deformed scanned paintings with a skeleton. | low (search snippets only; not opened) | Wikipedia / Giant Bomb UbiArt pages (snippets) | Lead only. |

### Verdict for Puff (mine)

- **Pixel identity.** A mesh at rest draws the texture with the same UVs as a Sprite2D, so at rest it is the approved art. While deforming, pixels are resampled, which is already true today for every squash, tilt and scale, so the rule is no worse off than it is now. Check it: render the rest frame and diff it against the Sprite2D (target: identical, or within 1 level from filtering).
- **Which Godot route:** a **grid mesh plus one vertex shader** for everything that is code-driven (squash and stretch, breath, cheek bulge, a travelling body wave, tail and fin flutter by weight masks), and **Skeleton2D only if** a pose needs a hand-keyed clip (faint, celebration). Reasons: the deform numbers then live in `game/data/` like the springs (one source per fact), there is no Polygon2D editor to fight (F2), and every pose reuses the same shader with its own weight map. The weights can be a small greyscale texture per pose (channels: tail, fin, cheeks, eyes), sampled in `vertex()`. Godot's docs I opened do not cover texture reads in `vertex()` for canvas items, so verify it in the test, or fall back to per-vertex colours on a Polygon2D.
- **Mesh density:** about 12 x 12 to 16 x 16 cells per pose (a pose texture is about 400 px; cells of 25-35 px), with extra rows around the tail curl. That is a few hundred triangles per character, well within budget (from general knowledge, not checked; measure in Perfetto).
- **What deforms on each Puff pose:** body (squash, breath, bulge), tail curl (swish, lagging the body by 60-100 ms), side fin (flutter, ±8-12°, about 4-10 Hz with swim), cheeks (bulge with `puff`), eyes (a little jiggle on impacts; the pupils are painted in, so no gaze). Effects painted into a pose (motion lines, sparkles, flames, the boost cloud) are masked out of the deform or kept rigid.
- **Limits:** deformation cannot change shape class. The small fish cannot become the spiky ball, and the spikes cannot grow out. Size changes stay as swaps (recommendation 4), or become the optional AI transition (recommendation 5).
- **Cut parts later, only if needed.** If the fin must swing far, cut it with `cut_poses.py`, keep the original pixels everywhere visible, and fill the hidden plug under it from a GPT mask edit. Then composite: the AI pixels go only where the fin covered them, and the developer approves them (F12; this is new art, so ask).

---

## 2. AI-generated frames (image-to-video, in-betweening, sprite tools)

| # | Claim | Conf. | Source (date) | Supporting quote |
|---|---|---|---|---|
| F17 | Generative cel-animation tools still flicker and drift off model; model sheets act as loose hints. | high (survey of many studies, plus F18-F19 agree) | [Generative AI for Cel-Animation: A Survey, arXiv v4, 2025-10-08](https://arxiv.org/html/2501.06250v4) | "caused flickering and off-model artifacts"; "faces drift off model and hues wander across cuts"; "residual face warping and hair-strand drift". |
| F18 | Kling's own guide: drift is identity loss that builds up across frames; steady motions are the most stable. | medium (vendor's own) | [Kling blog: drift in AI video](https://kling.ai/blog/fix-ai-video-drift-consistency-guide) (undated) | "a fundamental loss of consistency where the AI forgets the subject's traits between frames"; "steady movements yield the most stable results". |
| F19 | ToonCrafter (2024, background): cartoon outlines and high-contrast areas suffer detail loss and flicker in compressed latents; it ran at 512 x 320, 16 frames. ToonComposer (Aug 2025, ICLR 2026) adds sketch-guided in-betweening plus colourisation from one coloured reference. | medium | [ToonCrafter, arXiv 2405.17933](https://arxiv.org/html/2405.17933v1); [ToonComposer, arXiv 2508.10881](https://arxiv.org/abs/2508.10881) | ToonCrafter: "significant loss of details and intolerable quality degradation including flickering and distortion artifacts". ToonComposer: "Requiring as few as a single sketch and a colored reference frame". |
| F20 | Veo 3.1 takes a first and a last frame (4, 6 or 8 s; 720p, 1080p, 4k), so the same image at both ends gives a closed loop. | high (official docs) | [Google Cloud: Veo first and last frames](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/video/generate-videos-from-first-and-last-frames) | "The accepted values are 4, 6, or 8."; supported: "veo-3.1-generate-001", "veo-3.1-fast-generate-001". |
| F21 | Practitioner pipelines (2025-26): pose image, then a Kling clip on a solid green background, then ffmpeg frame extraction at 8-12 fps with a chroma key, with a prompt to return to the starting pose for loops. | medium (open-source tool READMEs) | [TamerinTECH Kling skill](https://github.com/TamerinTECH/claude-skill-klingai-animation); [sprite-animation-ai](https://github.com/pablomrealini/sprite-animation-ai) | "Always mention 'solid green background'"; presets 12 fps and 8 fps; prompts ask the "animation to return to starting pose". The first also notes that Higgsfield CLI calls "bill credits anyway" despite an "unlimited" listing. |
| F22 | Commercial use: Higgsfield claims no ownership and allows commercial use on any plan (paid plans remove watermarks); Kling's paid terms (2026-04-21) allow commercial use. | high (both vendors' own pages) | [Higgsfield help centre](https://higgsfield.ai/creator-hub/help-center/account-and-privacy/who-owns-my-generations-and-can-i-use-them-commercially) (undated); [Kling paid service terms, 2026-04-21](https://kling.ai/document-api/guides/protocols/paid-service.md) | Higgsfield: "Higgsfield does not claim ownership of your inputs or outputs"; you may not "use outputs to train, fine-tune, or improve any AI or machine-learning model". Kling 6.4: "use of the AI-generated content for commercial purposes is not restricted." |

**Verdict for Puff (mine):**
- It **breaks the art rule**: every generated frame is a re-render of the painting, including its marker texture, so it is new art, not the approved pixels. The sources say the marker texture will boil and the face will drift (F17-F19). Sprite-sheet tools such as PixelLab, Ludo.ai, Scenario and Layer AI were not checked this session. PixelLab targets pixel art, which is not our look (general knowledge, not checked).
- **Cost in memory:** a 400 x 400 RGBA frame is 640 KB uncompressed, so a 24-frame loop is about 15 MB per pose, and 11 Puff poses would be about 170 MB (my arithmetic). Deformation adds no textures.
- **Matting:** a green or cream background and a chroma key leave fringes on soft marker edges. `cut_poses.py`'s un-mixing from the paper colour is better and can be reused, as long as the background stays flat.
- **The one place it may earn its keep:** a 0.3-0.5 s puff-up or deflate transition (small to half to full) from first and last frames (F20), played at 12-15 fps under the squash pop. It still needs the developer's sign-off as new art.

---

## 3. What makes it feel good (shipped practice)

| # | Claim | Conf. | Source (date) | Supporting quote |
|---|---|---|---|---|
| F14 | Responsive control beats fidelity, and the player must be able to change their mind mid-move. | medium (practitioner, undated) | [Joakim Hagdahl, realtime animation tips: tactile response](https://sites.google.com/view/realtime-animation-tips/tutorials/animation-tactile-response) | "Action game developers know the need for responsive controls and will sacrifice fidelity for greater responsiveness." "The player wants control and needs to be able to change their mind during movement." |
| F15 | Read input before the animation update to avoid a one-frame lag; give the attacker and the target different hit-stop times. | medium (lecture report, Unreal Fest Tokyo 2026) | [GameBusiness.jp, 2026-11-27](https://www.gamebusiness.jp/article/2026/11/27/28893.html) (Japanese; summary translated) | Input in Player Tick, not Character Tick, prevents a one-frame delay; separate hit-stop values for attacker and receiver. |
| F16 | Hide a sprite change inside a bounce, and give attached parts their own lagging motion (overlap). | medium (practitioner, 2016, background) | [Game Developer: juicy animations with Spine basics, Carlos Cavalcante, 2016-10-31](https://gamedeveloper.com/design/tips-to-create-funny-and-juicy-character-animations-with-spine-basics) | "adding a bounce effect (scaling the sprite back and forth) to the animation during the key frames where the sprite changes"; "the helmet has a completely independent movement". |
| (prior) | Long blends feel unresponsive; few strong poses plus a smear beat many in-betweens; no anticipation on the player's own action. | medium | see "Pose swaps without flicker" in `character-animation.md` (Bye Sweet Carole, 12 principles, 5 tips) | |

**Not found:** a first-hand source on Cuphead's, Hollow Knight's or Jetpack Joyride's in-game mix of frames and deformation for this question (the Hollow Knight search turned up only general interviews), and any hit-stop length in ms from a primary source. Hollow Knight is hand-drawn frame-by-frame (search snippets only).

**What this means for Puff (mine):** responsiveness comes from the input driving the mesh on the same frame (F14, F15). Life comes from secondary motion that lags the body (tail and fin, F16) and never stops. Impact comes from a short hit-stop plus a squash on bonk, hurt and Mega. Pose changes go under a bounce (F16) and stay rare.

---

## 4. Pipeline and the one-day test

### Pipeline (mine)

1. `cut_poses.py` stays the source of the pixels (unchanged).
2. Add a tool, `art/cast_raster/weights.py` or a GDScript editor tool, that writes a weight map per pose next to `poses.json`: region masks (tail, fin, cheeks, eyes, rigid FX) derived from the pose's alpha and the measured pivot and radius, with hand-placed circles per pose kept in a JSON (data, not drawing). These are animation data, not art.
3. In `game/scenes/fx/`, a shared `DeformMesh` node: builds a grid mesh for a texture, applies one `deform.gdshader` (uniforms: squash, bulge, wave phase and amplitude, tail and fin angle and phase, hit jiggle), and reads its numbers from `puff_rig.json`. It drives the uniforms from the existing springs and phase accumulators (R3, R6), so it reuses `puff_motion.gd`'s values.
4. `PuffRig` keeps the pose swap for changes of kind only (P1), with no cross-fade and the swap at the peak of the squash (P5); swim up, drift and gulp become deform parameters on the current stage's pose.
5. The other cast reuse `DeformMesh` with their own weight maps (Blitz: tail and sail; Crab: claws and eyes; Chef: moustache and hat).

### The one-day test

The same 1-second swim loop of `puff/small`, three ways, side by side in one debug scene at 1x and 3x, then on the Redmi:
- **A (today):** the Sprite2D with the current springs and swaps.
- **B (deform):** `puff/small` on a 16 x 16 grid with the vertex shader: a body wave, a lagging tail, a fin flutter and breath, at 60 fps. Effort about 4-6 hours.
- **C (AI):** in Higgsfield, `puff/small` as the first and last frame, prompt "pufferfish swims in place, tail and fin move, body still, flat cream background, static camera", 4 s, then frames at 12 fps matted with `cut_poses.py`'s paper un-mixing. Pick the best 1 s and loop it. Effort about 2-3 hours plus credits; record which model and the credit cost.

Measure, and write the numbers down:
1. **Pixel check:** the rest frame of B diffed against the approved cut (target identical, or within 1 level). C's frames against the cut: mean colour difference and a 100% crop of the marker texture.
2. **Boiling:** step C frame by frame; note where the outline or texture changes with no motion. Check B's tail and fin edges for visible stretching at the largest amplitude.
3. **Loop seam:** play 10 loops of each; note any visible jump.
4. **Feel:** the developer plays B against A with swim on and off and says which feels like one continuous fish.
5. **Cost:** frame time and draw calls in Perfetto on the Redmi for B, and texture memory for C.

**Decision rule (mine):** if B keeps the art and feels continuous, build the pipeline above. C goes forward only for the puff-up transition, and only if it passes the pixel and boiling checks and the developer approves the frames as art.

---

## Disagreements and gaps

- **"Pixel-identical" while moving:** no method keeps exact pixels mid-motion. Deformation resamples them, as today's scale and rotation already do; AI frames replace them. I treat "identical at rest, resampled only by our own transforms" as meeting the rule. The developer should confirm that reading.
- **Godot 4.7 support:** spine-godot (4.4.1 named), GDCubism (4.3+, mobile experimental) and godot-rive (alpha, macOS) were not checked on 4.7 or Android here. Godot's own 2D skeleton page says it is not yet updated for 4.7.
- **Vertex-shader texture reads on canvas items** were not confirmed in a doc. Test them, or use Polygon2D vertex colours instead.
- **Higgsfield:** I did not check which video models its account offers today, or their prices. The Kling "start/end frame" claim comes from search snippets; Veo 3.1's is from Google's docs.
- **Not checked:** PixelLab, Ludo.ai, Scenario, Layer AI, Cascadeur 2D, DragonBones' maintenance state, primary sources for Cuphead, Hollow Knight, Ori, Alto's or Jetpack Joyride animation, and hit-stop numbers.
- **Failed or partial sources:** AUTOMATON's Emberstoria page came back truncated (read through its wp-json feed instead), as did the Platina Lab page (not read). The GD-Rive asset page turned out to be an unrelated dialogue engine. The Spine purchase prices are undated sale prices.

## Sources

- https://docs.godotengine.org/en/4.7/tutorials/animation/2d_skeletons.html
- https://forum.godotengine.org/t/polygon2d-skeleton-deformation-some-tips-tricks/46379
- https://docs.godotengine.org/en/4.6/tutorials/shaders/shader_reference/canvas_item_shader.html
- https://esotericsoftware.com/spine-purchase
- https://raw.githubusercontent.com/EsotericSoftware/spine-runtimes/master/LICENSE
- https://esotericsoftware.com/spine-godot
- https://us.esotericsoftware.com/blog/Spine-4.2-The-physics-revolution
- https://mizunagikb.github.io/gd_cubism/gd_cubism/0.9/en/index.html
- https://www.live2d.com/en/sdk/license/
- https://rive.app/rive-vs-spine
- https://github.com/kibble-cabal/godot-rive
- https://automaton-media.com/en/interviews/square-enixs-emberstoria-pushes-live2d-animation-to-its-limits-to-achieve-a-hand-drawn-feel-3d-models-cant-replicate/
- https://www.gamedeveloper.com/audio/road-to-the-igf-red-hook-studios-i-darkest-dungeon-i-
- https://www.gamedeveloper.com/programming/finding-a-suitable-toolchain-for-animating-blightbound-s-2d-characters
- https://developers.openai.com/api/docs/guides/image-generation
- https://arxiv.org/html/2501.06250v4
- https://kling.ai/blog/fix-ai-video-drift-consistency-guide
- https://arxiv.org/html/2405.17933v1
- https://arxiv.org/abs/2508.10881
- https://docs.cloud.google.com/vertex-ai/generative-ai/docs/video/generate-videos-from-first-and-last-frames
- https://github.com/TamerinTECH/claude-skill-klingai-animation
- https://github.com/pablomrealini/sprite-animation-ai
- https://higgsfield.ai/creator-hub/help-center/account-and-privacy/who-owns-my-generations-and-can-i-use-them-commercially
- https://kling.ai/document-api/guides/protocols/paid-service.md
- https://sites.google.com/view/realtime-animation-tips/tutorials/animation-tactile-response
- https://www.gamebusiness.jp/article/2026/11/27/28893.html
- https://gamedeveloper.com/design/tips-to-create-funny-and-juicy-character-animations-with-spine-basics
