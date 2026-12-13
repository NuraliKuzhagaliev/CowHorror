# Naming conventions

Consistent names make scripted validation, batch export and engine import work.

## Prefixes

| Type | Pattern | Example |
|------|---------|---------|
| Mesh object | `SM_<Category>_<Name>_<NN>` | `SM_Prop_Crate_01` |
| Skinned mesh | `SK_<Name>` | `SK_Cow` |
| Material | `MAT_<Surface>_<Variant>` | `MAT_Wood_Dirty` |
| Texture | `T_<Asset>_<Map>` | `T_Crate_BC` |
| Armature | `ARM_<Name>` | `ARM_Cow` |
| Animation action | `<Name>_<Clip>`, loops end in `-loop` for Godot | `Cow_Walk-loop` |
| Collection | `COL_<Purpose>` | `COL_Export`, `COL_Collision` |
| Camera / light | `CAM_<Purpose>`, `LGT_<Purpose>` | `CAM_Hero`, `LGT_Key` |
| Vertex colour attribute | `Color` (default) or a named layer | `Color`, `VC_Wind` |

Map suffixes: `_BC` base colour, `_N` normal, `_ORM` occlusion/roughness/metallic packed, `_E` emission.

## Rules

- PascalCase words joined by underscores, no spaces, no `.001` suffixes in anything that ships (Blender adds `.001` on name clashes; rename or merge).
- Two-digit counters (`_01`). Mesh data name = object name. Under 64 characters.

## Collision and LOD names

| Purpose | Godot (GLB or .blend import) | Unreal (FBX) |
|---------|------------------------------|--------------|
| Render mesh + trimesh collider | `Name-col` | n/a |
| Render mesh + convex collider | `Name-convcol` | n/a |
| Collider only (mesh removed on import) | `Name-colonly` | `UCX_SM_Name_01` |
| Convex collider only | `Name-convcolonly` | `UCX_SM_Name_01` |
| Occluder / navmesh / skip on import | `-occ`, `-occonly` / `-navmesh` / `-noimp` | n/a |
| LODs | `SM_Name_LOD0`, `_LOD1`, ... | same |

Godot import-hint suffixes are case-insensitive and can be separated with `-`, `$` or `_` (checked against the Godot "Node type customization" import docs). `UCX_` is an Unreal convention, not a Godot one. Details: `bl-collision-proxy`, `bl-godot-export`.

## Collection hierarchy

```
COL_<Project>
  COL_Reference    reference images, empties; never exported
  COL_Blockout
  COL_High         bake sources; never exported
  COL_Low          delivery meshes
  COL_Collision
  COL_Export       only what ships
```
