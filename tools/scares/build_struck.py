"""Those who are struck out on the farmer's board, the wife in the mirror, and the one more (docs/SCARES.md, section 8):
python tools/scares/build_struck.py [vet post bride nobody]

One build for the four of them: the cage of facekit bent to each, a body on `rig_human` in clothes of its own, one picture of
256 x 256, the clips from struck_clips.py. Files: assets/models/characters/struck/char_<name>.glb; meshes <name>_body, <name>_arms,
<name>_head, <name>_eyes (not all have eyes), and the bride's <name>_veil."""

from __future__ import annotations

import math
import os
import sys
from dataclasses import dataclass, field
from typing import Callable

import numpy as np

import bodykit as bk
import build_asel as ba
import facekit as fk
import glbkit as gk
import struck_clips

SIZE = ba.SIZE
SKIN, EYE, BAG, TEETH, HANDS, LIMB, SHIRT, PANTS, DARK, SLEEVE, HAIR = (
    ba.SKIN, ba.EYE, ba.BAG, ba.TEETH, ba.HANDS, ba.LIMB, ba.SHIRT, ba.PANTS, ba.DARK, ba.SLEEVE, ba.HAIR)
tile, middle, head_weights = ba.tile, ba.middle, ba.weights
HEAD = {"head": 1.0}


@dataclass
class Person:
    """What makes one of them. Lengths of the head in centimetres, of the body in parts of the shared rig."""
    bend: Callable
    face: dict
    paint: Callable
    cloth: Callable
    scale: float = 1.0
    arms: float = 1.0
    shoulders: float = 1.0
    head: float = 1.0
    wide: float = 1.0
    # The coat or dress ends so far under the hips (metres), this much wider than the hips, its rim so ragged.
    hem: float = 0.33
    flare: float = 1.0
    ragged: float = 0.04
    # The sleeve ends at this part of the forearm; the trousers at this part of the shin.
    sleeve: float = 0.3
    trousers: float = 0.74
    hand_colour: tuple = (142, 122, 110)
    hand_dirt: tuple = (50, 38, 30)
    eyes: bool = True
    glow: float = 0.2
    more: Callable | None = None
    parts: dict = field(default_factory=dict)


# ------------------------------------------------------------------ the body (metres, at rest)
def body_of(rest, who: Person) -> tuple[gk.Mesh, gk.Mesh]:
    """The clothes and the legs; the arms with their hands."""
    mesh, arms = gk.Mesh(), gk.Mesh()
    shirt, pants, sleeve, limb = tile(SHIRT), tile(PANTS), tile(SLEEVE), tile(LIMB)
    dark = middle(DARK)
    x_way, z_way = (1, 0, 0), (0, 0, 1)
    k = who.wide

    def y(bone: str) -> float:
        return rest[bone][1, 3]

    def by_side(legs: float):
        def weights(at) -> dict[str, float]:
            left = float(fk.smooth(-0.07, 0.07, at[0]))
            return {"thigh.L": legs * left, "thigh.R": legs * (1 - left), "hips": 1 - legs}
        return weights

    def shoulder(at) -> dict[str, float]:
        out = float(fk.smooth(0.07, 0.15, abs(at[0]))) * 0.45
        return {"chest": 1 - out, "shoulder." + ("L" if at[0] > 0 else "R"): out}

    def span() -> float:
        return abs(rest["upper_arm.L"][0, 3])

    wide = span() * 0.98
    rings = [((0, y("neck") + 0.012, -0.012), x_way, z_way, 0.058, 0.056, {"chest": 0.7, "neck": 0.3}, 0.0, 0),
             ((0, y("neck") - 0.022, -0.012), x_way, z_way, wide * 0.86, 0.068 * k, shoulder, 0.07, 0), ((0, y("neck") - 0.085, -0.006), x_way, z_way, wide, 0.092 * k, shoulder, 0.16, 0),
             ((0, y("chest") + 0.02, 0.0), x_way, z_way, 0.15 * k, 0.1 * k, {"chest": 0.7, "spine": 0.3}, 0.3, 0),
             ((0, y("spine") + 0.03, 0.004), x_way, z_way, 0.136 * k, 0.1 * k, {"spine": 0.8, "hips": 0.2}, 0.45, 0),
             ((0, y("hips") + 0.01, -0.006), x_way, z_way, 0.166 * k, 0.126 * k, {"hips": 1.0}, 0.55, 0)]
    steps = max(2, round(who.hem / 0.18))
    for i in range(1, steps + 1):
        down = i / steps
        grow = 1 + (who.flare - 1) * down
        rings.append(((0, y("hips") - who.hem * down, 0.0), x_way, z_way, 0.19 * k * grow, 0.15 * k * grow, by_side(0.35 + 0.35 * down), 0.55 + 0.45 * down,
                      who.ragged if i == steps else 0))
    bk.tube(mesh, rings, 12, shirt, math.pi / 12, "end", dark)
    for side in bk.SIDES:
        out = 1 if side == "L" else -1

        def at(bone: str) -> np.ndarray:
            return rest[bone + "." + side][:3, 3]

        a, e, w = at("upper_arm"), at("forearm"), at("hand")
        way = gk.build_hands.unit(e - a)
        front = np.array([0, 0, 1.0])
        across = np.cross(way, front) * -1
        up, low, shoulder_bone = "upper_arm." + side, "forearm." + side, "shoulder." + side
        inside = a + (-0.045 * out, 0.004, 0.0)
        arm = [(inside, across, front, 0.038 * k, 0.045 * k, {"chest": 0.5, shoulder_bone: 0.5}, 0.0, 0), (a + way * 0.035, across, front, 0.05 * k, 0.054 * k, {shoulder_bone: 0.4, up: 0.6}, 0.12, 0),
               (a + (e - a) * 0.55, across, front, 0.045 * k, 0.046 * k, {up: 1.0}, 0.4, 0), (e, across, front, 0.041 * k, 0.043 * k, {up: 0.5, low: 0.5}, 0.65, 0)]
        if who.sleeve > 0.45:
            arm.append((e + (w - e) * who.sleeve * 0.55, across, front, 0.039 * k, 0.041 * k, {low: 1.0}, 0.82, 0))
        arm.append((e + (w - e) * who.sleeve, across, front, 0.042 * k, 0.043 * k, {low: 1.0} if who.sleeve < 0.7 else {low: 0.5, "forearm_twist." + side: 0.5}, 1.0, 0.02))
        bk.tube(arms, arm, 8, sleeve, 0.0, "end", dark)
        frame = gk.build_hands.hand_frame(rest, side)
        u, n = frame[:3, 0], frame[:3, 2]
        first = max(0.1, who.sleeve - 0.12)
        bare = [(e + (w - e) * first, u, n, 0.03, 0.03, {low: 1.0}, 0.0, 0), (e + (w - e) * (first + 0.97) / 2, u, n, 0.027, 0.024, {low: 0.6, "forearm_twist." + side: 0.4}, 0.25, 0),
                (w - (w - e) * 0.03, u, n, 0.0245, 0.0195, {"forearm_twist." + side: 0.6, "hand." + side: 0.4}, 0.45, 0),
                # Into the hand, or a bent wrist has a gap in it.
                (w + (w - e) * 0.06, u, n, 0.024, 0.0165, {"hand." + side: 1.0}, 0.5, 0)]
        part = gk.Mesh()
        bk.tube(part, bare, 6, limb)
        bk.outwards(part)
        arms.add(part)
        arms.add(bk.hand(frame, side, tile(HANDS)))
        h, j, f = at("thigh"), at("shin"), at("foot")
        thigh, shin = "thigh." + side, "shin." + side
        leg = [(h + (0, 0.02, -0.005), x_way, z_way, 0.084 * k, 0.1 * k, {"hips": 0.6, thigh: 0.4}, 0.0, 0), (h + (j - h) * 0.3, x_way, z_way, 0.08 * k, 0.088 * k, {thigh: 1.0}, 0.2, 0),
               (h + (j - h) * 0.8, x_way, z_way, 0.064 * k, 0.068 * k, {thigh: 0.9, shin: 0.1}, 0.45, 0), (j, x_way, z_way, 0.059 * k, 0.065 * k, {thigh: 0.5, shin: 0.5}, 0.55, 0),
               (j + (f - j) * 0.3, x_way, z_way, 0.058 * k, 0.064 * k, {shin: 1.0}, 0.68, 0), (j + (f - j) * who.trousers, x_way, z_way, 0.05 * k, 0.055 * k, {shin: 1.0}, 1.0, 0.02)]
        bk.tube(mesh, leg, 8, pants, 0.0, "end", dark)
        bare = [(j + (f - j) * (who.trousers - 0.12), x_way, z_way, 0.037, 0.041, {shin: 1.0}, 0.2, 0), (f + (0, 0.0, -0.004), x_way, z_way, 0.029, 0.034, {shin: 0.5, "foot." + side: 0.5}, 0.42, 0)]
        part = gk.Mesh()
        bk.tube(part, bare, 6, limb)
        mesh.add(part)
        mesh.add(bk.foot(rest, side, limb, who.scale))
    return mesh, arms


def strips(mesh: gk.Mesh, lines, widths, box, shape: str = "", moved=None, both_sides: bool = True) -> None:
    """Flat ribbons (hair, torn skin) along lines of points; `moved(number, step, point)` is where one is in `shape`."""
    left, top, wide, high = tile(box)
    for number, line in enumerate(lines):
        rows = []
        for i, at in enumerate(line):
            at = np.array(at, float)
            share = i / (len(line) - 1)
            half = widths[number] * (1.0, 0.95, 0.8, 0.6, 0.12)[min(round(share * 4), 4)] if not shape else widths[number] * (1 - 0.62 * math.sin(math.pi * share))
            row = []
            for x in (-half, half):
                place = at + (x, 0, 0)
                to = {shape: np.asarray(moved(number, i, at), float) + (x, 0, 0)} if shape else None
                row.append(mesh.point(place, (left + wide * (((number * 3.7 + x / max(widths)) / 26) % 1.0), top + high * (0.03 + 0.92 * share)), HEAD, to))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            mesh.quad(a[0], b[0], b[1], a[1])
            if both_sides:
                mesh.quad(a[1], b[1], b[0], a[0])


# ------------------------------------------------------------------ cloth
def _field(box, scale: float, seed: int) -> np.ndarray:
    _l, _t, w, h = box
    ys, xs = np.mgrid[0:h, 0:w]
    random = np.random.default_rng(seed)
    out = np.zeros((h, w))
    for _ in range(10):
        out += np.sin(2 * math.pi * random.integers(-3, 4) * xs / w * max(1, round(w / scale / 4)) + ys / scale * random.uniform(-1.6, 1.6) + random.uniform(0, 7))
    return np.clip(out / 4.5, -1, 1)


def _over(rgb: np.ndarray, colour, share) -> np.ndarray:
    share = np.clip(share, 0, 1)[..., None]
    return rgb * (1 - share) + np.array(colour, float) * share


def _put(c: fk.Canvas, box, rgb: np.ndarray, grain: float = 0.07) -> None:
    l, t, w, h = box
    c.rgb[t:t + h, l:l + w] = rgb * (1 + grain * np.random.default_rng(box[0] + box[1]).uniform(-1, 1, (h, w, 1)))


def cloth(c: fk.Canvas, box, colour, folds: float = 0.18, count: int = 6, stains=(), seed: int = 1) -> None:
    """Plain cloth with folds that run down. `stains`: (colour, share, from, to (parts of the way down), size)."""
    _l, _t, w, h = box
    ys, xs = np.mgrid[0:h, 0:w]
    down = ys / h
    rgb = np.ones((h, w, 3)) * np.array(colour, float)
    rgb *= (1 + folds * np.sin(2 * math.pi * xs / w * count + _field(box, 14, seed) * 2.4) * (0.35 + 0.5 * down))[..., None]
    for number, (shade, share, low, high, size) in enumerate(stains):
        rgb = _over(rgb, shade, share * fk.smooth(low, high, down + 0.3 * _field(box, size, seed + 10 + number)))
    _put(c, box, rgb)


def skin_cloth(c: fk.Canvas, who: Person, skin, dark) -> None:
    """Bare arms, shins, feet and the hands."""
    _l, _t, w, h = LIMB
    ys, _xs = np.mgrid[0:h, 0:w]
    rgb = np.ones((h, w, 3)) * np.array(skin, float)
    rgb = _over(rgb, dark, 0.25 + 0.55 * fk.smooth(-0.3, 0.6, _field(LIMB, 8, 7)) * fk.smooth(0.1, 0.6, ys / h))
    rgb = _over(rgb, dark, fk.smooth(0.7, 1.0, ys / h) * 0.6)
    _put(c, LIMB, rgb)
    l, t, w, h = HANDS
    hands = np.asarray(gk.Image.open(gk.io.BytesIO(gk.build_hands.paint(who.hand_colour))).convert("RGB").resize((w, h), gk.Image.Resampling.BOX), float)
    ys, xs = np.mgrid[0:h, 0:w]
    dirt = 0.35 * fk.smooth(-0.4, 0.6, _field(HANDS, 6, 8)) + 0.75 * fk.smooth(0.72, 1.0, (ys % 32) / 32)
    c.rgb[t:t + h, l:l + w] = _over(hands, who.hand_dirt, dirt)
    l, t, w, h = DARK
    c.rgb[t:t + h, l:l + w] = (9, 8, 9)


def strands(c: fk.Canvas, colour, light) -> None:
    l, t, w, h = HAIR
    ys, xs = np.mgrid[0:h, 0:w]
    column = np.random.default_rng(23).uniform(0, 1, w)
    c.rgb[t:t + h, l:l + w] = np.array(colour, float) + (np.array(light, float) - colour) * (column[xs] ** 2.0)[..., None] * (0.75 + 0.45 * np.sin(ys / 5 + column[xs] * 9))[..., None]


# ------------------------------------------------------------------ faces: what all of them share
def begin(skin: gk.Mesh, others: list[gk.Mesh], colour) -> tuple:
    c = fk.Canvas(SIZE)
    shut, = fk.hollows([skin] + others)
    wide, = fk.hollows([skin] + others, "mouth_open")
    m = c.lay(skin, np.minimum(shut, wide * 0.5 + shut * 0.5))
    x, y, z = (np.nan_to_num(c.at[..., i]) for i in range(3))
    c.rgb[m] = colour
    return c, m, x, y, z


def finish(c: fk.Canvas, m: np.ndarray, dark: float = 0.36) -> None:
    c.rgb[m] *= (dark + (1.06 - dark) * np.clip(c.shade, 0, 1) ** 1.2)[m][:, None]
    c.rgb[m] *= 1 + 0.05 * c.grain(6)[m][:, None]


def lips(c: fk.Canvas, m: np.ndarray, colour, share: float = 0.9) -> None:
    c.mix(m, colour, share * np.maximum(c.line([(0, 5.95, 10.8), (1.9, 5.85, 10.2), (2.9, 5.5, 9.4)], 0.4), c.line([(0, 5.05, 10.8), (1.9, 5.2, 10.1), (2.9, 5.5, 9.4)], 0.45)) ** 0.6)


def nostrils(c: fk.Canvas, m: np.ndarray) -> None:
    c.mix(m, (16, 10, 10), 0.95 * (c.blot((0.75, 7.7, 10.9), (0.65, 0.65, 1.4)) > 0.25))


def lids(c: fk.Canvas, m: np.ndarray, raw, dark) -> None:
    c.mix(m, raw, 0.95 * c.line([(1.7, 12.0, 8.2), (2.7, 11.5, 8.7), (3.8, 11.55, 8.4), (4.8, 12.2, 7.1)], 0.45) ** 0.5)
    c.mix(m, dark, 0.95 * c.line([(1.7, 12.05, 8.2), (2.7, 12.85, 8.8), (3.8, 12.85, 8.5), (4.8, 12.2, 7.1)], 0.45) ** 0.5)


# ------------------------------------------------------------------ 0404, the vet: he has hung by one foot, and all the blood is in his head
def vet_bend(row: int, column: int, at: np.ndarray) -> np.ndarray:
    x, y, z = at
    if row in (fk.CREASE, fk.LIP_UP, fk.NOSE_BASE, fk.NOSE_TIP) and 3 <= column <= 7:
        x *= 1.09
    if row in (fk.UNDER, fk.CHIN) and 2 <= column <= 6:
        x *= 1.06
    if row in (fk.BAG,) and 2 <= column <= 5:
        z += 0.45
        y += 0.15
    if row == fk.LID_UP and column in (3, 4):
        y += 0.3
    if row == fk.LID_LOW and column in (3, 4):
        y -= 0.25
    if row in (fk.NECK, fk.COLLAR):
        x, z = x * 1.06, z * 1.06
    return np.array([x, y, z])


def vet_paint(who: Person, face: fk.Face, skin: gk.Mesh, others: list[gk.Mesh]) -> np.ndarray:
    c, m, x, y, z = begin(skin, others, (132, 84, 84))
    ax = np.abs(x)
    # Dark below (the crown), paler to the neck: what hangs lowest is the darkest.
    c.mix(m, (86, 34, 48), 0.95 * fk.smooth(4.0, 19.0, y + c.noise(3.0, 1) * 2.2))
    c.mix(m, (168, 126, 112), 0.7 * fk.smooth(7.0, -5.0, y + c.noise(2.5, 2) * 1.5))
    c.mix(m, (58, 20, 38), 0.65 * fk.smooth(0.25, 0.9, c.noise(1.7, 3)))
    # The veins stand out on the brow and the temples.
    for places in (((1.2, 15.0, 10.5), (2.0, 17.4, 10.2), (1.5, 20.0, 9.2), (2.6, 22.6, 6.5)), ((6.6, 14.6, 6.8), (7.4, 17.5, 4.5), (6.4, 20.0, 5.0)), ((4.2, 16.4, 9.4), (5.2, 18.6, 8.0))):
        c.mix(m, (34, 12, 34), 0.95 * c.line(places, 0.34) ** 0.7)
    c.mix(m, (38, 12, 24), 0.95 * c.blot((3.1, 12.2, 8.4), (2.9, 2.3, 3.2)) ** 0.8)
    for centre, radius, share in (((0, 10.0, 12.2), (0.9, 3.0, 2.5), .45), ((5.4, 9.9, 8.6), (1.9, 1.1, 2.5), .5), ((2.4, 17, 10.3), (2.5, 1.5, 3), .3)):
        c.mix(m, (176, 104, 104), share * c.blot(centre, radius))
    for places in (((1.6, 8.6, 10.6), (3.2, 7.0, 9.7), (3.8, 4.8, 9.0)), ((1.9, 10.5, 9.3), (3.3, 9.8, 9.4), (4.7, 10.2, 8.8)), ((0.5, 13.2, 10.2), (0.7, 15.2, 10.7))):
        c.mix(m, (46, 14, 24), 0.8 * c.line(places, 0.45) ** 0.7)
    # It ran out of his nose and mouth, and ran the wrong way: up over the cheeks and the eyes to the hair.
    for places in (((0.8, 7.6, 11.0), (1.4, 9.6, 10.9), (1.5, 12.0, 9.3), (2.0, 15.2, 10.5), (1.7, 19.0, 9.6)), ((2.6, 5.7, 9.9), (4.0, 7.6, 9.3), (4.5, 10.4, 8.8), (5.3, 14.4, 8.6), (5.0, 18.4, 8.4))):
        c.mix(m, (26, 5, 8), 0.96 * c.line(places, 0.5, False) ** 0.55)
    c.mix(m & (y < 7.4) & (y > -1.0) & (z > 1), (60, 48, 52), 0.4 * (c.grain(1) > 0.0))
    lips(c, m, (54, 18, 34))
    nostrils(c, m)
    brow = m & (np.abs(y - 14.5 - 0.05 * ax) < 0.55) & (ax > 0.9) & (ax < 5.4) & (z > 6)
    c.mix(brow, (40, 32, 34), 0.85 * (c.grain(7) > -0.45))
    lids(c, m, (150, 30, 36), (20, 6, 10))
    hair = m & ((y > 20.6 - 0.03 * ax * ax + c.noise(0.9, 7) * 0.5) | (z < 2.0) & (y > 9.5) & (ax > 5) | (z < -2) & (y > 4))
    c.mix(hair, (52, 42, 44), 0.55 + 0.35 * (c.grain(4) > 0))
    finish(c, m, 0.4)
    fk.paint_eye(c, EYE, (150, 150, 138), 0.17, (226, 214, 196), 1.0, 0.25)
    fk.paint_mouth(c, BAG)
    fk.paint_teeth(c, TEETH, (202, 186, 142))
    strands(c, (34, 28, 30), (92, 84, 82))
    who.cloth(c, who)
    return c.rgb


def vet_cloth(c: fk.Canvas, who: Person) -> None:
    """A vet's white coat once; now it looks like what hangs beside him."""
    meat = (74, 18, 18)
    cloth(c, SHIRT, (118, 92, 80), 0.28, 7, ((meat, 0.92, -0.25, 0.35, 11), ((40, 10, 12), 0.8, 0.25, 0.8, 7), ((136, 112, 96), 0.35, 0.3, 1.3, 9)))
    cloth(c, SLEEVE, (118, 92, 80), 0.24, 4, ((meat, 0.9, 0.1, 0.8, 7), ((36, 10, 12), 0.7, 0.5, 1.0, 6)), 2)
    cloth(c, PANTS, (58, 50, 46), 0.24, 5, (((34, 22, 20), 0.8, 0.0, 0.7, 9),), 3)
    skin_cloth(c, who, (140, 96, 92), (70, 26, 34))


def vet_more(skin: gk.Mesh) -> None:
    """Head down: what hair he had hangs from his crown."""
    wild = np.random.default_rng(5)
    lines, widths = [], []
    for i in range(13):
        a = i / 13 * 2 * math.pi + 0.2
        r = 5.6 if i % 2 else 3.6
        x, z, y = math.sin(a) * r, math.cos(a) * r - 0.6, 22.6 if i % 2 else 24.3
        long = wild.uniform(5.0, 11.0)
        lines.append([(x, y, z), (x * 1.18, y + long * 0.3, z * 1.15), (x * 1.22, y + long * 0.65, z * 1.18), (x * 1.16 + wild.uniform(-0.6, 0.6), y + long, z * 1.1)])
        widths.append(1.15)
    strips(skin, lines, widths, HAIR)


# ------------------------------------------------------------------ 0405, the postman: he smiles
class Sealed(fk.Face):
    """There is nothing under the lids, so they never part."""

    def wide(self, row: int, column: int) -> np.ndarray:
        return self.base[row, column].copy()

    def shut(self, row: int, column: int) -> np.ndarray:
        return self.base[row, column].copy()


class Grin(fk.Face):
    """The jaw hardly moves: `mouth_open` draws the corners of the mouth out and up to where no mouth goes, and bares every tooth."""
    UP = {0: (0.0, 0.95, 0.0), 1: (0.5, 1.1, 0.0), 2: (1.7, 1.5, -0.35), 3: (2.9, 3.3, -1.9)}
    LOW = {0: (0.0, -1.35, 0.05), 1: (0.5, -1.15, 0.0), 2: (1.8, -0.2, -0.4)}

    def opened(self, row: int, column: int, side: int = 1) -> np.ndarray:
        out = self.base[row, column].copy()
        if row == fk.LIP_UP and column <= 3:
            out += self.UP[column]
        elif row == fk.LIP_LOW and column < 3:
            out += self.LOW[column]
        elif row == fk.LIP_UP and column in (4, 5):
            out += ((0.9, 1.9, -0.2), (0.35, 0.9, 0.0))[column - 4]
        elif row == fk.CREASE and column <= 5:
            out += ((0, -0.5, 0), (0.1, -0.4, 0), (0.5, -0.1, 0), (0.9, 0.6, -0.3), (0.5, 0.9, -0.1), (0.1, 0.4, 0))[column]
        elif row == fk.NOSE_BASE and 1 <= column <= 5:
            out += ((0, 0, 0), (0.2, 0.2, 0), (0.5, 0.7, 0.1), (0.9, 1.5, 0.6), (0.6, 1.4, 0.9), (0.2, 0.7, 0.5))[column]
        elif row == fk.NOSE_TIP and 2 <= column <= 5:
            out += (0.15, 0.7, 0.5)
        elif row == fk.BAG and 2 <= column <= 5:
            out += (0.0, 0.5, 0.25)
        return out

    def rows_of_teeth(self, tile_, weights) -> gk.Mesh:
        """A band of them from ear to ear, long and narrow, all the same: that is what is wrong with them."""
        mesh = gk.Mesh()
        count = 12
        for is_upper in (True, False):
            for i in range(count):
                share = (i + 0.5) / count * 2 - 1
                x = share * 5.1
                half = 5.1 / count * 0.93
                curve = 5.5 + 2.35 * abs(share) ** 2.1
                deep = 9.75 - 0.14 * x * x
                long = (1.55 if is_upper else 1.4) * (1 - 0.4 * share * share)
                out = []
                for px, py, pz in ((x - half, long, 0), (x + half, long, 0), (x + half * 0.92, 0.0, 0.12), (x - half * 0.92, 0.0, 0.12)):
                    open_at = np.array([px, curve + (py if is_upper else -py) + (0.06 if is_upper else -0.06), deep + pz])
                    shut = np.array([px * 0.5, 5.5 + (py if is_upper else -py) * 0.5, deep - 1.2])
                    uv = (tile_[0] + tile_[2] * (i + (0.1 if px < x else 0.9)) / count, tile_[1] + tile_[3] * ((0.06 if py > 0 else 0.45) + (0.0 if is_upper else 0.5)))
                    out.append(mesh.point(shut, uv, weights, {"mouth_open": open_at}))
                a, b, k, d = out
                if is_upper:
                    mesh.quad(d, k, b, a)
                else:
                    mesh.quad(a, b, k, d)
        return mesh


def post_bend(row: int, column: int, at: np.ndarray) -> np.ndarray:
    x, y, z = at
    x *= 0.9
    if row in (fk.UNDER, fk.CHIN) and column < 6:
        x *= 0.86
        y -= 0.5
    if row in (fk.CREASE, fk.LIP_UP, fk.LIP_LOW, fk.NOSE_BASE) and 4 <= column <= 6:
        x, z = x - 0.3, z - 0.3
    if row == fk.NOSE_TIP and column < 2:
        z += 0.5 if column == 0 else 0.0
        y -= 0.4
    if row in (fk.LID_LOW, fk.LID_UP, fk.BAG, fk.FOLD) and 2 <= column <= 5:
        z -= 0.9
    if row == fk.LID_UP and column in (3, 4):
        y += 0.45
    if row == fk.LID_LOW and column in (3, 4):
        y -= 0.55
    if row >= fk.FOREHEAD and y > 15.5:
        # The crown has to go under the cap.
        y = 15.5 + (y - 15.5) * 0.5
    if row in (fk.NECK, fk.COLLAR, fk.THROAT):
        x, z = x * 0.84, z * 0.84
    return np.array([x, y, z])


def post_paint(who: Person, face: fk.Face, skin: gk.Mesh, others: list[gk.Mesh]) -> np.ndarray:
    c, m, x, y, z = begin(skin, others, (182, 174, 156))
    ax = np.abs(x)
    c.mix(m, (206, 200, 182), 0.5 * fk.smooth(0.0, 0.7, c.noise(3.4, 1)))
    c.mix(m, (132, 128, 116), 0.45 * fk.smooth(0.1, 0.8, c.noise(2.6, 2)))
    for centre, radius, share in (((0, 10.0, 12.2), (0.8, 3.4, 2.5), .55), ((5.0, 10.0, 8.4), (2.0, 1.2, 2.5), .75), ((0, 1.6, 10.6), (1.5, 1.2, 2), .5)):
        c.mix(m, (226, 220, 202), share * c.blot(centre, radius))
    # Two holes under the peak of the cap.
    c.mix(m, (12, 9, 10), 1.0 * c.blot((3.0, 12.2, 7.6), (3.1, 2.7, 3.6)) ** 0.45)
    c.mix(m, (40, 32, 32), 0.9 * c.blot((1.4, 12.6, 9.0), (1.3, 2.0, 2.0)))
    c.mix(m, (70, 60, 54), 0.85 * c.blot((5.0, 6.2, 7.0), (1.8, 3.6, 3.0)) ** 0.8)
    # The folds a smile makes, far too many.
    for places in (((1.6, 8.8, 10.4), (3.2, 7.6, 9.6), (4.4, 5.6, 8.6), (4.2, 3.2, 8.2)), ((2.2, 9.4, 9.6), (4.4, 8.6, 8.8), (5.6, 6.2, 7.4)), ((3.0, 9.9, 9.1), (5.6, 9.2, 7.6), (6.4, 7.0, 6.0)),
                   ((5.0, 12.2, 7.2), (6.4, 13.4, 5.8)), ((5.0, 11.8, 7.2), (6.6, 11.6, 5.6)), ((5.0, 11.4, 7.2), (6.2, 10.4, 6.0))):
        c.mix(m, (66, 54, 48), 0.85 * c.line(places, 0.36) ** 0.7)
    lips(c, m, (96, 60, 58), 0.8)
    nostrils(c, m)
    hair = m & ((z < 2.6) & (y > 8.0) & (ax > 4.6) | (z < -1.5) & (y > 3.0))
    c.mix(hair, (54, 50, 48), 0.75 + 0.2 * c.grain(4))
    finish(c, m, 0.34)
    l, t, w, h = EYE
    c.rgb[t:t + h, l:l + w] = (5, 4, 5)
    fk.paint_mouth(c, BAG)
    fk.paint_teeth(c, TEETH, (214, 200, 158))
    strands(c, (24, 28, 40), (38, 44, 60))
    l, t, w, h = HAIR
    c.rgb[t + round(h * 0.72):t + h, l:l + w] = (13, 13, 17)
    c.rgb[t + round(h * 0.76):t + round(h * 0.9), l + w // 2 - 2:l + w // 2 + 2] = (146, 118, 58)
    who.cloth(c, who)
    return c.rgb


def post_cloth(c: fk.Canvas, who: Person) -> None:
    """The dark blue of the post; the seams of the coat grey with dust."""
    dust = (74, 70, 62)
    cloth(c, SHIRT, (34, 40, 58), 0.26, 6, ((dust, 0.5, 0.2, 1.1, 10), ((16, 18, 26), 0.8, -0.1, 0.9, 12)))
    l, t, w, h = SHIRT
    # Buttons of brass down the front, a belt of leather over the shoulder.
    for y in range(t + 26, t + h - 20, 15):
        c.rgb[y:y + 3, l + w // 2 - 1:l + w // 2 + 2] = (150, 122, 60)
    cloth(c, SLEEVE, (34, 40, 58), 0.24, 4, ((dust, 0.5, 0.3, 1.0, 8),), 2)
    cloth(c, PANTS, (26, 28, 38), 0.22, 5, (((60, 54, 46), 0.7, 0.5, 1.1, 9),), 3)
    skin_cloth(c, who, (170, 160, 142), (74, 64, 54))


def post_more(skin: gk.Mesh) -> None:
    """The cap: a band, a flat crown a little too big, a peak low over the eyes."""
    left, top, wide, high = tile(HAIR)
    sides = 14

    def ring(y: float, r: float, tip: float, v: float) -> list[int]:
        out = []
        for i in range(sides + 1):
            a = 2 * math.pi * i / sides
            out.append(skin.point((math.sin(a) * r, y + tip * math.cos(a), math.cos(a) * r * 1.12 + 0.3), (left + wide * (0.04 + 0.92 * i / sides), top + high * v), HEAD))
        return out
    rows = [ring(15.4, 9.4, -0.6, 0.97), ring(18.0, 9.7, -0.3, 0.72), ring(19.4, 12.2, 0.7, 0.4), ring(20.6, 11.8, 1.3, 0.2)]
    for low, up in zip(rows, rows[1:]):
        for i in range(sides):
            skin.quad(low[i], low[i + 1], up[i + 1], up[i])
    lid = skin.point((0, 21.2, 0.3), (left + wide * 0.5, top + high * 0.1), HEAD)
    for i in range(sides):
        skin.faces.append((rows[-1][i], rows[-1][i + 1], lid))
    # The peak.
    inner, outer = [], []
    for i in range(7):
        a = math.radians(-58 + i * 116 / 6)
        inner.append(skin.point((math.sin(a) * 9.4, 15.9 - 0.5 * math.cos(a), math.cos(a) * 10.6 + 0.3), (left + wide * 0.02, top + high * 0.9), HEAD))
        outer.append(skin.point((math.sin(a) * 10.0, 14.0 - 0.7 * math.cos(a), math.cos(a) * 15.2 - 0.8), (left + wide * 0.02, top + high * 0.97), HEAD))
    for i in range(6):
        skin.quad(inner[i], outer[i], outer[i + 1], inner[i + 1])
        skin.quad(inner[i + 1], outer[i + 1], outer[i], inner[i])


# ------------------------------------------------------------------ his wife: only in the glass
def bride_bend(row: int, column: int, at: np.ndarray) -> np.ndarray:
    x, y, z = at
    x *= 0.86
    if row in (fk.UNDER, fk.CHIN) and column < 7:
        x *= 0.82 if column < 5 else 0.92
        z -= 0.3 * (column < 4)
    if row in (fk.CREASE, fk.LIP_UP, fk.LIP_LOW, fk.NOSE_BASE) and 4 <= column <= 6:
        x, z = x - 0.6, z - 0.5
    if row == fk.NOSE_TIP and column < 3:
        x, z = x * 0.8, z - (0.9 if column == 0 else 0.2)
    if row in (fk.BAG, fk.LID_LOW, fk.LID_UP, fk.FOLD) and 2 <= column <= 5:
        z -= 0.7
    if row == fk.LID_UP and column in (3, 4):
        y += 0.35
    if row == fk.LID_LOW and column in (3, 4):
        y -= 0.35
    if row == fk.BROW and column < 6:
        z -= 0.5
    if row in (fk.NECK, fk.COLLAR, fk.THROAT):
        x, z = x * 0.76, z * 0.78
    return np.array([x, y, z])


def bride_paint(who: Person, face: fk.Face, skin: gk.Mesh, others: list[gk.Mesh]) -> np.ndarray:
    c, m, x, y, z = begin(skin, others, (196, 196, 188))
    ax = np.abs(x)
    c.mix(m, (222, 222, 212), 0.55 * fk.smooth(-0.1, 0.7, c.noise(3.4, 1)))
    c.mix(m, (138, 146, 144), 0.5 * fk.smooth(0.1, 0.8, c.noise(2.2, 2)))
    for places in (((5.6, 15.6, 6.4), (4.6, 18.2, 8.6), (5.4, 20.4, 6.6)), ((6.2, 9.0, 5.6), (5.0, 6.4, 7.0), (5.4, 3.4, 5.8)), ((1.0, 16.0, 10.0), (1.8, 19.0, 9.4))):
        c.mix(m, (96, 112, 124), 0.55 * c.line(places, 0.3, False))
    c.mix(m, (18, 14, 20), 1.0 * c.blot((2.9, 12.1, 7.6), (3.1, 2.9, 3.4)) ** 0.5)
    c.mix(m, (34, 28, 34), 0.9 * c.blot((1.4, 12.5, 8.8), (1.2, 2.0, 1.8)))
    c.mix(m, (52, 48, 54), 0.95 * c.blot((4.4, 6.2, 6.8), (1.9, 3.8, 3.0)) ** 0.8)
    # What ran from her eyes ran down to the chin and dried.
    for places in (((2.3, 11.2, 8.4), (2.5, 8.2, 8.8), (2.9, 5.0, 8.6), (2.6, 1.6, 8.8), (2.2, -3.0, 4.4)), ((3.7, 11.2, 8.2), (4.1, 8.4, 8.2), (4.2, 5.4, 7.6), (3.8, 2.4, 7.4))):
        c.mix(m, (14, 10, 14), 0.97 * c.line(places, 0.52) ** 0.5)
    lips(c, m, (28, 16, 22), 0.95)
    nostrils(c, m)
    lids(c, m, (60, 28, 36), (10, 6, 10))
    for places in (((0.9, -0.8, 4), (0.5, -8.5, 3.8)), ((2.7, -0.8, 3.4), (1.7, -8.5, 3.6))):
        c.mix(m, (80, 80, 84), 0.8 * c.line(places, 0.6))
    hair = m & ((y > 19.6 - 0.05 * ax * ax) | (z < 3.0) & (y > 9) & (ax > 4.2) | (z < -1.5) & (y > 1.5))
    c.mix(hair, (26, 24, 26), 1.0)
    finish(c, m, 0.36)
    fk.paint_eye(c, EYE, (18, 16, 20), 0.3, (222, 222, 214), 0.5, 0.2)
    fk.paint_mouth(c, BAG)
    fk.paint_teeth(c, TEETH, (168, 156, 128))
    strands(c, (22, 20, 22), (58, 54, 56))
    who.cloth(c, who)
    return c.rgb


def bride_cloth(c: fk.Canvas, who: Person) -> None:
    """The dress from the dummy: white once, yellow with years, black at its hem."""
    cloth(c, SHIRT, (186, 182, 164), 0.22, 11, (((134, 120, 88), 0.55, 0.2, 1.0, 10), ((44, 38, 34), 0.95, 0.72, 1.05, 8)))
    cloth(c, SLEEVE, (190, 186, 168), 0.2, 6, (((120, 108, 82), 0.6, 0.3, 1.1, 7),), 2)
    cloth(c, PANTS, (150, 146, 132), 0.2, 6, (), 3)
    skin_cloth(c, who, (176, 176, 168), (70, 72, 76))


def bride_more(skin: gk.Mesh) -> None:
    lines, widths = [], []
    wild = np.random.default_rng(3)
    for i in range(14):
        side = 1 if i % 2 else -1
        x0 = side * (3.5 + 0.55 * (i // 2))
        z0 = 8.8 - 0.95 * (i // 2)
        lines.append([(x0 * 0.7, 22.0, z0 * 0.72), (x0 * 1.32, 16.0, z0 + 0.4), (x0 * 1.44, 8.0, z0 + 0.2), (x0 * 1.36, -2.0, z0 - 0.6), (x0 * 1.25 + wild.uniform(-0.8, 0.8), -16 - wild.uniform(0, 9), z0 - 1.0)])
        widths.append(1.35)
    strips(skin, lines, widths, HAIR)


def bride_veil() -> gk.Mesh:
    """Behind her to the waist, and before her face to the chin. The game gives it its thin look."""
    mesh = gk.Mesh()
    left, top, wide, high = tile(SHIRT)
    rows = []
    levels = ((26.2, 0.5, 0.5), (24.4, 6.6, 6.6), (17.5, 10.0, 11.4), (8.0, 11.0, 13.2), (-4.0, 11.8, 13.6), (-20.0, 15.0, 12.0), (-44.0, 20.0, 15.0))
    sides = 18
    for k, (y, rx, rz) in enumerate(levels):
        row = []
        for i in range(sides + 1):
            a = 2 * math.pi * i / sides + math.pi
            fold = 1 + 0.06 * math.sin(i * 2.6 + k) * (k > 1)
            weights = HEAD if k < 5 else {"chest": 0.7, "head": 0.3}
            row.append(mesh.point((math.sin(a) * rx * fold, y + 0.8 * math.sin(i * 1.7) * (k > 4), math.cos(a) * rz * fold - 0.6), (left + wide * (0.05 + 0.9 * i / sides), top + high * (0.05 + 0.5 * k / 6)), weights))
        rows.append(row)
    for k, (low, up) in enumerate(zip(rows[1:], rows)):
        for i in range(sides):
            # Before the face it ends under the chin.
            if k >= 4 and 6 <= i <= 11:
                continue
            mesh.quad(low[i], low[i + 1], up[i + 1], up[i])
    return mesh


# ------------------------------------------------------------------ the one more: skin where a face belongs
def nobody_bend(row: int, column: int, at: np.ndarray) -> np.ndarray:
    x, y, z = at
    x *= 0.94
    if row in (fk.NOSE_BASE, fk.NOSE_TIP, fk.BAG, fk.LID_UP) and column == 0:
        z = {fk.NOSE_BASE: 10.9, fk.NOSE_TIP: 10.8, fk.BAG: 10.5, fk.LID_UP: 10.3}[row]
    if row in (fk.NOSE_BASE, fk.NOSE_TIP) and column in (1, 2):
        z = 10.7 if column == 1 else 10.3
    # No lids, no balls: the skin goes over two shallow dents.
    if row in (fk.LID_LOW, fk.LID_UP) and column in (3, 4):
        y = 12.15
        z = 8.75 if column == 3 else 8.35
    if row in (fk.BAG, fk.FOLD, fk.LID_UP) and column in (1, 2):
        z = {1: 9.95, 2: 9.25}[column]
    if row == fk.BROW and column < 6:
        z -= 0.35
    if row in (fk.LIP_UP, fk.LIP_LOW) and column < 3:
        z -= 0.35
        y = 5.52 + (0.04 if row == fk.LIP_UP else -0.04)
    if row in (fk.UNDER, fk.CHIN) and column < 7:
        x *= 0.9
    if row >= fk.FOREHEAD and row < fk.CROWN:
        y += 0.9 * (row - fk.FOREHEAD) / 3
        x, z = x * 0.97, z * 1.02
    if row in (fk.NECK, fk.COLLAR, fk.THROAT):
        x, z = x * 0.78, z * 0.8
    return np.array([x, y, z])


def nobody_paint(who: Person, face: fk.Face, skin: gk.Mesh, others: list[gk.Mesh]) -> np.ndarray:
    c, m, x, y, z = begin(skin, others, (170, 158, 146))
    c.mix(m, (186, 174, 162), 0.35 * fk.smooth(-0.1, 0.7, c.noise(3.6, 1)))
    c.mix(m, (122, 108, 106), 0.22 * fk.smooth(0.1, 0.8, c.noise(2.6, 2)))
    c.mix(m, (92, 76, 82), 0.75 * c.blot((3.2, 12.2, 8.4), (2.7, 2.3, 3.0)) ** 0.9)
    for places in (((5.2, 16.6, 7.6), (4.0, 18.6, 9.0), (5.0, 21.4, 6.2)), ((-2.0, 15.6, 10.2), (-1.2, 18.8, 10.0), (-2.6, 21.8, 7.4)), ((6.4, 8.0, 5.0), (5.6, 4.6, 6.0), (6.0, 1.4, 4.0)), ((1.4, 9.8, 10.4), (2.6, 8.0, 10.0), (2.2, 6.4, 10.2))):
        c.mix(m, (104, 88, 108), 0.6 * c.line(places, 0.3, False))
    # Where it would open there is a seam, healed long ago, and the skin is drawn towards it.
    c.mix(m, (112, 74, 74), 0.9 * c.line([(0, 5.5, 10.6), (2.0, 5.5, 10.0), (3.1, 5.4, 9.3)], 0.3) ** 0.6)
    for i in range(-4, 5):
        c.mix(m, (132, 104, 100), 0.55 * c.line([(i * 0.72, 5.5, 10.4 - 0.07 * i * i), (i * 1.0, 7.0 + 0.3 * abs(i), 10.3 - 0.1 * i * i)], 0.2, False))
        c.mix(m, (132, 104, 100), 0.55 * c.line([(i * 0.72, 5.5, 10.4 - 0.07 * i * i), (i * 0.95, 3.9 - 0.1 * abs(i), 10.2 - 0.1 * i * i)], 0.2, False))
    finish(c, m, 0.38)
    fk.paint_mouth(c, BAG)
    fk.paint_teeth(c, TEETH, (150, 126, 110))
    l, t, w, h = HAIR
    ys, _xs = np.mgrid[0:h, 0:w]
    c.rgb[t:t + h, l:l + w] = np.array((158, 118, 110), float) * (0.72 + 0.28 * np.abs(ys / h * 2 - 1))[..., None]
    who.cloth(c, who)
    return c.rgb


def nobody_cloth(c: fk.Canvas, who: Person) -> None:
    """Wet and dark; nobody can say what he wears."""
    cloth(c, SHIRT, (30, 30, 34), 0.3, 6, (((12, 12, 15), 0.8, 0.1, 0.9, 11), ((56, 58, 62), 0.3, 0.0, 1.6, 6)))
    cloth(c, SLEEVE, (30, 30, 34), 0.26, 4, (((12, 12, 15), 0.7, 0.3, 1.0, 8),), 2)
    cloth(c, PANTS, (24, 24, 28), 0.24, 5, (((10, 10, 12), 0.8, 0.4, 1.0, 9),), 3)
    skin_cloth(c, who, (164, 152, 142), (74, 64, 66))


def nobody_more(skin: gk.Mesh, face: fk.Face) -> None:
    """The mouth tears open: threads of skin from lip to lip."""
    lines, ends = [], []
    for column, side in ((2, -1), (1, -1), (0, 1), (1, 1), (2, 1)):
        mirror = np.array([side, 1, 1])
        up, low = face.opened(fk.LIP_UP, column) * mirror, face.opened(fk.LIP_LOW, column) * mirror
        shut = face.base[fk.LIP_UP, column] * mirror - (0, 0, 0.35)
        aside = (1.9, -2.2, 1.6, -1.1, 2.4)[len(lines)]
        # A little apart even when shut: a ribbon of no length has no light on it.
        lines.append([shut + (0, 0.1 - 0.05 * i, 0) for i in range(5)])
        ends.append([up + (aside * (s - 0.5) * (1 if side > 0 else -1), 0, 0) + (low - up) * s + (0, 0, 0.15 - 0.7 * math.sin(math.pi * s)) for s in (0, 0.25, 0.5, 0.75, 1)])
    strips(skin, lines, (0.55, 0.42, 0.62, 0.36, 0.5), HAIR, "mouth_open", lambda n, i, at: ends[n][i])


PEOPLE: dict[str, Person] = {
    "vet": Person(vet_bend, dict(jaw=(23.0, 4.6, 1.1), lids=(0.5, 0.45), skew=0.8, brow_lift=(1.1, 0.2), teeth=(10, 1.45, 1.3), gap=0.1), vet_paint, vet_cloth,
                  scale=0.98, arms=1.08, wide=1.16, hem=0.36, ragged=0.07, sleeve=0.3, trousers=0.8, hand_colour=(150, 96, 92), hand_dirt=(60, 18, 24), glow=0.25),
    "post": Person(post_bend, dict(jaw=(4.0, 0.3, 0.0), eye=(3.0, 12.1, 6.2), ball=1.7), post_paint, post_cloth, scale=1.1, arms=1.08, wide=1.02, head=1.06, hem=0.52, flare=1.12, ragged=0.02,
                   sleeve=0.86, trousers=0.94, hand_colour=(176, 166, 148), hand_dirt=(70, 60, 50), glow=0.0),
    "bride": Person(bride_bend, dict(jaw=(27.0, 6.6, 0.7), eye=(2.85, 12.1, 6.2), ball=1.8, lids=(0.7, 0.6), skew=-0.4, brow_lift=(1.6, -0.9), teeth=(9, 1.3, 1.1), gap=0.24), bride_paint, bride_cloth,
                    scale=0.97, arms=1.14, shoulders=0.86, head=0.96, wide=0.9, hem=0.86, flare=2.1, ragged=0.03, sleeve=0.5, trousers=0.5, hand_colour=(182, 182, 174), hand_dirt=(34, 30, 34), glow=0.3),
    "nobody": Person(nobody_bend, dict(jaw=(25.0, 5.4, 0.8), skew=0.0), nobody_paint, nobody_cloth, scale=1.16, arms=1.22, shoulders=0.92, head=1.1, wide=0.94, hem=0.5, flare=0.95, ragged=0.05,
                     sleeve=0.2, trousers=0.86, hand_colour=(170, 156, 146), hand_dirt=(62, 50, 54), eyes=False),
}


def build(name: str, out: str) -> None:
    who = PEOPLE[name]
    glb, rest, _frames = bk.bare_skeleton(who.scale, who.arms, who.shoulders, "rig_human")
    chin = rest["head"][1, 3] - 0.03 * who.scale

    def place(p) -> np.ndarray:
        return np.array([p[0], p[1], p[2]]) * who.head / 100 + (0, chin, 0.002)
    face = {"post": Grin, "nobody": Sealed}.get(name, fk.Face)(who.bend, **who.face)
    skin = face.skin(tile(SKIN), head_weights)
    bag, teeth = face.throat(tile(BAG), HEAD), face.rows_of_teeth(tile(TEETH), HEAD)
    eyes = face.balls(tile(EYE), HEAD) if who.eyes else None
    picture = gk.png(who.paint(who, face, skin, [bag] + ([eyes] if eyes else [])), 96)
    skin.add(bag)
    if name != "nobody":
        skin.add(teeth)
    more = {"vet": vet_more, "post": post_more, "bride": bride_more}.get(name)
    if more:
        more(skin)
    else:
        nobody_more(skin, face)
    paint_on = gk.add_material(glb, "mat_" + name, picture)
    body, arms = body_of(rest, who)
    counts = {name + "_body": gk.add_mesh(glb, name + "_body", body, paint_on), name + "_arms": gk.add_mesh(glb, name + "_arms", arms, paint_on),
              name + "_head": gk.add_mesh(glb, name + "_head", skin.moved(place), paint_on)}
    if eyes:
        counts[name + "_eyes"] = gk.add_mesh(glb, name + "_eyes", eyes.moved(place), gk.add_material(glb, "mat_%s_eyes" % name, picture, who.glow))
    if name == "bride":
        counts["bride_veil"] = gk.add_mesh(glb, "bride_veil", bride_veil().moved(place), paint_on)
    struck_clips.add_all(glb, name)
    glb.write(out)
    print(out, counts, "together", sum(counts.values()), "file", os.path.getsize(out))


def main() -> None:
    folder = os.path.join(gk.MODELS, "characters", "struck")
    os.makedirs(folder, exist_ok=True)
    for name in sys.argv[1:] or PEOPLE:
        build(name, os.path.join(folder, "char_%s.glb" % name))


if __name__ == "__main__":
    main()
