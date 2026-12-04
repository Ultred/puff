# P3: Obstacles + the run

**Goal:** a full run on the PC: the 7 hazards (and the buried pearl) with their warnings and answers, pickups and pearls, the scripted opening, the seeded generator inside the encounter cap, game over, and a sim that says how runs end. Rules and numbers: `docs/game/RULES.md` (Obstacles, Bubbles, Power-ups, Pearls, Score).

## Built
- **Core (committed, d7c4a7a):** `game/core/hazards/` (shark, moray, seabird, tiger shark, giant clam, fishing net, jellyfish, slip bands; `HazardField`, registry), `game/core/pickups/` (pearl trails, clam and buried pearls, O₂ Tank, Bubble Shield, Mega, bubble streams, formations), `game/core/run/` (generator with picks, spacing, seabed and the encounter cap; the scripted opening; score and run stats). Data in `game/data/` (`hazards.json`, `pickups.json`, `field.json`, `formations.json`, 18 formations). Tests per hazard answer and the fairness invariants.
- **QA must-fixes (being fixed now):** double bubbles; the clam pearl's link to its clam; the first-warning flag; `pass_px` from a single source in data.
- **Wiring into the run (in progress):** placeholder hazard and pickup views (`game/scenes/actors/hazards/`, `pickups/`), the Painted Planks HUD (`game/ui/hud/`) on the run, game over with the run stats and Again; the posed Puff (`scenes/actors/puff/`) replaces the placeholder circle.

## Remaining steps
| # | Step | Owner |
|---|---|---|
| 1 | Finish the must-fixes and the wiring; `python check.py` passes | dev, dev2 |
| 2 | QA re-check of the must-fixes and the acceptance list below (no builder self-report in the brief) | qa |
| 3 | PC feel test: 10+ runs in the game window (`godot --path game --resolution 1280x720`), side by side with the prototype; a short "try this" list (each hazard's answer, the opening, combos, game over) | developer |
| 4 | Run bot (`game/core/bot/`) and `tools/sim/run.gd`: 50 seeded runs, median distance and run length, deaths by obstacle, pearls per run | dev (Opus) |
| 5 | Read the sim: is any hazard an outlier killer, do early runs earn 10–25 pearls; tuning inside the agreed targets, logged | balance |
| 6 | Swap the placeholder hazard and pickup views for cut art from `art/approved/hazards.png` and `pickups.png` (see `p1.5-art-pipeline.md`); white sticker border on pickups; warning visuals stay code-drawn (reach zone, shadow, target line, "!" marker) | dev2 |
| 7 | Docs sweep, delete this ticket, commit `P3: …` | main session |

Steps 4–5 can run while 3 waits on the developer; step 6 can land after the feel test.

## Acceptance (from the ROADMAP P3 row)
- [ ] The 7 hazards and the buried pearl each warn before they can hit and have their answer from RULES.md (tested).
- [ ] O₂ Tank, Bubble Shield and Mega power-ups; pearl trails, clam pearls and buried pearls award as RULES.md says.
- [ ] The scripted opening plays in order on every run, then random picks with combos.
- [ ] The seeded generator: same seed, same run; never more than 3 encounters at once; every combo has an answer (tested invariants).
- [ ] Bubble sets and pearl trails use the formations, never the same shape twice in a row.
- [ ] Game over at 0 O₂ (after the gasp) or a hit outside warm-up/Shield; the run stats show; Again restarts.
- [ ] The HUD shows score, distance, pearls, O₂ and Mega, FLOW, status words and pause.
- [ ] `tools/sim` prints median distance, deaths by obstacle and pearls per run for 50 seeds, from the current `game/core` and `game/data`.
- [ ] The developer's PC feel test passes.

## Risks
- **Hazard art vs hitboxes:** the cut art won't match the placeholder ellipses; hit shapes stay in `hazards.json` and get checked against the art when it lands.
- **Sim bot too good or too bad:** a bot that never puffs (or always does) skews deaths by obstacle; give it the RULES answers with reaction delay and some misses.
- **Jellyfish rule** (small Puff slips past) is kept from the prototype but not yet confirmed by the developer (`PROGRESS.md`).
- **Too much at once in a combo** on a 960 × 540 field once real art is bigger than the placeholders; watch the feel test.
