# Collectibles feel (pearls and air bubbles)

Researched 2026-12-05. Question: how runners and platformers make collectibles belong to the world and feel good to collect, and what that means for Puff's pearls and air bubbles.

Honest scope: web search found very little first-hand material on the named games (Jetpack Joyride, Subway Surfers, Sonic, Rayman Legends, Alto). Pages I opened for them did not discuss coin feel. What is checked below is generic juice and pickup technique plus Ori's lighting. Statements about the named games are from general knowledge, not checked, and marked so.

## Checked findings

| Claim | Confidence | Source (date) | Supporting text |
|---|---|---|---|
| Pickups idle with slow spin and bob at slightly different speeds each | medium (one dev write-up) | https://teh-lemon.github.io/articles/2010/cpg-drops (2010, background) | "They all slowly spin and bob (at slightly different speeds to each other) to add a bit of life into the levels." |
| Magnet pull in three phases: hop, brief freeze, then fast chase with air resistance giving curved paths | medium | same page | "activation hop, freeze moment, then high-speed pursuit with air resistance creating curved trajectories" (page summary of the dev's text) |
| Randomise pitch and volume; raise pitch on consecutive pickups; cull sounds that are too close together; a soft sparkly sound beats realistic foley when it repeats | medium | same page | "Increase the pitch after consecutive pick ups."; "inoffensive sparkly effect" worked better than realistic foley |
| Layer a high "bling" plus a soft "whoosh"; slightly randomise pitch and volume; sparkles on contact | low-medium | https://itch.io/blog/1059831/making-a-game-feel-juicy-with-simple-effects (undated) | "a pickup might have a high-pitched 'bling' + a soft 'whoosh.'" and "Slightly randomize pitch and volume to avoid repetition." |
| Ease out at the end of appear animations; sparkles or stars when two objects collide; animate scale and opacity of a soft circle sprite for a glow; juice should echo core gameplay | medium | https://gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design- (undated) | "easing out, or decelerate at the end"; "Sparkles, or stars"; juicing "should always echo your core gameplay" |
| Pickup feedback should be immediate, tiered by item value, and the counter should tick up | low-medium | https://gamedesign.hongmoe.com/?p=138 (undated, opinion piece) | "The pickup effect is immediate"; "Each tier of item has different audio"; "The inventory ticks up" |
| Fly-to-HUD: stagger spawn, cap a batch at 10 icons, random arc control point so no two paths match, cubic ease-in then ease-out, counter counts up while the last icons are still in flight | medium (one dev blog) | https://sstyles93.github.io/blogs/mmgs_bezier (undated) | "maxCurrencySpawn caps batches at 10 icons"; "no two icons follow exactly the same path"; "As the last few icons are still in flight, the counter is already counting up" |
| Lighting integration: Ori's team hand-painted light direction maps per asset so painted 2D objects react to dynamic light; automatic scripts looked "plasticky" | high for Ori (first-hand artist quote, secondary outlet) | https://www.thegamer.com/ori-and-the-will-of-the-wisps-artists-hand-painted-30000-light-maps/ (2020-10-13, background) | lead artist: artists "paint light and shadows on top of" asset groups; automated scripts gave "a very cheap [and] plasticky look" |
| Contrast and value: keep the strongest value contrast on the gameplay element, and do not make everything loud | low-medium | https://gamedeveloper.com/design/how-to-reduce-visual-confusion-in-your-game (undated) | "Contrast draws attention, and if everything is drawing attention, nothing will." (page has no collectible-specific advice) |
| Rayman Legends uses lum trails to show the main path | low (secondary article) | https://gamedeveloper.com/design/secrets-design-in-rayman-legends (undated) | "The main path shown by lums clearly doesn't lead to that location" |

## Not found (searched, nothing usable)

- Concrete millisecond timings for magnet pull, pop, hit-stop or screen flash from a named runner. No page gave them. The numbers in the recommendations below are my starting values to tune, not sourced.
- Jetpack Joyride, Subway Surfers, Alto and Sonic collectible-feel analysis: the opened pages (Adrian Crook breakdown, Game Developer Joyride talk, iMore Alto Q&A) did not cover it. The Sonic Retro SPG page was blocked (Anubis).
- Underwater caustics for 2D in Godot: https://github.com/paddy-exe/godot-realtimecaustics is a 3D, world-UV shader and does not mention 2D. For Puff, a scrolling caustic texture in a 2D shader is my own suggestion.
- Hit-stop and screen flash for pickups: no source. Treat as a risk (see below).

## From general knowledge, not checked

- Sonic rings: the ring spins in sync with every other ring, and a sparkle plays at the pickup spot. The sound alternates stereo side per ring.
- Mario-style coin pitch ladder and Subway Surfers magnet exist (a fandom page confirms the magnet pulls coins in; the pitch ladder is only confirmed in the teh-lemon source above).
- Jetpack Joyride coins are laid out in shapes that teach the path.

## Ranked recommendations for Puff

1. **Desynchronise the idle.** Give every pearl its own phase, a slightly different bob speed and a small spin or shimmer sweep. A shared phase reads as a pasted row. Source: https://teh-lemon.github.io/articles/2010/cpg-drops. Common practice.
2. **Paint the light onto the pickup, not just the scene.** Give pearls and bubbles a soft warm rim light on the surface-facing side and a tint that follows the depth colour band; add a faint painted contact glow. Ori hand-painted light on 2D art because automatic lighting looked plasticky. Source: https://www.thegamer.com/ori-and-the-will-of-the-wisps-artists-hand-painted-30000-light-maps/. In Puff this means painted rim and highlight layers from the ChatGPT pipeline, with code only tinting them (project rule).
3. **Pitch ladder on streaks, with random jitter and a cap.** Raise pitch per consecutive pearl, reset after a gap (start around 0.8 s, my number), randomise volume and pitch slightly, cull overlapping plays. Source: https://teh-lemon.github.io/articles/2010/cpg-drops.
4. **Three-phase magnet pull.** Small hop away, about 80 ms freeze, then accelerating chase on a curved path, with a slight stretch along the velocity. Timings are mine; the three-phase shape is sourced from https://teh-lemon.github.io/articles/2010/cpg-drops.
5. **Layered pop on collect.** A scale pop (about 1.0 to 1.25 and back), 4 to 6 small sparkles or droplets tinted to the pickup, and a high "bling" plus soft "whoosh" layer. Sources: https://itch.io/blog/1059831/making-a-game-feel-juicy-with-simple-effects, https://gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-. Ease-out the scale. Numbers are mine.
6. **Fly the pearl to the HUD counter with a curved arc.** Stagger icons, cap at about 10 per batch, randomise the arc, cubic ease-in-out, and let the counter tick up while the last icons are still in flight. Source: https://sstyles93.github.io/blogs/mmgs_bezier. For a fast runner, keep flights short so they do not hide the course.
7. **Different feedback per tier.** Pearl (currency) gets a bright glassy chime and gold-white sparkle; air bubble gets a soft "bloop", a blue-white burst and an oxygen-meter pulse. Source: https://gamedesign.hongmoe.com/?p=138 ("Each tier of item has different audio"). Opinion piece, so low weight.
8. **Underwater: bubbles that wobble and rise.** Air bubbles squash and stretch on a slow sine, drift upward, and shed tiny trail bubbles. This is my suggestion built on the idle-bob source; no first-hand underwater source was found. Make the collect pop the same bubble bursting into smaller bubbles.
9. **Underwater: a light-ray glint sweep.** A slow diagonal highlight passes along a row of pearls as the light shafts cross them, so the row reads as lit by the scene. Also my suggestion (no source). Scrolling caustic texture over pearls is optional; the only caustic source found is 3D (https://github.com/paddy-exe/godot-realtimecaustics).
10. **Pearls in clams as a set piece.** A clam that opens when Puff nears and shows a pearl ties the pickup to the world. My suggestion, no source; keep it as data (a pickup variant), not a branch on id.
11. **Readability: keep value contrast, not more glow.** The thick brown outline plus a light warm centre should be the brightest value near the swim line; keep far background layers lower in contrast. Source: https://gamedeveloper.com/design/how-to-reduce-visual-confusion-in-your-game. Check at 100% on the Redmi.
12. **Skip hit-stop and screen flash for pearls.** No source supports them for frequent pickups; a pearl row can fire ten or more per second and would stutter the run. Reserve them for rare events (FEVER, Mega). My judgement.

## Open questions

- None of the pitch, hop or scale numbers are sourced; tune on the PC game window and record the final numbers in `docs/game/RULES.md` and `game/data/`.
- If the developer wants real benchmarks, record and frame-step Jetpack Joyride, Subway Surfers and Alto coin pickups; that would be first-hand data for this file.
