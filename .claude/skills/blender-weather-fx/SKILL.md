---
name: blender-weather-fx
description: "Use to add looping rain, snow, dust, ash or embers, wet surfaces, puddles with ripples, snow cover or storm lightning to a Blender scene, and to bake wet/snow masks or ripple flipbooks for Godot. Tools: precipitation, surface_weather, lightning."
---

# Weather effects in Blender (and what to bake for Godot)

Restored from EL4CTEO/blender-skills `blender-weather-fx` 2.0.0 (MIT). Three headless tools run through
`.claude/skills/blender-core/scripts/run_in_blender.py` (read blender-core first for the runner and `BLENDER_EXE`). All three are pure
`bpy`: no network, no shell, no file writes except the `.blend` named by `--save` (security review of every script done 2026-12-13).

For CowHorror the **game weather itself is made in Godot** (rain, snow, dust, fog; see gd-vfx and gd-particles-vfx). Use Blender for
(a) stills and renders that judge a look, (b) masks and flipbooks that Godot reads, (c) lightning timing. Section "Bake to Godot" says
which. Setup, outputs, naming: bl-director and blender-workflow-recipes.

## Before you start

Know the shot camera, effective fps, frame range, distance to the subject and the names of the ground surfaces. Meter scale. Render a
dry baseline first. Keep the original materials and world in a separate file: the tools edit the scene they are given and save only
with `--save`.

## Layer a rainy night (96-frame loop, each output feeds the next)

```bash
python .claude/skills/blender-core/scripts/run_in_blender.py --blend night.blend --tool precipitation -- --type rain --intensity heavy --ground Street Roofs --wind 2 0 --loop-frames 96 --seed 13 --save rain.blend
python .claude/skills/blender-core/scripts/run_in_blender.py --blend rain.blend --tool surface_weather -- --objects Street Walls --wetness 0.7 --puddles 0.4 --ripples 0.7 --streaks 0.5 --save wet.blend
python .claude/skills/blender-core/scripts/run_in_blender.py --blend wet.blend --tool lightning -- --frames 24 72 --strokes 3 --no-sky --save storm.blend
```

Each tool takes `-- --help` for its flags. Results are JSON (`ok`, counts, warnings). Omit lightning for a seamless loop unless its
timing is matched across the cut.

- **Air.** Rain reads only against a darker background with side or back light. Start at `moderate` and raise `--distance` before
  `--density`. Check `box_m`, `count` and any cap warning (`--max-count` 400000). Wind is horizontal X/Y in m/s. Types: `rain`,
  `snow`, `dust`, `ash` (falling), `embers` (rising). The system is Geometry Nodes, deterministic, no simulation, any frame renders alone;
  values stay editable on the `ENV_Weather_<Type>` object's modifier. The viewport shows a fraction of the count (10%).
- **Contact.** `--ground` objects interrupt precipitation (raycast) and carry the splash crowns. Inspect roof edges and shelter.
  `--no-splash` where ground contact is out of frame.
- **Surfaces.** `surface_weather` inserts one `ENV_Weather` group before every Principled BSDF of the named objects; originals are
  stored and `--remove` restores them exactly. Parameters: `--wetness`, `--puddles` (up-facing only), `--ripples` (only inside puddles),
  `--streaks` (walls), `--snow`, `--snow-depth` (adds a Geometry Nodes shell; check thin edges and triangle cost with blender-asset-qa),
  `--porosity`, `--scale`, `--vertex-mask`. Masks are in world space so puddles line up across objects. Check that the intended Principled
  shader is on the output path. Remove stacked effects in reverse order.
- **Flash.** `--frames` gives flash starts; each event is 3-4 return strokes about 50 ms apart. `--no-bolt` for off-screen light,
  `--no-sky` to leave an existing world untouched (otherwise it keyframes the World background strength). Review the frame before
  the hit, the peak and the decay. 1-3 flashes per shot, more reads as a strobe.

## Snow, dust, ash, embers

```bash
python .claude/skills/blender-core/scripts/run_in_blender.py --blend morning.blend --tool precipitation -- --type snow --intensity moderate --ground Terrain Roofs --seed 27 --save snowfall.blend
python .claude/skills/blender-core/scripts/run_in_blender.py --blend snowfall.blend --tool surface_weather -- --objects Terrain Roofs --snow 0.8 --snow-depth 0.06 --vertex-mask --save winter.blend
```

Dust shows only in beams of light, so pair it with fog or light shafts. Reference values (fall speeds, sizes, albedo, wet-surface
rules, lightning timing) are in `references/weather-values.md`.

## Verify

Compare frame 1 with frame 1 + loop length and look at the last delivered frame for a duplicated endpoint. Judge in rendered frames, not
the viewport (blender-rendering, bl-critic for the render-and-critique loop).

## Bake to Godot

Rain and snow instances are never exported as geometry: Godot recreates them at runtime. What crosses the bridge, short form (details,
flags and caveats in `references/godot-handoff.md`):

| Need in Godot | From Blender | Notes |
|---|---|---|
| Wet / puddle / snow mask on level meshes | `surface_weather ... --vertex-mask` writes colour attribute `ENV_Weather` (R puddle, G snow, B wall/streak) and makes it active | glTF `export_vertex_color=ACTIVE`; Godot reads it as `COLOR` in a shader (values 0..1). Conflicts with meshes whose `COLOR_0` already holds painted albedo (the project's `psx_lit` has `use_vertex_color`): use a baked mask texture there |
| Mask as a texture | bake with blender-texture-baking, or paint it | Pack into an unused channel; nearest filter keeps the PS1 look |
| Ripple, splash, drip flipbook | render a short top-down loop with `surface_weather` (puddles + ripples) on a plane, orthographic camera, transparent or black background; tile the frames into an atlas | `ffmpeg ... -vf "scale=64:64,tile=8x8"`; Godot side: `particles_anim_h_frames/v_frames/loop` on the draw material (gd-particles-vfx) or a maneki `flipbook` node (gd-vfx) |
| Puddle decals | flat planes, 2 mm or more above the floor (never coplanar) | or Godot `Decal` nodes (gd-3d-essentials) |
| Snow cover mesh | apply `ENV_SnowCover`, then blender-asset-qa and blender-game-optimization | triangles are a budget; prefer a shader mask |
| Lightning | timing only: keep the flash envelope (3-4 strokes, 50 ms, 0.2-0.5 s) | recreate as a `light_energy` Tween plus a sky/ambient flash in Godot |

**Prefer Godot GPUParticles3D / maneki effects** for anything that moves at runtime: rain and snow around the camera (a camera-following
box, thousands of GPU particles), splashes, embers, dust, mist. Precipitation here is a baked Geometry Nodes loop tied to one camera
path; it is for pre-rendered shots and look-development stills. Use Blender bakes only for static data (masks, decals, snow mesh) and
flipbooks that Godot plays.

PS1 note: `psx_lit` sets `specular_disabled`, so Blender's wet gloss does not survive. A wet floor in this game is a darker, slightly
more saturated albedo (porous materials darken 20-50%, see the values file) plus sparse bright decals or a few emissive streaks, not a
mirror. Judge it in a Godot render at 640x360.

Everything in the table is **untested** in this project: run the export, open the glb in Godot, look at the shader result in a render.
