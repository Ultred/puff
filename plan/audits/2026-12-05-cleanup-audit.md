# Cleanup audit (2026-12-05): what is left

The audit's batches were applied on 2026-12-05 (see the "Cleanup" rows in `plan/DECISION-LOG.md` and `git log`). Only what was not done is listed here.

## Follow-up
| # | Item | Owner |
|---|---|---|
| 1 | Split `game/scenes/actors/puff/shield_bubble.gd` (252 lines): the soft body springs into a `ShieldSoftBody` RefCounted. Wait until the Puff rig work lands | P7 (juice pass) |
| 2 | Shared GDScript snippets (L1): the decaying shake in `scenes/fx/speed_feel.gd` and `ui/components/o2_life.gd`, the exp smoothing in `puff_motion.gd`, `bend_idle.gd`, `meter_bar.gd`, the hand-built mouse-ignoring icon `TextureRect`s next to `UiArt.icon`, four manifest loaders, two gradient builders | when next touched |
| 3 | `PuffPoses` fallbacks (L3): the `ball_radius`/`ball_r` aliases and the placeholder disc until `poses.json` exists | when next touched |
| 4 | Look numbers in code (L5) go into `theme.json` / `puff_rig.json` (`o2_life.gd`, `rainbow_word.gd`, `speed_feel.gd`, `puff_motion.gd`) | P7 (juice pass) |
| 5 | Ticket-style ids and two-line `#` comments in code (L6) | when next touched |
| 6 | `docs/art/STYLE-ANCHOR.png` and `docs/art/references/crab.jpg` duplicate files in `art/` (L8); `RULES.md` still carries history in the pick-weights line (L9) | docs sweep |
| 7 | `.mcp.json` still lists the Blender MCP server; CLAUDE.md still describes Blender-built characters, which was reversed (DECISION-LOG: Puff stays painted 2D). The developer settles both together | developer |
| 8 | Release preset without `addons/godot_ai` (excluding the folder alone breaks the `_mcp_game_helper` autoload; the plugin and autoload must go together) | P8 |
| 9 | `art/ui_kit/cut_ui.py` does not reproduce the committed `game/assets/ui_kit` pixels (the committed pieces differ from a fresh cut), so the kit was edited by hand when the old pieces were removed; check the cutter against the sheet before re-cutting the kit | before the next UI kit cut |
| 10 | Superseded approved sources (`art/approved/puff_turnaround.png` etc.) were kept on purpose; unused spare poses and Puff's swim strip are still cut | developer, if clone size or clutter bites |
