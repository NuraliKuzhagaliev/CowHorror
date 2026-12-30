"""Asel, tag 0406: python tools/scares/build_asel.py [OUT.glb]

A woman the farmer has kept as cattle for years: she goes on all fours, in a long dirty night shirt over padded trousers, her
hair before her face (the shape `hair_apart` throws it off her eyes with the mouth shut; `mouth_open` does so by itself). The skeleton is `rig_human` (thinner, the arms a little too long) with bones for the hair and the tag."""

from __future__ import annotations

import math
import os
import sys

import numpy as np

import asel_clips
import bodykit as bk
import facekit as fk
import glbkit as gk

SIZE = 256
SCALE, ARMS, SHOULDERS = 0.93, 1.13, 0.9
HEAD = 0.92
SKIN, EYE, BAG, TEETH, EAR = (0, 0, 136, 144), (138, 0, 32, 32), (172, 0, 28, 28), (202, 0, 36, 22), (240, 0, 16, 28)
TAG, HAIR, HANDS, LIMB = (138, 34, 32, 40), (172, 30, 84, 56), (138, 88, 64, 64), (204, 88, 52, 64)
SHIRT, PANTS, DARK = (0, 146, 136, 110), (138, 154, 118, 72), (138, 230, 20, 20)
SLEEVE = (162, 228, 94, 28)


def tile(box) -> tuple[float, float, float, float]:
    return tuple(v / SIZE for v in box)


def middle(box) -> tuple[float, float]:
    return ((box[0] + box[2] / 2) / SIZE, (box[1] + box[3] / 2) / SIZE)


def bend(row: int, column: int, at: np.ndarray) -> np.ndarray:
    """Narrow, the bones near under the skin, the chin small, the eyes far in."""
    x, y, z = at
    x *= 0.9
    if row in (fk.UNDER, fk.CHIN) and column < 7:
        x, y = x * (0.8 if column < 5 else 0.9), y + 0.3
        z -= 0.35 * (column < 4)
    if row in (fk.CREASE, fk.LIP_UP, fk.LIP_LOW, fk.NOSE_BASE) and 4 <= column <= 6:
        x, z = x - (0.75 if column < 6 else 0.4), z - 0.6
    if row in (fk.LIP_UP, fk.LIP_LOW) and column < 4:
        z -= 0.35
    if row == fk.NOSE_TIP and column < 3:
        x, y, z = x * 0.85, y - 0.1, z - 0.9 if column == 0 else z - 0.2
    if row == fk.NOSE_TIP and column in (4, 5):
        x, y, z = x + 0.3, y + 0.35, z + 0.25
    if row == fk.NOSE_BASE and column < 2:
        x, z = x * 0.8, z - 0.5
    if row in (fk.BAG, fk.LID_LOW, fk.LID_UP, fk.FOLD) and 2 <= column <= 5:
        z -= 0.6
    if row == fk.LID_UP and column in (3, 4):
        y += 0.12
    if row == fk.LID_LOW and column in (3, 4):
        y -= 0.12
    if row == fk.BROW and column < 6:
        z -= 0.45
    if row in (fk.NECK, fk.COLLAR, fk.THROAT):
        x, z = x * 0.82, z * 0.82
    if fk.HAIRLINE <= row < fk.CROWN or row == fk.FOREHEAD and column > 5:
        x, z = x * 1.08, z * 1.05
    return np.array([x, y, z])


def weights(row: int, column: int) -> dict[str, float]:
    return {fk.COLLAR: {"chest": 0.5, "neck": 0.5}, fk.NECK: {"neck": 1.0}, fk.THROAT: {"neck": 0.35, "head": 0.65}}.get(row, {"head": 1.0})


# ------------------------------------------------------------------ hair (centimetres of the head)
# The strands before the face: where on the hairline, then how far aside at the brow, the nose, the chin and the end; width.
STRANDS = ((-5.4, -6.4, -6.9, -6.6, -6.2, -15, 1.7), (-4.3, -5.2, -5.4, -5.0, -4.4, -19, 1.5), (-3.2, -4.0, -3.7, -3.2, -3.4, -13, 1.2),
           (-1.7, -2.0, -2.1, -1.7, -1.2, -20, 1.4), (-0.5, -0.6, -0.3, -0.2, 0.3, -11, 1.0), (0.7, 0.9, 0.8, 1.5, 1.2, -17, 1.1),
           (3.0, 4.9, 5.0, 4.3, 3.6, -18, 1.3), (4.2, 5.8, 6.2, 5.9, 5.4, -14, 1.6))


def hair() -> gk.Mesh:
    mesh = gk.Mesh()
    left, top, wide, high = tile(HAIR)

    def pull(x: float, y: float, front: bool) -> dict[str, float]:
        name = "hair_front" if front else "hair_side"
        side = "L" if x >= 0 else "R"
        if y > 17:
            return {"head": 1.0}
        low = float(fk.smooth(4, -6, y))
        return {"%s.%s" % (name, side): 1 - low, "%s_tip.%s" % (name, side): low}

    for number, (root, brow, nose, chin, end, long, width) in enumerate(STRANDS):
        line = [(root, 21.6, 9.0), (brow, 15.6, 10.9), (nose, 9.4, 11.2 + 0.9 * (abs(nose) < 2.5)), (chin, 0.5, 11.0), (end, long, 10.2)]
        wild = np.random.default_rng(40 + number)
        line = [np.array([x + (0, .5, .8, 1.1, 1.6)[i] * wild.uniform(-1, 1), y, z - 0.062 * x * x + 0.5 * wild.uniform(0, 1) * (i > 1)]) for i, (x, y, z) in enumerate(line)]
        rows = []
        for i, at in enumerate(line):
            half = width * (0.6, 0.85, 0.7, 0.5, 0.05)[i]
            twist = 0.5 * math.sin(number * 2.1 + i * 1.3)
            # Screaming she throws it off her face: both eyes and the whole mouth are seen.
            aside = np.sign(at[0] or 1) * ((0, 3.5, 4.2, 4.2, 3.0) if abs(root) < 2 else (0, 2.0, 3.3, 3.6, 2.6) if abs(root) < 4 else (0, 0.5, 1.2, 1.6, 1.4))[i]
            row = []
            for x, z in ((-half, -0.35 + twist), (0.0, 0.55), (half, -0.35 - twist)):
                place = at + (x, 0, z)
                apart = place + (aside, 0.0, -0.18 * abs(aside) * abs(at[0]) * 0.3)
                u = left + wide * (((number * 3 + 1.5 + x / width) / 26) % 1.0)
                row.append(mesh.point(place, (u, top + high * (0.03 + 0.9 * i / 4)), pull(at[0], at[1], True), {"mouth_open": apart, "hair_apart": apart}))
            rows.append(row)
        for a, b in zip(rows, rows[1:]):
            for i in range(2):
                mesh.quad(a[i], b[i], b[i + 1], a[i + 1])
            mesh.quad(a[2], b[2], b[0], a[0])
    # The mass at the sides and behind: a mat of its own, torn at its end.
    angles = np.radians([62, 84, 108, 134, 160, 180, 200, 226, 252, 276, 298])
    outer, inner = [], []
    for i, a in enumerate(angles):
        ways = []
        for y, rx, rz, z0 in ((22.6, 6.2, 5.6, -0.4), (16.5, 9.4, 10.4, -0.6), (7.0, 9.3, 10.0, -1.6), (-5.0, 8.8, 8.8, -2.6), (-17 - 5.5 * ((i * 7) % 3), 7.6, 7.2, -3.0)):
            ways.append(np.array([math.sin(a) * rx, y, math.cos(a) * rz + z0]))
        for store, thin in ((outer, 0.0), (inner, 0.55)):
            ring = []
            for k, at in enumerate(ways):
                place = at * (1.0, 1.0, 1.0) - np.array([math.sin(a), 0, math.cos(a)]) * thin * (k < 4)
                back = abs(math.sin(a)) < 0.6
                bones = pull(at[0], at[1], False)
                if back and at[1] < 17:
                    low = float(fk.smooth(4, -6, at[1]))
                    bones = {"hair_back": 1 - low, "hair_back_tip": low}
                ring.append(mesh.point(place, (left + wide * ((i * 2.4 + 0.5) / 26), top + high * (0.02 + 0.96 * k / 4)), bones))
            store.append(ring)
    for i in range(len(angles) - 1):
        for k in range(4):
            mesh.quad(outer[i][k], outer[i][k + 1], outer[i + 1][k + 1], outer[i + 1][k])
            if k > 0:
                mesh.quad(inner[i + 1][k], inner[i + 1][k + 1], inner[i][k + 1], inner[i][k])
    return mesh


# ------------------------------------------------------------------ the body (metres, at rest)
def clothes(rest) -> gk.Mesh:
    mesh = gk.Mesh()
    shirt, pants, sleeve, limb = tile(SHIRT), tile(PANTS), tile(SLEEVE), tile(LIMB)
    dark = middle(DARK)
    x_way, z_way = (1, 0, 0), (0, 0, 1)
    y = lambda bone: rest[bone][1, 3]

    def by_side(legs: float):
        def weights(at) -> dict[str, float]:
            left = float(fk.smooth(-0.07, 0.07, at[0]))
            return {"thigh.L": legs * left, "thigh.R": legs * (1 - left), "hips": 1 - legs}
        return weights

    def shoulder(at) -> dict[str, float]:
        out = float(fk.smooth(0.07, 0.15, abs(at[0]))) * 0.45
        return {"chest": 1 - out, "shoulder." + ("L" if at[0] > 0 else "R"): out}

    rings = [((0, y("neck") + 0.012, -0.012), x_way, z_way, 0.058, 0.056, {"chest": 0.7, "neck": 0.3}, 0.0, 0),
             ((0, y("neck") - 0.022, -0.012), x_way, z_way, 0.13, 0.068, shoulder, 0.07, 0), ((0, y("neck") - 0.085, -0.006), x_way, z_way, 0.152, 0.092, shoulder, 0.16, 0),
             ((0, y("chest") + 0.02, 0.0), x_way, z_way, 0.142, 0.098, {"chest": 0.7, "spine": 0.3}, 0.3, 0),
             ((0, y("spine") + 0.03, 0.004), x_way, z_way, 0.13, 0.098, {"spine": 0.8, "hips": 0.2}, 0.45, 0),
             ((0, y("hips") + 0.01, -0.006), x_way, z_way, 0.168, 0.128, {"hips": 1.0}, 0.6, 0),
             ((0, y("hips") - 0.15, 0.0), x_way, z_way, 0.196, 0.15, by_side(0.4), 0.78, 0), ((0, y("hips") - 0.33, 0.004), x_way, z_way, 0.212, 0.168, by_side(0.66), 1.0, 0.05)]
    bk.tube(mesh, rings, 10, shirt, math.pi / 10, "end", dark)
    for side in bk.SIDES:
        out = 1 if side == "L" else -1
        at = lambda bone: rest[bone + "." + side][:3, 3]
        # The arm: a sleeve to below the elbow, torn, then skin.
        a, e, w = at("upper_arm"), at("forearm"), at("hand")
        way = gk.build_hands.unit(e - a)
        front = np.array([0, 0, 1.0])
        across = np.cross(way, front) * -1
        up, low, shoulder_bone = "upper_arm." + side, "forearm." + side, "shoulder." + side
        inside = a + (-0.045 * out, 0.004, 0.0)
        arm = [(inside, across, front, 0.038, 0.045, {"chest": 0.5, shoulder_bone: 0.5}, 0.0, 0), (a + way * 0.035, across, front, 0.05, 0.054, {shoulder_bone: 0.4, up: 0.6}, 0.12, 0),
               (a + (e - a) * 0.55, across, front, 0.047, 0.048, {up: 1.0}, 0.45, 0), (e, across, front, 0.043, 0.045, {up: 0.5, low: 0.5}, 0.75, 0),
               (e + (w - e) * 0.3, across, front, 0.05, 0.05, {low: 1.0}, 1.0, 0.03)]
        bk.tube(mesh, arm, 7, sleeve, 0.0, "end", dark)
        frame = gk.build_hands.hand_frame(rest, side)
        u, n = frame[:3, 0], frame[:3, 2]
        bare = [(e + (w - e) * 0.16, u, n, 0.031, 0.031, {low: 1.0}, 0.0, 0), (e + (w - e) * 0.55, u, n, 0.028, 0.025, {low: 0.7, "forearm_twist." + side: 0.3}, 0.25, 0),
                (w - (w - e) * 0.03, u, n, 0.0245, 0.0195, {"forearm_twist." + side: 0.6, "hand." + side: 0.4}, 0.45, 0)]
        part = gk.Mesh()
        bk.tube(part, bare, 6, limb)
        bk.outwards(part)
        mesh.add(part)
        # The leg: padded, sewn in stripes, a bare shin and foot below.
        h, k, f = at("thigh"), at("shin"), at("foot")
        thigh, shin = "thigh." + side, "shin." + side
        leg = [(h + (0, 0.02, -0.005), x_way, z_way, 0.088, 0.105, {"hips": 0.6, thigh: 0.4}, 0.0, 0), (h + (k - h) * 0.3, x_way, z_way, 0.086, 0.094, {thigh: 1.0}, 0.2, 0),
               (h + (k - h) * 0.8, x_way, z_way, 0.07, 0.074, {thigh: 0.9, shin: 0.1}, 0.45, 0), (k, x_way, z_way, 0.066, 0.072, {thigh: 0.5, shin: 0.5}, 0.55, 0),
               (k + (f - k) * 0.25, x_way, z_way, 0.067, 0.071, {shin: 1.0}, 0.68, 0), (k + (f - k) * 0.74, x_way, z_way, 0.058, 0.062, {shin: 1.0}, 1.0, 0.025)]
        bk.tube(mesh, leg, 7, pants, 0.0, "end", dark)
        bare = [(k + (f - k) * 0.6, x_way, z_way, 0.04, 0.044, {shin: 1.0}, 0.2, 0), (f + (0, 0.0, -0.004), x_way, z_way, 0.029, 0.034, {shin: 0.5, "foot." + side: 0.5}, 0.42, 0)]
        part = gk.Mesh()
        bk.tube(part, bare, 6, limb)
        mesh.add(part)
        mesh.add(bk.foot(rest, side, limb, SCALE))
        mesh.add(bk.hand(frame, side, tile(HANDS)))
    return mesh


# ------------------------------------------------------------------ the picture
def paint(face: fk.Face, skin: gk.Mesh, others: list[gk.Mesh]) -> np.ndarray:
    c = fk.Canvas(SIZE)
    shut, = fk.hollows([skin] + others)
    wide, = fk.hollows([skin] + others, "mouth_open")
    m = c.lay(skin, np.minimum(shut, wide * 0.5 + shut * 0.5))
    x, y, z = (np.nan_to_num(c.at[..., i]) for i in range(3))
    ax = np.abs(x)
    c.rgb[m] = (158, 142, 130)
    c.mix(m, (180, 164, 150), 0.5 * fk.smooth(0.0, 0.7, c.noise(3.2, 1)))
    c.mix(m, (112, 98, 92), 0.5 * fk.smooth(0.1, 0.8, c.noise(2.4, 2)))
    for centre, radius, share in (((0, 10.5, 11.4), (0.8, 3.2, 2.5), .5), ((5.4, 10.3, 8.2), (1.9, 1.0, 2.5), .75), ((0, 2.0, 10.3), (1.5, 1.2, 2), .4), ((2, 18, 10), (3, 1.8, 3), .3)):
        c.mix(m, (206, 192, 176), share * c.blot(centre, radius))
    # Sockets, temples, cheeks: she is skin and bone.
    c.mix(m, (34, 22, 28), 1.0 * c.blot((3.0, 12.2, 7.8), (3.0, 2.7, 3.4)) ** 0.7)
    c.mix(m, (44, 28, 32), 0.85 * c.blot((1.4, 12.4, 9.0), (1.2, 1.8, 1.8)))
    c.mix(m, (58, 40, 38), 0.95 * c.blot((4.6, 6.4, 7.0), (1.9, 3.3, 3.0)) ** 0.8)
    c.mix(m, (84, 66, 62), 0.6 * c.blot((7.0, 15.5, 4.5), (2.0, 3.2, 2.5)))
    for places in (((1.4, 8.4, 10.3), (2.7, 6.9, 9.4), (3.3, 4.6, 8.7)), ((1.7, 10.4, 8.8), (3.1, 9.7, 9.0), (4.4, 10.0, 8.6)), ((0.4, 13.2, 10.0), (0.7, 14.9, 10.4)), ((2.8, 5.3, 9.1), (2.9, 3.8, 8.9))):
        c.mix(m, (56, 38, 36), 0.7 * c.line(places, 0.45) ** 0.7)
    for places in (((0.9, -0.8, 4), (0.5, -8.5, 3.8)), ((2.7, -0.8, 3.4), (1.7, -8.5, 3.6)), ((3.6, -0.5, 2.4), (3.4, -8.5, 2.0))):
        c.mix(m, (70, 52, 48), 0.8 * c.line(places, 0.65))
    # Earth: round the mouth, as one gets it eating from a bowl on the ground; on the brow, on one cheek; tears ran through it.
    earth = np.clip(1.15 * c.blot((0.6, 2.6, 10), (4.6, 4.8, 5), False) + 0.7 * c.blot((-5.0, 9.5, 7.5), (2.6, 3.2, 3), False) + 0.6 * c.blot((2.5, 17.2, 10), (3.4, 1.8, 3), False), 0, 1)
    tears = np.maximum(c.line([(2.6, 11.2, 9), (2.8, 8.4, 9), (3.4, 4.0, 8.6)], 0.34), 0.0)
    c.mix(m, (62, 46, 34), earth * 0.72 * fk.smooth(-0.9, 0.5, c.noise(0.9, 5) + 0.5 * c.grain(5)) * (1 - tears * 0.9))
    c.mix(m, (196, 180, 166), 0.45 * tears * (y < 10.6))
    c.mix(m, (92, 50, 50), 0.9 * np.maximum(c.line([(0, 5.95, 10.6), (1.9, 5.85, 10.0), (2.8, 5.5, 9.3)], 0.36), c.line([(0, 5.05, 10.6), (1.9, 5.2, 10.0), (2.8, 5.5, 9.3)], 0.42)) ** 0.6)
    brow = m & (np.abs(y - 14.5 - 0.06 * ax) < 0.4) & (ax > 1.0) & (ax < 4.8) & (z > 6)
    c.mix(brow, (48, 38, 36), 0.75 * (c.grain(7) > -0.5))
    c.mix(m, (128, 56, 52), 0.95 * c.line([(1.6, 12.0, 8.0), (2.5, 11.5, 8.4), (3.5, 11.55, 8.1), (4.5, 12.2, 6.8)], 0.4) ** 0.5)
    c.mix(m, (18, 12, 14), 0.95 * c.line([(1.6, 12.05, 8.0), (2.5, 12.85, 8.5), (3.5, 12.85, 8.2), (4.5, 12.2, 6.8)], 0.42) ** 0.5)
    c.mix(m, (16, 10, 10), 0.95 * (c.blot((0.62, 7.7, 10.7), (0.6, 0.6, 1.4)) > 0.25))
    line = 19.8 - 0.05 * ax * ax + c.noise(0.9, 7) * 0.5
    scalp = m & ((y > line) | (z < 3.6) & (y > 9) & (ax > 4.5) | (z < -1.5) & (y > 1.5))
    strands = np.sin(x * 5 + c.noise(1.5, 11) * 3) * 0.6 + c.grain(4) * 0.7
    c.mix(scalp, (34, 28, 27), 1.0)
    c.mix(scalp & (strands > 0.4), (62, 52, 48), 0.9)
    c.mix(scalp & (strands < -0.6), (14, 11, 12), 0.9)
    c.rgb[m] *= (0.36 + 0.7 * np.clip(c.shade, 0, 1) ** 1.2)[m][:, None]
    c.rgb[m] *= 1 + 0.05 * c.grain(6)[m][:, None]
    fk.paint_eye(c, EYE, (52, 46, 40), 0.22, (214, 208, 192), 0.6, 0.6)
    fk.paint_mouth(c, BAG)
    fk.paint_teeth(c, TEETH, (150, 126, 80))
    left, top, w, h = EAR
    c.rgb[top:top + h, left:left + w] = (118, 100, 92)
    bk.paint_tag(c, TAG, "0406")
    paint_cloth(c)
    return c.rgb


def paint_cloth(c: fk.Canvas) -> None:
    random = np.random.default_rng(21)

    def field(box, scale: float, seed: int) -> np.ndarray:
        """Smooth blots over a tile that go on round its sides, -1..1."""
        _l, _t, w, h = box
        ys, xs = np.mgrid[0:h, 0:w]
        r = np.random.default_rng(seed)
        out = np.zeros((h, w))
        for _ in range(10):
            out += np.sin(2 * math.pi * r.integers(-3, 4) * xs / w * max(1, round(w / scale / 4)) + ys / scale * r.uniform(-1.6, 1.6) + r.uniform(0, 7))
        return np.clip(out / 4.5, -1, 1)

    def put(box, rgb: np.ndarray, grain: float = 0.07) -> None:
        l, t, w, h = box
        c.rgb[t:t + h, l:l + w] = rgb * (1 + grain * random.uniform(-1, 1, (h, w, 1)))

    def over(rgb: np.ndarray, colour, share: np.ndarray) -> np.ndarray:
        share = np.clip(share, 0, 1)[..., None]
        return rgb * (1 - share) + np.array(colour, float) * share

    # The shirt was white with small flowers once. Folds run down; earth from the hem up, and down the front.
    for box, is_sleeve in ((SHIRT, False), (SLEEVE, True)):
        _l, _t, w, h = box
        ys, xs = np.mgrid[0:h, 0:w]
        down = ys / h
        rgb = np.ones((h, w, 3)) * np.array([146, 140, 124], float)
        folds = np.sin(2 * math.pi * xs / w * 6 + field(box, 14, 1) * 2.4) * (0.3 + 0.5 * down)
        rgb *= (1 + 0.16 * folds)[..., None]
        rgb[(ys % 8 == 3) & ((xs + (ys // 8 % 2) * 4) % 8 == 2)] *= np.array([0.82, 0.66, 0.68])
        rgb = over(rgb, (96, 78, 54), 0.7 * fk.smooth(-0.1, 0.7, field(box, 11, 2)))
        rgb = over(rgb, (66, 52, 38), (0.85 * fk.smooth(0.45, 1.2, down + 0.2 * field(box, 13, 3))) if not is_sleeve else 0.9 * fk.smooth(0.4, 1.0, down + 0.2 * field(box, 7, 3)))
        front = np.exp(-(((xs / w - 0.5) / 0.13) ** 2)) if not is_sleeve else np.zeros((h, w))
        rgb = over(rgb, (60, 46, 36), 0.55 * front * fk.smooth(-0.4, 0.5, field(box, 8, 4)))
        put(box, rgb)
    # Padded trousers: quilted, black with use at the knees.
    _l, _t, w, h = PANTS
    ys, xs = np.mgrid[0:h, 0:w]
    rgb = np.ones((h, w, 3)) * np.array([72, 68, 62], float)
    seam = np.abs(((xs / w * 10) % 1.0) - 0.5) * 2
    rgb *= (0.72 + 0.42 * (1 - seam ** 3))[..., None]
    rgb[(seam > 0.86) & (ys % 4 < 2)] *= 0.6
    rgb = over(rgb, (44, 34, 26), 0.8 * fk.smooth(-0.2, 0.6, field(PANTS, 9, 5)))
    knee = np.exp(-(((ys / h - 0.56) / 0.12) ** 2)) * np.exp(-(((xs / w - 0.5) / 0.2) ** 2))
    rgb = over(rgb, (112, 92, 70), 0.75 * knee * fk.smooth(-0.6, 0.4, field(PANTS, 5, 6)))
    rgb = over(rgb, (40, 30, 24), fk.smooth(0.8, 1.0, ys / h))
    put(PANTS, rgb)
    # Bare arms, shins and feet: grey skin, black to the ankle; the wrist is raw where the wire goes.
    _l, _t, w, h = LIMB
    ys, xs = np.mgrid[0:h, 0:w]
    rgb = np.ones((h, w, 3)) * np.array([146, 128, 116], float)
    rgb = over(rgb, (66, 50, 38), 0.35 + 0.6 * fk.smooth(-0.3, 0.6, field(LIMB, 8, 7)) * fk.smooth(0.1, 0.6, ys / h))
    rgb = over(rgb, (120, 50, 44), np.exp(-(((ys / h - 0.41) / 0.035) ** 2)) * 0.8)
    rgb = over(rgb, (46, 36, 28), fk.smooth(0.7, 1.0, ys / h) * 0.7)
    put(LIMB, rgb)
    l, t, w, h = HANDS
    hands = np.asarray(gk.Image.open(gk.io.BytesIO(gk.build_hands.paint((142, 122, 110)))).convert("RGB").resize((w, h), gk.Image.Resampling.BOX), float)
    ys, xs = np.mgrid[0:h, 0:w]
    dirt = 0.45 * fk.smooth(-0.4, 0.6, field(HANDS, 6, 8)) + 0.5 * fk.smooth(0.8, 1.0, (ys % 32) / 32) + 0.35 * (np.abs(xs / w - 0.5) < 0.16) * (ys < 32)
    c.rgb[t:t + h, l:l + w] = over(hands, (50, 38, 30), dirt)
    # Hair in strings; the ends lighter with dust.
    l, t, w, h = HAIR
    ys, xs = np.mgrid[0:h, 0:w]
    column = np.random.default_rng(23).uniform(0, 1, w)
    rgb = np.array([30, 25, 25], float) + np.array([44, 36, 31], float) * (column[xs] ** 2.2)[..., None] * (0.75 + 0.45 * np.sin(ys / 5 + column[xs] * 9))[..., None]
    rgb = over(rgb, (86, 72, 56), 0.5 * fk.smooth(0.55, 1.0, ys / h) * (column[xs] > 0.5))
    put(HAIR, rgb, 0.1)
    l, t, w, h = DARK
    c.rgb[t:t + h, l:l + w] = (9, 8, 9)


def main() -> None:
    folder = os.path.join(gk.MODELS, "characters", "asel")
    os.makedirs(folder, exist_ok=True)
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(folder, "char_asel.glb")
    first, rest, _frames = bk.bare_skeleton(SCALE, ARMS, SHOULDERS, "rig_human")
    chin = rest["head"][1, 3] - 0.03 * SCALE
    place = lambda p: np.array([p[0], p[1], p[2]]) * HEAD / 100 + (0, chin, 0.002)
    extra = []
    for side, out_way in (("L", 1), ("R", -1)):
        extra += [("hair_front." + side, "head", place((3.0 * out_way, 19, 9.6)), place((3.2 * out_way, 1, 9.8))), ("hair_front_tip." + side, "hair_front." + side, place((3.2 * out_way, 0, 10.4)), place((3.2 * out_way, -16, 10.2))),
                  ("hair_side." + side, "head", place((8.6 * out_way, 17, 0)), place((9.0 * out_way, 0, -1))), ("hair_side_tip." + side, "hair_side." + side, place((9.0 * out_way, 0, -1)), place((8.6 * out_way, -16, -1)))]
    extra += [("hair_back", "head", place((0, 17, -10)), place((0, 0, -10.4))), ("hair_back_tip", "hair_back", place((0, 0, -10.6)), place((0, -16, -10)))]
    wrist, elbow = rest["hand.L"][:3, 3], rest["forearm.L"][:3, 3]
    ring = wrist + (elbow - wrist) * 0.14
    frame = gk.build_hands.hand_frame(rest, "L")
    hangs = np.array(ring - frame[:3, 0] * 0.03)
    extra.append(("tag", "forearm_twist.L", hangs, hangs - np.array([0, 0.1, 0])))
    glb, rest, frames = bk.bare_skeleton(SCALE, ARMS, SHOULDERS, "rig_human", extra)
    head = {"head": 1.0}
    face = fk.Face(bend, jaw=(22.0, 3.9, 0.9), eye=(2.95, 12.15, 6.35), ball=1.8, lids=(0.6, 0.5), skew=-0.5, brow_lift=(1.3, -0.5), teeth=(8, 1.35, 1.3), gap=0.2)
    skin = face.skin(tile(SKIN), weights)
    bag, teeth, eyes = face.throat(tile(BAG), head), face.rows_of_teeth(tile(TEETH), head), face.balls(tile(EYE), head)
    strands = hair()
    picture = gk.png(paint(face, skin, [bag, eyes]), 96)
    for part in (bag, teeth):
        skin.add(part)
    skin.add(strands)
    paint_on, glow = gk.add_material(glb, "mat_asel", picture), gk.add_material(glb, "mat_asel_eyes", picture, 0.22)
    counts = {"asel_body": gk.add_mesh(glb, "asel_body", clothes(rest), paint_on), "asel_head": gk.add_mesh(glb, "asel_head", skin.moved(place), paint_on),
              "asel_eyes": gk.add_mesh(glb, "asel_eyes", eyes.moved(place), glow)}
    tag = bk.tag(rest, "tag", hangs, (0, -1, 0), (0, 0, 1), tile(TAG), middle(DARK))
    band = gk.Mesh()
    n, u = frames["L"][:3, 2], frames["L"][:3, 0]
    along = gk.build_hands.unit(wrist - elbow)
    twist = {"forearm_twist.L": 1.0}
    bk.tube(band, [(ring - along * 0.004, u, n, 0.0305, 0.0265, twist, 0.3, 0), (ring + along * 0.004, u, n, 0.0305, 0.0265, twist, 0.6, 0)], 6, tile(DARK))
    bk.outwards(band)
    tag.add(band)
    counts["asel_tag"] = gk.add_mesh(glb, "asel_tag", tag, paint_on)
    asel_clips.add_all(glb)
    glb.write(out)
    print(out, counts, "together", sum(counts.values()), "picture", len(picture), "file", os.path.getsize(out))


if __name__ == "__main__":
    main()
