# Puff UI and art direction: A · Painted Planks

**Status: picked by the developer on 2026-12-04** (over B · Shoebox Reef and C · Tank Shop; their mock-ups stay in `docs/art/mockups/` for reference). This is the spec for every screen, the HUD and the props; tokens go to `game/ui/theme/`.

- Mock-up: `docs/art/mockups/direction-a.html` (palette, type and rules); research behind it: `docs/research/ui-direction.md`.
- Cast and world concepts: `docs/art/CHARACTERS.md` and `docs/art/references/` (ChatGPT references only, never shipped). In Painted Planks: `screen-run-planks.jpg` (the HUD) and `screen-home-planks.jpg` (Home on the dock). The other screen pictures used C's props; their layouts carry over, the dressing changes to planks.

## The idea
Puff's world after the escape: **the dock outside the sushi bar and the sea below it**, built from chunky hand-painted wood. Plank signs with nail heads, rope ties, a life ring, hanging wooden tags, chipped paint. Home is on this dock (the Crab Shack hut, the PUFFERFISH wanted poster, the Chef's boat bobbing nearby), and PLAY drifts the camera straight down into the water for "The Chef is back!".

## Art family (shared by the cast, props and UI)
- Inspired by Plants vs. Zombies' **art** only: chunky cartoon shapes, 3–4 px soft dark outlines (warm brown, never black), painted shading from one light (light core, darker rim, one highlight), goofy faces, warm saturated-but-earthy colours. No PvZ names, characters, fonts or recognisable pieces.
- Never gambling or slot visuals, glassmorphism or neon.
- **Crisp on every phone:** vector or 3x art, lossless, Linear + mipmaps (`CLAUDE.md`).
- **Borrowed from B:** a white sticker border round pickups (pearls, power-ups) so they pop off the reef.

## Tokens
- **Palette:** ink `#3A2320`, plank `#B8763E`, dark wood `#7A4A24`, paint cream `#FFF4DC`, sign red `#D9482B`, Puff yellow `#FFC93C`, O₂ water `#3A9BD9`, Mega gold `#F2B630`, kelp `#6E9B3A`, deep water `#1F4F86`.
- **Type:** Titan One (display: titles, big numbers on signs) + Fredoka 500–700 (labels, body, small numbers). Both SIL OFL (`art/CREDITS.md`).
- **Shape:** rounded, slightly wonky planks; chipped paint; rope ties; nail heads at the corners. One 9-slice plank texture makes most panels and buttons.
- **Motion:** signs swing in on their rope and settle (300 ms, one ~8% overshoot); buttons press down 4 px like wood on wood and spring back; nothing dangles or sways during a run.

## HUD (from the research, not from PvZ)
- The left half swims and the right half puffs, so the playfield has no buttons; thumbs rest in the bottom corners and sweep the outer edges, nothing goes there.
- The HUD sits in one transparent row along the top (no sky strip): the **air gauge top-left**, **FLOW** beside it, **score, distance, pearls** as clean text (no plank: Titan One with a dark outline and shadow, the pearl icon beside its count) to the right, **pause** a 44 px wooden float in the top-right corner inside the safe area.
- Air is one painted piece: a driftwood plank with a porthole for the bubble icon, a glass air tube that drains like water (sloshing edge, foam, wet streaks) and a thin Mega groove with a gold fill; FLOW is 5 painted bubble pips that inflate, flash and burst into the rainbow FEVER word, not a number.
- Status words (BOOST!, FAST!, slow, SHIELD!, BONK!) are text only (Titan One, thick ink outline and shadow, slight tilt), popping above-right of Puff for a moment; one word at a time.
- Low O₂: Puff gasps (shocked eyes, paler, gasp bubbles), the gauge brightens and trembles, and the screen edges fade slowly to deep navy; never red, never flashing, no ring round Puff.
- Safe-area insets, anchored, never one phone's pixels.

## Screens
- **Home (on the dock):** the PUFF title on a big painted sign, one big life-ring PLAY right of centre (under the right thumb), best score, farthest distance and pearls on a small board; Crab Shack (the hut itself), Records and Settings smaller. PLAY → the signs swing away and the camera drifts down into the run.
- **Chef's Specials:** the Chef's boat pulls up beside the dock, four dishes on a plank menu with wooden price tags; START big, No thanks small.
- **Game over:** a notice board: score, distance, Bonks, Dodges, Escapes, Pearls, NEW BEST painted stamp, one nudge toward the next buy, Blitz's taunt; **Again** big on the right, **Home** smaller on the left.
- **Crab Shack:** inside the driftwood hut: back, pearl wallet, Upgrades | Skins tabs as hanging tags, Crab with a line, rows with level pips and a price (maxed and can't-afford states shown).
- **Story intro and run start:** real animation in the game's own scenes, comic only as pop-up sound words and short speech bubbles (`docs/game/RULES.md`).

## Risk and how we answer it
Wooden-sign UI is common in mobile games. Ours stays Puff's own through the world (the dock, the wanted poster, the Chef's boat, the Crab Shack hut), the cast's painted look, the sticker-bordered pickups, and jokes in the props (PUFFERFISH wanted, crates stamped FRAGILE).
