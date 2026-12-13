---
name: blender-workflow-recipes
description: "Stage-by-stage recipes for Godot game assets from Blender (PS1 low-poly prop, high-detail baked prop, rigged monster with clips, modular level kit), listing which tool to run at each step and what to verify."
---

# Multi-stage Blender recipes for the Godot horror game

Each headless call is its own process: save a checkpoint (`--save`), read the returned `saved` path, feed it to the next call. Resolve failures at the earliest stage. A passing count never shows shading seams, an inverted normal map or wrong culling; look at images. `RUN=.claude/skills/blender-core/scripts/run_in_blender.py`.

## Skeleton: check, export, re-import

```bash
python $RUN --blend chair.blend --tool env_report -- --match "Chair*" --limit 12
python $RUN --blend chair.blend --tool qa_check --require-pass -- --objects Chair --profile game
python $RUN --blend chair.blend --tool mesh_stats -- --objects Chair --budget ps1
python $RUN --blend chair.blend --tool export_asset -- --preset godot --objects Chair --out //export/Chair.glb
python $RUN --blend chair.blend --tool check_export --require-pass -- --file //export/Chair.glb --source-objects Chair --require uv materials --max-tris 500
```
Then import in Godot and check: collision nodes, material cull mode, texture filter, scale against a 1.8 m player.

## A. PS1 low-poly prop (50-500 tris)

1. `blender-scene-setup` `scene_audit`: units, applied scale, origin at the contact point.
2. Model blocky, flat shaded, no bevel/subdivision (`blender-hardsurface-modeling` only for silhouette needs).
3. UVs onto a small shared atlas/palette (`blender-retopology-uv` `uv_pack`, `texel_density` ~64-128 px/m), or vertex colors only (`blender-texturing` vertex-color blends).
4. One material, Backface Culling on (`blender-pbr-materials` `build_pbr_material --name M_Palette`), roughness 1, metallic 0.
5. `qa_check --profile game`, `mesh_stats --budget ps1`.
6. Collision proxy `Name-convcolonly` (convex) or `-col`; export `--preset godot` (or `godot_vcol` for vertex-painted assets).
7. In Godot: Nearest texture filter, Per-Vertex shading and vertex snapping come from your PS1 shader, not from Blender.

## B. High-detail prop (when requested)

1. Block out and detail the high mesh (`blender-hardsurface-modeling`, `blender-sculpting`, `blender-geometry-nodes`); keep it in a separate collection excluded from export.
2. Low mesh: `blender-retopology-uv` `auto_retopo` (or manual) then `uv_pack` (unique, no overlaps, hard-edge splits).
3. Bake (`blender-texture-baking` `bake_maps --high ... --maps normal ao curvature --pack-orm`): diagnostic 512 px bake first, then 2048. Keep the low mesh's triangulation fixed after the bake.
4. Materials: `build_pbr_material --textures //textures/crate`; localized wear with `smart_material` only where use explains it; re-bake procedural channels to images, since only Principled image networks export.
5. `make_lods`, `mesh_stats --budget pc`, `qa_check`; export, `check_export`. Godot: Generate LODs and Ensure Tangents on.

## C. Rigged monster or arms with clips

1. Fit deformation loops before rigging; `blender-character-rigging`: `rigify_build --add basic_human --fit Body`, generate, `bind_mesh`, `stress_poses`, `rig_check --profile game`; keep the control rig separate from the exported game skeleton (`rigify_build --game-skeleton`).
2. `blender-animation`: key or `retarget` Mixamo/BVH to the rig, `bake_action --root-motion xy` to the game skeleton, `loop_check --require-pass`. Name looping clips `Walk-loop`.
3. Export one diagnostic clip first, then all; `check_export --frames 1-25 --track-vertices --require skin animation`.
4. Godot: rest pose in file, <= 4 influences, BoneMap to SkeletonProfileHumanoid for retargeting, check `-loop` flags and root motion.

## D. Modular level kit and environment

1. Pick a grid (0.5 or 1 m) and pivot convention; model pieces at origin, apply transforms.
2. `blender-environment-kits` `kit_check --require-pass --grid 0.5 --pivot corner`; snap two copies, rotate one 90 degrees, look for light leaks and trim breaks.
3. Terrain/foliage: `terrain` (heightmap, splat) and `scatter` (`--export-points` writes world positions for placing instances in Godot, Z-up meters: convert to Y-up).
4. Batch everything with `blender-pipeline-automation` `batch_process --op convert --to glb --out export/` after a one-file test, then `--op report`.

## Downloaded or generated asset

1. Keep an untouched source; inspect units, dependencies, evaluated geometry and material assignments.
2. `qa_check` + `review_shots` (several modes) and decide from measured defects; protect rigs, shape keys and valid UVs.
3. Usable silhouette and topology: repair only documented issues. Unusable: rebuild with `blender-retopology-uv` and transfer detail by baking.
