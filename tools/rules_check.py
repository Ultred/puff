"""Checks the code rules a linter can't: no repeated code, and core stays pure. Run by check.py."""
import hashlib
import re
from pathlib import Path

GAME = Path("game")
WINDOW = 6
SKIP_DIRS = {"addons", ".godot", "android"}
CORE_BANNED = [
    (r"\bextends\s+Node", "core extends Node"),
    (r"\bget_tree\(", "core uses the scene tree"),
    (r"\bInput\.", "core reads input"),
    (r"\b(load|preload)\(", "core loads files"),
    (r"\bFileAccess\b", "core reads files"),
    (r"(?<![\w.])(rand[fi]|randf_range|randi_range|randomize)\(", "core uses global random"),
    (r"\bTime\.", "core reads the clock"),
]


def _scripts() -> list[Path]:
    if not GAME.exists():
        return []
    return [p for p in GAME.rglob("*.gd") if not SKIP_DIRS.intersection(p.parts)]


def _python_scripts() -> list[Path]:
    """The art cutters and repo tools (Python), checked for repeats like the game's scripts."""
    found = list(Path("art").rglob("*.py")) + list(Path("tools").glob("*.py"))
    return [p for p in found if "__pycache__" not in p.parts]


def _code_lines(path: Path) -> list[tuple[int, str]]:
    out = []
    for n, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.split("#", 1)[0].strip() if "#" in raw and '"' not in raw else raw.strip()
        if line and not line.startswith("#"):
            if path.suffix == ".py" and line.startswith(("import ", "from ")):
                continue
            out.append((n, line))
    return out


def _allowed() -> set[str]:
    f = Path("tools/dupes_allow.txt")
    if not f.exists():
        return set()
    return {ln.split("#", 1)[0].strip() for ln in f.read_text(encoding="utf-8").splitlines() if ln.split("#", 1)[0].strip()}


def find_repeats() -> list[str]:
    seen: dict[str, tuple[Path, int]] = {}
    reported: set[tuple[str, str]] = set()
    problems = []
    allowed = _allowed()
    for path in _scripts() + _python_scripts():
        lines = _code_lines(path)
        for i in range(len(lines) - WINDOW + 1):
            chunk = [text for _, text in lines[i:i + WINDOW]]
            # Runs of short boilerplate lines (pass, return, else:) repeat by nature.
            if sum(len(t) for t in chunk) < 120:
                continue
            key = hashlib.sha1("\n".join(chunk).encode()).hexdigest()[:12]
            here = (path, lines[i][0])
            first = seen.setdefault(key, here)
            overlaps = first[0] == path and here[1] < first[1] + WINDOW
            if first == here or overlaps or key in allowed:
                continue
            pair = (str(first[0]), str(path))
            if pair not in reported:
                reported.add(pair)
                problems.append(f"repeat {key}: {first[0]}:{first[1]} and {path}:{here[1]} share {WINDOW}+ lines")
    return problems


def find_impure_core() -> list[str]:
    problems = []
    for path in _scripts():
        if "core" not in path.parts or "tests" in path.parts:
            continue
        for n, text in _code_lines(path):
            for pattern, why in CORE_BANNED:
                if re.search(pattern, text):
                    problems.append(f"{path}:{n}: {why}")
    return problems


ROOT_FILES = {".git", "CLAUDE.md", "PRODUCT.md", "CHANGELOG.md", "check.py", ".gitignore", ".gitattributes", ".editorconfig", ".gdlintrc", ".mcp.json"}
ROOT_DIRS = {"game", "design", "docs", "plan", "art", "audio", "tools", "build", "store", "trailer", ".claude", ".git", ".secrets", "__pycache__"}
GAME_DIRS = {"autoload", "core", "data", "scenes", "ui", "platform", "assets", "tests", "tools", "addons", "android", ".godot"}


def find_misplaced() -> list[str]:
    """Every file has one home (docs/tech/ARCHITECTURE.md, "Folders"); a new kind of folder is added here on purpose."""
    problems = []
    for p in Path(".").iterdir():
        if p.is_file() and p.name not in ROOT_FILES:
            problems.append(f"{p.name}: loose file at the root")
        if p.is_dir() and p.name not in ROOT_DIRS:
            problems.append(f"{p.name}/: unknown folder at the root")
    if GAME.exists():
        for p in GAME.iterdir():
            if p.is_dir() and p.name not in GAME_DIRS:
                problems.append(f"game/{p.name}/: unknown folder in game/")
    homes = [p for top in ("art", "docs", "plan", "audio", "tools") for p in [Path(top), *Path(top).glob("*")] if p.is_dir()]
    homes += [p for p in GAME.iterdir() if p.is_dir() and p.name in GAME_DIRS - {"addons", ".godot", "android"}] if GAME.exists() else []
    for home in homes:
        if home.name not in ("__pycache__", "mockups", "references") and not (home / "README.md").exists():
            problems.append(f"{home}/: every main folder has a one-line README.md")
    for p in Path("docs").glob("*"):
        if p.is_file() and p.name != "README.md":
            problems.append(f"docs/{p.name}: docs go in a folder by kind (docs/game, docs/tech, docs/research, docs/art)")
    return problems


def run() -> bool:
    problems = find_misplaced() + find_repeats() + find_impure_core()
    for p in problems:
        print(p)
    return not problems
