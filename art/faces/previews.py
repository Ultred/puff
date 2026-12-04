"""Previews of the face overlays: a contact sheet, 100% seam crops, the expression cycle and a blink GIF per body."""
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
TEAL = (26, 97, 128)  # the game's water backdrop in the feel test (Color(0.1, 0.38, 0.5))
FADE_MS = 80


def straight(pm: np.ndarray) -> Image.Image:
    a = pm[..., 3]
    rgb = pm[..., :3] / np.maximum(a, 1e-6)[..., None]
    return Image.fromarray(np.dstack([rgb.clip(0, 255), a * 255]).round().astype(np.uint8), "RGBA")


def premult(rgba: np.ndarray) -> np.ndarray:
    a = rgba[..., 3:4] / 255.0
    return np.dstack([rgba[..., :3] * a, a[..., 0]])


def compose(lay: dict, eyes: str, mouth: str, fade: tuple | None = None) -> np.ndarray:
    """Body, then (unless both are the body's own) the underpaint, the mouth and the eyes. fade = ((eyes, mouth), t)
    cross-fades only the face layers toward another face."""
    def face(e, m):
        out = np.zeros_like(lay["underpaint"])
        # The body's own face needs no overlay, except mid-fade, where the underpaint must stay fully on (as in game).
        if e == m == lay["default"] and not fade:
            return out
        for pm in (lay["underpaint"], lay["mouth"].get(m), lay["eyes"].get(e)):
            if pm is not None:
                out = pm + out * (1 - pm[..., 3:4])
        return out

    f = face(eyes, mouth)
    if fade:
        f = f * (1 - fade[1]) + face(*fade[0]) * fade[1]
    return f + premult(lay["body"]) * (1 - f[..., 3:4])


def on_teal(pm: np.ndarray, scale: float) -> Image.Image:
    im = straight(pm)
    im = im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS)
    bg = Image.new("RGBA", im.size, TEAL + (255,))
    bg.alpha_composite(im)
    return bg.convert("RGB")


def contact(layers: dict, manifest: dict) -> None:
    cell, rows = 230, []
    for b, lay in layers.items():
        d = manifest[b]["default"]
        items = [(f"eyes {e}", e, d) for e in lay["eyes"]] + [(f"mouth {m}", d, m) for m in lay["mouth"]]
        h = max(lay["body"].shape[:2])
        cols = 8
        sheet = Image.new("RGB", (cell * cols, (cell + 18) * ((len(items) + cols - 1) // cols)), (20, 30, 40))
        dr = ImageDraw.Draw(sheet)
        for i, (label, e, m) in enumerate(items):
            im = on_teal(compose(lay, e, m), cell / h)
            x, y = (i % cols) * cell, (i // cols) * (cell + 18)
            sheet.paste(im, (x + (cell - im.width) // 2, y + 18 + (cell - im.height) // 2))
            dr.text((x + 4, y + 3), f"{b}: {label}", fill=(255, 255, 255))
        rows.append(sheet)
    out = Image.new("RGB", (max(r.width for r in rows), sum(r.height + 6 for r in rows)), (0, 0, 0))
    y = 0
    for r in rows:
        out.paste(r, (0, y))
        y += r.height + 6
    out.save(HERE / "contact.png", optimize=True)


def seams(layers: dict, manifest: dict, picks: list) -> None:
    """100% crops of the face area for the given (body, eyes, mouth) on teal, side by side with the original."""
    tiles = []
    for b, e, m in picks:
        lay = layers[b]
        if (e and e not in lay["eyes"]) or (m and m not in lay["mouth"]):
            continue
        ys, xs = np.nonzero(lay["underpaint"][..., 3] > 0.02)
        box = (max(xs.min() - 30, 0), max(ys.min() - 30, 0), xs.max() + 30, ys.max() + 30)
        for pm in (premult(lay["body"]), compose(lay, e, m)):
            tiles.append(on_teal(pm, 1.0).crop(box))
    if not tiles:
        return
    w = sum(t.width + 4 for t in tiles)
    out = Image.new("RGB", (min(w, 4000), max(t.height for t in tiles)), (0, 0, 0))
    x = 0
    for t in tiles:
        if x + t.width > out.width:
            break
        out.paste(t, (x, 0))
        x += t.width + 4
    out.save(HERE / "seam_crop.png", optimize=True)


def strip(frames_by_body: list, manifest: dict, layers: dict, sizes: tuple) -> list:
    """Puts each body's frame at game size and at 2x, side by side on teal."""
    out = []
    for frame in zip(*frames_by_body):
        ims = []
        for b, pm in zip(layers, frame):
            for k in sizes:
                ims.append(on_teal(pm, manifest[b]["scale"] * k))
        w = sum(i.width + 16 for i in ims) + 16
        h = max(i.height for i in ims) + 32
        canvas = Image.new("RGB", (w, h), TEAL)
        x = 16
        for i in ims:
            canvas.paste(i, (x, (h - i.height) // 2))
            x += i.width + 16
        out.append(canvas)
    return out


def save_gif(frames: list, durations: list, path: Path) -> None:
    pal = [f.quantize(colors=255, method=Image.Quantize.MEDIANCUT) for f in frames]
    pal[0].save(path, save_all=True, append_images=pal[1:], duration=durations, loop=0, optimize=True, disposal=1)


def cycle(layers: dict, manifest: dict) -> None:
    """Every body through every expression it has: hold, then an 80 ms cross-fade on the face only."""
    names = []
    for b, lay in layers.items():
        for e in lay["eyes"]:
            if e not in names:
                names.append(e)
    frames_by_body, durations = [], []
    for b, lay in layers.items():
        d = manifest[b]["default"]
        seq = [(e if e in lay["eyes"] else d, e if e in lay["mouth"] else d) for e in names]
        fr = []
        for i, (e, m) in enumerate(seq):
            ne, nm = seq[(i + 1) % len(seq)]
            fr.append(compose(lay, e, m))
            for t in (0.33, 0.67):
                fr.append(compose(lay, e, m, ((ne, nm), t)))
        frames_by_body.append(fr)
    durations = [700, FADE_MS // 2, FADE_MS // 2] * len(names)
    save_gif(strip(frames_by_body, manifest, layers, (1, 2)), durations, HERE / "preview.gif")


def blinks(layers: dict, manifest: dict) -> None:
    """Per body, about 14 s of idle: blinks every 2 to 5 s (sometimes a double), ~140 ms each, and a mouth change now
    and then from the idle set."""
    for b, lay in layers.items():
        rng = random.Random(b)
        d = manifest[b]["default"]
        blink = manifest[b]["blink"]
        mouths = list(manifest[b]["idle_mouths"].values()) or [d]
        frames, durs, mouth, t = [], [], d, 0.0
        while t < 14000:
            hold = rng.uniform(2000, 5000)
            if rng.random() < 0.3:
                prev, mouth = mouth, rng.choice(mouths)
                frames += [compose(lay, d, prev, ((d, mouth), 0.5)), compose(lay, d, mouth)]
                durs += [FADE_MS, hold / 2]
                hold /= 2
            else:
                frames.append(compose(lay, d, mouth))
                durs.append(hold)
            for _ in range(2 if rng.random() < 0.25 else 1):
                seq = blink[1:] + blink[-2:0:-1] if len(blink) > 1 else []
                for e in seq:
                    frames.append(compose(lay, e, mouth))
                    durs.append(140 // max(1, len(seq)))
                frames.append(compose(lay, d, mouth))
                durs.append(120)
            t += hold + 300
        ims = [on_teal(f, manifest[b]["scale"] * 2) for f in frames]
        big = [on_teal(f, manifest[b]["scale"] * 4) for f in frames]
        out = []
        for a, c in zip(ims, big):
            canvas = Image.new("RGB", (a.width + c.width + 48, c.height + 32), TEAL)
            canvas.paste(a, (16, (canvas.height - a.height) // 2))
            canvas.paste(c, (a.width + 32, 16))
            out.append(canvas)
        save_gif(out, [max(20, round(x / 10) * 10) for x in durs], HERE / f"blink_{b}.gif")


def make_all(layers: dict, manifest: dict, poses: dict) -> None:
    for b in layers:
        manifest[b]["scale"] = poses[b]["scale"]  # logic px on the 960 x 540 grid
    contact(layers, manifest)
    seams(layers, manifest, [("half", "scream", "scream"), ("full", "star_eyes", "star_eyes"), ("small", "sleepy", "sleepy"),
                              ("full", "eager", "eager"), ("half", "closed", "happy")])
    cycle(layers, manifest)
    blinks(layers, manifest)
    for b in layers:
        manifest[b].pop("scale", None)
