# Reference image to low-poly model

A concept image becomes a model through fixed steps. Skipping the audit table is the main cause of bad results. No remote generators or paid services are used; everything runs locally in Blender and Python.

## 0. Views

Measure from orthographic views when you have them (front, side, back, top) - hand-drawn, blueprint, or supplied by the user. With only a three-quarter concept, proportions are estimates: say so in the report. The original concept stays the authority for style and colour.

## 1. Audit table (write before any code)

| Field | Example (wall torch) |
| --- | --- |
| Object and real size | wall torch, 1.45 m tall incl. flame, plate 0.45 x 1.0 m |
| Camera in the image | three-quarter front-left, elevation about 30 degrees |
| Parts, top-down, with primitive | flame (kit.flame), cup (lathe), gold rim + 8 studs (prism + kit.rivets), handle (tapered prism), arm + brace (rotated boxes), wall plate (sweep) |
| Proportions as ratios | cup diameter 0.5 x plate width; torch height 1.2 x plate height |
| Palette cells | iron, gold, red, stone, flame, coal |
| Symmetry | torch radial; plate mirror-X |
| Organic parts? | decide the route below |

Rules: 6-20 parts; each maps to `box / grid_box / prism / lathe / sweep / plate` or a `lpm_kit` builder (`banner, medallion, rivets, meander_band, block_course, flame, handle_arc, column, plinth_steps, wall_ring, ring_of`). Proportions as ratios first, then metres from one real size anchor.

## 2. Recipe

One part per table row, positioned in metres, colours from the palette; kit builders first, primitives second; never coplanar parts (sink at least 2 mm). `finish()` -> `collision_box()` -> `export_unity(..., glb=True)` (the GLB is what Godot takes).

## 3. Render and compare

```
render_views.py --ortho                              # front/side/back/top orthographic renders
compare_silhouette.py --ref <view>.png --render views/front.png
render_views.py --views quarter --yaw <deg> --quarter-elev <deg>   # optional: the concept's camera
```
Also look at the 5-view sheet: numbers cannot see colour or readability.

## 4. Iterate (max 3 rounds, one cause per round)

Overlay: red = reference only (missing volume), green = model only (extra volume). Fix the part with the biggest area; typical causes are wrong overall aspect, a missing part, a part too small, camera yaw off by 90 degrees.

## 5. Accept

| Reference type | Silhouette IoU | Aspect diff | Plus |
| --- | ---: | ---: | --- |
| Hand-drawn orthographic front/side | >= 0.90 | <= 3% | gates PASS |
| Ortho views derived from a concept | >= 0.85 | <= 5% | gates PASS, sheet reads as the object |
| Three-quarter concept only | >= 0.75 | <= 5% | parts and colours present |

Three-quarter references cannot reach ortho-level IoU; judge them by the audit table and sheet. Deliver `.blend`, `.glb` (and `.fbx` if needed), textures, sheet, overlay, gate report, asset card.

## Organic parts (animals, faces, figures)

**Route A - faceted primitives** (`kit.blob / wedge / limb` + lathe): fast and cheap, reads as the animal's pose, not its likeness.

**Route B - visual hull** from orthographic masks (`shape_from_views.py` -> `hull_to_lowpoly.py`): the masks are extruded through a voxel grid and intersected, the surface is extracted with marching cubes, smoothed, decimated to the budget and flat-shaded, and imported into the recipe as a part carrying a palette cell (`lpm_color`).

```
python scripts/shape_from_views.py --front T/x_front.png --side T/x_side.png --back T/x_back.png --height 1.7 --res 160 --dilate 1 --mirror --out hull/x_hull.obj
python scripts/bl.py --script scripts/hull_to_lowpoly.py -- --obj hull/x_hull.obj --budget 1400 --smooth 10 --planar 8 --out hull/x_lp.blend
```
Needs `scikit-image` in the host Python. A hull cannot make concavities (eye sockets, mouth): add them as primitives (20 triangles, 5 minutes). `--mirror` enforces symmetry from the better half; `--dilate 1-2` keeps thin parts.

**Externally supplied mesh** (you obtained a model elsewhere and have the right to use it): `gen_to_lowpoly.py` orients (front = -Y), scales to a real height, merges doubles, decimates to a budget keeping UVs and exports `.blend/.fbx`; `gltf_pbr_to_unity.py` converts a glTF PBR set to BaseColor/Normal/MaskMap. Check the licence first.

## Exact reproduction from a multi-view sheet (calibrated hull + projective texture)

When the brief is "match this reference sheet" and the views are consistent:

| Step | Script | Purpose |
| --- | --- | --- |
| 1 | `register_views.py` | one frame for all views (same height, base line, centre); reports consistency |
| 2 | `calibrate_elevation.py` | finds the camera elevation of a non-level concept sheet (hold-one-out carving) |
| 3 | `exact_hull.py` | tilt-aware visual hull; writes `hull.npz` and `frame.json` (world-image mapping) |
| 4 | `hull_prep.py` | marching cubes -> weld -> planar + collapse decimation to budget. Load the `.npz` directly; do not round-trip through OBJ/FBX (axis conversions rotate the model) |
| 5a | `bake_registered.py` | projects views with `frame.json` and bakes one atlas (view weight `max(0, N.d)^k`); seamless, the default. `--fit-mesh` overwrites `frame.json` |
| 5b | `atlas_from_views.py` | 2x2 atlas with a dominant quadrant per face; 1:1 texels, hard seams |
| 6 | `pbr_from_basecolor.py` | classifies metal from baked colour -> MaskMap + `materials.json` |
| 7 | `wire_pbr_export.py` | wires maps, adds a box collider, exports (Unity FBX layout; use the GLB for Godot) |
| check | `render_ref_views.py` + `score_views.py` | render from the reference cameras (unlit) and score; use `--raw` so bounding-box normalisation does not hide a 2% silhouette error |

Held-out test (mandatory): a reconstruction scored only on its own input views is not evaluated. Keep one view out (`find_view.py` finds the camera of a held-out reference, then `score_views.py`) and report both the training-view and the held-out numbers. Hulls suit silhouette-locked props; figures seen from arbitrary angles need more views (8-16 angles: `render_n_views.py`, `hull_n_views.py`) or hand modelling. Mirror one half (`hull_prep.py --mirror`) rather than unioning a shape with its mirror. Flat shading with large facets (`--planar2 8 --flat`) matches the style.

## PBR = definitions only

Every colour is a palette cell `(name, baseColor, metallic, roughness[, emission])`; `export_unity()` writes `<Name>.materials.json` next to the palette PNGs. No texture generation, no baking for palette assets.
