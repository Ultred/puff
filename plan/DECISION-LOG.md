# Decision log

| Date | Decision | Rejected | By / undo |
|---|---|---|---|
| 2026-12-04 | Workflow copied from Topple (milestones P0–P13, ask once, dev/dev2 build, separate QA, feel on the Redmi, one commit per milestone, push after each commit) | A fresh workflow | Developer asked; edit CLAUDE.md |
| 2026-12-04 | **Stack: Godot 4, typed GDScript, 2D.** Same engine, checks, export and habits as Topple; native 60 fps, audio and haptics; core and run sims headless. iOS through a cloud Mac build | Wrapping the HTML prototype with Capacitor (fastest to a phone, weaker on low-end Android, haptics and ads, a different toolchain from Topple); Expo | Developer, 2026-12-04; undo before P2 at no cost, after that a rewrite of scenes (core rules port either way) |
| 2026-12-04 | Milestone prefix `P<N>`, mapped to the design doc's Phase 1–5 in `ROADMAP.md` | Reusing the design doc's phase numbers (too coarse for one commit each) | Claude; edit ROADMAP |
| 2026-12-04 | **Mechanics from the prototype, UI overhauled.** The prototype's formulas, constants and feel are ported; its screens, HUD and look are not. New direction in P1.5, signed off by the developer | Porting the prototype's UI as is | Developer, 2026-12-04 |
| 2026-12-04 | Code rules enforced by `check.py` (`tools/rules_check.py`): fixed folders with a README each, no 6+ repeated lines, pure core; the folder tree and how to add each kind of thing in `docs/tech/ARCHITECTURE.md`; design doc and prototype moved to `design/`, RULES.md to `docs/game/` | Rules written down only | Developer asked; edit `tools/rules_check.py` |
| 2026-12-04 | Private repo Ultred/puff, commits as Ultred on `master` | Local only | Developer, 2026-12-04 |
