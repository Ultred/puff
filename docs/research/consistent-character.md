# A consistent, alive Puff: 3D from AI, rendered painted in the 2D game

> Decided against (2026-12-05, DECISION-LOG): Puff and the cast stay painted 2D; kept as background research.

Researched 2026-12-05. Question: what technique gives one developer plus AI agents a **consistent**, clean, alive, animated Puff with a painted 2D look, in Godot 4.7 (Compatibility renderer, Android mid-range, the Redmi)? The developer has decided to stop making Puff's frames in ChatGPT and to make the moving Puff a **3D model**. So the 3D path comes first, written as steps.

How to read this file. **Findings** (table F1-F30) come from pages opened on 2026-12-05, each with its date and a supporting line. **(mine)** marks my own conclusions, numbers and plans. **(general knowledge, not checked)** marks background I did not verify this session. Confidence: high = primary source or two independent ones; medium = one good first-hand source; low = secondary, vendor-written about a rival, old, or snippet-only. This file builds on `character-animation.md` (rules R1-R14), `animation-feel.md` (the 2D mesh-deform path) and `character-design.md` (ChatGPT consistency T1-T8) and does not repeat them.

---

## Recommendation (first)

1. **Build Puff as one real-time 3D model drawn into the 2D game, with its colour taken from the approved ChatGPT art.** Geometry comes from an AI image-to-3D service (a cloud one: nothing in this class runs on the RX 6600, F5-F7). Rigging, shape keys and UVs are done by Blender Python scripts that an agent can write and run. The model's own AI texture is replaced by the approved ChatGPT side view, projected onto the mesh. Godot then draws it toon or unshaded, with a dark-brown inverted-hull outline and a paper overlay. It is consistent by construction: one mesh, one texture, every size and state. **(mine; the parts are high-confidence, the look on Puff is unproven until the test)**
2. **Service: try Tripo and Meshy side by side on the same 4 ChatGPT views, then keep one.** Tripo has a fish rig type ("aquatic") and quad output, and its auto-rig check is free (F9-F11). Meshy's auto-rig covers only bipeds and quadrupeds (F13), but it has low-poly "Smart Topology" and a "Remove Lighting" texture option (F14, F15). Both need a **paid plan** for commercial use without attribution, or with any at all (F12, F16). Each test costs a few dollars. Rodin's API needs its $120/month Business plan (F17). TRELLIS.2 and Hunyuan3D 2.1 are open but need NVIDIA cards with 24-29 GB of memory (F5, F6).
3. **Don't rely on AI auto-rigging or AI motion for Puff.** He is a ball whose size changes continuously. The puff-up is **shape keys** (small, half, full), the spikes are a second mesh with a "spikes out" key, and there are 6-8 bones (tail chain, fins). Godot imports all of this from glTF (F20). Motion stays code-driven from the model's values, as `character-animation.md` R1-R14 already specify. Eyes and mouth stay **2D painted decals**, swapped by UV from the ChatGPT face sheets, so the face keeps the painted look and its consistency rules (T4, T5). **(mine)**
4. **Draw it in the 2D game through one SubViewport** (own World3D, transparent background, orthographic camera) shown on a Sprite2D. Godot names "3D characters or objects in World2D" as this feature's use (F21). This keeps the 2D game, the core and the HUD unchanged. Use no normal maps: on the Compatibility renderer, shape keys plus normal maps shade wrongly (F24).
5. **Know what 3D will not give.** The wobbly, varying marker line and the paper grain of `STYLE-ANCHOR.png` are 2D qualities. A projected texture keeps the brushwork on the body. A shader outline is even, unless its width is varied on purpose (F26). The test must therefore include a side-by-side with the anchor at a 100% crop on the Redmi. If it fails, there are two fallbacks: (a) pre-render the same rig to sprites in Blender, where offline line tools are richer (option 2), or (b) the 2D mesh-deform of one drawing, which also solves consistency (option 3, `animation-feel.md`). **(mine)**
6. **Rules to change first** (the developer's call; I edited nothing else): see "What in our rules would have to change". In short, the character becomes a re-rendered 3D model, no longer cut-out pixels. An AI 3D service, not ChatGPT, makes its geometry. Agents write Blender scripts that build rig and shape-key geometry.
7. **Prove it in 1-2 weeks** (the test plan at the end): Puff going small, then half, then full puff-up, plus a blink, in the real game on the PC and the Redmi, with pass/fail numbers.

---

## How to create our character with AI (step by step)

Everything below is a **proposal (mine)**. Each step cites the finding it rests on. "Dev" marks a step that needs the developer (a sign-up, payment, approval). "Agent" marks a step an agent can do from this PC.

### Step 0. Accounts and keys (Dev, half an hour)
- Sign up to **Tripo** and **Meshy**. For the test, one month on the cheapest paid plan of each is enough. Free plans don't allow our use: Tripo's free models are public and non-commercial; Meshy's free plan gives CC BY 4.0 (attribution required) and limits downloads (F12, F16). Prices in December 2026: Meshy Pro and Tripo Pro are about $20 a month each (F16, from a vendor's comparison; check at checkout). API access: Meshy from Pro (F12); Tripo sells API calls separately (auto-rig "$0.25", animation "$0.10", F10).
- Put any API keys in `.secrets/` (git-ignored, per `CLAUDE.md`). The web apps are enough for the test, so keys are optional.
- Install **Blender** (4.x or 5.x LTS) if it isn't there. Godot imports `.blend` files directly when Blender is installed (F20). Install nothing else.

### Step 1. Make the 3D input views in ChatGPT (Dev + Agent, half a day)
- Image-to-3D works best from one clear subject on a plain background at 512 px or larger. Multi-view input ("front, side, back, and three-quarter") cuts guessing at the back and sides (F14).
- In the "Create Character Sheet" chat, starting from `@puff-ref` (T1), ask for **one image**: a turnaround of **half Puff** (round, spikes folded), showing side, front, back and three-quarter at the same scale and height line, on flat white (T4's turnaround skeleton in `character-design.md`). Half Puff goes first because the other sizes come from it by shape keys (Step 4). Ask for a **neutral face with the eyes open and the mouth closed**, because the face is added later as decals.
- Check it against the approved half pose with T6 (overlay at 50%). Cut each view with the existing cutter (alpha only).

### Step 2. Generate the mesh (Dev clicks, or Agent through the API; about an hour and a few dollars)
- **Tripo:** multi-view image to 3D, quad topology if offered (F18 lists "quad mesh output" for Tripo 3.1). Then run the free **rig check** (F11): if it answers `aquatic`, keep the rig as a reference skeleton (F9, F10).
- **Meshy:** Multi-image to 3D on Meshy 7.1 with up to 4 views. Then run **Smart Topology** at about 8,000-15,000 polygons, triangles only (F14). Run texturing with **Remove Lighting** on, so no painted shadow is baked in (F15). Cost: 30 credits textured, remesh 5 (F12a).
- Export **GLB** from both. Judge **only the shape**: the silhouette against the approved side view at the same scale, the curled tail, the single buck tooth (or no tooth: it can be a decal), the fin shapes. The AI texture is thrown away in Step 3 anyway.
- Pick one service and cancel the other. **(mine)**

### Step 3. Clean the mesh and give it our paint (Agent, by Blender script; 1-2 days)
Blender runs headless with `blender --background --python script.py` (general knowledge, not checked: the Blender manual returned 403). An agent can write and run these scripts. They edit geometry and UVs; they never paint.
1. Import the GLB, scale to a fixed size, centre the pivot on the body centre (P6 in `character-animation.md`), face +X (side view toward the camera).
2. Mirror-symmetrise (a fish is symmetric) and decimate to a target of about **5,000-10,000 triangles** (mine; Meshy's Smart Topology range is 100-30,000, F14). Delete the eyes and mouth if the AI modelled them; they become decals.
3. **Project the approved ChatGPT side view** onto the mesh from an orthographic camera matching the side view, then bake it into a UV texture (a 2048 px map is enough for a ≥350 px Puff, mine). The side the player sees is therefore the approved pixels, with the brushwork and paper grain intact. Mirror it to the far side. Fill the top, belly and rims from the front and back views, or by stretching the edge colours. These are seen only at angles and during the puff.
4. Keep the outline **out of the texture**: paint over the projected outline band with the fill colour, or cut it away at the silhouette, so the shader outline doesn't double it (mine).

### Step 4. Puff-up, spikes, fins, tail, blink, mouth (Agent, by Blender script; 1-2 days)
- **Shape keys on the body** (Blender's name; glTF calls them morph targets, Godot calls them blend shapes): the basis is **half** (round). Key `small` pulls it into the slim torpedo. Key `full` pushes it into the bigger ball. The model's size `a` drives them (0 = small, 1 = full). Use two keys, not one, so the stages keep their own shapes (CHARACTERS.md: "three body stages that must read apart"). **(mine)**
- **Spikes:** a second mesh of 10-14 long cones (few and countable, `character-design.md` Puff notes), with one shape key `out` that goes from lying flat against the body to standing out. It is driven by `a` with spring lag (the 80-120 ms in R-table "Puff-in"). The spikes' texture is a strip cut from the approved full-Puff art.
- **Bones** (6-8, mine): root, body, tail 1-3, the near and far pectoral fins, the dorsal fin. The tail and fins follow the springs and phase accumulators in R3 and R6. Godot can also drive the blend-shape and bone values every frame from code, so the motion rules stay where they are.
- **Eyes and mouth as 2D decals:** small quads parented to the head bone, each using an **atlas cut from ChatGPT face sheets** (T4, T5: blink row, mouth row, made as edits of the approved base). They swap frames by UV offset, under a blink or squash cover (R9). This keeps the painted face exactly as approved, and the face-swap rules unchanged. A modelled eyelid shape key is the alternative; it is cleaner to animate, but its texture would have to be projected too. **(mine)**
- Glow, sweat and stars stay 2D effects in Godot, drawn over the SubViewport.

### Step 5. Export to Godot (Agent; an hour)
- Export glTF 2.0 (`.glb`) with **Data > Armature > Export Deformation Bones Only = Enabled**. Godot's docs say this is needed for blend shapes, and that exporting non-deforming bones "will lead to incorrect shading" (F20). Alternatively, drop the `.blend` in the project and let Godot call Blender (F20).
- Put it in `game/assets/` (built, never hand-edited, per `CLAUDE.md`). The scripts go in `art/` or `tools/` as the architecture doc decides.

### Step 6. Make it look painted in Godot (Agent; 1-2 days)
- **Material:** start with **Unshaded** ("the Albedo color is output directly", F22). The projected painting then shows exactly as painted, with no 3D lighting. If it looks flat while puffing, switch to **Diffuse Toon** ("a hard cut for lighting", F22) with a warm shadow tint, and keep specular off (no gloss; STYLE.md "what breaks it").
- **Outline:** an inverted hull. Godot's own recipe: "Add a second material pass, make it black and unshaded, reverse culling (Cull Front), and add some grow" (F22). Make it **dark brown, never black** (STYLE.md). Vary its width along the body with a vertex colour or a noise texture, so it reads as a marker line rather than a vector line. Guilty Gear Xrd is the precedent for hand-controlled line width in 3D (F26, low). A free MIT pack has an inverted-hull outline with a constant on-screen width, and a paper-finish shader that runs on Compatibility (F25). Read its code for the ideas, and copy it only if the licence is logged in `art/CREDITS.md`.
- **Paper grain:** a screen-space paper overlay on Puff's Sprite2D. F25's is "One screen read per pixel, so it's cheap." Or multiply in a paper texture in the material. Match the grain scale to the anchor at a 100% crop.
- **No normal maps** (F24).

### Step 7. Put 3D Puff in the 2D game (Agent; a day)
- `PuffView` (2D) holds a **SubViewport** with `own_world_3d` on, `transparent_bg` on, and a Camera3D in orthographic projection. A Sprite2D shows its ViewportTexture (F21). Size the viewport to Puff's largest on-screen box at 3x (about 400-512 px square, mine) and enable 3D only in this viewport. Leave the update mode at its default, which renders when the texture is drawn (F21).
- The rig script reads the model's smoothed values (R1) and sets the blend shapes, bones, spike key and decal frames. Squash and stretch stay on the 2D Sprite2D's `Squash` root, as now (R8, R12), or move to the 3D root. Pick one owner.
- **Measure on the Redmi** with Godot's Perfetto trace (`character-animation.md` F22). I found no published frame-time figure for one SubViewport with a skinned, shape-keyed mesh on a mid-range Android phone (gap). Budget guess (mine): fewer than 20 draw calls and 2 ms of GPU time for Puff.

### Step 8. Review (Dev)
- Compare it side by side with `STYLE-ANCHOR.png` and the approved Puff poses at a 100% crop on the Redmi. Run the greyscale and silhouette checks (`character-design.md` section 3). Do the pop test in chaos mode (R14).
- The developer signs off the look. That is the "art and sound sign-offs" decision right in `CLAUDE.md`.

---

## The options compared

Scores and verdicts are mine; the facts behind them are in the findings.

| | 1. Real-time 3D in the 2D game | 2. 3D pre-rendered to sprites | 3. 2D rig/deform from one drawing | 4. AI frames (video, LoRA, ChatGPT refs) |
|---|---|---|---|---|
| Consistency | **By construction**: one mesh, one texture | **By construction** | **By construction**: one drawing (or a few poses) | **Poor**: every frame is re-rendered and drifts (`animation-feel.md` F17-F19; `character-design.md` F5, F8) |
| How painted it can look | Body brushwork kept by projection; line and grain from shaders; **the wobbly marker line is the risk** | Better: offline line tools (Freestyle, Grease Pencil Line Art, compositor lines with noise; F27, low) and any render time; but frames are baked | **Best**: the approved pixels themselves | Varies; texture "boils" between frames |
| How alive | **Most**: continuous size, turns, real squash, spikes that grow, all from code | Limited by the frames rendered; continuous size needs many size steps | Good: squash, wave, tail and fin by deform; size change needs a swap (`animation-feel.md`) | Fluid within a clip, but clips can't follow the model's values |
| Time to the first result | 1-2 weeks (test plan) | Same model, plus a render-and-pack tool | 1 day test, 1-1.5 weeks for Puff (`animation-feel.md`) | Hours per clip, forever |
| Money | Tripo or Meshy about $20 a month for a month or two (F16); Blender free | Same | Free | Credits per clip |
| Godot 4.7 support | Native glTF, blend shapes, skeletons, SubViewport (F20, F21) | Plain sprites | Polygon2D or a vertex shader (fiddly editor, `animation-feel.md` F2) | Plain sprites |
| Phone cost | One extra viewport and a small mesh (unmeasured, gap) | Texture memory: a 400 px frame is 640 KB (`animation-feel.md`) × frames × sizes | Small | Large texture memory |
| Solo-dev risk | Medium: the look may not reach the anchor; Blender scripting is new to the project | Medium: many frames, a packing tool, the continuous-size problem | Low-medium: the rubber sheet can't change shape class | High: drift, and it breaks the art rule |
| Fit with "art from ChatGPT" | Texture and face from ChatGPT; **geometry from an AI 3D tool** (rule change) | Same | Fits as it stands | Breaks it (new pixels each frame) |

**Shipped precedent.**
- **Dead Cells** made its 2D sprites from simple 3D models rendered small with a toon shader. The artist did this "without having to hand draw each and every retake". He also says "the disappointing level of details is and always will be an issue" (F28, 2018, background).
- **Guilty Gear Xrd** built a 2D look out of 3D. It used designer-controlled cel shading, avoided normal maps, used stepped "limited animation", and gave each character its own lights (F26, snippet-level, 2015 background). It shows that a 3D model can pass for 2D only with deliberate control, and that this takes work.
- I did not open sources for Hi-Fi Rush, Pikuniku, A Short Hike, Paper Mario or Ori this session, so nothing here rests on them.

**Option 3 detail: AI layer splitting.** Qwen-Image-Layered (Apache-2.0, released 2025-12-17) splits one image into a variable number of RGBA layers, recursively (F29). Its card says "640 is recommended" for resolution. It is a 20B-parameter model, so it won't run on an 8 GB AMD card (F7; mine). The layers it returns are partly repainted (the hidden areas are invented), so this is new art and needs a sign-off. It is useful for roughing out a cut-out, not for keeping the approved pixels (mine; `animation-feel.md` F12 says the same of GPT mask edits).

**Option 4 detail.** Everything in `animation-feel.md` section 2 and `character-design.md` T1-T8 still holds. Image-to-video frames drift and boil, and ChatGPT's saved `@name` references help keep the *design* on-model across prompts but don't make frames identical. LoRA-trained character models were not researched this session. They need a local GPU or a paid service, and they re-render every frame, which is the problem being solved.

---

## Findings

| # | Claim | Conf. | Source (date) | Supporting quote |
|---|---|---|---|---|
| F1 | TRELLIS.2 is open (MIT) image-to-3D with PBR textures, from Dec 2025 | high | [microsoft/TRELLIS.2 README](https://github.com/microsoft/TRELLIS.2) (paper arXiv 2512.14692) | "a state-of-the-art large 3D generative model (4B parameters) designed for high-fidelity image-to-3D generation"; "MIT License" |
| F2 | Hunyuan3D 2.1 (2025-06-13) is open, but its licence does not apply in the EU, UK or South Korea; over 1M MAU needs a Tencent licence; Tencent claims no rights in outputs | high | [Hunyuan3D-2.1 LICENSE](https://huggingface.co/tencent/Hunyuan3D-2.1/blob/main/LICENSE) | "THIS LICENSE AGREEMENT DOES NOT APPLY IN THE EUROPEAN UNION, UNITED KINGDOM AND SOUTH KOREA"; "greater than 1 million monthly active users ... You must request a license"; "Tencent claims no rights in Outputs You generate." |
| F3 | Hunyuan3D 2.1's textures aim at photoreal PBR, not paint | medium | [Hunyuan3D-2.1 GitHub](https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1) | "physics-grounded material simulation to generate textures with photorealistic light interaction (e.g., metallic reflections, subsurface scattering)" |
| F5 | TRELLIS.2 needs a 24 GB NVIDIA GPU and is tested on Linux only | high | TRELLIS.2 README (as F1) | "An NVIDIA GPU with at least 24GB of memory is necessary"; "The code is currently tested only on Linux" |
| F6 | Hunyuan3D 2.1 needs 10 GB for shape and 29 GB for shape plus texture; tested with CUDA 12.4 PyTorch | high | Hunyuan3D-2.1 GitHub (as F3) | "It takes 10 GB VRAM for shape generation, 21GB for texture generation and 29GB for shape and texture generation in total."; "PyTorch 2.5.1+cu124" |
| F7 | AMD's HIP SDK for Windows does not support the RX 6600 | high | [AMD ROCm/HIP SDK Windows system requirements](https://rocm.docs.amd.com/projects/install-on-windows/en/latest/reference/system-requirements.html) (HIP SDK 7.2.0 era) | "AMD Radeon RX 6600 / RDNA2 / gfx1032 / ❌"; "The current HIP SDK release does not support this hardware." |
| F8 | So no open image-to-3D model above runs on this PC; use a cloud service | high (mine, from F5-F7) | | |
| F9 | Tripo's auto-rig has a fish type, `aquatic`, on its non-humanoid model; outputs GLB or FBX | high (vendor docs) | [Tripo API: Auto Rigging](https://developers.tripo3d.com/en/docs/animations-rig.md) | "aquatic — fish / aquatic"; "v2.5-20260210 — non-humanoid creatures (quadruped, hexapod, octopod, serpentine, aquatic, avian)"; "glb — binary glTF ... fbx" ; example "credits_consumed": 25.00 |
| F10 | Tripo API prices auto-rig and animation per call | medium (vendor home page, undated) | [Tripo developers](https://developers.tripo3d.ai/) | "Auto Rig $0.25"; "Animation $0.10/ animation"; "Auto-rig various types and apply 100+ preset motions" |
| F11 | Tripo's riggability check is free and recommends a rig type | high (vendor docs) | [Tripo API: Riggability Check](https://developers.tripo3d.com/en/docs/animations-rig-check.md) | returns whether "the model is riggable" and a "recommended rig type"; example credits consumed 0.00 |
| F12 | Meshy: free plan 100 credits a month, CC BY 4.0; paid plans own the assets; API & MCP from Pro | high (vendor page; prices shown in PHP for our region) | [Meshy pricing](https://www.meshy.ai/pricing) (opened 2026-12-05) | "you own the assets created through our platform"; "If you are on a free plan, we grant you a CC BY 4.0 license instead."; "up to 10 assets"; "API & MCP" at Pro |
| F12a | Meshy API costs: image-to-3D textured 30 credits (meshy-7.1), remesh 5, retexture 10, auto-rig 5, animation 3 per action | high (vendor docs) | [Meshy API pricing](https://docs.meshy.ai/en/api/pricing) | "Mesh only: 20 ... Mesh with 2K textures: 30"; "Remesh: 5"; "Automatic rigging: 5 per request"; "3 per action" |
| F13 | Meshy's auto-rig is for bipeds and four-legged animals only; it needs a textured model, face toward +Z, at most 380,000 triangles | high (vendor docs) | [Meshy API: Rigging](https://docs.meshy.ai/en/api/rigging) | "Rigging works well with standard humanoid (bipedal) characters ... and with four-legged animals."; "Untextured meshes" not suitable; "at most 380,000 triangles" |
| F14 | Meshy image-to-3D: plain background, ≥512 px; up to 4 views; "Smart Topology" is game-ready, triangles only, 100-30,000 polygons | high (vendor docs) | [Meshy docs: Image to 3D](https://docs.meshy.ai/en/webapp/image-to-3d) | "A clear subject on a simple background, at 512 × 512 pixels or larger, gives the best result."; "front, side, back, and three-quarter views"; "Smart Topology output is triangles only"; "100-30,000 polygons (default 15,000)" |
| F15 | Meshy's texturing has "Remove Lighting" to strip baked highlights and shadows | medium (vendor docs, from search summary of docs.meshy.ai AI Texturing; page not opened) | [Meshy docs: AI Texturing](https://docs.meshy.ai/en/webapp/guides/3d-model/ai-texturing) | summary: optional "Remove Lighting" with Meshy 6 to "remove highlights and shadows from the base color" |
| F16 | Prices (checked 1 Nov 2026 by a competing vendor): Meshy Pro $20/mo; Tripo Pro $20/mo (yearly), free = "Public, non-commercial models only"; Rodin Creator $30/mo, free "Preview only"; Hunyuan3D API $15 per 1,000 credits | low-medium (a rival vendor, 3D AI Studio, wrote it; Meshy's and Rodin's own pages agree where I checked) | [3D AI Studio price comparison](https://www.3daistudio.com/3d-generator-ai-comparison-alternatives-guide/ai-3d-generator-pricing-compared) | "Public, non-commercial models only" (Tripo free); "100 credits a month, downloads restricted" (Meshy free) |
| F17 | Hyper3D Rodin: Creator $30/mo; API, quad mesh and high-poly only on Business ($120/mo) | high (vendor page) | [Hyper3D pricing](https://hyper3d.ai/pricing) | "Full API access" and "High-resolution textures and High-Poly Quads" listed under Business ($120/mo) |
| F18 | A multi-model host's guide (Oct 2026): TRELLIS best for stylised designs; Tripo 3.1 and Rodin Gen-2 for clean, quad, rig-ready topology; Hunyuan 3D Part for separate part meshes | medium (Scenario hosts all of them; not first-hand tests) | [Scenario: Comparing generative 3D models](https://help.scenario.com/en/articles/comparing-generative-3d-models/) ("Last updated 24 days ago") | Tripo 3.1: "PBR materials, adjustable geometry density, and quad mesh output"; Rodin Gen-2: "quad-based meshes"; Hunyuan 3D Part: "Generates separate meshes for further editing or animation" |
| F19 | A Meshy technical artist's test (June 2026): Tripo won geometry, Meshy won textures; Tripo 13,482 faces vs Rodin 20,054; Meshy "often merges adjacent parts" | low (written by a Meshy employee; no cartoon results) | [HackerNoon, Marcus Chen, 2026-06-03](https://hackernoon.com/how-i-stress-tested-3-ai-3d-generators-on-the-same-inputs-what-the-numbers-actually-show) | "the tool with the highest face count (Rodin, 20,054) didn't win the geometry quality vote against the tool with the lowest (Tripo, 13,482)" |
| F20 | Godot 4.7 imports glTF blend shapes, skeletons and animations; blend shapes need "Export Deformation Bones Only"; `.blend` import calls Blender's glTF exporter (needs Blender 3.0+) | high (official docs) | [Godot 4.7: Available 3D formats](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html) | "your glTF export setting Data > Armature > Export Deformation Bones Only needs to be configured to Enabled"; "Exporting non-deforming bones anyway will lead to incorrect shading" |
| F21 | SubViewport is Godot's way to draw 3D in a 2D game: own World3D, transparent background, render-on-draw by default | high (official docs) | [Godot 4.7: Using Viewports](https://docs.godotengine.org/en/4.7/tutorials/rendering/viewports.html) | "This is useful when you want to instance 3D characters or objects in World2D."; "a transparent color if Transparent BG is set to true"; "re-rendering of the SubViewport happens when its ViewportTexture has been drawn in a frame" |
| F22 | StandardMaterial3D has Unshaded, Diffuse Toon and the grow outline recipe; the doc flags only SSS and particle trails as unavailable on Compatibility | high (official docs) | [Godot 4.7: StandardMaterial3D](https://docs.godotengine.org/en/4.7/tutorials/3d/standard_material_3d.html) | Unshaded: "the Albedo color is output directly"; Toon: "Provides a hard cut for lighting"; Grow: "commonly used to create cheap outlines. Add a second material pass, make it black and unshaded, reverse culling (Cull Front), and add some grow." |
| F23 | Compatibility limits that matter: 8 omni/spot lights per mesh, MSAA/SSAA only, no compute, no CompositorEffects | high (official docs) | [Godot 4.7: Renderers](https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html) | "8 per mesh. Can be increased"; antialiasing MSAA 3D and SSAA only |
| F24 | On Compatibility, shape keys plus normal maps shade wrongly (Godot 4.3, issue #61685) | medium (forum thread pointing to an open issue) | [Godot forum: Blend shapes mess up normal maps, Jan 2025](https://forum.godotengine.org/t/blend-shapes-mess-up-normal-maps/96695) | affected: Compatibility renderer, not others; linked issue "Shape keys lead to incorrect shading GLES3" |
| F25 | A free MIT Godot 4 pack (Oct 2026) has a paper-finish shader and an inverted-hull outline with constant pixel width; it runs on Compatibility, 2D and 3D | medium (author's own post; not tested by me) | [Godot forum, inkharbor, 2026-10-09](https://forum.godotengine.org/t/free-halftone-paper-finish-and-mesh-outline-shaders-for-godot-4-mit-compatibility-2d-and-3d-web-demo/145189) | "I wanted these to work in Compatibility ... and in 2D games."; paper finish: "One screen read per pixel, so it's cheap." |
| F26 | Guilty Gear Xrd: designer-controlled cel shading, avoiding normal maps, limited (stepped) animation, per-character lights | low (search summaries of the GDC 2015 talk; the two articles I opened carried no detail) | [GDC Vault: GuiltyGearXrd's Art Style](https://gdcvault.com/play/1022031/GuiltyGearXrd-s-Art-Style-The) (2015, not opened); [Game Developer video post, 2015-05-21](https://gamedeveloper.com/art/video-behind-the-scenes-of-i-guilty-gear-xrd-i-s-striking-2d-3d-art) | summary: "the team avoids relying on normal maps"; "limited animation techniques with only keyframes" |
| F27 | Blender 5.x NPR line tools exist (compositor line art with noise for organic lines; Freestyle for variable line weight) | low (search snippets only) | [aVersion_Lines (Superhive)](https://superhivemarket.com/products/aversion_lines) (not opened) | snippet: "Procedural line width can achieve temporally-stable organic lines with procedural noise" |
| F28 | Dead Cells: 3D models rendered small with a toon shader and normal maps, to avoid redrawing; fast retiming; detail loss and flicker cleanup are the costs | medium (first-hand, 2018, background) | [Game Developer: Art Design Deep Dive, Dead Cells, 2018-01-25](https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-) | "without having to hand draw each and every retake"; "we can adjust the timing of the animations dozens of times in minutes"; "the disappointing level of details is and always will be an issue in my eyes" |
| F29 | Qwen-Image-Layered splits one image into variable RGBA layers; Apache-2.0; 20B parameters; 640 px recommended | high (model card + paper) | [Hugging Face: Qwen-Image-Layered](https://huggingface.co/Qwen/Qwen-Image-Layered); [arXiv 2512.15603](https://arxiv.org/abs/2512.15603) | "decomposition can be applied recursively"; "For this version, 640 is recommended." |
| F30 | A GodotCon 2025 talk covers the Blender-to-Godot toon character pipeline (shaders, outlines, lighting), citing Guilty Gear | medium (abstract only) | [GodotCon Boston 2025: Preparing Anime-Style 3D Characters for Godot Using Blender](https://talks.godotengine.org/godotcon-us-2025/talk/RUXBCQ/) | "techniques from industry examples like Guilty Gear ... shader configuration, outlines, and lighting in Godot Engine" |

---

## What in our rules would have to change (for the developer to decide)

Quoted from `C:\puff\CLAUDE.md` and `docs/art/`. I edited none of them.
1. **"Every visual asset comes from ChatGPT"** and **"Claude never draws game art (no hand-made SVG or code-drawn art)"**. Proposed wording: Puff's *geometry* comes from an AI image-to-3D service (named) fed with approved ChatGPT views; agents may write Blender scripts that build the rig, shape keys, UVs and the texture projection, but never paint pixels; every *pixel* of colour comes from approved ChatGPT art.
2. **"The characters must look identical to the approved ChatGPT art ... poses are cut straight out ... never redrawn, re-rendered or smoothed"** (CLAUDE.md, CHARACTERS.md "each pose is cut whole"). A 3D Puff is re-rendered every frame. Proposed wording: Puff matches the approved art in a fixed side-view check at a 100% crop (the projected texture, the outline colour and weight, the paper grain), and the developer signs off the look.
3. **"One layered rig per character"** (the R rules) stay as they are, but the "rig" for Puff becomes the 3D one: blend shapes and bones take over from pose swaps, and the face-swap rules stay for the decals.
4. **`art/CREDITS.md`**: log the 3D service, plan and terms (paid plan, outputs owned), Blender (GPL; the outputs are ours, general knowledge, not checked), and any shader copied.
5. **Store and copyright notes** in `character-animation.md` (F12-F15 there) still apply. US copyright protects human-determined arrangement, not prompt output alone. Keep the Blender scripts and dated project files as the record of our own work. **(mine)**

---

## Test plan: 1-2 weeks, the smallest thing that proves it

**Goal:** in the real game, Puff goes small → half → full and back with spikes growing, and blinks, as a 3D model that looks painted. Measured on the Redmi.

| Day | Who | Do | Done when |
|---|---|---|---|
| 1 | Dev + agent | Tripo and Meshy paid month (Step 0); the half-Puff turnaround in ChatGPT (Step 1) | 4 cut views pass T6 against the approved half pose |
| 2 | Dev (web) or agent (API) | Generate in both services (Step 2); Tripo rig check | Two GLBs; a side-by-side silhouette overlay against the approved side view; one picked, with why |
| 3-4 | Agent (bpy) | Clean, mirror, decimate, project and bake the approved side art (Step 3); shape keys `small` / `full`, spikes mesh with `out`, 6-8 bones (Step 4) | A Blender file plus scripts that rebuild it from the GLB and the art in one command |
| 5 | Agent | Export (Step 5); Godot material: unshaded, brown inverted hull, paper overlay (Step 6); SubViewport in `PuffView` (Step 7) | Puff shows in the run on the PC at the right size, transparent edges clean |
| 6-7 | Agent (Opus for feel) | Drive `a`, swim, puff, blink from the model's values; eye decal blink from the ChatGPT blink row | Feel check on the PC (`--resolution 1280x720`) beside the current 2D Puff, with a "try this" list |
| 8-9 | Agent + Dev | Redmi build: Perfetto frame time and draw calls, full puff + 30 particles + Mega; 100% crop beside `STYLE-ANCHOR.png`; greyscale and silhouette checks; pop test chaos mode | Numbers written down |
| 10 | Dev | Decide | One row in `plan/DECISION-LOG.md` |

**Pass (proposals, mine):**
- **Look:** the developer says the 100% crop "feels the paint" beside the anchor.
- **Silhouette:** the three sizes read apart in black fill at play size.
- **Speed:** Puff adds no more than 2 ms of GPU time, and the run holds the frame rate the stack targets, with no hitch when the shape keys move.
- **Pop test:** no flagged frames.
- **Rebuild:** the bpy scripts rebuild the model from the GLB and the art with no hand steps, so a re-generation or a skin costs minutes.

**If it fails:**
- Look fails but speed passes: try pre-rendering the same rig to sprites with Blender line tools (option 2), for the size keys only.
- Speed fails: lower the viewport size, triangle count or update rate.
- Both fail: go back to the 2D mesh deform (`animation-feel.md`), which keeps the approved pixels and needs no new rule.

---

## Disagreements and gaps

- **Which service is better for cartoon characters is contested, and no source tested a painted cartoon fish.** Scenario's guide (a host of all the models) favours TRELLIS for stylised work and Tripo or Rodin for topology (F18). A Meshy employee's test favours Tripo for geometry and Meshy for textures (F19, conflict of interest). Aggregator and listicle pages say other things (not used). Our own A/B in Step 2 settles it, at a cost of a few dollars.
- **Tripo's own pricing and terms pages returned 403.** The free-plan "non-commercial" line comes from a rival vendor's comparison (F16) and from search summaries of Tripo's help pages (not opened). Read the terms at sign-up and copy the commercial-use line into `art/CREDITS.md`.
- **Meshy's paid-plan training policy and Tripo's** ("won't train on paid users' data", search snippet only) are unchecked.
- **Whether Tripo's 100+ preset motions include fish motions** is not stated in the docs I opened (F10). It doesn't matter much, since Puff's motion is code-driven.
- **Skinning and blend shapes on Godot's Compatibility renderer on Android:** the docs I opened don't list them as missing. The one known bug is with normal maps (F24). I found no frame-time measurement for this setup on a mid-range phone; the Redmi test is the measurement.
- **CSM (Cube):** aggregator pages say Alphabet acquired it in January 2026. Its site didn't resolve when I tried it (DNS error), so I couldn't check whether it still sells. It is left out.
- **Not opened:** the Blender manual (403), so the command line is general knowledge; Tripo's pricing page (403); the Guilty Gear GDC talk itself (F26 is snippet-level); Hi-Fi Rush, Pikuniku, A Short Hike, Paper Mario and Ori write-ups (not searched; nothing here rests on them); SAM 3D, Microsoft's Copilot 3D and Hitem3D (not checked).
- **The marker-line look in real time** is the biggest unknown. No source I found shows a real-time 3D character matching a loose, wobbly marker line like our anchor. Guilty Gear shows a clean anime line, not a marker. The test decides it.
