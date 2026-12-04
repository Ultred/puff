"""The import settings every cut texture gets in game/assets: lossless with mipmaps (the project's filter is Linear Mipmap)."""
from pathlib import Path


def set_import(path: Path) -> None:
    """Lossless with mipmaps; keeps an existing .import (and its uid), else writes a minimal one Godot fills in on import."""
    if path.exists():
        text = path.read_text(encoding="utf-8")
        text = text.replace("mipmaps/generate=false", "mipmaps/generate=true").replace("compress/mode=1", "compress/mode=0")
    else:
        text = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\n'
    path.write_text(text, encoding="utf-8")
    assert "compress/mode=0" in text and "mipmaps/generate=true" in text, path
