"""Previews of the cut animations for the developer: GIFs on the game's water at the game's size (960 x 540 logic px = 1x)
and at 2x, the puff-up as frames vs the rig's 3-pose swap, and a contact strip with an onion-skin overlay."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
POSES = ROOT / "game" / "assets" / "cast"
RIG = json.loads((ROOT / "game" / "data" / "puff_rig.json").read_text(encoding="utf-8"))["poses"]["stages"]
WATER = (27, 94, 122, 255)  # the game's deep teal
TEXT = (255, 255, 255, 255)


def sprite(img: Image.Image, pivot: tuple, scale: float, angle: float = 0.0) -> tuple[Image.Image, tuple[float, float]]:
    """The image turned by angle (degrees clockwise) about its pivot and scaled (premultiplied, Lanczos), and the pivot."""
    if angle:
        img = img.rotate(angle, center=tuple(pivot), resample=Image.BICUBIC)
    w, h = img.size
    out = img.convert("RGBa").resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.LANCZOS).convert("RGBA")
    return out, (pivot[0] * scale, pivot[1] * scale)


def stamp(canvas: Image.Image, img: Image.Image, pivot: tuple, at: tuple, opacity: float = 1.0) -> None:
    if opacity < 1:
        img = img.copy()
        img.putalpha(img.getchannel("A").point(lambda v: round(v * opacity)))
    canvas.alpha_composite(img, (round(at[0] - pivot[0]), round(at[1] - pivot[1])))


def panels(draws: list, sizes: tuple, labels: list[str]) -> Image.Image:
    """Panels side by side on the water; each draw(canvas, centre, zoom) paints one panel."""
    w, h = sizes
    canvas = Image.new("RGBA", (sum(z * w for z in (1, 2)) + 30, 2 * h + 22), WATER)
    d = ImageDraw.Draw(canvas)
    x = 10
    for (draw, zoom), label in zip(draws, labels):
        draw(canvas, (x + zoom * w / 2, 18 + zoom * h / 2), zoom)
        d.text((x, 4), label, fill=TEXT)
        x += zoom * w + 10
    return canvas


def save_gif(path: Path, frames: list[Image.Image], durations: list[int]) -> None:
    rgb = [f.convert("RGB").quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for f in frames]
    rgb[0].save(path, save_all=True, append_images=rgb[1:], duration=durations, loop=0, disposal=1, optimize=False)


def frame_images(frames: list[dict]) -> list[Image.Image]:
    return [Image.fromarray(f["rgba"], "RGBA") for f in frames]


def puffup_gif(frames: list[dict], entry: dict) -> None:
    """Ping-pong 0 -> last -> 0, slowly, each frame at its own model radius."""
    imgs = frame_images(frames)
    order = list(range(len(frames))) + list(range(len(frames) - 2, 0, -1))
    out, durations = [], []
    for i in order:
        f, e = frames[i], entry["frames"][i]

        def draw(canvas: Image.Image, centre: tuple, zoom: int, f=f, e=e, img=imgs[i]) -> None:
            s, p = sprite(img, f["pivot"], zoom * e["model_radius"] / f["radius"])
            stamp(canvas, s, p, centre)
        out.append(panels([(draw, 1), (draw, 2)], (150, 150), [f"1x  frame {i}", f"2x  frame {i}  r={e['model_radius']}"]))
        durations.append(700 if i in (0, len(frames) - 1) else 350)
    save_gif(HERE / "preview_puffup.gif", out, durations)


def swim_gif(frames: list[dict], entry: dict, puff: dict, small_r: float) -> None:
    """The loop at its fps, every frame at one scale (small Puff's radius over the loop's median ball radius)."""
    imgs = frame_images(frames)
    out = []
    for f, img in zip(frames, imgs):
        def draw(canvas: Image.Image, centre: tuple, zoom: int, f=f, img=img) -> None:
            s, p = sprite(img, f["pivot"], zoom * small_r / entry["radius"])
            stamp(canvas, s, p, centre)
        out.append(panels([(draw, 1), (draw, 2)], (110, 70), ["1x", f"2x  r={small_r:g}"]))
    save_gif(HERE / "preview_swim.gif", out, [round(1000 / entry["fps"])] * len(out))


def size_cycle(puff: dict) -> list[float]:
    """Model size a at 25 fps: puff up at the game's inflate rate, hold, let go at its deflate rate, hold."""
    a, seq = 0.0, [0.0] * 10
    while a < 1:
        a = min(1.0, a + puff["inflate_per_s"] / 25)
        seq.append(a)
    seq += [1.0] * 12
    while a > 0:
        a = max(0.0, a - puff["deflate_per_s"] / 25)
        seq.append(a)
    return seq


def compare_gif(frames: list[dict], entry: dict, puff: dict) -> None:
    """The same size cycle as the cut frames (picked by size_range) vs the rig's small/half/full swap (with its
    enter/leave hysteresis), both scaled so the ball matches the model radius."""
    poses = json.loads((POSES / "poses.json").read_text(encoding="utf-8"))["puff"]
    pose_imgs = {s["pose"]: Image.open(POSES / poses[s["pose"]]["texture"].removeprefix("res://assets/cast/")) for s in RIG}
    imgs = frame_images(frames)
    stage, out = 0, []
    for a in size_cycle(puff):
        r = puff["radius_min"] + (puff["radius_max"] - puff["radius_min"]) * a
        i = next(n for n, e in enumerate(entry["frames"]) if a <= e["size_range"][1])
        while stage + 1 < len(RIG) and a >= RIG[stage + 1]["enter"]:
            stage += 1
        while stage > 0 and a < RIG[stage]["leave"]:
            stage -= 1
        pose = poses[RIG[stage]["pose"]]

        def anim(canvas: Image.Image, centre: tuple, zoom: int, i=i, r=r) -> None:
            s, p = sprite(imgs[i], frames[i]["pivot"], 2 * r / frames[i]["radius"])
            stamp(canvas, s, p, centre)

        def swap(canvas: Image.Image, centre: tuple, zoom: int, pose=pose, img=pose_imgs[RIG[stage]["pose"]], r=r) -> None:
            s, p = sprite(img, pose["pivot"], 2 * r / pose["radius"], pose.get("angle", 0.0))
            stamp(canvas, s, p, centre)
        canvas = Image.new("RGBA", (2 * 300 + 30, 300 + 40), WATER)
        anim(canvas, (10 + 150, 30 + 150), 2)
        swap(canvas, (20 + 450, 30 + 150), 2)
        d = ImageDraw.Draw(canvas)
        d.text((10, 6), f"{len(frames)} frames (frame {i})", fill=TEXT)
        d.text((320, 6), f"3 poses ({RIG[stage]['pose']})", fill=TEXT)
        d.text((10, 322), f"2x   a={a:.2f}  r={r:.0f}", fill=TEXT)
        out.append(canvas)
    save_gif(HERE / "preview_puffup_compare.gif", out, [40] * len(out))


def contact(every: dict, kept: dict) -> None:
    """Per animation: every source frame with its pivot and ball circle (dropped ones marked), then an onion-skin of
    the kept frames aligned on the pivot at native scale, then the same with each frame tinted in turn."""
    rows = []
    for name, frames in every.items():
        keep = {f["source_frame"] for f in kept[name]}
        cell = max(max(f["rgba"].shape[:2]) for f in frames) + 20
        row = Image.new("RGBA", (cell * (len(frames) + 1) + 20, cell + 40), WATER)
        d = ImageDraw.Draw(row)
        d.text((10, 4), f"{name}: source frames (x = dropped), pivot + ball circle; last: onion skin of the kept frames", fill=TEXT)
        for n, f in enumerate(frames):
            c = (10 + n * cell + cell / 2, 24 + cell / 2)
            img = Image.fromarray(f["rgba"], "RGBA")
            stamp(row, img, f["pivot"], c)
            r = f["radius"]
            d.ellipse((c[0] - r, c[1] - r, c[0] + r, c[1] + r), outline=(255, 255, 255, 200))
            d.line((c[0] - 6, c[1], c[0] + 6, c[1]), fill=TEXT)
            d.line((c[0], c[1] - 6, c[0], c[1] + 6), fill=TEXT)
            d.text((10 + n * cell + 4, 24 + cell - 14), f"{f['source_frame']}" + ("" if f["source_frame"] in keep else " x"), fill=TEXT)
        c = (10 + len(frames) * cell + cell / 2, 24 + cell / 2)
        for f in kept[name]:
            stamp(row, Image.fromarray(f["rgba"], "RGBA"), f["pivot"], c, 1.6 / len(kept[name]))
        d.line((c[0] - 10, c[1], c[0] + 10, c[1]), fill=(255, 80, 80, 255))
        d.line((c[0], c[1] - 10, c[0], c[1] + 10), fill=(255, 80, 80, 255))
        rows.append(row)
    sheet = Image.new("RGBA", (max(r.width for r in rows), sum(r.height for r in rows)), WATER)
    y = 0
    for r in rows:
        sheet.alpha_composite(r, (0, y))
        y += r.height
    sheet.convert("RGB").save(HERE / "contact.png", optimize=True)


def previews(every: dict, kept: dict, manifest: dict, puff: dict) -> None:
    small_r = float(json.loads((POSES / "poses.json").read_text(encoding="utf-8"))["puff"]["small"]["model_radius"])
    puffup_gif(kept["puffup"], manifest["puffup"])
    swim_gif(kept["swim"], manifest["swim"], puff, small_r)
    compare_gif(kept["puffup"], manifest["puffup"], puff)
    contact(every, kept)
    print("previews: preview_puffup.gif, preview_swim.gif, preview_puffup_compare.gif, contact.png")
