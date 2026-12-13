---
name: bl-director
description: "Start here for ANY request to create, model, fix, texture or export a 3D asset in Blender for CowHorror. Plans brief, budgets, reference, blockout, numeric checks, render critique and export, and names which skill to run at each step."
---

# Blender asset pipeline (router)

Defaults for this user: Windows, Blender 5.3, project `D:\CowHorror` (first-person co-op horror, PS1 low-poly look, Godot 4.7). Profile P (PS1) unless the user asks for premium low poly (L) or high detail (H). Shared docs live in `../references/`.

## 1. Brief (before touching Blender)

Write the brief from `../references/reference-brief.md`. If any image is attached, fill it fully. Minimum fields:

```
Asset | purpose (hero/standard/background) | real size in m | style | profile P/L/H
Budget: tris, texture size, materials | animation: none/rigged/animated | export: engine+format
Pivot | collision | what is inferred (not visible in references)
```

Ask the user only what the images and project cannot tell (max 3 questions). Otherwise state the assumption and continue.

## 2. Budgets and style

| Need | Skill / doc |
|------|-------------|
| Triangle and texture budgets | `../references/polycount-budgets.md` |
| PS1 / premium low poly look | `bl-lowpoly-style` |
| Horror art direction (PSX crunch, fog, props, layouts) | `bl-horror-psx` |
| Painted or NPR stylized look | `bl-stylized-style` |
| Realistic PBR look | `blender-pbr-materials`, `blender-lighting-lookdev` |

Pick one style skill; do not mix styles without the user saying so.

## 3. Reference

| Situation | Skill |
|-----------|-------|
| Image / concept to a game asset (any category, gated phases) | `blender-image-to-3d` |
| Real object from blueprints (proportions, silhouette IoU) | `bl-reference-modeling` |
| Palette low-poly asset from primitives with a fixed tri budget | `blender-lpm-skill` |
| No reference | gather one first (photos, orthographic drawings); do not model recognisable real objects from memory |

## 4. Blockout and build

Primitives at true scale, silhouette first, then secondary forms, then detail. Route by asset type:

| Asset | Skill |
|-------|-------|
| Everyday or hero prop, kitbash | `bl-prop-artist` |
| Hard-surface / mechanical | `blender-hardsurface-modeling` |
| Rooms, modular kits, scene layout | `bl-environment-artist` (+ `blender-environment-kits`, `blender-geometry-nodes`) |
| Trees, plants, grass | `bl-vegetation-artist` |
| Creatures, animals | `bl-creature-artist` (+ `blender-sculpting`, `blender-retopology-uv`) |
| Characters, rigs, animation | `blender-character-rigging`, `blender-animation` |
| UVs, texel density | `blender-retopology-uv` |
| Textures, wear, vertex colour masks | `blender-texturing`, `blender-texture-baking` |
| Lighting a scene or review rig | `blender-lighting-lookdev` |

Run code through `../references/execution.md` (headless runner from `blender-core`, or MCP `execute_blender_code`). Keep the build as a re-runnable script.

## 5. Numeric checks (before any render opinion)

- Dimensions within +-5% of the brief, triangles within budget, transforms applied, origin at pivot, no loose or non-manifold geometry: `../references/validation-checklist.md`, scripted by `blender-asset-qa`.
- With a reference: silhouette IoU >= 0.90 (orthographic) per view. Gates and tools: `bl-critic`.
- Over budget: `bl-lod-pipeline` and `blender-game-optimization`.

## 6. Render critique

`bl-critic`: 6 views plus close-up in clay and colour, a fresh subagent lists defects from the brief and images only, fix, re-render, stop after 2 consecutive clean reviews. Final ship/no-ship verdict: `bl-qa-review`.

## 7. Export

| Step | Skill |
|------|-------|
| Collision proxies, names | `bl-collision-proxy` |
| LODs (profiles L/H) | `bl-lod-pipeline` |
| GLB for Godot, import hints, vertex colours | `bl-godot-export` |
| Re-import check of the exported file | `blender-interchange-qa` |
| Godot-side import settings, PS1 shader, low-res pipeline | `gd-assets-pipeline`, `gd-shader-basics`, `gd-rendering-pipeline` |

## Flows

```
PS1 prop:      brief(P) -> bl-lowpoly-style -> bl-prop-artist -> numeric checks -> bl-critic -> bl-collision-proxy -> bl-godot-export
Horror room:   brief(P) -> bl-horror-psx -> bl-environment-artist -> numeric checks -> bl-critic -> bl-godot-export
From an image: brief -> blender-image-to-3d (owns phases and gates) -> bl-critic -> bl-godot-export
Real object:   brief -> bl-reference-modeling -> style skill -> bl-critic -> bl-godot-export
Creature:      brief -> bl-creature-artist -> blender-retopology-uv -> blender-character-rigging -> bl-critic -> bl-godot-export
```

## Rules

- Do not export before the numeric checks pass; re-import the export and compare.
- No small details before silhouette and proportions pass.
- One material per asset where the profile allows; reuse atlases.
- No destructive operation without a saved backup.
- Report: files written, tris/dimensions/textures versus budget, checks run with numbers, what is inferred, what is not done.
