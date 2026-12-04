# Progress

## While you slept (2026-12-04, night)
- 2026-12-05: limit reset; the five interrupted agents were resumed where they stopped (art/fx wiring, bend + idle + faces in the rig, depth test, sprite cuts + mark removal, face overlays with blinks/mouths). A researcher is vetting the 20 open-source game-AI tools the developer pasted (docs/research/open-source-tools.md); anything that installs code or an MCP waits for the developer's yes.
- Usage limit reached mid-session. Agents still running at that point (their work is uncommitted until checked): re-cut Puff poses without painted marks + sprite frames/previews (art/sprites/), face overlays with blinks and mouth layers (art/faces/), idle bend + sprite/face playback in the rig (game/scenes/fx/bend/, game/scenes/actors/puff/), real hazard/pickup/VFX art in the run, the depth test scene (game/tools/depth_test.tscn).
- Next session: run `python check.py`, commit each finished piece separately, QA it, then relaunch the game and open the previews (art/sprites/preview_*.gif, art/faces/preview.gif, build/depth/).
- Waiting on you: small-Puff sizing by area (drawn ~25% smaller than his hitbox?), whether "identical at rest" is fine while Puff bends, jellyfish small-squeeze rule, Chef's Specials vs the Chef chase.

## Start here
- **Now (2026-12-04):** P0, P1 and P2 are done on the PC (the P2 feel test is with the developer). P1.5's direction (A · Painted Planks) is done; its art pipeline is in progress (`plan/tickets/p1.5-art-pipeline.md`). P3's core is committed (d7c4a7a): hazards, generator, encounter cap, opening, pickups, formations, score and stats.
- **Running now (other agents, uncommitted):** P3's QA must-fixes (double bubbles, the clam pearl's link, the first-warning flag, `pass_px` from one source) and the wiring into the run with the real HUD, game over and the posed Puff; art cutting in `art/`. Check `git status` before touching `game/` or `art/`.
- **Next:**
  1. Finish and QA the P3 wiring; the developer's PC feel test of P2 and P3 together, side by side with the prototype.
  2. Run bot + `tools/sim` (median distance, deaths by obstacle, pearls per run); `balance` reads it.
  3. Cut hazards, pickups and the UI kit from `art/approved/`, replacing the placeholder views and SVG stand-ins.
  4. Prompts for the missing art (Game over, Crab Shack, Chef's Specials, full-size biome layers, story backgrounds, app icon); the developer renders them.
  5. Close P3 (`plan/tickets/p3-obstacles-run.md`), then P4.

## Open (the developer decides)
- **Jellyfish:** a small Puff slips past its tentacles, kept from the prototype. Keep it?
- **Chef's Specials before every run vs the Chef chasing Puff** at the run start: buying from the man who's about to net you needs a joke (he sells from his boat?) or a different seller; and should Specials show only once the player can afford one (RULES gaps 7–8)?
- **Studio:** ships under Plume & Throttle like Topple; assumed yes.
- **Art:** environments and story backgrounds need full-size renders; `art/approved/app-icons.png` is really the props sheet (no app icon yet); see the art ticket's known gaps.
- The other gaps in `docs/game/RULES.md`.
