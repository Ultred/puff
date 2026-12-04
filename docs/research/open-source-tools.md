# Open-source tools the developer listed: vetted for Puff

Researched 2026-12-05. Stars and "last push" come from GitHub's API (`api.github.com/repos/...`, opened this session; a small summariser model read the pages, so figures are as reported, not re-counted). Install steps and tool names come from each repo's README or docs. "Mine" = my conclusion. Nothing was installed or run. **PC GPU: unknown** (no command could be run, and no Puff or Topple doc records it); to check, run `nvidia-smi` or `Get-CimInstance Win32_VideoController` in PowerShell.

## Recommendations (read this)

| # | Tool | Exists? (stars, last push, licence) | What it is | Verdict | Why (mine) |
|---|---|---|---|---|---|
| 9 | Godot AI MCP (hi-godot/godot-ai) | Yes. 3,882 stars, pushed 2026-12-04, MIT | Godot editor addon + Python MCP server (needs `uv`), 46 tools / 120+ ops | **(a) Adopt now** | Editor screenshots (incl. running-game framebuffer), run/stop, key/mouse/action injection, log reading: exactly our "feel on the PC" loop. Godot 4.7+ is its stated minimum. |
| 2 | gamedev-skills/awesome-gamedev-agent-skills | Yes. 13,264 stars, pushed 2026-12-04, Apache-2.0 | 79 plain-Markdown skills + router, 17 entries under `skills/godot/` | **(a) Adopt, Godot folder only** | The `godot-gdscript` skill targets 4.7, prescribes static typing, and does not clash with our rules. Copy only the few 2D skills. |
| 3 | Godogen (htdt/godogen) | Yes. 7,504 stars, pushed 2026-11-21, MIT | Two skills: `engine-guide` (Godot traps, headless capture) and `asset-gen` (image/3D/audio generation via paid APIs or local GPU) | **(b) Try later, engine-guide only** | Headless screenshots and Godot traps are useful, but overlap with godot-ai; `asset-gen` breaks the ChatGPT-only art rule. |
| 18 | ACE-Step 1.5 | Yes. 15,478 stars, pushed 2026-11-08, MIT (code and weights) | Local music-generation model (Python 3.11-3.12, uv) | **(b) Try later, for music drafts** | Weights are MIT and Windows is supported, but the music is not decided, "originality is on the user", and it needs a GPU we haven't checked. Drafts only until the developer signs off. |
| 19 | Playwright | Yes. 101,783 stars, pushed 2026-12-04, Apache-2.0 | Browser test framework | **(c) Skip** | Puff is a Godot game, not a web page. The only use is opening the HTML prototype, which we don't need to test. |
| 11 | Godot | Yes. 121,471 stars, pushed 2026-12-03, MIT | The engine | Already used | Nothing to adopt. |
| 1 | Claude Code Game Studios (Donchitos) | Yes. 41,991 stars, pushed 2026-11-09, MIT | A clone-to-start template: 49 agents, 75 skills, 15 hooks, 62 templates | **(c) Skip** | Owns `src/ design/ production/ assets/` and a root CLAUDE.md; hooks fire on every Bash/Write/Edit call. It would fight our CLAUDE.md, `check.py` and folder rules. Steal ideas only. |
| 4 | OhMyGame (WhiteTowerAI/ohmygame) | Yes. 5,304 stars, pushed 2026-12-04, Apache-2.0 | Electron desktop app (not a skill) with its own agent, art/3D/video generation | **(c) Skip** | A separate app that generates art, breaking the ChatGPT-only rule. |
| 6 | DSH Game Studio (ZSeven-W/dsh-game-studio) | Yes. 1,116 stars, pushed 2026-12-04, MIT | Plugin for "DeepSeek Harness" that makes single-file browser games | **(c) Skip** | Browser/HTML output, a different harness. |
| 5 | Three.js Game Skills (majidmanzarpour/threejs-game-skills) | Yes (repo found; stars not fetched) | Three.js skills with ElevenLabs audio, AI 3D assets | **(c) Skip** | Three.js is out of scope. |
| 12, 13 | Three.js, Phaser | Not opened | Web engines | **(c) Skip** | Not Godot. |
| 14 | Rapier | Yes. 6,191 stars, pushed 2026-11-01, Apache-2.0 | Rust physics engine | **(c) Skip** | Our run is deterministic with no physics for gameplay. |
| 7 | blender-mcp (ahujasid) | Yes. 37,205 stars, pushed 2026-12-04, GPL-3.0 | Blender addon + MCP server | **(c) Skip** | 3D tool, and Claude doesn't make art here. |
| 16 | Blender Skills (EL4CTEO/blender-skills; a kevinbadi/blender-skills also exists) | Found via search only, not opened | Blender 5.2 skills | **(c) Skip** | 3D. The list does not say which repo; ambiguous. |
| 15 | TRELLIS.2 (microsoft) | Yes. 13,411 stars, last push 2026-07-10, MIT | Image-to-3D model | **(c) Skip** | 3D generator; breaks the art rule. |
| 17 | pixelfx (patch-gg/pixelfx) | Yes. 11,136 stars, pushed 2026-11-13, MIT | 244 pixel-art effects as code, plus a skill | **(c) Skip** | Pixel art clashes with the painted style. |
| 8 | Unity MCP (CoplayDev/unity-mcp) | Yes. 16,420 stars, pushed 2026-11-17, MIT | Unity editor bridge | **(c) Skip** | Wrong engine. |
| 10 | Epic Unreal skills (EpicGames/unreal-engine-skills-for-claude-code-plugin) | Repo exists (URL seen in search; not opened) | Unreal skills | **(c) Skip** | Wrong engine. |
| 20 | Universal Modder (rehan-remade/universal-modder) | Found via search only, not opened; reported MIT | Toolkit for modding existing PC games | **(c) Skip** | For modding other people's games, not building ours. |

## (a) Adopt now: install steps (not run)

### 1. Godot AI MCP
Source: https://github.com/hi-godot/godot-ai (README, 2026-12-05).
1. Install `uv` with its official installer (a Windows PowerShell one-liner is on astral.sh; it runs a downloaded script, so the developer should do this step).
2. Download the addon from the GitHub releases (releases are signed per the README; verify) into `C:\puff\game\addons\godot_ai\`. Not Asset Library, so the version is pinned in git.
3. Open the project in the editor: Project > Project Settings > Plugins > enable "Godot AI".
4. In the Godot AI dock press **Configure** next to Claude Code (this writes the MCP config; check whether it lands in a project `.mcp.json` or the user config, and keep it project-scoped).
5. Set `GODOT_AI_DISABLE_TELEMETRY=true` in the environment (opt-out confirmed in the README; the default is anonymous telemetry of install id, event, platform and version, never code).
6. Restart Claude Code; approve the MCP server when asked.

Permissions and risks:
- Tools include `script_create`, `script_patch` and `game_manage(op="game_eval")`, which the docs say "Executes arbitrary code". It binds to loopback, uses rotating credentials, and confines writes to the project folder (README).
- Our rules (mine): it must not be left running unattended; only one editor at a time (CLAUDE.md "Running processes" rule 1), stop it with `taskkill /PID <pid> /T /F` after a test. Edits through it still go through `python check.py` before commit, and agents must not write art with it (`editor_screenshot` is read-only; its scene/material tools must not draw art).
- Gap: the README confirms "Godot 4.7+" but not 4.7.2 specifically, and its 2D tool coverage was not read in full. First task: open the editor on a throwaway scene, call `editor_screenshot` and `project_run`, and note any failure.
- Gap: the page says 1,274 commits and 21,000+ monthly installs; those are the project's own figures, unverified.

### 2. Godot skills from awesome-gamedev-agent-skills
Source: https://github.com/gamedev-skills/awesome-gamedev-agent-skills (README; `skills/godot/` listing via the GitHub API).
Do **not** run `npx skills add gamedev-skills/awesome-gamedev-agent-skills` (installs all 79 plus a router, and the router would load on our prompts). Instead:
1. `git clone` the repo to a scratch folder outside `C:\puff`.
2. Copy only these folders into `C:\puff\.claude\skills\`: `godot-gdscript`, `godot-2d-movement`, `godot-animation`, `godot-ui-control`, `godot-signals-groups`, `godot-gdscript-headless-testing`, `godot-nodes-scenes`, and optionally `godot-audio`. Skip `godot-physics` (our gameplay never uses physics), `godot-multiplayer`, `godot-csharp`, `godot-3d-essentials`, `godot-tilemap`, `godot-export` until reviewed.
3. Read each `SKILL.md` before the copy is committed. Only `godot-gdscript` was read: it targets 4.7, prescribes static typing, and mentions running `godot --headless ... --script` checks, so no conflict with our rules, but its commands should be run through our `godot` shim and the foreground-with-timeout rule (CLAUDE.md "Running processes" rules 1-3). `godot-nodes-scenes` runs a Python script, `check_godot_project.py`; read it before allowing it.
4. Permission needed: none beyond reading; the skills are plain Markdown. Log the licence (Apache-2.0) in `art/CREDITS.md` only if the repo's text is redistributed in a build (it isn't), otherwise a line in the decision log.
5. Note: skills like `godot-2d-movement` may suggest `CharacterBody2D` and physics for movement; our model is `PuffModel` with a fixed step and no physics. Read each for this before use. Not verified for the other 7 skills.

## (b) Try later

- **Godogen** (https://github.com/htdt/godogen): install is `npx skills add htdt/godogen` into `.claude/skills/` (it also installs what the chosen engine needs). Try only `engine-guide` for its Godot traps and headless capture, after godot-ai is working and only if screenshots from godot-ai are not enough. Do not enable `asset-gen`: it calls `OPENAI_API_KEY`/`XAI_API_KEY`/`GEMINI_API_KEY`/`TRIPO_API_KEY` services or a local NVIDIA GPU to make art, which our rules forbid. The README does not say what `engine-guide` does with C# vs GDScript beyond supporting both. Not read: the skill files themselves.
- **ACE-Step 1.5** (https://github.com/ace-step/ACE-Step-1.5): README install is `uv sync` then `uv run acestep`, models auto-download from Hugging Face on first run (network). README says VRAM from 4 GB or less (turbo models with offload) up to 24 GB or more, Windows fully supported, MIT code and weights. For outputs the README says users "must verify originality and disclose AI involvement" and obtain permission when adapting protected styles; no telemetry statement found. Whether our PC runs it: unknown (GPU not checked). Whether AI music is allowed by Google Play/App Store for a kids-friendly runner, or by the developer's art-purity stance, is a developer question. Try only after `docs/research/audio.md`'s licensed-pack route is judged: ask the developer first (music sign-off is an "always ask"). If tried: run in a scratch folder, not in the repo, not in the game's CI.

## (c) Skip: reasons in the table. Extra notes

- **Claude Code Game Studios**: the README says it is "a template you clone to start your own project"; it would replace our workflow. Its hooks (`.claude/hooks/`) run scripts on every tool call. Ideas worth stealing without installing: none needed; we already have Topple's workflow.
- **Search-only entries** (Three.js Game Skills stars, Universal Modder, Blender Skills, Epic Unreal skills, Phaser, Three.js): I didn't open the repo pages; they are skipped on scope, not on quality.

## Disagreements and gaps

- Star counts from the developer's list were not given, so none could be compared; all figures above are from GitHub's API as of 2026-12-05.
- godot-ai's `game_eval` and `script_*` tools mean "MCP server" is not a read-only tool: it can run code in the editor and game. The project's confinement and signed-release claims are the README's own.
- PC GPU unknown; ACE-Step feasibility unknown.
- Only one gamedev-skills Godot skill (`godot-gdscript`) was read; the others are unchecked.
- A claim in the search summaries that the gamedev repo has 66 or 79 skills differs: the GitHub description says 79.

## Sources

- https://github.com/hi-godot/godot-ai and https://raw.githubusercontent.com/hi-godot/godot-ai/main/README.md, https://raw.githubusercontent.com/hi-godot/godot-ai/main/docs/TOOLS.md, https://api.github.com/repos/hi-godot/godot-ai
- https://github.com/gamedev-skills/awesome-gamedev-agent-skills, https://raw.githubusercontent.com/gamedev-skills/awesome-gamedev-agent-skills/main/README.md, https://api.github.com/repos/gamedev-skills/awesome-gamedev-agent-skills/contents/skills/godot, https://raw.githubusercontent.com/gamedev-skills/awesome-gamedev-agent-skills/main/skills/godot/godot-gdscript/SKILL.md
- https://github.com/htdt/godogen, https://raw.githubusercontent.com/htdt/godogen/master/README.md, https://api.github.com/repos/htdt/godogen
- https://github.com/Donchitos/Claude-Code-Game-Studios, https://raw.githubusercontent.com/Donchitos/Claude-Code-Game-Studios/main/README.md
- https://github.com/ace-step/ACE-Step-1.5, https://api.github.com/repos/ace-step/ACE-Step-1.5
- https://api.github.com/repos/WhiteTowerAI/ohmygame, https://api.github.com/repos/ZSeven-W/dsh-game-studio, https://api.github.com/repos/patch-gg/pixelfx, https://api.github.com/repos/ahujasid/blender-mcp, https://api.github.com/repos/CoplayDev/unity-mcp, https://api.github.com/repos/godotengine/godot, https://api.github.com/repos/microsoft/TRELLIS.2, https://api.github.com/repos/microsoft/playwright, https://api.github.com/repos/dimforge/rapier
- Search results only (not opened): https://github.com/majidmanzarpour/threejs-game-skills, https://github.com/EL4CTEO/blender-skills, https://github.com/EpicGames/unreal-engine-skills-for-claude-code-plugin, https://github.com/rehan-remade/universal-modder (search result named it; the search result list also surfaced skillsmp.com/creators/rehan-remade/universal-modder)
