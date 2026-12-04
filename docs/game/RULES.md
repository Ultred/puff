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
- Base run speed ramps 265 → 430 with distance.
- O₂ drains all the time and faster while puffing (real inflated puffers use up to 5× the oxygen). At 0 O₂ Puff faints: game over. Drain rates: port from the prototype.
- Big fish are heavier and rise slower.

## Boost
- Jet strength = released air × (2.6 + 0.25 × FLOW level). Bigger puff, bigger boost.
- Speed cap ×2.3 + 0.12 per FLOW level.

## Gulping
- Holding Puff near bubbles pulls them in; pull radius = 70 + 170 × size (70 → 240 px), × Big Gulp upgrade.
- Each gulp plays a rising note (scale C5 → E6) and flies into the O₂ meter.
- **Overflow:** gulping at O₂ ≥ 90 adds +12 to the Mega meter.

## Mega Puff
- Mega meter 0–100. When full, Puff overfills, turns giant and golden.
- Let go: the extra air blasts Puff forward, smashing everything, shrinking back to small over about 4 s (−24/s while boosting). Hold Puff to save it (−4/s).
- Speed during Mega ×1.7 → ×2.5 (above the normal cap); when it runs out it hands over smoothly to a normal boost.

## FLOW and FEVER
- A **chain** is a puff shorter than 1.1 s released within 1.5 s of the previous release. A good rhythm is about 0.38 s puff, 0.33 s release.
- FLOW levels 1–5, each +7% speed and a stronger boost. Level 5 = **FEVER** for 6 s.
- FLOW fades after 3.5 s without a chain.

## Warm-up
- The first 35 s: a hit costs 20 O₂ instead of ending the run, then 1 s invulnerable; Puff can't faint. Off-switch in Settings.

## Obstacles
Few types, each with a clear warning; introduce, develop, twist; never more than about 3 at once.

| Obstacle | Answer | Numbers |
|---|---|---|
| Shark | Puff (bonk it) | Bounces off a big Puff |
| Moray eel | Puff (half a puff is enough) or boost past, or swim above | Red reach zone warns 0.75 s (1.1 s the first time), then lunges 200 px |
| Seabird | Puff (it drops you) or stay deep | Triggers near the surface; shadow warns 0.8 s (1.25 s the first time) |
| Tiger shark | Boost away (puffing won't scare it) | Chases at 1.62× speed; gives up after 9.5 s |
| Giant clam | Stay small and aim for the pearl, or boost through | Closes over 1.6 s with a pearl target line; minimum gap 56 px (96 early) |
| Fishing net | Shrink or dodge | Small slips through |
| Jellyfish | Dodge | Stings at any size |
| Buried pearl | Boost low over glittering sand | A bonus, not a threat |

**Opening** (every run, the tutorial): bubbles, pearls, net, bubbles, jellyfish, bubbles, shark, pearls, moray, bubbles, buried pearl, bird bait, bubbles, clam, Mega, bubbles, Shield, tiger shark. Then random, with combos such as moray + net, tiger + clam, bird + jellyfish.

**Fairness invariants (tested):** every hazard warns before it can hit; every combo the generator makes has an answer; at most 3 hazards active at once.

## Power-ups
| Power-up | Effect |
|---|---|
| O₂ Tank | Refills O₂ |
| Bubble Shield | Saves you from one hit |
| Mega | Triggers Mega Puff (scripted in the opening) |

## Pearls
- Pearl trails (+2 score each), pearls in clams, buried pearls. Pearls are the currency.
- Earnings target: an early run about 10–25, a good run 40–80+.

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

## Blitz
- Blitz appears every 1,000 m for a short race; stay ahead of him through the obstacles for a pearl bonus and a funny reaction.
- Sometimes taunts at game over ("Popped already? Hah!").
- The Great Reef Race at a far distance is the story ending and unlocks Golden.

## Story intro
Eight beats, about 45 s the first time, then Skip and a 5 s short version; beat 5 is the playable tutorial (hold to puff, let go to boost, rhythm), beat 6 the Mega moment. Beats and lines are in the design doc, section 6.2.

## Saved on the phone
Settings (sound, haptics, swap sides, screen shake, hints, warm-up), records (best score and distance, runs, pearls found, bonks, escapes, Megas, skins), pearl wallet, skins, upgrade levels, whether the intro was seen. Versioned.

## Gaps (open, the developer decides)
1. **O₂ drain rates and the score formula** aren't in the design doc. Plan: port them from the prototype as they are.
2. **Skins:** the prototype unlocks skins by score; the design doc now sells them for pearls. Plan: pearls, per the design doc.
3. **Blitz race rules:** how long a race lasts, what "ahead" means (distance at the end, or never passed), what losing costs, and the bonus size.
4. **Great Reef Race:** at what distance, and is it a separate mode or a milestone inside a normal run?
5. **Revive ad vs warm-up and shields:** where does a revived Puff restart, with how much O₂, and does Bubble Shield stack with Rice Ball Shield?
6. **Lucky Fortune and Lucky Shell:** Lucky Shell adds pearl spawns, Lucky Fortune doubles pearls collected; do both apply (they multiply)?
7. **Soy Sauce Magnet:** pull radius, and does it pull buried pearls?
8. **Chef's Specials before every run** could slow "Again"; show it only once the player can afford one?
