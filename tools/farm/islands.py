"""The separate pieces (islands) of every mesh of the farm model: what hangs together by its corners. `python tools/farm/islands.py X0 Y0 Z0 X1 Y1 Z1` lists those in a box."""
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

MODEL = "assets/farm/models/env_farm.glb"


def matrix(node):
    m = np.eye(4)
    if "matrix" in node:
        return np.array(node["matrix"], float).reshape(4, 4).T
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m[:3, :3] = r * np.array(node.get("scale", [1, 1, 1]))
    m[:3, 3] = node.get("translation", [0, 0, 0])
    return m


def worlds(glb):
    """Node number -> its place in the world."""
    found, stack = {}, [(n, np.eye(4)) for n in glb.json["scenes"][0]["nodes"]]
    while stack:
        number, above = stack.pop()
        node = glb.json["nodes"][number]
        found[number] = above @ matrix(node)
        stack += [(child, found[number]) for child in node.get("children", [])]
    return found


def pieces(points, triangles, near=1e-4):
    """For each corner the number of its island; corners in the same place are one."""
    _, same = np.unique(np.round(points / near).astype(np.int64), axis=0, return_inverse=True)
    same = same.ravel()
    t = same[triangles]
    count = same.max() + 1
    edges = coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), shape=(count, count))
    return connected_components(edges, False)[1][same]


def all_islands(glb, wanted=""):
    """(node name, primitive number, material, island number, corners' numbers, lowest, highest corner in the world)"""
    for number, place in worlds(glb).items():
        node = glb.json["nodes"][number]
        if "mesh" not in node or wanted not in node["name"]:
            continue
        for index, primitive in enumerate(glb.json["meshes"][node["mesh"]]["primitives"]):
            points = glb.read(primitive["attributes"]["POSITION"])
            triangles = glb.read(primitive["indices"]).astype(int).reshape(-1, 3)
            which = pieces(points, triangles)
            there = points @ place[:3, :3].T + place[:3, 3]
            order = np.argsort(which, kind="stable")
            cuts = np.r_[0, np.flatnonzero(np.diff(which[order])) + 1, len(order)]
            used = np.zeros(len(points), bool)
            used[triangles.ravel()] = True
            for island in range(len(cuts) - 1):
                corners = order[cuts[island]:cuts[island + 1]]
                corners = corners[used[corners]]
                if len(corners):
                    name = glb.json["materials"][primitive["material"]]["name"] if "material" in primitive else "-"
                    yield node["name"], index, name, island, corners, there[corners].min(0), there[corners].max(0)


if __name__ == "__main__":
    from glb import Glb
    box = np.array([float(n) for n in sys.argv[1:7]]).reshape(2, 3)
    for name, index, material, island, corners, low, high in all_islands(Glb(MODEL), sys.argv[7] if len(sys.argv) > 7 else ""):
        if (low <= box[1]).all() and (high >= box[0]).all():
            print(f"{name}#{index}.{island} {material} n={len(corners)} {low.round(3)} {high.round(3)}")
