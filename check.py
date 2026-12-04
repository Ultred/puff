"""Runs every check before a commit: folders and repeats, data, import, lint, tests. Usage: python check.py"""
import json
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, "tools")
import rules_check  # noqa: E402

GODOT = shutil.which("godot") or shutil.which("godot.cmd") or "godot"
STEPS = [
    ("import", [GODOT, "--headless", "--path", "game", "--import"]),
    ("lint", [sys.executable, "-m", "gdtoolkit.linter", "game/autoload", "game/core", "game/scenes", "game/ui", "game/platform", "game/tools"]),
    ("tests", [GODOT, "--headless", "--path", "game", "-s", "addons/gut/gut_cmdln.gd"]),
]


def _no_dupes(pairs: list) -> dict:
    seen = {}
    for k, v in pairs:
        if k in seen:
            raise ValueError(f"duplicate key {k!r}")
        seen[k] = v
    return seen


def data_ok() -> bool:
    """Godot's JSON keeps the last of two equal keys silently, so a repeated name hides the first entry."""
    ok = True
    for f in sorted(Path("game/data").glob("*.json")):
        try:
            json.loads(f.read_text(encoding="utf-8"), object_pairs_hook=_no_dupes)
        except ValueError as e:
            print(f"{f}: {e}")
            ok = False
    return ok


def main() -> int:
    print("== rules", flush=True)
    if not rules_check.run():
        print("rules: FAILED (see docs/tech/ARCHITECTURE.md)")
        return 1
    print("rules: ok")
    print("== data", flush=True)
    if not data_ok():
        print("data: FAILED")
        return 1
    print("data: ok")
    if not Path("game/project.godot").exists():
        print("no Godot project yet (P1 creates it): import, lint and tests skipped")
        return 0
    for name, cmd in STEPS:
        print(f"== {name}", flush=True)
        try:
            out = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=600)
        except subprocess.TimeoutExpired:
            print(f"{name}: timed out")
            return 1
        text = out.stdout + out.stderr
        failed = out.returncode != 0
        if name == "tests":
            failed = failed or "All tests passed" not in text
        if name in ("import", "tests"):
            failed = failed or "SCRIPT ERROR" in text or "Parse Error" in text
        if failed:
            print(text[-4000:])
            print(f"{name}: FAILED")
            return 1
        print(f"{name}: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
