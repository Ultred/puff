# Working on Puff

Puff is a landscape endless side-scroller for Android and iOS: a hyper pufferfish escapes a sushi restaurant and races through the reef. Puff up to be big and tough, let go to boost, beat the smug sailfish Blitz. It ships under the studio **Plume & Throttle**; never show the developer's name or handle in anything players see. **At the start of every session, read the "Start here" block in `plan/PROGRESS.md`.** The brief is `PRODUCT.md`, the rules and numbers are `docs/game/RULES.md`, the plan is `plan/ROADMAP.md`.

The workflow is copied from Topple (`C:\topple\CLAUDE.md`), which copied it from Bugshot and Lewis Crawl.

**The developer's design doc is `design/Puff-Game-Design.md`** (they edit it alongside the prototype). When it changes, re-sync `PRODUCT.md`, `docs/game/RULES.md` and `plan/ROADMAP.md` to it, and list anything unclear or contradictory as a gap in `docs/game/RULES.md`. The prototype `design/Puff_ landscape prototype.html` (canvas, one file; `puff8.html` in the design doc) is the reference for **mechanics and feel only**: port its formulas and constants; don't re-invent them. **Its UI and look are not the spec** (the developer, 2026-12-04: "a very good overhaul"); screens, HUD, menus and art get a new direction in P1.5, signed off before they're built.

## Stack (decided 2026-12-04, see `plan/DECISION-LOG.md`)
- **Godot 4.7.2, typed GDScript**, 2D, landscape, exported to Android first, iOS through a cloud Mac build (no Mac of our own).
- The run is deterministic: a seeded generator places obstacles and pickups; Godot physics is never used for gameplay.

## Where files go
- **Product brief:** `PRODUCT.md`. **Rules and every number:** `docs/game/RULES.md`, the single source of truth; change it first, then data and code.
- **Plans:** `plan/`: `PROGRESS.md` (the handoff), `ROADMAP.md` (milestones with "done when"), `DECISION-LOG.md`, `HISTORY.md`, `LATER.md`. A ticket, if needed, goes in `plan/tickets/` titled with its milestone (`p3-obstacles.md`). An audit that isn't one milestone's goes in `plan/audits/YYYY-MM-DD-<kind>-audit.md` and ends with a Follow-up list, each finding owned by a milestone.
- **Game:** the Godot project in `game/`. The full tree, the layers and "how to add a hazard, pickup, upgrade, screen, platform feature or save field" are in `docs/tech/ARCHITECTURE.md`; read it before adding a file. In short: `autoload/` (the only globals), `core/` (pure rules), `data/` (every number and string as JSON), `scenes/` (the view), `ui/` (theme, components, screens, HUD), `platform/` (services with a fake), `assets/` (built, never hand-edited), `tests/`, `tools/`.
- **Art and sound sources:** `art/`, `audio/`; log every third-party asset and font with its licence in `art/CREDITS.md`.
- **Docs:** `docs/`, one folder per kind: `docs/game/` (RULES.md), `docs/tech/` (ARCHITECTURE.md), `docs/research/` (findings with sources), `docs/art/` (the UI and art direction). No loose files in `docs/`.
- **The developer's files:** `design/Puff-Game-Design.md` (the design doc) and `design/Puff_ landscape prototype.html`; only the developer changes them.
- **Repo scripts** (not the game): `tools/` (`rules_check.py`, release scripts).

## Code rules: organized, no repeats, future-proof
`python check.py` enforces the first three; the rest are checked in review and by `qa`.
- **Organized.** Every file has one home from the tree above, and every main folder has a one-line `README.md` saying what goes in it. The root holds only `CLAUDE.md`, `PRODUCT.md`, `CHANGELOG.md`, `check.py` and the git/lint configs. A new kind of folder is added on purpose (to `docs/tech/ARCHITECTURE.md`, its README and the lists in `tools/rules_check.py`), never by dropping files somewhere.
- **No repeats.** Before writing a function, search `core/shared/`, `ui/components/` and `scenes/fx/` for one that does the job; extend it with a parameter rather than fork it. The second time logic is needed it becomes a shared helper or base class (`Hazard`, `Pickup`, `Screen`). Any 6 identical code lines in two places fail the check; a real exception goes in `tools/dupes_allow.txt` with its reason.
- **Pure core.** `game/core/` never touches nodes, the scene tree, input, files, global random or the clock; the check fails if it does.
- **Content is data.** A new hazard, pickup, upgrade, skin, special, line or string is a data entry plus at most one handler; nothing branches on an id.
- **One source per fact:** a number in one JSON, a colour in `data/theme.json` (read through `ui/theme/`), a font in `ui/theme/`, player-facing text in `data/strings.json` (ready for translation), a rule in `docs/game/RULES.md`.
- **Built to last:** stable string ids for anything saved or counted (never array positions); versioned saves with a migration and a test per change, and a newer save is kept, never wiped; a fixed-step core so 60/90/120 Hz phones play the same run; layout anchored to safe areas, never one phone's pixels; every platform service behind an interface with Android, iOS and fake versions, so PC, tests and the sim run with no store or ads.
- **Before closing a milestone,** a `qa` pass also looks for near-repeats the check can't see (same logic, different names) and anything placed outside its home.

## Rules
- **Docs hold the current state, not history.** Edit in place; delete finished tickets and audits. The record is `plan/DECISION-LOG.md`, `plan/HISTORY.md` and `git log`.
- **Research uses recent sources:** the year in queries, the last 2 years preferred, older ones labelled background.
- **Core never depends on the engine's scene tree.** `core/` takes inputs (swim held, puff held, delta) and returns state; scenes only read it and draw.
- **Game logic never uses global random** (`randf()`, `randi()`): pass a seeded `RandomNumberGenerator` so runs and sims are repeatable.
- **Fixed step for the model.** `PuffModel` and the generator step at a fixed rate (`_physics_process`), so a 120 Hz phone plays the same run as a 60 Hz one.
- **Every balance number goes in `game/data/`**, loaded once; tests and the sim read the same file.
- **Typed GDScript everywhere** (untyped-declaration warnings set to error in project settings). No `if id == "shark"` branches: each obstacle, power-up, upgrade and Chef's special is one table entry plus one handler.
- **A file past about 250 lines** gets split by topic the next time it's touched. One job per file.
- **Saves carry a version from day one,** with a migration for every format change.
- **Tests only where they matter:** size/O₂/speed/jet, Mega, FLOW and FEVER, warm-up, each obstacle's answer, the generator's combo limits, pearls, upgrades and prices, Chef's specials, Blitz races, saves, purchases. They would fail if the behaviour broke. No filler.
- **Fairness rules from `docs/game/RULES.md` are tested invariants:** every obstacle warns before it can hit, every combo has an answer, no more than about 3 hazards at once.
- **Look:** the art style (characters, props, world) is inspired by Plants vs. Zombies: chunky, goofy, thick soft outlines, painted, handmade; never copied (no PvZ names, characters, fonts or assets). Only the art: screen layouts and the HUD are designed for a two-thumb runner on their own merits.
- **Characters are painted 2D from the approved ChatGPT art** (the developer, 2026-12-05: the Blender 3D route was dropped as too slow): Puff and the cast are the approved ChatGPT poses cut out and rigged in Godot (one body per clearly different state, bend for idle life, blended swaps). **Every expression is a whole ChatGPT drawing** of the character, rendered as an edit of the approved design so it stays very close to it; code never cuts, moves or pastes eyes, brows or mouths between drawings (the developer, 2026-12-05). Every new pose or expression is rendered from the attached approved sheet so it stays on-model, and is signed off against it at game size and in a 100% crop.
- **Every other visual asset comes from ChatGPT** (the developer, 2026-12-04): UI pieces, hazards, pickups, props, backgrounds, effects and icons are generated in ChatGPT image chats (the cast in the "Create Character Sheet" chat so they stay on-model), as large isolated renders on a transparent background (PNG with real alpha; the developer, 2026-12-05), falling back to a flat white background cut out by `art/*/cut_*.py` tools only when ChatGPT returns it opaque. Claude never draws game art (no hand-made SVG or code-drawn art); code may only lay out, tint, animate and add effects on top. Every new render matches the style anchor, the approved hazards sheet `art/approved/hazards.png` (hand-inked, paper grain, visible brushwork, never clean or glossy; prompt block in `docs/art/references/chatgpt-prompts.md`); a render that drifts cleaner is redone, not used. Prompts and sources are kept in `art/<kind>/source/` and `docs/art/references/chatgpt-prompts.md`.
- **One style anchor:** every new render must match the approved hazards sheet `art/approved/hazards.png` (loose hand-inked lines, paper grain, visible brushwork, warm muted palette; never clean, vector or glossy). Attach or reference it in every prompt (block in `docs/art/references/chatgpt-prompts.md`); a render that drifts cleaner is redone, not used.
- **Crisp on every phone, never pixelated or blurry** (the developer, 2026-12-04): game art is at least 3x the 960 × 540 grid (a full Puff ≥ 350 px across), imported lossless with Linear + mipmaps (soft far background layers may be 2x and VRAM-compressed), and drawn at 1/3 scale, so it stays sharp on 1440p screens. **The characters must look like the approved ChatGPT art** (the developer, 2026-12-04): the approved sheets in `art/cast_raster/approved/` are the reference every pose and face is checked against; the painted marker look is the point. Check a 100% crop on the Redmi before signing art off.
- **Characters move as one continuous body, never jumping between animations** (the developer, 2026-12-04): one layered rig per character driven by the model's continuous values (size, speed, jet, FLOW), breathing, blinks and fin flutter running under everything, every state change blended or tweened (with a little overshoot), faces swapped behind a blink or squash, the same outline weight and scale in every state. Rules and timings: `docs/research/character-animation.md`. A new UI and art direction, not the prototype's (teal case, glass HUD card, cards under the canvas). Until `docs/art/DIRECTION.md` is signed off, build with plain placeholders and copy no prototype styling. The story and the run start are real animation (the rigged cast moving in the game's own scenes), not comic panels; only a light comic touch: short pop-up sound words (BOING!, WHOOSH!) and an occasional small speech bubble. Never gambling or slot visuals, never AI-looking art. Check fonts' licences and log them in `art/CREDITS.md`.
- The developer is on **Windows** (PowerShell). Scripts must be cross-platform (GDScript tools or Python), never `.sh`.
- **Git:** commits as **Ultred** (`95512299+Ultred@users.noreply.github.com`, repo-local config). Work on `master`, push to `origin master` after each commit. No co-author or session trailers.
- **Code comments are one line,** phrased naturally, only for a non-obvious why. No ticket IDs in code comments.
- **No secrets** in the repo, a build or chat (keystore passwords, ad IDs, Apple keys go in local files that git ignores, `.secrets/`).

## Commands
- Check (before every commit, must pass): `python check.py` (folders, repeats and pure core, data, import, gdlint, GUT tests). In Git Bash `godot` is the shim `~/bin/godot`; in PowerShell it's `godot.cmd`. Until P1 creates `game/project.godot`, only the folder, repeat and data checks run.
- Simulate: `godot --headless --path game -s res://tools/sim/run.gd -- --runs 50 --seed 1` (prints median distance and run length, deaths by obstacle, pearls per run). Always runs the current `game/core` and `game/data`, never a copy.
- Phone build: `godot --headless --path game --export-debug "Android" ../build/puff-debug.apk`, then `adb install -r build/puff-debug.apk`.

## Running processes and the phone
1. One copy only of the editor, a headless run or an export; check what's already running first.
2. Everything started for a test gets stopped when it ends, children included (Windows: `taskkill /PID <pid> /T /F`).
3. Tests and sims run in the foreground only, wrapped in a timeout (`timeout 300 godot --headless …`).
4. Never copy the repo to test it; use `git worktree` or `git show <ref>:<file>`.
5. Phone tests run on the developer's USB-connected Redmi through `adb` (install, launch, screenshots, `adb logcat -s godot`); ask before uninstalling anything.
6. Subagents follow the same rules; put them in every brief that runs Godot, an export or the phone.

## How every milestone runs
A typical milestone is **plan → build → QA → feel on the PC → commit**. The `/milestone` skill is the checklist.
1. **Orient.** Read `plan/PROGRESS.md` and `plan/DECISION-LOG.md`, then the milestone in `plan/ROADMAP.md`.
2. **Research only what's new.** Grep `docs/research/` headings first; save new findings with sources there.
3. **Ticket** (only when the milestone needs more than its ROADMAP entry): goal, steps with one owner each, acceptance list, risks. Check the idea against `PRODUCT.md`'s pillars first.
4. **Audit only when needed:** saves, purchases, ads, the iOS build. One read-only `Plan` agent.
5. **Ask once.** Every decision that's the developer's goes in one `AskUserQuestion` round, the recommendation first. Nothing gets built before approval.
6. **Build.** `dev` / `dev2` with short briefs that point to ROADMAP or ticket sections and say "don't commit", foreground only, leave nothing running. Sonnet by default, Opus per spawn for `PuffModel`, the swim and puff feel and the generator. At most 2–3 agents at once.
7. **Grade separately.** `qa` checks the acceptance list and hunts bugs, briefed without the builder's self-report. Speed and balance claims need measured numbers (frame times from logcat, sim output); no numbers, no PASS. Fix must-fixes; stop after 2 failed rounds on one problem and ask. `balance` reads sim results for tuning changes.
8. **Feel first, on the PC** (the developer, 2026-12-04, like Topple): anything whose value is how it feels (the swim, the puff, the boost, the bonk, FLOW) gets a rough version in the PC game window (`godot --path game --resolution 1280x720`; W or Up = swim, Space = puff, the mouse is one finger) with a short "try this" list before it's hardened. Compare it side by side with the prototype. The phone (Redmi) comes back for frame times and touch at P8 and before store builds.
9. **Docs sweep** of only what the milestone changed: `PRODUCT.md`, `docs/game/RULES.md`, `ROADMAP.md` (tick it), `HISTORY.md` (one row), `PROGRESS.md` (current state only); delete the finished ticket.
10. **Commit once** per finished milestone, titled `P<N>: …`, and push. Then ask the developer to `/clear` and type `continue`.

## Decision rights
- **Decide alone and log** (one row in `plan/DECISION-LOG.md`: what, the rejected option, how to undo): tuning numbers inside an agreed target (the first 30 seconds feel generous; an early run earns about 10–25 pearls, a good one 40–80; prices may move ±25% from the design doc), test fixes that keep a test's intent, doc wording, tool and agent choices, step order inside a milestone.
- **Decide and report in the next message:** a reorder or split of a milestone's steps.
- **Always ask** (a click question, the recommendation first): art and sound sign-offs, story beats, character lines and new mechanics players see, the RULES.md gaps, the name, saves, purchases, ads and prices outside the target, pushes to a store, money, store and legal items, anything destructive.
- **Grill first:** big-decision suggestions go through the `grill` agent before acting.
- **Continuous mode:** work keeps going and stops only for click questions, approvals and phone tests.
