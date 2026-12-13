---
name: bl-collision-proxy
description: "Collision proxies for game assets built in Blender - when to use primitives vs convex hulls vs trimesh, per-asset recipes, naming for Godot import hints (-col, -convcol, -colonly, -convcolonly) and Unreal (UCX_), validation rules."
---

# Collision proxy

Simple and stable. Never use the render mesh as the physics mesh by default. Names: `../references/naming-conventions.md`; export: `bl-godot-export`.

## Choose the shape

| Shape | Use | Godot |
|-------|-----|-------|
| Box | crates, walls, furniture bodies | BoxShape3D (cheapest; often easier to add as a node in Godot) |
| Capsule | characters, enemies, poles | CapsuleShape3D (add in Godot) |
| Sphere | balls, round props | SphereShape3D |
| Convex hull | one irregular solid body | `-convcol` / `-convcolonly` suffix -> ConvexPolygonShape3D |
| Several convex pieces | L-shaped or hollow props (chair, table) | several `-convcolonly` meshes under the same parent |
| Triangle mesh | static level geometry only (rooms, terrain) | `-col` / `-colonly` suffix -> ConcavePolygonShape3D (static bodies only) |

Dynamic bodies (RigidBody3D, characters) need convex or primitive shapes. Trimesh is slower and unreliable for moving bodies.

## Recipes

| Asset | Proxy |
|-------|-------|
| Crate, box | 1 box |
| Chair | seat box + backrest box (+ legs only if the player can get between them) |
| Table | top box + 4 thin legs or 1 convex hull if players cannot walk under |
| Door | thin box in the door frame; frame as separate boxes |
| Stairs | ramp wedge (convex) or one box per step; ramps are smoother for player movement |
| Character / enemy / cow | capsule or 2-3 boxes; hit boxes separate |
| Room shell | `-colonly` trimesh from a simplified inner-surface mesh, or boxes per wall |
| Pickup / interactable | box slightly larger than the mesh for easier targeting |

## Authoring rules

1. Closed, watertight, convex for convex pieces; no holes; at most about 24-32 vertices per hull.
2. Apply transforms; origin matches the render mesh origin; do not rotate the object into place with a modifier.
3. Slightly inset (1-2 cm) where snagging on edges is a problem; slightly outset for interaction volumes.
4. Collection `COL_Collision`; one proxy per name; hide in renders (display as wire) but keep exportable.
5. Name for the target engine:
   - Godot: parent `SM_Crate_01`, child collision mesh `SM_Crate_01_Hull-convcolonly` (suffix after the name; case-insensitive; `-`, `$` or `_` separators allowed).
   - Or put `-col` / `-convcol` on the render mesh itself to generate the shape from it (only sensible for simple low-poly meshes such as profile P props).
   - Unreal: `UCX_SM_Name_01` (convex only).
6. Characters: do not use mesh collision; capsule in the engine.

## Validation

- [ ] Player cannot clip through blockers; no invisible walls beyond the mesh
- [ ] Hull is closed and convex (no non-manifold edges; if unsure, rebuild it with the Convex Hull operator, `bpy.ops.mesh.convex_hull()` in Edit mode)
- [ ] Collision names match the engine convention and re-import correctly (`blender-interchange-qa` or open in Godot and check Scene tree: StaticBody3D / CollisionShape3D present)
