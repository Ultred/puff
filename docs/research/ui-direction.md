# UI and art direction research (P1.5)

Researched 2026-12-04 for `docs/art/DIRECTION.md`. Sources from 2025–2026 are marked as current; older ones are marked **background** (classic talks and interviews that are still the best primary source on the point).

The developer's steer (2026-12-04): a full overhaul of the prototype's UI; the art style is inspired by Plants vs. Zombies (chunky cartoon shapes, thick soft outlines, painted shading, goofy expressive faces, a warm handmade feel). PvZ sets the **look only**, not the screen layouts, HUD behaviour or menus, and nothing is copied (no names, characters, fonts, seed-packet layout, sun counter or recognisable assets). Layouts come from what works for a landscape two-thumb runner.

## 1. HUD placement in a landscape two-thumb game

| Finding | Source | Date |
|---|---|---|
| Landscape play is two-handed, like a controller, so its UX differs from portrait one-hand reach maps. | Unity, "Mobile UI design best practices, part 1" (blog.unity.com/en/games/mobile-ui-design-best-practices-part-1) | background |
| Show only what's essential right now; no more than 5–6 active controls; primary actions in the thumb zone (bottom corners), secondary info such as score at the top centre or collapsible. Touch targets at least 44 × 44 pt; text under 18 pt reads poorly on a phone; high-contrast UI for sunlight; design "for the player at arm's length, in mixed lighting". | Epic Games, "Designing for mobile in Fortnite" (dev.epicgames.com/documentation/fortnite/designing-for-mobile-in-fortnite) | current docs, 2025 |
| Thumb-zone map: natural reach for primary actions; stretch zone for secondary; hard-to-reach corners for interrupting or destructive actions so they aren't hit by accident. Secondary info (health, currency, timer) on the upper-left scan path. Visible feedback within 80–120 ms reads as far more responsive than 200 ms+. | eJaw, "How mobile game UX/interface design drives player retention in 2026" (ejaw.net) | March 2026 |
| Screens grew from under 4" (2010) to 6.5"+ (2025); one-handed reach coverage fell from ~80% to ~50–60%. | same eJaw article, citing Hoober | March 2026 |
| Sky kept controls from "blocking the game's graphics or interface" and used "subtle interface rings in each corner, which expand and contract"; "the best design is a nudge, rather than a leash". | Apple Developer, "Behind the Design: Sky: Children of the Light" (developer.apple.com/news/?id=zm47it7t) | background (2020) |

**What it means for Puff.** The whole left half is swim and the whole right half is puff, so the game screen has no on-screen buttons except pause. Thumbs rest in the two bottom corners and sweep up the outer edges, so:
- All HUD lives on the **sky strip above the waterline** (the top ~44 px at 390 px tall; the prototype's surface line is 58/540 of the height). It's not playfield, so it hides nothing.
- **O₂ and Mega top-left**, straight above Puff (who sits at about a quarter of the width): the eye already lives there, and it's the upper-left scan path.
- **Score, distance and pearls top-right**, read between moments, not mid-dodge.
- **Pause top-right, inside the safe area**, a 44 px target: it interrupts the run, so it goes where a resting thumb can't hit it by accident.
- **Status words (BOOST, FAST, slow, shield) pop above Puff** for a moment, because that's where the player is looking.
- The seabird warns with its shadow on the water, below the strip, so the HUD never hides that warning. The strip stays slim (no second row) for the same reason.
- Layout anchors to safe areas (notches sit at the left or right edge in landscape): a 44 px side inset in the mockups.

## 2. Meters read at a glance

| Finding | Source | Date |
|---|---|---|
| Peripheral vision loses detail, form and colour; use big, stark elements with brightness changes, not colour alone. A reasonably sized bar gives about 10 recognisable fill states. Single characters are readable in the periphery, multi-digit numbers aren't. Crowding: space elements apart. Motion and pulses are what the periphery notices. | Robert Tilford, "Perceiving without looking: designing HUDs for peripheral vision", Game Developer (gamedeveloper.com/design/perceiving-without-looking-designing-huds-for-peripheral-vision) | background (2016) |
| In intense moments players get tunnel vision; bring the information into the area they focus on instead of making the eye travel. | arXiv 2408.01991, glanceable in-game visualisations | 2024 |

**What it means for Puff.** O₂ is a long bar with 10 tick marks (one tick = 10%), filled with a bright colour on a dark track, so the level reads from brightness and length, not hue. Mega is a separate, thinner gold bar under it, so the two never look alike. FLOW is 5 discrete pips, not a number. Low O₂ pulses the bar **and** puts a ring round Puff (motion, where the eyes already are), instead of a full-screen tint that would hide the reef.

## 3. Words on screen

| Finding | Source | Date |
|---|---|---|
| George Fan's 10 tutorial tips: teach by doing; "a maximum of eight words on the screen at any given moment"; messages shouldn't interrupt play; tips only for players who struggle; characters' looks should say what they do. | Game Developer, "GDC 2012: 10 tutorial tips from Plants vs. Zombies creator George Fan" | background (2012) |

**What it means for Puff.** In a run: one-word status signs only. The cast's comic lines (Crab, Chef Tatsu, Blitz) belong in menus, the shops and game over, never over the playfield.

## 4. Menus and shops with character

| Finding | Source | Date |
|---|---|---|
| Jetpack Joyride's UI shows the most-used functions up front and hides the rest in sub-screens; the store went through many iterations; the humour is in the characters and gadgets. | Luke Muscat, "Depth in Simplicity: The Making of Jetpack Joyride", GDC 2012; Engadget store-evolution gallery (2012) | background |
| Crossy Road's characters are the collectible and the pitch: coins earned in play unlock them, money is an optional shortcut; one consistent, iconic art style (voxels) made it recognisable. | Pocket Gamer.biz, "Making of Crossy Road"; Wikipedia | background |
| Alto's Odyssey: minimal, "timeless" design; muted parallax backgrounds separate the layers you play on from scenery. | Pocket Gamer interview; The Next Web (2018) | background |
| Apple Design Awards 2025 game winners: Balatro (Delight and Fun), PBJ: The Musical (Innovation), DREDGE (Interaction), Art of Fauna (Inclusivity), Neva (Social Impact), Infinity Nikki (Visuals). | developer.apple.com/design/awards/2025; Apple Newsroom, June 2025 | 2025 |
| Google Play Best of 2025: Chants of Sennaar (Best Indie), DREDGE (Best on Play Pass), Candy Crush Solitaire (Pick Up & Play). | blog.google, "Google Play's best apps, books and games of 2025"; Pocket Gamer.biz | Nov 2025 |

**What it means for Puff.** Home leads with one huge Play and the three numbers players care about; How to play, Settings, Records and Crab Shack are smaller, one tap away. Skins are shown as Puff himself, wearing the colour. Game over carries the joke (Blitz's taunt) and one nudge toward the next purchase ("Lucky Shell is 63 pearls away"). Balatro's poker/casino look is a reminder of what to avoid: nothing that reads as cards, chips, reels or slots.

## 5. Handmade, not AI-looking

| Finding | Source | Date |
|---|---|---|
| 2026 graphic design trends: texture, warmth and "tactile rebellion"; "personality, warmth and unmistakably human design". | Creative Bloq, "Texture, warmth and tactile rebellion: the big graphic design trends for 2026" | 23 Dec 2025 |
| Indie devs expect "more stylised and hand-crafted games" in 2026, and both uptake of and pushback on AI in development. | Creative Bloq, "10 ways 2026 will be a turning point for game design, according to indie devs" | late 2025 |
| Player backlash over AI art in 2025: Clair Obscur: Expedition 33 lost its Indie Game Awards Game of the Year over AI placeholder textures; Anno 117, Black Ops 7, Fortnite and Crimson Desert drew complaints. | PC Gamer, TechSpot, Kotaku, Creative Bloq coverage | 2025 |
| Hand-drawn UI traits: imperfect lines, sketchy icons, paper textures, handwritten type, playful annotations. Anti-AI craft: "hand-built sets, stitched texture, analogue surfaces… physical collage, ink". | daisyUI trends, "Playful and illustrated UI" (trends.daisyui.com); Creative Market, "Texture, haptics and clutter aesthetics" | 2025 |

**What it means for Puff.** What reads as AI-made: glossy airbrushed gradients, perfect symmetry, too much detail, uniform lighting, mushy small text. What reads as made by hand: one consistent line weight, slightly wonky shapes, flat or two-step painted shading, real materials (wood, paper, chalk), limited palettes, jokes only a person would write. All three directions are built from these.

## 6. The Plants vs. Zombies look: why it works (look only)

| Finding | Source | Date |
|---|---|---|
| Characters are designed gameplay first, character second, so the look says what the thing does (Nintendo's approach); George Fan made each character's look represent its function. | N. Collman, "A game that scales" (McMaster, 2013); Wikipedia, George Fan; GDC 2012 tips above | background |
| The cartoony style is "bold and colorful, drawing interest at a single screenshot". | Inverse, "15 years ago, the perfect tower defense game changed gaming forever" | 2024 |
| Plants vs. Zombies: Replanted (Oct 2025) praised for its "excellent visual upgrade"; PopCap answered AI concerns by saying all the art was touched by hand. | GamingBible review (22 Oct 2025); GamingBolt | Oct 2025 |
| EA is reworking PvZ 3's art style after pulling it from stores in Oct 2024, with art direction the focus. | Sportskeeda; EA Motive blog | 2025 |

**Our read of what makes the style work** (analysis from the above and the games themselves, applied to Puff):
1. **Thick, soft, dark outlines** (warm brown or plum, never pure black) give every character and prop a silhouette that survives a busy background. Our mocks use 3–4 px at phone size.
2. **Simple, chunky volumes** with **painted shading from one light direction**: a light core, a darker rim and one white highlight. No glossy reflections.
3. **Goofy faces carry the comedy**: oversized eyes (Puff's two eyes are different sizes), heavy eyebrows, small mouths, one prop gag per character (Crab's unibrow, Tatsu's moustache and knife sparkle, Blitz's wink).
4. **Warm, saturated-but-earthy colours**: sunny yellows, coral reds, kelp greens and wood browns, kept apart from the gameplay blues so the cast pops off the water.
5. **UI as physical objects** in the world (signs, tags, boards), so menus feel part of the place. This is a styling choice; the layouts underneath follow sections 1–4.
6. **A joke in the props** (a specials board with PUFFERFISH crossed out, NO REFUNDS on the crab's counter, a report card), never in the run's HUD.

**Not copied:** no PvZ names, characters, logos or fonts; no seed-packet cards, sun counter, lawn grid or Crazy-Dave-style talking-at-the-edge pattern. Fonts are OFL Google Fonts chosen for Puff (section 7). The world is Puff's: the sushi bar, its fish tank, the dock and the reef.

## 7. Fonts checked

All six fonts used in the mockups are in Google Fonts' `ofl/` folder (SIL Open Font Licence 1.1), checked on 2026-12-04: Titan One, Fredoka (A); Gluten, Sniglet (B); Shrikhand, Grandstander (C). The picked pair gets a row in `art/CREDITS.md` when it enters the game.
