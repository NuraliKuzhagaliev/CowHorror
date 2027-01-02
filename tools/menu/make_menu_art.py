"""Paints the blood of the menu (own work, see blood.py): what make_menu_pictures.gd lays on the ground (tools/menu/art) and
what the interface wears (assets/menu).
python tools/menu/make_menu_art.py   (from the project folder; before make_menu_pictures.gd)
"""
import os

import numpy as np
from PIL import Image

import blood

ART = "tools/menu/art"
OUT = "assets/menu"
FONT = "assets/fonts/pixel/pixel"
NAME = "COWHORROR"
LIT = 1.25
ASPHALT = "assets/steppe/models/env_steppe_loc03_tex_l3_asphalt.png"


def save(picture, path, light=1.0):
    """`light`: a picture that lies in the dark of a level is painted lighter than one on a screen."""
    picture = picture.astype(float)
    picture[..., :3] *= light
    picture = picture.clip(0, 255).astype("uint8")
    Image.fromarray(picture, "RGBA" if picture.shape[2] == 4 else "RGB").save(path, optimize=True)


def ground():
    dice = np.random.default_rng(11)
    # Twice as long as wide for every second metre; both ends are the same, so that it goes on.
    long_ = blood.trail(1024, 128, dice).astype(float)
    share = np.linspace(0, 1, 128)[:, None, None]
    long_[-128:] = long_[-128:] * (1 - share) + long_[:128][::-1] * share
    save(long_.clip(0, 255).astype("uint8"), f"{ART}/trail.png", LIT * 1.9)
    save(blood.pool(160, dice, 0.22), f"{ART}/pool.png", LIT)
    save(blood.pool(96, dice, 0.34), f"{ART}/pool_small.png", LIT)
    save(blood.splash(192, 192, dice, 130, spread=0.3, largest=7.0), f"{ART}/splash.png", LIT)
    save(blood.hand(72, dice, 0.9, (1.0, 0.1)), f"{ART}/hand.png", LIT)


def road():
    """Old asphalt twice as large, with water standing in its hollows: how rough it is says where."""
    dice = np.random.default_rng(5)
    stone = np.tile(np.asarray(Image.open(ASPHALT).convert("RGB")).astype(float), (2, 2, 1))
    hollow = blood.noise(256, 256, (90, 90), dice, 4)
    # Its edges meet: the last rows and columns go over into the first.
    for field in (hollow, hollow.T):
        share = np.linspace(0, 1, 64)[:, None]
        field[-64:] = field[-64:] * (1 - share) + field[:64][::-1] * share
    wet = np.clip((hollow - 0.50) * 7.0, 0, 1)
    save((stone * (0.62 - 0.45 * wet[..., None])).clip(0, 255).astype("uint8"), f"{ART}/road_wet.png")
    rough = ((1 - wet) * 0.62 + wet * 0.06) * 255
    save(np.dstack([rough] * 3).astype("uint8"), f"{ART}/road_wet_rough.png")


def title():
    """The name of the game in the letters of the camcorder, soaked from below, and running."""
    dice = np.random.default_rng(40)
    sheet = np.asarray(Image.open(f"{FONT}.png").convert("RGBA"))[..., 3] > 128
    places = {}
    for line in open(f"{FONT}.fnt", encoding="utf-8"):
        if line.startswith("char id="):
            facts = dict(pair.split("=") for pair in line.split()[1:])
            places[chr(int(facts["id"]))] = [int(facts[key]) for key in ("x", "y", "width", "height")]
    small = np.zeros((8, 6 * len(NAME)), bool)
    for index, letter in enumerate(NAME):
        x, y, wide, high = places[letter]
        small[:high, index * 6:index * 6 + wide] = sheet[y:y + high, x:x + wide]
    letters = np.pad(np.kron(small[:7], np.ones((4, 4))), ((5, 31), (4, 4))) > 0
    high, wide = letters.shape
    # Chipped edges: a pixel at the rim is there or not.
    rim = letters & ~(np.roll(letters, 1, 0) & np.roll(letters, -1, 0) & np.roll(letters, 1, 1) & np.roll(letters, -1, 1))
    letters &= ~(rim & (blood.noise(high, wide, (4, 4), dice, 2) > 0.84))
    row = np.arange(high)[:, None] - 5
    grain = blood.noise(high, wide, (9, 12), dice, 3)
    soaked = letters & (row / 28.0 + (grain - 0.5) * 0.95 > 0.66)
    picture = np.zeros((high, wide, 4), "uint8")
    shade = 0.86 + 0.14 * grain[..., None]
    picture[letters] = np.dstack([np.array((222, 214, 198)) * shade, np.full((high, wide), 255)])[letters].astype("uint8")
    red = np.array((210, 50, 41)) * (0.80 + 0.28 * grain[..., None])
    picture[soaked] = np.dstack([red.clip(0, 255), np.full((high, wide), 255)])[soaked].astype("uint8")
    for column in range(5, wide - 5):
        foot = np.nonzero(letters[:, column])[0]
        if len(foot) and foot[-1] > 29 and dice.random() < 0.20:
            long_ = int(3 + dice.random() ** 2.0 * 25)
            thick = 2 if long_ > 12 else 1
            for step in range(long_):
                fade = 1.0 - 0.45 * step / long_
                picture[foot[-1] + step, column:column + thick] = (int(168 * fade), int(24 * fade), int(20 * fade), 255)
            picture[min(foot[-1] + long_, high - 1), column - (long_ > 9):column + thick] = (196, 34, 28, 255)
    # A dark rim all round, so that it stands before anything.
    solid = picture[..., 3] > 0
    near = solid.copy()
    for down in range(-2, 3):
        for right in range(-2, 3):
            near |= np.roll(solid, (down, right), (0, 1))
    picture[near & ~solid] = (6, 3, 4, 225)
    save(picture, f"{OUT}/title.png")


def stroke():
    """Under the chosen line: one finger, from left to right. Nowhere lighter than CameraPanel.CHOSEN."""
    dice = np.random.default_rng(3)
    high, wide = 17, 244
    y = np.linspace(-1, 1, high)[:, None]
    lanes = blood.noise(high, wide, (3, 110), dice, 3)
    along = np.linspace(0, 1, wide)[None, :]
    ragged = blood.noise(1, wide, (1, 16), dice, 3)
    cover = (np.abs(y) < 0.80 + 0.22 * ragged) & (along < 0.985 - 0.10 * blood.noise(high, 1, (2, 1), dice, 2)) | (np.abs(y) < 0.5) & (along < 0.9)
    dry = blood.noise(high, wide, (2, 70), dice, 2) > 0.94 - 0.55 * np.clip(along - 0.62, 0, 1)
    light = 0.50 + 0.50 * lanes
    picture = np.dstack([np.clip(np.array((107, 15, 15)) * light[..., None], 0, 107), np.where(cover & ~dry, 255, 0)])
    picture[0, :, 3] = np.where(dice.random(wide) < 0.35, picture[0, :, 3], 0)
    save(picture, f"{OUT}/stroke.png")


def panel():
    """What every panel of the game is made of: soot, a worn edge, and old blood in its corners (nine pieces, 20 wide)."""
    dice = np.random.default_rng(17)
    size = 96
    grain = blood.noise(size, size, (24, 24), dice, 4)
    picture = np.dstack([np.array((15, 11, 12)) * (0.75 + 0.5 * grain[..., None]), np.full((size, size), 246)])
    y, x = np.mgrid[0:size, 0:size]
    rim = np.minimum(np.minimum(x, size - 1 - x), np.minimum(y, size - 1 - y))
    rust = np.clip(1.0 - rim / 9.0, 0, 1) * (blood.noise(size, size, (12, 12), dice, 3) > 0.42)
    picture[..., :3] += rust[..., None] * np.array((34, 7, 8))
    line = (rim == 1) & (blood.noise(size, size, (8, 8), dice, 2) > 0.24)
    picture[line, :3] = (96, 30, 26)
    save(picture, f"{OUT}/panel.png")


def card():
    """Behind the titles of the chapters, the loading and the end: black, and what has run down over the upper edge."""
    dice = np.random.default_rng(66)
    high, wide = 360, 640
    picture = np.zeros((high, wide, 4), "uint8")
    edge = (blood.noise(1, wide, (1, 90), dice, 4)[0] ** 1.6 * 44).astype(int)
    row = np.arange(high)[:, None]
    grain = blood.noise(high, wide, (40, 60), dice, 4)
    soaked = row < edge[None, :]
    picture[soaked, :3] = blood.tint(0.20 + 0.34 * grain)[soaked].astype("uint8")
    picture[soaked, 3] = 255
    blood.over(picture, blood.runs(high, wide, dice, 64, 0.62, np.maximum(edge - 2, 0)))
    blood.over(picture, blood.splash(high, 260, dice, 70, (0.2, 0.5), 0.3, 3.4), (20, 6))
    blood.over(picture, blood.hand(84, dice, 0.9, (1.0, 0.12)), (486, 196), None, 0.85)
    fade = np.clip(1.06 - row / 420.0, 0, 1)[..., None]
    picture[..., :3] = (picture[..., :3] * fade * 0.72).astype("uint8")
    save(picture, f"{OUT}/card.png")


def page():
    """The notebook: an old page gone black with damp, torn at its edges, its lines nearly lost (half the size it is seen at)."""
    dice = np.random.default_rng(91)
    high, wide = 290, 400
    grain = blood.noise(high, wide, (60, 70), dice, 5)
    damp = blood.noise(high, wide, (130, 150), dice, 3)
    fibre = blood.noise(high, wide, (2, 26), dice, 2)
    y, x = np.mgrid[0:high, 0:wide]
    rim = np.minimum(np.minimum(x, wide - 1 - x), np.minimum(y, high - 1 - y))
    light = 0.62 + 0.42 * grain + 0.16 * (fibre - 0.5) - 0.45 * np.clip(damp - 0.52, 0, 1) * 2.0
    light *= 0.45 + 0.55 * np.clip(rim / 46.0, 0, 1) ** 0.6
    picture = np.dstack([np.array((45, 35, 30)) * light[..., None], np.full((high, wide), 255.0)])
    for line in range(34, high - 14, 13):
        faint = blood.noise(1, wide, (1, 40), dice, 3)[0] > 0.45
        picture[line, faint, :3] = picture[line, faint, :3] * 0.72 + np.array((40, 16, 16)) * 0.28
    # Torn: the edge is where the paper still is.
    gone = rim < 1.5 + 6.5 * blood.noise(high, wide, (14, 14), dice, 4) ** 2.0
    burnt = (rim < 11 + 9 * grain) & ~gone
    picture[burnt, :3] *= 0.55
    picture[gone, 3] = 0
    blood.over(picture, blood.splash(high, wide, dice, 60, (0.08, 0.9), 0.35, 4.0), only=~gone * 1.0, strength=0.8)
    save(picture, f"{OUT}/page.png")


def seeps():
    """What comes through the page while it is held open, and over a card: how late a place is reached is not here but in seep.gdshader."""
    dice = np.random.default_rng(92)
    high, wide = 290, 400
    picture = np.zeros((high, wide, 4), "uint8")
    edge = (blood.noise(1, wide, (1, 60), dice, 4)[0] ** 2.2 * 30).astype(int)
    soaked = np.arange(high)[:, None] < edge[None, :]
    picture[soaked, :3] = blood.tint(0.16 + 0.34 * blood.noise(high, wide, (30, 50), dice, 4))[soaked].astype("uint8")
    picture[soaked, 3] = 255
    blood.over(picture, blood.runs(high, wide, dice, 46, 0.80, np.maximum(edge - 2, 0)))
    save(picture, f"{OUT}/page_runs.png")
    save(blood.hand(74, dice, 0.95, (1.0, 0.10)), f"{OUT}/page_hand.png")
    # Longer than a card is high: the last of it hangs under the edge.
    high, wide = 92, 332
    picture = np.zeros((high, wide, 4), "uint8")
    edge = (2 + blood.noise(1, wide, (1, 44), dice, 4)[0] ** 2.0 * 13).astype(int)
    soaked = np.arange(high)[:, None] < edge[None, :]
    picture[soaked, :3] = blood.tint(0.20 + 0.36 * blood.noise(high, wide, (14, 30), dice, 3))[soaked].astype("uint8")
    picture[soaked, 3] = 255
    blood.over(picture, blood.runs(high, wide, dice, 34, 0.95, np.maximum(edge - 2, 0)))
    save(picture, f"{OUT}/card_runs.png")


def grip():
    """What is pushed along a slider: a tooth."""
    picture = np.zeros((20, 12, 4), "uint8")
    picture[1:19, 1:11] = (16, 8, 8, 255)
    picture[2:18, 2:10] = (222, 208, 188, 255)
    picture[12:18, 2:10] = (150, 26, 22, 255)
    picture[11, [3, 4, 7]] = (150, 26, 22, 255)
    save(picture, f"{OUT}/grip.png")


def cursor():
    """A splinter of bone with a wet tip: dark inside, light at its rim, black round it, so that it is seen on anything."""
    shape = Image.new("L", (32, 32))
    from PIL import ImageDraw
    ImageDraw.Draw(shape).polygon([(3, 3), (3, 24), (8, 19), (12, 27), (16, 25), (12, 17), (19, 17)], fill=255)
    inside = np.asarray(shape) > 0

    def grown(mask):
        return mask | np.roll(mask, 1, 0) | np.roll(mask, -1, 0) | np.roll(mask, 1, 1) | np.roll(mask, -1, 1)
    bone, black = grown(inside), grown(grown(inside))
    picture = np.zeros((32, 32, 4), "uint8")
    picture[black] = (4, 2, 3, 255)
    picture[bone] = (226, 214, 196, 255)
    picture[inside] = (38, 20, 21, 255)
    y, x = np.mgrid[0:32, 0:32]
    picture[bone & (x + y < 17)] = (206, 42, 34, 255)
    picture[inside & (x + y < 15)] = (120, 14, 16, 255)
    save(picture, f"{OUT}/cursor.png")


if __name__ == "__main__":
    os.makedirs(ART, exist_ok=True)
    ground()
    road()
    title()
    stroke()
    panel()
    card()
    page()
    seeps()
    grip()
    cursor()
