"""Arman frightened: two more pictures of his drawn face, and a jaw that comes down.

The face of char_p5 is a drawing of 64 by 64 pixels in the corner of his atlas, on a head without a mouth. So the fright is
drawn too, with the colours that are there (nothing is pasted): `tex_p5_afraid.png` (the brows up and together, white all round
the pupils, the lips drawn back) and `tex_p5_shout.png` (the mouth torn open), `tex_p5_afraid_down.png` the first with the eyes
cast down, and `tex_p5_rage.png`, which is not fear at all (the tenth fall, ArmanKnock): the brows right down on eyes that are nearly all
white, the mouth torn to the cheeks. The head gets one blend shape, `mouth_open`: chin and jaw go down, the cheeks in; the painted mouth is stretched with them.
Run from the root of the project: python tools/scares/build_arman_fear.py"""

from __future__ import annotations

import os

import numpy as np
from PIL import Image, ImageDraw

from glbkit import MODELS, build_hands

FOLDER = os.path.join(MODELS, "characters", "p5")
MODEL = os.path.join(FOLDER, "char_p5.glb")
ATLAS = os.path.join(FOLDER, "tex_p5_body.png")
# The face lies in this part of the atlas; its middle is between two pixels.
MIDDLE, HALF, HEIGHT = 208, 26, 64
SHAPE = "mouth_open"
# Metres of the head at rest: the row of the lips, and the row of the chin.
LIPS, CHIN = 1.551, 1.524
DROPS, BACK, CHEEKS = 0.026, 0.006, 0.09

LIGHT, SKIN, SHADE, DARK = (236, 190, 152), (208, 163, 125), (184, 130, 95), (147, 93, 67)
RED, HAIR, BLACK, TEETH = (115, 57, 51), (72, 50, 36), (17, 14, 18), (172, 158, 134)
WHITE, GREY, IRIS, TONGUE, MOUTH = (204, 199, 196), (137, 133, 146), (40, 40, 48), (96, 40, 40), (28, 12, 14)


class Half:
    """The right half of the picture (x from the middle outwards, y from the top); the left is its mirror."""

    def __init__(self, atlas: Image.Image) -> None:
        self.face = atlas.crop((MIDDLE, 0, MIDDLE + HALF, HEIGHT))
        self.pen = ImageDraw.Draw(self.face)

    def area(self, points: list[tuple[int, int]], colour) -> None:
        self.pen.polygon(points, fill=colour)

    def line(self, points: list[tuple[int, int]], colour) -> None:
        self.pen.line(points, fill=colour)

    def rows(self, first: int, rows: list[tuple[int, int]], colour) -> None:
        """Row by row from `first` down: from which pixel to which."""
        for y, (a, b) in enumerate(rows, first):
            self.pen.line([(a, y), (b, y)], fill=colour)

    def onto(self, atlas: Image.Image) -> Image.Image:
        made = atlas.copy()
        made.paste(self.face, (MIDDLE, 0))
        made.paste(self.face.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (MIDDLE - HALF, 0))
        return made


def wipe(half: Half) -> None:
    """The calm brows, eyes and mouth go."""
    half.rows(17, [(0, 17)] * 9, SKIN)
    half.rows(26, [(3, 18)] * 7, SKIN)
    half.rows(24, [(5, 18)] * 10, SHADE)
    half.rows(46, [(0, 14)] * 9, SKIN)


def eyes(half: Half, down: int) -> None:
    # The hollow round the eye, darkest towards the nose.
    half.rows(20, [(6, 17), (5, 18), (4, 19), (4, 19), (4, 19), (4, 19), (4, 19), (4, 19), (4, 19), (4, 18), (5, 18), (6, 17), (7, 15)], SHADE)
    half.rows(21, [(5, 15), (4, 17), (4, 6), (3, 5), (3, 5), (3, 5), (4, 6), (4, 7), (5, 8)], DARK)
    # White all round what looks out of it: the lids have let go. Under the upper lid it lies in the shadow.
    half.rows(23, [(8, 15), (7, 16), (6, 17), (6, 17), (6, 17), (7, 16), (9, 14)], WHITE)
    half.line([(8, 23), (15, 23)], GREY)
    half.line([(6, 25), (6, 27)], GREY)
    half.line([(17, 25), (17, 27)], GREY)
    half.line([(8, 22), (15, 22)], HAIR)
    half.line([(6, 24), (8, 22)], HAIR)
    half.line([(15, 22), (18, 25)], HAIR)
    half.line([(9, 30), (14, 30)], RED)
    half.line([(6, 28), (8, 30)], RED)
    half.line([(15, 30), (17, 28)], DARK)
    half.rows(24 + down, [(10, 13), (10, 13), (10, 13), (10, 13)], IRIS)
    half.rows(25 + down, [(11, 12), (11, 12)], BLACK)
    half.rows(24 + down, [(13, 13)], GREY)
    # Not slept: the bag under it.
    half.line([(8, 33), (14, 33)], DARK)
    half.line([(14, 33), (17, 31)], SHADE)
    # The brow: up at its inner end, drawn to the middle.
    half.area([(3, 14), (6, 14), (11, 17), (17, 19), (18, 21), (12, 19), (6, 17), (3, 16)], HAIR)
    half.line([(4, 13), (6, 13)], RED)
    half.line([(4, 18), (9, 20)], DARK)
    # The forehead in folds.
    half.line([(0, 8), (8, 9)], SHADE)
    half.line([(0, 11), (6, 11)], DARK)
    half.line([(1, 14), (1, 19)], DARK)


def cheeks(half: Half) -> None:
    half.line([(8, 43), (12, 47)], DARK)
    half.line([(12, 47), (13, 53)], DARK)
    half.rows(36, [(16, 20), (15, 20), (15, 20), (15, 20), (15, 20), (15, 20), (15, 20), (16, 20)], SHADE)


def afraid(atlas: Image.Image, down: int = 0) -> Image.Image:
    half = Half(atlas)
    wipe(half)
    eyes(half, down)
    cheeks(half)
    # The lips drawn back off the teeth, the corners down.
    half.rows(48, [(0, 7), (0, 9), (0, 10), (0, 10), (0, 10), (0, 9)], MOUTH)
    half.rows(48, [(0, 6), (0, 7)], TEETH)
    half.rows(52, [(0, 5)], TEETH)
    half.line([(0, 47), (7, 47)], RED)
    half.line([(7, 47), (11, 51)], RED)
    half.line([(11, 51), (12, 54)], RED)
    half.line([(0, 54), (9, 54)], RED)
    half.line([(0, 56), (6, 56)], DARK)
    return half.onto(atlas)


def shout(atlas: Image.Image) -> Image.Image:
    half = Half(atlas)
    wipe(half)
    eyes(half, 0)
    cheeks(half)
    half.rows(47, [(0, 5), (0, 7), (0, 8), (0, 8), (0, 8), (0, 8), (0, 8), (0, 8), (0, 7), (0, 6), (0, 5)], MOUTH)
    half.rows(47, [(0, 5), (0, 6)], TEETH)
    half.rows(54, [(0, 3), (0, 5), (0, 5), (0, 4)], TONGUE)
    half.line([(0, 46), (6, 46)], RED)
    half.line([(6, 46), (9, 50)], RED)
    half.line([(9, 50), (9, 54)], RED)
    half.line([(9, 54), (6, 58)], RED)
    half.line([(0, 58), (6, 58)], RED)
    return half.onto(atlas)


def rage(atlas: Image.Image) -> Image.Image:
    half = Half(atlas)
    wipe(half)
    # The sockets are holes, darkest at the nose.
    half.rows(18, [(5, 17), (4, 19), (3, 20), (3, 20), (2, 20), (2, 20), (2, 20), (2, 20), (2, 20), (2, 20), (3, 20), (3, 19), (4, 19), (5, 18), (6, 17),
                   (8, 15)], DARK)
    half.rows(20, [(6, 16), (4, 17), (3, 18), (3, 18), (3, 18), (3, 18), (3, 18), (4, 18), (4, 18), (5, 17), (6, 16), (8, 14)], HAIR)
    half.rows(21, [(7, 15), (5, 17), (4, 18), (4, 18), (4, 18), (4, 18), (5, 18), (5, 17), (7, 16), (9, 14)], BLACK)
    # No lids are left: white all round, and the pupils are two pins that look at nobody but you.
    half.rows(22, [(9, 14), (7, 16), (6, 17), (6, 17), (6, 17), (7, 16), (8, 15)], WHITE)
    half.line([(9, 22), (14, 22)], GREY)
    half.line([(6, 24), (6, 26)], GREY)
    half.line([(17, 24), (17, 26)], RED)
    half.line([(8, 28), (15, 28)], RED)
    half.line([(15, 25), (16, 24)], RED)
    half.rows(25, [(11, 12)], BLACK)
    half.line([(11, 24), (12, 24)], BLACK)
    # The brow hardly moves: it has come down a little over the nose, no more than that.
    half.area([(4, 18), (7, 16), (13, 14), (18, 16), (18, 17), (12, 16), (7, 19), (4, 20)], HAIR)
    half.line([(1, 14), (1, 21)], DARK)
    half.line([(3, 16), (2, 19)], DARK)
    half.line([(0, 29), (3, 31)], SHADE)
    half.line([(7, 33), (14, 33)], DARK)
    half.line([(5, 32), (8, 35)], SHADE)
    # The cheeks have fallen in.
    half.rows(34, [(15, 20), (14, 20), (13, 20), (12, 20), (12, 20), (12, 20), (12, 20), (12, 20), (12, 20), (12, 20), (13, 20), (13, 20), (14, 20)], SHADE)
    half.rows(37, [(16, 20), (15, 20), (14, 20), (14, 20), (14, 20), (14, 20), (15, 20), (16, 20)], DARK)
    half.line([(5, 39), (9, 42)], DARK)
    half.line([(9, 42), (11, 47)], DARK)
    half.line([(11, 47), (12, 57)], DARK)
    # The mouth goes down and down.
    half.rows(43, [(0, 5), (0, 7), (0, 8), (0, 8), (0, 9), (0, 9), (0, 9), (0, 9), (0, 9), (0, 9), (0, 9), (0, 9), (0, 8), (0, 8), (0, 7), (0, 6), (0, 4)], MOUTH)
    half.rows(47, [(0, 7), (0, 8), (0, 8), (0, 8), (0, 7), (0, 6), (0, 5)], BLACK)
    half.rows(43, [(0, 5), (0, 6), (4, 6)], TEETH)
    half.line([(2, 43), (2, 44)], SHADE)
    half.line([(5, 43), (5, 45)], SHADE)
    half.rows(57, [(0, 5), (0, 4)], TEETH)
    half.line([(2, 57), (2, 58)], SHADE)
    half.rows(54, [(0, 4), (0, 5), (0, 5)], TONGUE)
    half.line([(0, 42), (5, 42)], RED)
    half.line([(5, 42), (9, 46)], RED)
    half.line([(10, 47), (10, 54)], RED)
    half.line([(9, 55), (5, 60)], RED)
    half.line([(0, 60), (5, 60)], RED)
    return half.onto(atlas)


def jaw(at: np.ndarray) -> np.ndarray:
    """Where a point of the head is with the mouth wide open."""
    out = at.copy()
    front = np.clip((at[:, 2] - 0.0) / 0.06, 0.0, 1.0)
    opens = np.clip((LIPS - at[:, 1]) / (LIPS - CHIN), 0.0, 1.0)
    out[:, 1] -= DROPS * opens * (0.35 + 0.65 * front)
    out[:, 2] -= BACK * opens * front
    near_the_lips = np.exp(-(((at[:, 1] - 1.548) / 0.02) ** 2)) * front
    out[:, 0] *= 1.0 - CHEEKS * near_the_lips
    return out


def open_the_mouth() -> int:
    glb = build_hands.Glb(MODEL)
    head = next(mesh for mesh in glb.json["meshes"] if mesh["name"] == "p5_head")
    if head.get("weights"):
        print("the head has its shape already")
        return 0
    moved = 0
    for part in head["primitives"]:
        at = np.asarray(glb.accessors[part["attributes"]["POSITION"]], np.float32)
        normals = np.asarray(glb.accessors[part["attributes"]["NORMAL"]], np.float32)
        # Only the face and the jaw: what is painted from the face's corner of the atlas.
        uv = np.asarray(glb.accessors[part["attributes"]["TEXCOORD_0"]]) * 256.0
        is_face = (uv[:, 0] > 171.0) & (uv[:, 1] < 67.0)
        change = np.where(is_face[:, None], jaw(at) - at, 0.0).astype(np.float32)
        moved += int((np.abs(change).max(1) > 1e-4).sum())
        part["targets"] = [{"POSITION": glb.add(change, "VEC3", True), "NORMAL": glb.add(np.zeros_like(normals), "VEC3")}]
    head["extras"] = {"targetNames": [SHAPE]}
    head["weights"] = [0.0]
    glb.write(MODEL)
    return moved


def main() -> None:
    atlas = Image.open(ATLAS).convert("RGB")
    for name, picture in {"afraid": afraid(atlas), "afraid_down": afraid(atlas, 2), "shout": shout(atlas), "rage": rage(atlas)}.items():
        picture.quantize(48, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(os.path.join(FOLDER, f"tex_p5_{name}.png"), optimize=True)
    print("points that move:", open_the_mouth())


if __name__ == "__main__":
    main()
