"""Render WeTime's launcher icons and Google Play feature graphic."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
PLAY = ROOT / "play-store"
PLAY.mkdir(exist_ok=True)
PURPLE = "#5c35ce"
DEEP = "#241644"
LIME = "#e7fb94"
CORAL = "#ffc3ad"
PAPER = "#f8f6ff"
LAVENDER = "#e0d2ff"
SCALE = 3


def font(family, size, weight):
    result = ImageFont.truetype(str(ROOT / "assets" / "fonts" / f"{family}.ttf"), size * SCALE)
    result.set_variation_by_axes([weight])
    return result


def coords(values):
    return tuple(round(value * SCALE) for value in values)


def star(draw, x, y, size, fill):
    # The four quadratic curves match the mark painted in the Flutter app.
    curves = [
        ((.5, 0), (.57, .43), (1, .5)),
        ((1, .5), (.57, .57), (.5, 1)),
        ((.5, 1), (.43, .57), (0, .5)),
        ((0, .5), (.43, .43), (.5, 0)),
    ]
    points = []
    for start, control, end in curves:
        for step in range(21):
            t = step / 20
            a, b, c = (1 - t) ** 2, 2 * (1 - t) * t, t ** 2
            px = a * start[0] + b * control[0] + c * end[0]
            py = a * start[1] + b * control[1] + c * end[1]
            points.append(coords((x + px * size, y + py * size)))
    draw.polygon(points, fill=fill)


def text(draw, at, copy, family, size, weight, fill, anchor="lt"):
    draw.text(coords(at), copy, font=font(family, size, weight), fill=fill, anchor=anchor)


def make_icon():
    image = Image.new("RGB", coords((512, 512)), PURPLE)
    draw = ImageDraw.Draw(image)
    draw.ellipse(coords((110, 110, 402, 402)), outline="#8a6ae8", width=4 * SCALE)
    star(draw, 135, 126, 254, LIME)
    star(draw, 319, 309, 73, CORAL)
    star(draw, 111, 112, 49, PAPER)
    icon = image.resize((512, 512), Image.Resampling.LANCZOS)
    icon.convert("RGBA").save(PLAY / "app-icon.png", optimize=True)
    return icon


def make_feature():
    image = Image.new("RGB", coords((1024, 500)), DEEP)
    draw = ImageDraw.Draw(image)
    for box in [(-138, -207, 418, 349), (-186, -253, 466, 397), (646, 281, 1195, 830)]:
        draw.ellipse(coords(box), outline="#362657", width=1 * SCALE)

    star(draw, 77, 105, 26, LIME)
    text(draw, (117, 106), "WeTime", "SpaceGrotesk", 29, 700, PAPER)
    text(draw, (74, 179), "Make time for", "SpaceGrotesk", 59, 700, PAPER)
    text(draw, (74, 244), "each other.", "SpaceGrotesk", 64, 700, LIME)
    text(draw, (77, 339), "See who’s free to hang out.", "Manrope", 20, 600, LAVENDER)

    draw.rounded_rectangle(coords((575, 83, 946, 419)), radius=48 * SCALE, fill="#382164")
    for radius in (108, 136, 161):
        draw.ellipse(coords((761-radius, 225-radius, 761+radius, 225+radius)), outline="#513781", width=1 * SCALE)
    star(draw, 661, 123, 191, CORAL)
    star(draw, 818, 101, 42, LIME)
    star(draw, 644, 258, 31, PAPER)

    def pill(x, y, width, color, mark, mark_fill, label):
        draw.rounded_rectangle(coords((x, y, x+width, y+57)), radius=28 * SCALE, fill=color)
        draw.ellipse(coords((x+9, y+9, x+48, y+48)), fill=mark_fill)
        text(draw, (x+28.5, y+28), mark, "Manrope", 11, 800, DEEP, "mm")
        text(draw, (x+59, y+28), label, "Manrope", 16, 800, DEEP, "lm")

    pill(599, 304, 193, PAPER, "MC", CORAL, "Up for coffee")
    pill(721, 354, 192, LIME, "JR", LAVENDER, "Free for a walk")
    image.resize((1024, 500), Image.Resampling.LANCZOS).save(PLAY / "feature-graphic.png", optimize=True)


icon = make_icon()
make_feature()
for bucket, size in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    icon.resize((size, size), Image.Resampling.LANCZOS).save(
        ROOT / "android" / "app" / "src" / "main" / "res" / f"mipmap-{bucket}" / "ic_launcher.png"
    )
icon.resize((64, 64), Image.Resampling.LANCZOS).save(ROOT / "web" / "favicon.png")
for size in (192, 512):
    resized = icon.resize((size, size), Image.Resampling.LANCZOS)
    resized.save(ROOT / "web" / "icons" / f"Icon-{size}.png")
    resized.save(ROOT / "web" / "icons" / f"Icon-maskable-{size}.png")
