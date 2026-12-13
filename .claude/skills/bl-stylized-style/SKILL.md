---
name: bl-stylized-style
description: "Stylized and hand-painted art direction for Blender game assets (shape language, proportions, palette ratios, painted-texture workflow with resolutions and values, simple toon/NPR setup). Merges the former stylized and hand-painted skills."
---

# Stylized and hand-painted

Deliberate shape language, limited palette, detail painted into textures instead of geometry. Budgets: profile L in `../references/polycount-budgets.md`. Shader setups: `references/npr-shaders.md`. For the PS1 look use `bl-lowpoly-style`.

## Shape language and proportion

| Shape | Reads as | Use |
|-------|----------|-----|
| Circle, oval | friendly, soft | heroes, cute creatures |
| Square, rectangle | stable, solid | architecture, guards |
| Triangle | dynamic, dangerous | villains, spikes, roofs |

Pick one dominant shape per character or faction and keep it. Exaggerate on purpose: head 25-40% of height (chibi to semi-realistic), hands 120-150% of realistic, oversized weapons and doors, tapered limbs, simplified joints. Silhouette must read as a flat black shape at 128 px.

## Palette (ratios and values)

- 3-5 core hues plus neutrals; 70% dominant neutral, 20% secondary, 10% accent (interactive items, threats). Examples with hex: `references/palette-examples.md`.
- Backgrounds desaturated, foreground subjects saturated. Adjacent parts differ by at least 15 points of value.
- Shadow colour is a shifted hue (cooler, a bit more saturated), not black. Highlights warmer.

## Texture setup

| Asset | Resolution | Notes |
|-------|-----------|-------|
| Prop | 256-512 px, power of two | 128-256 px/m |
| Hero prop / character | 512-1,024 px | 256-512 px/m |
| Kit atlas / trim | 1,024-2,048 px | shared by the whole kit |
| Tiling surface | 256-512 px, seamless | integer repeat |

Textures use sRGB, base colour only plus optional painted AO multiply; roughness is a flat value (0.7-0.9, metals 0.3-0.5); normal maps subtle or omitted; no photo-scan noise.

## Hand-painted workflow

1. Clay model with UVs first; seams at hidden edges; uniform texel density; 4-8 px padding at 512.
2. Flat base colour blocks per material region.
3. Light and shadow shapes painted as shapes, not baked gradients (single light direction, top-left by convention).
4. Hue shift: warm edge highlights, cool shadows. Soft AO painted in recesses.
5. Detail pass minimal and suggestive (a few brushstrokes, chips on contact edges).
6. Geometry supports paint: soft 1-2 segment bevels where paint should catch light; no micro-detail geometry.
7. Paint in Blender Texture Paint or an external painter; bake only AO or curvature to guide, never lighting into base colour. Kits share one atlas.

## Rendering look (simple)

- Two-to-three step lighting. In Blender: Diffuse BSDF > Shader to RGB > Color Ramp (constant interpolation, 2-3 stops) works in EEVEE; the Toon BSDF node works in Cycles only. See `references/npr-shaders.md`.
- Outline: Solidify modifier with negative thickness (about -0.01 to -0.03 m), flip normals on, material with backface culling and black emission; or Freestyle / Line Art when only renders are needed.
- Game engines: bake the look to textures, or recreate the shader in the engine; do not rely on Blender-only nodes surviving glTF export (only Principled BSDF and textures do).

## Checks

Silhouette test, palette ratio, texture size and count, no photoreal noise, shape language consistent across the set. Fresh-eyes review: `bl-critic`.
