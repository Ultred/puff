# Progress

Current state only. The history is in `git log`, `plan/DECISION-LOG.md` and `plan/HISTORY.md`.

## Next session
- **Done, uncommitted (2026-12-05):** FEVER shows on every body drawing. A generic variant layer (`puff_rig.json` "poses.variants", `scenes/actors/puff/body_variants.gd`) swaps each drawing for its FEVER painting at the same size step while FEVER is on: puff-up → `fever_puffup`, boost → `fever_boost`, Mega fierce/charge → `fever_fierce`/`fever_charge` (from `puff_fever_mega.png`). The FEVER idle loops (`fever`, `fever_big`) now stay off while Puff inflates or deflates ("not_while"), so the puff-up and boost show instead; FEVER coming on or going mid-puff-up cuts to the same size step inside a squash. All new frames cut with `alpha_floor` 80 and rigged (hinged fins, face rigid). Tests: `test_fever_never_shows_a_plain_face`, `test_fever_starting_mid_puff_up_keeps_the_size_step`. Feel GIFs in `build/feel/` (fever_cycle, new_frames_idle). `check.py` passes. Commit it as one batch.
- **Left:** the developer's look at `build/feel/fever_cycle.gif` on the PC; the charge↔fierce bridge has no FEVER painting yet, so under Mega + FEVER the hand-over plays the plain bridge frames for ~0.3 s (render a star-eyed `charge_to_fierce` to fix).

## Start here
- **Built:** P0, P1, P2 are done. P3 is wired and playable on the PC: the generator and its combos, all hazards with their warnings (by time, with an off-screen "!" at the edge), pearls, power-ups (a second shield gives a BONUS), the difficulty ramp, the Mega meter earned by skill (Puff shrinks as it ends), FLOW and FEVER, the scripted opening, the run bot and `tools/sim`. The look is painted: the cast as whole poses on one rig (strips for puff-up, boost, charge, FEVER), the Chef's trap, nets, jellyfish, the calm seabed and layered world, the one-piece air gauge, FLOW pips, the rainbow FEVER word, the shield bubble, speed feel, the navy low-air edge (never red). Puff and the cast stay painted 2D (Blender 3D was dropped).
- **Next:**
  1. The developer's PC feel test of P3 (each hazard's answer, the opening, combos, game over) side by side with the prototype; then close P3 (`plan/tickets/p3-obstacles-run.md`).
  2. `balance` reads the sim (`godot --headless --path game -s res://tools/sim/run.gd -- --runs 50 --seed 1`) and tunes inside the agreed targets.
  3. P4: Home, How to play, Settings, Records, Pause, full Game over, versioned saves with the pearl wallet.
- **Open calls (still unresolved):**
  - **Whoosh sound file:** the run start's WHOOSH (the first boost) and the other sound words need a real sound file; P7 audio, until then the word shows without sound.
  - **Blitz's sail:** re-render him with a warm, contrasting sail so he reads on blue water, at his milestone (P6); the decision is logged.
  - **Net deaths (balance note):** nets (and jellyfish) are still the top killers in the sim, about 35 to 40% of deaths each (7 of 20 runs at seed 1); watch it in the feel test before tuning.
  - **Rice Ball Shield and revive (RULES gap 4):** where a revived Puff restarts and with how much O2, and how the Chef's Rice Ball Shield differs from the Bubble Shield.
  - The other open gaps in `docs/game/RULES.md` (Blitz race rules, Great Reef Race, Lucky stacking, magnet radius, Chef's Specials before the Chef's chase), the jellyfish slip rule kept from the prototype, and missing art (app icon, story and biome backgrounds, run-start poses; see `plan/tickets/p1.5-art-pipeline.md`).
- **Before the first store build (P8):** the Godot AI addon (`game/addons/godot_ai`, autoload `_mcp_game_helper`) must not ship: a release preset needs the plugin disabled and that autoload removed together with an `addons/godot_ai/*` exclude (excluding the folder alone would break the autoload at start-up).

## How to work here
- Check before every commit: `python check.py`. Art cutters write staging copies, contact sheets and preview GIFs to `build/art/<tool>/` (never into git); see `art/README.md`.
- Tools in `game/tools/` (screenshot probes on the shared `ShotRun` base, the sim, the pop test) are not exported.
- Check `git status` before touching `game/` or `art/`: other agents edit Puff's art and rig at the same time.
