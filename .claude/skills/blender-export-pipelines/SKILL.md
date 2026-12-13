---
name: blender-export-pipelines
description: "Export Blender assets to Godot 4 as .glb (checklist, collision suffixes, vertex colors, culling, animation loops), or to web glTF, FBX and USD, with scope control and a verification step."
---

# Export pipelines (Godot first)

Primary path: **export `.glb` from Blender, import it in Godot**. Godot docs recommend glTF 2.0 over direct `.blend` import (a `.blend` import just runs Blender's glTF exporter in the background, needs Blender on every machine and is unavailable in the Godot web editor).

## Godot .glb checklist (verified against docs.godotengine.org, importing 3D scenes)

Before export, in Blender:
1. **Scale 1 Blender unit = 1 m**; **apply transforms** (rotation and scale, `Ctrl+A`) on static meshes. Unapplied transforms break editor selection in Godot. The tool warns on unapplied scale. Do not apply on animated hierarchies.
2. **+Y up** (exporter option `export_yup=True`, default). Oriented assets (characters, props) should face **+Z in glTF = the -Y side in Blender**; the back is +Y. Terrain/map assets: +Y = north, -Y = south.
3. **Triangulate** (Triangulate modifier, exporter applies modifiers) so Godot does not triangulate n-gons on its own. For normal-mapped assets match the bake triangulation.
4. **Backface culling ON in every opaque material** (Blender: Material > Settings > Backface Culling). Blender defaults to off, which imports as Godot cull mode *Disabled* (double-sided, slower, wrong for PS1 look and for shadows). Leave off only for planes, cards, foliage.
5. **One material per mesh** for palette/atlas/PS1 assets: each material slot becomes a separate Godot surface (draw call). One shared palette or atlas texture + vertex colors = one draw call per mesh.
6. **Vertex colors**: Godot ignores COLOR_0 unless the material has *Vertex Color > Use as Albedo*. Export them either by wiring a Color Attribute node into the Principled Base Color (multiply) so the exporter writes COLOR_0 (default `export_vertex_color=MATERIAL`), or `--preset godot_vcol` / `--set export_vertex_color=ACTIVE`. In Godot check the imported material; if Use as Albedo is off, name the Blender material with the `-vcol` suffix (Godot hint: sets albedo-from-vertex-color and the sRGB-vertex-color flags; if colors look too dark, turn *Is sRGB* off). Not verified: whether 4.7 enables it automatically for glTF; always look at the import.
7. **Collision by name** (suffix on the Blender object name; `-`, `_` or `$` separators, case-insensitive):

| Suffix | Result in Godot |
|---|---|
| `-col` | keeps mesh, adds static trimesh collision from it |
| `-convcol` | keeps mesh, adds convex collision |
| `-colonly` | mesh removed, StaticBody3D with trimesh collision (separate collision proxy) |
| `-convcolonly` | mesh removed, convex collision (use this for dynamic/moving props) |
| `-occ`, `-occonly` | Occluder3D (kept / only) |
| `-navmesh` | navigation mesh, mesh removed |
| `-rigid` | RigidBody3D; `-vehicle`, `-wheel` for VehicleBody3D parts |
| `-noimp` | node or animation skipped on import |
| `-loop`, `-cycle` | on an animation clip name: loop flag set (name the Blender Action with this, no separator needed) |
| `-alpha`, `-vcol` | on a **material** name: alpha transparency mode / vertex-color-as-albedo |

   Pattern: visible `Crate` + proxy `Crate-convcolonly` (low-poly box/hull, parented or sibling). Primitive/convex shapes perform best; trimesh only for static level geometry.
8. **Rigs**: export in rest pose (reset the skeleton, no pose-deformed meshes); with shape keys enable deform-bones-only export (`--set export_def_bones=True`, already set). Max 4 influences (`export_influence_nb=4`, Godot also supports 8 for `.blend` imports). Loops: action named `Walk-loop`.
9. **Lights/cameras**: not exported by the presets; build lighting in Godot.
10. **Textures**: PNG embedded in the GLB (`export_image_format=AUTO`). For PS1 look keep 64-256 px and set the material *Texture Filter = Nearest* in Godot (Blender's Closest interpolation may not carry over; verify in the import). Godot import options worth setting per project: Generate LODs, Create Shadow Meshes, Light Baking = Static Lightmaps (generates UV2), Ensure Tangents (only needed with normal maps), Apply Root Scale, Embedded Texture Handling = Extract Textures if you want to edit them outside the glb.

After export, run `check_export` (below), then open the glb in Godot and look at the import dock: collision nodes, material cull mode, animation loop flags.

## Commands

```bash
RUN=.claude/skills/blender-core/scripts/run_in_blender.py
python $RUN --blend delivery.blend --tool export_asset -- --preset godot --objects SM_Crate --out //export/Crate.glb
python $RUN --blend delivery.blend --tool export_asset -- --preset godot --collection Export --batch --out //export/
python $RUN --blend painted.blend --tool export_asset -- --preset godot_vcol --objects Monster --out //export/Monster.glb
python $RUN --blend delivery.blend --tool check_export --require-pass -- --file //export/Crate.glb --source-objects SM_Crate --require materials uv
```

Presets: `godot`, `godot_vcol`, `web` (GLB + meshopt + WebP), `gltf` (plain), `fbx` (plain, e.g. Mixamo upload), `usd`. `--set key=value` overrides any exporter argument (check the Blender 5.3 operator name first).

- Scope: `--objects` (children included; a mesh's armature parent may be added) **or** `--collection` (nested contents). Hidden named LODs are revealed temporarily; excluded collections or other view layers are omitted. Read `warnings` and each `files[].objects`.
- `--batch`: one file per root, each temporarily moved to the origin. A world-space scene needs one combined export instead.
- Keep export geometry separate from the editable source; do not export construction helpers (cutters, high-poly, cages).
- Collection exporters (set once, re-export on save): see the snippet in `blender-scene-setup` (`IO_FH_gltf2`).

## Animation and materials

- glTF presets use `ACTIONS` mode. If other rigs in the file have actions, the tool restricts export to the exported objects' active action + NLA strips and says so in `warnings`. Check `summary.animation_names`.
- Bake constraints before export (`blender-animation` `bake_action`), one clip per Action, name loops `-loop`.
- Only Principled BSDF networks export: procedural noise/ramps do not. Bake them (`blender-texture-baking`). Roughness/metallic go in one texture (G rough, B metal); AO in R only via the "glTF Material Output" group.
- `web` preset: requires meshopt/WebP decoders in the loader; diagnose with plain `gltf` first. Blender 5.3 compressed texture options: `export_image_add_compressed_images`, `export_compressed_images_type` (WEBP/KTX2), `export_compressed_images_fallback`.
- USD: check target shader, curve and animation support.

## Verify

Read byte count and GLB summary (`tris`, `materials`, `images`, `animations`, `skins`, `extensions`), then `check_export` for dimensions, UVs, materials, skin, morphs. Blender re-import shows what Blender's importer reconstructs; collisions, culling and loop flags only show up in Godot.
