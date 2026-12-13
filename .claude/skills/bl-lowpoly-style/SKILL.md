---
name: bl-lowpoly-style
description: "Use for any low-poly, PS1 or stylized-clean 3D asset request. Two modes: PS1 (128-256 px nearest textures, vertex colours, flat shading for Godot) and Premium (clean low poly with palette or small atlas). Concrete budgets, shading, texel density and Blender settings."
---

# Low poly (PS1 and premium)

Silhouette first, every triangle earns its place, atmosphere comes from lighting and fog. Pick the mode in the brief; budgets in `../references/polycount-budgets.md` (profile P for PS1, L for premium).

## Mode PS1 (default for CowHorror)

The Godot shader does the "PS1 effects"; Blender delivers clean, simple data.

| Effect | Where | What Blender must deliver |
|--------|-------|---------------------------|
| Affine texture warp | Godot shader (UV * w, divide in fragment) | nothing; but keep large faces (> ~6 m) subdivided if they will be warped |
| Vertex snapping / jitter | Godot shader (snap clip-space xy to a 320x180-class grid) | nothing; do not pre-snap vertices to a grid unless you want it baked into the model (optional: round to 0.01-0.05 m) |
| No texture filtering | Godot material (`texture_filter` nearest) | power-of-two textures, no mipmap reliance |
| Limited colour depth / dither | Godot post shader | palette-limited textures |
| Per-vertex colour | glTF `COLOR_0` | colour attribute named `Color`, exported (see `bl-godot-export`) |

Rules:
- Triangles: props 30-600, hero props up to 1,500, creatures 500-2,500, room pieces 20-300 each (profile P).
- Textures 64 / 128 / 256 px, never above 256 on one prop (512 for a shared kit atlas). 16-64 colours. Hand-painted or posterised; dither gradients; no normal / roughness / AO maps.
- Texel density: about 64-128 px per metre on props, 32-64 px/m on walls and floors. Reason: at 640x360 and about 75 degrees vertical FOV, one screen pixel is roughly 0.85 cm at 2 m, so more than ~120 px/m is wasted. Keep density uniform inside one asset so texels do not swim.
- UVs: islands snapped to texel boundaries where cheap, 1-2 px padding; 0-1 space; tiling surfaces tile with an integer repeat. Overlap mirrored halves to save space.
- Shading: flat (every face `use_smooth = False`). Variation and baked light/AO go into vertex colours, not extra textures. Sharp edges only; no bevel modifier, no subdivision, no weighted-normal stack. Triangles are fine.
- Materials: one Principled BSDF with base colour = image texture (interpolation `Closest`) multiplied by the `Color` attribute if used; roughness 1, specular low. No procedural nodes in the exported material. Emissive only for lamps and screens.
- Geometry: merge coplanar faces, delete hidden faces, thick walls are single planes where the camera cannot see the back, intersect parts instead of welding them, no micro detail (< 3 cm). Characters and creatures: chunky, minimal faces, 1 bone chain per limb.
- Lighting recipe for review renders (not the game): one sun or point light at low energy plus a dark neutral world colour, no HDRI, no soft shadows; Workbench flat or EEVEE at 640x360 with anti-aliasing off (`scene.display.render_aa = 'OFF'` for Workbench). Fog is added in Godot (see `gd-3d-essentials`); in the review render put a mist colour equal to the darkest palette tone.

## Mode Premium

- Triangles per profile L. One material per asset: either a palette image (8x8 to 16x16 cells, `Closest`, each face UV in the middle of a cell) or a 256-1,024 px painted atlas.
- Shading: flat, or smooth with a 30-60 degree auto-smooth equivalent only on organic parts. Bevels: 0 or 1 segment on silhouette-defining hard edges. No subdivision. Facets: 6-8 sides for small cylinders, 10-16 for hero shafts, domes, wheels.
- Palette: 8-16 colours per family; pair each hue with a darker shade for recesses (cheap fake AO); saturation moderate on big areas, saturated only on accents; keep 15 or more points of value difference between adjacent parts.
- Light: three-point or a single sun with a hard shadow edge, soft ambient. Rim light helps the silhouette read.
- Real-scale build from primitives with a fixed budget and automatic gates: `blender-lpm-skill`.

## Silhouette test (both modes)

1. Assign one flat dark material, clay-render the front, side and 3/4 views at the size the object has on screen (about 128 px high for props at 3 m).
2. The object must be identifiable. If not, change the shape or proportions, do not add detail.

## Checks before handoff

- Tris within profile, texture size and count within profile, flat shading verified (`all(not p.use_smooth for p in mesh.polygons)`), image interpolation `Closest`, no `.001` names, origin at pivot.
- Snippets for texture, vertex colours, flat shading and grid snapping: `references/blender-recipes.md`.
- Export: `bl-godot-export`. Godot shader: `gd-shader-basics`.
