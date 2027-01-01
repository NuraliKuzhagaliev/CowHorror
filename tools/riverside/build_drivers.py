"""The people in the cars of the riverside maps: three drivers, hands on the wheel, and two who sit beside them.
Seen for a second through the side glass from the bike path, so: low poly, flat shaded, vertex colours only, down to the knees.

    blender -b --factory-startup -P tools/riverside/build_drivers.py -- [out.glb] [preview.png]
Run from the project root. Writes one .glb with five meshes (default assets/vehicles/models/veh_people.glb).
Frame (Blender, Z up; Godot gets x, z, -y): the car drives along +X, the origin is the middle of the steering wheel, which
every car of the set has 0.45 m over its seat (game/riverside/car_people.gd puts them there).
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else "assets/vehicles/models/veh_people.glb"
PREVIEW = ARGS[1] if len(ARGS) > 1 else ""

SKIN = (176, 128, 96)
PALE = (196, 150, 118)
EYES = (26, 20, 20)
# name: skin, shirt, trousers, hair, what is on the head, moustache, drives
PEOPLE = {
    "driver_grey": (SKIN, (122, 124, 128), (48, 50, 60), (28, 24, 24), "short", True, True),
    "driver_cap": (SKIN, (104, 74, 48), (58, 54, 48), (62, 62, 66), "cap", False, True),
    "driver_bob": (PALE, (44, 112, 112), (40, 42, 58), (64, 34, 26), "bob", False, True),
    "beside_scarf": (PALE, (118, 52, 66), (60, 48, 62), (196, 176, 150), "scarf", False, False),
    "beside_young": (SKIN, (168, 132, 52), (52, 62, 84), (24, 20, 20), "short", False, False),
}


def linear(value):
    value = min(value, 255.0) / 255.0
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


class Body:
    def __init__(self):
        self.bm = bmesh.new()
        self.layer = self.bm.loops.layers.float_color.new("Col")

    def faces(self, corners, quads, colour):
        verts = [self.bm.verts.new(c) for c in corners]
        for quad in quads:
            face = self.bm.faces.new([verts[i] for i in quad])
            shade = random.uniform(0.9, 1.08)
            for loop in face.loops:
                loop[self.layer] = (*[linear(c * shade) for c in colour], 1.0)

    def rings(self, rings, colour, bottom=True, top=True):
        """A closed skin over rings of equally many corners, from the lowest up."""
        count = len(rings[0])
        quads = []
        for level in range(len(rings) - 1):
            for i in range(count):
                j = (i + 1) % count
                quads.append((level * count + i, level * count + j, (level + 1) * count + j, (level + 1) * count + i))
        if bottom:
            quads.append(tuple(reversed(range(count))))
        if top:
            quads.append(tuple((len(rings) - 1) * count + i for i in range(count)))
        self.faces([c for ring in rings for c in ring], quads, colour)

    def limb(self, a, b, wide_a, wide_b, colour):
        """A four-sided bar from a to b."""
        a, b = Vector(a), Vector(b)
        turn = (b - a).normalized().to_track_quat("Z", "Y").to_matrix()
        ring = lambda at, wide: [at + turn @ Vector((x * wide / 2, y * wide / 2, 0)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self.rings([ring(a, wide_a), ring(b, wide_b)], colour)


def oval(x, z, deep, wide, back=1.0):
    """Six corners round (x, 0) at height z: pointed neither to the front nor to the back."""
    d, w = deep / 2, wide / 2
    return [(x + d, -w * 0.5, z), (x + d, w * 0.5, z), (x, w, z), (x - d * back, w * 0.5, z), (x - d * back, -w * 0.5, z), (x, -w, z)]


def person(skin, shirt, trousers, hair, head_is, moustache, drives):
    body = Body()
    body.rings([oval(-0.50, -0.45, 0.24, 0.34), oval(-0.49, -0.20, 0.23, 0.36), oval(-0.45, 0.04, 0.24, 0.44), oval(-0.45, 0.12, 0.13, 0.24)], shirt)
    body.rings([oval(-0.44, 0.10, 0.10, 0.11), oval(-0.42, 0.19, 0.10, 0.11)], skin, False, False)
    # The head: chin, cheeks, brow, crown.
    x = -0.405
    body.rings([oval(x + 0.01, 0.165, 0.11, 0.09), oval(x, 0.22, 0.17, 0.145), oval(x, 0.31, 0.18, 0.155), oval(x - 0.01, 0.37, 0.13, 0.12)], skin)
    for side in (-1, 1):
        y = side * 0.036
        face = lambda front, low, high, wide, colour: body.faces(
            [(x + front, y - wide, low), (x + front, y + wide, low), (x + front - 0.004, y + wide, high), (x + front - 0.004, y - wide, high)],
            [(0, 1, 2, 3)], colour)
        face(0.093, 0.262, 0.284, 0.015, EYES)
        face(0.094, 0.292, 0.303, 0.021, tuple(c * 0.6 for c in hair) if head_is != "scarf" else EYES)
    body.limb((x + 0.082, 0, 0.272), (x + 0.112, 0, 0.232), 0.016, 0.032, tuple(c * 0.95 for c in skin))
    if moustache:
        body.faces([(x + 0.096, -0.038, 0.212), (x + 0.096, 0.038, 0.212), (x + 0.100, 0.03, 0.228), (x + 0.100, -0.03, 0.228)], [(0, 1, 2, 3)], hair)
    else:
        body.faces([(x + 0.091, -0.024, 0.205), (x + 0.091, 0.024, 0.205), (x + 0.092, 0.024, 0.213), (x + 0.092, -0.024, 0.213)], [(0, 1, 2, 3)], (120, 62, 56))
    if head_is == "short":
        body.rings([oval(x - 0.035, 0.24, 0.13, 0.165), oval(x - 0.025, 0.32, 0.17, 0.175), oval(x - 0.012, 0.385, 0.15, 0.14)], hair)
    elif head_is == "cap":
        body.rings([oval(x - 0.03, 0.27, 0.14, 0.165), oval(x - 0.02, 0.315, 0.18, 0.175)], hair, True, False)
        body.rings([oval(x, 0.315, 0.20, 0.185), oval(x - 0.005, 0.385, 0.15, 0.15)], (54, 58, 66))
        body.faces([(x + 0.09, -0.07, 0.318), (x + 0.17, -0.05, 0.305), (x + 0.17, 0.05, 0.305), (x + 0.09, 0.07, 0.318)], [(0, 1, 2, 3), (3, 2, 1, 0)][:1], (44, 46, 54))
        body.faces([(x + 0.09, -0.07, 0.314), (x + 0.17, -0.05, 0.301), (x + 0.17, 0.05, 0.301), (x + 0.09, 0.07, 0.314)], [(3, 2, 1, 0)], (30, 32, 38))
    elif head_is == "bob":
        body.rings([oval(x - 0.045, 0.155, 0.12, 0.19), oval(x - 0.035, 0.25, 0.15, 0.20), oval(x - 0.02, 0.33, 0.19, 0.185), oval(x - 0.012, 0.392, 0.13, 0.13)], hair)
        body.faces([(x + 0.096, -0.055, 0.315), (x + 0.096, 0.055, 0.315), (x + 0.07, 0.05, 0.35), (x + 0.07, -0.05, 0.35)], [(0, 1, 2, 3)], hair)
    else:
        body.rings([oval(x - 0.04, 0.10, 0.15, 0.22), oval(x - 0.035, 0.24, 0.17, 0.20), oval(x - 0.015, 0.335, 0.19, 0.18), oval(x - 0.015, 0.395, 0.13, 0.12)], hair)
    for side in (-1, 1):
        shoulder = (-0.45, side * 0.20, 0.06)
        elbow = (-0.24, side * 0.27, -0.17) if drives else (-0.40, side * 0.25, -0.20)
        # On the rim of the wheel, at ten to two.
        hand = (-0.01, side * 0.175, 0.06) if drives else (-0.17, side * 0.07, -0.29)
        body.limb(shoulder, elbow, 0.12, 0.095, shirt)
        body.limb(elbow, hand, 0.09, 0.06, shirt if head_is != "short" else skin)
        to = (Vector(hand) - Vector(elbow)).normalized()
        body.limb(Vector(hand) - to * 0.01, Vector(hand) + to * 0.075, 0.07, 0.06, skin)
        body.limb((-0.48, side * 0.095, -0.38), (-0.06, side * 0.11, -0.34), 0.16, 0.13, trousers)
    bmesh.ops.triangulate(body.bm, faces=body.bm.faces[:])
    return body.bm


def material():
    made = bpy.data.materials.new("mat_veh_people")
    made.use_nodes = True
    made.use_backface_culling = True
    tree = made.node_tree
    attribute = tree.nodes.new("ShaderNodeVertexColor")
    attribute.layer_name = "Col"
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 1.0
    tree.links.new(attribute.outputs["Color"], shader.inputs["Base Color"])
    return made


bpy.ops.wm.read_factory_settings(use_empty=True)
look = material()
for name, given in PEOPLE.items():
    random.seed(name)
    mesh = bpy.data.meshes.new("veh_people_" + name)
    bm = person(*given)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(look)
    mesh.color_attributes.active_color_index = 0
    obj = bpy.data.objects.new("veh_people_" + name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.select_set(True)
    size = obj.dimensions
    print("INFO", name, "tris", len(mesh.polygons), "size", [round(v, 3) for v in size], "top", round(max(v.co.z for v in mesh.vertices), 3))
bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", use_selection=True, export_yup=True, export_apply=True,
                          export_vertex_color="MATERIAL", export_cameras=False, export_lights=False)

if PREVIEW:
    scene = bpy.context.scene
    for index, obj in enumerate(o for o in scene.objects if o.type == "MESH"):
        obj.location.y = (index - 2) * -0.9
        twin = obj.copy()
        twin.location.z = -1.1
        twin.rotation_euler.z = math.radians(-65)
        bpy.context.collection.objects.link(twin)
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    bpy.context.collection.objects.link(camera)
    camera.location = (6.0, 0.0, 0.3)
    camera.rotation_euler = (Vector((-0.2, 0, -0.6)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 45
    scene.camera = camera
    scene.render.engine = "CYCLES"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "VERTEX"
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720
    scene.render.filepath = os.path.abspath(PREVIEW)
    bpy.ops.render.render(write_still=True)
