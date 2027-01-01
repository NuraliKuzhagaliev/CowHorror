"""Cuts the pictures of make_menu_pictures.gd down to what the menu and the lobby need (assets/menu).
python tools/menu/cut_menu_pictures.py RAW_FOLDER   (from the project folder)

<place>.png       the picture; <place>_life.png: how the part left of the camcorder looks a few moments later, side by side
camera_<place>.png the camcorder with its flip screen empty; crack.png the lines on its broken glass
rider_<n>.png     one friend: rolling up, standing, waving; riders.tres where each picture lies in it and in the place
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

RAW = sys.argv[1]
OUT = "assets/menu"
WIDE = 400                    # the camcorder hides the rest
GLASS = (484, 84, 248, 186)   # as GLASS in make_menu_pictures.gd
CAMERA_FROM = 380
# place: the first and last row that move, and which moments are kept
LIVES = {"sunset": (120, 270, 5), "lobby": (120, 270, 5), "night": (50, 270, 5), "tree": (12, 246, 2), "farm": (110, 300, 4)}
TUFTS = ["assets/farm/models/env_farm_tex_l3_grass_tuft.png", "assets/farm/models/env_farm_tex_l3_grass_tuft_b.png"]
SHEET_WIDTH = 1024


def raw(name, mode="RGB"):
    return Image.open(f"{RAW}/{name}.png").convert(mode)


def places():
    for place, (top, bottom, moments) in LIVES.items():
        raw(f"{place}_0").save(f"{OUT}/{place}.png", optimize=True)
        strip = Image.new("RGB", (WIDE * moments, bottom - top))
        for moment in range(moments):
            strip.paste(raw(f"{place}_{moment + 1}").crop((0, top, WIDE, bottom)), (WIDE * moment, 0))
        strip.save(f"{OUT}/{place}_life.png", optimize=True)


def grass(camera, tint, seed):
    """The camcorder lies in the grass: tufts before its lower edge."""
    dice = np.random.default_rng(seed)
    for step in range(26):
        tuft = Image.open(TUFTS[step % 2]).convert("RGBA")
        size = int(dice.integers(70, 128))
        tuft = tuft.resize((size, size), Image.NEAREST)
        if dice.random() < 0.5:
            tuft = tuft.transpose(Image.FLIP_LEFT_RIGHT)
        pixels = np.asarray(tuft).astype(float)
        shade = float(dice.uniform(0.55, 1.0))
        pixels[..., :3] *= np.array(tint) * shade
        pixels[..., 3] = np.where(pixels[..., 3] > 110, 255, 0)
        at = (int(340 + step * 20.5 + dice.integers(-8, 8)) - size // 2, 400 - size + int(dice.integers(4, 34)))
        layer = Image.new("RGBA", camera.size)
        layer.paste(Image.fromarray(pixels.clip(0, 255).astype("uint8")), at)
        camera.alpha_composite(layer)
    return camera


def cameras():
    x, y, w, h = GLASS
    for place in ["sunset", "night", "tree", "farm"]:
        camera = raw(f"camera_{place}", "RGBA")
        if place == "tree":
            glass = np.asarray(camera.crop((x, y, x + w, y + h)).convert("RGB")).astype(int)
            whole = np.asarray(raw("camera_night", "RGBA").crop((x, y, x + w, y + h)).convert("RGB")).astype(int)
            lines = abs(glass - whole).max(2) > 20
            Image.fromarray(np.dstack([glass, lines * 255]).astype("uint8"), "RGBA").save(f"{OUT}/crack.png", optimize=True)
            camera = grass(camera, (0.42, 0.40, 0.46), 3)
        if place == "farm":
            camera = grass(camera, (0.26, 0.30, 0.40), 8)
        camera.crop((CAMERA_FROM - 80, 0, 860, 400)).save(f"{OUT}/camera_{place}.png", optimize=True)


def cut_out(name):
    mask = np.asarray(raw(name + "_mask")).astype(int)
    body = ~((mask[..., 0] < 8) & (mask[..., 1] > 247) & (mask[..., 2] < 8))
    picture = np.dstack([np.asarray(raw(name)), body * 255]).astype("uint8")
    ys, xs = np.nonzero(body)
    left, right = xs.min(), xs.max()
    third = max((right - left) // 3, 1)
    # The shadow under the wheels: every other pixel, from one wheel's foot to the other's.
    front = ys[xs < left + third].max()
    back = ys[xs > right - third].max()
    for x in range(left + 4, right - 3):
        share = (x - left) / (right - left)
        foot = front + (back - front) * share
        thick = 3.0 * (1.0 - (2.0 * share - 1.0) ** 2) ** 0.5 + 1.5
        for y in range(int(foot - thick), int(foot + thick) + 1):
            if 0 <= y < 400 and not body[y, x] and (x + y) % 2 == 0:
                picture[y, x] = (18, 8, 18, 150)
    ys, xs = np.nonzero(picture[..., 3])
    box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
    picture[picture[..., 3] == 0] = 0
    return Image.fromarray(picture, "RGBA").crop(box), box


def riders():
    entries = []
    for hero in range(4):
        rolls = sorted(glob.glob(f"{RAW}/rider_{hero}_roll_??.png"))
        names = [os.path.basename(path)[:-4] for path in rolls]
        names += [f"rider_{hero}_stand_02"] + [f"rider_{hero}_wave_{moment:02d}" for moment in range(13)]
        cells, x, y, high = [], 0, 0, 0
        cuts = [cut_out(name) for name in names]
        for picture, box in cuts:
            if x + picture.width > SHEET_WIDTH:
                x, y, high = 0, y + high + 1, 0
            cells.append((x, y))
            x += picture.width + 1
            high = max(high, picture.height)
        sheet = Image.new("RGBA", (SHEET_WIDTH, y + high))
        for (picture, box), at in zip(cuts, cells):
            sheet.paste(picture, at)
        sheet.save(f"{OUT}/rider_{hero}.png", optimize=True)
        regions = ", ".join(f"Rect2i({at[0]}, {at[1]}, {p.width}, {p.height})" for (p, _), at in zip(cuts, cells))
        places = ", ".join(f"Vector2i({box[0]}, {box[1]})" for _, box in cuts)
        entries.append((len(rolls), regions, places))
        print(hero, sheet.size, len(names))
    lines = ['[gd_resource type="Resource" script_class="RiderSheets" format=3]', "",
             '[ext_resource type="Script" path="res://ui/stage/rider_sheets.gd" id="1"]', "", "[resource]", 'script = ExtResource("1")']
    lines.append("rolls = Array[int]([%s])" % ", ".join(str(entry[0]) for entry in entries))
    for hero, (_, regions, places_) in enumerate(entries):
        lines.append(f"regions_{hero} = Array[Rect2i]([{regions}])")
        lines.append(f"places_{hero} = Array[Vector2i]([{places_}])")
    with open(f"{OUT}/riders.tres", "w", newline="\n") as file:
        file.write("\n".join(lines) + "\n")


os.makedirs(OUT, exist_ok=True)
places()
cameras()
riders()
