# Asset validation checklist

Run before calling any asset done. Prefer measured values (script output) over eyeballing. Scripted versions: `blender-asset-qa` (`qa_check`), `blender-interchange-qa` (re-import check), `blender-image-to-3d/scripts/validate.py`.

## Scale and transform
- [ ] 1 unit = 1 m; dimensions within +-5% of the brief (bounding box printed)
- [ ] Origin at the logical pivot (floor contact centre, grip, hinge, wall plane)
- [ ] Scale 1,1,1 and rotation 0,0,0 applied (except instanced / rigged parts that need otherwise)
- [ ] Facing: front = -Y in Blender (glTF exporter converts to +Y up / +Z forward for Godot)

## Geometry
- [ ] Triangle count within the profile budget (`references/polycount-budgets.md`), counted after modifiers/triangulation
- [ ] No loose vertices/edges, no zero-area faces, no interior faces, no duplicate vertices (merge by distance 0.0001-0.001 m)
- [ ] Non-manifold edges == 0 on pieces meant to be closed (open boundaries are fine on planes, cards, cloth)
- [ ] Normals consistent (face orientation overlay: no red where the surface is visible); no flipped faces
- [ ] No coplanar overlapping faces between separate parts (z-fighting): offset >= 2 mm or merge

## UVs and materials
- [ ] UVs inside 0-1 (unless tiling is intended), no overlaps except intentional mirroring, uniform texel density within an asset family
- [ ] Texture size and count match the profile; power-of-two
- [ ] Material count within budget, no empty material slots, names `MAT_*`
- [ ] Only Principled BSDF (+ image texture, vertex colour, emission) nodes, which glTF can export. Procedural nodes must be baked.

## Organisation
- [ ] Names follow `references/naming-conventions.md`; no `.001`
- [ ] Reference, blockout and bake sources are outside `COL_Export`
- [ ] Collision proxies exist and are named for the engine

## Export and re-import
- [ ] Exported with `bl-godot-export` settings; re-imported in a clean Blender (or Godot) and compared with the Blender source: dimensions, tris, materials, UVs
- [ ] Looks the same in the engine's shader (PS1 vertex snapping/affine/nearest do not change the mesh; check texture filter and vertex colours)

## Report format
```
Asset: <name>   Profile: P|L|H   Result: PASS | FAIL
Tris: n / budget     Dimensions: x y z (target x y z)     Materials: n    Textures: WxH
Defects: ...    Fixes applied: ...
```
