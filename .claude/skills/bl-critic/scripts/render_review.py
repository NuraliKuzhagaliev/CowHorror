"""Render the review set for bl-critic: 6 views + 1 close-up, in clay and in colour.

Run inside headless Blender (Workbench, no GPU needed):

  blender --background --factory-startup --python render_review.py -- \
      --blend asset.blend --out review/round1 [--objects SM_Crate_01,SM_Crate_02] \
      [--size 640x360] [--closeup 0,-0.4,0.9,0.25] [--color-type MATERIAL|TEXTURE|VERTEX]

Writes <out>/{clay,color}_{front,back,left,right,top,threequarter,closeup}.png and
<out>/sheet_clay.png, <out>/sheet_color.png (4x2 contact sheets). Prints one JSON line.

--objects   comma separated object names to review (default: every visible mesh object)
--closeup   x,y,z,radius in metres: camera looks at that point from the front-right. Default: the
            upper front quarter of the bounding box. Pick the most detailed area.
--color-type  Workbench colour source for the colour pass. TEXTURE shows image textures
            (PS1 assets), VERTEX shows the active colour attribute, MATERIAL shows material colour.
Front = the side seen from -Y (Blender front view), right = seen from +X, top = from +Z.
"""
import argparse
import json
import math
import sys

import bpy
import numpy as np
from mathutils import Vector

VIEWS = {  # name: (direction from the target to the camera, up hint)
    "front": (Vector((0, -1, 0)), "Z"),
    "back": (Vector((0, 1, 0)), "Z"),
    "left": (Vector((-1, 0, 0)), "Z"),
    "right": (Vector((1, 0, 0)), "Z"),
    "top": (Vector((0, 0, 1)), "Y"),
    "threequarter": (Vector((0.62, -0.62, 0.48)).normalized(), "Z"),
}


def parse():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--blend")
    p.add_argument("--out", required=True)
    p.add_argument("--objects", default="")
    p.add_argument("--size", default="640x360")
    p.add_argument("--closeup", default="")
    p.add_argument("--color-type", default="MATERIAL", choices=["MATERIAL", "TEXTURE", "VERTEX", "OBJECT"])
    return p.parse_args(argv)


def targets(names):
    if names:
        objs = [bpy.data.objects[n] for n in names.split(",")]
    else:
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.hide_render and o.visible_get()]
    if not objs:
        sys.exit("no mesh objects to review")
    return objs


def world_bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def make_camera(scene):
    cam_data = bpy.data.cameras.new("CAM_Review")
    cam = bpy.data.objects.new("CAM_Review", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam


def aim(cam, target, direction, dist, up):
    cam.location = target + direction * dist
    look = (target - cam.location).normalized()
    if abs(look.z) > 0.999:   # straight down: image up = +Y
        cam.rotation_euler = (0.0, 0.0, 0.0)
    else:                     # camera -Z looks at the target, camera +Y stays as close to world +Z as possible
        cam.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()


def render(scene, path):
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def sheet(paths, out, tile):
    imgs = []
    for p in paths:
        im = bpy.data.images.load(p)
        w, h = im.size
        a = np.empty(w * h * 4, dtype=np.float32)
        im.pixels.foreach_get(a)
        imgs.append(a.reshape(h, w, 4))
        bpy.data.images.remove(im)
    h, w = imgs[0].shape[:2]
    cols, rows = 4, 2
    canvas = np.ones((h * rows, w * cols, 4), dtype=np.float32)
    for i, a in enumerate(imgs):
        r, c = divmod(i, cols)
        canvas[(rows - 1 - r) * h:(rows - r) * h, c * w:(c + 1) * w] = a   # bottom-up storage
    out_im = bpy.data.images.new("sheet", w * cols, h * rows, alpha=False)
    out_im.pixels.foreach_set(canvas.reshape(-1))
    out_im.filepath_raw = out
    out_im.file_format = "PNG"
    out_im.save()
    bpy.data.images.remove(out_im)


def main():
    a = parse()
    if a.blend:
        bpy.ops.wm.open_mainfile(filepath=a.blend)
    scene = bpy.context.scene
    objs = targets(a.objects)
    keep = set(objs)
    for o in scene.objects:
        if o.type in {"MESH", "CURVE", "SURFACE", "META", "FONT"} and o not in keep:
            o.hide_render = True
    w, h = (int(v) for v in a.size.lower().split("x"))
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = w, h, 100
    scene.render.image_settings.file_format = "PNG"
    scene.display.render_aa = "OFF" if w <= 640 else "8"
    sh = scene.display.shading
    sh.light = "STUDIO"
    sh.show_cavity = False
    sh.show_shadows = False
    if scene.world is None:
        scene.world = bpy.data.worlds.new("World")
    scene.world.color = (0.18, 0.18, 0.2)

    lo, hi = world_bounds(objs)
    centre = (lo + hi) / 2
    radius = max((hi - lo).length / 2, 1e-3)
    cam = make_camera(scene)
    cam.data.lens = 50
    half = math.atan(18.0 / 50.0 * min(1.0, h / w)) if w >= h else math.atan(18.0 / 50.0 * min(1.0, w / h))
    fit = radius / math.sin(half) * 1.1

    if a.closeup:
        cx, cy, cz, cr = (float(v) for v in a.closeup.split(","))
        cu_target, cu_radius = Vector((cx, cy, cz)), max(cr, 1e-3)
    else:
        cu_target = Vector((centre.x, lo.y, lo.z + (hi.z - lo.z) * 0.72))
        cu_radius = max((hi - lo).length * 0.2, 1e-3)

    written = []
    for mode in ("clay", "color"):
        if mode == "clay":
            sh.color_type, sh.single_color = "SINGLE", (0.72, 0.72, 0.72)
        else:
            sh.color_type = a.color_type
        paths = []
        for name, (d, up) in VIEWS.items():
            aim(cam, centre, d, fit, up)
            p = f"{a.out}/{mode}_{name}.png"
            render(scene, p)
            paths.append(p)
        side_dir = Vector((0.45, -0.85, 0.28)).normalized()
        aim(cam, cu_target, side_dir, cu_radius / math.sin(half) * 1.1, "Z")
        p = f"{a.out}/{mode}_closeup.png"
        render(scene, p)
        paths.append(p)
        paths.append(paths[0])   # 8th tile: repeat front so the 4x2 sheet has no empty cell
        sheet(paths, f"{a.out}/sheet_{mode}.png", (w, h))
        written += paths[:-1]
    print("##JSON##" + json.dumps({"out": a.out, "files": written, "bbox_m": [round(v, 4) for v in (hi - lo)]}))


main()
