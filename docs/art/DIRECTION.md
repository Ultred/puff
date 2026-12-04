# Puff UI and art direction (DRAFT)

**Status: waiting for the developer's pick.** Nothing here is signed off; until it is, builds use plain placeholders (`CLAUDE.md`, "Look").

- Mockups: `docs/art/mockups/index.html` (all three side by side), then `direction-a.html`, `direction-b.html`, `direction-c.html` for each one's palette, type and rules. Open them in a browser; the art is SVG drawn in code (`mockup-kit.js`), no images.
- Research behind it: `docs/research/ui-direction.md`.

## What all three share

**One art family, inspired by Plants vs. Zombies' look only:** chunky cartoon shapes, 3–4 px soft dark outlines (warm brown or plum, never black), painted shading from one light (light core, darker rim, one highlight), goofy faces (Puff's two mismatched eyes, Crab's unibrow, Tatsu's moustache and knife sparkle, Blitz's wink), warm saturated-but-earthy colours. No PvZ names, characters, fonts, seed packets, sun counter or other recognisable pieces. The world is Puff's: the sushi bar, its tank, the dock, the reef. Never gambling or slot visuals; no glassmorphism or neon.

**One HUD skeleton, from the research (not from PvZ):**
- The left half swims and the right half puffs, so the playfield has no buttons. Thumbs rest in the bottom corners and sweep the outer edges; nothing goes there.
- Everything sits on the **sky strip above the waterline** (top ~44 px of 390): **O₂ + Mega top-left** above Puff, **FLOW** in the strip, **score, distance, pearls** to the right, **pause** a 44 px target in the top-right corner inside the safe area (hard to hit by accident).
- O₂ is a long bar with 10 ticks (bright fill on a dark track); Mega is a separate thinner gold bar; FLOW is 5 pips, not a number.
- Status words (BOOST, FAST, slow, shield, BONK) pop above Puff for a moment, where the eyes are.
- Low O₂: the bar flashes red **and** a red ring sits round Puff; no full-screen tint.
- One word at a time in a run; the cast's comic lines live in menus, shops and game over.
- Safe-area insets (44 px at the sides in the mocks), anchored, never one phone's pixels.

**Screens:** Home leads with one big Play (right of centre, under the right thumb) and best score, farthest distance and pearls; How to play, Settings, Records and Crab Shack are smaller. Game over: score, distance, Bonks, Dodges, Escapes, Pearls, new best, one nudge toward the next buy, Blitz's taunt; **Again** big on the right, **Home** smaller on the left. Crab Shack: back, pearl wallet, Upgrades | Skins tabs, Crab with a line, rows with level pips and a price (maxed and can't-afford states shown).

## The three options

### A · Painted Planks
The dock outside the sushi bar, built from chunky hand-painted wood: plank signs with nail heads, rope, a life ring to play, hanging wooden tags for menus, a wooden float for pause; the specials board says PUFFERFISH.
- **Palette:** ink `#3A2320`, plank `#B8763E`, dark wood `#7A4A24`, paint cream `#FFF4DC`, sign red `#D9482B`, Puff yellow `#FFC93C`, O₂ water `#3A9BD9`, Mega gold `#F2B630`, kelp `#6E9B3A`, deep water `#1F4F86`.
- **Type:** Titan One (display) + Fredoka 500–700, both OFL.
- **Shape:** rounded, slightly wonky planks; chipped paint; rope ties. **Motion:** signs swing in and settle (300 ms overshoot); buttons press down 4 px like wood on wood.
- **Strengths:** the most solid and readable boards over the water; cheap to build (one 9-slice plank texture does most of it). **Risk:** wooden-sign UI is common in mobile games, so it's the least distinctive of the three.

### B · Shoebox Reef
A kid's school diorama of the ocean: cardboard box, torn construction paper, masking tape, and the cast as thick stickers with a white cut border. Puff is on a popsicle stick on Home; game over is Puff's report card with a gold star.
- **Palette:** plum ink `#34253A`, cardboard `#C9A27A`, sticker white `#FFFBF0`, tape `#F3E6B5`, paper blue `#3E7CC2`, deep paper `#26508A`, coral pink `#F2708A`, orange `#F59A3C`, leaf green `#7DBB4B`, star yellow `#FFD24A`.
- **Type:** Gluten (display) + Sniglet 400/800, both OFL.
- **Shape:** torn or scissor-cut edges, flat paper layers with soft drop shadows, white sticker borders on anything tappable or collectable. **Motion:** stickers slap on (scale 1.15 → 1, 200 ms); paper layers wobble on 2-frame stop-motion; the score flips like a paper counter.
- **Strengths:** the most obviously handmade and least AI-looking; the white sticker border makes pickups and the cast pop off any background. **Risk:** the diorama is a frame story (whose shoebox?) less tied to the sushi-bar premise; Gluten is quirky, so long text needs Sniglet.

### C · Tank Shop (recommended)
The restaurant's fish-tank corner and the props around it: a chalkboard specials menu (PUFFERFISH crossed out, "sold out"), manila price tags on string for buttons, an enamel badge to play, corked glass tubes for O₂ and Mega, a cork for pause, gold sign-painter's lettering on the tank glass, a plastic castle ornament on the reef floor, and Blitz gloating from the little TV from the story intro.
- **Palette:** ink `#2E2220`, chalkboard `#2F3A33`, chalk `#F4F1E8`, manila tag `#F2D9A6`, cork `#B98A5A`, enamel red `#C9452F`, enamel cream `#FBF3E0`, gold leaf `#C99A3B`, tank glass `#8FCFB8`, deep water `#1B4E73`.
- **Type:** Shrikhand (display) + Grandstander 500–900 (labels, numbers, chalk), both OFL.
- **Shape:** real props with painted shading; chalk is the only thin line. **Motion:** tags swing once when tapped and settle; chalk writes itself on (250 ms stroke reveal); the tubes slosh when a bubble lands; nothing dangles during a run.
- **Strengths:** every UI piece is an object from Puff's first home, so the story's joke (he's on the menu) and the cast (Tatsu's board, Blitz's TV, Crab's crates) are in the furniture; the most distinctive in a store screenshot. The HUD mock also shows the busiest state (puffed big, bonking, gulping, low O₂) and stays readable.
- **Risk:** the most prop types to draw (board, tags, tubes, badge, cork, TV); chalk must stay at 14 px or larger and numbers are always Grandstander 900, never a chalk effect.

## Recommendation: C · Tank Shop

1. **It fits the premise best.** Puff escapes a sushi bar; C's UI is that sushi bar's tank corner, so the comedy (PUFFERFISH "sold out", Blitz on the TV, the crab's FRAGILE crates) lives in every menu without extra screens or text.
2. **It's the most Puff's own.** A's wooden signs are a common mobile look; B's diorama is charming but could be any game's. C is hard to mistake for anything else, and it is clearly not PvZ (no garden, no seed packets, no wooden lawn signs).
3. **It reads well in the run.** Corked tubes say "air" at a glance; the enamel score plate and the chalk FLOW board sit on the sky strip like A's and B's, with the same thumb-safe skeleton.
4. **It carries the story.** The intro starts in this tank by this specials board; Home is the same place, so every return to Home is a small reminder of the chef.

Worth borrowing whichever is picked: B's white sticker border round pickups (pearls, power-ups) for readability over the reef.

## Once picked

The developer's pick (and any changes) goes in `plan/DECISION-LOG.md`; this file then drops the other two options and becomes the signed-off spec: tokens to `game/ui/theme/`, the two fonts to `art/CREDITS.md`, then P4 builds the screens and HUD in it.
