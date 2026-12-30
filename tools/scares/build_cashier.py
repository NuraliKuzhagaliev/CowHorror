"""The cashier who screams: python tools/scares/build_cashier.py [OUT.glb]

Everything of assets/models/characters/cashier/char_cashier.glb stays as it is (body, clips, his own head `cashier_head`; only
the end of the body's neck is now a mesh of its own, `cashier_neck`); beside it come `cashier_scream_head` (the same man with a
jaw, blend shapes `mouth_open`, `eyes_wide`, `eyes_shut`) and `cashier_scream_eyes`. One of the two heads is shown at a time: `ScareFace` sees to it. Two clips are new: `cashier_lunge` (0.6 s,
the scream) and `cashier_at_glass` (a loop: his brow and both palms against a pane 0.22 m before him)."""

from __future__ import annotations

import math
import os
import sys

import numpy as np

import facekit as fk
import glbkit as gk
from asel_clips import ease, snap, way_of
from posekit import SIDES, Pose, Rig, add_clip

CHIN = 1.501
PANE = 0.22
SIZE = 256
SKIN, EYE, BAG, TEETH, EAR = (0, 0, 200, 208), (208, 0, 44, 44), (208, 48, 44, 44), (204, 100, 50, 32), (208, 140, 40, 44)


def bend(row: int, column: int, at: np.ndarray) -> np.ndarray:
    x, y, z = at
    # A square heavy head, the hair thick over the ears.
    if row in (fk.UNDER, fk.CHIN, fk.CREASE) and 2 <= column <= 6:
        x *= 1.05
    if row >= fk.HAIRLINE and row < fk.CROWN or row == fk.FOREHEAD and column >= 6:
        x, z = x * 1.05, z * 1.04 + 0.1
    if row == fk.BROW and column in (1, 2, 3, 4):
        z += 0.25
    return np.array([x, y, z])


def weights(row: int, column: int) -> dict[str, float]:
    return {fk.COLLAR: {"chest": 0.4, "neck": 0.6}, fk.NECK: {"neck": 1.0}, fk.THROAT: {"neck": 0.35, "head": 0.65}}.get(row, {"head": 1.0})


def tile(box) -> tuple[float, float, float, float]:
    return tuple(v / SIZE for v in box)


def paint(face: fk.Face, skin: gk.Mesh, others: list[gk.Mesh]) -> np.ndarray:
    c = fk.Canvas(SIZE)
    shut, = fk.hollows([skin] + others)
    wide, = fk.hollows([skin] + others, "mouth_open")
    m = c.lay(skin, np.minimum(shut, wide * 0.6 + shut * 0.4))
    x, y, z = (np.nan_to_num(c.at[..., i]) for i in range(3))
    ax = np.abs(x)
    c.rgb[m] = (166, 128, 104)
    c.mix(m, (188, 150, 122), 0.5 * fk.smooth(0.1, 0.7, c.noise(3.5, 1)))
    c.mix(m, (132, 88, 74), 0.5 * fk.smooth(0.1, 0.8, c.noise(2.4, 2)))
    # The planes that catch the light.
    for centre, radius, share in (((0, 10.5, 12), (0.9, 3.5, 2.5), .5), ((5.4, 10.1, 8.2), (2.2, 1.3, 2.5), .55), ((2.6, 15.2, 10.4), (2.8, .9, 2), .4),
                                  ((0, 1.9, 10.7), (1.8, 1.4, 2), .35), ((2, 18, 10), (3, 1.6, 3), .3)):
        c.mix(m, (214, 178, 146), share * c.blot(centre, radius))
    # The sockets, the cheeks under the bones, the temples: dark brown going violet.
    c.mix(m, (52, 30, 34), 0.95 * c.blot((3.3, 12.3, 8.4), (3.0, 2.4, 3.2)) ** 0.8)
    c.mix(m, (58, 34, 34), 0.75 * c.blot((1.5, 12.6, 9.4), (1.2, 1.6, 1.8)))
    c.mix(m, (74, 44, 38), 0.75 * c.blot((5.6, 6.3, 7.2), (2.0, 3.4, 3.0)))
    c.mix(m, (96, 62, 54), 0.5 * c.blot((7.6, 15.5, 4.5), (2.0, 3.0, 2.5)))
    c.mix(m, (150, 128, 112), 0.35)
    lines = [((1.7, 8.6, 10.9), (3.4, 7.0, 9.6), (4.0, 4.8, 8.9), (3.7, 3.2, 8.8)), ((2.0, 10.6, 9.4), (3.4, 9.9, 9.3), (4.8, 10.3, 8.6)),
             ((5.2, 12.5, 7.4), (6.6, 13.3, 6.2)), ((5.2, 12.1, 7.4), (6.8, 12.0, 6.2)), ((5.2, 11.8, 7.4), (6.4, 10.9, 6.5)),
             ((0.55, 13.0, 10.4), (0.7, 15.6, 10.8)), ]
    for places in lines:
        c.mix(m, (64, 36, 32), 0.8 * c.line(places, 0.42) ** 0.7)
    # The forehead: folds that break off and are not the same on both sides.
    for places in (((-3.6, 16.6, 10), (-1.0, 17.1, 10.6), (2.2, 16.8, 10.4)), ((-1.2, 18.4, 10.3), (1.4, 18.3, 10.3), (4.4, 18.7, 9.0)), ((-4.4, 18.1, 9), (-2.4, 18.3, 10))):
        c.mix(m, (92, 60, 50), 0.6 * c.line(places, 0.4, False))
    # Tendons and the pit of the throat.
    for places in (((1.0, -0.8, 5), (0.6, -8.5, 4.6)), ((3.2, -0.8, 4), (2.0, -8.5, 4.4)), ((4.4, -0.5, 2.8), (4.2, -8.5, 2.4))):
        c.mix(m, (80, 48, 42), 0.7 * c.line(places, 0.7))
    c.darken(m & (y < 0.6) & (z > -4), 0.35)
    # Grey stubble; the moustache; lips drawn thin.
    jaw = m & (y < 7.4) & (y > -1.2) & (z > 0.5)
    c.mix(jaw, (92, 80, 74), 0.42 * (c.grain(1) > -0.1) * fk.smooth(-1.2, 1.0, y) * (1 - fk.smooth(6.0, 7.4, y) * (ax > 3.4)))
    c.mix(m, (112, 58, 52), 0.85 * np.maximum(c.line([(0, 5.95, 11), (2.1, 5.85, 10.4), (3.1, 5.5, 9.6)], 0.42), c.line([(0, 5.05, 11), (2.1, 5.2, 10.3), (3.1, 5.5, 9.6)], 0.5)) ** 0.6)
    hairs = np.sin(x * 9 + c.noise(1.2, 5) * 3) * 0.5 + c.grain(3) * 0.6
    tache = m & (y > 6.05) & (y < 7.35 - 0.28 * ax) & (ax < 3.8) & (z > 7)
    c.mix(tache, (58, 54, 52), 0.9)
    c.mix(tache & (hairs > 0.35), (128, 122, 116), 0.9)
    brow = m & (np.abs(y - 14.35 - 0.12 * ax + 0.02 * ax * ax) < 0.62) & (ax > 0.9) & (ax < 5.6) & (z > 6)
    c.mix(brow, (44, 40, 38), 0.92)
    c.mix(brow & (hairs > 0.5), (84, 78, 74), 0.7)
    c.mix(brow, (110, 82, 70), 0.6 * (c.grain(12) > 0.55))
    # The rims of the lids, raw; the nostrils.
    c.mix(m, (122, 52, 46), 0.9 * c.line([(1.8, 12.0, 8.5), (2.8, 11.6, 9.0), (3.9, 11.65, 8.7), (5.0, 12.2, 7.4)], 0.4) ** 0.5)
    c.mix(m, (30, 18, 18), 0.95 * c.line([(1.75, 12.05, 8.5), (2.75, 12.75, 9.1), (3.9, 12.75, 8.75), (5.0, 12.2, 7.4)], 0.42) ** 0.5)
    c.mix(m, (22, 12, 12), 0.95 * (c.blot((0.85, 7.75, 11.2), (0.75, 0.7, 1.4)) > 0.25))
    # Hair: short, grey, standing up a little.
    line = 20.0 - 0.02 * ax * ax + c.noise(1.0, 7) * 0.5
    hair = m & ((y > line) | (z < 2.8) & (y > 11.0 + c.noise(0.8, 9) * 0.4) & (ax > 5) | (z < -1.5) & (y > 6.5) | (z < -4) & (y > 3.5))
    strands = np.sin((x + z * 0.8) * 5 + c.noise(1.5, 11) * 4) * 0.6 + c.grain(4) * 0.7
    c.mix(hair, (66, 62, 60), 1.0)
    c.mix(hair & (strands > 0.2), (112, 106, 100), 0.9)
    c.mix(hair & (strands < -0.55), (34, 32, 32), 0.9)
    c.rgb[m] *= (0.42 + 0.62 * np.clip(c.shade, 0, 1) ** 1.15)[m][:, None]
    c.rgb[m] *= 1 + 0.045 * c.grain(6)[m][:, None]
    left, top, broad, high = EAR
    c.rgb[top:top + high, left:left + broad] = (150, 108, 90)
    c.rgb[top + 10:top + 32, left + 4:left + 16] = (92, 58, 50)
    fk.paint_eye(c, EYE)
    fk.paint_mouth(c, BAG)
    fk.paint_teeth(c, TEETH)
    return c.rgb


def cut_neck(glb) -> None:
    """The upper end of his body's neck would stand in the open mouth: it becomes a mesh of its own, `cashier_neck`, shown with
    his calm head only. The screaming head brings its neck."""
    j = glb.json
    part = glb.json["meshes"][0]["primitives"][0]
    at, order = glb.accessors[part["attributes"]["POSITION"]], glb.accessors[part["indices"]].reshape(-1, 3)
    inside = (at[:, 1] > 1.44) & (np.abs(at[:, 0]) < 0.062) & (np.abs(at[:, 2]) < 0.07)
    part["indices"] = glb.add(order[~inside[order].all(1)].reshape(-1, 1), "SCALAR")
    neck = {**part, "attributes": dict(part["attributes"]), "indices": glb.add(order[inside[order].all(1)].reshape(-1, 1), "SCALAR")}
    j["meshes"].append({"name": "cashier_neck", "primitives": [neck]})
    j["nodes"].append({"name": "cashier_neck", "mesh": len(j["meshes"]) - 1, "skin": 0})
    j["nodes"][j["scenes"][0]["nodes"][0]]["children"].append(len(j["nodes"]) - 1)


def standing(rig: Rig, forward: float, pitch: float) -> Pose:
    p = Pose(rig)
    p.body((0, 0.915, forward), pitch)
    for side in SIDES:
        k = way_of(side)
        p.leg(side, (k * 0.13, 0.03, 0.10 + 0.05 * k), (k * 0.1, 0, 1), 24, 8)
    return p


def lunge(rig: Rig):
    """At the one who has turned round: the head first, the hands a moment later, all of him shaking."""
    def at(t: float) -> Pose:
        s, late = snap(0.0, 0.1, t, 0.25), snap(0.03, 0.16, t, 0.1)
        shake = ease(0.05, 0.1, t) * (1 - ease(0.52, 0.6, t))
        p = standing(rig, 0.07 * s, 9 * s)
        p.bend("spine", 9 * s)
        p.bend("chest", 6 * s)
        for side in SIDES:
            k = way_of(side)
            start, to = np.array([k * 0.27, 0.86, 0.12]), np.array([k * 0.31, 1.27 - 0.05 * k, 0.36])
            wrist = start + (to - start) * late + np.array([0.008, 0.006, 0.0]) * shake * math.sin(t * 83 + k)
            p.arm(side, wrist, (k * 1.0, -0.7, -0.4), (-0.15 * k * late, 1.35 * late - 1.0, 0.3 + 0.6 * late), (-k * (1 - 0.55 * late), -0.35 * late, 0.35 * late))
            bend_by = 18 + 14 * late
            p.fingers(side, (bend_by * 0.5, bend_by * 1.5, bend_by * 1.2), (0, 16, 26), 10 * late)
        p.face(-3 * s + 3.0 * shake * math.sin(t * 88), 3.2 * shake * math.sin(t * 71), -9 * s + 4.5 * shake * math.sin(t * 79 + 1), 0.6)
        return p
    return at


def at_glass(rig: Rig):
    """Quite still, too near: only the breath moves him, and one finger."""
    def at(t: float) -> Pose:
        breath = math.sin(2 * math.pi * t / 4.0)
        p = standing(rig, 0.05, 3)
        p.bend("spine", 2 + 0.7 * breath)
        p.bend("chest", 2 - 0.7 * breath)
        p.face(5, 0, 0, 0.5)
        # The brow stays on the pane while he breathes.
        brow = p.at("head") + p.place("head")[0] @ (0.0, 0.118, 0.098)
        p.hips = p.hips + (0, 0, PANE - 0.004 - brow[2])
        p._known.clear()
        for side in SIDES:
            p.leg(side, (way_of(side) * 0.13, 0.03, 0.10 + 0.05 * way_of(side)), (way_of(side) * 0.1, 0, 1), 24, 8)
        for side in SIDES:
            k = way_of(side)
            p.arm(side, (k * 0.275, 1.46 + 0.03 * k, 0.198), (k * 0.8, -1.0, -0.2), (0.10 * k, 1.0, 0.02), (0, 0, 1))
            tap = 9 * max(0.0, math.sin(2 * math.pi * t / 4.0 * 2)) ** 6 if side == "R" else 0.0
            p.fingers(side, {"index": (-tap, 0, 0), "middle": (0, 0, 0), "ring": (0, 1, 0), "little": (1, 2, 0)}, (-8, 0, 2), 9)
        return p
    return at


def main() -> None:
    folder = os.path.join(gk.MODELS, "characters", "cashier")
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(folder, "char_cashier_scream.glb")
    glb = gk.build_hands.Glb(os.path.join(folder, "char_cashier.glb"))
    cut_neck(glb)
    face = fk.Face(bend, jaw=(23.0, 4.4, 1.4), lids=(0.62, 0.42), skew=0.45, brow_lift=(-1.0, 0.9))
    head = {"head": 1.0}
    skin = face.skin(tile(SKIN), weights)
    bag, teeth, ears = face.throat(tile(BAG), head), face.rows_of_teeth(tile(TEETH), head), face.ears(tile(EAR), head)
    eyes = face.balls(tile(EYE), head)
    picture = gk.png(paint(face, skin, [bag, eyes, ears]), 64)
    for part in (bag, teeth, ears):
        skin.add(part)
    place = lambda p: (p[0] / 100, CHIN + p[1] / 100, p[2] / 100)
    count = gk.add_mesh(glb, "cashier_scream_head", skin.moved(place), gk.add_material(glb, "mat_cashier_scream", picture))
    count += gk.add_mesh(glb, "cashier_scream_eyes", eyes.moved(place), gk.add_material(glb, "mat_cashier_scream_eyes", picture, 0.16))
    rig = Rig(glb)
    add_clip(rig, "cashier_lunge", 0.6, lunge(rig), False)
    add_clip(rig, "cashier_at_glass", 4.0, at_glass(rig), True, 15)
    glb.write(out)
    print(out, "the screaming head:", count, "triangles, picture", len(picture), "bytes")


if __name__ == "__main__":
    main()
