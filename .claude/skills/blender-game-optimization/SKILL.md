---
name: blender-game-optimization
description: "Measure triangle/draw-call/texture budgets (PS1 low-poly through PC), clean meshes, build LODs and collision proxies, and apply the Godot glb-readiness checklist."
---

# Game asset optimization (Godot, PS1 low-poly and high-detail)

Find the limiting resource before touching topology: draw calls (materials/surfaces), fill rate, texture memory or skinning can dominate a mesh with few triangles. Record platform, viewing distance and number of visible copies.

## Measure a baseline

```bash
RUN=.claude/skills/blender-core/scripts/run_in_blender.py
python $RUN --blend prop.blend --tool mesh_stats -- --objects SM_Case --budget ps1
```

Read `total_tris`, `draw_calls_est`, `unique_materials`, `texture_vram_mb_uncompressed`, `bones`, `budget.over`. With `--budget`, top-level `pass` reflects that preset only. Estimates ignore instancing, batching, shadows, passes, compression and screen coverage.

| Preset | Prop tris | Character tris | Materials | Texture edge | Notes |
|---|---:|---:|---:|---:|---|
| ps1 | 500 | 1,500 | 1 | 256 | style target, not an engine limit; PS1-era assets are 50-500 / 300-1500 tris |
| mobile | 3,000 | 15,000 | 2 | 1024 | |
| web | 10,000 | 30,000 | 2 | 2048 | |
| vr | 10,000 | 40,000 | 3 | 2048 | |
| console | 30,000 | 80,000 | 4 | 4096 | |
| pc | 50,000 | 150,000 | 6 | 4096 | use for "high detail when requested" |

LOD1+ meshes (`_LOD1`...) and collision proxies (`UCX_*`, `-colonly`, `-convcolonly`, `_collision`) are listed with `role` but excluded from the render total unless `--include-extras`. Asking only for LOD meshes measures them.

## Godot glb-readiness checklist

Full version with the suffix table: `blender-export-pipelines`. Quick gate before export:
- Scale 1 unit = 1 m, rotation/scale applied (not on animated hierarchies), origin where the object should pivot.
- Triangulated (Triangulate modifier); no n-gons; no loose/zero-area geometry (`qa_check --profile game`).
- Opaque materials have **Backface Culling** on; **one material per mesh** for palette/atlas/PS1 assets (each slot = one Godot surface/draw call).
- Vertex colors exported via a Color Attribute node into Base Color or `--preset godot_vcol`; Godot needs *Use as Albedo* (or the `-vcol` material suffix).
- Collision named by suffix: low-poly `Name-convcolonly` for movable props, `Name-colonly` (trimesh) only for static level geometry.
- Rig in rest pose, <= 4 influences per vertex, constraints baked, loops named `-loop`.
- Textures power-of-two or small; PS1 look 64-256 px with Nearest filter set on the Godot material.
- Godot generates LODs and shadow meshes on import (Import dock: Generate LODs, Create Shadow Meshes); hand-made LODs are needed only when silhouette quality matters.

## Build LODs

```bash
python $RUN --blend prop.blend --tool make_lods -- --objects SM_Case --mode planar --angles 3 8 15 --rename --save lods.blend
python $RUN --blend lods.blend --tool mesh_stats -- --objects SM_Case_LOD1 --budget ps1
```

1. Remove only surfaces that can never be seen. `--cleanup` edits the source (merge near vertices, dissolve degenerates, delete loose); avoid it with intentional unwelded seams and shape-key meshes.
2. `--mode planar` for rigid flat panels (protects sharp, material, UV and seam borders, may create n-gons: re-triangulate). `--mode collapse --ratios 0.5 0.25 0.125` for organic props/scans. `--mode unsubdiv` for regular subdivided grids.
3. `--rename` gives the source `_LOD0`. Copies are hidden by default; list them explicitly for export. Re-running replaces its own LODs.
4. LODs are **evaluated static snapshots**. Characters need a skeletal LOD workflow (keep bind pose, vertex groups, morphs) and a check at extreme poses.
5. Compare each level at its screen size (`review_shots` or Godot) for pivot, silhouette, highlight or texture shifts.

## Reduce the actual cost

- Keep silhouette loops, dissolve redundant interior edges before decimating, bake small relief to normals (high detail) or drop it (PS1). A GPU vertex = unique position+normal+UV+color; flat shading and UV seams split vertices, so check post-export counts.
- Merge static pieces that share a material and visibility; keep independently culled areas separate. Instance repeats, share atlases/trim sheets.
- RGBA8 + mips: ~5.3 MiB at 1024², 21.3 MiB at 2048², 85.3 MiB at 4096² uncompressed; Godot VRAM compression reduces this. Pack scalar maps only when they share UVs and sampling.
- Collision is separate from visible geometry: primitives or convex hulls for moving objects.
- Animation: compare deform-bone and influence counts with your target, normalize after pruning, bake constraints, re-import with `blender-interchange-qa`.
