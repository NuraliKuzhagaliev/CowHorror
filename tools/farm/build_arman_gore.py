"""Arman's wounds: our own low-poly gore laid on his model (char_p5) for the body in the farm's barn.

Each piece is fitted to the skin of char_p5 in its rest pose by casting rays at the imported model, and is exported in
the model's own space; the game hangs each piece on its bone (ArmanRemains.PIECES). Vertex colours, one material, flat.

    blender -b --factory-startup -P tools/farm/build_arman_gore.py -- [out_dir]

Pieces (bone): Face (head): the left half of the face torn off to the skull, teeth bared, the eye out of its socket and
hanging on its nerve. Chest (chest): the jacket and skin torn open, broken ribs over the dark cavity. Belly (spine): the
belly opened, the guts spilling over his left side onto the floor. Shin (shin.R): the jeans and the shin torn open to the
bone. Stump (shoulder.L): the shoulder where the arm was torn off, the end of the bone sticking out.

Blender axes: the model faces -Y, its left is +X. Lying on his back in the game, the floor is the plane Y = FLOOR.
"""

import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else "assets/models/characters/p5"
SOURCE = os.path.abspath("assets/models/characters/p5/char_p5.glb")
NAME = "arman_gore"
FLOOR = 0.115

# Colours (sRGB 0-255).
MEAT = (120, 14, 12)
MEAT_DARK = (70, 6, 6)
CAVITY = (26, 3, 3)
BLOOD = (140, 6, 6)
FLESH = (150, 62, 54)
FAT = (196, 160, 92)
BONE = (214, 200, 160)
BONE_DIRTY = (170, 150, 110)
TOOTH = (222, 212, 170)
GUT = (138, 56, 60)
GUT_DARK = (94, 32, 38)
EYE_WHITE = (226, 216, 196)
IRIS = (70, 92, 60)
JACKET = (206, 152, 24)
DENIM = (52, 70, 112)

random.seed(NAME)
parts = {}


def linear(value):
    value /= 255.0
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def meat(u, v, seed=0):
    """Raw muscle: dark and lighter red in no pattern, now and then a bit of fat or fresh blood."""
    rng = random.Random(hash((round(u, 4), round(v, 4), seed)))
    roll = rng.random()
    if roll < 0.04:
        return FAT
    if roll < 0.18:
        return BLOOD
    return mix(MEAT, MEAT_DARK, rng.random())


def smooth(points, steps=3):
    """Catmull-Rom through the points: a soft curve instead of straight rods."""
    if len(points) < 3:
        return points
    padded = [points[0]] + list(points) + [points[-1]]
    curve = []
    for i in range(1, len(padded) - 2):
        p0, p1, p2, p3 = padded[i - 1], padded[i], padded[i + 1], padded[i + 2]
        for k in range(steps):
            t = k / steps
            curve.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                                + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    curve.append(points[-1])
    return curve


# ---- the model to fit to --------------------------------------------------------------------------------------------

def load_body():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SOURCE)
    for obj in bpy.data.objects:
        if obj.type == "ARMATURE":
            obj.data.pose_position = "REST"
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    for obj in bpy.data.objects:
        if obj.type == "MESH" and obj.name.startswith("p5_"):
            evaluated = obj.evaluated_get(depsgraph)
            mesh = evaluated.to_mesh()
            mesh.transform(obj.matrix_world)
            bm.from_mesh(mesh)
            evaluated.to_mesh_clear()
    tree = BVHTree.FromBMesh(bm)
    bm.free()
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    return tree


TREE = load_body()


def skin(origin, direction):
    """The first point of the skin along the ray, and its normal (pointing out, towards the ray's start)."""
    direction = Vector(direction).normalized()
    hit, normal, _index, _distance = TREE.ray_cast(Vector(origin), direction)
    if hit is None:
        return None, None
    if normal.dot(direction) > 0:
        normal = -normal
    return hit, normal


# ---- geometry helpers ------------------------------------------------------------------------------------------------

class Piece:
    """One bmesh per piece, every face with its own colour."""

    def __init__(self, name):
        self.bm = bmesh.new()
        self.colour = self.bm.faces.layers.int.new("rgb")
        parts[name] = self

    def face(self, verts, colour, shade=0.08):
        try:
            made = self.bm.faces.new(verts)
        except ValueError:
            return None
        k = 1.0 + random.uniform(-shade, shade)
        r, g, b = (min(255, int(c * k)) for c in colour)
        made[self.colour] = (r << 16) | (g << 8) | b
        return made

    def tube(self, path, radius, colour, sides=5, end_radius=None, caps=True, colour_of=None):
        """A tube along the points of `path`; `radius` may be a function of t in 0..1."""
        rings = []
        count = len(path)
        for i, centre in enumerate(path):
            before = path[max(0, i - 1)]
            after = path[min(count - 1, i + 1)]
            forward = (after - before).normalized()
            side = forward.cross(Vector((0.0, 0.0, 1.0)))
            if side.length < 1e-3:
                side = forward.cross(Vector((1.0, 0.0, 0.0)))
            side.normalize()
            up = side.cross(forward).normalized()
            t = i / max(1, count - 1)
            r = radius(t) if callable(radius) else radius
            if end_radius is not None:
                r = r + (end_radius - r) * t
            ring = []
            for j in range(sides):
                angle = 2.0 * math.pi * j / sides + i * 0.6
                ring.append(self.bm.verts.new(centre + side * (r * math.cos(angle)) + up * (r * math.sin(angle))))
            rings.append(ring)
        for i, (a, b) in enumerate(zip(rings, rings[1:])):
            for j in range(sides):
                k = (j + 1) % sides
                c = colour_of(i / max(1, count - 2), j) if colour_of else colour
                self.face((a[j], a[k], b[k], b[j]), c)
        if caps:
            self.face(list(reversed(rings[0])), colour)
            self.face(rings[-1], colour)

    def blob(self, centre, size, colour, rings=4, sides=6):
        """A lumpy ellipsoid; returns its faces."""
        verts = []
        made = []
        top = self.bm.verts.new(centre + Vector((0, 0, size.z)))
        bottom = self.bm.verts.new(centre - Vector((0, 0, size.z)))
        for i in range(1, rings):
            phi = math.pi * i / rings
            ring = []
            for j in range(sides):
                theta = 2 * math.pi * j / sides
                wobble = 1.0 + random.uniform(-0.15, 0.15)
                ring.append(self.bm.verts.new(centre + Vector((
                    size.x * math.sin(phi) * math.cos(theta) * wobble,
                    size.y * math.sin(phi) * math.sin(theta) * wobble,
                    size.z * math.cos(phi)))))
            verts.append(ring)
        for j in range(sides):
            k = (j + 1) % sides
            made.append(self.face((top, verts[0][k], verts[0][j]), colour))
            made.append(self.face((bottom, verts[-1][j], verts[-1][k]), colour))
        for a, b in zip(verts, verts[1:]):
            for j in range(sides):
                k = (j + 1) % sides
                made.append(self.face((a[j], a[k], b[k], b[j]), colour))
        return [f for f in made if f is not None]

    def box(self, centre, size, axes, colour):
        """A box at `centre` along the three unit `axes` (x, y, z), `size` its full extents."""
        corners = []
        for dz in (-1, 1):
            for dy in (-1, 1):
                for dx in (-1, 1):
                    corners.append(self.bm.verts.new(centre + axes[0] * (dx * size[0] / 2)
                                                     + axes[1] * (dy * size[1] / 2) + axes[2] * (dz * size[2] / 2)))
        for quad in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            self.face([corners[i] for i in quad], colour)


def wound(piece, cols, rows, ray, mask, colour_of, lift_of):
    """A patch of skin laid over the body: grid points (u, v) in 0..1 are cast onto the skin by `ray(u, v)` ->
    (origin, direction). Cells whose middle has mask(u, v) > 0 are made; `lift_of(u, v, m)` raises a point off the skin,
    `colour_of(u, v, m)` paints a cell. Returns the grid of (point on skin, normal) for further details."""
    grid = {}
    for i in range(cols + 1):
        for j in range(rows + 1):
            u, v = i / cols, j / rows
            origin, direction = ray(u, v)
            hit, normal = skin(origin, direction)
            if hit is not None:
                grid[(i, j)] = (hit, normal)
    verts = {}

    def vert(i, j):
        if (i, j) not in verts:
            hit, normal = grid[(i, j)]
            u, v = i / cols, j / rows
            verts[(i, j)] = piece.bm.verts.new(hit + normal * lift_of(u, v, mask(u, v)))
        return verts[(i, j)]

    for i in range(cols):
        for j in range(rows):
            corners = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            if any(c not in grid for c in corners):
                continue
            u, v = (i + 0.5) / cols, (j + 0.5) / rows
            m = mask(u, v)
            if m <= 0.0:
                continue
            quad = [vert(*c) for c in corners]
            made = piece.face(quad, colour_of(u, v, m))
            if made is not None:
                hit_normal = sum((grid[c][1] for c in corners), Vector())
                if made.normal.dot(hit_normal) < 0:
                    made.normal_flip()
    return grid


def ragged(cx, cy, rx, ry, seed, jag=0.22, lobes=7):
    """A torn-edged ellipse in (u, v): > 0 inside, about 1 in the middle."""
    rng = random.Random(seed)
    phases = [rng.uniform(0, 2 * math.pi) for _ in range(3)]

    def mask(u, v):
        dx, dy = (u - cx) / rx, (v - cy) / ry
        angle = math.atan2(dy, dx)
        edge = 1.0 + jag * (0.6 * math.sin(lobes * angle + phases[0]) + 0.3 * math.sin(2.3 * lobes * angle + phases[1])
                            + 0.25 * math.sin(0.5 * lobes * angle + phases[2]))
        return 1.0 - math.hypot(dx, dy) / edge
    return mask


def lip(m, base=0.003, height=0.011, width=0.22):
    """Torn skin curls up at the edge of a wound."""
    if m <= 0.0:
        return base
    if m < width:
        return base + height * math.sin(math.pi * m / width)
    return base


def rim_or(m, colour, rim=FLESH, width=0.2):
    if m < width * 0.45:
        return rim
    if m < width:
        return mix(rim, BLOOD, 0.6)
    return colour


# ---- the face ---------------------------------------------------------------------------------------------------------
# Cylinder round the head's axis: u is the angle from the middle of the face (0) round to the left ear (1), v the height.

FACE_TURN = (math.radians(-6.0), math.radians(82.0))
FACE_HEIGHT = (1.545, 1.705)
HEAD_AXIS = Vector((0.0, 0.0, 0.0))
EYE_TURN = 0.26
EYE_HEIGHT = 0.56
MOUTH = (0.13, 0.27)


def face_ray(u, v):
    turn = FACE_TURN[0] + (FACE_TURN[1] - FACE_TURN[0]) * u
    z = FACE_HEIGHT[0] + (FACE_HEIGHT[1] - FACE_HEIGHT[0]) * v
    out = Vector((math.sin(turn), -math.cos(turn), 0.0))
    return Vector((0.0, -0.005, z)) + out * 0.4, -out


def face():
    piece = Piece("Face")
    torn = ragged(0.44, 0.47, 0.47, 0.5, 3, jag=0.2, lobes=6)

    def socket(u, v):
        return 1.0 - math.hypot((u - EYE_TURN) / 0.09, (v - EYE_HEIGHT) / 0.085)

    def skull(u, v):
        return 1.0 - math.hypot((u - 0.36) / 0.3, (v - 0.56) / 0.3)

    def zone(u, v):
        if socket(u, v) > 0.0:
            return "socket"
        if 0.02 < u < 0.13 and 0.36 < v < 0.5 - 0.6 * (u - 0.02):
            return "nose"
        if MOUTH[0] < v < MOUTH[1] and u < 0.4:
            return "mouth"
        if skull(u, v) > 0.0:
            return "bone"
        if v < MOUTH[0] and u < 0.45:
            return "jaw"
        return "meat"

    def colour(u, v, m):
        part = zone(u, v)
        if m < 0.08:
            return FLESH
        if m < 0.15:
            return BLOOD
        if part in ("socket", "mouth", "nose"):
            return CAVITY
        if part in ("bone", "jaw"):
            # Bone with shreds of meat stuck to it, darker towards its edge.
            if random.random() < 0.12:
                return MEAT_DARK
            return BONE if skull(u, v) > 0.35 or part == "jaw" else BONE_DIRTY
        return meat(u, v, 1)

    def lift(u, v, m):
        part = zone(u, v)
        base = 0.004
        if part in ("socket", "mouth", "nose"):
            base = 0.001
        elif part in ("bone", "jaw"):
            base = 0.008
        return lip(m, base, 0.008, 0.16)

    grid = wound(piece, 16, 14, face_ray, torn, colour, lift)

    def on_face(u, v, out):
        hit, normal = skin(*face_ray(u, v))
        return hit + normal * out, normal

    # Teeth bared: the gums and both rows of the left side, a few broken.
    for row, height in ((0, 0.235), (1, 0.165)):
        for k in range(6):
            u = 0.04 + k * 0.05
            if (row, k) in ((0, 3), (1, 1)):
                continue
            at, normal = on_face(u, height, 0.004)
            axis_x = Vector((0.0, 0.0, 1.0)).cross(normal).normalized()
            axis_z = normal.cross(axis_x).normalized()
            tall = 0.011 if k < 2 else 0.009
            piece.box(at + axis_z * (tall * 0.3 if row == 1 else -tall * 0.3), (0.0065, 0.006, tall),
                      (axis_x, normal, axis_z), TOOTH if k != 4 else BONE_DIRTY)
    # The eye out of its socket, hanging on its nerve down the cheek (towards the floor he lies on).
    socket_at, socket_normal = on_face(EYE_TURN, EYE_HEIGHT, 0.002)
    eye_at, eye_normal = on_face(EYE_TURN + 0.2, EYE_HEIGHT - 0.2, 0.016)
    sag = (socket_at + eye_at) / 2 + socket_normal * 0.012
    path = [socket_at, socket_at.lerp(sag, 0.5) + socket_normal * 0.004, sag, sag.lerp(eye_at, 0.6), eye_at]
    piece.tube(path, 0.0032, MEAT, sides=4, caps=False)
    ball = piece.blob(eye_at, Vector((0.0135, 0.0135, 0.0135)), EYE_WHITE, rings=5, sides=8)
    look = (eye_normal + Vector((0.3, 0.0, 0.5))).normalized()
    for face_ in ball:
        centre = face_.calc_center_median()
        toward = (centre - eye_at).normalized().dot(look)
        if toward > 0.86:
            face_[piece.colour] = 0x0b0606
        elif toward > 0.6:
            face_[piece.colour] = (IRIS[0] << 16) | (IRIS[1] << 8) | IRIS[2]
        elif toward < -0.5:
            face_[piece.colour] = (BLOOD[0] << 16) | (BLOOD[1] << 8) | BLOOD[2]
    return grid


# ---- the chest --------------------------------------------------------------------------------------------------------

CHEST = ((-0.15, 0.15), (1.1, 1.42))


def front_ray(box):
    def ray(u, v):
        x = box[0][0] + (box[0][1] - box[0][0]) * u
        z = box[1][0] + (box[1][1] - box[1][0]) * v
        return Vector((x, -0.6, z)), Vector((0.0, 1.0, 0.0))
    return ray


def chest():
    piece = Piece("Chest")
    torn = ragged(0.5, 0.52, 0.42, 0.44, 11, jag=0.24, lobes=7)
    ray = front_ray(CHEST)

    def colour(u, v, m):
        if m < 0.08:
            return JACKET
        if m < 0.16:
            return FAT if int(u * 30) % 3 == 0 else FLESH
        if m < 0.24:
            return BLOOD
        lung = math.hypot((abs(u - 0.5) - 0.17) / 0.1, (v - 0.62) / 0.16) < 1.0
        return GUT_DARK if lung else (CAVITY if random.random() < 0.6 else meat(u, v, 2))

    def lift(u, v, m):
        return lip(m, 0.003, 0.014, 0.26)

    wound(piece, 16, 16, ray, torn, colour, lift)

    def on_chest(x, z, out):
        hit, normal = skin((x, -0.6, z), (0.0, 1.0, 0.0))
        return hit + normal * out if hit is not None else None

    # Ribs: each side bends down and out from the breastbone; a few broken off short, the breastbone split.
    rng = random.Random(5)
    for side in (-1, 1):
        for k, z0 in enumerate((1.345, 1.305, 1.265, 1.225, 1.185)):
            reach = 0.105 if (side, k) not in ((1, 1), (-1, 3)) else 0.055
            path = []
            for step in range(7):
                t = step / 6
                x = side * (0.018 + reach * t)
                z = z0 - 0.06 * t * t - 0.01 * t
                point = on_chest(x, z, 0.012 + 0.006 * math.sin(math.pi * t))
                if point is not None and torn(0.5 + x / 0.3, (z - CHEST[1][0]) / (CHEST[1][1] - CHEST[1][0])) > 0.05:
                    path.append(point)
            if len(path) >= 2:
                piece.tube(path, 0.0055, BONE, sides=4,
                           colour_of=lambda t, j: BONE if rng.random() > 0.25 else BONE_DIRTY)
    for start, end in ((1.36, 1.27), (1.245, 1.17)):
        path = [on_chest(0.0, start, 0.014), on_chest(0.004, end, 0.013)]
        if all(path):
            piece.tube(path, 0.009, BONE_DIRTY, sides=4)


# ---- the belly and the guts -------------------------------------------------------------------------------------------

BELLY = ((-0.13, 0.13), (0.93, 1.13))


def belly():
    piece = Piece("Belly")
    torn = ragged(0.52, 0.5, 0.42, 0.45, 21, jag=0.28, lobes=5)
    ray = front_ray(BELLY)

    def colour(u, v, m):
        if m < 0.09:
            return JACKET if v > 0.55 else DENIM
        if m < 0.18:
            return FAT
        if m < 0.26:
            return BLOOD
        return CAVITY if random.random() < 0.5 else meat(u, v, 3)

    wound(piece, 14, 10, ray, torn, colour, lambda u, v, m: lip(m, 0.003, 0.013, 0.26))

    def on_belly(x, z, out):
        hit, normal = skin((x, -0.6, z), (0.0, 1.0, 0.0))
        return hit + normal * out

    # Loops bulging out of the hole.
    rng = random.Random(8)
    for k in range(4):
        x0, z0 = rng.uniform(-0.06, 0.05), rng.uniform(0.99, 1.08)
        path = []
        for step in range(8):
            t = step / 7
            angle = math.pi * t
            path.append(on_belly(x0 + 0.05 * math.cos(angle), z0 + 0.025 * math.sin(angle) * (1 if k % 2 else -1),
                                 0.012 + 0.022 * math.sin(angle)))
        piece.tube(smooth(path, 1), 0.019, GUT, sides=5, colour_of=lambda t, j: GUT if j % 2 else GUT_DARK)
    # Two long ones out over his left side and down onto the floor, coiled there in a heap.
    for k, (z_out, spread) in enumerate(((1.04, 1.0), (1.0, 0.8))):
        start = on_belly(0.03 + 0.03 * k, z_out, 0.01)
        over = on_belly(0.13, z_out - 0.01, 0.05)
        path = [start, start + Vector((0.03, -0.04, 0.0)), over,
                Vector((0.21, -0.04, z_out - 0.02)), Vector((0.27, 0.03, z_out - 0.03)),
                Vector((0.30, FLOOR - 0.02, z_out - 0.04))]
        centre = Vector((0.37 + 0.03 * k, FLOOR, 1.02 - 0.06 * k))
        for step in range(14):
            angle = 0.4 + step * 0.75
            radius = (0.11 - 0.005 * step) * spread
            path.append(centre + Vector((radius * math.cos(angle) * 0.8, -0.018 * (step % 3 == 1),
                                         radius * math.sin(angle) * 1.2)))
        piece.tube(smooth(path, 2), lambda t: 0.021 if t < 0.25 else 0.018, GUT, sides=5,
                   colour_of=lambda t, j: GUT_DARK if (j + int(t * 20)) % 3 == 0 else GUT)
    # Blood and torn bits on the floor by the heap.
    for k in range(6):
        at = Vector((rng.uniform(0.25, 0.5), FLOOR - 0.008, rng.uniform(0.88, 1.18)))
        piece.blob(at, Vector((rng.uniform(0.015, 0.03), 0.008, rng.uniform(0.012, 0.025))),
                   MEAT if k % 2 else MEAT_DARK, rings=3, sides=5)


# ---- the right shin ---------------------------------------------------------------------------------------------------

SHIN_TOP = Vector((-0.115, -0.031, 0.518))
SHIN_LOW = Vector((-0.135, 0.003, 0.099))
SHIN_TURN = (math.radians(-80.0), math.radians(35.0))
SHIN_HEIGHT = (0.15, 0.47)


def shin_axis(z):
    t = (SHIN_TOP.z - z) / (SHIN_TOP.z - SHIN_LOW.z)
    return SHIN_TOP.lerp(SHIN_LOW, t)


def shin_ray(u, v):
    turn = SHIN_TURN[0] + (SHIN_TURN[1] - SHIN_TURN[0]) * u
    z = SHIN_HEIGHT[0] + (SHIN_HEIGHT[1] - SHIN_HEIGHT[0]) * v
    out = Vector((math.sin(turn), -math.cos(turn), 0.0))
    return shin_axis(z) + out * 0.3, -out


def shin():
    piece = Piece("Shin")
    torn = ragged(0.55, 0.5, 0.44, 0.46, 31, jag=0.3, lobes=6)

    def colour(u, v, m):
        if m < 0.1:
            return DENIM
        if m < 0.2:
            return mix(DENIM, BLOOD, 0.7)
        return meat(u, v, 4)

    wound(piece, 12, 14, shin_ray, torn, colour, lambda u, v, m: lip(m, 0.003, 0.014, 0.22))

    def on_shin(u, v, out):
        hit, normal = skin(*shin_ray(u, v))
        return (hit + normal * out, normal) if hit is not None else (None, None)

    # The shin bone bared down the front, splintered at the top.
    path = [p for p, _n in (on_shin(0.6, 0.2 + 0.11 * k, 0.014) for k in range(6)) if p is not None]
    piece.tube(path, lambda t: 0.013 if 0.15 < t < 0.85 else 0.016, BONE, sides=6,
               colour_of=lambda t, j: BONE if j % 3 else BONE_DIRTY)
    tip, _n = on_shin(0.66, 0.86, 0.03)
    if tip is not None and path:
        piece.tube([path[-1], tip], lambda t: 0.012 * (1 - 0.8 * t), BONE_DIRTY, sides=5)
    # Strings of flesh across the bone.
    for v in (0.35, 0.6):
        a, na = on_shin(0.3, v, 0.004)
        b, nb = on_shin(0.85, v + 0.05, 0.004)
        if a is not None and b is not None:
            mid = (a + b) / 2 + (na + nb).normalized() * 0.03
            piece.tube([a, mid, b], 0.004, MEAT, sides=4)


# ---- the shoulder the arm was torn from -------------------------------------------------------------------------------

SHOULDER = Vector((0.164, 0.0, 1.381))
ARM = (Vector((0.35, -0.008, 1.161)) - SHOULDER).normalized()


def stump():
    piece = Piece("Stump")
    side = ARM.cross(Vector((0.0, 1.0, 0.0))).normalized()
    up = side.cross(ARM).normalized()
    rng = random.Random(41)
    sides = 12
    rings = []
    for depth, scale, colour in ((-0.025, 1.05, JACKET), (0.0, 1.0, FLESH), (0.012, 0.8, MEAT), (0.02, 0.45, MEAT_DARK)):
        ring = []
        for j in range(sides):
            angle = 2 * math.pi * j / sides
            r = (0.058 if depth < 0 else 0.06) * scale * (1.0 + rng.uniform(-0.2, 0.25))
            out = depth + (rng.uniform(-0.012, 0.014) if depth >= 0 else 0.0)
            ring.append(piece.bm.verts.new(SHOULDER + ARM * out + side * (r * math.cos(angle))
                                           + up * (r * 0.9 * math.sin(angle))))
        rings.append((ring, colour))
    for (a, colour), (b, _next) in zip(rings, rings[1:]):
        for j in range(sides):
            k = (j + 1) % sides
            piece.face((a[j], a[k], b[k], b[j]), colour)
    piece.face(rings[-1][0], MEAT_DARK)
    # The head of the bone torn out of its joint, and torn tendons.
    piece.tube([SHOULDER + ARM * 0.01, SHOULDER + ARM * 0.05 + up * 0.005, SHOULDER + ARM * 0.075 - side * 0.004],
               lambda t: 0.016 - 0.004 * t, BONE, sides=6, colour_of=lambda t, j: BONE if t < 0.6 else BLOOD)
    for k in range(4):
        angle = rng.uniform(0, 2 * math.pi)
        base = SHOULDER + ARM * 0.015 + side * (0.03 * math.cos(angle)) + up * (0.03 * math.sin(angle))
        tip = base + ARM * rng.uniform(0.04, 0.07) + side * rng.uniform(-0.015, 0.015) + up * rng.uniform(-0.02, 0.01)
        piece.tube([base, base.lerp(tip, 0.5) + up * 0.006, tip], lambda t: 0.006 * (1 - 0.7 * t), MEAT, sides=4)


# ---- export -----------------------------------------------------------------------------------------------------------

def finish():
    material = bpy.data.materials.new(NAME)
    material.use_nodes = True
    material.use_backface_culling = True
    tree = material.node_tree
    attribute = tree.nodes.new("ShaderNodeVertexColor")
    attribute.layer_name = "Col"
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.6
    tree.links.new(attribute.outputs["Color"], shader.inputs["Base Color"])
    objects = []
    total = 0
    for name, piece in parts.items():
        bm = piece.bm
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY")
        mesh = bpy.data.meshes.new("%s_%s" % (NAME, name.lower()))
        bm.to_mesh(mesh)
        layer = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        colours = [f[piece.colour] for f in bm.faces]
        for poly, rgb in zip(mesh.polygons, colours):
            value = (linear((rgb >> 16) & 255), linear((rgb >> 8) & 255), linear(rgb & 255), 1.0)
            for index in poly.loop_indices:
                layer.data[index].color = value
            poly.use_smooth = False
        bm.free()
        mesh.materials.append(material)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        objects.append(obj)
        tris = len(mesh.polygons)
        total += tris
        size = obj.dimensions
        print("INFO", name, "tris", tris, "size", round(size.x, 3), round(size.y, 3), round(size.z, 3))
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath("%s/%s.glb" % (OUT, NAME)), export_format="GLB",
                              use_selection=True, export_yup=True, export_apply=True,
                              export_vertex_color="ACTIVE", export_cameras=False, export_lights=False)
    print("INFO", NAME, "tris", total, "pieces", len(objects))


face()
chest()
belly()
shin()
stump()
finish()
