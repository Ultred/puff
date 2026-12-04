---
name: milestone
description: Run one Puff milestone end to end as the orchestrator (plan, build, QA, feel on the phone, docs sweep, commit) and finish with a "Needs you" list. Use when starting or continuing a roadmap milestone, or when the developer says "continue".
---

# Run a milestone

You are the orchestrator. The rules live in `CLAUDE.md` ("How every milestone runs", "Decision rights"); this is the checklist.

1. **Orient.** Read `plan/PROGRESS.md` "Start here" and "Open", and `plan/DECISION-LOG.md`, then the milestone in `plan/ROADMAP.md` (and its ticket in `plan/tickets/`, if any). Never re-decide what the log already settled. Mechanics come from the prototype; its UI does not.
2. **Plan.** Research only what's new (grep `docs/research/` headings first). Write a ticket only if the ROADMAP row isn't enough: goal, steps with one owner each, acceptance list, risks. Audit only for saves, purchases, ads or the iOS build.
3. **Ask once.** Gather every "Always ask" decision into one `AskUserQuestion` round, the recommendation first. Decide "decide alone" items yourself and log each in `plan/DECISION-LOG.md`.
4. **Build.** Short self-contained briefs to `dev`/`dev2` (Opus for `PuffModel`, the feel and the generator), `art-director` or `balance`; every brief points to `docs/tech/ARCHITECTURE.md` and the code rules in `CLAUDE.md`, says "don't commit", foreground only, leave nothing running, and carries the process rules from `CLAUDE.md`. At most about 3 agents at once, never two on the same files.
5. **Grade separately.** `qa` checks the acceptance list, hunts bugs, and looks for repeats and misplaced files the check can't see; speed and balance need measured numbers. Art and UI go to the developer as pictures. Fix must-fixes; stop after 2 failed rounds on one problem and ask.
6. **Feel on the phone.** Install on the Redmi with a short "try this" list, side by side with the prototype for anything the prototype already does.
7. **Close.** `python check.py`; the docs sweep for what the milestone changed (delete the finished ticket); update `ROADMAP.md`, `HISTORY.md` and `PROGRESS.md`; one commit `P<N>: …` as Ultred, no co-author lines; push to `origin master`.
8. **Report:** what shipped, the QA verdict, the checks run, the docs changed, and a **Needs you** list (sign-offs, phone tests, questions). Then ask the developer to `/clear` and type `continue`.
