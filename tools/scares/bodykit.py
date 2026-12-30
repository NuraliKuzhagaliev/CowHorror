"""Clothes, limbs and the ear tag for the people of the scares, and a skeleton `rig_human` of another build."""

from __future__ import annotations

import math

import numpy as np

import glbkit as gk
from glbkit import Mesh

SIDES = ("L", "R")
# The digits of the number, three wide and five high.
GLYPHS = {"0": ("111", "101", "101", "101", "111"), "4": ("101", "101", "111", "001", "001"), "5": ("111", "100", "111", "001", "111"),
          "6": ("111", "100", "111", "101", "111")}


def bare_skeleton(scale: float, arms: float, shoulders: float, name: str, extra=()):
    """The skeleton of the shared rig in another build, no meshes and no clips. `extra`: (bone, parent, place at rest, tip)."""
    glb = gk.build_hands.Glb(gk.MODELS + "/characters/cashier/char_cashier.glb")
    j = glb.json
    keep = [i for i, n in enumerate(j["nodes"]) if "mesh" not in n]
    again = {old: new for new, old in enumerate(keep)}
    nodes = [j["nodes"][i] for i in keep]
    for node in nodes:
        if "children" in node:
            node["children"] = [again[c] for c in node["children"] if c in again]
    j["nodes"] = nodes
    j["scenes"][0]["nodes"] = [again[i] for i in j["scenes"][0]["nodes"]]
    skin = j["skins"][0]
    skin["joints"] = [again[i] for i in skin["joints"]]
    j["meshes"], j["materials"], j["images"], j["textures"], j["samplers"], j["animations"] = [], [], [], [], [], []
    glb.images = []
    j["asset"].pop("extras", None)
    hand = tuple(gk.build_hands.FINGERS) + ("thumb1", "thumb2", "thumb3", "palm")
    for node in nodes:
        if "translation" not in node:
            continue
        kind = node["name"].split(".")[0]
        # The hands stay as big as they are: a thin arm makes them long.
        size = 1.0 if kind.startswith(hand) else scale
        if kind in ("forearm", "hand"):
            size *= arms
        if kind in ("shoulder", "upper_arm"):
            size *= shoulders
        node["translation"] = [v * size for v in node["translation"]]
    rest = gk.global_rest(glb)
    index = {n["name"]: i for i, n in enumerate(nodes)}
    for bone, parent, at, tip in extra:
        way = np.asarray(tip, float) - at
        y = way / np.linalg.norm(way)
        x = np.array([1.0, 0, 0]) - y * y[0]
        x /= np.linalg.norm(x)
        world = gk.build_hands.placed(np.column_stack([x, y, np.cross(x, y)]), at)
        local = np.linalg.inv(rest[parent]) @ world
        nodes.append({"name": bone, "translation": local[:3, 3].tolist(), "rotation": gk.build_hands.quaternion(local[:3, :3])})
        index[bone] = len(nodes) - 1
        nodes[index[parent]].setdefault("children", []).append(index[bone])
        skin["joints"].append(index[bone])
        rest[bone] = world
    rest = gk.global_rest(glb)
    binds = {name: np.linalg.inv(rest[name]) for name in gk.joints(glb)}
    frames = {}
    for side in SIDES:
        frame = gk.build_hands.hand_frame(rest, side)
        frames[side] = frame
        for digit, (joints_at, bases, _radii) in gk.build_hands.digits().items():
            for i in range(3):
                straight = frame @ gk.build_hands.placed(bases[i], joints_at[i])
                straight[:3, 0] = np.cross(straight[:3, 1], straight[:3, 2])
                binds["%s%d.%s" % (digit, i + 1, side)] = np.linalg.inv(straight)
    skin["inverseBindMatrices"] = glb.add(np.array([binds[n].T.reshape(16) for n in gk.joints(glb)], np.float32), "MAT4")
    nodes[j["scenes"][0]["nodes"][0]]["name"] = name
    return glb, rest, frames


def tube(mesh: Mesh, rings, sides: int, tile, start: float = 0.0, close: str = "", dark=None) -> None:
    """Rings of (middle, across, front, radius across, radius front, weights, how far down the tile, ragged), from above
    down. Outside faces out.
    `close`: "end" puts a dark lid a little inside the last ring."""
    known = []
    for middle, across, front, wide, deep, weights, down, ragged in rings:
        middle, across, front = (np.asarray(v, float) for v in (middle, across, front))
        along = np.cross(front, across)
        ring = []
        for i in range(sides + 1):
            a = 2 * math.pi * (i / sides) + start
            low = ragged * (0.5 - 1.0 * ((i % sides) % 2) + 0.35 * math.sin((i % sides) * 2.4))
            at = middle - across * math.sin(a) * wide - front * math.cos(a) * deep + along * low
            share = weights(at) if callable(weights) else weights
            ring.append(mesh.point(at, (tile[0] + tile[2] * i / sides, tile[1] + tile[3] * down), share))
        known.append(ring)
    for above, below in zip(known, known[1:]):
        for i in range(sides):
            mesh.quad(above[i], below[i], below[i + 1], above[i + 1])
    if close:
        middle, across, front, _w, _d, weights, _down, _ragged = rings[-1]
        inward = np.asarray(rings[-2][0], float) - np.asarray(middle, float)
        inward = inward / np.linalg.norm(inward)
        lid = [mesh.point(mesh.points[i] * 1.0 + inward * 0.03, dark, mesh.weights[i]) for i in known[-1][:-1]]
        for i in range(1, sides - 1):
            mesh.faces.append((lid[0], lid[i + 1], lid[i]))


def outwards(mesh: Mesh) -> None:
    """Turns the faces of a closed shape outwards, if they are not."""
    at = np.array(mesh.points)
    middle = at.mean(0)
    faces = np.array(mesh._solid())
    corner = at[faces] - middle
    if np.einsum("ij,ij->i", np.cross(corner[:, 0], corner[:, 1]), corner[:, 2]).sum() < 0:
        mesh.faces = [(c, b, a) for a, b, c in mesh.faces]


def hand(frame: np.ndarray, side: str, tile, digit_sides: int = 4, palm_sides: int = 6) -> Mesh:
    """The hand of all people of the game with fewer corners, its picture squeezed into `tile`."""
    kit = gk.build_hands
    before = kit.AROUND_DIGIT, kit.AROUND_PALM
    kit.AROUND_DIGIT, kit.AROUND_PALM = digit_sides, palm_sides
    built = kit.hand_mesh(kit.first_rings(np.array([0.0, -0.25, 0.0]))[1:], None)
    kit.AROUND_DIGIT, kit.AROUND_PALM = before
    mesh = Mesh()
    for at, uv, weights in zip(built.points, built.uvs, built.weights):
        mesh.point((frame @ np.r_[at, 1.0])[:3], (tile[0] + tile[2] * uv[0], tile[1] + tile[3] * uv[1]), {"%s.%s" % (b, side): w for b, w in weights.items()})
    mesh.faces = list(built.faces)
    outwards(mesh)
    return mesh


def foot(rest, side: str, tile, scale: float) -> Mesh:
    """Bare: heel, arch, ball, and the toes as one worn wedge."""
    ankle = rest["foot." + side][:3, 3]
    out = 1 if side == "L" else -1
    mesh, rings = Mesh(), []
    for number, (z, wide, high, moves) in enumerate(((-0.055, 0.02, 0.05, 0), (-0.035, 0.03, 0.095, 0), (0.03, 0.034, 0.088, 0), (0.085, 0.042, 0.05, 0), (0.125, 0.047, 0.032, 0.5), (0.185, 0.036, 0.014, 1))):
        lean = 0.012 * (number > 3) * -out
        ring = []
        for i, (x, y) in enumerate(((-1, 0), (-0.85, 0.6), (0, 1), (0.85, 0.6), (1, 0))):
            at = np.array([ankle[0] + (x * wide + lean) * scale, y * high * scale, ankle[2] + z * scale])
            weights = {"toe." + side: moves, "foot." + side: 1 - moves} if moves else {"foot." + side: 1.0}
            ring.append(mesh.point(at, (tile[0] + tile[2] * i / 4, tile[1] + tile[3] * (0.4 + number / 9)), weights))
        rings.append(ring)
    for near, far in zip(rings, rings[1:]):
        for i in range(5):
            k = (i + 1) % 5
            mesh.quad(near[i], near[k], far[k], far[i])
    for ring, way in ((rings[0], 1), (rings[-1], -1)):
        for i in range(1, 4):
            mesh.faces.append((ring[0], ring[i], ring[i + 1])[::way])
    outwards(mesh)
    return mesh


def tag(rest, bone: str, at, down, face, tile, dark, thick: float = 0.005, size=(0.07, 0.085)) -> Mesh:
    """The plate with the number on both sides, its neck, and the wire to the arm. Everything hangs on `bone`."""
    mesh = Mesh()
    down, face = np.asarray(down, float), np.asarray(face, float)
    across = np.cross(face, down) * -1.0
    at = np.asarray(at, float)
    outline = ((-0.5, 0.25), (-0.2, 0.0), (0.2, 0.0), (0.5, 0.25), (0.5, 1.25), (-0.5, 1.25))
    sides = []
    for way in (1, -1):
        ring = []
        for x, y in outline:
            place = at + across * x * size[0] + down * (0.012 + y * size[1] / 1.25) + face * thick * 0.5 * way
            ring.append(mesh.point(place, (tile[0] + tile[2] * (0.5 - x * way * 0.98), tile[1] + tile[3] * (0.02 + y / 1.25 * 0.96)), {bone: 1.0}))
        for i in range(1, 5):
            mesh.faces.append((ring[0], ring[i], ring[i + 1])[::-way])
        sides.append(ring)
    plain = (tile[0] + tile[2] * 0.5, tile[1] + tile[3] * 0.9)
    rim = [[mesh.point(mesh.points[i], plain, {bone: 1.0}) for i in ring] for ring in sides]
    for i in range(6):
        k = (i + 1) % 6
        mesh.quad(rim[0][i], rim[0][k], rim[1][k], rim[1][i])
    outwards(mesh)
    wire = [mesh.point(at + across * x + face * z + down * y, dark, {bone: 1.0}) for x, z, y in ((-0.003, 0, -0.004), (0.003, 0, -0.004), (0, 0.004, -0.004), (0, 0, 0.022))]
    mesh.faces += [(wire[0], wire[1], wire[3]), (wire[1], wire[2], wire[3]), (wire[2], wire[0], wire[3])]
    return mesh


def paint_tag(canvas, box, number: str, colour=(206, 158, 30)) -> None:
    left, top, wide, high = box
    grain = canvas.grain(31)[top:top + high, left:left + wide, None]
    ys, xs = np.mgrid[0:high, 0:wide]
    dirt = np.clip(np.hypot((xs - wide / 2) / wide, (ys - high / 2) / high) * 1.6 - 0.35, 0, 1)[..., None]
    rgb = np.array(colour, float) * (1 - 0.5 * dirt) * (1 + 0.06 * grain)
    unit = max(1, wide // (len(number) * 4 - 1))
    x0, y0 = (wide - unit * (len(number) * 4 - 1)) // 2, int(high * 0.38)
    tall = max(2, int(high * 0.42) // 5)
    for n, sign in enumerate(number):
        for r, line in enumerate(GLYPHS[sign]):
            for c, on in enumerate(line):
                if on == "1":
                    rgb[y0 + r * tall:y0 + (r + 1) * tall, x0 + (n * 4 + c) * unit:x0 + (n * 4 + c + 1) * unit] = (20, 17, 14)
    rgb[int(high * 0.1):int(high * 0.1) + 3, wide // 2 - 2:wide // 2 + 2] = (24, 20, 16)
    canvas.rgb[top:top + high, left:left + wide] = rgb
