"""Reads what the ground of the artist's maps is made of and writes it as a small grid for the footsteps.

One mesh holds soil, stubble, grass, gravel and mud, and the physics does not say which triangle was hit. So the
materials are drawn from above into a grid of cells once, here: assets/surfaces/ground_*.tres (StepGrid), read by
game/world/step_surface.gd.

    python tools/make_ground_surfaces.py            writes the grids
    python tools/make_ground_surfaces.py --look DIR also draws them as pictures into DIR (needs Pillow)
"""
import base64
import json
import os
import struct
import sys
import zlib

import numpy as np

# The order is the one of StepSurface.GRID.
KINDS = ["grass", "mud", "soil", "gravel", "hay", "concrete"]
NOTHING = 255
MATERIALS = {
    "mat_mud_yard": "mud", "mat_ground_grass_dry": "grass", "mat_field_soil": "soil", "mat_ground_gravel": "gravel",
    "mat_field_stubble": "hay", "mat_l3_wheat_floor": "hay", "mat_l3_grass": "grass", "mat_l3_asphalt": "concrete",
    "mat_l3_sand": "gravel", "mat_l3_embank_rock": "gravel", "mat_dirt_track": "soil",
}
MAPS = [
    # model, node names, cell (m), crop (x0, x1, z0, z1) or None, output
    ("assets/farm/models/env_farm.glb", ["env_farm_ground"], 0.5, (-40.0, 200.0, -140.0, 420.0), "ground_farm"),
    ("assets/steppe/models/env_steppe_loc03.glb", ["env_loc03_ground_"], 1.0, None, "ground_steppe"),
]
TYPES = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def load(path):
    data = open(path, "rb").read()
    length = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20:20 + length]), data[28 + length:]


def accessor(gltf, blob, index):
    info = gltf["accessors"][index]
    view = gltf["bufferViews"][info["bufferView"]]
    kind, wide = TYPES[info["componentType"]], WIDE[info["type"]]
    size = np.dtype(kind).itemsize
    start = view.get("byteOffset", 0) + info.get("byteOffset", 0)
    stride = view.get("byteStride", size * wide)
    return np.ndarray((info["count"], wide), kind, blob, start, (stride, size)).astype(float)


def turned(rotation):
    x, y, z, w = rotation
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ])


def triangles(path, names):
    """(material name, triangles in the space of their own node) of every ground mesh."""
    gltf, blob = load(path)
    out = []
    for node in gltf["nodes"]:
        if "mesh" not in node or not any(node.get("name", "").startswith(name) for name in names):
            continue
        # The grid is kept in the node's parent space: the game asks with the body's own place in the model.
        move = np.array(node.get("translation", [0, 0, 0]), float)
        spin = turned(node.get("rotation", [0, 0, 0, 1])) * np.array(node.get("scale", [1, 1, 1]), float)
        for part in gltf["meshes"][node["mesh"]]["primitives"]:
            points = accessor(gltf, blob, part["attributes"]["POSITION"])[:, :3] @ spin.T + move
            index = accessor(gltf, blob, part["indices"])[:, 0].astype(int)
            out.append((gltf["materials"][part["material"]]["name"], points[index].reshape(-1, 3, 3)))
    return out


def draw(parts, cell, crop):
    points = np.concatenate([part[1].reshape(-1, 3) for part in parts])
    x0, z0 = points[:, 0].min(), points[:, 2].min()
    x1, z1 = points[:, 0].max(), points[:, 2].max()
    if crop:
        x0, x1, z0, z1 = max(x0, crop[0]), min(x1, crop[1]), max(z0, crop[2]), min(z1, crop[3])
    wide, deep = int(np.ceil((x1 - x0) / cell)), int(np.ceil((z1 - z0) / cell))
    grid = np.full((deep, wide), NOTHING, np.uint8)
    high = np.full((deep, wide), -1e9)
    for material, faces in parts:
        kind = MATERIALS.get(material.split(".")[0])
        if kind is None:
            print("  no kind for", material, len(faces), "triangles")
            continue
        for face in faces:
            x, y, z = face[:, 0], face[:, 1], face[:, 2]
            a, b = int((x.min() - x0) / cell), int((x.max() - x0) / cell) + 1
            c, d = int((z.min() - z0) / cell), int((z.max() - z0) / cell) + 1
            a, c, b, d = max(a, 0), max(c, 0), min(b, wide), min(d, deep)
            if a >= b or c >= d:
                continue
            gx, gz = np.meshgrid(x0 + (np.arange(a, b) + 0.5) * cell, z0 + (np.arange(c, d) + 0.5) * cell)
            area = (z[1] - z[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (z[0] - z[2])
            if abs(area) < 1e-9:
                continue
            u = ((z[1] - z[2]) * (gx - x[2]) + (x[2] - x[1]) * (gz - z[2])) / area
            v = ((z[2] - z[0]) * (gx - x[2]) + (x[0] - x[2]) * (gz - z[2])) / area
            height = u * y[0] + v * y[1] + (1 - u - v) * y[2]
            inside = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (height >= high[c:d, a:b])
            grid[c:d, a:b][inside] = KINDS.index(kind)
            high[c:d, a:b][inside] = height[inside]
    return grid, x0, z0


def save(path, grid, x0, z0, cell):
    packed = base64.b64encode(zlib.compress(grid.tobytes(), 9)).decode()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as out:
        out.write('[gd_resource type="Resource" script_class="StepGrid" format=4]\n\n')
        out.write('[ext_resource type="Script" path="res://game/world/step_grid.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n')
        out.write(f"corner = Vector2({x0:.3f}, {z0:.3f})\ncell = {cell}\nwide = {grid.shape[1]}\ndeep = {grid.shape[0]}\n")
        out.write(f'packed = PackedByteArray("{packed}")\n')


def main():
    look = sys.argv[sys.argv.index("--look") + 1] if "--look" in sys.argv else None
    for model, names, cell, crop, name in MAPS:
        grid, x0, z0 = draw(triangles(model, names), cell, crop)
        save(f"assets/surfaces/{name}.tres", grid, x0, z0, cell)
        shares = ", ".join(f"{kind} {100 * (grid == i).mean():.1f}%" for i, kind in enumerate(KINDS))
        print(f"{name}: {grid.shape[1]}x{grid.shape[0]} from ({x0:.1f}, {z0:.1f}): {shares}, nothing {100 * (grid == NOTHING).mean():.1f}%")
        if look:
            from PIL import Image
            colours = np.array([[96, 130, 60], [92, 62, 40], [140, 100, 66], [170, 165, 155], [214, 180, 90], [90, 90, 98]] + [[20, 20, 24]] * 250, np.uint8)
            os.makedirs(look, exist_ok=True)
            Image.fromarray(colours[grid]).save(os.path.join(look, name + ".png"))


if __name__ == "__main__":
    main()
