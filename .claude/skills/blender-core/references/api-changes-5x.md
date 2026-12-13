# bpy migration from 4.x to 5.3

## Blender 5.3.1

The [corrective release](https://developer.blender.org/docs/release_notes/5.3/corrective_releases/#blender-531) shipped on 8 December 2026. Comparing 5.3.0 (`02f0899d78e3`) with 5.3.1 (`6dba84d904e6`) found no API rename needed by these tools. Both builds expose the 5.3 API below. Recheck the affected **outputs** when upgrading a project.

| Affected work | Check a representative file |
|---|---|
| Geometry Nodes | Inspect Image Texture color space and compare field values or displacement against the source map (#166995). Reprofile Sample Nearest Surface (#166444). |
| Shading and rendering | Check lighting node links after reopening. Compare consecutive Cycles frames with persistent data (#166795) and light contribution inside volumes (#166498). |
| Animation and faces | Prefer 5.3.1 before converting rotations on an empty action (#167287) or applying driven shape keys to Basis (#166663). Preserve a copy and compare poses or morphs. |
| Export | Repeat FBX re-import checks (#166260). |

Use the [5.3 Python changes](https://developer.blender.org/docs/release_notes/5.3/python_api/) for feature migrations. Inspect the running build with `env_report`. On 5.2 prefer capability checks with `hasattr()`.

### A measured difference in Geometry Nodes

The regression fixture stores 128/255 in a PNG and samples red through Image Texture into a point color attribute. With Blender's factory color configuration, the observed values are

| Input role | 5.2.5 LTS | 5.3.0 | 5.3.1 |
|---|---:|---:|---:|
| sRGB color | 0.216 | 0.502 | 0.216 |
| Non-Color data | 0.502 | 0.502 | 0.502 |

Use Non-Color for masks, heights and numeric data. For color, remove any manual workaround for the 5.3.0 bug only after comparing an evaluated sample. Inspect the attribute after the node. Reading `image.pixels` alone does not measure what the graph consumed.

## Core / properties
| Old | New |
|---|---|
| `scene["cycles"]`, dict access to `bpy.props` values | attribute access only; ID-props and RNA props are separate (5.0) |
| `bpy.props` `get` without `set` for read-only | `options={'READ_ONLY'}`; `set` without `get` is an error (5.0) |
| `get_transform`/`set_transform` | new prop callbacks that keep default storage (5.0) |
| user site-packages auto-loaded | no longer loaded by default (5.1) |
| Python 3.11 | Python 3.13 (5.1) |
| — | `gpu.init()` required for `gpu` in `--background` (5.2) |
| IDProperty nesting unlimited | capped at 1024 levels (5.2) |
| mathutils float64 buffers | float32 buffers; numpy views are non-contiguous (5.0) |

## Mesh / modeling
| Old | New |
|---|---|
| `mesh.use_auto_smooth`, `auto_smooth_angle` | removed (4.1). Use `bpy.ops.object.shade_smooth_by_angle(angle=…)` or the "Smooth by Angle" modifier asset (`shade_auto_smooth`) |
| `mesh.calc_normals_split()`, `loop.normal` | `mesh.corner_normals` (read-only), `mesh.normals_domain` (4.1) |
| custom normals need auto smooth | they work directly: `mesh.normals_split_custom_set(...)` (4.1) |
| face maps | removed. Use a boolean face attribute (4.0) |
| Boolean solver `FAST` | `FLOAT`. Solvers: `EXACT` (default), `FLOAT`, `MANIFOLD` (4.5+) (5.0) |
| per-UV-map selection, `BMLoopUV.select*` | shared `.uv_select_*` attributes; `bm.uv_select_flush()` etc. (5.0) |
| UV pin auto-creates attribute | use the `*_ensure()` functions (5.0) |
| `brush.sculpt_tool` | `brush.sculpt_brush_type` (5.0); brushes are assets (4.3) |
| `tool_settings.unified_paint_settings` | `tool_settings.sculpt.unified_paint_settings` (mode-specific) (5.0) |
| radial symmetry on tool settings | `mesh.radial_symmetry` (5.0) |
| `brush.use_airbrush/use_anchor/use_space/...` | `brush.stroke_method` enum (5.1) |
| `brush.use_automasking_*`, `automasking_*` | `brush.mesh_automasking_settings.*` (5.2) |

## Nodes
| Old | New |
|---|---|
| `ng.inputs.new()` / `ng.outputs.new()` | `ng.interface.new_socket(name, in_out='INPUT', socket_type='NodeSocketFloat')` (4.0) |
| `mod["Socket_2"] = 1.0`, `mod["Socket_2_use_attribute"]` | `mod.properties.inputs.Socket_2.value = 1.0`; `.type = "ATTRIBUTE"`; `.attribute_name` (5.2). Use `getattr(mod.properties.inputs, sock.identifier)` |
| Compare / Random Value socket identifiers | changed (5.2): look up by name, not identifier |
| `material.use_nodes = True` | deprecated (5.0). New materials already have Principled + Output. Same for `world.use_nodes` |
| Principled `Subsurface`, `Specular`, `Transmission`, `Coat`/`Clearcoat`, `Sheen`, `Emission` | `Subsurface Weight`, `Specular IOR Level`, `Transmission Weight`, `Coat Weight`, `Sheen Weight`, `Emission Color` (4.0) |
| — | Principled `Thin Wall` input (5.2); `Diffuse Roughness`, `Thin Film Thickness/IOR` (4.2–4.3) |

## Materials / rendering
| Old | New |
|---|---|
| engine `BLENDER_EEVEE_NEXT` (4.2–4.5) | `BLENDER_EEVEE` (5.0) |
| `material.blend_method`, `shadow_method` | `material.surface_render_method` = `DITHERED` / `BLENDED`; `shadow_method` removed (4.2). Use `visible_shadow` on the object |
| `scene.eevee.use_gtao`, `gtao_distance` | removed; `view_layer.eevee.ambient_occlusion_distance` (5.0) |
| render pass names `DiffCol`, `Z`, ... | `Diffuse Color`, `Depth`, ... (5.0) |
| `image_settings.file_format = "FFMPEG"` alone | set `image_settings.media_type` (`IMAGE`/`MULTI_LAYER_IMAGE`/`VIDEO`) **before** `file_format` (5.0) |
| Filmic default | AgX default (4.0). Views: Standard, AgX, Khronos PBR Neutral, ACES 1.3/2.0, Filmic, ... |

## Animation / rigging
| Old | New |
|---|---|
| `action.fcurves`, `action.groups`, `action.id_root` | slotted/layered actions. `cb = anim_utils.action_ensure_channelbag_for_slot(action, slot)` → `cb.fcurves.new/ensure/find`, `cb.groups`; `slot.target_id_type` (removed in 5.0; slots since 4.4) |
| `fcurves.new(path, index, action_group)` | `cb.fcurves.new(path, index=0, group_name="")` |
| assigning `animation_data.action` was enough | also set/check `animation_data.action_slot` (auto-picked on assign if suitable) |
| `armature.layers`, `bone.layers`, bone groups | bone collections: `arm.collections.new("FK")`, `bcoll.assign(bone)`, `bone.color.palette`, `pose_bone.color` (4.0) |
| `bone.select`, `select_head/tail` | removed from Bone; use `pose_bone.select` / `edit_bone.select*` (5.0) |

## Add-ons / UI / misc
| Old | New |
|---|---|
| USD export `export_textures`, `visible_objects_only` | removed (5.0) |

## 5.3 changes
| Old | New |
|---|---|
| glTF export `export_image_add_webp`, `export_image_webp_fallback` | `export_image_add_compressed_images` + `export_compressed_images_type` (`WEBP`/`KTX2`) + `export_compressed_images_fallback` |
| glTF export `at_collection_center` | `collection_center_mode` (`WORLD_ORIGIN`, `CENTER_MASS`, `OBJECT_POSITION`, `INSTANCE_OFFSET`) |
| Rigify/rotation mode: `pose.convert_rotation` removed | `bpy.ops.anim.rotation_mode_convert(mode=, bake=)` or `pose_bone.convert_rotation_mode(mode, bake=False)` |
| Weight paint: auto-normalize, multipaint, vertex-group mirror default off | default **on** in 5.3 (brush "Paint" renamed "Set Weight", default "Add Weight") |
| `con = constraints.new(type); con.name = n` | `constraints.new(type, name=n)` |
| LoopTools add-on | built in: `mesh.relax_edge_loops`, `mesh.curve_edge_loops_between_selected`, `mesh.fit_edge_loops_to_annotation`, `mesh.space_edge_loops_evenly` |
| — | `mesh.primitive_quad_sphere_add(segments=4, method="EVEN_AREA")` |
| — | Collection importers: `collection.importer` + `bpy.ops.collection.importer_add/importer_import` (USD only) |
| GPU backend OpenGL (Windows/Linux) | Vulkan by default. `gpu.capabilities.ray_query_support_get()` |
| Sky `sun_disc` only visible | the sun disc now also lights the scene (breaking look change). Keep `sun_disc=False` when a Sun lamp is the sun |

When something is missing: `dir(obj)`, `T.bl_rna.properties.keys()`, `T.bl_rna.functions.keys()`, or `op.get_rna_type().properties` show the truth faster than docs.
