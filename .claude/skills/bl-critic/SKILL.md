---
name: bl-critic
description: "Use after modeling or changing a Blender asset to check its quality: renders 6 views plus a close-up in clay and colour, a fresh subagent lists defects from the brief and images only, fix and re-render until 2 clean reviews. Includes numeric gates (dimensions, silhouette IoU, triangle budget, manifold geometry)."
---

# Critic loop

The builder reads its own renders as its author and sees what it meant to make. A reviewer that has never seen the build history judges only what is on the image. Idea adapted from the review rounds of the MIT-licensed blender-kiln project. Numeric gates decide dimensions and silhouette; images decide everything numbers cannot see.

## 0. Prepare

- Brief: `../references/reference-brief.md` (size, profile, budget, palette, silhouette features, reference). Write it down before round 1.
- Reference mattes if you have orthographic references: filled dark shape on a plain light background with a margin (or transparent PNG), one file per view.
- Scripts live in this skill's `scripts/`; run with `"$BLENDER_EXE" --background --factory-startup --python <script> -- <args>` (runner and paths: `blender-core`).

## 1. Numeric gates (each round, before rendering)

```
blender -b --factory-startup --python scripts/gates.py -- --blend asset.blend --objects SM_A,SM_B \
  --dims 0.6,0.4,1.3 --max-tris 600 [--allow-open SM_Card] [--ref-front f.png --ref-side s.png --ref-top t.png] --out gates.json
```

| Gate | Pass | Notes |
|------|------|-------|
| Dimensions | each world X,Y,Z within +-5% of `--dims` (metres) | evaluated mesh, after modifiers |
| Triangles | total <= `--max-tris` (profile budget) | |
| Loose geometry | 0 loose vertices, 0 loose edges | |
| Manifold | 0 non-manifold edges on closed objects | `--allow-open` for planes, cards, cloth |
| Degenerate | 0 zero-area faces, 0 duplicate vertices (1e-4 m) | |
| Silhouette | IoU >= 0.90 and aspect diff <= 3% per supplied matte | orthographic render from front (-Y), side (+X), top (+Z); both masks bounding-box normalised, so scale is checked by Dimensions |

Exit code 1 and JSON on stdout (`##JSON##`) if any gate fails. Fix gate failures first; do not review images of a model that fails dimensions or budget. For richer, UI-assisted silhouette work and diff overlays see `bl-reference-modeling` and `blender-image-to-3d` (`scripts/world_gate.py`, `compose_review.py`).

## 2. Render the review set

```
blender -b --factory-startup --python scripts/render_review.py -- --blend asset.blend --out review/round1 \
  [--objects SM_A,SM_B] [--size 640x360] [--closeup x,y,z,radius] [--color-type MATERIAL|TEXTURE|VERTEX]
```

Writes clay and colour renders of front, back, left, right, top, three-quarter and a close-up (point the close-up at the most detailed area), plus contact sheets `sheet_clay.png` and `sheet_color.png`. Workbench, no GPU needed. For the PS1 profile render at 640x360 with `--color-type TEXTURE`. Clay first: paint hides misplaced parts.

## 3. Fresh reviewer (every round)

Spawn a NEW subagent each round with the Agent tool (general-purpose). Give it only:
- the brief as written for the user, the reference image if any, the profile and budgets;
- the paths of this round's images (sheets plus single views and close-up);
- the checklist below.

Do not give it the build log, scripts, earlier critiques, what you changed, or your opinion of the result. Prompt:

```
You review a 3D game asset from images only, as its future player would. Brief: "<brief>". Profile/budget: <...>.
Images: <paths>. Check tile by tile: silhouette readable at game size; proportions vs brief; every part present;
materials/palette per brief; floating or intersecting parts; off-centre or misaligned parts (clay sheet, side and back
tiles); back and underside not left empty; surface noise or stretched texture; style consistency (<style skill rules>).
Report every defect as: view, location, severity (blocking = a player would notice, or detail), one-line fix.
Finish with one line: would you ship this as is (yes/no)? Judge only what you see; do not guess at intentions.
```

## 4. Loop

1. Write the reviewer's defects and your own as a numbered list (file `review/round<n>.md`): view, where, fix. No list means no round.
2. Fix all blocking defects (verify each against the render before acting; the reviewer can misread a shadow as a hole). Change one region per fix when two changes touch the same surface.
3. Re-run gates, re-render, spawn another fresh reviewer.
4. Stop when TWO consecutive fresh reviews report nothing blocking and gates pass. Cap: 8 rounds for a prop, 12 for a character or hero asset; at the cap ship and list what is still wrong.
5. A defect that returns after two fixes comes from the method: rebuild that part another way.

## Report

Rounds run, final gate numbers (dimensions error, tris/budget, IoU per view), list of fixed defects, remaining details, image paths.
