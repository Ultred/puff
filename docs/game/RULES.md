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
- **Overflow:** gulping at O₂ ≥ 90 sets O₂ to 100 and trickles +0.25 into the Mega meter (see Mega Puff).

## Mega Puff
- **The Mega meter is earned with skill** (the developer, 2026-12-05; overflow gulps refilled it almost at once). It fills from:
  - a FLOW level-up: +1.4;
  - a **perfect release**: a chain whose puff lasted at most 0.6 s and came at most 1.0 s after the previous release (the good rhythm): +0.7;
  - getting past a warned hazard (each dodge or escape, the clam pearl included): +1;
  - beating a hazard by bonking it: +0.8;
  - an overflow gulp (O₂ ≥ 90): +0.2, a trickle.
  - These are small because the events are frequent (the bot sim: about 0.4 FLOW level-ups, 0.5 hazards passed and 1.6 overflow gulps a second). Sim, 2026-12-05, seeds 1-100 (with the difficulty ramp): the first earned Mega at about 45 s (most runs that last a minute earn one by 60 s), about 1 earned Mega in a median 85-88 s run.
- **Rising cost:** the 1st Mega the meter starts in a run needs 100, the 2nd 200, the 3rd and later 300; the meter shows progress toward the current cost. Megas from a power-up or the opening don't raise the cost and don't touch the meter.
- A hit that lands (a warm-up hit or the one that ends the run) costs 25; a hit the Bubble Shield blocks costs nothing.
- With no skilled fill for 8 s (the overflow trickle doesn't count) the meter leaks 2 per second, never below 0.
- The meter doesn't fill, leak or drain during a running Mega. At 80% of the cost it is **almost full** (the HUD pulses); when it reaches the cost, Mega starts and the meter empties.
- When Mega starts, Puff overfills, turns giant and golden.
- Let go: the extra air blasts Puff forward, smashing everything, shrinking back to small over about 4 s (−24/s while boosting). Hold Puff to save it (−4/s). **Puff's size follows the meter** (the developer delegated, 2026-12-05): fully puffed at the start, small as it runs out, so the end is visible and a hazard right after Mega can be answered; after Mega he puffs and deflates normally.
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
| Shark | Puff (bonk it) | Bounces off a big Puff; a smaller Puff that survives the hit (warm-up, Shield) also knocks it away; swims at 120 px/s, up to 240 in a hot run |
| Moray eel | Puff (half a puff is enough) or boost past, or swim above | Red reach zone warns 0.75 s (1.1 s the first time), then lunges 200 px |
| Seabird | Puff (it drops you) or stay deep | Triggers near the surface; shadow warns 0.8 s (1.25 s the first time) |
| Tiger shark | Boost away (puffing won't scare it) | Chases at 1.62× speed (up to 1.87× in a hot run); gives up after 9.5 s |
| Giant clam | Stay small and aim for the pearl, or boost through | Closes over 1.6 s with a pearl target line; minimum gap 56 px (96 early, down to 44 in a hot run); the jaws are drawn exactly at that gap and only drawn shut when it catches Puff |
| Fishing net | Shrink or dodge | Small slips through |
| Jellyfish | Dodge, or squeeze past small | Stings a Puff that isn't small; a small Puff slips past its tentacles (as in the prototype) |
| Buried pearl | Boost low over glittering sand | A bonus, not a threat |

**Opening** (every run, the tutorial): bubbles, pearls, net, bubbles, jellyfish, bubbles, shark, pearls, moray, bubbles, buried pearl, bird bait, bubbles, clam, Mega, bubbles, Shield, tiger shark. Then random, with combos such as moray + net, tiger + clam, bird + jellyfish.

**Warn by time, not distance** (the developer, 2026-12-05): every hazard warns a fixed time before it can hit Puff, whatever the speed: 1.2 s by default (`warn_ahead_s` in data/hazards.json; the moray 0.75 s and the seabird 0.8 s, their own warning timers). The distance is that time at Puff's speed now (plus what the hazard closes itself and its reach), never nearer than the old pixel trigger, so slow play is unchanged. The clam warns by time but still starts closing at its old distance, so speed doesn't shut it early. Why: at top speed (about 1350-1800 px/s) the old distances gave the clam, net and jellyfish about 0.5 s on screen (sim, 2026-12-05: 405 clams, median 0.58 s on screen; the 37 that caught Puff appeared a median 108 px from his height, more than a small Puff can sink in that time).
- **Off-screen warning:** a hazard that is warning but still past the right edge (fast play) shows the "!" marker at the right edge at its height, sliding in and gently pulsing; it hands over to the hazard's own warning as it comes into view.
- **The run is placed in time too:** the generator keeps 1.7 s of travel placed ahead (at least 1360 px); a hazard pick never starts within 0.75 s of travel after the last one ends (a random one becomes a bubble set instead, a scripted one waits); a pick's own spacing (combos, rows of jellyfish) is laid out for 500 px/s and widens with speed; each encounter claims its warning time at Puff's speed (at least its old `lead_px`) for the encounter cap.

**Difficulty ramp** (the developer delegated, 2026-12-05): after the opening a run heats up with distance, 0 at 9,000 px to full at 29,000 px (`generator.heat`). As it heats: a hazard pick that comes too soon is kept for the next pick instead of dropped (50% of the time cold, always when hot), so calm stretches get shorter; the gap between picks shrinks up to 50%; combo picks grow (+20 weight) and a shark + moray combo joins them; nets and jellyfish come less often (−7, −5), sharks, morays, clams and bird bait more (+6, +6, +4, +4) and tigers late (9); sharks swim up to twice as fast, tigers chase up to 1.87×, seabirds dive up to 35% faster, clams close to 44 px. Warnings and the 0.75 s spacing stay as they are. Target, bot sim: a median run of 60-90 s, no hazard more than about 35% of deaths, 40-80 pearls in a good run, about one earned Mega by 60 s.

**Encounter cap:** at most 3 encounters at once (a pick's hazards count as one; warning, active, or due to start soon). A random pick that would make a 4th becomes a bubble set instead; the seabird and the tiger shark wait for room before they warn.

**Fairness invariants (tested):** every hazard warns before it can hit, and at top speed (FEVER at full FLOW, the boost cap or a Mega dash) at least its `warn_ahead_s` before; every combo the generator makes has an answer; the encounter cap holds.

## Bubbles
- Sets of bubbles, radius 8–11 px, in a **formation** (below); the first set is a straight line at mid-height, 1080 px in (the opening's first pick). Bubble sets are placed only by the generator, as its "bubbles" picks (gap scale 0.8 of the pick gap).
- **Formations** (the developer, 2026-12-04: sets must not always be the same shape; the prototype's one 6-bubble wave read as a check mark): bubble sets and pearl trails share one library of named shapes in `data/formations.json`: line, slope up/down, arc up/down, wave (random height and length), zigzag, V, inverted V, column, staircase up/down, double row, cloud, diamond, heart, ring, spiral. Each has a weight and ranges for count (mostly 5–9 points), spacing (about 26–38 px) and size, and some are mirrored or flipped at random. A shape is picked by weight with the run's seed, never the same one twice in a row, and every point stays inside the swim band, 90–405 px (clear of the surface and the floor); a shape too tall for the band is squeezed to fit.
- Gulping every bubble of a set is a **full set**: +5 × (1 + 0.5 × FLOW level) score and one FLOW step. A bubble left behind spoils the set.

## Power-ups
| Power-up | Effect |
|---|---|
| O₂ Tank | Refills O₂ |
| Bubble Shield | Saves you from one hit. Shields don't stack: one taken while shielded refreshes the bubble and gives +5 flat points and a "BONUS!" |
| Mega | Triggers Mega Puff (scripted in the opening) |

Taken by touch (within Puff's radius + 18 px).

## Pearls
- Pearl trails (+2 score each, not raised by FLOW; taken within Puff's radius + 10 px), pearls in clams, buried pearls. Pearls are the currency.
- Pearl trails are laid out in the same formations as bubble sets (see Bubbles); the generator names one or lets the seed pick.
- **Pearl and air-bubble feel** (view only; what counts as taken, and when, is core's and unchanged). Idle: a pearl's shimmer and a bubble's wobble loop at 8 fps, each with its own start frame, speed and bob, and bubbles drift a touch up and sideways; every 4.5 s a light ray sweeps the world at 520 px/s and flashes each pearl 0.2 s as it passes. Magnet look: a pearl within 30 px of its reach hops 7 px away, holds 80 ms, and once core has taken it chases Puff for 0.09 s on a curved path, stretched along its way, popping to 1.25x. Collect: a pearl pops (pearl-pop frames) and a small pearl icon flies to the HUD counter on a curved arc (0.42 s, at most 10 at once, 50 ms apart), and the counter ticks with a punch as each lands; a swallowed air bubble bursts into smaller bubbles that rise, and the air gauge gives a short pulse. The pearl chime climbs one semitone per pearl in a streak (up to 12 steps), starts again after a 0.8 s gap, with a little random detune and volume; no hit-stop and no screen flash. Numbers: `data/views.json`, `data/cues.json` ladders, `data/theme.json` pearl_flight, `data/fx.json`.
- **Clam pearl:** getting 50 px past an open clam's centre without it shutting on you earns an award of 4, one pearl and one escape. A Mega smash gives the award only.
- **Buried pearl:** found when Puff is within 44 px of it along the run, no higher than 75 px above the sand plus its radius, and boosting (jet over 0.3) or in a let-go Mega: an award of 8 and one pearl.
- Earnings target: an early run about 10–25, a good run 40–80+.
- Pick weights (`data/generator.json`): pearl trails 10 (prototype 6), buried pearls 6 (8), bird bait 4 (7, +4 in a hot run), so the bot, which collects nearly everything, earns about 40 per run (median, sim 2026-12-05, seeds 1-100, runs a median 85-88 s); a real player earns fewer.

## Score
Ported from the prototype as it is (`data/score.json`).
- **Score = metres + bonus**, rounded down; a metre is 40 px.
- **Speed bonus:** while the speed multiplier is over 1.3, bonus += seconds × (multiplier − 1) × 4.
- **Awards** (beating a hazard, a clam or buried pearl): the points × (1 + 0.5 × FLOW level), rounded. Earned while the multiplier is over 1.6 or in Mega, an award also steps FLOW up.
- **Flat points**, not raised by FLOW: a trail pearl +2, smashing a net or jellyfish in Mega +2.
- **Full set:** see Bubbles.
- **Run stats** (game-over card and records): bonks, dodges, escapes, pearls, metres and Megas (every Mega start, from a power-up, a full Mega meter or the opening).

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

## Biomes
Look only: the backgrounds change, the run's rules, hazards, pickups and generator never do. Every run starts in the **bay** (where Puff splashes down after the sushi-shop launch) and swims into the **reef** (the painted world in `data/depth.json`): bay from 0 m, a soft cross-fade from 600 to 700 m, reef after. The far and mid paintings cross-fade by distance; the near props change at their place on screen, so the reef sweeps in from the right. The foreground occluders and the small life on the sand change the same way (bay: eelgrass, pilings, mussel rock, anchors, tyres). The sand, light and particles are shared for now. Data: `game/data/biomes.json`.

## Story intro
**Real animation, not comic panels** (the developer, 2026-12-04): played in the engine with the rigged cast, camera moves and cuts; comic only as a light touch (pop-up sound words, an occasional short speech bubble; voices may come later). Eight beats, about 45 s the first time, then Skip and a 5 s short version; beat 5 is the playable tutorial (hold to puff, let go to boost, rhythm), beat 6 the Mega moment. Beats and lines are in the design doc, section 6.2.

## Saved on the phone
Settings (sound, haptics, swap sides, screen shake, hints, warm-up), records (best score and distance, runs, pearls found, bonks, escapes, Megas, skins), pearl wallet, skins, upgrade levels, whether the intro was seen. Versioned.

## Gaps (open, the developer decides)
1. **Skins:** the prototype unlocks skins by score; the design doc now sells them for pearls. Plan: pearls, per the design doc.
2. **Blitz race rules:** how long a race lasts, what "ahead" means (distance at the end, or never passed), what losing costs, and the bonus size.
3. **Great Reef Race:** at what distance, and is it a separate mode or a milestone inside a normal run?
4. **Revive ad vs warm-up:** where does a revived Puff restart, and with how much O₂? (Shields never stack; see Power-ups.)
5. **Lucky Fortune and Lucky Shell:** Lucky Shell adds pearl spawns, Lucky Fortune doubles pearls collected; do both apply (they multiply)?
6. **Soy Sauce Magnet:** pull radius, and does it pull buried pearls?
7. **Chef's Specials before every run** could slow "Again"; show it only once the player can afford one?
8. **Chef's Specials and the run start:** Specials are offered before a run; the chase plays after START. Does buying from the Chef right before he chases Puff need a joke to explain it (e.g. he sells from his boat)?
