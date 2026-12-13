# Blender weather to Godot 4.7 (CowHorror)

Replaces upstream's `realtime-engines.md` (Unreal, Unity and Roblox parts dropped). Marks: **docs** = confirmed on
docs.godotengine.org/en/4.7 on 2026-12-13; **upstream** = stated by EL4CTEO's skill; **untested** = not run here.

## 1. Vertex-colour mask

1. `surface_weather --objects Floor Walls --puddles 0.4 --snow 0 --vertex-mask --save wet.blend` writes a FLOAT_COLOR POINT attribute
   `ENV_Weather` on each mesh: R puddle, G snow, B wall/streak exposure, A 1. It becomes the active colour attribute (the previous
   active name is stored on the mesh and restored by `--remove`). Only the first object's name is reported in the JSON.
2. Export with blender-export-pipelines: glTF `export_vertex_color="ACTIVE"` (or `"NAME"` with `export_vertex_color_name="ENV_Weather"`).
   Masks are linear data: FBX needs `colors_type="LINEAR"` (**upstream**).
3. Godot: the mesh carries `COLOR`. In a spatial shader `COLOR` is `inout vec4` in `vertex()` ("limited to values between 0.0 and 1.0")
   and `in vec4` in `fragment()` (**docs**). Pass R/G/B to the fragment and darken/tint. Sketch (**untested**), added to a copy of the
   level shader, not to the shared `psx_lit` unless the cost is acceptable:

```glsl
global uniform float wetness;           // 0..1, from Settings or the level; declare in Shader Globals
// in fragment(), after ALBEDO:
float puddle = COLOR.r * wetness;
ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.55, 0.6, 0.65), puddle);   // darker, cooler when wet
```

4. Conflict: the project's `psx_lit.gdshader` multiplies `COLOR.rgb` into the albedo when `use_vertex_color` is true (painted colour).
   A mesh cannot use `COLOR_0` for both. For such meshes bake a mask texture instead (blender-texture-baking) or compute puddles in
   Godot from world position and normal noise, as `surface_weather` does in Blender.
5. If the Godot `StandardMaterial3D` path is used for an unshaded prop, `vertex_color_use_as_albedo` (default false, **docs**) must be
   on to see colours at all; for masks use a shader instead.

## 2. Ripple and splash flipbooks

1. In Blender: a plane with the floor material, `surface_weather --puddles 1 --ripples 1`, orthographic top-down camera, a loop of
   24-32 frames at 24 fps (ripple phase repeats because the group's time is `frame / fps`; check the seam).
2. Render PNGs with blender-rendering (EEVEE is enough; transparent background if it shows a coloured ring on alpha, otherwise render a
   black background and use the luminance as alpha in Godot).
3. Atlas: `ffmpeg -v error -y -framerate 24 -i ripple_%04d.png -vf "scale=64:64,tile=8x4" -frames:v 1 ripple_atlas.png`
   (pattern as in gd-capture, **untested** for this size). Import with nearest filter.
4. Godot options (**docs**): `BaseMaterial3D.particles_anim_h_frames`, `particles_anim_v_frames`, `particles_anim_loop` need
   `billboard_mode = BILLBOARD_PARTICLES` (default is disabled); or the maneki `flipbook` node (gd-vfx, `tiles` columns and rows, `fps`
   or spread over life). Ground ripples as flat particles: maneki `orient: "flat"` with `shape: "ring"` (see gd-vfx particles reference).

## 3. What Godot does at runtime instead

| Effect | Godot tool |
|---|---|
| Rain / snow around the player | maneki `environment/rain_3d`, `environment/snow_3d` (camera volume, splash children), or GPUParticles3D in a box that follows the camera (gd-particles-vfx) |
| Dust in light | maneki `dust_motes_3d`, or a GPUParticles3D under the flashlight |
| Fog, mist | `FogVolume`/depth fog (gd-3d-essentials), maneki `fog_bank_3d` |
| Lightning | a `light_energy` Tween on a DirectionalLight3D plus a sky flash; envelope from `lightning.py` (3-4 strokes, 50 ms apart) |
| Splash decals, wet marks | `Decal` nodes pooled in a ring buffer (gd-vfx recipes) |

## 4. Budgets

Rain in this game: hundreds to a few thousand GPU particles, never per-drop geometry. Masks cost nothing extra if the mesh already has
a colour attribute; a texture mask shares an existing packed channel. Look at the final 640x360 frame: sub-pixel drops disappear and
rain must be thicker than physical to read.
