# Progress

## Start here
- **Now (2026-12-04):** P1 (engine) and P2 (Puff's mechanics, ported from the prototype and wired into a placeholder run with bubbles) are built and QA-passed; `python check.py` passes (72+ tests). **Neither has run on the Redmi yet**: the phone wasn't connected. APK: `build/puff-debug.apk` (export command in CLAUDE.md).
- **Art:** the cast, actions, story poses, hazards, pickups, skins, environments, story backgrounds, every main screen and the run start are concept pictures in `docs/art/references/` (ChatGPT, references only). Locked designs: `docs/art/CHARACTERS.md`. Puff's vector rig parts are being drawn in `art/puff/` (research: `docs/research/character-animation.md`).
- **UI direction (P1.5):** three mock-ups in `docs/art/mockups/index.html`; the developer is comparing them (the ChatGPT screens used "Tank Shop").
- **Next:**
  1. Phone: install on the Redmi, read `[frame]` p95 from logcat, feel test side by side with the prototype (P1 + P2 done when).
  2. Developer picks the UI direction; cut `docs/art/DIRECTION.md` to it.
  3. Puff's rig in Godot from the vector parts, with the "pop test" (research R1–R14), replacing the placeholder circle.
  4. P3: obstacles and the run.

## Open
- The gaps in `docs/game/RULES.md` (developer to decide).
- Ships under Plume & Throttle like Topple? Assumed yes.
