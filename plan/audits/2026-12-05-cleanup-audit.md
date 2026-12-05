# Cleanup audit (2026-12-05): what is left

The audit's batches were applied on 2026-12-05 (see the "Cleanup" rows in `plan/DECISION-LOG.md` and `git log`). Only what was not done is listed here.

## Follow-up
| # | Item | Owner |
|---|---|---|
| 2 | Shared snippets left (L1): the two gradient builders (`depth_fx.gd` soft dot, `hud.gd` vertical shade) differ in kind and stay | when next touched |
| 4 | Look numbers in code (L5) go into `theme.json` / `puff_rig.json` (`o2_life.gd`, `rainbow_word.gd`, `speed_feel.gd`, `puff_motion.gd`) | P7 (juice pass) |
| 6 | `docs/art/STYLE-ANCHOR.png` duplicates `art/approved/hazards.png` (docs name it in eight places); `RULES.md` still carries history in the pick-weights line (L9) | docs sweep |
| 7 | `.claude/settings.local.json` (local, ignored) still enables the dropped `blender` MCP server | developer |
| 8 | Release preset without `addons/godot_ai` (excluding the folder alone breaks the `_mcp_game_helper` autoload; the plugin and autoload must go together) | P8 |
| 9 | `art/ui_kit/cut_ui.py` does not reproduce the committed `game/assets/ui_kit` pixels (the committed pieces differ from a fresh cut), so the kit was edited by hand when the old pieces were removed; check the cutter against the sheet before re-cutting the kit | before the next UI kit cut |
| 10 | Superseded approved sources (`art/approved/puff_turnaround.png` etc.) were kept on purpose; unused spare poses and Puff's swim strip are still cut | developer, if clone size or clutter bites |
