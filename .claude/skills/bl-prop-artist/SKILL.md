---
name: bl-prop-artist
description: "Modeling grounded everyday and hero props for games (furniture, tools, containers, appliances, kitbash parts) with real-world scale, pivots, tier budgets per profile, wear placement and a handoff checklist."
---

# Prop artist

Grounded, readable props at true scale. Style comes from `bl-lowpoly-style` (PS1 / premium), `bl-horror-psx` or `bl-stylized-style`; budgets from `../references/polycount-budgets.md`. For mechanical or sci-fi parts use `blender-hardsurface-modeling`; for props traced from blueprints use `bl-reference-modeling`.

## Workflow

1. Brief: real size in metres (measure against a human: door 2.0-2.1 m, table 0.72-0.76 m, chair seat 0.45 m, counter 0.9 m, bottle 0.2-0.3 m), tier, profile, pivot.
2. Blockout with primitives at true scale; the silhouette test (flat clay at the on-screen size) before any detail.
3. Secondary forms (rims, legs, handles, drawers), then small parts, then wear.
4. Clean: delete hidden faces, merge by distance, apply transforms, flat or sharp-edge shading per style.
5. UVs and texture per profile (`blender-retopology-uv`, `blender-texturing`); vertex-colour dirt where the style allows.
6. Collision proxy (`bl-collision-proxy`), checks (`../references/validation-checklist.md`), export (`bl-godot-export`).

## Tiers (triangles; pick the column of the project profile)

| Tier | Camera distance | Profile P (PS1) | Profile L | Materials |
|------|-----------------|----------------:|----------:|-----------|
| Hero interactable | < 2 m | 400-1,500 | 800-4,000 | own or shared atlas |
| Standard | 2-8 m | 150-600 | 200-2,000 | shared atlas |
| Background | > 8 m | 30-200 | 100-500 | atlas |
| Kitbash part | modular | 20-150 | 50-400 | shared atlas / trim |

## Pivot (set the origin before export)

| Prop | Origin |
|------|--------|
| Floor object | centre of the ground contact |
| Held item | grip point (hand socket) |
| Door, drawer, lid | hinge or slide axis |
| Wall mount | contact plane against the wall |

## Wear priority (paint or vertex-colour it, in this order)

Handles and rims, corners, floor-facing feet, top dust catchers, protected undersides cleaner. Asymmetric wear (one corner worse). Wear by roughness and value, not only by dirt colour.

## Kitbash

Part names `SM_KB_<Category>_<Part>_<NN>` (Handle, Bracket, Bolt, Panel, Pipe, Vent, Switch, Label, Foot, Hinge); grid 0.05 m, extents 0.05/0.1/0.25/0.5 m; origin at the attach face centre; collection `COL_Kitbash_<Set>`; instance in scenes, make unique only for hero props. See `references/kitbash-library.md`.

## Checklist

- [ ] True scale (dimensions printed) and correct pivot
- [ ] Silhouette reads at the on-screen size
- [ ] Within tier budget; hidden faces removed; one material (or per profile)
- [ ] Bevels only on visible contact edges (profile L/H); none in profile P
- [ ] UVs: no visible stretch on hero faces; uniform density
- [ ] Collision planned; names per `../references/naming-conventions.md`

Do not use sci-fi panel language on mundane objects and do not greeble everyday props.
