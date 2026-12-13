---
name: bl-godot-export
description: "Export a Blender 5.x asset to Godot 4.x as GLB with correct axes, scale, vertex colours, materials, animation clips and collision import hints, plus a verification checklist. Settings verified against the Blender 5.3 glTF exporter and the Godot import docs."
---

# Blender to Godot export

GLB first. Pre-flight: `../references/validation-checklist.md` passes. Names and import hints: `../references/naming-conventions.md`; collisions: `bl-collision-proxy`. Godot-side import and PS1 shader: `gd-assets-pipeline`, `gd-shader-basics`. Re-import check: `blender-interchange-qa`.

## Format choice

| Case | Format |
|------|--------|
| Default | `.glb` (single file, embedded textures) |
| Textures edited outside, text diffs in git | `.gltf` + `.bin` + textures (`GLTF_SEPARATE`) |
| Quick iteration | save `.blend` into the project (Godot calls Blender's glTF export; needs Blender 3.0+, set Editor Settings > FileSystem > Import > Blender > Blender Path; not available in the web/Android editors; every team member needs Blender) |
| FBX | only if forced; Godot 4.3+ uses ufbx by default |

## Conventions (checked against docs)

- Units: 1 unit = 1 m on both sides; apply scale in Blender, keep Godot import scale 1.
- Axes: Blender Z-up becomes glTF/Godot Y-up with the exporter default `export_yup=True`. A model whose front faces -Y in Blender faces +Z in Godot (glTF convention). Godot's "forward" is -Z, so in code use `look_at(target, Vector3.UP, true)` (the last argument is `use_model_front`) or rotate the instance root 180 degrees.
- Origin = pivot per `bl-prop-artist` rules; apply transforms before export.

## Export call (Blender 5.3; option names verified in the exporter source)

```python
bpy.ops.export_scene.gltf(
    filepath="//export/SM_Crate_01.glb", export_format='GLB', use_selection=True,
    export_apply=True,                 # apply modifiers (off by default)
    export_yup=True,
    export_normals=True, export_texcoords=True, export_tangents=False,
    export_vertex_color='ACTIVE',      # enum: MATERIAL (default) | ACTIVE | NAME | NONE
    export_materials='EXPORT',         # EXPORT | PLACEHOLDER | VIEWPORT | NONE
    export_image_format='AUTO',        # AUTO | JPEG | WEBP | NONE
    export_extras=True,                # custom properties become Godot metadata
    export_cameras=False, export_lights=False)
```
Select only `COL_Export` objects first. `export_vertex_color='ACTIVE'` is needed for PS1 vertex colours that are not wired into the material; with the default `MATERIAL` the colour attribute is exported only when a Color Attribute node uses it.

## Materials

- Only Principled BSDF + image textures (+ vertex colour node, emission) export; procedural nodes must be baked first.
- PS1 look: Closest interpolation in Blender is a hint only; set filtering in Godot (`filter_nearest` in the shader or `texture_filter` nearest on the material). The project swaps imported materials for its PS1 shader.
- Vertex colours in Godot: StandardMaterial3D `vertex_color_use_as_albedo`; or name the Blender material with the `-vcol` suffix to get albedo-from-vertex-color and sRGB flags on import; the custom shader reads `COLOR`.
- Turn on Backface Culling in the Blender material (otherwise Godot sets cull mode Disabled and renders both sides).
- Transparent: material name suffix `-alpha`. Prefer opaque or alpha-cut in PS1 mode.

## Skinned meshes and animation

- Armature export: deform bones only (`export_def_bones=True`) so shading with shape keys is correct; at most 4 influences per vertex.
- Each exported action becomes an AnimationPlayer clip (`export_animation_mode='ACTIONS'`); name loops with `-loop` or `-cycle` (e.g. `Cow_Walk-loop`). Apply scale and rotation to the armature before skinning.

## Collision, hierarchy, LOD

- Collision by name suffix (`-col`, `-convcol`, `-colonly`, `-convcolonly`, `-navmesh`, `-occ`, `-noimp`): see `bl-collision-proxy`.
- Root object named after the asset; no empty chains; no `.001`.
- Godot generates mesh LODs and shadow meshes on import (`meshes/generate_lods`, `meshes/create_shadow_meshes`); lightmaps: `meshes/light_baking` option.

## Verify in Godot

- [ ] Scale (a 2 m door is 2 m), orientation, pivot
- [ ] Materials and texture filtering, vertex colours visible
- [ ] Collision nodes present (StaticBody3D / CollisionShape3D)
- [ ] Animation clips and loop flags; skeleton bone count
- [ ] Triangle count in the Godot Monitors panel matches the Blender report
