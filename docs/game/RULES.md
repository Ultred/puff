# Puff rules and numbers

The build spec for the rules and every tuning number, taken from `design/Puff-Game-Design.md` (the developer's design doc, v0.9, 2026-12-04) and the prototype `design/Puff_ landscape prototype.html` (puff8). When the design doc changes, re-sync this file first, then `game/data/`, then code. Units are the prototype's: a 960 × 540 play field, pixels, seconds.

## Field
- 960 × 540, Puff fixed at x = 230, water surface at y = 58. The world scrolls past.

## Controls (landscape, two thumbs)
| Thumb | Hold | Release |
|---|---|---|
| Left half | Swim up | Drift: sink gently |
| Right half | **Puff**: grow, slow down, use O₂, gulp nearby bubbles | **Boost**: the released air becomes a forward jet |

Keyboard (testing): Up arrow = swim, Space = puff. Setting **Swap sides** mirrors the halves.

## Size, O₂ and speed
- Size `a` runs 0 (tiny) to 1 (fully puffed); radius 14 → 58 px. The prototype's thresholds: small ≤ 22 px, big ≥ 38 px.
- Speed multiplier: ×1.3 small → ×0.45 fully puffed.
- Base run speed starts at 265 and rises 0.0075 per px travelled, up to 430.
- Puff inflates at 1.8 per second and shrinks at 1.4 per second (the prototype's; a full shrink to small takes about 0.58 s). Do not speed the shrink up without re-checking FLOW: the 0.38 s / 0.33 s rhythm then costs about 3× the O₂ and runs dry in about 8 cycles.
- The speed multiplier eases toward what is wanted: 10 per second going up, 4 per second coming down.
- O₂ drains 2/s all the time, plus 24/s while the puff is growing and 5/s while it is held fully puffed (real inflated puffers use up to 5× the oxygen); none of it drains during Mega. At 0 O₂ Puff gasps for 2.2 s, then faints: game over. A gulp ends the gasp.
- Big fish are heavier and rise slower. Swim: lift 1150 while held (minus 450 × size; 850 in Mega), sink 450 (plus 180 × size), speed damped ×0.2 per second, at most 360 up and 320 down. Puff stops 12 px + 0.7 radius under the surface and 6 px + 0.8 radius above the floor (y = 468); hitting the floor bounces at 0.3 of the speed, and a landing faster than 120 px/s thuds.

## Boost
- Jet strength = released air × (2.6 + 0.25 × FLOW level). Bigger puff, bigger boost. The jet is capped at 1.6 + 0.1 × FLOW level and decays 2.4/s while puffing, 1.1/s otherwise. A chain adds a 0.35 kick.
- Speed cap ×2.3 + 0.12 per FLOW level.

## Gulping
- Holding Puff near bubbles pulls them in; pull radius = 70 + 170 × size (70 → 240 px), × Big Gulp upgrade.
- Each gulp plays a rising note (scale C5 → E6) and flies into the O₂ meter.
- Each gulp gives +9 O₂.
- **Overflow:** gulping at O₂ ≥ 90 sets O₂ to 100 and adds +12 to the Mega charge (100 starts Mega; a full charge waits through a running Mega and starts the next one on the next gulp).

## Mega Puff
- Mega meter 0–100. When full, Puff overfills, turns giant and golden.
- Let go: the extra air blasts Puff forward, smashing everything, shrinking back to small over about 4 s (−24/s while boosting). Hold Puff to save it (−4/s).
- Speed during Mega is ×1.7 + 0.8 × the meter left (so it falls 2.5 → 1.7, above the normal cap), ×0.7 while Puff is held; when it runs out it hands over to a normal boost (jet at least 1.5, speed multiplier at least 1.8).

## FLOW and FEVER
- A **chain** is a puff shorter than 1.1 s released within 1.5 s of the previous release, while Puff is bigger than 0.3 size and not in Mega. A good rhythm is about 0.38 s puff, 0.33 s release.
- FLOW levels 1–5, each +7% speed and a stronger boost. A level can rise at most once per 0.25 s.
- Level 5 = **FEVER** for 6 s, +12% speed. FEVER can start again every time FLOW reaches level 5 (the developer, 2026-12-04; the prototype allowed it once per run). A hit ends it.
- FLOW fades after 3.5 s without a chain, then one level per 2.2 s. A hit loses all of it.

## Warm-up
- The first 35 s: a hit costs 20 O₂ (never taking it below 6) instead of ending the run, then 1 s invulnerable; this comes before the Bubble Shield is used. O₂ is held at 10 or more, so Puff can't faint. Off-switch in Settings.

## Obstacles
Few types, each with a clear warning; introduce, develop, twist; never more than about 3 at once.

| Obstacle | Answer | Numbers |
|---|---|---|
| Shark | Puff (bonk it) | Bounces off a big Puff; a smaller Puff that survives the hit (warm-up, Shield) also knocks it away |
| Moray eel | Puff (half a puff is enough) or boost past, or swim above | Red reach zone warns 0.75 s (1.1 s the first time), then lunges 200 px |
| Seabird | Puff (it drops you) or stay deep | Triggers near the surface; shadow warns 0.8 s (1.25 s the first time) |
| Tiger shark | Boost away (puffing won't scare it) | Chases at 1.62× speed; gives up after 9.5 s |
| Giant clam | Stay small and aim for the pearl, or boost through | Closes over 1.6 s with a pearl target line; minimum gap 56 px (96 early) |
| Fishing net | Shrink or dodge | Small slips through |
| Jellyfish | Dodge, or squeeze past small | Stings a Puff that isn't small; a small Puff slips past its tentacles (as in the prototype) |
| Buried pearl | Boost low over glittering sand | A bonus, not a threat |

**Opening** (every run, the tutorial): bubbles, pearls, net, bubbles, jellyfish, bubbles, shark, pearls, moray, bubbles, buried pearl, bird bait, bubbles, clam, Mega, bubbles, Shield, tiger shark. Then random, with combos such as moray + net, tiger + clam, bird + jellyfish.

**Encounter cap:** at most 3 encounters at once (a pick's hazards count as one; warning, active, or due to start soon). A random pick that would make a 4th becomes a bubble set instead; the seabird and the tiger shark wait for room before they warn.

**Fairness invariants (tested):** every hazard warns before it can hit; every combo the generator makes has an answer; the encounter cap holds.

## Bubbles
- Sets of bubbles, radius 8–11 px, in a **formation** (below); the first set is a straight line at mid-height, 1080 px in (the opening's first pick). Bubble sets are placed only by the generator, as its "bubbles" picks (gap scale 0.8 of the pick gap).
- **Formations** (the developer, 2026-12-04: sets must not always be the same shape; the prototype's one 6-bubble wave read as a check mark): bubble sets and pearl trails share one library of named shapes in `data/formations.json`: line, slope up/down, arc up/down, wave (random height and length), zigzag, V, inverted V, column, staircase up/down, double row, cloud, diamond, heart, ring, spiral. Each has a weight and ranges for count (mostly 5–9 points), spacing (about 26–38 px) and size, and some are mirrored or flipped at random. A shape is picked by weight with the run's seed, never the same one twice in a row, and every point stays inside the swim band, 90–405 px (clear of the surface and the floor); a shape too tall for the band is squeezed to fit.
- Gulping every bubble of a set is a **full set**: +5 × (1 + 0.5 × FLOW level) score and one FLOW step. A bubble left behind spoils the set.

## Power-ups
| Power-up | Effect |
|---|---|
| O₂ Tank | Refills O₂ |
| Bubble Shield | Saves you from one hit |
| Mega | Triggers Mega Puff (scripted in the opening) |

Taken by touch (within Puff's radius + 18 px).

## Pearls
- Pearl trails (+2 score each, not raised by FLOW; taken within Puff's radius + 10 px), pearls in clams, buried pearls. Pearls are the currency.
- Pearl trails are laid out in the same formations as bubble sets (see Bubbles); the generator names one or lets the seed pick.
- **Clam pearl:** getting 50 px past an open clam's centre without it shutting on you earns an award of 4, one pearl and one escape. A Mega smash gives the award only.
- **Buried pearl:** found when Puff is within 44 px of it along the run, no higher than 75 px above the sand plus its radius, and boosting (jet over 0.3) or in a let-go Mega: an award of 8 and one pearl.
- Earnings target: an early run about 10–25, a good run 40–80+.
- Pick weights (`data/generator.json`): pearl trails 2 (prototype 6), buried pearls 4 (8), bird bait 4 (7), so the bot, which collects nearly everything, earns about 25 by 30 s and 46 per run (sim, 2026-12-05, seeds 1-100; 32 and 56 before); a real player earns fewer.

## Score
Ported from the prototype as it is (`data/score.json`).
- **Score = metres + bonus**, rounded down; a metre is 40 px.
- **Speed bonus:** while the speed multiplier is over 1.3, bonus += seconds × (multiplier − 1) × 4.
- **Awards** (beating a hazard, a clam or buried pearl): the points × (1 + 0.5 × FLOW level), rounded. Earned while the multiplier is over 1.6 or in Mega, an award also steps FLOW up.
- **Flat points**, not raised by FLOW: a trail pearl +2, smashing a net or jellyfish in Mega +2.
- **Full set:** see Bubbles.
- **Run stats** (game-over card and records): bonks, dodges, escapes, pearls, metres and Megas (every Mega start, from a power-up, a full charge or the opening).

## Crab Shack (permanent)
| Skin | Price |
|---|---|
| Sunny | Free (default) |
| Blush | 150 |
| Lagoon | 400 |
| Mint | 750 |
| Grape | 1,200 |
| Golden | Beat Blitz in the Great Reef Race |

| Upgrade | Per level (5 levels) | Cost per level |
|---|---|---|
| Bigger Lungs | +8% O₂ capacity | 100, 250, 500, 900, 1,500 |
| Long Breath | O₂ drains 6% slower | 100, 250, 500, 900, 1,500 |
| Mega Tank | Mega lasts +10% longer | 150, 300, 600, 1,000, 1,600 |
| Big Gulp | +12% bubble pull radius | 80, 200, 400, 750, 1,200 |
| Lucky Shell | +10% pearl spawn rate | 150, 350, 700, 1,100, 1,800 |

## Chef's Specials (one run, shown before each run)
| Boost | Effect | Price |
|---|---|---|
| Wasabi Rocket | Start with a Mega dash | 40 |
| Rice Ball Shield | Start with a Bubble Shield | 30 |
| Soy Sauce Magnet | Pulls in pearls for 30 s | 35 |
| Lucky Fortune | Double pearls this run | 60 |

Prices are starting points, tuned after playtesting.

## Run start: "The Chef is back!" (every run, about 2.5 s)
The sushi escape plays once; every run opens with its own short, funny chase, the way an endless runner's chaser kicks off each run. Chef Tatsu followed Puff out to sea in his boat and keeps trying to catch him. One continuous animated moment with the rigged Puff and Chef (no panels); "THERE you are!" is a small speech bubble, BOING and WHOOSH are pop-up words.
1. **Tap PLAY:** Home is outdoors at sea (the dock with the Crab Shack, the wanted poster and the Chef's boat; the restaurant appears only in the story intro). Its signs, the Crab Shack and the poster slide off; the camera drifts down so Home becomes the run (no cut, no loading screen).
2. **Calm:** Puff floats, happy and humming. A shadow crosses overhead: the Chef's boat. A net splashes down behind Puff: "THERE you are!"
3. **Panic:** Puff's eyes go huge, he puffs up by himself, and the net bounces off his spikes (BOING).
4. **Go:** he lets go, WHOOSH: that release is the run's first boost, so the run starts already moving. The Chef shakes his fist and falls behind.
- The player's thumbs take over at the WHOOSH; touches before it don't count. It never costs a hit or O₂, and FLOW starts at 0.
- Timings, the line and the boost strength go in `data/` (`run_start.json`); the Chef's lines rotate from `data/lines.json` so it stays funny.
- Skippable: a tap during steps 2–3 jumps to the WHOOSH.

## Blitz
- Blitz appears every 1,000 m for a short race; stay ahead of him through the obstacles for a pearl bonus and a funny reaction.
- Sometimes taunts at game over ("Popped already? Hah!").
- The Great Reef Race at a far distance is the story ending and unlocks Golden.

## Story intro
**Real animation, not comic panels** (the developer, 2026-12-04): played in the engine with the rigged cast, camera moves and cuts; comic only as a light touch (pop-up sound words, an occasional short speech bubble; voices may come later). Eight beats, about 45 s the first time, then Skip and a 5 s short version; beat 5 is the playable tutorial (hold to puff, let go to boost, rhythm), beat 6 the Mega moment. Beats and lines are in the design doc, section 6.2.

## Saved on the phone
Settings (sound, haptics, swap sides, screen shake, hints, warm-up), records (best score and distance, runs, pearls found, bonks, escapes, Megas, skins), pearl wallet, skins, upgrade levels, whether the intro was seen. Versioned.

## Gaps (open, the developer decides)
1. **Skins:** the prototype unlocks skins by score; the design doc now sells them for pearls. Plan: pearls, per the design doc.
2. **Blitz race rules:** how long a race lasts, what "ahead" means (distance at the end, or never passed), what losing costs, and the bonus size.
3. **Great Reef Race:** at what distance, and is it a separate mode or a milestone inside a normal run?
4. **Revive ad vs warm-up and shields:** where does a revived Puff restart, with how much O₂, and does Bubble Shield stack with Rice Ball Shield?
5. **Lucky Fortune and Lucky Shell:** Lucky Shell adds pearl spawns, Lucky Fortune doubles pearls collected; do both apply (they multiply)?
6. **Soy Sauce Magnet:** pull radius, and does it pull buried pearls?
7. **Chef's Specials before every run** could slow "Again"; show it only once the player can afford one?
8. **Chef's Specials and the run start:** Specials are offered before a run; the chase plays after START. Does buying from the Chef right before he chases Puff need a joke to explain it (e.g. he sells from his boat)?
9. **Mega's end size:** the design doc and the Mega section say Puff shrinks "to small over about 4 s", but the prototype's formulas (and the code) keep Puff fully puffed all through Mega (`S.a=1` each step) and only the overfill radius shrinks over ~4 s; after Mega he deflates normally (~0.5 s to big-to-small threshold). Keep the prototype's behaviour, or shrink Puff with the meter?
10. **Net and jellyfish warning:** the prototype has none, and at top speed (about 1500 px/s) they are on screen about 0.5 s. An off-screen cue (an arrow or edge flash) would need a new UI element; the developer decides.
