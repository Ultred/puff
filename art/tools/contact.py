"""Contact sheets for reviewing a cutter's output (written to build/art/, never into git): every piece labelled on
mid-blue with 100% edge crops on dark, blue and white (labelled), or every piece on each background (on_backgrounds)."""
from pathlib import Path

from PIL import Image, ImageDraw

BLUE = (58, 110, 165, 255)
DARK = (24, 22, 30, 255)
WHITE = (255, 255, 255, 255)
BACKGROUNDS = (DARK, BLUE, WHITE)


def _fit(img: Image.Image, box: int) -> tuple[Image.Image, float]:
    k = min(box / img.width, box / img.height, 1.0)
    return img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS), k


def labelled(items: list[dict], out: Path, thumb: int = 260, cols: int = 8, crop_px: int = 200,
             crop_cols: int = 6) -> None:
    """items: {"image": RGBA image, "label": str, "pivot": (x, y) or None, "radius": px or None, "crop": bool}.
    Each is drawn on mid-blue with its label, pivot cross and radius circle; the ones marked "crop" also get a 100%
    crop of their edge on dark, mid-blue and white below."""
    gap, label = 12, 16
    rows = -(-len(items) // cols)
    crops = [i for i in items if i.get("crop")]
    crop_rows = -(-len(crops) // crop_cols)
    w = cols * (thumb + gap) + gap
    h = rows * (thumb + label + gap) + gap + 30 + crop_rows * 3 * (crop_px + gap)
    sheet = Image.new("RGBA", (w, h), BLUE)
    d = ImageDraw.Draw(sheet)
    for n, item in enumerate(items):
        t, k = _fit(item["image"], thumb)
        x, y = gap + (n % cols) * (thumb + gap), gap + (n // cols) * (thumb + label + gap)
        ox, oy = x + (thumb - t.width) // 2, y + (thumb - t.height) // 2
        sheet.alpha_composite(t, (ox, oy))
        if item.get("pivot"):
            px, py = ox + item["pivot"][0] * k, oy + item["pivot"][1] * k
            if item.get("radius"):
                rad = item["radius"] * k
                d.ellipse((px - rad, py - rad, px + rad, py + rad), outline=(255, 255, 255, 160))
            d.line((px - 5, py, px + 5, py), fill=WHITE)
            d.line((px, py - 5, px, py + 5), fill=WHITE)
        d.text((x, y + thumb + 2), item["label"], fill=WHITE)
    y0 = gap + rows * (thumb + label + gap) + 8
    d.text((gap, y0), "100% crops of edges on dark, mid-blue and white:", fill=WHITE)
    y0 += 20
    for n, item in enumerate(crops):
        img = item["image"]
        left, top = max(0, img.width // 4 - crop_px // 2), max(0, img.height // 3 - crop_px // 2)
        crop = img.crop((left, top, left + crop_px, top + crop_px))
        for j, colour in enumerate(BACKGROUNDS):
            tile = Image.new("RGBA", (crop_px, crop_px), colour)
            tile.alpha_composite(crop)
            sheet.alpha_composite(tile, (gap + (n % crop_cols) * (crop_px + gap),
                                         y0 + ((n // crop_cols) * 3 + j) * (crop_px + gap)))
        d.text((gap + (n % crop_cols) * (crop_px + gap) + 4, y0 + (n // crop_cols) * 3 * (crop_px + gap) + 4),
               item["label"], fill=WHITE)
    sheet.convert("RGB").save(out, optimize=True)


def on_backgrounds(images: list[Image.Image], out: Path, cell: int = 220, cols: int = 4) -> None:
    """Every image on dark, mid-blue and white side by side, `cols` images per row."""
    sheet = Image.new("RGBA", (cell * cols * 3, cell * -(-len(images) // cols)), DARK)
    for n, src in enumerate(images):
        img = src.copy()
        img.thumbnail((cell - 16, cell - 16), Image.LANCZOS)
        for j, colour in enumerate(BACKGROUNDS):
            tile = Image.new("RGBA", (cell, cell), colour)
            tile.alpha_composite(img, ((cell - img.width) // 2, (cell - img.height) // 2))
            sheet.alpha_composite(tile, (((n % cols) * 3 + j) * cell, (n // cols) * cell))
    sheet.convert("RGB").save(out, optimize=True)
