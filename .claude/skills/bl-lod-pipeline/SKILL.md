---
name: bl-lod-pipeline
description: "LOD chains for game meshes in Blender (profiles L and H; profile P PS1 assets usually need none): triangle ratios, generation methods, naming, validation, Godot notes."
---

# LOD pipeline

Preserve the silhouette, reduce what cannot be seen. Profile P (PS1 assets of 30-2,500 tris) normally needs no LODs; Godot can also generate LODs on import (`meshes/generate_lods`), which is enough for most props. Hand-made LODs are for hero assets and creatures where automatic reduction breaks the silhouette. Budgets: `../references/polycount-budgets.md`. Broader optimisation: `blender-game-optimization`.

## Targets

| LOD | Triangles vs LOD0 | Keep |
|-----|-------------------|------|
| LOD0 | 100% | everything |
| LOD1 | 40-60% | major forms, outline |
| LOD2 | 15-30% | silhouette |
| LOD3 | 5-10% or impostor | blob or billboard |

Asset ratios: hero prop 100/50/25/10, standard prop 100/40/20/8, vehicle 100/55/30/12, tree 100/45/20/impostor.

## Methods (cheapest first)

1. Delete interiors, undersides, tiny parts, hidden faces.
2. Decimate modifier: Planar (dissolve) first for hard surface, Collapse for organic, with a vertex group to protect silhouette and UV seams.
3. Manual low retopology for characters and creatures.
4. Bake normals from LOD0 to the lower LODs only when detail must stay (profile H).

## Rules

- LOD0 is the source of truth; build lower LODs from LOD0 copies (`COL_LODs_<Asset>`), apply modifiers on the copies.
- Same material slot order and UV layout across LODs (reuse textures); same pivot, same dimensions within 1-2% at LOD1, not shrinking below the silhouette at LOD3.
- Names `SM_Asset_LOD0`, `_LOD1`, ... (`_LODn` is not a Godot import hint; for manual LODs export the meshes separately and set visibility ranges on the MeshInstance3D nodes in Godot).
- Protect: head, hands, weapon, doorway outlines, wheels.

## Validation

- [ ] Silhouette at the transition distance matches (render both at the on-screen size, IoU >= 0.95 against LOD0)
- [ ] No holes, no inverted normals, no new non-manifold edges
- [ ] UVs valid, vertex colours/attributes the shader needs survive
- [ ] Triangle ratios within the table; counts printed in the report
- [ ] Re-import check on the exported file (`blender-interchange-qa`)
