"""The camera files of the last day carry the date of the story, 18.08.2006 (docs/story/STORY_BIBLE.md), and the names of
the script: VID_01_BRIDGE, VID_02_RIVER, VID_03_BRIDGE, VID_04_TREE.

    python tools/items/restamp_tape.py

Writes over the photos of 16.08 (their burnt-in stamp: the 6 of the day becomes the 8 of the month, on the picture beside
it) and makes the contact sheet of VID_02_RIVER out of the photo of the embankment (IMG_0021), as if the camera hung on the
back of a bike. Run once on the artist's pictures; running it again changes nothing.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ITEMS = Path(__file__).resolve().parents[2] / "assets" / "items"
LAST_DAY = ["IMG_0028_p1", "IMG_0028_p2", "IMG_0028_p3", "IMG_0028_p4", "IMG_0029", "IMG_0030", "IMG_0032", "IMG_0033", "IMG_0035"]
FRAMES, COLUMNS, SMALL = 48, 10, (160, 120)


def glyphs(pixels: np.ndarray) -> list[tuple[int, int]]:
    """The columns of each letter of the stamp in the lower right corner."""
    part = pixels[-24:, -110:].astype(int)
    lit = ((part[..., 0] > 190) & (part[..., 0] - part[..., 2] > 110)).sum(axis=0) > 0
    found, start = [], None
    for column, on in enumerate([*lit, False]):
        if on and start is None:
            start = column
        elif not on and start is not None:
            found.append((start, column))
            start = None
    return found


def restamp(path: Path) -> bool:
    picture = Image.open(path)
    pixels = np.array(picture.convert("RGB"))
    letters = glyphs(pixels)
    six, eight = letters[1], letters[4]
    left = pixels.shape[1] - 110
    wide = max(six[1] - six[0], eight[1] - eight[0]) + 2
    rows = slice(-24, None)
    into = slice(left + six[0] - 1, left + six[0] - 1 + wide)
    of = slice(left + eight[0] - 1, left + eight[0] - 1 + wide)
    if np.abs(pixels[rows, into].astype(int) - pixels[rows, of]).mean() < 1.0:
        return False
    pixels[rows, into] = pixels[rows, of]
    Image.fromarray(pixels).save(path)
    return True


def river_sheet() -> None:
    dice = np.random.default_rng(20060818)
    road = Image.open(ITEMS / "photos" / "IMG_0021.png").convert("RGB").crop((0, 0, 320, 212))
    sheet = Image.new("RGB", (SMALL[0] * COLUMNS, SMALL[1] * (-(-FRAMES // COLUMNS))))
    for number in range(FRAMES):
        # The road runs away behind the bike, and the bike shakes.
        zoom = 0.62 + 0.30 * number / FRAMES
        wide, high = 270 * zoom, 202 * zoom
        x = (320 - wide) / 2 + 9 * np.sin(number * 0.7) + dice.normal() * 1.6
        y = (212 - high) / 2 + 5 * np.sin(number * 1.9) + dice.normal() * 1.8
        frame = road.transform(SMALL, Image.Transform.EXTENT, (x, y, x + wide, y + high), Image.Resampling.BILINEAR)
        grain = np.array(frame.filter(ImageFilter.GaussianBlur(0.6))).astype(float) * 1.15
        grain += dice.normal(0, 13, (*grain.shape[:2], 1))
        grain[::2] *= 0.86
        if number == FRAMES - 1:
            grain = grain * 0.25 + dice.normal(90, 60, (*grain.shape[:2], 1))
        sheet.paste(Image.fromarray(np.clip(grain, 0, 255).astype(np.uint8)), ((number % COLUMNS) * SMALL[0], number // COLUMNS * SMALL[1]))
    sheet.save(ITEMS / "camcorder" / "VID_02_RIVER.jpg", quality=88)


if __name__ == "__main__":
    for name in LAST_DAY:
        print(name, "restamped" if restamp(ITEMS / "photos" / f"{name}.png") else "is right already")
    river_sheet()
