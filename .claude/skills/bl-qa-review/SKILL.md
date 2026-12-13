---
name: bl-qa-review
description: "Final ship / no-ship gate for a Blender game asset - budget and checklist numbers, required screenshots, defect severities and a verdict template. Run after bl-critic is clean and before handoff."
---

# QA review (final gate)

Numbers first, pictures second, explicit verdict. `bl-critic` is the iterate-until-clean loop during the build; this skill is the single closing review of the finished asset.

## Steps

1. Collect the brief (budgets, size, profile, reference).
2. Numeric pass: `../references/validation-checklist.md` (scripted: `blender-asset-qa`; export check: `blender-interchange-qa`). With a reference add the gates from `../references/reference-brief.md` (IoU, dimensions, aspect).
3. Render: hero 3/4, opposite 3/4 or profile, front, side, top, back (clay and colour), one close-up of the most detailed area; at game resolution for the look check (profile P: 640x360). Wireframe overview optional.
4. List defects with severity; fix or reject; re-render the affected views; verdict.

## Severity

| Level | Meaning | Effect |
|-------|---------|--------|
| Blocker | wrong scale, broken normals, over budget, missing collision, fails export check | NO-SHIP |
| Major | silhouette unreadable, bad pivot, UV stretch, texture size or count out of profile | NO-SHIP until fixed |
| Minor | naming, small shading or palette drift | SHIP WITH NOTES |
| Note | optional polish | ignore |

## Verdict template

```
QA verdict: <asset>   Result: SHIP | SHIP WITH NOTES | NO-SHIP
Profile / budgets: tris n/limit, textures WxH x n, materials n
Dimensions: x y z (target x y z)       Reference IoU: front .. side .. top ..
Views captured: <list of files>
Blockers: ...   Majors: ...   Minors: ...
Retest after: ...
```

## Rules

- No verdict without rendered images for visual claims and numbers for budget claims.
- Re-check after each fix before changing the result to SHIP.
- Do not accept a budget overrun without the user's approval.
