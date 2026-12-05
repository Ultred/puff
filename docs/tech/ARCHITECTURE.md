# Puff architecture (Godot 4.7, typed GDScript)

The prototype is one canvas file; the port splits it into pure rules, data and a view. This file says where every kind of change goes. Keep it to the current structure; details of one system live in that system's folder README.

## Folders
```
game/
  project.godot
  autoload/        the only globals: Tuning (the data), Services (platform services); Router and Strings come with the screens (P4). The Godot AI addon adds _mcp_game_helper in dev builds only.
  core/            pure rules: RefCounted + class_name, no nodes, input, rendering or files
    shared/        Rng (seeded helpers, weighted picks), Events (the event list), TuningData (the loaded numbers)
    puff/          PuffModel (size, O₂, speed, swim), Boost, Mega and its earned meter (MegaCharge), Flow, WarmUp
    run/           RunState, RunClock (fixed step), SpeedRamp, Generator, Opening, Score
    hazards/       one file per hazard (shark.gd, moray.gd, ...) + HazardRegistry
    pickups/       bubbles, power-ups, pearls (trail, clam, buried) + PickupRegistry
    progress/      Wallet, Upgrades, Skins, Specials, Records (rules only, no saving)
    rival/         BlitzRace, GreatReefRace
    bot/           RunBot for the simulator and tests
  data/            JSON, one file per topic (hazards, pickups, generator, formations, opening, puff, puff_rig,
                   bend, fx, cues, depth, speed_feel, views, theme, strings, ...); read once by autoload/Tuning.
                   Upgrades, skins, specials, blitz and lines arrive with P5/P6
  scenes/
    run/           the run scene, the core → view event drain
    world/         the painted world (SeaWorld): depth layers from data/depth.json (per biome from
                   data/biomes.json, read by core/run/biomes.gd), sand floor on the
                   run's Seabed, haze, contact shadows, occluders, vignette
    actors/        puff_view, one view per hazard and pickup (named like its core file)
    fx/            FxSpawner (effects from data/fx.json), pose swap, speed feel and edge streaks, Spring, bend/ (idle bending)
    story/         the intro beats, one scene per beat + the beat player
  ui/
    theme/         UiTokens, UiArt, UiMotion, the Theme: tokens come from data/theme.json; nothing else sets a colour
    components/    reusable pieces: buttons, planks, tags, the O2 gauge (O2Board, MeterBar), FLOW pips, the rainbow word, status words
    screens/       one folder per screen (home, settings, records, crab_shack, specials, game_over, pause, how_to)
    hud/
  platform/        services behind one interface each: save, haptics, audio, ads, billing,
                   analytics; per-platform code (android/, ios/) and a fake/ for PC and tests
  assets/          what the game loads, built from art/ and audio/ by tools
  tests/           GUT: core/ mirrors game/core, data/ checks every JSON against the rules
  tools/           sim/ (headless runs), previews/ (gallery and HUD preview scenes), ShotRun-based screenshot probes, the pop test; not exported
art/, audio/       sources and the scripts that build assets/; art/CREDITS.md
design/            the developer's design doc and prototype (only they change them)
docs/              game/ (RULES.md), tech/ (this file), research/, art/ (DIRECTION.md from P1.5)
plan/              PROGRESS, ROADMAP, DECISION-LOG, HISTORY, LATER, tickets/, audits/
tools/             Python for the repo: rules_check.py (run by check.py), release scripts
```

## Layers and the one direction of calls
`data` ← `core` ← `scenes` / `ui` ← `platform` (through `Services`).
- **Core** reads numbers from a `Tuning` object passed in, takes inputs (`swim_held`, `puff_held`, `dt`) and returns state. It never calls the view, the engine or a platform service. `python check.py` fails if a file in `core/` uses `Node`, `get_tree`, `Input`, `load`, `FileAccess`, `randf`/`randi` or `Time`.
- **Core → view:** core appends events to `RunState.events` (`Events.add(list, "bonk", {...})`); the run scene drains them each frame and hands each to its handler (sound, haptic, shake, particles). Event names are constants in `core/shared/events.gd`, never strings typed twice.
- **View → core:** `scenes/run` turns touches into the two held flags (respecting Swap sides) and steps core on a fixed clock. Nothing else writes to core state.
- **Screens** never call each other: they ask `Router.go(&"crab_shack")`. Screens read and change progress through `Services.save` and `core/progress`, never the save file directly.

## How to add things (no `if id == ...`)
| Adding | Where | Steps |
|---|---|---|
| A hazard | `core/hazards/<name>.gd` extends `Hazard` | Numbers in `data/hazards.json`, one line in `HazardRegistry`, a view in `scenes/actors/`, a GUT test of its answer and warning, and its answer for the sim's bot in `data/bot.json` (an existing `BotAnswers` entry, or one new `BotAnswer`). The generator, warnings and records pick it up from the registry. |
| A pickup or power-up | `core/pickups/` extends `Pickup` | Same pattern with `PickupRegistry` and `data/pickups.json`. |
| An upgrade, skin or Chef's special | `data/upgrades.json`, `skins.json`, `specials.json` | Each effect is a named modifier (`o2_capacity`, `drain`, `mega_time`, `gulp_radius`, `pearl_rate`, ...) that core already reads; a new kind of effect is one handler in `progress/`. |
| A number | the topic's JSON in `data/` and `docs/game/RULES.md` | Never a literal in code; `tests/data/` checks ranges. |
| Player-facing text | `data/strings.json` by key | Never a literal string in a scene or script, so the game can be translated later. Character lines are in `data/lines.json`. |
| A screen | `ui/screens/<name>/` | Built from `ui/components/` and `ui/theme/`; registered in `Router`. |
| A Puff pose or expression | `art/approved/sprites/` → `art/sprites/cut_sprites.py` | Always a whole ChatGPT drawing used whole: cut it as an anim in `cut_sprites.py`, measure its bend rig with `art/sprites/bend_rigs.py` (the face is kept rigid) and bake `tools/bend_weights.gd`, measure its reach for the shield with `art/sprites/shield_fit.py`, then name it in `data/puff_rig.json` ("poses.swaps": the motion values that show it). Code never cuts, moves or pastes eyes, brows or mouths. |
| An effect | `data/fx.json` | A cut piece (`art`) or a strip played as a frame animation (`anim`, a sheet in `art/approved/cut_assets.py` with an `anim` entry, written to `assets/vfx/anims.json`); fired by an event or held while rig motion values are up. |
| A speed cue (lines, smear, stretch, shake) | `data/speed_feel.json`, a layer's `speed_feel` in `data/depth.json`, a cue's `shake` in `data/cues.json` | All scale with one value (`SpeedFeel`: FEVER, Mega dash, top speed); the play layer, hazards, pickups and HUD are never blurred. |
| A biome (look only) | `data/biomes.json`, art cut by `art/world/cut_world.py` | Add an entry in run order (`from_m`, `fade_m`) whose `layers` override keys of the `data/depth.json` layers with those ids (an image, the props and their sway, haze numbers); cut its renders as a biome in `cut_world.py` (`SHEETS` with `"biome"`, its far painting in `FARS`). `DepthStack` builds one copy of each overridden layer per biome up front and cross-fades them by distance (`Biomes`); nothing branches on a biome id. |
| A platform feature | `platform/<service>/` | Add to the interface first, then the Android, iOS and fake versions. Game code only calls `Services.<service>`. |
| A save field | `platform/save/` | Bump `SAVE_VERSION`, add a migration from the previous version and a test that loads an old save. |

## Future-proof rules
- **Stable string ids** (`&"moray"`, `&"bigger_lungs"`) for everything saved or counted; never an array index, so reordering data never breaks a save.
- **Versioned saves** with migrations from day one; an unknown or newer save is kept, not wiped.
- **Fixed-step core**, so 60, 90 and 120 Hz phones play the same run, and the sim matches the phone.
- **Resolution-free layout:** 960 × 540 is the design space; the UI anchors to safe areas, never to pixel positions of one phone.
- **Every platform service has a fake**, so the game runs on PC, in tests and in the sim with no ads, store or phone.
- **One source per fact:** a number lives in one JSON, a colour in data/theme.json (read through ui/theme), a string in strings.json, a rule in `docs/game/RULES.md`. Anything needed twice is referenced, not copied.

## No repeats
- Before writing a function, search for one that does the job (`core/shared/`, `ui/components/`, `scenes/fx/`). If something close exists, extend it with a parameter; don't fork it.
- The second time logic is needed, move it to a shared helper; there is never a third copy. Shared base classes (`Hazard`, `Pickup`, `Screen`) hold what every member does.
- `python check.py` fails on any block of 6 or more identical lines (ignoring blank lines, comments and Python imports) in two places in `game/`, `art/` or `tools/`. A true exception (rare) is listed with its reason in `tools/dupes_allow.txt`.

## Tests
GUT in `game/tests/core/test_<name>.gd` for each core class, `game/tests/data/` for the JSON, `game/tests/platform/test_save_migrations.gd` for saves, `game/tests/scenes/` for view rules a player would see (Puff's rig never pops). They test behaviour players would notice; no filler.
