---
name: bl-horror-psx
description: "Use for horror, creepy or PS1-era survival-horror assets in Blender: palette, triangle and texture budgets, material values, light and fog recipe, sparse-detail rules, analog props, sub-style lanes."
---

# Horror, PS1 crunch

Tension from absence: few objects, bad light, familiar spaces that are slightly wrong. Geometry and textures stay cheap (profile P in `../references/polycount-budgets.md`); the budget saved goes into lighting, fog and layout. Mesh and texture rules: `bl-lowpoly-style` (mode PS1). Godot side: `gd-3d-essentials` (lights, fog, decals), `gd-shader-basics` (PS1 shader).

## Pick one lane (see `references/lanes.md`)

Silent Hill (fog, rust, industrial otherworld) | Fear to Fathom (domestic, forests, flashlight) | Puppet Combo (PSX crunch, VHS, slasher sets) | corporate/office | cabin, hospital, forest, urban decay. Do not mix lanes in one scene without the user asking.

## Palette (sample into the brief as hex)

| Role | Hex | Use |
|------|-----|-----|
| Base wall/floor | `#5A6058` gray-green | 60-70% of the image |
| Shadow | `#0A0C0A` near black | recesses, ceilings, backgrounds |
| Cold light | `#B8C4A0` sick yellow-green, or `#8FA8B0` cold cyan | fluorescents, moonlight |
| Warm practical | `#D9A35A` | one lamp, TV, candle per scene (sparingly) |
| Accent (blood, rust) | `#4A1515` dried red, `#6B3A1E` rust | under 5% of surface |

Desaturate: keep saturation under 35% except the accent and emissives. 16-64 colours per texture, dithered gradients. Value contrast between adjacent surfaces at least 15 points so shapes read in the dark.

## Materials (Principled values for review renders; engine uses unlit textures + shader lights)

| Surface | Base colour (value) | Roughness | Notes |
|---------|---------------------|-----------|-------|
| Stained concrete | gray-green, V 25-40% | 0.9 | water stains in the texture, not bullet holes |
| Peeling paint | wall colour over concrete | 0.8 | mask in a vertex colour channel or in the texture |
| Rust metal | `#6B3A1E` family | 0.85 | |
| Yellowed plastic | beige to `#C9B77A` | 0.6 | |
| CRT screen | emission green-white, low strength | n/a | one per room max |
| Linoleum / tile | pale green or cream, dirty | 0.5 | |

## Light and camera recipe

- One practical source per space (bare bulb, fluorescent tube, TV, flashlight). Key to fill at least 8:1. Everything else near black.
- Flicker on 1-2 lights only. Visible light-source meshes (tube with a housing, bulb with a socket).
- Fog mandatory: colour = darkest palette tone, start near 2-4 m, background geometry may be incomplete behind it (do not model what fog hides).
- Review camera at player eye height 1.6 m, FOV about 70-75 degrees, low ceiling feel. Test from the player's path, not from above.
- In Blender review renders: 640x360, flat or EEVEE with one light plus world colour close to the fog colour, no AA.

## Spatial rules

| Element | Value |
|---------|-------|
| Corridor width | claustrophobic 1.2 m, institutional 1.8 m, grand decay 3 m |
| Ceiling | tension zones 2.2-2.4 m, false-safe rooms 2.8 m |
| Doors | slightly off: +-5-8% height or width |
| Detail density | foreground 1-2 narrative objects, midground structure only, background fog |
| Narrative props | at most one per room; asymmetry and wear on contact points (handles, corners) |
| Flow | entry (lit) -> transition (dim) -> reveal (dark, one source) -> payoff object; a blind 90-degree turn before story beats |

`references/horror-layouts.md` (corridor types) and `references/analog-props.md` (80s-90s props, institutional and domestic uncanny items, mesh notes) hold the details. Props are 30-600 tris; names `SM_Prop_<Type>_<NN>`.

## Do and don't

- Do: sparse sets, wrongness by proportion, damage from neglect (water stains, peeling), modular repetition for oppressive interiors, sound-friendly long corridors.
- Don't: even bright lighting, full global illumination looks, PBR micro-detail as the main look, gore everywhere, modern smartphones, dense vegetation outside forest horror, over-detailed backgrounds visible only in darkness.

## Check

Render the shot in clay under the one-light recipe, then in colour. Fresh-eyes review with `bl-critic` using the lane name and palette as the brief. Export via `bl-godot-export`.
