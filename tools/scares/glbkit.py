"""What the models of the scares are put together with: a flat-shaded skinned mesh with blend shapes, written into a .glb.

The reading and writing of the file is `Glb` of tools/hands/build_hands.py; no Blender is needed. Space: metres, +Y up, the
face to +Z, as in the glb files of all people of the game."""

from __future__ import annotations

import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
sys.path.insert(0, os.path.join(HERE, "..", "hands"))
import build_hands  # noqa: E402  (the folder is put on the path above)

NEAREST = {"magFilter": 9728, "minFilter": 9728}


class Mesh:
    """Points with a place on the texture and weights; faces of three. Every face is written with corners of its own."""

    def __init__(self) -> None:
        self.points: list[np.ndarray] = []
        self.uvs: list[tuple[float, float]] = []
        self.weights: list[dict[str, float]] = []
        self.faces: list[tuple[int, int, int]] = []
        self.shapes: dict[str, dict[int, np.ndarray]] = {}

    def point(self, at, uv, weights: dict[str, float], shapes: dict[str, np.ndarray] | None = None) -> int:
        self.points.append(np.asarray(at, float))
        self.uvs.append((float(uv[0]), float(uv[1])))
        self.weights.append(dict(weights))
        index = len(self.points) - 1
        for name, moved in (shapes or {}).items():
            self.shapes.setdefault(name, {})[index] = np.asarray(moved, float)
        return index

    def quad(self, a: int, b: int, c: int, d: int, long_way: bool = False) -> None:
        self.faces += [(a, b, d), (b, c, d)] if long_way else [(a, b, c), (a, c, d)]

    def add(self, other: "Mesh", uv_of=lambda uv: uv) -> None:
        first = len(self.points)
        self.points += other.points
        self.uvs += [uv_of(uv) for uv in other.uvs]
        self.weights += other.weights
        self.faces += [(a + first, b + first, c + first) for a, b, c in other.faces]
        for name, moved in other.shapes.items():
            self.shapes.setdefault(name, {}).update({index + first: at for index, at in moved.items()})

    def moved(self, change) -> "Mesh":
        """In another place or of another size: `change` takes and gives a point."""
        self.points = [np.asarray(change(p), float) for p in self.points]
        self.shapes = {name: {i: np.asarray(change(p), float) for i, p in at.items()} for name, at in self.shapes.items()}
        return self

    def _solid(self) -> list[tuple[int, int, int]]:
        at = np.array(self.points)
        out = []
        for a, b, c in self.faces:
            if len({a, b, c}) == 3 and np.linalg.norm(np.cross(at[b] - at[a], at[c] - at[a])) > 1e-8:
                out.append((a, b, c))
        return out

    def triangles(self) -> int:
        return len(self._solid())


def _flat(points: np.ndarray, faces: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    corners = points[faces]
    normals = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-12)
    return corners.reshape(-1, 3).astype(np.float32), np.repeat(normals, 3, 0).astype(np.float32)


def empty(name: str):
    """A file with one bare root."""
    glb = build_hands.Glb(os.path.join(MODELS, "characters", "cashier", "char_cashier.glb"))
    glb.json = {"asset": {"version": "2.0", "generator": "tools/scares/glbkit.py"}, "scene": 0, "scenes": [{"name": "Scene", "nodes": [0]}],
                "nodes": [{"name": name, "children": []}], "meshes": [], "skins": [], "accessors": [], "bufferViews": [], "buffers": []}
    glb.accessors, glb.images, glb.blob = [], [], b""
    return glb


def global_rest(glb) -> dict[str, np.ndarray]:
    """Every node's place at rest, by name."""
    nodes = glb.json["nodes"]
    out: dict[str, np.ndarray] = {}

    def walk(index: int, above: np.ndarray) -> None:
        node = nodes[index]
        here = np.eye(4)
        x, y, z, w = node.get("rotation", [0, 0, 0, 1])
        here[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
        here[:3, 3] = node.get("translation", [0, 0, 0])
        out[node["name"]] = above @ here
        for child in node.get("children", []):
            walk(child, out[node["name"]])

    for root in glb.json["scenes"][0]["nodes"]:
        walk(root, np.eye(4))
    return out


def joints(glb) -> list[str]:
    return [glb.json["nodes"][i]["name"] for i in glb.json["skins"][0]["joints"]]


def png(picture: np.ndarray, colours: int = 64) -> bytes:
    """A picture of few colours, 0..255."""
    image = Image.fromarray(np.clip(picture, 0, 255).astype(np.uint8), "RGB")
    out = io.BytesIO()
    image.quantize(colours, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(out, "PNG", optimize=True)
    return out.getvalue()


def write(glb, path: str) -> None:
    for key in ("skins", "animations", "textures", "samplers", "images"):
        if key in glb.json and not glb.json[key]:
            glb.json.pop(key)
    skins = glb.json.setdefault("skins", [])
    glb.write(path)
    if skins:
        return
    # `Glb.write` asks for a list of skins; a file without one must not have it.
    raw = open(path, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    text = json.loads(raw[20:20 + size])
    text.pop("skins")
    packed = json.dumps(text, separators=(",", ":")).encode()
    packed += b" " * (-len(packed) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<III", 0x46546C67, 2, len(raw) - size + len(packed)) + struct.pack("<II", len(packed), 0x4E4F534A) + packed + raw[20 + size:])


def add_material(glb, name: str, picture: bytes, glow: float = 0.0) -> int:
    j = glb.json
    known = [i.get("name") for i in j.setdefault("images", [])]
    picture_name = name.replace("mat_", "tex_").removesuffix("_eyes")
    if picture_name not in known:
        j["images"].append({"mimeType": "image/png", "name": picture_name, "bufferView": 0})
        glb.images.append(picture)
        known.append(picture_name)
    j.setdefault("samplers", []).append(dict(NEAREST))
    j.setdefault("textures", []).append({"sampler": len(j["samplers"]) - 1, "source": known.index(picture_name)})
    texture = len(j["textures"]) - 1
    made = {"name": name, "pbrMetallicRoughness": {"baseColorTexture": {"index": texture}, "metallicFactor": 0, "roughnessFactor": 0.95}}
    if glow > 0.0:
        made["emissiveTexture"] = {"index": texture}
        made["emissiveFactor"] = [glow, glow, glow]
    j.setdefault("materials", []).append(made)
    return len(j["materials"]) - 1


def add_mesh(glb, name: str, mesh: Mesh, material: int, skinned: bool = True) -> int:
    """A node of its own beside the others, bound to the file's skeleton. Returns its triangles."""
    faces = np.array(mesh._solid(), int)
    points = np.array(mesh.points)
    at, normals = _flat(points, faces)
    part = {"attributes": {"POSITION": glb.add(at, "VEC3", True), "NORMAL": glb.add(normals, "VEC3"),
                           "TEXCOORD_0": glb.add(np.array(mesh.uvs, np.float32)[faces].reshape(-1, 2), "VEC2")}, "material": material}
    if skinned:
        order = {bone: i for i, bone in enumerate(joints(glb))}
        bones, shares = np.zeros((len(points), 4), np.uint8), np.zeros((len(points), 4), np.float32)
        for i, weights in enumerate(mesh.weights):
            best = sorted(weights.items(), key=lambda pair: -pair[1])[:4]
            total = sum(w for _, w in best)
            for k, (bone, w) in enumerate(best):
                bones[i, k], shares[i, k] = order[bone], w / total
        part["attributes"]["JOINTS_0"] = glb.add(bones[faces].reshape(-1, 4), "VEC4")
        part["attributes"]["WEIGHTS_0"] = glb.add(shares[faces].reshape(-1, 4), "VEC4")
    part["indices"] = glb.add(np.arange(len(at), dtype=np.uint16).reshape(-1, 1), "SCALAR")
    made = {"name": name, "primitives": [part]}
    if mesh.shapes:
        part["targets"] = []
        for moved in mesh.shapes.values():
            changed = points.copy()
            for i, to in moved.items():
                changed[i] = to
            to_at, to_normals = _flat(changed, faces)
            part["targets"].append({"POSITION": glb.add(to_at - at, "VEC3", True), "NORMAL": glb.add(to_normals - normals, "VEC3")})
        made["extras"] = {"targetNames": list(mesh.shapes)}
        made["weights"] = [0.0] * len(mesh.shapes)
    j = glb.json
    j["meshes"].append(made)
    node = {"mesh": len(j["meshes"]) - 1, "name": name}
    if skinned:
        node["skin"] = 0
    j["nodes"].append(node)
    j["nodes"][j["scenes"][0]["nodes"][0]]["children"].append(len(j["nodes"]) - 1)
    return len(faces)
