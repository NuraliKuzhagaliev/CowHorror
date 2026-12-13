---
name: bl-reference-modeling
description: "Model a recognizable real-world object in Blender from reference images with correct proportions, 3D form and polygon topology (not stacked primitives or a flat extrusion). Picks a construction strategy (revolve, mirror, array, freeform) and gates every phase on measured dimensions, silhouette IoU and form taper."
---

# Reference modeling

Real objects look real because proportions, silhouettes from every angle, and 3D form (how the cross-section changes along the length) are right. Blockout is a starting point, never the deliverable; a matched silhouette is half done until the form is right. Phases are gated by numbers; renders only locate the next fix.

For a game asset with budgets, UVs, LODs and export use `blender-image-to-3d` as the driver (or `blender-lpm-skill` for palette low poly) and use this skill for the form stage. Style rules: `bl-lowpoly-style` etc. Final review loop: `bl-critic`. Brief template: `../references/reference-brief.md`.

## Running

Helpers are in `scripts/`; they run inside Blender through `execute_blender_code` (MCP) or a Text-editor/headless script. Each MCP call is an independent exec, so load helpers at the top of every call and `print()` results:

```python
import os; S = os.path.abspath(".claude/skills/bl-reference-modeling/scripts")  # adjust to the install dir
exec(open(S + "/set_ortho_view.py").read())
exec(open(S + "/silhouette_metrics.py").read())    # dim_gate
exec(open(S + "/blender_ref.py").read())           # reference setup, measurement, box library
```

`set_ortho_view`, `zoom_region` and `overlay_view` need a GUI viewport; in `--background` runs use `render_review.py`/`gates.py` from `bl-critic` for views and silhouette checks. Offline helpers (`trace_profile.py`, `sdf_mesher.py`) run in normal Python with `numpy scipy pillow opencv-python-headless scikit-image` installed.

## Conventions

- 1 Blender unit = 1 m, real size (handheld 0.1-0.3 m, chair 0.8 m, car 4 m). Default helper orientation: primary axis +X, up +Z, width Y, centred on Y=0. Record the subject's orientation and refer to axes by role.
- One reference view is the primary silhouette (usually the side); lock it first, bring the others into agreement in the form pass.

| Reference | Image plane | Ortho view (`set_ortho_view`) |
|-----------|-------------|-------------------------------|
| Side / primary profile | XZ | `FRONT` |
| Top / plan | XY | `TOP` |
| Front / end | YZ | `RIGHT` |

- Keep reference images and masks in `references/` next to the .blend; calibrate each view independently.

## Numeric gate (numbers decide "done")

A phase advances only when the checks relevant to it pass:

- Dimensional: `dim_gate(part, target_len, target_height, tol=0.05)` passed for every part (each span within 5%).
- Silhouette: `silhouette_iou([...], mask, ref_empty=...)` >= 0.90 per reference view that has a filled mask.
- Form taper: `extent_profile(obj, along=<primary>, measure=<secondary>)` where a view has no mask.
- Landmark: `landmark_delta(feature, target)` for interior features no silhouette contains.
- Regression: the already matched primary silhouette must not drop while working other axes.

Report raw numbers each time ("length 0.215 vs 0.204 = +5.6%, IoU 0.83"). No verdict words at the critique step: write a structured delta list (region, direction, approximate magnitude), fix the largest delta, repeat. Then have a fresh subagent critique zoomed crops (`zoom_region(...)`) one region at a time (full-frame renders hide 5 mm errors); the whole loop is described in `bl-critic`.

## Phase 0: research, setup, strategy

1. Get orthographic blueprints (patent drawings, blueprint sites, square-on product photos on plain background). Perspective photos make models loose. The user supplies or approves sources; download only through the user's own browser/tools, not from scripts.
2. Pin real dimensions as gate targets (overall and per part, in metres).
3. Record orientation and which ortho view matches which image.
4. Decide the construction strategy from the references, in order: circular cross-sections -> revolution (`add_screw` on a half profile); repeated units -> `add_radial_array` / `add_linear_array`; silhouette mirrors across a plane -> `add_mirror` (validate with `silhouette_symmetry(mask, axis)` >= 0.95); otherwise model the full form. Never assume symmetry the references do not show.
5. Choose the topology target and state it: bevel + weighted normals (game default) or subdivision cage (higher fidelity).
6. Load references at true scale: `add_reference(path, axis, size, opacity)` or the pixel-precise `measure_extent` -> `calibrate_ppm` -> `add_ref_empty`; offset empties off the model plane.
7. Verify alignment (wireframe box at real dimensions fills the drawing).
8. Build a filled silhouette mask per view (dark shape on light, same framing). For photos on a plain background `trace_profile.mask_from_photo()`; `Frame.from_span()` calibrates pixels per metre.

## Phase 1: blockout (primitives allowed)

Major masses as primitives matched to the drawing in ortho (`box`, `shear_z` for raked forms, booleans for big cutouts). Gate: `dim_gate` passed on every mass. Not finished while the model is separable boxes.

## Phase 2: primary silhouette (new primitives banned)

Refine in edit mode with bmesh (more reliable than `bpy.ops.mesh.*` headless). Revolution: model the half profile and screw. Mirror: build half, weld centre verts, mirror. Array: one unit. Otherwise trace the silhouette from the mask (`trace_profile.trace`, Douglas-Peucker 1-2 px), extrude, bevel hard edges. Molded or organic parts: SDF inflate (`references/sdf-molded-parts.md`). Allowed: extrude, inset, loop cut, bevel, knife, bridge, direct vertex placement.

## Phase 3: 3D form

Strategy decides: revolution -> refine the profile; array -> work on the unit cell; mirror/freeform -> the mesh is a prism, differentiate it:
1. Loop cuts at section transitions (spacing controls hard edge vs taper).
2. Envelope: match the second length-containing view; gate with `extent_profile` and that view's IoU (the step that removes the uniform slab).
3. Cross-section: match the end view; for varying sections loft/bridge edge loops between key stations.
4. Compound organic swells last.
Re-check the primary IoU after every step; verify seams with `mesh_report` (loose/non-manifold at mirror plane, screw ends, array joins). Recipes: `references/edit-mode-techniques.md`.

## Phase 4: detail and negative space

Booleans for holes and recesses; align the cutter to the reference BEFORE applying (overlay, IoU of the opening); cut the whole opening and model inner elements as separate objects; apply, then limited-dissolve and clean topology. New non-manifold edges after a cut come from a self-touching profile or over-aggressive dissolve.

## Phase 5: final QA and finish

- Gates once more: all dims passed, IoU >= 0.90 on every masked view, `extent_profile` on unmasked views, landmarks in tolerance.
- `mesh_report` on every object: minimal ngons, no unintended non-manifold edges, loose verts 0, tris within budget.
- Finish only after topology is clean: `add_bevel(obj, width, segments, limit='ANGLE')` (small width, 2-3 segments, angle- or weight-limited, never blanket, never before booleans) then `finish_shading(obj)` (smooth + sharp-by-angle + Weighted Normal). Curved surfaces are form (Phase 3), not bevel.
- Materials to match the reference; scale-aware lighting (a 0.2 m subject needs about 1/100 the usual wattage): `references/materials-and-rendering.md`. Only Principled BSDF + textures survive glTF export.
- Fresh-eyes review from 5 angles plus the IoU diff (`bl-critic`); verify each claim against the numbers.

## Helpers (`scripts/`)

| File | Function |
|------|----------|
| `set_ortho_view.py` | `set_ortho_view(axis, focus_object=None, xray=None)` - snap to an ortho view (GUI) |
| `silhouette_metrics.py` | `silhouette_metrics`, `dim_gate` - proportion gate, no images |
| `silhouette_iou.py` | `silhouette_iou(names, mask, ref_empty=...)` - contour gate with diff overlay |
| `extent_profile.py` | cross-extent along the primary axis (taper gate) |
| `symmetry.py` | `add_mirror`, `add_screw`, `add_radial_array`, `add_linear_array`, `make_offset_empty`, `silhouette_symmetry` |
| `landmark.py` | `landmark`, `landmark_delta` - coordinate gate |
| `bevel.py`, `finish_shading.py` | `add_bevel`, `finish_shading` |
| `zoom_region.py` | crop a view region for critics (GUI) |
| `mesh_report.py` | verts/faces, tris/quads/ngons, non-manifold, loose verts |
| `add_reference.py`, `blender_ref.py` | reference loading, calibration, silhouette sampling, box primitives |
| `trace_profile.py`, `sdf_mesher.py`, `import_npz.py` | offline mask/trace tools and SDF meshing, `.npz` import |

## Gotchas

- Judge in ortho; perspective is the main cause of loose models.
- Validate symmetry before committing; secondary-axis edits must not move the primary silhouette (watch the pivot).
- `image.pixels` is bottom-up RGBA floats (helpers flip rows). Image empties: `empty_image_offset=(-0.5,-0.5)` centres the origin.
- Shear, do not rotate, for slanted features with horizontal edges. Apply and clean booleans immediately.
- Keep the build as re-runnable scripts (`build_*.py` plus `rebuild_all.py`) so upstream fixes propagate.
- Stippling and knurling in photos create ridges in traced outlines; smooth the mask first.
- Long renders over MCP time out; save and render with `blender -b file.blend -a` in a background shell.
- Blender 5.x: do not use removed mesh auto-smooth; Principled input names unchanged; `Material.use_nodes` is deprecated.
