# Budgets (three profiles)

Pick ONE profile per project in the brief. Numbers are triangles after triangulation (what the engine draws), not Blender "faces". They are working targets, not engine limits; adjust to the measured frame budget.

## Profile P - PS1 horror (default for D:\CowHorror, Godot, 640x360 low-res pipeline)

| Asset | Tris | Texture | Materials | Notes |
|-------|-----:|---------|----------:|-------|
| Small prop (bottle, tool, can) | 30-200 | 64x64 or 128x128 | 1 | |
| Standard prop (chair, crate, lamp) | 150-600 | 128x128 | 1 | |
| Hero / held / interactable prop | 400-1,500 | 128-256 px | 1 | closest to camera, gets the most care |
| Furniture, appliance, vehicle | 600-2,500 | 256 px | 1-2 | |
| Creature / NPC (enemy, cow) | 500-2,500 | 128-256 px | 1-2 | silhouette over detail; one bone chain per limb |
| Modular wall/floor piece (2-4 m) | 20-300 | shared atlas 256-512 px | 1 shared | subdivide only where vertex lighting or snapping needs it |
| Room shell | 500-3,000 | shared atlas | 1-3 | |
| Tree / bush (no cards) | 100-600 | 128 px | 1 | |

Texture rule: power-of-two, 128 px default, 256 px max for one prop, 512 px max for a shared kit atlas. Nearest filtering, no normal / roughness / AO maps. Palette: 16-64 colours per texture (indexed feel).

## Profile L - premium low poly (stylized, flat or lightly smoothed)

| Asset | Tris | Texture |
|-------|-----:|---------|
| Prop | 200-2,000 | palette (8x8 to 16x16 cells) or 256-512 px painted atlas |
| Hero prop / weapon | 800-4,000 | 512-1,024 px |
| Kit module | 100-1,500 | shared 512-1,024 atlas, 1 m or 2 m grid |
| Character | 3,000-10,000 | 512-1,024 px |
| Tree | 300-2,500 | atlas |

One material per asset where possible. Normal maps only when the style asks for them.

## Profile H - high detail (only when the user asks)

| Asset | Tris | Texture |
|-------|-----:|---------|
| Small prop | 500-5,000 | 512-1,024 px |
| Standard prop | 5,000-15,000 | 1,024-2,048 px |
| Hero prop | 15,000-50,000 | 2,048-4,096 px |
| First-person weapon | 10,000-30,000 | 2,048 px |
| NPC | 20,000-40,000 | 2,048 px |
| Hero character | 50,000-100,000 | 2,048-4,096 px |
| Modular wall (2 m) | 200-1,000 | shared 2,048 trim sheet |

PBR (base colour, normal, ORM) baked from a high-poly source (see `blender-texture-baking`). Plan LODs.

## LOD guide (profiles L and H; profile P normally needs none)

| LOD | Share of LOD0 triangles | Typical use |
|-----|------------------------:|-------------|
| LOD0 | 100% | 0-10 m |
| LOD1 | 40-60% | 10-25 m |
| LOD2 | 15-30% | 25-50 m |
| LOD3 | 5-10% or impostor | 50 m+ |

Godot also generates mesh LODs on import (`meshes/generate_lods`); author LODs by hand only for hero assets where the automatic result breaks the silhouette.

## When over budget

1. Delete faces nobody sees (undersides, backs against walls, interiors).
2. Merge coplanar faces, dissolve edges inside flat areas.
3. Reduce segment counts of cylinders (6-8 sides for small parts, 12-16 only for hero silhouettes).
4. Move detail into the texture (profiles P, L) or a baked normal map (profile H).
5. Split into LODs.
