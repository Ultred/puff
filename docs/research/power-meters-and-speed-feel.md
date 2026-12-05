# Special-power meters and speed feel (Mega meter, FEVER speed)

Researched 2026-12-05. Open question from playtest: after a Mega, the meter refills fast (bubbles are plentiful, +12 per gulp at O2 >= 90), so Mega stops feeling special; and at FEVER/Mega speed things get very fast.

**Honest limit up front:** I found almost no published numbers for how often a runner's special meter should fire. The Jetpack Joyride GDC talk page, Alto, Subway Surfers (fandom wiki returned 402) and Dashy Crashy pages gave no meter data I could open. The numbers below are marked *(mine)*: proposals to tune with `tools/sim`, not findings.

## Recommendation (read this)

**Meter (ranked, all numbers mine):**
1. **Skill-fed meter with a rising cost.** Mega fills mostly from risky or skilled play (perfect boost release, FLOW level-ups, near-misses past a warned hazard), gulping at O2 >= 90 only trickles (+2 to +3, not +12). Each Mega in one run needs more: 100, then 150, then 200 points. A hit costs 25 points. If nothing is added for 8 s, it leaks 2 per second. Target: 1 Mega in a good run's first minute, 2 to 3 in a very long run.
2. **Tie it to FEVER.** Mega only fills while FEVER is active (or FLOW is at the top level); +10 per gulp there, 0 outside. One FEVER (6 s) can add about 40 to 60, so a Mega takes about 2 FEVERs. Strong link between the two systems; a bigger change to RULES.md.
3. **Keep overflow, add diminishing returns and a lockout.** +12 for the first 3 overflow gulps, then +6, then +3 (resets after 5 s without an overflow gulp); the meter is locked at 0 for 15 s after a Mega ends. Smallest rule change, but still pickup-fed, so least "earned".

**Speed (all of it is presentation, none of it changes the model):** keep the play field fixed; sell speed on the background and the edges. Details in section 2.

## 1. Meters: what the evidence says

| Claim | Conf. | Source | Quote |
|---|---|---|---|
| Downwell's "gem high" is a meter that fills from a repeated action (collecting gems) to a threshold, gives a doubling bonus, then **decays** and must be refilled from zero; the decay pushes the player to play faster and riskier *(background, 2015)* | medium | [Downwell design analysis, Game Developer, 2015-11-18](https://www.gamedeveloper.com/design/downwell-design-analysis) | "After getting gems your 'gems bar' fills up to 100 gems. After that, you become 'gem high' and all gems you get in that state are doubled. But the bar slowly decreases and when it reaches 0 you will have to collect 100 gems again to enter this state" |
| Downwell also pays for **skill chains**, not pickups: the combo breaks if you touch the ground *(background, 2015)* | medium | same page | "You will get +100 gems for 8 kills in a row without touching the ground." / "Awesome risk-reward mechanics - mainly because of a combo system." |
| Tiny Wings' fever is skill-triggered and lost on a mistake (three perfect slides to start, an imperfect one ends it); it is described as the biggest scoring source. The start and end rules come from a search summary of other guides, which I did not open; only the second quote is from a page I opened | low (rules) / medium (value) | [iMore Tiny Wings tips, 2018-03-07](https://www.imore.com/tiny-wings-top-10-tips-tricks-and-cheats-help-you-fly-higher-and-nest-faster) | "Fever Mode racks up a heck of a lot of points, possibly more than any other task you can perform." |
| Jetpack Joyride uses its vehicles as **pace breakers** (rare, empowering moments inside the run), and a player-bought item with a clear payoff attracts players *(background, a design write-up of the 2011 game)* | low | [Adrian Crook, design breakdown](https://adriancrook.com/?p=4709) | "Built around the vehicles acting as pace breakers" and "the vehicles are fun and empowering, and there are many missions based around their usage." |
| Subway Surfers power-ups are time-boxed, capped at 30 s (Jetpack 25 s), and some stack (a hoverboard timer pauses during a Jetpack) | low | search snippet of [Subway Surfers wiki](https://subwaysurf.fandom.com/wiki/Power-Ups); the page itself returned HTTP 402, so **not opened** | (snippet only) |
| Super meters in fighting games are normally filled by doing things in the game (dealing damage), not by waiting; Punch-Out's Star Punch is a simple meter used for risk and reward | low | search snippet of a Game Developer-style article; the page returned 404, **not opened** | (snippet only) |

### What I take from this (mine, not findings)
- **Fill from skill, not from a plentiful pickup.** Downwell and Tiny Wings tie their boosts to a skilled action. Puff's current fill, a gulp that happens all the time, is the opposite; that matches the playtest complaint.
- **Decay or loss keeps it honest.** Downwell's bar leaks; Tiny Wings' fever ends on a mistake. A hit that costs charge gives Puff the same pressure.
- **Rising cost per use** is a standard way to keep a power rare in a long run; I found no checked source that names it, so treat it as a design opinion.
- **Telegraph "almost full"** (mine, common practice, unchecked): at 80 percent the meter bar pulses, Puff's glow warms, a soft rising hum; at 100 percent a clear "ready" cue. Do not fill the screen at 80 percent; the HUD is already busy.
- **Anti-spam:** the lockout after Mega, the rising cost and the leak. Nothing that needs a timer the player must read.
- **Payoff moment:** the big beat is the start (a short slow-down or freeze frame, a flash, a sound) and the end (a deflate with a visible countdown for the last 1 s). *(mine)*

## 2. Speed feel at high speed

| Claim | Conf. | Source | Quote |
|---|---|---|---|
| The standard toolkit for faking speed is camera shake, FOV change, motion blur and sound | medium | [80.lv, "How To Make Game Characters Feel Lightning-Fast", 2025-11-20](https://80.lv/articles/how-to-make-game-characters-feel-lightning-fast) | "Camera shake, FOV changes, motion blur, and sound cues can make movement feel much faster than it really is." |
| Radial blur plus FOV (90 to 140 degrees) plus particles fakes extreme speed in a 3D engine | medium | [80.lv, fake extreme speeds in UE5, 2024-06-14](https://80.lv/articles/see-how-you-can-fake-extreme-speeds-in-unreal-engine-5) | "Unless you measure the movement speed precisely, I think most people would be fooled by the effect alone." |
| A shipped high-speed game maps FOV and screen-edge lines to speed, and uses coloured edge effects per movement type, keeping one visual language | medium | [Project Haste, Game Developer](https://gamedeveloper.com/programming/how-wall-running-and-high-speed-movement-works-in-project-haste) | "FOV changes mapped to the change in velocity of the player, dash lines that scale based on player speed, and changing color depending on the current movement ability." |
| Too much of these techniques becomes chaotic | medium | [Operation Sports, 2026-02-12](https://www.operationsports.com/why-is-speed-so-hard-to-capture-in-racing-games/) | "if you go too far in any of those aspects, it starts to become too chaotic to enjoy for longer periods." |
| Faster movement needs more view ahead; Sonic's camera is kept narrow so the player always sees what is coming *(background, 2015)* | medium | [Itay Keren, Scroll Back, Game Developer](https://www.gamedeveloper.com/design/scroll-back-the-theory-and-practice-of-cameras-in-side-scrollers) | "a narrow window is designed to keep Sonic in the center of the screen at all time, as the player must always maintain a clear vision of what's quickly coming ahead." |
| Visual-vestibular conflict (tilt, bob) causes discomfort even in 2D *(background, 2015, already in `depth-and-atmosphere.md`)* | medium | same Keren article | "conflicting sensory signals (Visual vs. Vestibular) may lead to discomfort and nausea, and though it's worse in 3D (especially VR), it is still very much in effect in 2D games" |
| In runners, reaction time is tied to speed and players need to recalibrate when it changes; rest blocks should come before the most intense challenges *(background, 2016)* | medium | [Marcelo Raimbault, Studying Gameplay Progression on Runners, 2016-11-23](https://gamedeveloper.com/design/studying-gameplay-progression-on-runners) | "When players die and restart the game, they are used to a different play speed, implying in different reaction times." |
| Competitive players want little or no motion blur because it costs clarity (the PC Gamer article itself would not load; this is from a search summary, not opened) | low | [PC Gamer](https://pcgamer.com/why-people-hate-motion-blur-in-videogames) | (not read) |

**Is full-screen motion blur a mistake in a dodge game?** My conclusion, from the sources above: yes for the play layer. No source I opened tests this in a 2D dodge game, so this is reasoned, not measured. The sources say speed cues work (FOV, edge lines, particles, shake, sound), and that blur overused hurts clarity. A dodge game needs the hero and hazards sharp.

### Set for Puff, ranked (mine; reasoned from the rows above, to be tested on the Redmi)
1. **Cues at the edges and behind the play, not on it.** Speed lines only in the outer 15 to 20 percent of the screen and behind the hero's lane band; they never cross a hazard or the hero. Alpha scales with speed and is capped.
2. **Background-only motion:** layers 0 to 3 scale up 1 to 3 percent and the far layers get a horizontal or radial smear (a blur shader or stretched sprites). Hero, hazards, pickups and HUD are never blurred. Fits the "no camera zoom on the play field" rule in `depth-and-atmosphere.md`.
3. **Particles stretched along x** and faster near bubbles (these also gave the "near objects move faster" cue).
4. **Sound and haptics carry part of it** (a rising wind or whoosh; a short haptic on FEVER start), because they cost no readability. See `audio.md`.
5. **Shake only as a short pulse** at FEVER and Mega start and on a smash (about 80 to 150 ms, a few px), never continuous; no tilt or bob.
6. **Chromatic streaks:** only as a faint fringe in the edge band, if at all; skip on the play layer.
7. **Keep reaction time fair as speed rises:** the generator should scale spacing with speed so the warning-to-hit time stays constant (about the same seconds, not the same pixels). Test with the existing "every obstacle warns before it can hit" invariant at top speed. Also check the speed stack: FLOW 5 x +7 percent and FEVER +12 percent is +47 percent if added or about +57 percent if multiplied; decide which and cap it. A rest gap before a FEVER or Mega start is common practice per the runner article above.

## Disagreements and gaps
- **No hard numbers** for "Mega per run", no meter-fill data from Jetpack Joyride, Subway Surfers, Sonic Dash, Alto, Ridiculous Fishing or Dashy Crashy. Searched; nothing openable. All numbers in the recommendation are mine, to be tuned in the sim.
- Pages I could not open: the Subway Surfers wiki (HTTP 402), the "What Makes A Good Super Move" article (404), PC Gamer motion-blur (body missing), the GDC Vault Jetpack Joyride talk (search result only).
- Speed sources are mostly 3D racing and first-person games; transfer to a 2D side-scroller is my judgement.
- Ridiculous Fishing, Sonic Dash and Hill Climb: no usable source found.

## Sources
- [Downwell design analysis, Game Developer, 2015](https://www.gamedeveloper.com/design/downwell-design-analysis)
- [iMore Tiny Wings tips, 2018](https://www.imore.com/tiny-wings-top-10-tips-tricks-and-cheats-help-you-fly-higher-and-nest-faster)
- [Adrian Crook, Jetpack Joyride design breakdown](https://adriancrook.com/?p=4709)
- [80.lv, game characters feel lightning-fast, 2025-11-20](https://80.lv/articles/how-to-make-game-characters-feel-lightning-fast)
- [80.lv, fake extreme speeds in UE5, 2024-06-14](https://80.lv/articles/see-how-you-can-fake-extreme-speeds-in-unreal-engine-5)
- [Project Haste, Game Developer](https://gamedeveloper.com/programming/how-wall-running-and-high-speed-movement-works-in-project-haste)
- [Operation Sports, speed in racing games, 2026-02-12](https://www.operationsports.com/why-is-speed-so-hard-to-capture-in-racing-games/)
- [Itay Keren, Scroll Back, Game Developer, 2015](https://www.gamedeveloper.com/design/scroll-back-the-theory-and-practice-of-cameras-in-side-scrollers)
- [Raimbault, Studying Gameplay Progression on Runners, 2016](https://gamedeveloper.com/design/studying-gameplay-progression-on-runners)
- Not opened (snippet only): [Subway Surfers wiki](https://subwaysurf.fandom.com/wiki/Power-Ups), [PC Gamer motion blur](https://pcgamer.com/why-people-hate-motion-blur-in-videogames)
