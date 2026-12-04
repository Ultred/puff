# Puff roadmap

Milestones follow `design/Puff-Game-Design.md` (v0.9, 2026-12-04); its Phase 1–5 groups are in the second column. Each milestone ends playable on the PC (the Redmi from P8); commits are titled `P<N>: …`. P0 (the HTML prototype, puff8) is done and is the spec for mechanics; its UI is being replaced (P1.5).

| # | Phase | Milestone | Done when | Est. |
|---|---|---|---|---|
| P0 | 1 | Prototype + plan | HTML prototype with the full loop; workflow, brief, rules, roadmap, stack decision; repo on GitHub. | done |
| P1 | 3 | Engine on the phone | Godot 4 project in `game/` (2D, landscape, 960 × 540 base, stretch to fit with safe areas), Android export and debug keystore, GUT and gdlint, `python check.py` passes; two thumb zones and a placeholder Puff on a scrolling reef; a frame logger prints p95 frame time. | 1 wk |
| P1.5 | 1 | UI + art direction | `docs/art/DIRECTION.md`: researched references, 2–3 directions as mockups (Home, HUD during a run, Game over, Crab Shack) at phone landscape size, the developer picks one; type, palette, HUD layout, motion rules. Nothing from the prototype's UI carried over. | 1 wk |
| P2 | 1 | Core loop (**go/no-go**) | `core/PuffModel` (size, O₂, speed, jet, swim and drift, gulp, overflow, Mega, FLOW and FEVER, warm-up) with every number in `game/data/` ported from the prototype, GUT tests; bubbles to gulp. Side by side with the prototype on the PC it feels the same or better; 60 fps. | 2 wk |
| P3 | 1 | Obstacles + the run | The 8 obstacles with their warnings and answers, power-ups, pearls (trail, clam, buried), the scripted opening, the seeded generator with combo limits (fairness invariants tested), game over; the run bot and `tools/sim` report median distance and deaths by obstacle. | 2–3 wk |
| P4 | 1 | Screens + saves | In the P1.5 direction: Home, How to play, Settings (Swap sides included), Records, Pause, Game over; versioned save with the pearl wallet; HUD (score, O₂ + Mega bars, status chips, FLOW meter, pause). | 2 wk |
| P5 | 1 | Shops | Crab Shack (skins for pearls, 5 upgrades) and Chef's Specials (4 boosts) with their lines; the sim shows early runs earn 10–25 pearls and good runs 40–80, and the first skin and upgrade come within the first few sessions. | 2 wk |
| P6 | 1 | Blitz + story intro | "The Chef is back!" run start (every run, ~2.5 s, Home drifts into the run, the net BOING, the WHOOSH is the first boost); Blitz races every 1,000 m and game-over taunts; the 8-beat intro with comic bubbles, the playable tutorial, Skip and the 5 s version; the Great Reef Race and Golden skin. | 3 wk |
| P7 | 3 | Juice + audio | Squash and stretch, hit-stop, shake, particles, gulp notes, real sounds, music, native haptics; art pass on Puff, the cast and the reef. Start recruiting testers. | 2–3 wk |
| P8 | 2 | Playtest + balance | First phone build on the Redmi (touch, frame times p95 ≤ 16.7 ms); the design doc's Phase 2: 10+ runs on the phone, the first 30 s feel satisfying, upgrades worth their price, 2–3 friends play unexplained; a low-end Android at 60 fps. | 2 wk |
| P9 | 3 | iOS build | Cloud Mac pipeline (Codemagic or similar) builds a signed iOS app from the repo; TestFlight install on an iPhone; safe areas and haptics checked there. Optional cloud save decided. | 1–2 wk |
| P10 | 4 | Money | Rewarded ads (revive once per run, double pearls), Remove Ads purchase, optional premium skins, on both stores' test tracks. | 2 wk |
| P11 | 5 | Store prep | Name checked on both stores, icon, screenshots, listing, privacy policy, content rating, Data safety / App Privacy, trailer cut from the intro, signed `.aab` and iOS build. | 1–2 wk |
| P12 | 5 | Closed test | Android: 12+ testers opted in 14 days straight; TestFlight testers; crash and feedback fixes. | 2+ wk |
| P13 | 5 | Launch | Soft launch on Android, retention check and tuning, then full release on both stores. | 2 wk |

The big early check is the end of P2: if puffing and boosting feel as good as the prototype on the phone, the rest is content and polish. If not, stop and rethink before P3.
