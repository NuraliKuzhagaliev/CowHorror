"""The farmer for close shots, and his coat: python tools/scares/build_farmer.py

Reads assets/models/farmer/char_farmer.glb and writes three files beside it:
  * char_farmer.glb itself: the same face, cut along the line between his painted teeth. With the blend shape `mouth_open` at 0
    he looks as before (6 pixels of 230 400 differ at half a metre); at 1 the jaw comes down on the chest. `farmer_eyes` has the shape `eyes_lit` (see `add_eyes`). Clips are added: `farmer_as_coat` (a loop: he hangs in
    his coat like a coat), `farmer_off_hook`, `farmer_sit` (a loop) and `farmer_rise` (up from a chair; it ends RISES metres
    before the place it began at);
  * farmer_coat.glb: a long coat on his skeleton, to be hung on him (`ScareFace.dress`);
  * coat_on_hook.glb: the same coat and his hat with nobody in them, on a hook, exactly as he looks in `farmer_as_coat`. The
    origin is on the floor, the wall is at z = -0.22. The blend shape `breathe` lets it breathe.
Once the mouth is cut the file is not cut again: to begin anew take the file of commit 40afe882. `--black` only blackens the inside of a mouth that is cut already."""

from __future__ import annotations

import io
import math
import os
import sys

import numpy as np

import bodykit as bk
import facekit as fk
import glbkit as gk
from asel_clips import ease, snap, way_of
from posekit import SIDES, Pose, Rig, add_clip, turned, unit

FOLDER = os.path.join(gk.MODELS, "farmer")
RISES = 0.44
SEAT = 0.47
# The line between the rows of his painted teeth, from corner to corner of the grin (metres, seen from the front).
GRIN = ((-0.046, 2.016), (-0.029, 1.995), (-0.012, 1.991), (0.005, 1.989), (0.024, 1.990), (0.039, 1.995), (0.053, 2.016))
MIDDLE, HALF = 0.0035, 0.0495
HINGE = np.array([0.0, 2.018, 0.005])
JAW = (19.0, 0.030, 0.012)
WALL = -0.22
# The middle of each painted eye on his picture (texels).
EYES = ((179.0, 146.0), (203.5, 146.2))
EYES_GLOW = 0.6
NECK_TOP = 1.934


def grin(x: float) -> float:
    return float(np.interp(x, [p[0] for p in GRIN], [p[1] for p in GRIN]))


# ------------------------------------------------------------------ the mouth
def clip_by(polygon: list[np.ndarray], keep) -> list[np.ndarray]:
    """The part of a polygon where `keep(corner) >= 0`; what lies between two corners is reckoned."""
    out = []
    for a, b in zip(polygon, polygon[1:] + polygon[:1]):
        ka, kb = keep(a), keep(b)
        if ka >= 0:
            out.append(a)
        if (ka > 0 > kb) or (ka < 0 < kb):
            out.append(a + (b - a) * (ka / (ka - kb)))
    return out


def fallen(at: np.ndarray, is_below: bool) -> np.ndarray:
    t = abs(at[0] - MIDDLE) / HALF
    if t <= 1.0:
        share = 1.0 - 0.5 * t ** 3 if is_below else 0.5 * t ** 8
    else:
        share = 0.5 * (1.0 - float(fk.smooth(1.0, 1.55, t)))
    if not is_below:
        share *= 1.0 - float(fk.smooth(0.0, 0.028, at[1] - grin(at[0])))
    share *= float(fk.smooth(-0.012, 0.05, at[2]))
    c, s = math.cos(math.radians(JAW[0]) * share), math.sin(math.radians(JAW[0]) * share)
    way = at - HINGE
    out = HINGE + np.array([way[0], way[1] * c - way[2] * s, way[2] * c + way[1] * s]) + np.array([0.004 * share, -JAW[1] * share, JAW[2] * share])
    front = float(fk.smooth(0.03, 0.08, at[2]))
    if not is_below:
        out[1] += 0.006 * front * (1.0 - float(fk.smooth(0.65, 1.0, t))) * (1.0 - float(fk.smooth(0.0, 0.022, at[1] - grin(at[0]))))
    # The cheeks are drawn in beside the mouth.
    hollow = math.exp(-((t - 1.25) / 0.28) ** 2) * math.exp(-((at[1] - 1.985) / 0.028) ** 2) * front
    out[2] -= 0.012 * hollow
    out[0] -= math.copysign(0.006, at[0]) * hollow
    return out


def cut_mouth(glb) -> int:
    j = glb.json
    part = next(m for m in j["meshes"] if m["name"] == "farmer_head")["primitives"][0]
    at, uv = (glb.accessors[part["attributes"][key]].astype(float) for key in ("POSITION", "TEXCOORD_0"))
    faces = glb.accessors[part["indices"]].reshape(-1, 3)
    head = {"head": 1.0}
    mesh = gk.Mesh()

    def lay(polygon: list[np.ndarray], is_below: bool, moves: bool) -> None:
        corners = [mesh.point(c[:3], c[3:], head, {"mouth_open": fallen(c[:3], is_below) if moves else c[:3]}) for c in polygon]
        for i in range(1, len(corners) - 1):
            mesh.faces.append((corners[0], corners[i], corners[i + 1]))

    walls = [p[0] for p in GRIN]
    for face in faces:
        whole = [np.r_[at[i], uv[i]] for i in face]
        if max(c[2] for c in whole) < 0.0:
            lay(whole, whole[0][1] < 2.0, True)
            continue
        for low, high in zip([-9.0] + walls, walls + [9.0]):
            strip = clip_by(clip_by(whole, lambda c: c[0] - low), lambda c: high - c[0])
            if len(strip) < 3:
                continue
            a, b = max(low, walls[0]), min(high, walls[-1])
            ya, yb = grin(a), grin(b)
            slope = (yb - ya) / (b - a) if b - a > 1e-6 else 0.0
            line = lambda c: c[1] - (ya + slope * (c[0] - a))
            for is_below in (False, True):
                piece = clip_by(strip, (lambda c: -line(c)) if is_below else line)
                if len(piece) >= 3:
                    lay(piece, is_below, True)
    # Behind the teeth: a black bag from the upper row to the lower one.
    picture = np.asarray(gk.Image.open(io.BytesIO(glb.images[0])).convert("RGB")).astype(int).sum(2)
    y, x = np.argwhere(picture == picture.min())[len(np.argwhere(picture == picture.min())) // 2]
    dark = ((x + 0.5) / picture.shape[1], (y + 0.5) / picture.shape[0])
    solid = at[faces]
    solid = solid[solid[:, :, 2].min(1) > 0.02]

    def front(x: float, y: float) -> float:
        best = 0.0
        for a, b, c in solid:
            area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if abs(area) < 1e-12:
                continue
            v = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
            w = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
            if v >= -1e-4 and w >= -1e-4 and v + w <= 1.0001:
                best = max(best, a[2] + (b[2] - a[2]) * v + (c[2] - a[2]) * w)
        return best

    edge = [(np.array([x, y, front(x, y)]), False) for x, y in GRIN] + [(np.array([x, y, front(x, y)]), True) for x, y in GRIN[-2:0:-1]]
    rings = []
    for back, narrow in ((0.0, 1.0), (0.028, 0.96), (0.062, 0.6)):
        ring = []
        for place, is_below in edge:
            opened = fallen(place, is_below)
            middle, wide = np.array([MIDDLE, 1.995, 0]), np.array([MIDDLE, 1.962, 0])
            shut_at = np.array([middle[0] + (place[0] - middle[0]) * narrow, middle[1] + (place[1] - middle[1]) * narrow, place[2] - back - 0.0006 * (back > 0)])
            open_at = np.array([wide[0] + (opened[0] - wide[0]) * narrow, wide[1] + (opened[1] - wide[1]) * narrow, opened[2] - back])
            ring.append(mesh.point(shut_at, dark, head, {"mouth_open": open_at}))
        rings.append(ring)
    for near, far in zip(rings, rings[1:]):
        for i in range(len(near)):
            k = (i + 1) % len(near)
            mesh.quad(near[i], near[k], far[k], far[i])
            mesh.quad(near[k], near[i], far[i], far[k])
    for i in range(1, len(edge) - 1):
        mesh.faces.append((rings[-1][0], rings[-1][i], rings[-1][i + 1]))
    # The new head goes where the old one was: the same node, name and material.
    count = gk.add_mesh(glb, "farmer_head", mesh, part["material"])
    made, node = j["meshes"].pop(), j["nodes"].pop()
    j["nodes"][j["scenes"][0]["nodes"][0]]["children"].pop()
    j["meshes"][next(i for i, m in enumerate(j["meshes"]) if m["name"] == "farmer_head")] = made
    assert node["name"] == "farmer_head"
    shorten_neck(glb)
    blacken_mouth(glb)
    return count + add_eyes(glb, part, front)


def blacken_mouth(glb) -> None:
    """Even black skin shines grey in the hard light of a scare. So the bag behind the teeth is a surface of its own that no light touches."""
    j = glb.json
    parts = next(m for m in j["meshes"] if m["name"] == "farmer_head")["primitives"]
    skin = parts[0]
    uv = glb.accessors[skin["attributes"]["TEXCOORD_0"]]
    spots, counts = np.unique(uv, axis=0, return_counts=True)
    is_bag = np.all(uv == spots[np.argmax(counts)], 1)
    faces = glb.accessors[skin["indices"]].reshape(-1, 3)
    inside = is_bag[faces].all(1)
    j["materials"].append({"name": "mat_farmer_mouth", "doubleSided": True, "extensions": {"KHR_materials_unlit": {}},
                           "pbrMetallicRoughness": {"baseColorFactor": [0, 0, 0, 1], "metallicFactor": 0, "roughnessFactor": 1}})
    j["extensionsUsed"] = sorted({*j.get("extensionsUsed", []), "KHR_materials_unlit"})
    corners = np.unique(faces[inside])
    place = np.zeros(len(uv), faces.dtype)
    place[corners] = np.arange(len(corners))

    def own(index: int) -> int:
        kind = j["accessors"][index]["type"]
        return glb.add(glb.accessors[index][corners], kind, kind == "VEC3")

    parts.append({"attributes": {key: own(index) for key, index in skin["attributes"].items()}, "indices": glb.add(place[faces[inside]].reshape(-1, 1), "SCALAR"),
                  "targets": [{key: own(index) for key, index in shape.items()} for shape in skin["targets"]], "material": len(j["materials"]) - 1})
    skin["indices"] = glb.add(faces[~inside].reshape(-1, 1), "SCALAR")
    print("black in the mouth:", int(inside.sum()), "triangles")


def shorten_neck(glb, top: float = NECK_TOP) -> None:
    """The upper end of the body's neck would stand in the open mouth: it is cut off just inside the head. What is below the cut
    keeps its form and its picture."""
    body = next(m for m in glb.json["meshes"] if m["name"] == "farmer_body")["primitives"][0]
    keys = list(body["attributes"])
    arrays = {key: glb.accessors[body["attributes"][key]] for key in keys}
    points = arrays["POSITION"]
    more = {key: [] for key in keys}
    faces = []
    for face in glb.accessors[body["indices"]].reshape(-1, 3):
        high = points[face][:, 1].max()
        if high <= top or abs(points[face][:, 0]).max() > 0.06:
            faces.append(tuple(face))
            continue
        # Corners carry where they are and the shares of the three old ones.
        polygon = clip_by([np.r_[points[i], np.eye(3)[k]] for k, i in enumerate(face)], lambda c: top - c[1])
        first = len(points) + len(more["POSITION"])
        for corner in polygon:
            nearest = face[int(np.argmax(corner[3:]))]
            for key in keys:
                smooth = key in ("POSITION", "NORMAL", "TEXCOORD_0")
                more[key].append(corner[3:] @ arrays[key][face] if smooth else arrays[key][nearest])
        faces += [(first, first + i, first + i + 1) for i in range(1, len(polygon) - 1)]
    for key in keys:
        kind = glb.json["accessors"][body["attributes"][key]]["type"]
        whole = np.concatenate([arrays[key], np.array(more[key], arrays[key].dtype)])
        body["attributes"][key] = glb.add(whole, kind, True) if key == "POSITION" else glb.add(whole, kind)
    body["indices"] = glb.add(np.array(faces, np.uint16).reshape(-1, 1), "SCALAR")


def add_eyes(glb, part, front) -> int:
    """His painted eyes once more, on two plates that shine a little. They lie inside the head until the shape `eyes_lit` brings
    them out before the skin: under the brim the light of a lantern does not reach the painted ones."""
    old = glb.json["materials"][part["material"]]
    glb.json["materials"].append({"name": "mat_farmer_eyes", "emissiveTexture": dict(old["pbrMetallicRoughness"]["baseColorTexture"]), "emissiveFactor": [EYES_GLOW] * 3,
                                  "pbrMetallicRoughness": {"baseColorTexture": dict(old["pbrMetallicRoughness"]["baseColorTexture"]), "metallicFactor": 0, "roughnessFactor": 1}})
    mesh = gk.Mesh()
    for u, v in EYES:
        ring = []
        for i in range(8):
            a = 2 * math.pi * i / 8
            du, dv = math.cos(a) * 3.3, math.sin(a) * 2.6
            x, y = (u + du - 190.0) / 415.0, (853.9 - v - dv) / 342.0
            z = front(x, y)
            ring.append(mesh.point((x, y, z - 0.03), ((u + du) / 256, (v + dv) / 256), {"head": 1.0}, {"eyes_lit": np.array([x, y, z + 0.0016])}))
        mesh.faces += [(ring[0], ring[i + 1], ring[i]) for i in range(1, 7)]
    return gk.add_mesh(glb, "farmer_eyes", mesh, len(glb.json["materials"]) - 1)


# ------------------------------------------------------------------ his clips
def on_feet(rig: Rig, hips, pitch: float, feet: float, apart: float = 0.10) -> Pose:
    p = Pose(rig)
    p.body(hips, pitch)
    for side in SIDES:
        k = way_of(side)
        p._limb("thigh." + side, "shin." + side, "foot." + side, (k * apart, 0.088, feet + 0.02 * k), (k * 0.12, 0, 1), (0, 0, -1))
        p.set_turn("foot." + side, turned(0, 9 * k) @ rig.turn0("foot." + side))
    return p


def arm(p: Pose, side: str, wrist, elbow, palm_in: float = 0.0) -> None:
    p._limb("upper_arm." + side, "forearm." + side, "hand." + side, wrist, elbow, (0, 0, 1))
    forearm = p.place("forearm." + side)[0] @ p.rig.turn0("forearm." + side).T
    p.set_turn("hand." + side, forearm @ turned(-palm_in) @ p.rig.turn0("hand." + side))


def hanging(rig: Rig, breath: float = 0.0, up: float = 0.0) -> Pose:
    """`up`: 0 a coat on a hook, 1 a man who stands and looks."""
    left = 1.0 - up
    p = on_feet(rig, (0, 1.085 + 0.015 * up, -0.05), 1.5 * left, -0.04, 0.075 + 0.03 * up)
    p.bend("spine", 4 * left + 0.5 * breath)
    p.bend("chest", 7 * left - 1.6 * breath)
    for side in SIDES:
        k = way_of(side)
        p.bend("shoulder." + side, 0, 0, k * (17 * left - 0.8 * breath))
        shoulder = p.at("upper_arm." + side)
        arm(p, side, shoulder + (k * 0.035, -0.610, 0.03), (k * 0.4, 0, -1))
    p.face(56 * left - 2 * up, 0, 5 * left, 0.62)
    return p


def as_coat(rig: Rig):
    # He holds his breath; once in four seconds he cannot.
    return lambda t: hanging(rig, max(0.0, math.sin(2 * math.pi * (t - 1.0) / 4.0)) ** 2)


def off_hook(rig: Rig):
    def at(t: float) -> Pose:
        look, reach = ease(0.0, 0.42, t), ease(0.40, 0.85, t)
        p = hanging(rig, 0.0, look)
        p.hips = p.hips + (0, -0.03 * reach, 0.08 * reach)
        p._known.clear()
        p.bend("spine", 8 * reach)
        p.bend("chest", 10 * reach)
        for side in SIDES:
            k = way_of(side)
            p._limb("thigh." + side, "shin." + side, "foot." + side, (k * 0.105, 0.088, -0.04 + 0.02 * k), (k * 0.12, 0, 1), (0, 0, -1))
            p.set_turn("foot." + side, turned(0, 9 * k) @ rig.turn0("foot." + side))
            shoulder = p.at("upper_arm." + side)
            low, high = shoulder + (k * 0.035, -0.610, 0.03), shoulder + (k * 0.10, -0.16, 0.47)
            arm(p, side, low + (high - low) * reach + np.array([k * 0.08, 0, 0.05]) * math.sin(math.pi * reach), (k * 1.0, -0.6 * reach, -1 + 0.6 * reach), 25 * reach)
        p.face(-2 + 6 * reach, 0, 9 * reach, 0.62)
        return p
    return at


def seated(rig: Rig, up: float, breath: float = 0.0) -> Pose:
    hips = np.array([0, SEAT + 0.10, 0.0]) + np.array([0, 1.095 - SEAT - 0.10, RISES]) * np.array([1, up, ease(0.0, 0.8, up)])
    lean = math.sin(math.pi * min(up * 1.15, 1.0))
    p = on_feet(rig, hips, 34 * lean, 0.47, 0.13 - 0.02 * up)
    p.bend("spine", 6 * (1 - up) + breath)
    p.bend("chest", 6 * (1 - up) - breath)
    for side in SIDES:
        k = way_of(side)
        shoulder = p.at("upper_arm." + side)
        knee = np.array([k * 0.155, SEAT + 0.205, 0.36])
        arm(p, side, knee + (shoulder + (k * 0.09, -0.59, 0.09) - knee) * ease(0.25, 0.9, up), (k * 1.0, 0.1, -0.4), 20 * (1 - up))
    p.face(4 * (1 - up) + 8 * lean, 0, 0, 0.6)
    return p


# ------------------------------------------------------------------ the coat
SIZE = 128
CLOTH, SLEEVE, HAT, WOOD, IRON = (0, 0, 84, 78), (86, 0, 42, 60), (0, 79, 112, 49), (86, 62, 20, 15), (108, 62, 18, 15)
HAT_FROM = (144, 207, 112, 49)


def tile(box) -> tuple[float, float, float, float]:
    return tuple(v / SIZE for v in box)


def middle(box) -> tuple[float, float]:
    return ((box[0] + box[2] / 2) / SIZE, (box[1] + box[3] / 2) / SIZE)


def coat(rest) -> gk.Mesh:
    mesh = gk.Mesh()
    across, front, dark = (1, 0, 0), (0, 0, 1), middle(IRON)

    def legs(share: float):
        def weights(at) -> dict[str, float]:
            left = float(fk.smooth(-0.08, 0.08, at[0]))
            return {"thigh.L": share * left, "thigh.R": share * (1 - left), "hips": 1 - share}
        return weights

    def shoulder(at) -> dict[str, float]:
        out = float(fk.smooth(0.06, 0.17, abs(at[0]))) * 0.7
        return {"chest": 1 - out, "shoulder." + ("L" if at[0] > 0 else "R"): out}

    rings = [((0, 1.815, 0.012), across, front, 0.098, 0.092, {"neck": 0.4, "chest": 0.6}, 0.0, 0.012), ((0, 1.735, 0.008), across, front, 0.082, 0.082, {"chest": 1.0}, 0.07, 0),
             ((0, 1.722, 0.0), across, front, 0.200, 0.112, shoulder, 0.13, 0), ((0, 1.60, -0.004), across, front, 0.225, 0.150, shoulder, 0.2, 0),
             ((0, 1.42, -0.006), across, front, 0.222, 0.160, {"chest": 0.6, "spine": 0.4}, 0.33, 0), ((0, 1.20, -0.010), across, front, 0.205, 0.152, {"spine": 0.6, "hips": 0.4}, 0.48, 0),
             ((0, 1.03, -0.012), across, front, 0.215, 0.160, {"hips": 1.0}, 0.6, 0), ((0, 0.70, -0.006), across, front, 0.232, 0.172, legs(0.55), 0.82, 0), ((0, 0.40, 0.0), across, front, 0.250, 0.186, legs(0.8), 1.0, 0.035)]
    bk.tube(mesh, rings, 10, tile(CLOTH), math.pi / 10, "end", dark)
    for side in SIDES:
        at = lambda bone: rest[bone + "." + side][:3, 3]
        s, e, w = at("upper_arm"), at("forearm"), at("hand")
        k = way_of(side)
        way = unit(e - s)
        wide = np.cross(way, front) * -1
        low = unit(w - e)
        up, fore, collar = "upper_arm." + side, "forearm." + side, "shoulder." + side
        sleeve = [(s + (-0.05 * k, 0.012, 0), wide, front, 0.074, 0.082, {"chest": 0.4, collar: 0.6}, 0.0, 0), (s + way * 0.05 + (0.010 * k, 0.012, 0), wide, front, 0.094, 0.096, {collar: 0.35, up: 0.65}, 0.12, 0),
                  (s + way * 0.15 + (0.006 * k, 0.006, 0), wide, front, 0.082, 0.084, {up: 1.0}, 0.28, 0),
                  (e, wide, front, 0.066, 0.070, {up: 0.5, fore: 0.5}, 0.5, 0), (e + low * 0.20, wide, front, 0.062, 0.064, {fore: 1.0}, 0.78, 0),
                  (w + low * 0.075, wide, front, 0.068, 0.068, {fore: 0.5, "hand." + side: 0.5}, 1.0, 0.02)]
        bk.tube(mesh, sleeve, 7, tile(SLEEVE), 0.0, "end", dark)
    return mesh


def paint_coat(atlas: np.ndarray) -> np.ndarray:
    rgb = np.zeros((SIZE, SIZE, 3))
    random = np.random.default_rng(12)
    for box, is_sleeve in ((CLOTH, False), (SLEEVE, True)):
        l, t, w, h = box
        ys, xs = np.mgrid[0:h, 0:w]
        blots = sum(np.sin(2 * math.pi * random.integers(1, 4) * xs / w + ys / random.uniform(6, 20) + random.uniform(0, 7)) for _ in range(7)) / 3.5
        cloth = np.array([72, 64, 52], float) * (1 + 0.15 * np.sin(2 * math.pi * xs / w * (5 if is_sleeve else 8) + blots) * (0.3 + 0.7 * ys / h) + 0.07 * random.uniform(-1, 1, (h, w)))[..., None]
        worn = fk.smooth(0.2, 0.9, blots)[..., None] * 0.45
        cloth = cloth * (1 - worn) + np.array([98, 86, 66]) * worn
        mud = fk.smooth(0.78, 1.0, ys / h + 0.06 * blots)[..., None] * 0.8
        cloth = cloth * (1 - mud) + np.array([36, 29, 23]) * mud
        if not is_sleeve:
            # The edge where it is buttoned, four buttons, the collar, two pockets.
            seam = w // 2
            cloth[8:, seam] *= 0.35
            cloth[8:, seam + 1] *= 1.25
            for y in (17, 26, 35, 44):
                cloth[y:y + 2, seam + 3:seam + 5] = (24, 20, 17)
            cloth[4:6, :] *= 0.45
            for x in (seam - 15, seam + 9):
                cloth[45:46, x:x + 9] *= 0.35
        rgb[t:t + h, l:l + w] = cloth
    l, t, w, h = HAT
    x, y, _w, _h = HAT_FROM
    rgb[t:t + h, l:l + w] = atlas[y:y + h, x:x + w]
    l, t, w, h = WOOD
    rgb[t:t + h, l:l + w] = np.array([62, 46, 32]) * (1 + 0.2 * random.uniform(-1, 1, (h, 1, 1)))
    l, t, w, h = IRON
    rgb[t:t + h, l:l + w] = (14, 12, 12)
    return rgb


def posed(mesh: gk.Mesh, pose: Pose) -> list[np.ndarray]:
    rig, out = pose.rig, []
    for at, weights in zip(mesh.points, mesh.weights):
        total = sum(weights.values())
        out.append(sum(w / total * (pose.place(b)[1] + pose.place(b)[0] @ rig.turn0(b).T @ (at - rig.at0(b))) for b, w in weights.items()))
    return out


def on_the_hook(rig: Rig, hat, worn: gk.Mesh, picture: bytes) -> int:
    glb = gk.empty("coat_on_hook")
    mesh = gk.Mesh()
    mesh.add(worn)
    at, uv, faces = hat
    first = [mesh.point(p, ((u * 256 - HAT_FROM[0] + HAT[0]) / SIZE, (v * 256 - HAT_FROM[1] + HAT[1]) / SIZE), {"head": 1.0}) for p, (u, v) in zip(at, uv)]
    mesh.faces += [tuple(first[i] for i in face) for face in faces]
    still, deep = posed(mesh, hanging(rig)), posed(mesh, hanging(rig, 2.2))
    mesh.points = still
    mesh.shapes = {"breathe": dict(enumerate(deep))}
    none: dict[str, float] = {}
    crown = np.mean([still[i] for i in first], axis=0)
    neck = np.array([0.0, 1.70, -0.02])
    # What is under the hat: the peg it hangs on, too dark to be told from a head.
    way = unit(crown - neck)
    side = np.array([1.0, 0, 0])
    peg = gk.Mesh()
    bk.tube(peg, [(crown + way * 0.01, side, np.cross(side, way), 0.055, 0.07, none, 0.2, 0), (neck + (crown - neck) * 0.45, side, np.cross(side, way), 0.06, 0.07, none, 0.5, 0),
                  (neck, side, np.cross(side, way), 0.05, 0.05, none, 0.8, 0)], 6, tile(IRON))
    bk.outwards(peg)
    mesh.add(peg)
    for (x0, x1, y0, y1, z0, z1), box in (((-0.26, 0.26, 1.78, 1.89, WALL, WALL + 0.022), WOOD), ((-0.012, 0.012, 1.81, 1.835, WALL + 0.02, -0.03), IRON), ((-0.012, 0.012, 1.81, 1.90, -0.05, -0.03), IRON)):
        block = gk.Mesh()
        spots = [block.point((x, y, z), (tile(box)[0] + tile(box)[2] * (0.1 + 0.8 * (x > 0)), tile(box)[1] + tile(box)[3] * (0.1 + 0.8 * (y == y0))), none) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
        for a, b, c, d in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (1, 5, 7, 3), (0, 2, 6, 4)):
            block.quad(spots[a], spots[b], spots[c], spots[d])
        bk.outwards(block)
        mesh.add(block)
    count = gk.add_mesh(glb, "coat_and_hat", mesh, gk.add_material(glb, "mat_coat", picture), False)
    gk.write(glb, os.path.join(FOLDER, "coat_on_hook.glb"))
    return count


def main() -> None:
    path = os.path.join(FOLDER, "char_farmer.glb")
    glb = gk.build_hands.Glb(path)
    if "--black" in sys.argv:
        blacken_mouth(glb)
        glb.write(path)
        return
    j = glb.json
    head = next(m for m in j["meshes"] if m["name"] == "farmer_head")
    if "targets" in head["primitives"][0]:
        raise SystemExit("his mouth is cut already: take char_farmer.glb of commit 40afe882")
    part = next(m for m in j["meshes"] if m["name"] == "farmer_straw_hat")["primitives"][0]
    hat = (glb.accessors[part["attributes"]["POSITION"]].astype(float), glb.accessors[part["attributes"]["TEXCOORD_0"]].astype(float), glb.accessors[part["indices"]].reshape(-1, 3))
    print("the head:", cut_mouth(glb), "triangles")
    rig = Rig(glb)
    add_clip(rig, "farmer_as_coat", 4.0, as_coat(rig), True, 15)
    add_clip(rig, "farmer_off_hook", 1.1, off_hook(rig), False)
    add_clip(rig, "farmer_sit", 4.0, lambda t: seated(rig, 0.0, 1.2 * math.sin(2 * math.pi * t / 4.0)), True, 10)
    add_clip(rig, "farmer_rise", 0.9, lambda t: seated(rig, ease(0.0, 0.9, t)), False)
    glb.write(path)
    atlas = np.asarray(gk.Image.open(io.BytesIO(glb.images[0])).convert("RGB")).astype(float)
    picture = gk.png(paint_coat(atlas), 64)
    worn = coat(rig.rest)
    print("on the hook:", on_the_hook(rig, hat, worn, picture), "triangles")
    own = gk.build_hands.Glb(path)
    k = own.json
    k["nodes"][k["scenes"][0]["nodes"][0]]["children"] = [i for i in k["nodes"][k["scenes"][0]["nodes"][0]]["children"] if "mesh" not in k["nodes"][i]]
    # Only the bones stay, in their order; the meshes' nodes came last.
    bones = [n for n in k["nodes"] if "mesh" not in n]
    place = {n["name"]: i for i, n in enumerate(bones)}
    names = [n["name"] for n in k["nodes"]]
    for node in bones:
        if "children" in node:
            node["children"] = [place[names[c]] for c in node["children"] if names[c] in place]
    k["skins"][0]["joints"] = [place[names[i]] for i in k["skins"][0]["joints"]]
    k["scenes"][0]["nodes"] = [place[names[i]] for i in k["scenes"][0]["nodes"]]
    k["skins"][0].pop("skeleton", None)
    k["nodes"], k["meshes"], k["materials"], k["textures"], k["images"], k["samplers"], k["animations"], own.images = bones, [], [], [], [], [], [], []
    print("worn:", gk.add_mesh(own, "farmer_coat", worn, gk.add_material(own, "mat_coat", picture)), "triangles")
    gk.write(own, os.path.join(FOLDER, "farmer_coat.glb"))


if __name__ == "__main__":
    main()
