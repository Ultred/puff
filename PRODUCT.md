# Puff: product brief

**What it is.** A landscape endless side-scroller for phones, played with two thumbs: a hyper little pufferfish escapes a sushi restaurant and races through the reef. Left thumb swims up (let go to drift down); right thumb puffs up (big, tough, slow, burns oxygen), and letting go blasts the air out as a speed boost. Every obstacle asks you to be big or to be small and fast. Beat the smug sailfish Blitz. Working name "Puff" (or "Puff: Reef Rush"), checked on both stores at store prep. The design doc is `design/Puff-Game-Design.md`; rules and numbers are `docs/game/RULES.md`.

**Who it's for.** Players who want a calm-but-fast one-more-run game in short sessions, the Alto's Adventure / Jetpack Joyride / Tiny Wings crowd. All ages; not listed as made for children.

**Pillars.**
1. **Size = air = speed.** Everything ties back to the puff and release loop.
2. **Smooth flow, not Flappy Bird.** Steady, floaty movement; no tap-to-flap punishment.
3. **Satisfying from second one.** A forgiving 35-second warm-up, lots of juice, generous early runs.
4. **Every obstacle makes sense.** Each hazard comes from real pufferfish biology and has one clear answer, with a clear warning.
5. **Comedy and character.** Hyper Puff, smug Blitz, Grumpy Crab and Chef Tatsu.

**The run.** Swim, puff, boost; gulp bubbles for O₂; overflow fills Mega; quick puff-and-release rhythms build FLOW up to FEVER. Eight obstacle types, a fixed tutorial opening, then a seeded random reef. Pearls to collect. Blitz races every 1,000 m. Run out of O₂ or get hit (after the warm-up) and it's over.

**Screens.** Story intro (first launch; Skip and a 5 s version after) → Home → Chef's Specials → Run → Pause → Game over → Again or Home. Also How to play, Settings, Records, Crab Shack.

**Progress.** Pearls buy skins and five permanent upgrades at Grumpy Crab's Crab Shack, and one-run boosts at Chef Tatsu's Specials. Beating Blitz in the Great Reef Race unlocks the Golden skin.

**Look.** A full overhaul of the prototype's UI: only its mechanics carry over. The new direction (screens, HUD, menus, type, palette, art style) is set in P1.5 and lives in `docs/art/DIRECTION.md`. The story and the run start are real animation with a light comic touch (pop-up sound words, short speech bubbles). Never gambling or slot visuals.

**Money (decide at store prep).** Planned: rewarded ads (revive once per run, double pearls), one-time Remove Ads, optional cosmetic premium skins. Never loot boxes, gacha or slots (they push the rating to 17+).

**Constraints.**
- Landscape, Android first, then iOS (built on a cloud Mac). Works offline. 60 fps on a mid-range phone (the developer's Redmi is the gate), safe areas for notches.
- The run is deterministic from a seed; physics never decides it.
- Google Play personal account: a 14-day closed test with 12+ opted-in testers before production.
