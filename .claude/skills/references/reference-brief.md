# Reference brief and match gates

Use when the user gives a photo, concept art or blueprint to match. Write the brief BEFORE building. Gates are numbers; renders are for locating the next fix. Full loops: `bl-critic`, `bl-reference-modeling` (real objects from blueprints), `blender-image-to-3d` (game asset from images), `blender-lpm-skill` (palette low poly).

## Brief (fill, keep short)

```
Asset / purpose:        <name>, hero|standard|background
Profile:                P (PS1) | L (premium low poly) | H (high detail)   -> references/polycount-budgets.md
Real size (m):          L x W x H, evidence (door, hand, known object)
Views available:        per image: front|side|top|3/4|concept, ortho or perspective, camera angle/lens estimate
Proportions (5-10):     ratios measured on the image (e.g. height:width 2.1, handle = 0.3 of length)
Silhouette features:    3-5 shapes that identify the object at gameplay distance
Palette (5-8 hex):      sampled from the image, with roles (main, dark, accent, emissive)
Materials:              per part: matte/gloss, metal/non-metal, wear
Inferred (not visible): every side or part the images do not show, and the guess
Budget:                 tris, texture size and count, materials
Export:                 engine, format, pivot, collision
```

Orthographic images define dimensions. Perspective concepts define detail and colour only, never proportions. On conflict the orthographic view wins; record the conflict.

## Build order

1. Camera and scale first (1 unit = 1 m, reference planes at true size, human or door scale object).
2. Silhouette and proportions (primary masses only).
3. Secondary forms (panel breaks, steps, recesses) before small details.
4. Materials from the sampled palette. Lighting after materials.
5. Compare loop: render, measure, list deltas, fix the largest one; max 3 rounds per phase, then report what remains.

## Numeric gates

| Gate | Pass |
|------|------|
| Dimensions | each axis within +-5% of the brief (+-2% for hero forms) |
| Silhouette IoU vs reference matte | >= 0.90 per orthographic view (>= 0.75-0.85 when the reference is perspective) |
| Aspect ratio of silhouette | within 3% |
| Triangles | <= budget |
| Palette | each main colour within about 10% in value and hue of the sample |

## Visual categories to rate (Match / Close / Miss)

Camera and framing, silhouette and proportions, depth and surface breakup (not a flat box), materials and value range, lighting direction and mood, hero features present. Pass = no Miss in silhouette or proportions and at most one Miss elsewhere; every Miss gets one concrete fix ("handle 12% too short", "left shoulder 3 cm too high").

## Auto-fail

Wrong side of the object facing the camera, subject fills a different part of the frame than the reference, model still primitive boxes after the blockout phase, detail added before the silhouette passed.
