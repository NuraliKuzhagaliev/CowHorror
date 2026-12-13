---
name: bl-vegetation-artist
description: "Trees, plants and grass for games in Blender: mesh vs card decision per profile, triangle budgets, leaf atlas rules, wind vertex colours, canopy LODs and impostors, ground pivots. PS1 mode uses chunky solid-mesh trees with no alpha cards."
---

# Vegetation artist

Budgets: `../references/polycount-budgets.md`. Style: `bl-lowpoly-style`, `bl-horror-psx`. Scatter and terrain: `blender-environment-kits`, `blender-geometry-nodes`. LOD tooling: `bl-lod-pipeline`.

## Path decision

| Need | Approach |
|------|----------|
| PS1 horror (profile P) | solid low-poly trunk and canopy chunks, 100-600 tris, 128 px bark/leaf texture, no alpha blending (nearest-filtered alpha cut at most) |
| Premium low poly (L) | trunk + stylised canopy blobs 300-2,500 tris, palette or atlas |
| Realistic hero tree (H) | branch hierarchy + leaf cards 5,000-15,000 tris |
| Background forest | instances of 2-4 variants, impostor at distance |
| Grass | crossed cards or single strips, 2-50 tris per clump; scatter with geometry nodes |

## Workflow

Trunk and branch blockout (silhouette first) -> branch levels -> leaf clusters or cards -> atlas material -> wind vertex colours -> LODs -> scatter test. Origin at the ground contact centre; Z up; real size (pine 8-15 m, oak 10-20 m, bush 0.8-2 m).

## Leaf cards (profiles L/H only)

- One atlas with several leaf/branch variants; 512-1,024 px for L, 1,024-2,048 for H; pivot at the card base (stem).
- Alpha clip or dither, never smooth blending on dense foliage (sorting and cost). Same light response across the atlas.
- Card count matters more than triangles: merge small twigs on lower LODs.

## Wind vertex colours

`VC_Wind` colour attribute, 0 at the trunk base to 1 at the tips (R for primary sway, G for branch flutter, B per-leaf phase if needed). Export as a colour attribute and read it in the engine shader; document which channel does what. Only the engine animates it.

## LOD chain (L/H)

LOD0 trunk + branches + cards; LOD1 fewer cards, merged twigs; LOD2 canopy clusters; LOD3 billboard impostor. Targets: 100% / 45% / 20% / impostor. Keep canopy silhouette area within 10% across LODs.

## Rules

No unique mesh per leaf; plan the impostor for dense forests; ground pivot correct for scatter; keep leaf alpha cheap; in horror, bare trunks and dead branches read better than full canopies (silhouette against fog).
