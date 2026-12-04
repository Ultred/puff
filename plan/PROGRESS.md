# Progress

## While you slept (2026-12-05)
- 3D Puff research is done: docs/research/consistent-character.md. Plan: a ChatGPT 4-view turnaround → an AI 3D service makes the shape only (Tripo, which has a fish auto-rig, vs Meshy; ~$20/month each; nothing runs on your RX 6600) → the colour is the approved ChatGPT painting projected onto it in Blender → shape keys for small/half/full, a spike mesh, 6–8 bones for tail and fins → into the 2D game through one SubViewport with a toon look and a brown outline; the eyes and mouth stay painted 2D. Biggest risk: keeping the paint feel in 3D. A ~10-day test decides it.
- Your decisions for 3D: (1) sign up and pay for Tripo and/or Meshy (try both on the same views for a few dollars, then keep one); API keys go in .secrets/; (2) OK the rule change: shape from an AI 3D service and scripts may build geometry, but every pixel of colour still comes from approved ChatGPT art (the doc has the wording).
- Night check-in: a plain, calm sand strip from ChatGPT (art/approved/sand_strip.png) is going in as the seabed; it's softer and less inked than the hazards, so your sign-off. QA is checking the world and hazards build.
- 2026-12-05 later: committed the calm painted world (darker grade, low single seabed band, pearl mounds, no mirrored seam) and the animated hazards (Chef's trap, tiled net with bulge, jellyfish pulse). Look at build/world/calm_*.png and build/hazard_anim/compare_*.png, trap_close_snap.gif.
- Puff goes 3D (your call): the ChatGPT face/sprite work for Puff is stopped; its half-finished files are backed up outside the repo (not committed). Research running: docs/research/consistent-character.md.
- Your calls: (1) the trap looks shut but the rule leaves a 56 px gap: make it really close, or draw the jaws slightly apart? (2) A thinner seabed (10–14%) needs gameplay data: field.floor_y 480 and halved seabed waves; OK? (3) Seagull smaller (~85–90 px wide) so it doesn't dwarf Puff?
- Shipped: Godot AI plugin + 6 Godot skills + the character-design skill and our own `puff-character-art` skill; cleaner HUD (one row, text-only score/pearls, ChatGPT O2/Mega/alarm icons); status words as outlined text; Puff face overlays (eyes, mouths, blinks; previews art/faces/preview.gif, blink_*.gif); research docs/research/character-design.md.
- New ChatGPT sheets to look at: art/approved/sprites/chef_trap.png (the Chef's trap you picked for the closing gap), jelly_swim.png, clam_chomp.png (kept as spare decoration), art/approved/hud-icons.png.
- Running: the Chef's trap, jellyfish and net animations in the run; the calm, darker, muted world (Puff the brightest thing); research on calm backgrounds (docs/research/calm-backgrounds.md).
- Your one manual step for Godot AI: Editor Settings → Plugins → godot_ai/mcp_client_scope = project, telemetry off, Godot AI dock → Configure (Claude Code), restart Claude Code in C:\puff and approve.
- Questions: Blitz is blue on blue water (research says make his sail show in every pose: OK to re-render?); set up ChatGPT saved references (@puff-ref etc.) in your account?

## While you slept (2026-12-04, night)
- Shipped overnight: the depth test scene (`godot --path game --resolution 1280x720 res://tools/depth_test.tscn`, keys 1–9, screenshots in build/depth/); idle life by bending the painted Puff (feel test `res://tools/feel_test.tscn`, GIFs in build/feel/: feel_ab.gif, idle_all.gif); near-invisible swap squash. New background renders for your sign-off: art/approved/bg-shallows-mid.png, props-near.png (more coming: seabed, occluders, shadow, light shafts and caustics on black).
- Question (QA): the net and jellyfish art is drawn ~4x wider than their hit band (hit ±18 px; drawn ±65–71 px), so Puff can overlap the picture a lot before it counts. Slim the art (draw them narrower) or widen the hit area (harder game)? Recommendation: slim the art a little and widen the hit a little so they meet.
- To sign off: hazard fix renders art/approved/hazard-fixes.png (moray striking up and peeking, empty/closed clam — they came out pinker than the blue approved clam — and a sting spark); background renders bg-shallows-mid.png, props-near.png, seabed-strips.png, occluders.png.
- Your yes needed: install the vetted tools (docs/research/open-source-tools.md): the Godot AI editor MCP (needs `uv`, runs code on your PC, lets me screenshot and drive the running game) and 7 Godot skill files from gamedev-skills. Nothing is installed yet.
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
