"""Where the cutters put review images and staging copies: build/art/<tool>/, never in git."""
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def build_dir(tool: str) -> Path:
    """build/art/<tool>/, created if missing."""
    path = ROOT / "build" / "art" / tool
    path.mkdir(parents=True, exist_ok=True)
    return path


def cut_all(out: Path, sheets: dict, cut_sheet) -> list[dict]:
    """Clears the staging folder `out`, then cuts every sheet with `cut_sheet(sheet, spec)` and returns all entries."""
    if out.exists():
        shutil.rmtree(out)
    entries: list[dict] = []
    for sheet, spec in sheets.items():
        entries += cut_sheet(sheet, spec)
    return entries
