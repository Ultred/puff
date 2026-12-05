"""The import settings every cut texture gets in game/assets: lossless with mipmaps (the project's filter is Linear Mipmap);
soft far background layers VRAM-compressed with mipmaps instead (DECISION-LOG 2026-12-04)."""
from pathlib import Path


def set_import(path: Path, vram: bool = False) -> None:
    """Lossless (or VRAM-compressed) with mipmaps; keeps an existing .import (and its uid), else writes a minimal one Godot
    fills in on import."""
    mode = "compress/mode=2" if vram else "compress/mode=0"
    if path.exists():
        text = path.read_text(encoding="utf-8").replace("mipmaps/generate=false", "mipmaps/generate=true")
        for other in ("compress/mode=0", "compress/mode=1", "compress/mode=2"):
            text = text.replace(other, mode)
    else:
        text = f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n{mode}\nmipmaps/generate=true\n'
    path.write_text(text, encoding="utf-8", newline="\n")
    assert mode in text and "mipmaps/generate=true" in text, path
