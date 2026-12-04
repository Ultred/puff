# PUFF: Game Design Document

**Version:** 0.9 (prototype stage)  
**Date:** December 4, 2026  
**Developer:** Vincent Vinuya  
**Platform:** iOS and Android, landscape  
**Genre:** Endless side-scroller with a one-thumb-per-side, flowing feel (like Alto's Adventure)  
**Prototype:** `puff8.html` (single-file HTML5 canvas), published as the "Puff: landscape prototype" artifact

---

## 1. One-line pitch

> A hyper little pufferfish escapes a sushi restaurant and races through the reef. Puff up to be tough, let go to boost, and beat your smug sailfish rival, Blitz.

**Core idea:** your **size is your oxygen.** Puffing up makes you big and tough, but it's slow and costs air. Letting go blasts that air out as a speed boost. Every obstacle asks you either to be **big** or to be **small and fast**.

---

## 2. Design pillars

1. **Size = air = speed.** Everything ties back to the puff and release loop.
2. **Smooth flow, not Flappy Bird.** Steady, calm movement like Alto's Adventure, with no tap-to-flap punishment.
3. **Satisfying from second one.** An easy warm-up, lots of juice (squash, shake, sound, haptics) and generous early rounds.
4. **Every obstacle makes sense.** Each hazard is based on real pufferfish biology and has one clear answer.
5. **Comedy and character.** Hyper Puff, smug Blitz, Grumpy Crab and Chef Tatsu give the game a personality.

---

## 3. Controls (landscape, two thumbs)

| Thumb | Action | Result |
|---|---|---|
| **Left side, hold** | Swim up | Puff rises |
| **Left side, release** | Drift | Puff sinks gently |
| **Right side, hold** | **PUFF** | Grows big and tough, slows down, uses O₂, gulps nearby bubbles |
| **Right side, release** | **BOOST** | Released air becomes a jet that shoots Puff forward |

Keyboard (for testing): **Arrow Up** = swim, **Space** = puff.  
Setting: **Swap sides** for left-handed players.

---

## 4. Core mechanics

### 4.1 Size and oxygen
- Size `a` runs from 0 (tiny) to 1 (fully puffed). Radius goes from 14 px to 58 px.
- **Small = fast.** The speed multiplier goes from ×1.3 when small to ×0.45 when fully puffed.
- **O₂ drains constantly.** Puffing drains it faster. Run out and Puff faints (game over).
- Based on real biology: an inflated pufferfish uses up to five times more oxygen.

### 4.2 Boost (release)
- When you let go of PUFF, the air you release becomes a **jet**. Bigger puff = bigger boost.
- Jet strength = released air × (2.6 + 0.25 × FLOW level).
- Top speed is capped at ×2.3, plus a little extra per FLOW level.
- Base run speed ramps from 265 up to 430 as distance grows.

### 4.3 Air pickups (gulping)
- **Hold PUFF near bubbles to suck them in.** The pull radius grows with size (70 to 240 px).
- Each gulp plays a rising musical note and the bubble flies into the O₂ meter.
- **Overflow:** gulping while O₂ ≥ 90 charges the **Mega** meter (+12 per bubble).

### 4.4 Mega Puff
- When the Mega meter is full, Puff **overfills with extra air** and turns giant and golden.
- **Let go** and the extra air blasts Puff forward, smashing everything and shrinking until he's small again (about 4 seconds).
- **Hold PUFF** to save the air (it drains slowly).
- Speed during Mega: ×1.7 up to ×2.5. When it runs out, it hands over smoothly to the normal boost.

### 4.5 FLOW combo leading to FEVER
- Chain **quick puff and release** rhythms (puff under 1.1 s, released within 1.5 s of the last one) to build FLOW.
- **FLOW levels 1–5:** each level adds +7% speed and a stronger boost.
- **Level 5 = FEVER** for 6 seconds, the fastest and most intense state.
- FLOW fades if you stop chaining for 3.5 s.
- A good rhythm is about 0.38 s puff and 0.33 s release.

### 4.6 Warm-up (easy start)
- The first **35 seconds** are forgiving: a mistake costs 20 O₂ instead of ending the run, with 1 s of invulnerability, and you can't faint.
- It can be turned off in Settings.

### 4.7 Power-ups (in-run pickups)
| Power-up | Effect |
|---|---|
| **O₂ Tank** | Instantly refills oxygen |
| **Bubble Shield** | Saves you from one hit |
| **Mega** | Instantly triggers Mega Puff (scripted early so players learn it) |

### 4.8 Pearls (currency)
- Pearl trails (+2 score each), pearls inside clams, and **buried pearls** that you find by boosting low over glittering sand.
- Pearls are spent in **Crab Shack** and **Chef's Specials** (see section 8).

---

## 5. Obstacles

Design rules, from Jetpack Joyride and Nintendo's kishōtenketsu approach:
- Few obstacle types, each with a **clear warning**.
- Introduce, then develop, then twist. Never combine more than about 3 at once.

| Obstacle | Answer | Real-world logic | Details |
|---|---|---|---|
| **Shark** | **PUFF** (bonk it) | Predators avoid inflated, spiky puffers | Bounces off a big Puff |
| **Moray eel** | **PUFF** or **BOOST** past, or swim above | Inflating removes grab points | Hides in a rock, warns (red reach zone, 0.75 s, 1.1 s the first time), then lunges 200 px. Half a puff is enough to bonk it. |
| **Seabird** | **PUFF** (it drops you) or stay deep | Birds really do drop inflating puffers | Triggers if you stay near the surface; its shadow warns for 0.8 s (1.25 s the first time) |
| **Tiger shark** | **BOOST** away (puffing won't scare it) | Tiger sharks eat puffers anyway | Chases at 1.62× speed; escape with puff and release rhythm; gives up after 9.5 s |
| **Giant clam** | **Stay small** and aim for the pearl, or **BOOST** through | Squeeze through a closing gap | Closes over 1.6 s with a pearl target line; the gap is wider in early runs |
| **Fishing net** | **Shrink or dodge** | Nets catch big fish | Being small slips through |
| **Jellyfish** | **Dodge** | Stings regardless of size | Steer around it |
| **Buried pearl** | **BOOST low** over sand | Pufferfish blow water jets at sand to find food | A bonus, not a threat |

**Opening sequence** (the same every run, a gentle tutorial):  
bubbles, pearls, net, bubbles, jellyfish, bubbles, shark, pearls, moray, bubbles, buried pearl, bird bait, bubbles, clam, **Mega**, bubbles, **Shield**, tiger shark.  
After that the run is random, with combos such as moray + net, tiger + clam and bird + jellyfish.

---

## 6. Story and characters

### 6.1 Cast
| Character | Role | Personality |
|---|---|---|
| **Puff** | Hero | Hyper, can't sit still, talks in ALL CAPS!!!, zero to 100 in one second. Puffing up is his panic reflex. |
| **Blitz** (sailfish) | Rival | Smug TV star and "Ocean Speed Champion." Winks at the camera, calls Puff **"Balloon."** |
| **Grumpy Crab** | Shopkeeper (Crab Shack) | Lived in the tank next to Puff. Got blown out with him. Sarcastic, impatient, secretly soft. |
| **Chef Tatsu** | Boost seller (Chef's Specials) | Sushi chef with a huge mustache. Couldn't cook Puff, so now he sells to him, still sharpening his knife. |

### 6.2 Story intro: "Today's Special"
**Length:** about 45 s the first time. After that there's a **Skip** button and a **5-second short version**.  
**Dialogue style:** comic speech bubbles.

| # | Beat | Time | What happens |
|---|---|---|---|
| 1 | **Hyper Puff** | 4 s | Sushi counter, small tank. Puff zooms, bonks the glass, bounces. Grumpy Crab sighs next door. |
| 2 | **The TV** | 6 s | "OCEAN SPEED CHAMPIONSHIP!" Blitz rockets past at 110 km/h, winks: *"Too fast for ya."* Puff's eyes turn into stars: *"I… WANNA… BE… FAST!!!"* |
| 3 | **The dream** | 5 s | Over-the-top anime dream: Puff in a tiny cape beats Blitz, the crowd screams, fireworks, a sound-barrier KA-BOOM. Blitz cries. |
| 4 | **Reality** | 5 s | Chef Tatsu writes **"TODAY'S SPECIAL: PUFFERFISH."** He turns, points, *shing!* knife sparkle. Puff goes white: ***"NOOOOO!!!"*** |
| 5 | **Playable panic** (tutorial) | ~15 s | The net reaches in. **"HOLD to PUFF!"**: the net bounces off. **"LET GO to BOOST!"**: BONK, the glass cracks. **"AGAIN! FASTER!"**: rhythm chain, cracks spread, the chef misses in sillier ways. |
| 6 | **Mega moment** | 5 s | One more breath… and more… a golden Mega ball fills the tank. Crab: *"Oh no."* Freeze frame, one water drop… **KRAK-A-BOOOM!** The chef is soaked, wasabi flies, a customer's chopsticks drop in slow motion. |
| 7 | **The launch** | 5 s | Slow-motion flight over the sushi conveyor, then a fast montage: off the chef's hat, through the door curtain, across the dock, past a confused seagull… **SPLASH!** |
| 8 | **The ocean** | 4 s | Underwater, quiet. Blitz zooms past: *"Heh. See you at the reef… BALLOON."* Puff puffs with rage: ***"I'M GONNA BEAT YOU!!!"*** The **PUFF** title slams in and the run starts. |

The intro **doubles as the tutorial**: players learn puff, boost, rhythm and Mega before the real run starts.

### 6.3 The rivalry during runs
- **Blitz races:** Blitz appears **every 1,000 m** for a short race. Stay ahead of him through obstacles to win a pearl bonus and a funny reaction.
- **Game-over taunts:** sometimes Blitz pops up with lines like *"Popped already? Hah!"*
- **Long-term goal:** beat Blitz at **the Great Reef Race** (a far distance) as the story "ending," which unlocks the Golden skin.

---

## 7. Screens and menus

| Screen | Contents |
|---|---|
| **Home** | Title, big Play button, best score / best distance / total pearls, buttons for How to play, Settings, Crab Shack, Records |
| **How to play** | Controls, plus which move beats which obstacle |
| **Settings** | Sound, Haptics, Swap sides, Screen shake, Hints, Warm-up |
| **Records** | Best score, best distance, runs, pearls found, bonks, escapes, Megas, skins collected; reset (needs a double tap) |
| **Crab Shack** *(new)* | Skins and permanent upgrades |
| **Chef's Specials** *(new)* | One-run boosts, shown before each run |
| **Pause** | Resume, Restart, Home |
| **Game over** | Score, stats (bonks, dodges, escapes, pearls), new best or new skin, Blitz taunt, Again and Home |

Saved locally: settings, records, best score.

---

## 8. Economy: pearls

**Expected earnings:** an early run gives about 10–25 pearls; a good run gives 40–80 or more.

### 8.1 Crab Shack (Grumpy Crab): permanent

**Skins** (they used to unlock by score; now they're bought with pearls):

| Skin | Price |
|---|---|
| Sunny | Free (default) |
| Blush | 150 |
| Lagoon | 400 |
| Mint | 750 |
| Grape | 1,200 |
| Golden | Beat Blitz in the Great Reef Race (can't be bought) |

**Upgrades** (5 levels each):

| Upgrade | Effect per level | Cost per level |
|---|---|---|
| **Bigger Lungs** | +8% O₂ capacity | 100, 250, 500, 900, 1,500 |
| **Long Breath** | O₂ drains 6% slower | 100, 250, 500, 900, 1,500 |
| **Mega Tank** | Mega lasts +10% longer | 150, 300, 600, 1,000, 1,600 |
| **Big Gulp** | +12% bubble pull radius | 80, 200, 400, 750, 1,200 |
| **Lucky Shell** | +10% pearl spawn rate | 150, 350, 700, 1,100, 1,800 |

**Crab's lines:**
- Buying: *"Don't pop it."*
- Can't afford it: *"Come back when you're less broke, kid."*
- Upgrade maxed: *"…Fine. That's impressive."*
- Idle: taps his claw impatiently.

### 8.2 Chef's Specials (Chef Tatsu): one run only

| Boost | Effect | Price | Chef's line |
|---|---|---|---|
| **Wasabi Rocket** | Start with a Mega dash | 40 | *"Spicy! Good for… marinating."* |
| **Rice Ball Shield** | Start with a Bubble Shield | 30 | *"Keeps you nice and fresh."* |
| **Soy Sauce Magnet** | Pulls in pearls for 30 s | 35 | *"Everything tastes better with soy."* |
| **Lucky Fortune** | Double pearls this run | 60 | *"A fortune for my favourite… ingredient."* |

If you buy nothing: *"Next time, my little… customer."*

**The split:** Crab = long-term progress (something to save for). Chef = short-term boosts (something to spend now).

> These prices are starting points. Adjust them after playtesting.

---

## 9. Game feel ("juice")
- Squash and stretch on Puff and on every bonk.
- **Hit-stop** freeze frames on big impacts, plus screen shake (can be turned off).
- Particles: bubbles, sand bursts, pearl sparkles, gulp trails into the O₂ meter.
- Layered synthesized sounds: gulp notes rising in pitch, bonk, creak, unlock jingle, rhythm chain notes.
- Haptics on bonks, shields and Mega.
- HUD: glass score card, O₂ bar plus Mega bar, status chips (BOOST, FAST, slow, shield), FLOW meter, pause button.

---

## 10. Market research notes
- Simple pufferfish arcade games already exist, but the hook here is the combination: **size = oxygen = speed**, with puff to tank and release to boost. Re-check the stores before launch.
- References: **Alto's Adventure** (flow and feel), **Jetpack Joyride** (readable obstacles, missions, a sense of humour), **Tiny Wings** (rhythm-based speed).
- Avoid gambling or slot mechanics: they push the App Store rating to 17+ (and R18+ in Australia).

---

## 11. Monetisation (planned)
- **Rewarded ads:** "Watch to revive" (once per run) and "Double your pearls" at game over.
- **Remove Ads:** a one-time purchase.
- **Premium skins** (optional, cosmetic only).
- **No** loot boxes, gacha or slot mechanics.

---

## 12. Decisions log

| Decision | Choice |
|---|---|
| Orientation | Landscape |
| Feel | Alto's Adventure-style flow, **not** Flappy Bird |
| Controls | Left = swim up / drift, right = puff / boost |
| Speed | Small = fast, big = slow and tough, release = boost |
| Mega | Extra air spent on boosting until small |
| Removed | Fork/secret crack, currents and bubble-jet speed-ups, the original Mega rework |
| Difficulty | Easy, satisfying start (35 s warm-up) and a faster overall pace |
| Story setting | Sushi restaurant, "Today's Special: Pufferfish" |
| Rival | **Blitz** the sailfish |
| Dialogue | Comic speech bubbles |
| Intro length | About 45 s the first time, then Skip plus a 5 s version |
| Shop | Crab Shack = skins and permanent upgrades; Chef's Specials = one-run boosts |
| Prices | Set by Claude, adjusted after playtesting |

---

## 13. Roadmap and to-do

### Phase 1: Prototype (current)
- [x] Core puff / boost / swim controls (landscape, two thumbs)
- [x] O₂, Mega, gulping, overflow
- [x] FLOW combo and FEVER
- [x] Researched obstacles, scripted opening, warm-up
- [x] Home, How to play, Settings, Skins, Records, Pause, Game over
- [x] Story intro brainstormed and approved
- [ ] **Build the story intro** (8 beats, playable tutorial, Skip and short version)
- [ ] **Crab Shack** (skins + 5 upgrades + Crab's lines)
- [ ] **Chef's Specials** (4 boosts + Chef's lines)
- [ ] **Blitz** races every 1,000 m, plus game-over taunts
- [ ] Pearl wallet and save data

### Phase 2: Playtest
- [ ] Play 10+ runs on a phone; screenshot anything too hard, slow or confusing
- [ ] Check that the first 30 seconds feel satisfying
- [ ] Check that upgrades feel worth their price; tune the pearl economy
- [ ] Watch 2–3 friends play without explaining anything

### Phase 3: Real app
- [ ] Wrap the game with the same setup used for Topple (cloud builds, no Mac needed)
- [ ] Background music
- [ ] Native haptics, notch safe areas, performance on a low-end Android
- [ ] Safe save data (plus optional cloud save)

### Phase 4: Monetisation
- [ ] Rewarded ads (revive, double pearls)
- [ ] Remove Ads purchase
- [ ] Optional premium skins

### Phase 5: Launch
- [ ] Check the name on both stores ("Puff" or "Puff: Reef Rush")
- [ ] App icon, screenshots, privacy policy, store description
- [ ] Trailer cut from the intro cutscene for TikTok
- [ ] Soft launch on Android, check retention, tune, full release

### Later ideas
- Daily missions ("Bonk 5 sharks," "Reach FEVER twice")
- Great Reef Race ending
- More Blitz encounters and taunts

---

## 14. Prototype file history

| File | What changed |
|---|---|
| `puff.html` | v1: first portrait prototype |
| `puff2.html` | Reef Rush portrait: big vs small obstacles, power-ups |
| `puff3.html` | Two-thumb portrait: hold to grow, move up and down |
| `puff4.html` | Switched to landscape, Alto-style flow |
| `puff5.html` | Small = fast, release = boost, Mega release |
| `puff6.html` | Researched obstacles, warm-up, easier eel and clam |
| `puff7.html` | Gulp air pickups, overflow to Mega, FLOW / FEVER combo |
| `puff8.html` | Home screen, settings, skins, records, pause (**current**) |

### Key tuning values (puff8)
```
Screen        960 × 540, Puff at x=230, surface at y=58
Size          radius 14 → 58 px
Speed         base 265 → 430; small ×1.3, big ×0.45; cap ×2.3 + 0.12/FLOW
Jet           released air × (2.6 + 0.25 × FLOW)
Mega          0–100 extra air; −24/s boosting, −4/s held; speed ×1.7–2.5
FLOW          5 levels, +7% each; level 5 = FEVER 6 s; decays after 3.5 s
Gulp radius   70 + 170 × size
Overflow      O₂ ≥ 90 → +12 Mega per bubble
Warm-up       35 s; a hit costs 20 O₂ + 1 s invulnerable
Moray reach   200 px; warning 0.75 s (1.1 s the first time)
Clam          closes over 1.6 s; minimum gap 56 (96 early)
Tiger         1.62× speed; gives up after 9.5 s
Bird          shadow 0.8 s (1.25 s the first time)
```
