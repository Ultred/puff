# Showing speed on a shielded character (bubble to teardrop)

Researched 2026-12-05. Evidence is thin on game-specific write-ups: no page was found that dissects a shield's front edge in Sonic, Ori, Rayman, Hollow Knight or Ecco. Items marked (ours) are conclusions from the checked facts plus general knowledge, not checked.

## What the checked sources say
| Claim | Confidence | Source (page date) | Supporting text |
|---|---|---|---|
| Smears show speed by stretching toward the trail, and by trailing streaks that start at the subject's edge | medium | https://en.wikipedia.org/wiki/Smear_frame (undated) | "Sharp or rounded triangular shapes and trailing energy lines extend from the edge of the subject as it's moving." |
| Spider-Verse smears were squash and stretch with 2D effects on top | medium | same | "squash and stretch with overlaid 2D effects to create smears" |
| Effects go on the trailing side, where wind drag acts | medium | https://tips.clip-studio.com/en-us/articles/9237 (c. Apr 2024) | Place effects "where the movement is fastest"; hatching or directional blur on the rear of limbs. The page does NOT cover leading edges. |
| Celeste-style dash feedback is a short-lived afterimage plus a white contrail | low | search snippet only (the page was not opened), so treat as a lead | afterimage = a pooled copy of the sprite that fades out |
| Layered short feedback beats one big effect (Dead Cells) | medium | https://www.gamedeveloper.com/design/designing-each-of-the-50-weapons-in-i-dead-cells-i-to-feel-distinctive (2017, background) | "We use a lot of particles, stop frames, slow downs and other techniques taken from the fighting game genre." |
| Too many effects hurt readability; the eye goes to the fastest-moving thing | medium | https://gamedeveloper.com/design/6-mistakes-that-ll-drain-the-juice-out-of-your-game (2020-11-24, background) | "players will pay attention to whatever is moving the fastest." |
| Godot 4 can distort what is behind a sprite by sampling the screen texture at an offset UV | high | https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html | `hint_screen_texture` + `SCREEN_UV`; overlapping screen-reading shaders need a `BackBufferCopy` |
| Distortion shaders are a UV offset driven by a noise or ring mask | medium | https://gamedevserj.github.io/posts/impact-effect-shader-tutorial (2020, updated 2024) | "displaces pixels outwards from center" |
| A free CC0 Godot shader does speed lines and screen distortion together (planar or radial) | medium | https://godotshaders.com/shader/anime-style-speedlines-w-or-w-o-distortion/ (posted 2026-08-30) | "can be configured as either planar or radial"; samples the screen texture at offset UV |
| Sonic 3 shields are translucent bubbles with a coloured outline and a pulsing surface | low | search snippet (Sonic Wiki Zone), page not opened | nothing found on how they look at speed |

## 1) Front of a fast object
Works (ours, supported by the smear and Spider-Verse points above):
- Change the shape of the shield itself: squash and stretch into the teardrop, with the sharp tip forward.
- Put the speed signal on the shield: a brighter, thinner rim at the leading edge and a soft, stretched rim at the back.
- Add streaks that start at the trailing edge, and a few particles that peel off the front rim and slide back along the body.
- Optionally, distort the water behind the shield with a shader.

Avoid: a separate crescent drawn in front. Its curve has to match a shape that keeps changing, it overlaps the front, and it sits on top of the scene like a sticker. No source recommends it. The sources point to effects that start from the object's own edge.

## 2) Staying readable in a busy scene
- Scale every effect with speed, from zero at cruise, rising smoothly, with no on/off pop. The thresholds are ours to tune and no source gives numbers.
- Use a short fade-in and a slightly slower fade-out, so the effect lags the speed.
- Keep it low-contrast, with the same outline weight as the rest of the art.
- Keep the player at the top of the visual hierarchy (the eye goes to what moves fastest).

## 3) Code only vs new paint
Code only on existing art:
- rim brightening, by tinting or masking the existing rim;
- squash and stretch of the bubble sprite;
- a highlight that slides along the rim;
- particle spray off the front edge;
- pooled afterimages;
- a mild distortion shader behind the bubble.

Needs new paint:
- teardrop in-betweens (already done);
- a painted leading-edge rim variant;
- painted wake streak frames.

## 4) Recommendation
See the ranked list in the hand-off message. It is our own judgment.

## Gaps
- No first-hand source on Sonic, Ori, Rayman, Hollow Knight, Alto, Ecco or Jetpack Joyride shield or aura fronts was found.
- The Celeste and Sonic items rest on search snippets only.
- A Medium juicing article (dvdfu) returned HTTP 403.
