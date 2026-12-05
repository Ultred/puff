---
name: puff-character-art
description: Making or changing any Puff character, hazard or sprite art in ChatGPT (cast sheets, poses, blinks, mouths, sprite strips, new hazards). Prompt rules, the checks every render must pass, and how it gets cut into the game.
---

# Puff character art (ChatGPT only, cut out, never redrawn)

Rules: `CLAUDE.md` (art), `docs/art/STYLE.md`, `docs/art/CHARACTERS.md`. Research: `docs/research/character-design.md`.

## Where to ask
- Cast (Puff, Crab, Chef, Blitz): the cast chat "Create Character Sheet". Hazards, world, sprites: "Create hazard asset sheet" (the style anchor). UI: "Create game UI kit image".
- Saved references (ChatGPT Images 2.6): `@style-anchor`, `@puff-ref`, `@crab-ref`, `@chef-ref`, `@blitz-ref` when set up; otherwise point at "the FIRST image in this chat".

## Prompt shape
0. ALWAYS attach the approved picture itself (the developer, 2026-12-05: renders from chat memory alone drift). Composite the cut pose on white into the scratchpad (`ref_puff_<body>.png`) and upload it with the prompt; say "Use the ATTACHED image as the exact reference".
0b. ALSO attach where it will go (the developer, 2026-12-05): a game screenshot of the spot it sits in (the run at that place, or the nearest scene), plus the neighbouring approved art it touches (e.g. the sand strip under a base), and say in the prompt how it sits there (on the sand, hanging from the top, in front of the reef), so the render belongs to the game instead of floating as a sticker.
0c. TRANSPARENT background (the developer, 2026-12-05): ask for "a PNG with a fully TRANSPARENT background (no background colour, real alpha)". After download, check the alpha channel; only if it came back opaque, fall back to the white-background cutters.
1. "Create an image." first (or it may only answer in text; if it stalls: "Please generate that ... image now.").
2. Name the reference and what to keep: "EXACTLY the X from the FIRST image in this chat (same colours, hand-painted style, ink and texture; not smoother)".
3. Restate the character's fixed details every time (Puff: yellow, few orange-brown spots, orange fins, one buck tooth, curled tail, huge eyes).
4. Expressions are WHOLE drawings (the developer, 2026-12-05): one image per expression, an edit of the approved pose ("keep EVERYTHING, change ONLY the face to X; eyes stay as big as the reference"), used whole in the game. Never cut eyes or mouths out to paste on another drawing. One expression per render keeps it large and on-model; multi-cell face sheets drift.
4b. Power-up and gameplay effects (boost trail, Mega burst, shield, pickups' effects) are SOLID and BOLD like the characters (the developer, 2026-12-05): solid chunky shapes with thick outlines, PAINTED inside with the same soft brush texture as Puff (painted, not flat vector); never thin wispy strokes or scratchy lines that melt into the background. Only the world/background keeps the loose brushy hazards-sheet look.
4c. MORE FRAMES (the developer, 2026-12-05): ask for as many frames as the sheet holds so animation is smooth: loops at least 8 frames (2 rows of 4), transitions 6-10 frames, small changes between frames, seamless loop, all in ONE painting.
5. Sprite strips: one row, equal cells, the anchor point (hinge, bell top, base) at the SAME place in every cell, flat plain WHITE background, no text, no props, small even changes; one strip in one pass.

## Checks before it goes in
- Lay it over the approved base: any repaint or style drift outside the change → discard.
- Solid-black silhouette at play size reads; greyscale on the real reef reads; named in under 2 seconds.
- Round shapes for friends, pointed for threats; one main feature per character.
- Sprite frames that repaint the texture boil: prefer mesh bend of one pose; use strips only where the shape really changes (chomp, pulse, snap).

## Into the game
Download with a JS blob fetch from the chat into `art/approved/` (lossless), cut with the shared matting (`art/tools/matting.py`, `godot_import.py`) through the right cutter, lossless + mipmaps, 3x. Log the render in `plan/DECISION-LOG.md` when it changes a design.
