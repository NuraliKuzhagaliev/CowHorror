"""Mends the artist's farm where things hang in the air, stand in each other or leave a hole (docs/FARM_MENDS.md), without an exporter:
    python tools/farm/mend_farm.py ARTISTS_env_farm.glb assets/farm/models/env_farm.glb
The artist's file goes in, the game's comes out; with a newer file of his the same is done again. A mend names the piece by its mesh, its material
and a box its middle lies in, and how many pieces it finds there: when that is no longer so, it says so and the file is not written.
All numbers are the world's (metres, Godot's axes). New pieces go into a mesh and a material that are there: no draw call more.
The lists are in farm_mends.py."""
import json
import sys

import numpy as np

from farm_mends import GORE, MENDS
from glb import Glb
from insides import Insides
from islands import pieces, worlds

# The ground is a net of two metres.
ROUND = 2.1


class Mender(Insides):
    def __init__(self, glb):
        self.glb = glb
        self.places = {}
        self._count_again()
        self.troubles = []

    def _count_again(self):
        """Where every node is, after one came or moved."""
        nodes = self.glb.json["nodes"]
        self.places = {nodes[number]["name"]: (number, place) for number, place in worlds(self.glb).items() if "name" in nodes[number]}

    def primitive(self, name, material):
        number, place = self.places[name]
        primitives = self.glb.json["meshes"][self.glb.json["nodes"][number]["mesh"]]["primitives"]
        for primitive in primitives:
            called = self.glb.json["materials"][primitive["material"]]["name"] if "material" in primitive else "-"
            # Godot tells some without their name (farm_dump), all without the "mat_".
            if called in (material, "mat_" + material) or material == "" and len(primitives) == 1:
                return primitive, place
        raise KeyError(f"{name} has no {material}")

    def load(self, name, material):
        primitive, place = self.primitive(name, material)
        points = self.glb.read(primitive["attributes"]["POSITION"]).astype(float)
        triangles = self.glb.read(primitive["indices"]).astype(int).reshape(-1, 3)
        return primitive, place, points, triangles

    def find(self, name, material, box, count):
        """Which corners and triangles of a primitive belong to the pieces whose middle lies in the box."""
        primitive, place, points, triangles = self.load(name, material)
        which = pieces(points, triangles)
        there = points @ place[:3, :3].T + place[:3, 3]
        low, high = np.array(box[:3], float), np.array(box[3:], float)
        chosen = []
        for island in np.unique(which[triangles[:, 0]]):
            corners = there[np.unique(triangles[which[triangles[:, 0]] == island])]
            middle = (corners.min(0) + corners.max(0)) / 2
            if (middle >= low).all() and (middle <= high).all():
                chosen.append(island)
        if count is not None and len(chosen) != count:
            self.troubles.append(f"{name} {material} {box}: {len(chosen)} pieces, not {count}")
        return primitive, place, points, triangles, np.isin(which, chosen)

    def drop(self, name, material, box, count=1):
        primitive, _, _, triangles, mine = self.find(name, material, box, count)
        left = triangles[~mine[triangles[:, 0]]]
        accessor = self.glb.json["accessors"][primitive["indices"]]
        if len(left) == 0:
            mesh = self.glb.json["meshes"][self.glb.json["nodes"][self.places[name][0]]["mesh"]]
            if len(mesh["primitives"]) == 1:
                self.troubles.append(f"{name} {material} {box}: nothing would be left of the mesh")
            else:
                mesh["primitives"].remove(primitive)
            return
        accessor["count"] = left.size
        self.glb.write(primitive["indices"], left.reshape(-1, 1))

    def change(self, name, material, box, count, way):
        """`way` (4x4, in the world) is done to the pieces."""
        primitive, place, points, _, mine = self.find(name, material, box, count)
        whole = np.linalg.inv(place) @ way @ place
        points[mine] = points[mine] @ whole[:3, :3].T + whole[:3, 3]
        self.glb.write(primitive["attributes"]["POSITION"], points)
        turned = np.linalg.inv(whole[:3, :3]).T
        if not np.allclose(turned, np.eye(3)):
            normals = self.glb.read(primitive["attributes"]["NORMAL"]).astype(float)
            normals[mine] = normals[mine] @ turned.T
            normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-9)
            self.glb.write(primitive["attributes"]["NORMAL"], normals)

    def move(self, name, material, box, by, count=1):
        way = np.eye(4)
        way[:3, 3] = by
        self.change(name, material, box, count, way)

    def stretch(self, name, material, box, low, high, count=1):
        """The pieces, all together, fill this box afterwards (None: as it was)."""
        _, place, points, _, mine = self.find(name, material, box, count)
        there = (points @ place[:3, :3].T + place[:3, 3])[mine]
        if not len(there):
            return
        was_low, was_high = there.min(0), there.max(0)
        low = np.array([was_low[i] if v is None else v for i, v in enumerate(low)], float)
        high = np.array([was_high[i] if v is None else v for i, v in enumerate(high)], float)
        grown = np.where(was_high - was_low > 1e-6, (high - low) / np.maximum(was_high - was_low, 1e-6), 1.0)
        way = np.diag(np.r_[grown, 1.0])
        way[:3, 3] = low - was_low * grown
        self.change(name, material, box, count, way)

    def turn(self, name, material, box, about, axis, degrees, count=1, by=(0, 0, 0)):
        axis = np.array(axis, float) / np.linalg.norm(axis)
        a = np.radians(degrees)
        k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
        way = np.eye(4)
        way[:3, :3] = np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k
        way[:3, 3] = np.array(about, float) - way[:3, :3] @ np.array(about, float) + np.array(by, float)
        self.change(name, material, box, count, way)

    def sink(self, name, box, floor, over=0.0):
        """Ground that comes up through a floor (x0, z0, x1, z1 and how high the floor lies) goes under it; round the building it comes no higher than
        the floor. `over`: a layer that is drawn on the ground stays so much over it."""
        number, place = self.places[name]
        back, turned = np.linalg.inv(place[:3, :3]), place[:3, :3].T
        for primitive in self.glb.json["meshes"][self.glb.json["nodes"][number]["mesh"]]["primitives"]:
            points = self.glb.read(primitive["attributes"]["POSITION"]).astype(float)
            there = points @ turned + place[:3, 3]
            out = np.maximum(np.maximum(box[0] - there[:, 0], there[:, 0] - box[2]), np.maximum(box[1] - there[:, 2], there[:, 2] - box[3]))
            most = np.where(out < 0, floor - 0.06, np.where(out < ROUND, floor - 0.03, np.inf)) + over
            lower = np.minimum(there[:, 1], most) - there[:, 1]
            if lower.min() < 0:
                self.glb.write(primitive["attributes"]["POSITION"], points + np.outer(lower, [0, 1, 0]) @ back.T)

    def leaf(self, name, material, latch, top, hinge):
        """A door that is too small for its frame (its own space: the hinge at 0, the latch at +X): so much wider at the latch and higher, and a thin
        fillet before the slit at the hinge, which stays clear of the frame however the door stands."""
        primitive, place, points, _ = self.load(name, material)
        low, high = points.min(0), points.max(0)
        points[points[:, 0] > high[0] - 0.002, 0] += latch
        points[points[:, 1] > high[1] - 0.002, 1] += top
        self.glb.write(primitive["attributes"]["POSITION"], points)
        if hinge > 0:
            to = lambda x, y, z: (place @ np.array([x, y, z, 1.0]))[:3]
            thick = 0.016
            centre = (low[2] + high[2]) / 2
            here, self_place = self.places[name]
            self.places[name] = (here, np.eye(4))
            self.box(name, material, (low[0] - hinge, low[1], centre - thick / 2), (low[0] + 0.004, high[1] + top, centre + thick / 2), None)
            self.places[name] = (here, self_place)

    def backs(self, name, material, box, count=1):
        """Pieces that were seen from one side only get their back."""
        primitive, place, points, triangles, mine = self.find(name, material, box, count)
        self._turn_over(name, material, primitive, place, points, triangles[mine[triangles[:, 0]]])

    def face_backs(self, name, material, box, count=1):
        """The same for single triangles of a bigger piece (the gable of a house is one with its walls): those whose own middle lies in the box."""
        primitive, place, points, triangles = self.load(name, material)
        corners = (points @ place[:3, :3].T + place[:3, 3])[triangles]
        middle = (corners.min(1) + corners.max(1)) / 2
        chosen = triangles[((middle >= np.array(box[:3])) & (middle <= np.array(box[3:]))).all(1)]
        if len(chosen) != count:
            self.troubles.append(f"{name} {material} {box}: {len(chosen)} faces, not {count}")
            return
        self._turn_over(name, material, primitive, place, points, chosen)

    def _turn_over(self, name, material, primitive, place, points, chosen):
        used, where = np.unique(chosen, return_inverse=True)
        there = points[used] @ place[:3, :3].T + place[:3, 3]
        normals = self.glb.read(primitive["attributes"]["NORMAL"]).astype(float)[used] @ np.linalg.inv(place[:3, :3])
        uvs = self.glb.read(primitive["attributes"]["TEXCOORD_0"]).astype(float)[used]
        self.add(name, material, there, -normals, uvs, where.reshape(-1, 3)[:, [0, 2, 1]])

    def settle(self, file):
        """What settle.py found: pieces set down on the next thing, and rods."""
        said = json.load(open(file))
        full = {name.split("-")[0]: name for name in self.places}
        by, missed = {}, []
        for name, material, *numbers in said["moved"]:
            if name not in full:
                # It lies in the other file (the gore is a file of its own).
                continue
            by.setdefault((full[name], material), {})[tuple(numbers[:3])] = numbers[3:]
        for (name, material), moves in by.items():
            primitive, place, points, triangles = self.load(name, material)
            there = points @ place[:3, :3].T + place[:3, 3]
            which = pieces(points, triangles)
            order = np.argsort(which, kind="stable")
            islands = np.split(order, np.flatnonzero(np.diff(which[order])) + 1)
            middles = np.array([(there[i].min(0) + there[i].max(0)) / 2 for i in islands])
            back = np.linalg.inv(place[:3, :3])
            for middle, way in moves.items():
                near = np.flatnonzero(np.abs(middles - middle).max(1) < 0.0021)
                if not len(near):
                    missed.append(f"{name} {material} {middle}")
                for n in near:
                    points[islands[n]] += back @ np.array(way)
            self.glb.write(primitive["attributes"]["POSITION"], points)
        # A piece or two may be cut otherwise in the game than in the file; more of them, and the list is of another farm.
        print(len(missed), "pieces not found to be set down:", missed[:3])
        if len(missed) > 20:
            self.troubles.append("settle.py has to be run again")
        for name, material, *numbers in said["rods"]:
            if name in full:
                self.rod(full[name], material, numbers[:3], numbers[3:], said["thick"], 5)

    def shift_node(self, name, by, degrees=0.0):
        """A whole node with what hangs under it; `degrees` about its own upright."""
        number, _ = self.places[name]
        node = self.glb.json["nodes"][number]
        node["translation"] = (np.array(node.get("translation", [0, 0, 0]), float) + by).tolist()
        if degrees:
            x, y, z, w = node.get("rotation", [0, 0, 0, 1])
            s, c = np.sin(np.radians(degrees) / 2), np.cos(np.radians(degrees) / 2)
            node["rotation"] = [x * c - z * s, y * c + w * s, z * c + x * s, w * c - y * s]
        self._count_again()

    def solids(self, like, name, boxes):
        """Unseen blocks that stop whoever walks, in a node of their own beside `like` (one of his -colonly nodes)."""
        number, place = self.places[like]
        was = self.glb.json["meshes"][self.glb.json["nodes"][number]["mesh"]]["primitives"][0]
        corners, triangles = [], []
        for box in boxes:
            low, high = np.array(box[:3]), np.array(box[3:])
            start = len(corners)
            corners += [np.where([i & 1, i & 2, i & 4], high, low) for i in range(8)]
            triangles += [[start + i for i in face] for face in (
                (0, 2, 1), (1, 2, 3), (4, 5, 6), (5, 7, 6), (0, 1, 4), (1, 5, 4), (2, 6, 3), (3, 6, 7), (0, 4, 2), (2, 4, 6), (1, 3, 5), (3, 7, 5))]
        points = (np.array(corners) - place[:3, 3]) @ np.linalg.inv(place[:3, :3]).T
        made = {"attributes": {"POSITION": self.glb.append(was["attributes"]["POSITION"], points)}, "indices": self.glb.append(was["indices"], np.array(triangles).reshape(-1, 1))}
        self.glb.json["meshes"].append({"name": name, "primitives": [made]})
        node = {**{k: v for k, v in self.glb.json["nodes"][number].items() if k in ("translation", "rotation", "scale")}, "name": name, "mesh": len(self.glb.json["meshes"]) - 1}
        self.glb.json["nodes"].append(node)
        home = [n for n in self.glb.json["nodes"] if number in n.get("children", [])]
        (home[0]["children"] if home else self.glb.json["scenes"][0]["nodes"]).append(len(self.glb.json["nodes"]) - 1)

    def rename(self, name, to):
        self.glb.node(name)["name"] = to
        self.places[to] = self.places.pop(name)

    def add(self, name, material, points, normals, uvs, triangles):
        """New corners and triangles (the world's) into a primitive that is there."""
        primitive, place, old, old_triangles = self.load(name, material)
        back = np.linalg.inv(place)
        new = points @ back[:3, :3].T + back[:3, 3]
        turned = normals @ place[:3, :3]
        turned /= np.linalg.norm(turned, axis=1, keepdims=True)
        # A copy of its own of every list: another mesh may use the same.
        for key, more in (("POSITION", new), ("NORMAL", turned), ("TEXCOORD_0", uvs)):
            if key in primitive["attributes"]:
                had = self.glb.read(primitive["attributes"][key])
                primitive["attributes"][key] = self.glb.append(primitive["attributes"][key], np.vstack([had, more]))
        for key in set(primitive["attributes"]) - {"POSITION", "NORMAL", "TEXCOORD_0"}:
            had = self.glb.read(primitive["attributes"][key])
            primitive["attributes"][key] = self.glb.append(primitive["attributes"][key], np.vstack([had, np.repeat(had[:1], len(new), 0)]))
        whole = np.vstack([old_triangles, triangles + len(old)])
        if len(old) + len(new) > 65535 and self.glb.json["accessors"][primitive["indices"]]["componentType"] == 5123:
            self.glb.json["accessors"][primitive["indices"]] = dict(self.glb.json["accessors"][primitive["indices"]])
            made = self.glb.append(primitive["attributes"]["POSITION"], np.zeros((1, 3)))
            self.glb.json["accessors"][made].update(componentType=5125, type="SCALAR")
            for key in ("min", "max"):
                self.glb.json["accessors"][made].pop(key, None)
            primitive["indices"] = self.glb.append(made, whole.reshape(-1, 1))
        else:
            primitive["indices"] = self.glb.append(primitive["indices"], whole.reshape(-1, 1))

    def box(self, name, material, low, high, metres=None, turn=None):
        """A board or a block. `metres`: so much of the world one picture of the material covers (None: as with its other pieces). `turn`: (point, axis, degrees)."""
        if metres is None:
            primitive, place, old, old_triangles = self.load(name, material)
            old_uvs = self.glb.read(primitive["attributes"]["TEXCOORD_0"]).astype(float)
            side = np.linalg.norm((old[old_triangles[:, 1]] - old[old_triangles[:, 0]]) @ place[:3, :3].T, axis=1)
            metres = float(np.median(side / np.maximum(np.linalg.norm(old_uvs[old_triangles[:, 1]] - old_uvs[old_triangles[:, 0]], axis=1), 1e-6)))
        low, high = np.array(low, float), np.array(high, float)
        points, normals, uvs, triangles = [], [], [], []
        for axis in range(3):
            a, b = [i for i in range(3) if i != axis]
            # The long way of the board is along the picture.
            if (high - low)[a] < (high - low)[b]:
                a, b = b, a
            for side in (0, 1):
                n = np.zeros(3)
                n[axis] = 1 if side else -1
                face = []
                for u, v in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    p = np.zeros(3)
                    p[axis] = (low, high)[side][axis]
                    p[a], p[b] = (low, high)[u][a], (low, high)[v][b]
                    face.append(p)
                    uvs.append([(p[a] - low[a]) / metres, (p[b] - low[b]) / metres])
                order = [0, 1, 2, 0, 2, 3]
                if np.dot(np.cross(face[1] - face[0], face[2] - face[0]), n) < 0:
                    order = [0, 2, 1, 0, 3, 2]
                triangles += [[len(points) + order[i], len(points) + order[i + 1], len(points) + order[i + 2]] for i in (0, 3)]
                points += face
                normals += [n] * 4
        self._add_turned(name, material, points, normals, uvs, triangles, turn)

    def grow(self, name, material, box, share, count=None):
        """Pieces get so much wider about their own middle (not higher)."""
        primitive, place, points, triangles, mine = self.find(name, material, box, count)
        which = pieces(points, triangles)
        there = points @ place[:3, :3].T + place[:3, 3]
        for island in np.unique(which[mine]):
            k = which == island
            middle = (there[k].min(0) + there[k].max(0)) / 2
            there[k] = middle + (there[k] - middle) * [share, 1.0, share]
        points[mine] = (there[mine] - place[:3, 3]) @ np.linalg.inv(place[:3, :3]).T
        self.glb.write(primitive["attributes"]["POSITION"], points)

    def rod(self, name, material, start, end, radius, sides=6, metres=0.5):
        """A pipe, a wire or a leg from point to point, with its ends shut."""
        start, end = np.array(start, float), np.array(end, float)
        along = (end - start) / np.linalg.norm(end - start)
        side = np.cross(along, [0, 1, 0] if abs(along[1]) < 0.9 else [1, 0, 0])
        side /= np.linalg.norm(side)
        other = np.cross(along, side)
        points, normals, uvs, triangles = [], [], [], []
        for i in range(sides + 1):
            angle = 2 * np.pi * i / sides
            out = np.cos(angle) * side + np.sin(angle) * other
            for end_number, at in enumerate((start, end)):
                points.append(at + out * radius)
                normals.append(out)
                uvs.append([i / sides * 2 * np.pi * radius / metres, end_number * np.linalg.norm(end - start) / metres])
        for i in range(sides):
            a = i * 2
            triangles += [[a, a + 2, a + 1], [a + 1, a + 2, a + 3]]
        for end_number, at in enumerate((start, end)):
            first = len(points)
            for i in range(sides):
                points.append(points[i * 2 + end_number])
                normals.append(along * (1 if end_number else -1))
                uvs.append([0.0, 0.0])
            for i in range(1, sides - 1):
                triangles.append([first, first + i, first + i + 1] if end_number else [first, first + i + 1, first + i])
        t = np.array(triangles)
        p = np.array(points)
        n = np.array(normals)
        wrong = np.einsum("ij,ij->i", np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), n[t].mean(1)) < 0
        t[wrong] = t[wrong][:, [0, 2, 1]]
        self._add_turned(name, material, p, n, uvs, t, None)

    def _add_turned(self, name, material, points, normals, uvs, triangles, turn):
        p, n = np.array(points, float), np.array(normals, float)
        if turn is not None:
            about, axis, degrees = np.array(turn[0], float), np.array(turn[1], float), np.radians(turn[2])
            axis /= np.linalg.norm(axis)
            k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
            r = np.eye(3) + np.sin(degrees) * k + (1 - np.cos(degrees)) * k @ k
            p, n = (p - about) @ r.T + about, n @ r.T
        self.add(name, material, p, n, np.array(uvs, float), np.array(triangles, int))


def main():
    source, target = sys.argv[1:3]
    mender = Mender(Glb(source))
    mends = GORE if "gore" in target else MENDS
    for what, *how in mends:
        try:
            options = how.pop() if how and isinstance(how[-1], dict) else {}
            getattr(mender, what)(*how, **options)
        except (KeyError, ValueError) as trouble:
            mender.troubles.append(f"{what} {how[:3]}: {trouble}")
    if mender.troubles:
        sys.exit("Not written:\n  " + "\n  ".join(mender.troubles))
    mender.glb.save(target)
    print(f"{len(mends)} mends, {target}")


if __name__ == "__main__":
    main()
