---
name: bl-environment-artist
description: "Environment and level art for games in Blender: modular kits on a grid, rooms and corridors, terrain pieces, scene composition, instancing and trim sheets. Includes grid sizes, minimum kit list, architectural dimensions and a kit assembly test."
---

# Environment artist

Modular, instanced, readable from the player's eye height. Budgets: `../references/polycount-budgets.md`. Style: `bl-lowpoly-style` (PS1), `bl-horror-psx` (layout and mood rules), `bl-stylized-style`. Terrain, scatter and kit checks as scripts: `blender-environment-kits`; procedural kits: `blender-geometry-nodes`; trees and plants: `bl-vegetation-artist`.

## Workflow

1. Grid and scale first; a 1.8 m human proxy in the file.
2. Minimum viable kit before hero pieces (below).
3. UV all kit pieces to one shared atlas / trim sheet at a uniform texel density (`blender-retopology-uv`).
4. Assemble a test scene (closed room, L-corridor, T-junction); fix gaps.
5. Dress with instanced props (`bl-prop-artist`); keep backgrounds low-poly and fogged.
6. Numeric checks, render critique (`bl-critic`), export pieces separately (`bl-godot-export`).

## Grid

| Kit | Grid unit | Sub-grid |
|-----|-----------|----------|
| Interior walls | 2 m (4 m for halls) | 0.5 m |
| Exterior facades | 4 m | 1 m |
| Roads | 4 m lane | centreline snap |
| Props | 0.5 m | free |

Origin at the grid corner at floor level; +Y is the forward (outward) face; one grid per kit, never mixed. Names `SM_Env_<Type>_<Role>_<Size>` (e.g. `SM_Env_Wall_Corner_2m`).

## Minimum kit

| Piece | Count |
|-------|------:|
| Straight wall 2 m | 2 variants |
| Corner 90 degrees | 2 (or 1 + mirror) |
| Door frame | 1 |
| Window frame | 1-2 |
| Floor tile | 1 |
| Ceiling tile | 1 |
| Trim / skirting | 1 shared sheet |

Variation without new geometry: vertex-colour tint, 90-degree rotations of asymmetric pieces, decal planes, material swaps.

## Architecture dimensions (metres)

Ceiling 2.4-3.5 (horror tension zones 2.2-2.4), door 2.1 x 0.9, window sill 0.9, corridor playable width at least 1.5 (claustrophobic horror 1.2), stair rise 0.18, run 0.28, wall thickness 0.15-0.3. Floor count readable in the exterior silhouette.

## Budget per piece (profile P / L)

Wall 2 m: 20-300 / 100-800 tris. Floor tile: 2-50 / 50-400. Room shell total: 500-3,000 / up to 10,000. Do not model unseen backsides; one flat plane per surface that the camera never sees from behind.

## Composition (player at 1.6 m)

Layers: foreground framing (medium detail), midground gameplay (hero detail), background silhouettes in fog (low). One focal point per vista; the brightest area is where the player should look; leading lines (walls, light shafts); negative space between detail clusters. Walk the player path in the viewport and check readability every 10 m.

## Kit validation

Assemble: closed room from kit only, L-corridor, T-junction; no gaps larger than 1 mm; same texel density across pieces; all pieces apply-transformed with origins on the grid.

## Rules

Instance repeated modules; no unique geometry per wall segment; plan LODs only if profile L/H (`bl-lod-pipeline`); no mixed grid sizes.
