# Character design: skills, ChatGPT consistency, and readability for the cast

Researched 2026-12-05. Every claim below comes from a page opened this session; the date and an exact quote are given for the key ones. "Mine" marks my own conclusions. Nothing was installed. The 20 repos in `open-source-tools.md` were not looked at again.

## Recommendations (read this)

1. **Adopt one text-only skill: `character-design` from omer-metin/skills-for-antigravity** (Apache-2.0, no image API, plain Markdown). Copy it in by hand; don't use the registry installer. It is a checklist and a set of failure modes (silhouette at thumbnail size, 3-4 dominant colours, asymmetry, a test against several environments, telling the cast apart in under 2 seconds), not an image tool, so it doesn't conflict with the ChatGPT-only art rule. It is generic and assumes humanoids (head counts, arms that reach a weapon), so use it as a review list and ignore what doesn't fit fish. Install steps are below.
2. **Write our own small skill, `puff-character-art`** (mine, a proposal): the prompt blocks and the per-character checklist from this file, so every ChatGPT session uses the same wording. No public skill targets "ChatGPT in the browser + cut out, never redraw". The ones that exist call image APIs or recolour pixels (table below).
3. **Change how renders are asked for in ChatGPT** (sections T1-T8). The biggest wins: save each character as a named reference in ChatGPT (Images 2.6, Nov 2026). Make every face part as an edit of the approved neutral pose, with a "change only / keep" list. Ask for a whole sheet in one pass, never frame by frame. Check every edit against the base, because ChatGPT's edit tool sometimes repaints the whole image.
4. **Run the readability checklist (section 3) on each character before sign-off,** at the size the character appears on the Redmi, in greyscale, on the real reef background. The per-character list (section 4) names the fixes I expect: Blitz may sink into the blue water, Crab's claw asymmetry, Chef's silhouette when he is small in his boat, and Puff's details at the small stage.

### Skills checked

| Skill | Exists? (licence, dates) | What it contains | Calls an image API? | Verdict (mine) |
|---|---|---|---|---|
| **omer-metin/skills-for-antigravity → `skills/character-design`** | Yes. Repo: 247 stars, Apache-2.0, created and last pushed 2026-01-22 (GitHub API). Folder: `SKILL.md` (3,197 bytes) + `references/patterns.md` (23,929), `sharp_edges.md` (24,403), `validations.md` (15,988) | Seven principles ("3-Read Rule: Silhouette → color → detail", "Scale Independence", "Design for Animation"), 11 failure modes with fixes, validation rules | No (the SKILL.md and the registry page both show no tool or API calls) | **Adopt, as a review checklist.** Written for Google Antigravity; the format is the same SKILL.md |
| omer-metin → `skills/concept-art` | Listed on ClaudSkills with a link to the same repo | Concept-art method (Feng Zhu, Scott Robertson and others, per the listing) | No, per the listing | **Optional.** I didn't read the file itself |
| openai/plugins → `plugins/game-studio/skills/sprite-pipeline` | Yes. 8,553 stars, pushed 2026-11-18, **no licence** (GitHub API) | Strip-at-once generation from one approved seed frame, plus Python scripts that normalise frames | Yes: it hands generation to the `imagegen` skill ("API execution") | **Don't install** (no licence, API-based, and the scripts rescale frames). Borrow its rules only (T4) |
| 0x0funky/agent-sprite-forge | Yes. MIT (code only; outputs excluded) | 5 skills; master still, soft-matte keying, "Color lock: holds every design colour on the master's" | Yes: OpenAI/Gemini/xAI/fal API keys or a signed-in Codex/Grok CLI; needs ffmpeg | **Skip.** It calls other generators, and its colour lock changes pixels (our rule allows alpha only) |
| inference-sh/skills → `character-design-sheet` | Yes (listing; updated 2026-08-21, licence not stated) | Turnarounds, expression sheets, LoRA training, same-seed prompting | Yes: the `belt` CLI running `falai/flux-dev-lora` | **Skip.** Wrong generator |
| spritecook/skills, jamditis animated-sprite-gen, notque game-sprite-pipeline | Search results only, not opened | Sprite generation | Unknown | Not judged |

### Install steps for `character-design` (not run)
1. `git clone https://github.com/omer-metin/skills-for-antigravity` into a scratch folder outside `C:\puff`.
2. Copy `skills/character-design/` (SKILL.md + `references/`) to `C:\puff\.claude\skills\character-design\`.
3. Read all four files before committing. In `validations.md`, mark these as not applying to us: head-count proportions, hex values in place of a painted palette, "pivot points and joints". Keep the silhouette, scale, colour-count, cast-difference and expression rules.
4. Don't run `npx -y skills add …` (the command shown on the registry pages). It fetches from a third-party registry; copying the files by hand pins what we read.
5. No permissions needed (Markdown only). Licence: Apache-2.0. Log one row in `plan/DECISION-LOG.md`; nothing ships in the game.

## 1. Findings

| # | Claim | Confidence | Source (date) | Supporting quote |
|---|---|---|---|---|
| F1 | To carry a character across images, pass the last output back in and **restate** the features to keep. Don't rely on "same as before". | high (OpenAI's guides for 2.5 and 2.6 agree; same publisher) | [OpenAI image prompting guide](https://developers.openai.com/cookbook/examples/multimodal/image-gen-models-prompting-guide.md) (covers GPT-Image-2.6; undated); [GPT-Image-2.5 guide](https://developers.openai.com/cookbook/examples/multimodal/image-gen-1.5-prompting_guide) | "Pass the previous output as the next edit input, request one change, and repeat the details to preserve." / "references such as 'same style as before' can carry context, but restate critical constraints if the result drifts." / "Do not redesign the character" |
| F2 | Split each edit into what changes and what stays. Give each reference image a number and a role. | medium (one publisher) | OpenAI guide (as F1) | "say 'change only X' and list the details to preserve, such as identity, geometry, layout, lighting" / "Identify each input by number and purpose: subject, style, clothing, or background." |
| F3 | Prompting can't promise pixel-identical regions. Composite instead. | medium | OpenAI guide (as F1) | "If part of an image must remain pixel-identical, composite the approved edit into the original" |
| F4 | ChatGPT can save a picture as a named reference and call it with `@name` in any chat (Images 2.6, released 2026-11-04). | high (OpenAI help + press) | [OpenAI Help: Images in ChatGPT](https://help.openai.com/en/articles/9055440-editing-your-images-with-chatgpt-images) ("Updated: 3 days ago" on 2026-12-05); [Thurrott, 2026-11-05](https://www.thurrott.com/a-i/343546/chatgpt-images-2-6-can-now-create-gifs) | "type @ followed by the first few letters of the photo's name" / "keep reference images of yourself, pets, and characters ready to reuse" |
| F5 | ChatGPT's area edits leak outside the selection, and users report whole-image restyles from small edits. | high (OpenAI help + user reports) | OpenAI Help (as F4); [OpenAI community thread, 2026-08-07](https://community.openai.com/t/image-generator-completely-rewriting-the-style-lately/1389510) | "Edits may extend beyond the area you select." / "it basically just throws the whole image away and redraws it from scratch. It always completely changes the art style" (user report; reloading the chat "has worked for me too") |
| F6 | OpenAI says later versions keep edits more consistent. | low (vendor claims, not measured) | [OpenAI, Images 2.5, 2026-09-08](https://openai.com/index/introducing-chatgpt-images-2-5/); OpenAI Help | "earlier changes are more likely to stay consistent"; "Images 2.6 … does a better job of keeping details consistent from one edit to the next" |
| F7 | Generate a whole animation strip in one pass from one approved frame; frame by frame drifts. | medium (OpenAI's own skill; F8 is an independent user report that agrees) | [openai/plugins sprite-pipeline SKILL.md](https://github.com/openai/plugins/tree/main/plugins/game-studio) (pushed 2026-11-18) | "frame-by-frame generation drifts too easily"; invariants: "same character, same facing direction, same palette family, same silhouette family, same readable face or key features, same outfit proportions" |
| F8 | Drift grows with the number of frames asked of ChatGPT. | medium (one first-hand write-up) | [dev.to, Bento, 2025-03-30](https://dev.to/_senhorbento/generating-keyframes-with-chatgpt-4o-3ejn) | "In the second one, the hat and face got a bit weird" … "by the last one, it's like it completely lost its mind." |
| F9 | ChatGPT can now make GIFs from a picture, with frame-by-frame edits. | medium (press only; the frame-editing detail comes from search summaries) | Thurrott, 2026-11-05 | "can turn your prompts and pictures into animated GIFs" |
| F10 | The silhouette is the main recognition cue. Each character needs one primary feature that never changes. | high (Riot and the skill agree) | [Riot, Clarity in League, 2021-03-12](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/) (background, still the standing reference); omer-metin `validations.md` | "A champion's primary feature should never be removed or significantly altered" / "At least 2-3 landmark features identified?" |
| F11 | Test at play size and keep few colours. | medium (one skill, consistent with F10 and F12) | omer-metin `validations.md`, `sharp_edges.md` | "Silhouette tested at 32px thumbnail size?" / "Maximum 3-4 dominant colors?" / "Test in Forest, Desert, Snow, Night, Lava" / "Each character identifiable in <2 seconds?" / "ADD ASYMMETRY" / "Every memorable character has ONE unusual element" |
| F12 | Plan the value split between characters and background, and check it on a desaturated screenshot. | medium (older practitioner write-up; background) | [Peter Angstadt, Reducing Visual Confusion, 2016-05-11](https://icewyrmgames.github.io/research/reducing-visual-confusion-in-your-game) | "fill it with black, and set its layer mode to Saturation" / "contrast draws attention, and if everything is drawing attention, nothing will." |
| F13 | Shape language: circles read safe and friendly, squares stable and stubborn, triangles dangerous and moving. Mix them. | medium (one practitioner blog; widely taught, from general knowledge, not checked) | [CGWire, Gwénaëlle Dupré, 2024-12-23, updated 2026-03-26](https://blog.cg-wire.com/character-shape-language/) | "The round edges imply safety, softness, and welcoming nature" / triangles suggest "danger, unpredictability, and movement" / "characters are rarely just squares or circles" |
| F14 | Mobile character art: less is more. | medium | [PocketGamer.biz, Supercell's Fernanda Oliveira (Brawl Stars), 2024-10-30](http://www.pocketgamer.biz/5-creative-pillars-for-designing-brawlers-in-supercells-brawl-stars/) | "you cannot just throw everything on top of that character"; quoting Chuck Jones: "work a subject down to the simplest form possible" |
| F15 | Appeal (Thomas and Johnston's 12th principle, 1981) applies to villains too. Round, childlike faces read as cute. | low (secondary explainer; the book wasn't opened) | [Adobe, Principles of animation](https://www.adobe.com/creativecloud/animation/discover/principles-of-animation.html) (undated) | "It doesn't matter whether they're a hero or villain - the characters should be interesting enough" |

## 2. Techniques for consistent characters in ChatGPT (T1-T8)

Each technique is tied to a finding. Wording and order are mine.

- **T1. One reference per character, saved by name (F4).** Save the approved neutral pose of each character (cut from `art/cast_raster/approved/`) and the style anchor as ChatGPT references: `@puff-ref`, `@crab-ref`, `@chef-ref`, `@blitz-ref`, `@style-anchor`. Then every chat starts from the same pictures, not from whatever the "Create Character Sheet" chat's history drifted to. Keep using that chat too (`STYLE.md` step 1); the named references are a backup for new chats.
- **T2. Number the references and give each a role (F2).** "Image 1 is the style reference (line, paper grain, brushwork only). Image 2 is the character (shape, colours, face). Don't copy image 1's subjects."
- **T3. A fixed "character bible" block per character, restated in every prompt (F1).** Put 5-8 visual facts and 2-3 "never" lines in the block, e.g. Puff: "small yellow pufferfish, few orange-brown spots, orange fins, ONE buck tooth, curled tail, huge round eyes; never: two teeth, a straight tail, many spots". The blocks belong in `docs/art/references/chatgpt-prompts.md` next to the style block (that edit is for the art pipeline owner; I haven't made it).
- **T4. Whole sheets in one pass, from one approved base (F7, F8).** Ask for a blink set, a mouth set or an expression sheet as **one image**: a grid of the same head, same size, same angle, with only the named part changing. Never chain image N+1 from image N. Start every new sheet from the approved neutral base, so errors don't build up (mine, from F1's warning that repeated edits drift).
- **T5. Make face parts as edits of the approved pose, then cut only the part (F3).** For blinks and mouths: edit the approved full pose with "change only the eyes to fully closed; keep body, outline, colours, pose, size and framing identical". Cut only the eye or mouth region from the result into an overlay; the body stays the approved pixels. This fits the rig's face-overlay layers and the "cut, never redraw" rule (mine).
- **T6. Check every edit against its base (F5).** Lay the result over the base at 50% opacity, or flip between them. If the line weight, paper grain or palette moved outside the part you asked for, discard it and re-ask in a fresh or reloaded chat. Don't keep editing a drifted image.
- **T7. Style words that keep the paint (mine, from STYLE.md).** Name the medium and the defects you want: "dark-brown marker line that wobbles and varies in width, visible paper grain, gouache fills with streaks, slightly uneven colour, warm muted palette". Name the failures to avoid: "no clean vector line, no gloss, no airbrush gradients, no sticker outline". F2's guide gives the same advice in general terms ("Name materials, lighting, colors, and the visual medium").
- **T8. Frames that don't boil.** Each generated frame repaints the texture, so fewer generated frames means less boil. Keep motion as mesh deformation of one approved pose (`animation-feel.md`). Use generated frames only for changes of kind or very short pops (2-4 frames hidden under a squash). ChatGPT's new GIF tool (F9) makes re-rendered frames, so it falls under the same rule and the boil check in `animation-feel.md`'s one-day test (mine).
- **Not found: seeds.** I found no ChatGPT seed control. The only "same-seed" advice was for other generators (inference-sh skill, FLUX). Treat T1 and T4 as the substitute.
- **Not found: studio write-ups.** I found no first-hand studio write-up of ChatGPT-only character pipelines. What turned up was vendor blogs (Lovart, Makko, SpriteCook) and AI-written articles, which I didn't use.

### Prompt skeletons (mine, from F1, F2, F7)
- **Blink/eye sheet:** "[style block] Image 1 = style anchor (style only). Image 2 = @puff-ref (the character). Make ONE image: a 1×4 row of the same Puff head, same size, angle, lighting and outline as image 2, on flat white. Only the eyelids change: open, half, closed, squint. Keep: body shape, spots, buck tooth, outline width, colours. Do not redesign the character."
- **Mouth set:** the same, with "only the mouth changes: closed smile, open O, wide grin, gritted, pout, shocked".
- **Turnaround (only where the rig needs it, e.g. Blitz turning to taunt):** "front, three-quarter, side, back, same height line, same scale". Use it as a reference for checking; don't cut from it unless it passes T6.

## 3. Readability checklist (run per character, on the Redmi)

Sources: F10-F15. The pass/fail lines and sizes are mine.

1. **Silhouette:** fill the cut-out solid black at play size (about 60, 90 and 120 px tall on the 960×540 grid, plus the smallest Puff stage). Can you name the character and its state? (F10, F11)
2. **One primary feature** that is visible in every pose and state (F10). Name it in the bible block.
3. **Greyscale on the real background:** take a phone screenshot in the run, desaturate it (F12), and check the character's value differs clearly from the water and reef behind it. Check the shallows, the far layer and the darkest zone. (F11 "test in" several environments)
4. **3-4 dominant colours,** with the colours that matter not shared with the reef (F11).
5. **Shape matches role:** friends are round, threats are pointed, the grump is blocky (F13). Hazards should not share Puff's round silhouette.
6. **Face reads at play size:** at 60 px, are the eyes and mouth still readable? If not, exaggerate: bigger pupils, a darker mouth interior, thicker lids (F14; mine).
7. **Asymmetry or one odd element** (F11): Crab's claw, Puff's single tooth, Blitz's sail.
8. **Cast check:** put all four side by side at play size; each one named in under 2 seconds (F11).
9. **Art rule check:** same line weight and paper texture as `STYLE-ANCHOR.png`, at a 100% crop on the Redmi (`CLAUDE.md`).

## 4. Per-character improvements (mine, from CHARACTERS.md and the checklist; untested until the art is on the phone)

**Puff**
- Primary feature: the round body plus huge eyes. The buck tooth and curled tail are second-level features; check they survive at the small stage, and if not, enlarge them in the base render rather than adding detail.
- The three stages must stay three different silhouettes (torpedo / smooth ball / spiky ball). Run check 1 on each at its real size. The full stage's spikes should be few, long and countable, not a fuzzy edge.
- Yellow against blue water is a strong colour split. Check the value too (check 3): a mid yellow can merge with bright shallows. If it does, keep the brown outline thick and the belly the lightest value.
- Faces: make the blink and mouth sheets by T4/T5 from the approved half pose first (the most used), then small and full.

**Grumpy Crab**
- The already-planned fix (big claw clearly 2× the small one) is also the readability fix: it is his asymmetric landmark (F11).
- Shape: lean into squares (flat top, blocky shell, heavy lids) for "stubborn grump", with round eyes kept for appeal (F13, F15).
- Red crab against red or orange coral may vanish; he lives in the Crab Shack UI, so check him against the hut's wood instead.
- The apron stripes are tertiary detail. Fine for shop size; don't rely on them for recognition.

**Chef Tatsu**
- Primary feature: the huge curly mustache plus the tall hat. At run start he is small in his boat, so check 1 at that size: the hat and mustache must read as a shape, not just a face.
- Shape: triangles for threat (knife, brows, hat tip) on a round face for comedy (F13); keep that mix.
- The knife sparkle is effect work; do it in code on top, not in the render.
- For his many poses, use T3's bible block every time (mustache curl direction, sash colour, headband stripes), because costumes drift first.

**Blitz**
- Primary feature: the tall sail. It must show in every pose, including the racing side view, and never fold away.
- **Highest risk:** a blue fish in blue water. Run check 3 first. Likely fixes: a darker, more saturated back, a light belly, or a warm sail edge. Each one is a new render in the same chat, which is the developer's call.
- The sunglasses and gold medal are tertiary and will probably vanish at race size. They're fine for close-ups (TV frame, taunts); the race read should come from the sail and the bill.
- Shape: triangles (bill, sail) fit a cocky rival. Keep his eyes half-lidded but large enough to read the wink at play size.

**Hazards** (`art/approved/hazards.png`): keep them pointed or angular and in colours not used by Puff (F13), so a round yellow shape always means the player.

## Disagreements and gaps
- **Edit stability:** OpenAI says 2.5 and 2.6 keep edits consistent (F6); users in August 2026 reported whole-image restyles (F5). Settle it with our own test: 5 blink edits of the approved Puff, each checked by T6, and count how many pass.
- **Skill's update date:** ClaudSkills lists `character-design` as updated 2026-05-30, but GitHub's API gives the repo's last push as 2026-01-22. I trust the API.
- **openai/plugins has no licence,** so its text can't be copied; only its ideas are used here.
- **Not opened:** the Brawl Stars GDC clip (gamedev.net returned 403); the Walt Disney Family Museum shape-language PDF (unreadable); Thomas and Johnston's book; the spritecook and jamditis skills; omer-metin's `patterns.md` and the `concept-art` SKILL.md.
- **The appeal source is weak** (F15, a secondary explainer). The 12 principles themselves are standard (from general knowledge, not checked).
- **Exact on-screen pixel heights per character aren't in the docs I read.** The 60/90/120 px test sizes are my guess from "full Puff ≥ 350 px at 3x". Measure them from the game.

## Sources
- https://github.com/omer-metin/skills-for-antigravity, https://api.github.com/repos/omer-metin/skills-for-antigravity, https://api.github.com/repos/omer-metin/skills-for-antigravity/contents/skills/character-design, https://raw.githubusercontent.com/omer-metin/skills-for-antigravity/main/skills/character-design/SKILL.md, https://raw.githubusercontent.com/omer-metin/skills-for-antigravity/main/skills/character-design/references/validations.md, https://raw.githubusercontent.com/omer-metin/skills-for-antigravity/main/skills/character-design/references/sharp_edges.md
- https://claudskills.com/skills/character-design/, https://claudskills.com/skills/concept-art/
- https://raw.githubusercontent.com/openai/plugins/main/plugins/game-studio/skills/sprite-pipeline/SKILL.md, https://tessl.io/registry/skills/github/openai/plugins/sprite-pipeline, https://api.github.com/repos/openai/plugins
- https://raw.githubusercontent.com/0x0funky/agent-sprite-forge/main/README.md
- https://claudemarketplaces.com/skills/inference-sh/skills/character-design-sheet
- https://developers.openai.com/cookbook/examples/multimodal/image-gen-models-prompting-guide.md, https://developers.openai.com/cookbook/examples/multimodal/image-gen-1.5-prompting_guide
- https://help.openai.com/en/articles/9055440-editing-your-images-with-chatgpt-images
- https://openai.com/index/introducing-chatgpt-images-2-5/, https://openai.com/index/new-chatgpt-images-is-here/ (GPT Image 1.5, 2025-12-16; background)
- https://www.thurrott.com/a-i/343546/chatgpt-images-2-6-can-now-create-gifs
- https://community.openai.com/t/image-generator-completely-rewriting-the-style-lately/1389510
- https://dev.to/_senhorbento/generating-keyframes-with-chatgpt-4o-3ejn
- https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/, https://www.leagueoflegends.com/en-us/news/dev/ask-riot-let-s-talk-clarity/
- https://icewyrmgames.github.io/research/reducing-visual-confusion-in-your-game
- https://blog.cg-wire.com/character-shape-language/
- http://www.pocketgamer.biz/5-creative-pillars-for-designing-brawlers-in-supercells-brawl-stars/
- https://www.adobe.com/creativecloud/animation/discover/principles-of-animation.html
- https://80.lv/articles/character-design-shape-language-and-readability/ (2018, opened, not used beyond background)
