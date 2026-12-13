---
name: bl-creature-artist
description: "Creature and animal modeling for games (quadrupeds, bipeds, winged, serpentine, insectoid, hybrids) with skeleton-first blockout, anatomy landmarks, silhouette rules, per-profile triangle budgets and rig-ready topology. Includes a bovine (cow) proportion starter for CowHorror."
---

# Creature artist

Anatomy-grounded blockout, silhouette first, topology that deforms. Budgets: `../references/polycount-budgets.md` (creatures: profile P 500-2,500 tris; L 3,000-10,000; H 20,000-100,000). Style: `bl-lowpoly-style` / `bl-horror-psx` / `bl-stylized-style`. Sculpt and retopo: `blender-sculpting`, `blender-retopology-uv`. Rigging and animation: `blender-character-rigging`, `blender-animation`. Photo-based builds: `blender-image-to-3d`.

## Workflow

1. Brief: species or base animal, real size (m), behaviour read (predator, prey, wrongness), profile, rig needs, reference photos (several angles).
2. Skeleton blockout: place joint centres (spine segments, limbs, jaw, tail) as an armature or empties, check range of motion; hand-sized proportions come from the reference, not memory.
3. Mass blockout with mirrored primitives over the skeleton; silhouette check from the gameplay camera, flat clay, at the on-screen size.
4. Surface forms. Profile P: shape the low-poly directly (no sculpt); profile L/H: sculpt or subdivide, then retopologise with loops at every joint.
5. UVs and texture per profile; weight paint; test in 3 extreme poses (attack, crouch, turn).
6. Numeric checks, `bl-critic`, export (`bl-godot-export`, skinned meshes keep deform bones only).

## Types and key forms

| Type | Skeleton base | Key forms |
|------|---------------|-----------|
| Quadruped | dog / horse / bovine | shoulder mass, haunches, elbow points back, hock bends back |
| Biped | human / primate | upright spine, heel plant |
| Flying | bat / bird | wing root at shoulder, keel chest, wingspan 2-3x body (bird), 3-5x (dragon) |
| Aquatic | fish / shark | lateral line, fin placement |
| Serpentine | snake | segmented ribcage |
| Insectoid | arthropod | segmented body, jointed legs |

Details: `references/quadruped-anatomy.md`, `references/flying-creatures.md`.

## Bovine starter (verify against the project's own reference)

Adult cow (approximate): withers height 1.3-1.5 m, body length 2.0-2.5 m, head about 0.5 m, legs about 45% of withers height, wide barrel torso, hip bones (hooks) visible, pendulous udder or none, tail to the hocks. Heavy forward-and-down head posture; neck thick, horizontal. Profile P: body 8-sided torso loop ring x 6 rings, legs 6-sided, about 600-1,200 tris total; horror variants distort proportions on purpose (too-long neck, wrong joint count) after the normal form reads.

## Detail tiers

| Tier | Detail | Method |
|------|--------|--------|
| Primary | overall mass | blockout |
| Secondary | muscle groups, joints | extrusion or sculpt |
| Tertiary | skin folds, veins | sculpt (profile L/H) or texture (profile P) |
| Micro | scales, pores, scars | normal map (profile H) or painted texture |

## Hybrids

Separate meshes for organic and mechanical parts (`SM_Creature_Bio`, `SM_Creature_Mech`); mechanical parts use constraints or rigid parenting, organic parts use weights.

## Rules

- Reference real anatomy even for monsters; plan the rig joints during blockout.
- Hero face, hands/hooves, and joints get more triangles; belly and inner legs less.
- Four bone influences per vertex or fewer for game export.
- No uniform detail density; match the profile tier to camera distance.
- Retopologise before rigging any sculpted creature (profile L/H).
