"""Numeric gates for bl-critic. Run in headless Blender; prints JSON, exits 1 on FAIL.

  blender --background --factory-startup --python gates.py -- --blend asset.blend \
      [--objects SM_A,SM_B] [--dims 0.6,0.4,1.3] [--dim-tol 0.05] [--max-tris 600] \
      [--allow-open SM_Plane,SM_Card] [--ref-front m_front.png] [--ref-side m_side.png] [--ref-top m_top.png] \
      [--iou-min 0.90] [--aspect-tol 0.03] [--out gates.json]

Checks (all on the evaluated meshes, i.e. after modifiers):
  dimensions   world bounding box X,Y,Z in metres within --dim-tol (relative) of --dims
  triangles    total <= --max-tris
  geometry     per object: loose vertices, loose edges (no face), non-manifold edges, zero-area faces,
               duplicate vertices (merge distance 1e-4 m). Objects in --allow-open may have open edges.
  silhouette   per --ref-* matte: orthographic Workbench silhouette from front (-Y), side (+X) or top (+Z),
               both masks cropped to their bounding boxes and resampled to 256 px; IoU >= --iou-min and
               bounding-box aspect ratio within --aspect-tol. Matte = filled shape on a plain background
               (polarity from the corners; leave a margin). Scale is NOT part of the IoU; the dimensions gate covers it.
"""
import argparse
import json
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector


def parse():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--blend")
    p.add_argument("--objects", default="")
    p.add_argument("--dims", default="")
    p.add_argument("--dim-tol", type=float, default=0.05)
    p.add_argument("--max-tris", type=int, default=0)
    p.add_argument("--allow-open", default="")
    p.add_argument("--ref-front")
    p.add_argument("--ref-side")
    p.add_argument("--ref-top")
    p.add_argument("--iou-min", type=float, default=0.90)
    p.add_argument("--aspect-tol", type=float, default=0.03)
    p.add_argument("--out", default="")
    return p.parse_args(argv)


def targets(names):
    if names:
        return [bpy.data.objects[n] for n in names.split(",")]
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.visible_get() and not o.hide_render]
    if not objs:
        sys.exit("no mesh objects")
    return objs


def evaluated_bm(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = ob.evaluated_get(dg).to_mesh()
    bm = bmesh.new()
    bm.from_mesh(me)
    ob.evaluated_get(dg).to_mesh_clear()
    return bm


def geometry_report(ob, allow_open):
    bm = evaluated_bm(ob)
    bm.verts.ensure_lookup_table()
    tris = sum(len(f.verts) - 2 for f in bm.faces)
    loose_v = sum(1 for v in bm.verts if not v.link_edges)
    loose_e = sum(1 for e in bm.edges if not e.link_faces)
    non_manifold = sum(1 for e in bm.edges if e.link_faces and not e.is_manifold)
    zero_area = sum(1 for f in bm.faces if f.calc_area() < 1e-10)
    dup = len(bmesh.ops.find_doubles(bm, verts=bm.verts, dist=1e-4)["targetmap"])
    bm.free()
    problems = []
    if loose_v:
        problems.append(f"{loose_v} loose vertices")
    if loose_e:
        problems.append(f"{loose_e} loose edges")
    if non_manifold and ob.name not in allow_open:
        problems.append(f"{non_manifold} non-manifold edges")
    if zero_area:
        problems.append(f"{zero_area} zero-area faces")
    if dup:
        problems.append(f"{dup} duplicate vertices")
    return {"object": ob.name, "tris": tris, "loose_verts": loose_v, "loose_edges": loose_e,
            "non_manifold_edges": non_manifold, "zero_area_faces": zero_area, "duplicate_verts": dup,
            "problems": problems}


def world_bbox(objs):
    pts = []
    dg = bpy.context.evaluated_depsgraph_get()
    for o in objs:
        ev = o.evaluated_get(dg)
        pts += [ev.matrix_world @ Vector(c) for c in ev.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def image_array(im):
    w, h = im.size
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    return a.reshape(h, w, 4)


def matte_mask(path):
    im = bpy.data.images.load(path)
    a = image_array(im)
    bpy.data.images.remove(im)
    lum = a[..., :3].mean(axis=2)
    if a[..., 3].min() < 0.5:                      # transparent background: alpha is the mask
        return a[..., 3] > 0.5
    k = 4   # background colour = median of the four corner patches (the matte needs a margin)
    corners = np.concatenate([lum[:k, :k].ravel(), lum[:k, -k:].ravel(), lum[-k:, :k].ravel(), lum[-k:, -k:].ravel()])
    bg_light = np.median(corners) > 0.5
    return lum < 0.5 if bg_light else lum > 0.5


def render_mask(objs, view, lo, hi, size=512):
    scene = bpy.context.scene
    for o in scene.objects:
        if o.type in {"MESH", "CURVE", "SURFACE", "META", "FONT"}:
            o.hide_render = o not in objs
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.display.render_aa = "OFF"
    sh = scene.display.shading
    sh.light, sh.color_type, sh.single_color = "FLAT", "SINGLE", (1, 1, 1)
    centre = (lo + hi) / 2
    cam_data = bpy.data.cameras.new("CAM_Gate")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max((hi - lo).length, 1e-3) * 1.05
    cam_data.clip_end = 1000.0
    cam = bpy.data.objects.new("CAM_Gate", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    d = {"front": (Vector((0, -1, 0)), (1.5707963, 0, 0)),
         "side": (Vector((1, 0, 0)), (1.5707963, 0, 1.5707963)),
         "top": (Vector((0, 0, 1)), (0, 0, 0))}[view]
    cam.location = centre + d[0] * (hi - lo).length * 2 + Vector((0, 0, 0))
    cam.rotation_euler = d[1]
    path = bpy.app.tempdir + f"gate_{view}.png"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path)
    mask = image_array(im)[..., 3] > 0.5
    bpy.data.images.remove(im)
    bpy.data.objects.remove(cam)
    bpy.data.cameras.remove(cam_data)
    return mask


def normalise(mask, n=256):
    ys, xs = np.nonzero(mask)
    if len(xs) == 0:
        return None, None
    crop = mask[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = crop.shape
    yi = (np.arange(n) * h / n).astype(int)
    xi = (np.arange(n) * w / n).astype(int)
    return crop[np.ix_(yi, xi)], w / h


def silhouette_gate(objs, view, matte_path, lo, hi, iou_min, aspect_tol):
    m_ref, a_ref = normalise(matte_mask(matte_path))
    m_mod, a_mod = normalise(render_mask(objs, view, lo, hi))
    if m_ref is None or m_mod is None:
        return {"view": view, "pass": False, "problems": ["empty mask"]}
    inter = np.logical_and(m_ref, m_mod).sum()
    union = np.logical_or(m_ref, m_mod).sum()
    iou = float(inter / union) if union else 0.0
    aspect_diff = abs(a_mod - a_ref) / a_ref
    return {"view": view, "iou": round(iou, 4), "aspect_model": round(a_mod, 4), "aspect_ref": round(a_ref, 4),
            "aspect_diff": round(float(aspect_diff), 4), "pass": iou >= iou_min and aspect_diff <= aspect_tol}


def main():
    a = parse()
    if a.blend:
        bpy.ops.wm.open_mainfile(filepath=a.blend)
    objs = targets(a.objects)
    allow_open = set(filter(None, a.allow_open.split(",")))
    result = {"checks": {}, "pass": True}

    lo, hi = world_bbox(objs)
    size = hi - lo
    dims = {"measured_m": [round(v, 4) for v in size]}
    if a.dims:
        target = [float(v) for v in a.dims.split(",")]
        err = [(m - t) / t if t else 0.0 for m, t in zip(size, target)]
        dims.update({"target_m": target, "error": [round(e, 4) for e in err],
                     "pass": all(abs(e) <= a.dim_tol for e in err)})
    result["checks"]["dimensions"] = dims

    geo = [geometry_report(o, allow_open) for o in objs]
    tris = sum(g["tris"] for g in geo)
    result["checks"]["triangles"] = {"total": tris, "max": a.max_tris or None,
                                      "pass": (tris <= a.max_tris) if a.max_tris else True}
    result["checks"]["geometry"] = {"objects": geo, "pass": not any(g["problems"] for g in geo)}

    sil = []
    for view, path in (("front", a.ref_front), ("side", a.ref_side), ("top", a.ref_top)):
        if path:
            sil.append(silhouette_gate(objs, view, path, lo, hi, a.iou_min, a.aspect_tol))
    if sil:
        result["checks"]["silhouette"] = {"views": sil, "pass": all(s["pass"] for s in sil)}

    result["pass"] = all(c.get("pass", True) for c in result["checks"].values())
    text = json.dumps(result, indent=1)
    print("##JSON##" + json.dumps(result))
    if a.out:
        with open(a.out, "w", encoding="utf-8") as f:
            f.write(text)
    sys.exit(0 if result["pass"] else 1)


main()
