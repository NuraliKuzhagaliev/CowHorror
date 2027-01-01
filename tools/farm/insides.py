"""What makes the furniture of the farm worth opening (docs/FARM_MENDS.md): a chest without the second lid the artist left under the first, new pieces
that open where he drew a solid block, the dark inside of every one of them, and the finds that lie there (farm_finds.py draws them).
mend_farm.py does it with the list in farm_mends.py. A piece of furniture has its own space, as his have: x along the front from its left end, y up,
z 0 at the front and less towards the back."""
import numpy as np

import farm_finds

# The light that is left (a share, as the corners are painted with) at the mouth of a piece and in its furthest corner.
MOUTH, DEEP = 0.82, 0.2
# A board of his is so thick; his lids as well.
BOARD, LID = 0.02, 0.05


def frame(origin, yaw):
    """The space of a piece whose front left foot stands there and whose front looks along +Z, turned so many degrees about the upright."""
    a = np.radians(yaw)
    made = np.eye(4)
    made[:3, :3] = [[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]
    made[:3, 3] = origin
    return made


def block(low, high, metres):
    """Corners, normals, picture places and triangles of a board; `metres` of the world to one picture, the long way along it."""
    low, high = np.array(low, float), np.array(high, float)
    points, normals, uvs, triangles = [], [], [], []
    for axis in range(3):
        a, b = [i for i in range(3) if i != axis]
        if (high - low)[a] < (high - low)[b]:
            a, b = b, a
        for side in (0, 1):
            normal = np.zeros(3)
            normal[axis] = 1 if side else -1
            face = np.empty((4, 3))
            face[:, axis] = (low, high)[side][axis]
            face[:, a] = [low[a], high[a], high[a], low[a]]
            face[:, b] = [low[b], low[b], high[b], high[b]]
            uvs += [[(p[a] - low[a]) / metres, (p[b] - low[b]) / metres] for p in face]
            order = [0, 1, 2, 0, 2, 3] if np.dot(np.cross(face[1] - face[0], face[2] - face[0]), normal) > 0 else [0, 2, 1, 0, 3, 2]
            first = len(points)
            triangles += [[first + i for i in order[:3]], [first + i for i in order[3:]]]
            points += list(face)
            normals += [normal] * 4
    return np.array(points), np.array(normals), np.array(uvs), np.array(triangles)


def joined(pieces):
    """Several (points, normals, uvs, triangles) as one."""
    first, triangles = 0, []
    for points, _, _, t in pieces:
        triangles.append(t + first)
        first += len(points)
    return (*[np.vstack([p[i] for p in pieces]) for i in range(3)], np.vstack(triangles))


class Insides:
    """What `Mender` can do with the inside of a piece."""

    def metres_of(self, name, material):
        """So much of the world one picture of this material covers on this mesh."""
        primitive, place, points, triangles = self.load(name, material)
        uvs = self.glb.read(primitive["attributes"]["TEXCOORD_0"]).astype(float)
        side = np.linalg.norm((points[triangles[:, 1]] - points[triangles[:, 0]]) @ place[:3, :3].T, axis=1)
        return float(np.median(side / np.maximum(np.linalg.norm(uvs[triangles[:, 1]] - uvs[triangles[:, 0]], axis=1), 1e-6)))

    def material(self, called):
        for number, material in enumerate(self.glb.json["materials"]):
            if material["name"] in (called, "mat_" + called):
                return number
        raise KeyError(f"no material {called}")

    def leaf_node(self, part):
        """The whole name of a door, drawer or lid by its id ("house_hall_a2")."""
        found = [n for n in self.places if n.startswith("open_") and "_".join(n.replace("-col", "").split("_")[2:-1]) == part]
        if len(found) != 1:
            raise KeyError(f"{len(found)} pieces called {part}")
        return found[0]

    def new_node(self, name, place, surfaces, parent=None):
        """A mesh of its own at `place` (4x4; in the parent's space when there is one). `surfaces`: material -> (points, normals, uvs, triangles, colours)."""
        primitives = []
        for material, surface in surfaces.items():
            primitives.append(self._primitive(material, surface))
        self.glb.json["meshes"].append({"name": name.replace("-col", ""), "primitives": primitives})
        node = {"name": name, "mesh": len(self.glb.json["meshes"]) - 1, **_set_down(place)}
        self._hang(node, parent)

    def _primitive(self, material, surface):
        points, normals, uvs, triangles, colours = surface
        return {
            "attributes": {
                "POSITION": self.glb.store(points, "VEC3", 5126, 34962, True), "NORMAL": self.glb.store(normals, "VEC3", 5126, 34962),
                "TEXCOORD_0": self.glb.store(uvs, "VEC2", 5126, 34962), "COLOR_0": self.glb.store(colours, "VEC4", 5121, 34962),
            },
            "indices": self.glb.store(triangles.reshape(-1, 1), "SCALAR", 5123, 34963), "material": self.material(material),
        }

    def _hang(self, node, parent):
        nodes = self.glb.json["nodes"]
        nodes.append(node)
        number = len(nodes) - 1
        if parent is None:
            # Beside the artist's own furniture.
            beside = self.places["openable_house_trunk-col"][0]
            home = [n for n in nodes if beside in n.get("children", [])]
            above = home[0] if home else None
            (above.setdefault("children", []) if above is not None else self.glb.json["scenes"][0]["nodes"]).append(number)
        else:
            nodes[self.places[parent][0]].setdefault("children", []).append(number)
        self._count_again()

    def mark_at(self, name, place):
        """A bare mark (`loot_...`) where something can be stowed: (where, degrees about the upright)."""
        self._hang({"name": name, **_set_down(frame(*place))}, None)

    # ---- the chests ------------------------------------------------------------------------------------------------------

    def mouth(self, name, material):
        """The second lid goes: a chest of his was shut under its lid by a board. Its walls get a rim of the same wood up to where that lay."""
        primitive, _, points, triangles = self.load(name, material)
        low, high = points.min(0), points.max(0)
        corners = points[triangles]
        top = (corners[:, :, 1] > high[1] - 0.031).all(1)
        seen = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])[top, 1].clip(0).sum() / 2
        if seen < 0.6 * (high - low)[0] * (high - low)[2]:
            self.troubles.append(f"{name}: no second lid")
            return
        # A list of its own: his chests are alike and share one.
        primitive["indices"] = self.glb.append(primitive["indices"], triangles[~top].reshape(-1, 1))
        metres = self.metres_of(name, material)
        h, wide, deep = high[1], high[0], low[2]
        rim = [((0, h - 0.05, -BOARD), (wide, h, 0)), ((0, h - 0.031, deep), (BOARD, h, -BOARD)), ((wide - BOARD, h - 0.031, deep), (wide, h, -BOARD)),
               ((BOARD, h - 0.031, deep), (wide - BOARD, h, deep + BOARD))]
        place = self.places[name][1]
        for bottom, top_corner in rim:
            p, n, uv, t = block(bottom, top_corner, metres)
            self.add(name, material, p @ place[:3, :3].T + place[:3, 3], n @ np.linalg.inv(place[:3, :3]), uv, t)

    def chest(self, called, material, origin, yaw, size, like, lid=None, degrees=75):
        """A chest or a crate in the place of a solid block (`drop` that one before). `size`: wide, high with its lid, deep. `like`: (mesh, material)
        whose picture is as big. `lid`: of another material."""
        wide, high, deep = size
        h, back = high - LID, -deep
        metres = self.metres_of(*like)
        walls = [((0, 0, -BOARD), (wide, h, 0)), ((0, 0, back), (BOARD, h, -BOARD)), ((wide - BOARD, 0, back), (wide, h, -BOARD)),
                 ((BOARD, 0, back), (wide - BOARD, h, back + BOARD)), ((BOARD, 0.005, back + BOARD), (wide - BOARD, 0.03, -BOARD)),
                 ((BOARD, h - BOARD, back + BOARD), (wide - BOARD, h - 0.002, back + LID))]
        place = frame(origin, yaw)
        self._piece(f"openable_{called}-col", place, {material: [block(*wall, metres) for wall in walls]})
        # A lid that stands up leans back over its hinge: that is as far off the wall as the lid is thick.
        hinge = place @ frame((0, h, back + LID), 0)
        top = [block((-0.008, 0, 0), (wide + 0.008, LID, deep - LID + 0.012), metres)]
        handle = [block((wide / 2 - 0.07, 0.018, deep - LID + 0.012), (wide / 2 + 0.07, 0.034, deep - LID + 0.034), 0.3)]
        self._piece(f"open_lid_{called}_a_n{degrees}-col", hinge, {lid or material: top, "fh_iron.001": handle})

    def cooker(self, called, material, origin, yaw, size, like):
        """A stove with an oven: a block with a hole in its front, a grate in it, and a door that comes down."""
        wide, high, deep = size
        metres = self.metres_of(*like)
        side, low, top = 0.055, 0.2, 0.66
        body = [((0, 0, -deep), (side, high, 0)), ((wide - side, 0, -deep), (wide, high, 0)), ((side, 0, -deep), (wide - side, low, 0)),
                ((side, top, -deep), (wide - side, high, 0)), ((side, low, -deep), (wide - side, top, -deep + 0.03))]
        grate = [((side + 0.03 + i * 0.053, 0.37, -deep + 0.04), (side + 0.038 + i * 0.053, 0.378, -0.03)) for i in range(9)]
        grate += [((side, 0.372, z), (wide - side, 0.38, z + 0.01)) for z in (-deep + 0.05, -0.05)]
        place = frame(origin, yaw)
        self._piece(f"openable_{called}-col", place, {material: [block(*b, metres) for b in body], "fh_iron.001": [block(*b, 0.3) for b in grate]})
        door = [block((0, 0, 0.001), (wide - 2 * side + 0.02, top - low + 0.01, 0.026), metres)]
        handle = [block((0.09, top - low - 0.05, 0.05), (wide - 2 * side - 0.07, top - low - 0.03, 0.066), 0.3)]
        handle += [block((x, top - low - 0.05, 0.026), (x + 0.015, top - low - 0.03, 0.05), 0.3) for x in (0.1, wide - 2 * side - 0.095)]
        self._piece(f"open_lid_{called}_a_p84-col", place @ frame((side - 0.01, low - 0.005, 0), 0), {material: door, "fh_iron.001": handle})

    def wall_box(self, called, material, origin, yaw, size, like):
        """A flat cupboard on a wall with one door, hinged on its left, and no handle: nobody is meant to open it. `origin`: its lower left front corner."""
        wide, high, deep = size
        metres = self.metres_of(*like)
        walls = [((0, 0, -deep), (BOARD, high, 0)), ((wide - BOARD, 0, -deep), (wide, high, 0)), ((BOARD, 0, -deep), (wide - BOARD, BOARD, 0)),
                 ((BOARD, high - BOARD, -deep), (wide - BOARD, high, 0)), ((BOARD, BOARD, -deep), (wide - BOARD, high - BOARD, -deep + 0.01))]
        place = frame(origin, yaw)
        self._piece(f"openable_{called}-col", place, {material: [block(*wall, metres) for wall in walls]})
        door = [block((0, 0, 0.002), (wide, high, 0.024), metres)]
        # Two hinges and the plate of a lock with no hole in it.
        iron = [block((0.02, y, 0.024), (0.15, y + 0.03, 0.03), 0.3) for y in (0.08, high - 0.11)]
        iron.append(block((wide - 0.09, high / 2 - 0.05, 0.024), (wide - 0.03, high / 2 + 0.05, 0.032), 0.3))
        self._piece(f"open_door_{called}_a_n98-col", place, {material: door, "fh_iron.001": iron})

    def husk(self, called, material, origin, yaw, size, like, shelves):
        """An old fridge that has lost its door: hollow, with its shelves."""
        wide, high, deep = size
        metres = self.metres_of(*like)
        thick, back = 0.045, -min(deep, 0.66)
        boards = [((0, 0, -deep), (thick, high, 0)), ((wide - thick, 0, -deep), (wide, high, 0)), ((thick, 0, -deep), (wide - thick, 0.09, 0)),
                  ((thick, high - thick, -deep), (wide - thick, high, 0)), ((thick, 0.09, -deep), (wide - thick, high - thick, back))]
        boards += [((thick, y, back), (wide - thick, y + 0.012, -0.06)) for y in shelves]
        self._piece(f"{called}-col", frame(origin, yaw), {material: [block(*b, metres) for b in boards]})

    def _piece(self, name, place, boards):
        surfaces = {}
        for material, pieces in boards.items():
            p, n, uv, t = joined(pieces)
            surfaces[material] = (p, n, uv, t, np.ones((len(p), 4)))
        self.new_node(name, place, surfaces)

    # ---- the dark in them ------------------------------------------------------------------------------------------------

    def shade(self, name, opens="front"):
        """The corners of a piece that look into it are painted darker, the darker the further they lie from its mouth ("front", "top" or "drawer")."""
        number, _ = self.places[name]
        primitives = self.glb.json["meshes"][self.glb.json["nodes"][number]["mesh"]]["primitives"]
        whole = np.vstack([self.glb.read(p["attributes"]["POSITION"]) for p in primitives]).astype(float)
        # A drawer: its front board is no wall of the box behind it.
        low, high = whole.min(0), whole.max(0)
        if opens == "drawer":
            high[2] = 0.0
        for primitive in primitives:
            points = self.glb.read(primitive["attributes"]["POSITION"]).astype(float)
            normals = self.glb.read(primitive["attributes"]["NORMAL"]).astype(float)
            # The way a corner looks is free for a hand's breadth inside the piece.
            ahead = points + normals * 0.06
            inner = ((ahead > low + 0.004) & (ahead < high - 0.004)).all(1)
            if opens == "front":
                inner &= ~((normals[:, 2] > 0.5) & (points[:, 2] > -0.05))
                deep = -points[:, 2] / max(-low[2], 1e-6)
            else:
                inner &= ~((normals[:, 1] > 0.5) & (points[:, 1] > high[1] - 0.05))
                deep = (high[1] - points[:, 1]) / (high[1] - low[1])
            darkest = 0.42 if opens == "drawer" else DEEP
            colours = np.ones((len(points), 4))
            colours[:, :3] = np.where(inner, MOUTH + (darkest - MOUTH) * np.clip(deep, 0, 1) ** 0.7, 1.0)[:, None]
            primitive["attributes"]["COLOR_0"] = self.glb.store(colours, "VEC4", 5121, 34962)

    def dark_inside(self):
        """Every piece that opens, his and ours."""
        chests = {name for name in self.places if name.startswith("openable_") and any(
            lid.startswith("open_lid_" + name[9:].replace("-col", "")) and "_n" in lid for lid in self.places)}
        for name in list(self.places):
            if name.startswith("openable_"):
                self.shade(name, "top" if name in chests else "front")
            elif name.startswith("open_drawer_"):
                self.shade(name, "drawer")

    def fill(self, where, paint, size, top, tint):
        """A deep chest is half full of something (old hay, ice), uneven on top: a torch held at its rim never reaches the bottom of it, and what
        lies there has to be seen. `size`: its wide and deep; `paint`, `tint`: as `farm_finds.Pile` takes them. After `dark_inside`."""
        (wide, deep), across, back = size, 7, 4
        lot = np.random.default_rng(len(where))
        high = top + lot.uniform(-0.014, 0.0, (across + 1, back + 1))
        at = [[(BOARD + (wide - 2 * BOARD) * i / across, high[i, k], -BOARD - (deep - 2 * BOARD) * k / back) for k in range(back + 1)] for i in range(across + 1)]
        pile = farm_finds.Pile()
        pile.faces([[at[i][k], at[i + 1][k], at[i + 1][k + 1], at[i][k + 1]] for i in range(across) for k in range(back)], paint, tint=tint)
        mesh = self.glb.json["meshes"][self.glb.json["nodes"][self.places[f"openable_{where}-col"][0]]["mesh"]]
        mesh["primitives"] += [self._primitive(material, surface) for material, surface in pile.surfaces().items()]

    # ---- the finds -------------------------------------------------------------------------------------------------------

    def find_in(self, where, word, at, yaw=0.0):
        """Lays what farm_finds.py calls `word` into a piece of furniture (a body "house_trunk") or a drawer ("house_hall_a2"), its own space."""
        pile = farm_finds.Pile()
        getattr(farm_finds, word)(pile)
        body = f"openable_{where}-col"
        inside = frame(at, yaw)
        if body in self.places:
            self.new_node(f"find_{where}_{word}", self.places[body][1] @ inside, pile.surfaces())
        else:
            self.new_node(f"find_{where}_{word}", inside, pile.surfaces(), self.leaf_node(where))


def _set_down(place):
    """A 4x4 as glTF says it: where, and how turned (about the upright only, as the furniture stands)."""
    yaw = np.arctan2(place[0, 2], place[2, 2])
    return {"translation": [float(v) for v in place[:3, 3]], "rotation": [0.0, float(np.sin(yaw / 2)), 0.0, float(np.cos(yaw / 2))]}
