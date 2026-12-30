"""Paints the clean and the dirty clothes of the four heroes (HeroLook wears them): same UV, same size, other pixels.

    python tools/heroes/make_hero_looks.py [timur|alina|danil|kira|hands]        (all of them without a name)

Sources, never written to: skater_Character.png and skater_Back.png (Timur's scan), pN/tex_pN_body.png, and the hand
pictures inside the models. NumPy and ffmpeg only (the hands also tools/hands/build_hands.py and its Pillow); the same pictures come out every time.
The dirty pictures of Timur, Alina and Danil take the place of those the import took out of their models (without the
`generator_parameters` in the .import file Godot leaves them alone when a model is imported again).
A region is cleaned by taking its light and dark (the folds) apart from its colour: spots of a foreign colour are filled
from what is round them, the mottle is smoothed, and the rest is painted anew with a short ramp of the cloth's own colours.
"""

from __future__ import annotations

import sys
from collections.abc import Sequence
from pathlib import Path

import numpy as np

import pixels as px

HOME = Path(__file__).resolve().parents[2] / "assets/models/characters"
SKATER = HOME / "timur_skater"
Mask = np.ndarray

# The earth of the farm: dry dust, damp earth, wet mud; the last is the scratch.
DUST, EARTH, MUD = px.hexes("93795a 6e5239 45342a")
SCRATCH = px.hexes("8a4038")[0]

# Clean cloth, dark to light.
DENIM = px.hexes("2c2f3a 414654 586072 6f7889 8b93a1")
FLANNEL = px.hexes("6f2e32 94403d ab4d47 bd5f56")
TARTAN = px.hexes("231d22 3a2529 6d2f32 9a413e b2524b c4685d")
CHECK = px.hexes("2a2327 3b3034")
COTTON = px.hexes("9c8d79 bfae97 d3c4ac e0d4be")
CANVAS = px.hexes("232226 34333a 48474f 5f5e66")
RUBBER = px.hexes("a89a86 c4b7a1 d6cab5 e4dac8")
OLIVE = px.hexes("383d32 4a5142 606754 717762 838872")
BLACK_DENIM = px.hexes("1c1c20 28282d 36363d 47474f")


def repaint(
    image: np.ndarray, mask: Mask, colours: np.ndarray, *, stain: Mask | None = None, smooth: tuple[int, float] = (2, 0.05),
    flat: float = 0.0, detail: float = 0.0, steps: int = 6, dither: float = 0.4, span: tuple[float, float] = (0.0, 1.0),
) -> None:
    """Paints the masked cloth anew. `flat`: how much of the broad light and dark goes; `detail`: how much of the grain stays."""
    if not mask.any():
        return
    # Only the box round the mask (a view, so the picture itself is painted).
    ys, xs = np.nonzero(mask)
    box = (slice(max(ys.min() - 8, 0), ys.max() + 9), slice(max(xs.min() - 8, 0), xs.max() + 9))
    image, mask, stain = image[box], mask[box], stain[box] if stain is not None else None
    light = px.luma(image)
    good = mask & ~stain if stain is not None else mask
    if stain is not None:
        light = px.fill(light, mask & stain, good)
    calm = px.bilateral(light, mask, *smooth)
    if flat > 0.0:
        broad = px.blur_in(calm, mask, 7.0)
        calm = calm - (broad - broad[mask].mean()) * flat
    shade = px.stretch(calm + (light - calm) * detail, mask)
    painted = px.ramp(span[0] + shade * (span[1] - span[0]), colours, steps, dither)
    image[mask] = painted[mask]


# ---- the three atlases of 256 pixels ----------------------------------------------------------------------------------

def _tartan(image: np.ndarray, area: Mask, tee: Mask) -> None:
    """The red shirt: the dark squares stay where they are, the cloth between them loses its brown."""
    light = px.blur(px.luma(image), 0.7)
    front = px.rect(image.shape[:2], 0, 0, 86, 128) | px.rect(image.shape[:2], 112, 128, 161, 204)
    checks = front & area & ~tee & (light < 0.255)
    repaint(image, front & area & ~tee & ~checks, FLANNEL, smooth=(3, 0.06), flat=0.5, detail=0.2, steps=4, dither=0.3)
    repaint(image, checks, CHECK, steps=2, dither=0.0)
    # Woven: two dark bands crossing, darkest where they meet.
    repaint(image, ~front & area & ~tee, TARTAN, smooth=(1, 0.05), steps=6, dither=0.35, span=(0.05, 1.0))


def alina() -> np.ndarray:
    image = px.load(HOME / "p2/tex_p2_body.png")
    shape = image.shape[:2]
    light, red = px.luma(image), image[..., 0] - image[..., 2]
    # The shirt under it: between the two halves in front, and the strip along the lower edge.
    front = px.polygon(shape, [(35, 0), (52, 0), (54, 16), (54, 60), (54, 122), (56, 128), (27, 128), (31, 90), (32, 40), (35, 16)])
    cord = front & (light < 0.33) & px.rect(shape, 28, 12, 48, 106)
    collar = px.rect(shape, 0, 0, 87, 18) & (light < 0.36) & (red < 0.14)
    pale = (light > 0.4) & (red < 0.26)
    tee = (front & ~cord) | px.rect(shape, 82, 119, 172, 128) | (px.rect(shape, 0, 112, 87, 128) & pale)
    shirt = px.rect(shape, 0, 0, 172, 128) | px.rect(shape, 112, 128, 161, 204)
    shirt &= ~collar & ~cord & ~px.rect(shape, 112, 0, 114, 128)
    _tartan(image, shirt, tee)
    repaint(image, tee & ~collar, COTTON, stain=light < 0.36, flat=0.3, steps=4, span=(0.25, 1.0))
    # Jeans: grey holes and grey dust out, the washed blue back.
    jeans = px.rect(shape, 0, 128, 112, 256)
    repaint(image, jeans, DENIM, stain=px.grow(light > 0.5), flat=0.3, detail=0.35, steps=6, span=(0.05, 0.95))
    _alina_head(image, light)
    _shoes(image, px.rect(shape, 161, 136, 256, 205), CANVAS)
    repaint(image, px.rect(shape, 193, 205, 256, 256), CANVAS, flat=0.4, steps=4)
    skin = px.rect(shape, 112, 205, 193, 256) & ~px.rect(shape, 167, 231, 191, 246)
    repaint(image, skin, px.hexes("b9836d cb937d"), stain=light < 0.42, smooth=(3, 0.05), flat=0.0, steps=2, dither=0.2)
    _even_wrist(image)
    return px.reduce(image, 128)


def _even_wrist(image: np.ndarray) -> None:
    """The last rows of Alina's bare forearm: her mottle lay in bars across the arm there, one of them right along the wrist."""
    rows = slice(238, 254)
    arm = image[rows, 112:158]
    column = np.stack([px.blur(np.repeat(arm[:, :, k].mean(0)[None], 9, 0), 2.0)[4] for k in range(3)], axis=-1)
    share = np.clip(np.arange(16) / 6.0, 0.0, 1.0)[:, None, None]
    arm += (column[None] - arm) * share


def _alina_head(image: np.ndarray, light: np.ndarray) -> None:
    shape = image.shape[:2]
    head = px.rect(shape, 172, 7, 245, 68)
    face = px.polygon(shape, [(185, 7), (232, 7), (230, 30), (226, 44), (219, 58), (210, 61), (200, 59), (191, 50), (186, 38)])
    # Beside the face: the bars of shadow were grime.
    repaint(image, head & ~face, px.hexes("b57f6a bb8570"), smooth=(3, 0.3), flat=1.0, steps=2, dither=0.0)
    image[face] = np.clip(image[face] * np.array([1.05, 1.07, 1.08]) + 0.012, 0, 1)
    hair = px.rect(shape, 172, 68, 256, 136)
    blot = px.rect(shape, 213, 104, 228, 128) & (light < 0.42)
    repaint(image, hair, px.hexes("4f2c3c 7c3f59 a95479 cb6f93 dd89a6"), stain=blot, detail=0.6, steps=5, dither=0.2)


def _shoes(image: np.ndarray, area: Mask, upper: np.ndarray) -> None:
    """Laces, toe caps and soles are the light part, the canvas the dark one."""
    light = px.luma(image)
    rubber = area & (light > 0.42)
    # Dark crumbs in the light part are earth; the soles are whole again.
    soles = area & px.rect(image.shape[:2], 0, 182, 256, 256)
    rubber |= soles & (px.blur_in(light, area, 1.6) > 0.4)
    repaint(image, area & ~rubber, upper, flat=0.3, steps=4)
    repaint(image, rubber, RUBBER, stain=light < 0.42, smooth=(2, 0.08), flat=0.8, steps=4, dither=0.2)


def danil() -> np.ndarray:
    image = px.load(HOME / "p3/tex_p3_body.png")
    shape = image.shape[:2]
    light = px.luma(image)
    green = image[..., 1] - image[..., 2]
    hoodie = (px.rect(shape, 0, 0, 172, 128) | px.rect(shape, 179, 68, 256, 136) | px.rect(shape, 242, 50, 256, 64)) & (green > 0.02)
    bag = px.polygon(shape, [(0, 80), (26, 80), (31, 84), (31, 104), (24, 118), (0, 122)])
    strap = px.polygon(shape, [(57, 26), (66, 6), (72, 6), (72, 12), (66, 28), (35, 84), (26, 80), (26, 74)])
    cloth = hoodie & ~bag & ~strap
    ribs = cloth & (px.rect(shape, 0, 113, 86, 128) | px.rect(shape, 86, 115, 172, 128))
    cords = cloth & px.rect(shape, 30, 2, 58, 36)
    repaint(image, ribs | cords, OLIVE, smooth=(1, 0.02), detail=0.8, steps=5, dither=0.0, span=(0.0, 0.9))
    repaint(image, cloth & ~ribs & ~cords, OLIVE, stain=light < px.blur_in(light, cloth, 3.0) - 0.05, smooth=(3, 0.07), flat=0.35, detail=0.2, steps=5, dither=0.25, span=(0.05, 0.95))
    repaint(image, (bag | strap) & (light < 0.45), px.hexes("23261f 31352b 41463a 555b4c"), flat=0.2, steps=4)
    jeans = px.rect(shape, 0, 128, 112, 256) | px.rect(shape, 112, 128, 161, 256)
    seam = px.polygon(shape, [(103, 136), (112, 136), (112, 236), (104, 236)])
    repaint(image, jeans & ~seam, BLACK_DENIM, stain=light > 0.36, flat=0.5, detail=0.25, steps=5, span=(0.05, 0.95))
    face = px.rect(shape, 172, 0, 242, 68)
    image[face] = np.clip(image[face] * 1.09 + 0.008, 0, 1)
    _shoes(image, px.rect(shape, 161, 136, 256, 205), px.hexes("212025 34333a 4b4a52 66656d"))
    _dark_skin(image)
    repaint(image, px.rect(shape, 193, 205, 256, 256) & (light < 0.4), BLACK_DENIM, flat=0.5, steps=4)
    return px.reduce(image, 128)


def _dark_skin(image: np.ndarray) -> None:
    """Danil's forearm fills the lower half of his own view: two near browns in broad patches, no light flakes."""
    area = px.rect(image.shape[:2], 161, 205, 193, 256)
    repaint(image, area, px.hexes("583a2b 624131 6a4736"), smooth=(4, 0.2), flat=0.85, steps=3, dither=0.0, span=(0.1, 0.8))


def smear(
    image: np.ndarray, area: Mask, places: Sequence[tuple[float, float, float, float]], colour: np.ndarray, amount: float, seed: int,
    cell: float = 4.0,
) -> None:
    """Dirt rubbed in: ellipses (x, y, rx, ry), a thin wash over all of it, thicker in torn patches towards the middle."""
    shape = image.shape[:2]
    torn = px.noise(shape, cell, seed) * 0.6 + px.noise(shape, 1.6, seed + 1) * 0.4
    for x, y, rx, ry in places:
        thick = np.sqrt(px.ellipse(shape, x, y, rx, ry))
        for edge, share in ((0.05, 0.3), (0.35, 0.4), (0.62, 0.5)):
            hit = area & (thick > 0.0) & (torn < thick * 1.25 - edge)
            image[hit] += (colour - image[hit]) * amount * share


def splash(image: np.ndarray, area: Mask, top: float, bottom: float, colour: np.ndarray, amount: float, seed: int) -> None:
    """Earth from below: whole at the lower edge, single drops towards the top."""
    shape = image.shape[:2]
    up = np.clip((np.arange(shape[0])[:, None] + 0.5 - top) / (bottom - top), 0.0, 1.0)
    ragged = px.noise(shape, 2.6, seed) * 0.7 + np.random.default_rng(seed + 1).random(shape) * 0.3
    hit = area & (ragged < up * 0.95)
    image[hit] += (colour - image[hit]) * amount
    wet = area & (ragged < up * 1.1 - 0.45)
    image[wet] += (MUD - image[wet]) * amount * 0.8


def specks(image: np.ndarray, area: Mask, share: float, colour: np.ndarray, seed: int) -> None:
    """Chaff and dust of the corn: single pixels."""
    hit = area & (np.random.default_rng(seed).random(image.shape[:2]) < share)
    image[hit] = image[hit] * 0.35 + colour * 0.65


def scratch(image: np.ndarray, start: tuple[int, int], end: tuple[int, int], amount: float = 0.7) -> None:
    long = max(abs(end[0] - start[0]), abs(end[1] - start[1]))
    for step in range(long + 1):
        x = round(start[0] + (end[0] - start[0]) * step / long)
        y = round(start[1] + (end[1] - start[1]) * step / long)
        image[y, x] += (SCRATCH - image[y, x]) * amount


def soiled(source: Path, tops: Sequence[tuple[int, int, int, int]], seed: int) -> np.ndarray:
    """Alina and Danil as they always were, with the same earth on knees, hems, elbows and shoes as Kira (one layout for all)."""
    image = px.load(source)
    shape = image.shape[:2]
    jeans, shoes = px.rect(shape, 0, 128, 112, 256), px.rect(shape, 161, 136, 256, 205)
    top, sleeve = px.rect(shape, 0, 0, 172, 128), px.rect(shape, 112, 128, 161, 204)
    smear(image, jeans, [(28, 199, 17, 17), (84, 201, 18, 16)], DUST, 0.5, seed)
    smear(image, jeans, [(28, 200, 13, 12), (84, 202, 13, 11)], EARTH, 0.7, seed + 1)
    smear(image, jeans, [(12, 156, 11, 12), (98, 164, 12, 12)], DUST, 0.4, seed + 2)
    splash(image, jeans, 216, 262, EARTH, 0.65, seed + 3)
    smear(image, top, tops, EARTH, 0.6, seed + 5)
    splash(image, top, 100, 140, EARTH, 0.45, seed + 6)
    smear(image, sleeve, [(134, 167, 19, 12)], EARTH, 0.65, seed + 8)
    splash(image, shoes, 170, 212, EARTH, 0.65, seed + 9)
    specks(image, top | sleeve, 0.012, DUST, seed + 11)
    return px.reduce(image, 128)


def kira() -> np.ndarray:
    """The dirty one: what she wears clean, after the corn and a night on the ground."""
    image = px.load(HOME / "p4/tex_p4_body.png")
    shape = image.shape[:2]
    front, back = px.rect(shape, 0, 0, 86, 128), px.rect(shape, 86, 0, 172, 128)
    sleeve, jeans = px.rect(shape, 112, 128, 161, 204), px.rect(shape, 0, 128, 112, 256)
    shoes, face = px.rect(shape, 161, 136, 256, 205), px.rect(shape, 172, 0, 245, 68)
    knit = front | back | sleeve
    # The whole of it greyer, in broad patches.
    dull = px.noise(shape, 11.0, 3)
    worn = knit | jeans | shoes
    image[worn] = image[worn] * (0.93 - 0.16 * dull[worn])[:, None] + (EARTH * 0.10 * dull[worn][:, None])
    smear(image, front, [(20, 74, 15, 19), (63, 96, 19, 15), (30, 112, 24, 10), (70, 48, 9, 13)], EARTH, 0.62, 11)
    smear(image, back, [(112, 40, 20, 16), (148, 78, 17, 22), (104, 100, 20, 16), (134, 114, 28, 9)], EARTH, 0.6, 12)
    smear(image, front, [(60, 100, 11, 8), (18, 80, 8, 11)], MUD, 0.5, 13)
    splash(image, front | back, 92, 134, EARTH, 0.5, 14)
    # Elbows, and the cuffs she wiped her face with.
    smear(image, sleeve, [(134, 167, 20, 12)], EARTH, 0.78, 15)
    smear(image, sleeve, [(130, 169, 11, 6)], MUD, 0.7, 16)
    splash(image, sleeve, 180, 214, EARTH, 0.6, 17)
    # Knees, then the hem.
    smear(image, jeans, [(28, 199, 17, 17), (84, 201, 18, 16)], DUST, 0.5, 18)
    smear(image, jeans, [(28, 200, 13, 12), (84, 202, 13, 11)], EARTH, 0.85, 19)
    smear(image, jeans, [(30, 202, 8, 7), (82, 204, 8, 6)], MUD, 0.8, 20)
    smear(image, jeans, [(12, 152, 12, 10), (98, 160, 11, 14)], DUST, 0.45, 21)
    splash(image, jeans, 214, 256, EARTH, 0.8, 22)
    smear(image, shoes, [(187, 178, 24, 20), (234, 180, 24, 18), (184, 150, 22, 10), (236, 150, 22, 10)], EARTH, 0.62, 23)
    splash(image, shoes, 172, 208, EARTH, 0.85, 24)
    # The face: a wiped cheek, the chin, a scratch.
    smear(image, face, [(193, 36, 8, 7), (221, 47, 7, 5), (206, 57, 7, 4), (219, 6, 7, 4)], EARTH, 0.4, 25, 2.0)
    scratch(image, (221, 31), (225, 36))
    smear(image, px.rect(shape, 112, 204, 193, 256), [(178, 226, 14, 10), (125, 240, 12, 12)], EARTH, 0.4, 26)
    specks(image, knit | px.rect(shape, 172, 68, 256, 136), 0.016, DUST, 27)
    return px.reduce(image, 128)


# ---- hands: 128 pixels, one layout ------------------------------------------------------------------------------------

WRIST_ROWS = 10


def _wrist_goes_on(image: np.ndarray, model: Path) -> bool:
    """A clean hand's first rows have the colours of the clean forearm; on the dirty one they take those of the dirty forearm."""
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "hands"))
    import build_hands

    wrist = build_hands.worn_wrist(str(model))
    if wrist is None:
        return False
    clean, dirty = (np.asarray(one) / 255.0 for one in wrist)
    image *= 1.0 + (dirty / clean - 1.0)[None] * build_hands.wrist_share()[:, None, None]
    return True


def dirty_hand(clean: Path, model: Path, seed: int) -> np.ndarray:
    """Above the palm (its middle) and the back (its sides), below the ten halves of the fingers, their tips at the bottom."""
    image = px.load(clean)
    is_bare = _wrist_goes_on(image, model)
    before = image.copy()
    shape = image.shape[:2]
    whole = np.ones(shape, bool)
    skin = np.median(image.reshape(-1, 3), axis=0)
    # On dark skin earth is lighter than the skin, on light skin darker.
    is_light = px.luma(skin) > 0.35
    earth = skin * 0.62 * np.array([0.98, 0.93, 0.86]) if is_light else EARTH
    light = px.blur(px.luma(image), 0.6)
    crease = light < px.blur(light, 3.0) - 0.022
    ragged = px.noise(shape, 5.0, seed)
    image[crease] += (MUD - image[crease]) * (0.12 + 0.4 * ragged[crease])[:, None]
    tips = px.rect(shape, 0, 64, 128, 128)
    splash(image, tips, 92, 140, earth, 0.5, seed + 2)
    palm = [(64, 20, 22, 14), (48, 50, 16, 12), (82, 44, 14, 14)]
    backs = [(12, 34, 14, 18), (116, 40, 13, 16), (104, 10, 14, 9), (20, 6, 16, 8)]
    smear(image, whole, palm + backs, earth, 0.95 if is_light else 0.6, seed + 3, 5.0)
    smear(image, whole, [(56, 40, 9, 5), (116, 48, 7, 6), (10, 50, 8, 6)], MUD, 0.35, seed + 4)
    # Black under and round the nails.
    for x in (0, 21, 46, 71, 96, 121):
        frame = px.rect(shape, max(x - 1, 0), 117, min(x + 10, 128), 128) & ~px.rect(shape, max(x + 1, 0), 119, min(x + 8, 128), 125)
        image[frame] += (MUD * 0.8 - image[frame]) * 0.55
    scratch(image, (109, 22), (117, 30))
    scratch(image, (15, 18), (11, 26), 0.55)
    # The first rows are the wrist, painted in the colours of the forearm: earth on them would draw a line across the arm.
    wrist = np.clip((np.arange(128) - WRIST_ROWS) / 12.0, 0.0, 1.0)[:, None, None]
    return px.reduce(before + (image - before) * wrist, 64 if is_bare else 32)


# ---- Timur: two painted views ------------------------------------------------------------------------------------------

JACKET = px.hexes("1e2025 2c2f37 3d414c 4f5461 606673 727884")
PIPING = px.hexes("a3977f c6b99e ddd1b8")
SHIRT = px.hexes("6f6557 978b78 bcaf9a d3c7b1 e2d8c4")
CARGO = px.hexes("1c1e17 2c2f25 3e4132 505341 61644f 72755f")
CUFF = px.hexes("3b3c30 595a48 747561 8a8a75")
CAP = px.hexes("351c1d 5a2f2e 7b403d 925350 a5665f")
SKIN = px.hexes("4a3224 7a5640 a37a5c bf9675 d2ac8a")
ARM = px.hexes("54392c 7c5a47 99735d a88069 b48b74")
HAIR = px.hexes("16100e 281d19 3b2c26 514038")
LEATHER = px.hexes("261c16 40301f 5c4531 785c42 927556")
SHOE = px.hexes("1c1b20 2d2c33 414049 565560")
SOCK = px.hexes("7a736a a29a8f c3bbae d6cec0")
PLAIN = px.hexes("7c7a78")[0]
# So far the figure's own colours run on past its outline, where the triangles of its rim reach (pixels).
RIM = 16


def _at(corner: tuple[int, int], outline: str) -> list[px.Point]:
    """An outline drawn on a piece of the picture four times enlarged: "x,y x,y ..." from the piece's corner."""
    return [(corner[0] + float(x) / 4.0, corner[1] + float(y) / 4.0) for x, y in (pair.split(",") for pair in outline.split())]


def _figure(image: np.ndarray) -> Mask:
    """Everything but the grey wall he stands before."""
    wall = (np.ptp(image, axis=2) < 0.035) & (np.abs(px.luma(image) - 0.745) < 0.075)
    outside = np.zeros_like(wall)
    outside[0], outside[-1], outside[:, 0], outside[:, -1] = wall[0], wall[-1], wall[:, 0], wall[:, -1]
    reached = -1
    while outside.sum() > reached:
        reached = outside.sum()
        # Views of the same picture: from the top, the bottom, the left and the right.
        for seen, free in ((outside, wall), (outside[::-1], wall[::-1]), (outside.T, wall.T), (outside.T[::-1], wall.T[::-1])):
            for row in range(1, len(seen)):
                seen[row] |= seen[row - 1] & free[row]
    return ~outside


def _settle(image: np.ndarray, figure: Mask) -> np.ndarray:
    """The wall is one flat colour (it is never seen, and packs to nothing); the outline loses its grey seam."""
    solid = figure & ~px.grow(~figure, 2)
    out, known = image.copy(), solid.copy()
    for _ in range(RIM):
        total, count = np.zeros_like(out), np.zeros(known.shape)
        for way in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            total += np.roll(np.where(known[..., None], out, 0.0), way, (0, 1))
            count += np.roll(known, way, (0, 1))
        fresh = ~known & (count > 0)
        out[fresh] = total[fresh] / count[fresh][:, None]
        known |= fresh
    out[~known] = PLAIN
    # The graphics card packs blocks of four: an odd width would be padded on one side, which shifts the whole picture on him.
    # Three columns said twice keep every point at its place in the UV.
    wide = (out.shape[1] + 3) // 4 * 4
    return out[:, ((np.arange(wide) + 0.5) * out.shape[1] / wide).astype(int)]


def _cloth(image: np.ndarray, mask: Mask, colours: np.ndarray, warm: tuple[float, float] | None, extra: Mask | None = None, **how: float) -> None:
    """A piece of the scan: `warm` are the bounds of red less blue its clean cloth keeps to; what lies outside is a stain."""
    stain = np.zeros(mask.shape, bool) if extra is None else extra & mask
    if warm is not None:
        tint = px.blur(image[..., 0] - image[..., 2], 1.0)
        stain = stain | mask & ((tint < warm[0]) | (tint > warm[1]))
    if stain.sum() > mask.sum() * 0.75:
        raise ValueError("nearly all of it would be a stain: wrong bounds")
    repaint(image, mask, colours, stain=stain, smooth=(4, 0.04), steps=14, dither=0.0, **{"detail": 0.15, **how})


def _spots(shape: tuple[int, int], *places: tuple[float, float, float, float]) -> Mask:
    out = np.zeros(shape, bool)
    for x, y, rx, ry in places:
        out |= px.ellipse(shape, x, y, rx, ry) > 0.0
    return out


def _shod(image: np.ndarray, area: Mask, sole: Mask, toe: Mask) -> None:
    light = px.luma(image)
    laces = area & ~sole & ~toe & (light > 0.44)
    _cloth(image, area & ~sole & ~toe & ~laces, SHOE, None, flat=0.3)
    repaint(image, laces, RUBBER, steps=5, dither=0.0, span=(0.1, 1.0))
    for part in (toe, sole):
        repaint(image, area & part, RUBBER, smooth=(4, 0.12), flat=0.7, steps=6, dither=0.0, span=(0.15, 1.0))


FRONT_ARM = [(238, 742), (262, 728), (292, 768), (240, 802), (168, 852), (145, 910), (120, 932), (70, 932), (75, 880), (110, 830), (155, 790), (205, 742)]
BACK_ARM = [(655, 757), (690, 733), (708, 734), (780, 780), (815, 825), (870, 928), (830, 934), (793, 908), (770, 852), (698, 807)]


def _tattoo(shape: tuple[int, int], light: np.ndarray) -> Mask:
    return px.rect(shape, 214, 754, 248, 788) & (light < px.blur(light, 5.0) - 0.05)


def _dirty_arm(image: np.ndarray, arm: Mask, ink: Mask, places: Sequence[tuple[float, float, float, float]], seed: int) -> None:
    """The dirty set is the scan as it is, but for the bare arm: the shadow of the wall beside it runs down it as a green strip
    and ends at the wrist in a hard line. The skin is painted as on the clean one, a little darker, with earth rubbed in."""
    _cloth(image, arm & ~ink, ARM * 0.93, (0.12, 0.28), arm & (px.luma(image) < 0.36), flat=0.35, span=(0.35, 0.95))
    smear(image, arm & ~ink, places, EARTH, 0.55, seed, 9.0)


def timur_front(is_clean: bool) -> np.ndarray:
    image = px.load(SKATER / "skater_Character.png")
    shape = image.shape[:2]
    figure = _figure(image)
    if not is_clean:
        arm = px.polygon(shape, FRONT_ARM) & figure
        _dirty_arm(image, arm, _tattoo(shape, px.luma(image)), [(160, 828, 24, 22), (258, 752, 20, 14)], 5)
        return px.reduce(_settle(image, figure), 160)
    top, low = (330, 430), (330, 870)
    part = lambda corner, outline: px.polygon(shape, _at(corner, outline)) & figure
    light = px.luma(image)
    tint = image[..., 0] - image[..., 2]
    tee = part(top, "430,640 475,700 490,790 500,1000 512,1200 532,1340 522,1600 502,1740 495,1840 690,1840 680,1600 668,1300 656,1000 650,800 660,720 705,640")
    tee |= part(low, "165,40 300,36 400,20 480,0 690,0 700,72 940,50 980,378 830,380 580,277 445,202 410,120 165,74")
    neck = part(top, "448,490 674,490 674,590 712,640 660,655 640,672 520,676 425,632 450,590")
    tee &= ~neck
    arm = px.polygon(shape, FRONT_ARM) & figure
    hand = px.polygon(shape, [(776, 878), (800, 868), (826, 866), (852, 928), (830, 934), (796, 908)]) & figure
    zips = part(top, "450,815 478,815 478,1000 505,1240 528,1340 516,1600 500,1740 470,1740 490,1500 505,1360 480,1240 455,1000")
    zips |= part(top, "665,820 692,800 692,1000 700,1300 698,1740 676,1740 676,1300 662,1000")
    jacket = figure & px.rect(shape, 0, 572, 941, 892) & ~tee & ~neck & ~arm & ~hand & ~zips
    jacket &= ~part(low, "165,74 410,120 445,202 580,277 830,380 980,378 980,900 0,900 0,110")
    bands = part(top, "770,640 960,695 1420,1110 1485,1270 1415,1365 1180,1125 940,845 790,725")
    bands |= px.polygon(shape, [(418, 588), (418, 612), (330, 662), (300, 690), (245, 712), (236, 690), (300, 645), (370, 602)])
    piping = jacket & bands & (px.blur(tint, 0.6) > 0.035) & (light > 0.33)
    collar = jacket & part(top, "330,745 340,640 385,585 455,590 480,700 485,770 385,700") | jacket & part(top, "812,772 800,650 745,585 670,585 662,700 655,800 768,735")
    _cloth(image, jacket & ~piping & ~collar, JACKET, (-0.2, 0.0), flat=0.15, span=(0.0, 0.95))
    _cloth(image, collar, JACKET, None, flat=0.1, span=(0.0, 1.0))
    repaint(image, piping, PIPING, smooth=(3, 0.2), flat=0.9, steps=5, dither=0.0)
    holes = _spots(shape, (451, 907, 9, 9), (488, 803, 10, 15), (485, 676, 26, 26), (538, 935, 34, 30))
    _cloth(image, tee, SHIRT, (0.06, 0.225), holes | (tee & ((light < 0.33) | (light < px.blur_in(light, tee, 6.0) - 0.04))), flat=0.6, span=(0.15, 1.0))
    trousers = part(low, "150,60 420,60 990,370 1135,1430 1090,1605 1010,1590 920,1472 800,1520 742,1690 665,1655 596,1450 640,1230 560,370 480,990 458,1110 436,1264 56,1214 70,1085 105,900 135,530") & ~tee
    pouch = part(low, "92,144 150,144 178,72 348,96 308,300 308,482 262,482 244,544 138,544 58,508 56,250")
    cuff = part(low, "68,1085 130,1072 300,1098 460,1110 438,1266 165,1228 56,1214")
    torn = _spots(shape, (538, 1035, 38, 52), (405, 1034, 26, 20))
    _cloth(image, trousers & ~pouch & ~cuff, CARGO, (0.02, 0.105), torn, flat=0.35)
    _cloth(image, cuff, CUFF, None, flat=0.5)
    _cloth(image, pouch & (light < 0.6), LEATHER, (0.03, 0.2), flat=0.3)
    skin = arm | hand | part(low, "160,1228 334,1250 328,1346 166,1342")
    ink = _tattoo(shape, light)
    _cloth(image, skin & ~ink, ARM, (0.12, 0.28), skin & (light < 0.36), flat=0.35, span=(0.5, 0.95))
    _cloth(image, part(low, "155,1342 328,1342 326,1470 156,1466"), SOCK, None, flat=0.5, detail=0.8)
    right = part(low, "160,1440 320,1440 366,1560 370,1725 342,1772 34,1770 34,1685 60,1600 92,1480")
    left = part(low, "800,1520 915,1478 1030,1592 1088,1690 1088,1768 795,1768 738,1732 740,1650") & ~trousers
    _shod(image, right, part(low, "34,1684 180,1690 345,1684 366,1640 372,1725 342,1772 34,1770"), part(low, "76,1690 110,1645 170,1628 250,1645 296,1692"))
    _shod(image, left, part(low, "736,1652 800,1692 1088,1684 1088,1768 795,1768 738,1732"), part(low, "882,1690 910,1650 1000,1640 1056,1688"))
    _timur_face(image, figure, neck, top)
    return _settle(image, figure)


def _timur_face(image: np.ndarray, figure: Mask, neck: Mask, top: tuple[int, int]) -> None:
    """The same tired eyes, but he has slept and washed: no bruised rings, no raw nose, no grime along the jaw."""
    shape = image.shape[:2]
    part = lambda outline: px.polygon(shape, _at(top, outline)) & figure
    light = px.luma(image)
    tint = image[..., 0] - image[..., 2]
    cap = part("356,245 362,160 392,100 480,38 560,26 636,33 728,100 758,215 850,322 780,348 716,240 704,206 640,188 480,188 440,204 385,232")
    strap = part("474,196 490,130 560,105 622,115 650,192")
    _cloth(image, cap & ~strap, CAP, None, cap & (tint < 0.085), flat=0.45, span=(0.05, 1.0))
    head = part("372,370 425,190 700,190 756,370 720,420 690,500 672,545 450,545 436,480 420,420")
    skin = head & (tint > 0.1) & (light > 0.2)
    eyes = part("458,300 485,280 512,285 520,300 505,316 478,316") | part("606,300 625,284 650,284 662,300 645,314 620,314")
    brows = part("430,268 450,240 545,232 545,262 450,262") | part("580,232 690,240 692,268 660,262 582,262")
    mouth = part("498,455 535,434 570,434 632,455 600,468 520,468")
    kept = eyes | brows | mouth
    rings = part("440,290 540,268 545,340 500,352 445,335") | part("592,268 688,285 690,335 640,352 594,335")
    face = (skin | (rings & (tint > 0.05))) & ~kept
    lifted = light.copy()
    lifted[rings & face] += (0.52 - lifted[rings & face]) * 0.55
    nose = part("525,300 600,300 606,392 520,392") & face
    lifted[nose] += (0.55 - lifted[nose]) * 0.25
    # Taken out of the light only: the colour comes from the ramp, so the red goes with it.
    grey = np.repeat(lifted[..., None], 3, axis=2)
    whole = np.where((face | neck)[..., None], grey, image)
    repaint(whole, face | (neck & (tint > 0.05)), SKIN, smooth=(3, 0.05), flat=0.15, detail=0.15, steps=14, dither=0.0, span=(0.08, 1.0))
    image[face | neck] = whole[face | neck]
    image[mouth] = image[mouth] * np.array([1.08, 1.04, 1.02])


def timur_back(is_clean: bool) -> np.ndarray:
    image = px.load(SKATER / "skater_Back.png")
    shape = image.shape[:2]
    figure = _figure(image)
    if not is_clean:
        _dirty_arm(image, px.polygon(shape, BACK_ARM) & figure, np.zeros(shape, bool), [(738, 785, 26, 18), (806, 842, 18, 24)], 9)
        return px.reduce(_settle(image, figure), 160)
    top, low = (260, 430), (260, 870)
    part = lambda corner, outline: px.polygon(shape, _at(corner, outline)) & figure
    light = px.luma(image)
    tint = image[..., 0] - image[..., 2]
    cap = part(top, "634,268 642,170 676,88 755,34 840,20 925,32 1010,98 1046,180 1046,268 1038,372 980,398 840,406 690,398 648,350")
    hair = part(top, "570,325 640,262 1046,262 1110,320 1100,405 1050,470 1020,525 978,555 952,578 726,578 700,552 645,505 585,402") & ~cap
    arm = px.polygon(shape, BACK_ARM) & figure
    hand = px.polygon(shape, [(103, 862), (152, 882), (157, 905), (120, 934), (88, 934)]) & figure
    jacket = figure & px.rect(shape, 0, 574, 941, 888) & ~arm & ~hand & ~hair
    tee = part(low, "455,60 840,56 1232,46 1232,86 590,378 408,376 426,250") & ~jacket
    bands = px.polygon(shape, [(412, 588), (434, 596), (352, 656), (252, 746), (204, 794), (190, 784), (268, 688), (368, 602)])
    bands |= px.polygon(shape, [(512, 592), (530, 586), (572, 602), (648, 662), (700, 692), (690, 716), (655, 712), (636, 692), (560, 628)])
    piping = jacket & bands & (px.blur(tint, 0.6) > 0.05) & (light > 0.33)
    _cloth(image, jacket & ~piping, JACKET, (-0.2, 0.005), flat=0.3, span=(0.05, 0.95))
    repaint(image, piping, PIPING, smooth=(3, 0.2), flat=0.9, steps=5, dither=0.0)
    _cloth(image, tee, SHIRT, (0.06, 0.2), _spots(shape, (395, 926, 20, 22)) | (light < px.blur_in(light, tee, 6.0) - 0.04), flat=0.6, span=(0.15, 0.95))
    pouch = part(low, "1066,165 1228,88 1254,152 1312,152 1350,250 1340,508 1285,538 1108,530 1080,480")
    cuff = part(low, "936,1120 975,1072 1100,1104 1310,1048 1346,1085 1346,1208 960,1262")
    trousers = part(low, "436,372 590,376 1070,170 1264,530 1306,830 1300,1060 980,1104 930,990 852,372 832,372 762,850 772,1200 735,1280 792,1445 718,1644 660,1690 600,1600 400,1548 350,1608 314,1578 270,1430 330,1320 300,1200 336,1100") & ~pouch & ~cuff & ~tee
    _cloth(image, trousers, CARGO, (0.02, 0.1), _spots(shape, (397, 1032, 24, 26)), flat=0.35)
    _cloth(image, cuff, CUFF, None, flat=0.5)
    _cloth(image, pouch & (light < 0.6), LEATHER, (0.03, 0.2), flat=0.3)
    _cloth(image, arm | hand | part(low, "1056,1218 1250,1210 1240,1350 1066,1350"), ARM, (0.12, 0.28), flat=0.35, span=(0.5, 0.95))
    heel = part(low, "1034,1590 1062,1515 1112,1466 1192,1462 1240,1510 1268,1460 1300,1520 1290,1585 1180,1545 1085,1562")
    _cloth(image, part(low, "1056,1344 1250,1340 1254,1512 1058,1530") & ~heel, SOCK, None, flat=0.5, detail=0.8)
    right = part(low, "1030,1590 1062,1500 1250,1480 1300,1500 1345,1640 1350,1762 1036,1772 1024,1668") & ~part(low, "1062,1340 1250,1340 1245,1465 1110,1465 1062,1515")
    left = part(low, "350,1604 400,1548 540,1552 620,1640 664,1680 664,1728 620,1768 312,1758 312,1668") & ~trousers
    _shod(image, right, part(low, "1024,1664 1350,1676 1350,1764 1036,1772"), heel)
    _shod(image, left, part(low, "310,1664 620,1668 664,1680 664,1728 620,1768 312,1758"), np.zeros(shape, bool))
    _cloth(image, cap, CAP, None, cap & (tint < 0.1), flat=0.5, span=(0.05, 1.0))
    _cloth(image, hair, HAIR, None, flat=0.3)
    return _settle(image, figure)


def main() -> None:
    wanted = sys.argv[1:] or ["timur", "alina", "danil", "kira", "hands"]
    if "alina" in wanted:
        px.save(HOME / "p2/tex_p2_clean.png", alina())
        dirty = soiled(HOME / "p2/tex_p2_body.png", [(18, 84, 13, 15), (68, 62, 11, 15), (104, 40, 17, 14), (146, 88, 17, 17)], 60)
        _even_wrist(dirty)
        px.save(HOME / "p2/char_p2_tex_p2_body.png", dirty)
    if "danil" in wanted:
        px.save(HOME / "p3/tex_p3_clean.png", danil())
        dirty = soiled(HOME / "p3/tex_p3_body.png", [(52, 92, 16, 14), (14, 44, 11, 13), (106, 74, 17, 16), (150, 36, 14, 13)], 80)
        _dark_skin(dirty)
        px.save(HOME / "p3/char_p3_tex_p3_body.png", dirty)
    if "kira" in wanted:
        px.save(HOME / "p4/tex_p4_dirty.png", kira())
    if "timur" in wanted:
        px.save(SKATER / "tex_timur_clean_front.png", timur_front(True))
        px.save(SKATER / "tex_timur_clean_back.png", timur_back(True))
        # Today's clothes are the dirty ones, before a flat wall: a third of the bytes.
        px.save(SKATER / "timur_skater_Character.png", timur_front(False))
        px.save(SKATER / "timur_skater_Back.png", timur_back(False))
    if "hands" in wanted:
        for index, (clean, made) in enumerate({
            SKATER / "timur_skater_tex_hand.png": SKATER / "tex_timur_hand_dirty.png",
            HOME / "p2/char_p2_tex_hand.png": HOME / "p2/tex_p2_hand_dirty.png",
            HOME / "p3/char_p3_tex_hand.png": HOME / "p3/tex_p3_hand_dirty.png",
            HOME / "p4/char_p4_tex_hand.png": HOME / "p4/tex_p4_hand_dirty.png",
        }.items()):
            px.save(made, dirty_hand(clean, clean.with_name(clean.name.replace("_tex_hand.png", ".glb")), 40 + index * 7))


if __name__ == "__main__":
    main()
