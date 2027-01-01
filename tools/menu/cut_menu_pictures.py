"""Cuts the pictures of make_menu_pictures.gd down to what the menu and the lobby need (assets/menu), and lays the blood on the
camcorder (blood.py).
python tools/menu/cut_menu_pictures.py RAW_FOLDER   (from the project folder)

<place>.png        the picture; <place>_life.png: how the part left of the camcorder looks a few moments later, side by side
<place>_dark.png   the same with its light gone out
<place>_far.png, <place>_near.png  whoever stands there, with the corn and the bushes before them: clear everywhere else
camera_<place>.png the camcorder with its flip screen empty; glass.png, glass_lobby.png  what lies on the glass under the words
passes.png         something crawls past the lens: 16 pictures at half the size, four in a row
rider_<n>.png      one friend: rolling up, standing, waving; riders.tres where each picture lies in it and in the place
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

import blood

RAW = sys.argv[1]
OUT = "assets/menu"
WIDE = 400                    # the camcorder hides the rest
GLASS = (484, 84, 248, 186)   # as GLASS in make_menu_pictures.gd
CAMERA_FROM = 380
# place: the first and last row that move, and which moments are kept
LIVES = {"road": (40, 300, 5), "lobby": (120, 270, 5), "night": (50, 270, 5), "tree": (0, 330, 5), "farm": (0, 330, 5)}
TUFTS = ["assets/farm/models/env_farm_tex_l3_grass_tuft.png", "assets/farm/models/env_farm_tex_l3_grass_tuft_b.png"]
SHEET_WIDTH = 1024
# A pixel that differs by more than this is somebody's.
DIFFERS = 5
# Nothing on the glass is lighter than this red, so that every word on it can be read.
GLASS_RED = 78


def raw(name, mode="RGB"):
    return Image.open(f"{RAW}/{name}.png").convert(mode)


def places():
    for place, (top, bottom, moments) in LIVES.items():
        raw(f"{place}_0").save(f"{OUT}/{place}.png", optimize=True)
        raw(f"{place}_dark").quantize(128, dither=Image.Dither.NONE).convert("RGB").save(f"{OUT}/{place}_dark.png", optimize=True)
        strip = Image.new("RGB", (WIDE * moments, bottom - top))
        for moment in range(moments):
            strip.paste(raw(f"{place}_{moment + 1}").crop((0, top, WIDE, bottom)), (WIDE * moment, 0))
        strip.save(f"{OUT}/{place}_life.png", optimize=True)
        for figure in ("far", "near"):
            with_, without = (np.asarray(raw(f"{place}_{figure}_{way}")).astype(int) for way in ("with", "without"))
            theirs = np.abs(with_ - without).max(2) > DIFFERS
            # Single pixels of mist are nobody's.
            count = sum(np.roll(theirs, shift, axis) for shift, axis in ((1, 0), (-1, 0), (1, 1), (-1, 1)))
            theirs &= count >= 2
            cut = np.dstack([with_, theirs * 255]).astype("uint8")
            cut[~theirs] = 0
            Image.fromarray(cut, "RGBA").crop((0, 0, WIDE, 400)).save(f"{OUT}/{place}_{figure}.png", optimize=True)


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
        # Some blades have caught it too.
        if dice.random() < 0.55:
            caught = (blood.noise(size, size, (14, 14), dice, 2) > 0.66)[..., None]
            pixels[..., :3] = np.where(caught, np.array((58, 6, 8)) * shade, pixels[..., :3])
        at = (int(340 + step * 20.5 + dice.integers(-8, 8)) - size // 2, 400 - size + int(dice.integers(18, 48)))
        layer = Image.new("RGBA", camera.size)
        layer.paste(Image.fromarray(pixels.clip(0, 255).astype("uint8")), at)
        camera.alpha_composite(layer)
    return camera


def stains(much):
    """All the blood on the camcorder as one picture of its own, 860 x 400. `much`: an old stain only, or everything."""
    dice = np.random.default_rng(21)
    layer = np.zeros((400, 860, 4), "uint8")
    x, y, w, h = GLASS
    if not much:
        blood.over(layer, blood.splash(150, 150, dice, 46, spread=0.3, largest=3.2), (690, 200))
        blood.over(layer, blood.hand(50, dice, 0.5, (1.0, -0.2)), (760, 196))
        return layer
    # A hand has held on to the lower right corner of the glass and was pulled away to the right and down.
    blood.over(layer, blood.hand(96, dice, 0.85, (1.0, 0.18)), (x + w - 132, y + h - 146))
    # It came from above, over the edge of the frame, and ran.
    blood.over(layer, blood.runs(150, 150, dice, 17, 0.9), (x + w - 96, 59))
    blood.over(layer, blood.pool(64, dice, 0.5), (x + w - 52, 36))
    blood.over(layer, blood.splash(220, 300, dice, 150, (0.3, 0.55), 0.34, 5.5), (x + 50, 20))
    blood.over(layer, blood.splash(150, 130, dice, 60, (0.8, 0.5), 0.3, 4.0), (378, 190))
    # Another hand on the case itself.
    blood.over(layer, blood.hand(74, dice, 1.2, (1.0, -0.25)), (768, 120))
    blood.over(layer, blood.runs(190, 100, dice, 18, 0.95), (758, 30))
    # What runs down the frame beside the glass: MenuStage lets a drop go there now and then.
    blood.over(layer, blood.runs(200, 9, dice, 5, 1.0), (466, 70))
    blood.over(layer, blood.pool(26, dice, 0.6), (457, 56))
    return layer


def seams(layer, camera, dice):
    """It has gathered where the frame meets the glass and along the lower edge of the screen."""
    x, y, w, h = GLASS
    for column in range(458, 742):
        if dice.random() < 0.10 + 0.72 * max(0.0, (column - 560) / 180):
            deep = int(dice.integers(1, 4))
            for row in list(range(y + h, y + h + deep)) + list(range(294 - deep, 295)):
                layer[row, column] = (*[int(v) for v in blood.tint(np.array([dice.uniform(0.15, 0.5)]))[0]], 235)
    for row in range(y, y + h):
        if dice.random() < 0.25 + 0.6 * (row - y) / h:
            layer[row, x + w:x + w + 2] = (44, 5, 7, 235)


def glint(camera, layer, dice):
    """Where it is still wet its upper rim catches the light."""
    thick = layer[..., 3] > 190
    rim = thick & ~np.roll(thick, 1, 0) & (dice.random(thick.shape) < 0.16) & (camera[..., 3] > 0)
    camera[rim, :3] = (172, 74, 60)


def cameras():
    x, y, w, h = GLASS
    for place in ["road", "night", "tree", "farm", "lobby"]:
        dice = np.random.default_rng(7)
        camera = np.array(raw("camera_" + ("night" if place == "lobby" else place), "RGBA"))
        # It lies lower than the lamp of the place shines.
        camera[..., :3] = (camera[..., :3] * 0.84).astype("uint8")
        layer = stains(place != "lobby")
        if place != "lobby":
            seams(layer, camera, dice)
        glass = layer[y:y + h, x:x + w].copy()
        glass[..., :3] = np.minimum(glass[..., :3], GLASS_RED)
        if place in ("road", "lobby"):
            Image.fromarray(glass, "RGBA").save(f"{OUT}/glass{'_lobby' if place == 'lobby' else ''}.png", optimize=True)
        blood.over(camera, layer, (0, 0), camera[..., 3] / 255.0)
        glint(camera, layer, dice)
        picture = Image.fromarray(camera, "RGBA")
        if place in ("road", "tree"):
            picture = grass(picture, (0.16, 0.16, 0.15), 3 if place == "road" else 8)
        picture.crop((CAMERA_FROM - 80, 0, 860, 400)).save(f"{OUT}/camera_{place}.png", optimize=True)


def passes():
    """One colour only, nearly black: what it is made of is its outline."""
    cells = []
    for path in sorted(glob.glob(f"{RAW}/pass_??.png")):
        body = np.asarray(Image.open(path).convert("RGB").resize((430, 200), Image.BOX)).astype(int)
        theirs = ~((body[..., 0] < 40) & (body[..., 1] > 200) & (body[..., 2] < 40))
        # Its edge keeps nothing of the bare background.
        sharp = np.asarray(Image.open(path).convert("RGB").resize((430, 200), Image.NEAREST)).astype(int)
        light = np.clip(sharp.max(2, keepdims=True) * 0.42, 0, 26) * (sharp.max(2, keepdims=True) < 200)
        cell = np.dstack([light * np.array((1.0, 0.82, 0.78)), theirs * 255]).astype("uint8")
        cell[~theirs] = 0
        cells.append(cell)
    if cells:
        rows = [np.hstack(cells[at:at + 4]) for at in range(0, len(cells), 4)]
        Image.fromarray(np.vstack(rows), "RGBA").save(f"{OUT}/passes.png", optimize=True)


def cut_out(name):
    mask = np.asarray(raw(name + "_mask")).astype(int)
    # Whatever is not the bare background of its corner.
    body = np.abs(mask - mask[0, 859]).max(2) > 8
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
passes()
if glob.glob(f"{RAW}/rider_0_*"):
    riders()
