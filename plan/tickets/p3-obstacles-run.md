# P3: Obstacles + the run

**Goal:** a full run on the PC: the 7 hazards (and the buried pearl) with their warnings and answers, pickups and pearls, the scripted opening, the seeded generator inside the encounter cap, game over, and a sim that says how runs end. Rules and numbers: `docs/game/RULES.md` (Obstacles, Bubbles, Power-ups, Pearls, Score).

## Built
- **Core:** `game/core/hazards/` (shark, moray, seabird, tiger shark, giant clam, fishing net, jellyfish, slip bands; `HazardField`, registry; every hazard warns by time, 1.2 s ahead at any speed), `game/core/pickups/`, `game/core/run/` (generator with picks, spacing, seabed, the encounter cap, the difficulty ramp; the scripted opening; score and run stats), the run bot in `game/core/bot/` and `tools/sim`.
- **Wiring:** hazard and pickup views from cut art (`game/scenes/actors/`), the painted HUD (`game/ui/hud/`, one-piece air gauge, FLOW pips, status words), game over with the run stats and Again, the posed Puff rig, the painted world.

## Remaining steps
| # | Step | Owner |
|---|---|---|
| 1 | PC feel test: 10+ runs in the game window (`godot --path game --resolution 1280x720`), side by side with the prototype; a short "try this" list (each hazard's answer, the opening, combos, game over) | developer |
| 2 | Read the sim (`tools/sim/run.gd`, 50 seeded runs): nets and jellyfish kill the most; do early runs earn 10 to 25 pearls; tuning inside the agreed targets, logged | balance |
| 3 | Docs sweep, delete this ticket, commit `P3: ...` | main session |

## Acceptance (from the ROADMAP P3 row)
- [x] The 7 hazards and the buried pearl each warn before they can hit and have their answer from RULES.md (tested).
- [x] O₂ Tank, Bubble Shield and Mega power-ups; pearl trails, clam pearls and buried pearls award as RULES.md says.
- [x] The scripted opening plays in order on every run, then random picks with combos.
- [x] The seeded generator: same seed, same run; never more than 3 encounters at once; every combo has an answer (tested invariants).
- [x] Bubble sets and pearl trails use the formations, never the same shape twice in a row.
- [x] Game over at 0 O₂ (after the gasp) or a hit outside warm-up/Shield; the run stats show; Again restarts.
- [x] The HUD shows score, distance, pearls, O₂ and Mega, FLOW, status words and pause.
- [x] `tools/sim` prints median distance, deaths by obstacle and pearls per run for 50 seeds, from the current `game/core` and `game/data`.
- [ ] The developer's PC feel test passes.

## Risks
- **Hazard art vs hitboxes:** hit shapes stay in `hazards.json` and are checked against the cut art in the feel test.
- **Sim bot too good or too bad:** a bot that never puffs (or always does) skews deaths by obstacle; it has the RULES answers with reaction delay and some misses.
- **Jellyfish rule** (small Puff slips past) is kept from the prototype but not yet confirmed by the developer (`PROGRESS.md`).
- **Too much at once in a combo** on a 960 × 540 field once real art is bigger than the placeholders; watch the feel test.
