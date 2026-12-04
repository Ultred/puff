# Puff's painted style (the anchor)

**The look of every picture in the game is `STYLE-ANCHOR.png`** (the approved hazards sheet, `art/approved/hazards.png`). The developer picked it on 2026-12-04 as the feel to keep: "I want to feel the paint."

## What makes it
- Loose hand-inked **dark-brown** marker lines that vary in thickness and wobble (never black, never even).
- Visible **paper grain** and a soft cream-paper feel.
- **Gouache/watercolour-like fills** with visible brush strokes, streaks and slightly uneven colour.
- Warm, slightly **muted** palette; colours sit on the paper rather than glowing.
- Imperfect, hand-made edges; small sketchy accents (motion marks, sparkles, bubbles) drawn with the same pen.

## Depth: far layers are softer (the developer, 2026-12-04)
The full painted look is for what you play with and what's near: the cast, hazards, pickups, props, the middle and near background layers and the UI. **Far background layers are softer and quieter** (smoother water, hazier silhouettes, less ink and grain) so the foreground reads; `art/approved/bg-shallows-far.png` is the approved example. Keep the palette and the hand-made shapes, but let the far layer fade back.

## What breaks it (redo the render)
Clean vector lines, glossy or plastic highlights, airbrushed or smooth gradients, crisp sticker-like outlines, over-saturated neon colour, a digital "too clear" finish.

## How to keep it
1. Make new art in a ChatGPT chat that already holds the anchor (the "Create hazard asset sheet" chat, whose first image is the anchor), or attach `STYLE-ANCHOR.png`.
2. Start every prompt with the style block in `docs/art/references/chatgpt-prompts.md`.
3. Compare the result side by side with the anchor before saving it to `art/approved/`; anything that drifted cleaner is redone, not used.
4. Never smooth, upscale-sharpen or redraw approved art; cutting tools only add alpha.

## Calm world, Puff first (2026-12-05)
The world is a relaxing backdrop: muted, desaturated and hazed toward the water colour, with sparse props and quiet stretches of sand. Full saturation and contrast are kept for Puff, then for hazards and pickups. Greyscale test: Puff reads first.
