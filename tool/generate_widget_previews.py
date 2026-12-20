"""Draw fallback launcher previews for the Android attendance widgets."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
FONT = ROOT / "assets/fonts/PlusJakartaSans-VariableFont_wght.ttf"
OUTPUT = ROOT / "android/app/src/main/res/drawable-nodpi"
SCALE = 3


def font(size, weight=500):
    face = ImageFont.truetype(str(FONT), round(size * SCALE))
    face.set_variation_by_axes([weight])
    return face


def pixels(*values):
    return tuple(round(value * SCALE) for value in values)


def box(draw, bounds, radius, fill, outline=None):
    draw.rounded_rectangle(
        pixels(*bounds), radius * SCALE, fill=fill, outline=outline, width=SCALE
    )


def text(draw, x, y, value, size, color="#101823", weight=500, anchor="lt"):
    draw.text(pixels(x, y), value, font=font(size, weight), fill=color, anchor=anchor)


def card(width, height):
    image = Image.new("RGBA", pixels(width, height))
    draw = ImageDraw.Draw(image)
    box(draw, (0, 0, width - 1 / SCALE, height - 1 / SCALE), 24, "#F7FBFF", "#D9E9F8")
    return image, draw


def calendar(draw, x, y, size):
    box(draw, (x, y, x + size, y + size), 8, "#E1EEFF")
    box(draw, (x + 5, y + 6, x + size - 5, y + size - 4), 3, "#E1EEFF", "#0055B8")
    for dx in (8, size - 8):
        draw.line(pixels(x + dx, y + 4, x + dx, y + 8), fill="#0055B8", width=SCALE)
    draw.line(pixels(x + 5, y + 10, x + size - 5, y + 10), fill="#0055B8", width=SCALE)
    draw.line(
        pixels(x + size / 2 - 3, y + size / 2 + 2,
               x + size / 2 - 1, y + size / 2 + 4,
               x + size / 2 + 3, y + size / 2),
        fill="#0055B8",
        width=SCALE,
    )


def meter(draw, x, y, width, height, fraction, minimum=0):
    box(draw, (x, y, x + width, y + height), height / 2, "#DCE8F4")
    if minimum > fraction:
        box(draw, (x, y, x + width * minimum, y + height), height / 2, "#AFD1F5")
    box(draw, (x, y, x + width * fraction, y + height), height / 2, "#007AFF")


def small():
    image, draw = card(160, 135)
    calendar(draw, 12, 21, 22)
    text(draw, 40, 26, "Fall 2026", 12, weight=650)
    text(draw, 12, 51, "87.5%", 32, weight=750)
    meter(draw, 12, 89, 136, 6, 0.875, 0.75)
    text(draw, 12, 103, "On track", 11, "#176D48", weight=650)
    text(draw, 148, 104, "Min 75%", 10, "#526273", anchor="rt")
    image.save(OUTPUT / "widget_preview_small.png")


def medium():
    image, draw = card(344, 135)
    calendar(draw, 12, 12, 26)
    text(draw, 45, 18, "Fall 2026", 14, weight=650)
    box(draw, (245, 10, 332, 40), 15, "#0865D9")
    text(draw, 257, 20, "+", 13, "white", 750)
    text(draw, 272, 20, "Log class", 12, "white", 650)
    box(draw, (12, 47, 132, 125), 14, "#EDF5FF")
    text(draw, 22, 61, "87.5%", 27, weight=750)
    meter(draw, 22, 93, 100, 5, 0.875, 0.75)
    text(draw, 22, 104, "On track", 11, "#176D48", weight=650)
    text(draw, 146, 53, "Subjects", 10, "#526273", weight=650)
    for y, name, percent in (
        (70, "Data Structures", 92),
        (88, "Computer Networks", 84),
        (106, "Databases", 79),
    ):
        text(draw, 146, y, name, 11)
        meter(draw, 281, y + 4, 18, 4, percent / 100)
        text(draw, 332, y, f"{percent}%", 11, anchor="rt")
    image.save(OUTPUT / "widget_preview_medium.png")


if __name__ == "__main__":
    small()
    medium()
