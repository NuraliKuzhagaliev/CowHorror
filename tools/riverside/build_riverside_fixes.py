"""Our own models standing in for four weak props of the artist's riverside map (env_riverside_seg02/seg01):
the sleeping stray dog, the concrete flower vase, the toilet's washbasin and the stack of shop baskets.
Low poly, flat shaded, painted with vertex colours only (no textures), like art_source/props/build_yard.py.

    blender -b --factory-startup -P tools/riverside/build_riverside_fixes.py -- [out_dir] [only_name]
Run from the project root. Writes <out_dir>/<name>.glb (default assets/models/props/riverside_fixes).
Frames (Blender, Z up; Godot gets x, z, -y):
- prop_dog_stray_sleeping: the artist's frame, head towards +X, lying on z = 0 (the map's node keeps its place).
- prop_flower_vase: centred on its foot, z = 0 at the ground.
- washbasin: back flat against the wall at x = 0, the bowl towards -X, centred on y, z = 0 at the floor.
- shop_baskets: the stack centred, long side along X, z = 0 at the floor.
game/riverside/map_prop_fixes.gd puts them in.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else "assets/models/props/riverside_fixes"
ONLY = ARGS[1] if len(ARGS) > 1 else ""


def linear(value):
    value /= 255.0
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


parts = []


def new_object(bm, name="part"):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    parts.append(obj)
    return obj


def paint(obj, colour_of, rough=0.1):
    """colour_of(face centre, normal) -> (r, g, b) 0-255; every face gets its own small shade."""
    mesh = obj.data
    layer = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for poly in mesh.polygons:
        colour = colour_of(obj.matrix_world @ poly.center, poly.normal)
        shade = 1.0 + random.uniform(-rough, rough)
        for index in poly.loop_indices:
            layer.data[index].color = (*[linear(min(255.0, c * shade)) for c in colour], 1.0)
    return obj


def flat(colour):
    return lambda centre, normal: colour


def ring_points(centre, direction, ry, rz, sides, turn=0.0):
    direction = direction.normalized()
    up = Vector((0, 0, 1))
    side = up.cross(direction)
    if side.length < 1e-4:
        side = Vector((0, 1, 0))
    side.normalize()
    up = direction.cross(side).normalized()
    points = []
    for i in range(sides):
        angle = turn + 2 * math.pi * i / sides
        points.append(centre + side * (ry * math.cos(angle)) + up * (rz * math.sin(angle)))
    return points


def loft(rings, sides, floor=None, cap_start=True, cap_end=True, name="loft"):
    """rings: list of (centre Vector, ry, rz). A closed tube through them; vertices below `floor` are pressed onto it."""
    bm = bmesh.new()
    loops = []
    for i, (centre, ry, rz) in enumerate(rings):
        before = rings[max(0, i - 1)][0]
        after = rings[min(len(rings) - 1, i + 1)][0]
        points = ring_points(centre, after - before, ry, rz, sides, math.pi / sides)
        if floor is not None:
            points = [Vector((p.x, p.y, max(floor, p.z))) for p in points]
        loops.append([bm.verts.new(p) for p in points])
    for a, b in zip(loops, loops[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if cap_start:
        bm.faces.new(list(reversed(loops[0])))
    if cap_end:
        bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return new_object(bm, name)


def box(size, at, turn=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    rotation = Matrix.Rotation(math.radians(turn[2]), 4, "Z") @ Matrix.Rotation(math.radians(turn[1]), 4, "Y") \
        @ Matrix.Rotation(math.radians(turn[0]), 4, "X")
    bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(at)) @ rotation, verts=bm.verts)
    return new_object(bm, "box")


def tube(radius, start, end, sides=6, top=None, caps=True):
    start, end = Vector(start), Vector(end)
    end_radius = top if top is not None else radius
    return loft([(start, radius, radius), (end, end_radius, end_radius)], sides,
                cap_start=caps, cap_end=caps, name="tube")


def bridge(bm, a, b):
    n = len(a)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], b[i], b[j], a[j]))


def lathe(profile, sides, name, colour_of):
    """profile: (radius, z) from the bottom up; closed at both ends."""
    bm = bmesh.new()
    loops = []
    for radius, z in profile:
        loops.append([bm.verts.new((radius * math.cos(2 * math.pi * i / sides + math.pi / sides),
                                    radius * math.sin(2 * math.pi * i / sides + math.pi / sides), z))
                      for i in range(sides)])
    for a, b in zip(loops, loops[1:]):
        bridge(bm, a, b)
    bm.faces.new(list(reversed(loops[0])))
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return paint(new_object(bm, name), colour_of)


# ---------------------------------------------------------------- the dog
FUR, FUR_DARK, FUR_LIGHT, NOSE = (150, 98, 54), (96, 62, 36), (198, 170, 128), (24, 20, 18)


def dog_colour(centre, normal):
    x, y, z = centre
    if x > 0.465:                                          # the nose
        return NOSE
    if x > 0.36 and z < 0.165:                             # muzzle
        return FUR_LIGHT
    if z < 0.05 and x > 0.24:                              # front paws on the ground
        return FUR_LIGHT
    if normal.z > 0.8 and z > 0.22 and x < 0.12:           # the dark saddle along the back
        return FUR_DARK
    if normal.z < -0.3 or (z < 0.07 and x > 0.0):          # belly and chest
        return FUR_LIGHT
    return FUR


def ear(side):
    """A soft triangle, half pricked and folded forward at the tip, with some thickness."""
    bm = bmesh.new()
    front = bm.verts.new((0.285, side * 0.045, 0.235))
    back = bm.verts.new((0.215, side * 0.085, 0.215))
    tip = bm.verts.new((0.275, side * 0.125, 0.30))
    inner = bm.verts.new((0.255, side * 0.07, 0.245))
    for face in ((front, back, tip), (back, inner, tip), (inner, front, tip), (front, inner, back)):
        bm.faces.new(face)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return paint(new_object(bm, "ear"), flat(FUR_DARK))


def dog():
    sides = 8
    # The body lies on its belly: hips towards -X, a deep chest towards +X, a tucked waist between.
    body = loft([
        (Vector((-0.41, 0.03, 0.11)), 0.05, 0.05),
        (Vector((-0.35, 0.03, 0.14)), 0.13, 0.12),
        (Vector((-0.24, 0.02, 0.15)), 0.15, 0.14),
        (Vector((-0.08, 0.00, 0.13)), 0.12, 0.12),
        (Vector((0.06, 0.00, 0.15)), 0.15, 0.16),
        (Vector((0.16, 0.00, 0.16)), 0.12, 0.13),
    ], sides, floor=0.0, name="body")
    paint(body, dog_colour)
    # Neck, a broad skull with a stop, and a short muzzle laid on the front paws.
    head = loft([
        (Vector((0.14, 0.00, 0.18)), 0.09, 0.09),
        (Vector((0.22, 0.00, 0.185)), 0.1, 0.085),
        (Vector((0.30, 0.00, 0.175)), 0.095, 0.08),
        (Vector((0.35, 0.00, 0.15)), 0.06, 0.055),
        (Vector((0.42, 0.00, 0.125)), 0.048, 0.042),
        (Vector((0.465, 0.00, 0.115)), 0.04, 0.034),
        (Vector((0.485, 0.00, 0.115)), 0.026, 0.022),
    ], sides, floor=0.07, name="head")
    paint(head, dog_colour)
    for side in (-1, 1):
        ear(side)
        # Closed eyes: a dark slit each side, just behind the stop.
        paint(box((0.032, 0.006, 0.008), (0.325, side * 0.074, 0.19), (0, 0, side * 30)), flat(NOSE), 0.0)
        # Front legs stretched forward under the chin.
        leg = loft([
            (Vector((0.08, side * 0.075, 0.05)), 0.042, 0.045),
            (Vector((0.26, side * 0.07, 0.035)), 0.032, 0.033),
            (Vector((0.40, side * 0.065, 0.03)), 0.036, 0.028),
            (Vector((0.44, side * 0.065, 0.028)), 0.03, 0.024),
        ], 6, floor=0.0, name="front_leg")
        paint(leg, dog_colour)
    # The hind legs folded under: a wide thigh on the side it leans to (+Y), both hind paws tucked along the belly.
    thigh = loft([
        (Vector((-0.37, 0.09, 0.13)), 0.05, 0.06),
        (Vector((-0.30, 0.13, 0.13)), 0.09, 0.1),
        (Vector((-0.19, 0.14, 0.09)), 0.07, 0.07),
        (Vector((-0.12, 0.13, 0.05)), 0.035, 0.035),
    ], 6, floor=0.0, name="thigh")
    paint(thigh, dog_colour)
    for side, start in ((1, -0.27), (-1, -0.29)):
        paw = loft([
            (Vector((start, side * 0.15, 0.04)), 0.035, 0.035),
            (Vector((-0.12, side * 0.18, 0.03)), 0.03, 0.028),
            (Vector((-0.06, side * 0.18, 0.024)), 0.026, 0.022),
        ], 6, floor=0.0, name="hind_paw")
        paint(paw, lambda c, n: FUR_LIGHT if c.x > -0.15 else FUR)
    # The tail curls round the hip on the ground, the tip lighter.
    tail = loft([
        (Vector((-0.40, 0.03, 0.12)), 0.03, 0.03),
        (Vector((-0.45, -0.04, 0.06)), 0.03, 0.028),
        (Vector((-0.43, -0.14, 0.03)), 0.028, 0.025),
        (Vector((-0.35, -0.22, 0.026)), 0.024, 0.02),
        (Vector((-0.25, -0.23, 0.022)), 0.016, 0.014),
    ], 6, floor=0.0, name="tail")
    paint(tail, lambda c, n: FUR_LIGHT if c.x > -0.31 else FUR)


# ---------------------------------------------------------------- the dog on its feet (fed, it follows the team)
# Front towards -Y (Godot +Z, the model front). Each part is its own node with its origin at its joint, so the game can
# swing the legs, nod the head and wag the tail (StrayDog). Parts: Body, Head, Tail, LegFL, LegFR, LegBL, LegBR.
WALK_JOINTS = {
    "Head": Vector((0.0, -0.3, 0.6)), "Tail": Vector((0.0, 0.33, 0.52)),
    "LegFL": Vector((0.075, -0.2, 0.42)), "LegFR": Vector((-0.075, -0.2, 0.42)),
    "LegBL": Vector((0.075, 0.24, 0.44)), "LegBR": Vector((-0.075, 0.24, 0.44)),
}


def walk_colour(centre, normal):
    x, y, z = centre
    if y < -0.56:                                          # the nose
        return NOSE
    if y < -0.44 and z < 0.66:                             # muzzle
        return FUR_LIGHT
    if z < 0.1:                                            # paws
        return FUR_LIGHT
    if normal.z > 0.75 and z > 0.5 and -0.25 < y < 0.32:   # the dark saddle
        return FUR_DARK
    if normal.z < -0.4 and z < 0.4:                        # belly
        return FUR_LIGHT
    return FUR


def dog_walk_parts():
    """Returns part name -> list of objects (built in place); `export_parts` joins them per part."""
    groups = {}

    def add(name, obj):
        groups.setdefault(name, []).append(paint(obj, walk_colour))
    add("Body", loft([
        (Vector((0.0, 0.35, 0.5)), 0.05, 0.05),
        (Vector((0.0, 0.3, 0.5)), 0.11, 0.11),
        (Vector((0.0, 0.18, 0.5)), 0.12, 0.12),
        (Vector((0.0, 0.0, 0.48)), 0.1, 0.11),
        (Vector((0.0, -0.16, 0.48)), 0.12, 0.15),
        (Vector((0.0, -0.25, 0.52)), 0.1, 0.12),
        (Vector((0.0, -0.32, 0.6)), 0.07, 0.08),
    ], 8, name="body"))
    add("Head", loft([
        (Vector((0.0, -0.3, 0.62)), 0.07, 0.07),
        (Vector((0.0, -0.37, 0.67)), 0.095, 0.085),
        (Vector((0.0, -0.44, 0.66)), 0.08, 0.07),
        (Vector((0.0, -0.5, 0.62)), 0.05, 0.045),
        (Vector((0.0, -0.56, 0.61)), 0.04, 0.035),
        (Vector((0.0, -0.585, 0.61)), 0.026, 0.022),
    ], 8, name="head"))
    for side in (-1, 1):
        bm = bmesh.new()
        front = bm.verts.new((side * 0.04, -0.4, 0.735))
        back = bm.verts.new((side * 0.085, -0.34, 0.725))
        tip = bm.verts.new((side * 0.11, -0.37, 0.82))
        inner = bm.verts.new((side * 0.065, -0.375, 0.745))
        for face in ((front, back, tip), (back, inner, tip), (inner, front, tip), (front, inner, back)):
            bm.faces.new(face)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        groups.setdefault("Head", []).append(paint(new_object(bm, "ear"), flat(FUR_DARK)))
        groups["Head"].append(paint(box((0.006, 0.02, 0.012), (side * 0.07, -0.44, 0.69)), flat(NOSE), 0.0))
    for name, top in WALK_JOINTS.items():
        if not name.startswith("Leg"):
            continue
        back_leg = name.startswith("LegB")
        if back_leg:
            knee = top + Vector((0.0, -0.06, -0.18))
            hock = top + Vector((0.0, 0.05, -0.32))
            rings = [(top, 0.05, 0.06), (knee, 0.035, 0.035), (hock, 0.025, 0.025),
                     (Vector((top.x, top.y + 0.02, 0.04)), 0.025, 0.025), (Vector((top.x, top.y - 0.03, 0.02)), 0.03, 0.02)]
        else:
            rings = [(top, 0.045, 0.05), (top + Vector((0.0, 0.0, -0.2)), 0.03, 0.03),
                     (Vector((top.x, top.y, 0.05)), 0.025, 0.025), (Vector((top.x, top.y - 0.04, 0.02)), 0.03, 0.02)]
        add(name, loft(rings, 6, floor=0.0, name=name))
    add("Tail", loft([
        (Vector((0.0, 0.33, 0.52)), 0.03, 0.03),
        (Vector((0.0, 0.42, 0.6)), 0.028, 0.026),
        (Vector((0.0, 0.46, 0.7)), 0.022, 0.02),
        (Vector((0.0, 0.43, 0.77)), 0.014, 0.012),
    ], 6, name="tail"))
    return groups


# ---------------------------------------------------------------- the flower vase
CONCRETE, CONCRETE_DARK, SOIL = (150, 148, 138), (104, 102, 96), (52, 38, 28)
LEAF, LEAF_DARK = (58, 104, 42), (36, 70, 30)
PETUNIA_RED = ((196, 34, 52), (240, 200, 60))
PETUNIA_PURPLE = ((128, 52, 150), (230, 210, 120))
DAISY = ((236, 232, 220), (236, 180, 40))
MARIGOLD_ORANGE = ((238, 150, 26), (190, 90, 20))
MARIGOLD_YELLOW = ((244, 206, 40), (200, 130, 20))
BLOOMS = [PETUNIA_RED, MARIGOLD_ORANGE, PETUNIA_PURPLE, DAISY, MARIGOLD_YELLOW]


def flower(centre, size, petals, colour, eye, tilt, cup=0.6):
    """A trumpet bloom: rounded petals round a sunken throat, a cup under it, tipped by `tilt` radians."""
    bm = bmesh.new()
    turn = random.uniform(0, math.pi)
    throat = bm.verts.new((0, 0, -size * 0.2))
    inner, outer = [], []
    for i in range(petals):
        a = turn + 2 * math.pi * i / petals
        b = a + math.pi / petals
        outer.append(bm.verts.new((size * math.cos(a), size * math.sin(a), size * 0.18)))
        inner.append(bm.verts.new((size * cup * math.cos(b), size * cup * math.sin(b), size * 0.08)))
    under = bm.verts.new((0, 0, -size * 0.55))
    for i in range(petals):
        bm.faces.new((inner[i - 1], outer[i], inner[i]))
        bm.faces.new((throat, inner[i - 1], inner[i]))
        bm.faces.new((under, outer[(i + 1) % petals], inner[i]))
        bm.faces.new((under, inner[i], outer[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    axis = Vector((random.uniform(-1, 1), random.uniform(-1, 1), 0)).normalized()
    bmesh.ops.transform(bm, matrix=Matrix.Translation(centre) @ Matrix.Rotation(tilt, 4, axis), verts=bm.verts)
    obj = new_object(bm, "bloom")
    up = Matrix.Rotation(tilt, 3, axis) @ Vector((0, 0, 1))

    def colour_of(c, n):
        if (c - centre).length < size * 0.45 and n.dot(up) > 0.2:
            return eye
        return colour if n.dot(up) > -0.2 else LEAF_DARK
    return paint(obj, colour_of, 0.08)


def marigold(centre, size, colour, eye):
    """A pompom: a squashed icosahedron, the top a darker eye."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=size)
    bmesh.ops.scale(bm, vec=(1.0, 1.0, 0.75), verts=bm.verts)
    bmesh.ops.translate(bm, vec=centre, verts=bm.verts)
    return paint(new_object(bm, "marigold"), lambda c, n: eye if n.z > 0.9 else colour, 0.12)


def rosette(centre, size, leaves=6):
    """A clump of pointed leaves fanning out and up from the soil, each leaf a folded pair of triangles."""
    bm = bmesh.new()
    turn = random.uniform(0, math.pi)
    base = bm.verts.new(centre)
    for i in range(leaves):
        a = turn + 2 * math.pi * (i + random.uniform(-0.2, 0.2)) / leaves
        length = size * random.uniform(0.8, 1.2)
        rise = random.uniform(0.25, 0.6)
        tip = centre + Vector((length * math.cos(a), length * math.sin(a), length * rise))
        mid = centre + Vector((length * 0.5 * math.cos(a), length * 0.5 * math.sin(a), length * (rise * 0.5 + 0.12)))
        side = Vector((-math.sin(a), math.cos(a), 0)) * length * 0.22
        left, right = bm.verts.new(mid + side), bm.verts.new(mid - side)
        tip_vert = bm.verts.new(tip)
        mid_vert = bm.verts.new(mid + Vector((0, 0, length * 0.05)))
        bm.faces.new((base, right, mid_vert))
        bm.faces.new((base, mid_vert, left))
        bm.faces.new((mid_vert, right, tip_vert))
        bm.faces.new((mid_vert, tip_vert, left))
    obj = new_object(bm, "leaves")
    return paint(obj, lambda c, n: LEAF if abs(n.z) > 0.45 else LEAF_DARK, 0.15)


def leaf_mound(centre, size):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=size)
    for v in bm.verts:
        v.co *= random.uniform(0.75, 1.2)
        v.co.z = max(-size * 0.25, v.co.z * 0.55)
    bmesh.ops.translate(bm, vec=centre, verts=bm.verts)
    return paint(new_object(bm, "mound"), lambda c, n: LEAF_DARK if n.z < 0.6 else LEAF, 0.15)


def flower_vase():
    sides = 10
    # Foot, stem, the bowl flaring out, a thick rim; soil level just under the rim.
    lathe([(0.30, 0.0), (0.30, 0.08), (0.24, 0.10), (0.20, 0.16), (0.18, 0.40), (0.24, 0.46),
           (0.48, 0.62), (0.60, 0.74), (0.60, 0.80)], sides, "vase",
          lambda c, n: CONCRETE if n.z > 0.5 or c.z > 0.66 else CONCRETE_DARK)
    lathe([(0.545, 0.72), (0.545, 0.785)], sides, "soil", flat(SOIL))
    # A low green fill over the soil, leaf clumps on it, blooms over the leaves and a few tall ones in the middle.
    for i in range(6):
        a = 2 * math.pi * i / 6
        leaf_mound(Vector((0.3 * math.cos(a), 0.3 * math.sin(a), 0.79)), random.uniform(0.17, 0.2))
    leaf_mound(Vector((0.0, 0.0, 0.82)), 0.2)
    for ring_radius, number in ((0.46, 10), (0.24, 5)):
        for i in range(number):
            a = 2 * math.pi * (i + random.uniform(-0.2, 0.2)) / number
            rosette(Vector((ring_radius * math.cos(a), ring_radius * math.sin(a), 0.8)), random.uniform(0.12, 0.16), 5)
    count = 0
    for ring_radius, number, height in ((0.47, 15, 0.88), (0.32, 11, 0.94), (0.15, 6, 1.0)):
        for i in range(number):
            a = 2 * math.pi * (i + random.uniform(-0.25, 0.25)) / number + ring_radius
            r = ring_radius + random.uniform(-0.03, 0.03)
            at = Vector((r * math.cos(a), r * math.sin(a), height + random.uniform(-0.03, 0.04)))
            colour, eye = BLOOMS[count % len(BLOOMS)]
            count += 1
            if colour in (MARIGOLD_ORANGE[0], MARIGOLD_YELLOW[0]):
                marigold(at, random.uniform(0.05, 0.06), colour, eye)
            elif colour == DAISY[0]:
                flower(at, random.uniform(0.055, 0.065), 7, colour, eye, math.radians(random.uniform(5, 20)), 0.35)
            else:
                lean = math.radians(28) if ring_radius > 0.4 else 0.0
                flower(at, random.uniform(0.065, 0.08), 5, colour, eye, math.radians(random.uniform(5, 20)) + lean)


# ---------------------------------------------------------------- the washbasin
CERAMIC, CERAMIC_SHADE, GRIME = (188, 186, 172), (150, 148, 134), (112, 102, 80)
CHROME, CHROME_DARK, DRAIN = (176, 180, 182), (112, 116, 118), (18, 18, 18)


def rounded_rect(cx, cy, half_x, half_y, radius, z, per_corner=3):
    """Points of a rounded rectangle, counter-clockwise, `per_corner` points on each corner arc."""
    points = []
    corners = ((half_x, half_y, 0), (-half_x, half_y, 90), (-half_x, -half_y, 180), (half_x, -half_y, 270))
    for x, y, start in corners:
        ox = x - math.copysign(radius, x)
        oy = y - math.copysign(radius, y)
        for k in range(per_corner):
            a = math.radians(start + 90.0 * k / (per_corner - 1))
            points.append(Vector((cx + ox + radius * math.cos(a), cy + oy + radius * math.sin(a), z)))
    return points


def washbasin():
    depth, width, top = 0.48, 0.56, 0.86
    cx = -depth / 2
    bowl_cx = cx - 0.03
    bm = bmesh.new()
    shapes = [
        rounded_rect(cx + 0.02, 0, depth / 2 - 0.04, width / 2 - 0.05, 0.08, 0.68),       # underside, set back
        rounded_rect(cx, 0, depth / 2 - 0.005, width / 2, 0.06, 0.74),                   # the front curve
        rounded_rect(cx, 0, depth / 2 - 0.005, width / 2, 0.06, top),                    # top of the rim
        rounded_rect(bowl_cx, 0, depth / 2 - 0.085, width / 2 - 0.05, 0.08, top),        # inner edge of the rim
        rounded_rect(bowl_cx, 0, depth / 2 - 0.1, width / 2 - 0.065, 0.075, 0.81),       # bowl wall
        rounded_rect(bowl_cx, 0, depth / 2 - 0.15, width / 2 - 0.13, 0.06, 0.745),       # bowl floor edge
    ]
    loops = [[bm.verts.new(p) for p in shape] for shape in shapes]
    for a, b in zip(loops, loops[1:]):
        bridge(bm, a, b)
    bm.faces.new(list(reversed(loops[0])))
    # The bowl floor runs down to the drain hole in the middle.
    drain_at = Vector((bowl_cx, 0.0, 0.728))
    floor = loops[-1]
    hole = []
    for i in range(len(floor)):
        direction = (floor[i].co - drain_at)
        direction.z = 0
        hole.append(bm.verts.new(drain_at + direction.normalized() * 0.03))
    for i in range(len(floor)):
        j = (i + 1) % len(floor)
        bm.faces.new((floor[i], floor[j], hole[j], hole[i]))
    bm.faces.new(hole)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bowl = new_object(bm, "bowl")

    def basin_colour(c, n):
        if (c - drain_at).length < 0.031 and n.z > 0.9:
            return DRAIN
        # Old grime round the drain and in the corners of the bowl floor.
        if 0.031 < (c - drain_at).length < 0.12 and n.z > 0.3:
            return GRIME
        inside = c.z < top - 0.005 and abs(c.y) < width / 2 - 0.045 and c.x > -depth + 0.075 and n.z > -0.3
        return CERAMIC_SHADE if inside or n.z < -0.5 else CERAMIC
    paint(bowl, basin_colour, 0.1)
    # The chrome ring round the drain.
    ring = lathe([(0.036, 0.0), (0.036, 0.004)], 10, "drain_ring", flat(CHROME_DARK))
    ring.location = drain_at - Vector((0, 0, 0.003))
    ring.scale = (1, 1, 1)
    hole_cap = lathe([(0.024, 0.0), (0.024, 0.0045)], 10, "drain_hole", flat(DRAIN))
    hole_cap.location = drain_at - Vector((0, 0, 0.002))
    # Mixer tap on the back deck: base, a swan spout over the bowl, two handles with red and blue caps.
    paint(tube(0.022, (-0.06, 0, top), (-0.06, 0, top + 0.08), 8), flat(CHROME))
    paint(tube(0.013, (-0.06, 0, top + 0.07), (-0.17, 0, top + 0.10), 6), flat(CHROME))
    paint(tube(0.012, (-0.17, 0, top + 0.10), (-0.2, 0, top + 0.06), 6), flat(CHROME))
    for side, dot in ((1, (190, 30, 30)), (-1, (40, 70, 190))):
        paint(tube(0.016, (-0.06, side * 0.075, top), (-0.06, side * 0.075, top + 0.05), 6), flat(CHROME))
        paint(box((0.016, 0.07, 0.014), (-0.06, side * 0.075, top + 0.058), (0, 0, 45)), flat(CHROME))
        paint(box((0.022, 0.022, 0.008), (-0.06, side * 0.075, top + 0.069)), flat(dot), 0.0)
    # Under the bowl: a bottle trap and the pipe into the wall.
    paint(tube(0.018, (drain_at.x, 0, 0.69), (drain_at.x, 0, 0.53), 6), flat(CHROME_DARK))
    paint(tube(0.034, (drain_at.x, 0, 0.53), (drain_at.x, 0, 0.42), 8), flat(CHROME_DARK))
    paint(tube(0.018, (drain_at.x, 0, 0.47), (0.0, 0, 0.47), 6), flat(CHROME_DARK))
    # Two brackets that hold the bowl to the wall.
    for side in (-1, 1):
        paint(box((0.14, 0.02, 0.03), (-0.07, side * 0.2, 0.675)), flat(CHROME_DARK))


# ---------------------------------------------------------------- the shop baskets
RED, RED_DARK, SLOT, HANDLE = (176, 32, 30), (120, 22, 22), (40, 10, 10), (30, 30, 32)
BASKET = (0.19, 0.13, 0.225, 0.165, 0.21)   # half sizes at the bottom and the top, height


def basket(z0, top_one, slots):
    """A plastic shop basket: tapered walls with a band of slots, a thick rim; the top one is open."""
    bx, by, tx, ty, h = BASKET
    bm = bmesh.new()

    def rect(hx, hy, z):
        return [bm.verts.new((sx * hx, sy * hy, z)) for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))]

    def wall(z):
        t = z / h
        return rect(bx + (tx - bx) * t, by + (ty - by) * t, z0 + z)
    if slots:
        loops, top_loops = _slot_band(bm, wall, z0)
    else:
        # A basket higher in the stack shows only its rim band above the one under it: no slots.
        loops = [wall(0.0)]
        top_loops = [loops[0], wall(0.19), wall(h)]
    for a, b in zip(top_loops, top_loops[1:]):
        bridge(bm, a, b)
    rim_out = rect(tx + 0.012, ty + 0.012, z0 + h - 0.002)
    rim_top = rect(tx + 0.012, ty + 0.012, z0 + h + 0.012)
    bridge(bm, top_loops[-1], rim_out)
    bridge(bm, rim_out, rim_top)
    bm.faces.new(list(reversed(loops[0])))
    for a, b in zip(loops, loops[1:]):
        bridge(bm, a, b)
    if top_one:
        inner_top = rect(tx - 0.008, ty - 0.008, z0 + h + 0.012)
        inner_bottom = rect(bx - 0.008, by - 0.008, z0 + 0.012)
        bridge(bm, rim_top, inner_top)
        bridge(bm, inner_top, inner_bottom)
        bm.faces.new(inner_bottom)
    else:
        bm.faces.new(rim_top)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=bm.edges)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # Stacked by hand: each one a little turned and off centre.
    bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation((random.uniform(-0.008, 0.008),
                        random.uniform(-0.008, 0.008), 0)) @ Matrix.Rotation(math.radians(random.uniform(-2, 2)), 4, "Z"))
    obj = new_object(bm, "basket")

    def colour(c, n):
        local = c.z - z0
        if slots and 0.05 < local < 0.16 and abs(n.z) < 0.7:
            along = c.x if abs(n.y) > abs(n.x) else c.y
            span = tx if abs(n.y) > abs(n.x) else ty
            strip = int((along + span) / (2 * span) * 8)
            return SLOT if strip % 2 else RED
        if local > h - 0.004:
            return RED_DARK if n.z < 0.5 else RED
        return RED
    paint(obj, colour, 0.06)
    return obj


def _slot_band(bm, wall, z0):
    """The bottom basket's walls: plain below, a band cut in eight strips a side (painted slot, plastic, slot...)."""
    bx, by, tx, ty, h = BASKET
    loops = [wall(z) for z in (0.0, 0.05)]
    # The slot band: each side split in eight strips, so the strips can be painted dark and red in turn.
    slot_low, slot_high = [], []
    for z, out in ((0.05, slot_low), (0.16, slot_high)):
        t = z / h
        hx, hy = bx + (tx - bx) * t, by + (ty - by) * t
        corners = ((hx, hy), (-hx, hy), (-hx, -hy), (hx, -hy))
        for k in range(4):
            a, b = corners[k], corners[(k + 1) % 4]
            for s in range(8):
                f = s / 8
                out.append(bm.verts.new((a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, z0 + z)))
    low_ring = loops[-1]
    for k in range(4):
        # Join the plain 4-corner ring to the 32-point slot ring with fans along each side.
        a, b = low_ring[k], low_ring[(k + 1) % 4]
        strip = [slot_low[k * 8 + s] for s in range(8)] + [slot_low[((k + 1) % 4) * 8]]
        for s in range(8):
            bm.faces.new((a, b, strip[s + 1], strip[s]) if s == 7 else (a, strip[s + 1], strip[s]))
    del b
    bridge(bm, slot_low, slot_high)
    top_loops = [wall(z) for z in (0.16, 0.19, h)]
    for k in range(4):
        a, b = top_loops[0][k], top_loops[0][(k + 1) % 4]
        strip = [slot_high[k * 8 + s] for s in range(8)] + [slot_high[((k + 1) % 4) * 8]]
        for s in range(8):
            bm.faces.new((strip[s], strip[s + 1], a) if s < 7 else (strip[s], strip[s + 1], b, a))
    return loops, top_loops


def shop_baskets():
    count, step = 6, 0.05
    for i in range(count):
        basket(i * step, i == count - 1, i == 0)
    # The handles of the top basket, folded down along the long sides.
    z = (count - 1) * step + BASKET[4] + 0.02
    for side in (-1, 1):
        for x in (-0.15, 0.15):
            paint(box((0.014, 0.014, 0.03), (x, side * 0.176, z)), flat(HANDLE))
        paint(box((0.32, 0.022, 0.014), (0, side * 0.188, z + 0.014)), flat(HANDLE))


# ---------------------------------------------------------------- export
def export(name, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(name)
    parts.clear()
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    material.use_backface_culling = True
    tree = material.node_tree
    attribute = tree.nodes.new("ShaderNodeVertexColor")
    attribute.layer_name = "Col"
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.9
    tree.links.new(attribute.outputs["Color"], shader.inputs["Base Color"])
    build()
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.data.materials.clear()
        obj.data.materials.append(material)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    result = bpy.context.object
    result.name = name
    result.data.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bm = bmesh.new()
    bm.from_mesh(result.data)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY")
    bm.to_mesh(result.data)
    bm.free()
    for poly in result.data.polygons:
        poly.use_smooth = False
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath("%s/%s.glb" % (OUT, name)), export_format="GLB",
                              use_selection=True, export_yup=True, export_apply=True,
                              export_vertex_color="ACTIVE", export_cameras=False, export_lights=False)
    size = result.dimensions
    print("INFO", name, "tris", sum(len(p.vertices) - 2 for p in result.data.polygons),
          "size", round(size.x, 3), round(size.y, 3), round(size.z, 3))


def export_parts(name, build, joints):
    """Like `export`, but each group of `build()` stays its own object named after the group, origin at its joint."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(name)
    parts.clear()
    material = _vertex_material(name)
    groups = build()
    exported = []
    tris = 0
    for group, objects in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.data.materials.clear()
            obj.data.materials.append(material)
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        bpy.ops.object.join()
        result = bpy.context.object
        result.name = group
        result.data.name = "%s_%s" % (name, group.lower())
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        joint = joints.get(group, Vector((0.0, 0.0, 0.0)))
        result.data.transform(Matrix.Translation(-joint))
        result.location = joint
        _flat_triangles(result)
        tris += len(result.data.polygons)
        exported.append(result)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in exported:
        obj.select_set(True)
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath("%s/%s.glb" % (OUT, name)), export_format="GLB",
                              use_selection=True, export_yup=True, export_apply=True,
                              export_vertex_color="ACTIVE", export_cameras=False, export_lights=False)
    print("INFO", name, "tris", tris, "parts", len(exported))


def _vertex_material(name):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    material.use_backface_culling = True
    tree = material.node_tree
    attribute = tree.nodes.new("ShaderNodeVertexColor")
    attribute.layer_name = "Col"
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.9
    tree.links.new(attribute.outputs["Color"], shader.inputs["Base Color"])
    return material


def _flat_triangles(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY")
    bm.to_mesh(obj.data)
    bm.free()
    for poly in obj.data.polygons:
        poly.use_smooth = False


if not ONLY or ONLY == "prop_dog_stray_walk":
    export_parts("prop_dog_stray_walk", dog_walk_parts, WALK_JOINTS)
for prop_name, prop in (("prop_dog_stray_sleeping", dog), ("prop_flower_vase", flower_vase),
                        ("washbasin", washbasin), ("shop_baskets", shop_baskets)):
    if not ONLY or ONLY == prop_name:
        export(prop_name, prop)
