---
name: gd-shader-basics
description: "Godot 4.7 shader language for the PS1-style horror look - spatial shader structure, vertex snapping, affine UV, per-pixel lights, dither/colour-depth post-process on the low-res SubViewport, global and instance uniforms, render modes, and common mistakes. Use when writing or changing .gdshader files."
---

# Shaders for the PS1 look (Godot 4.7)

Project context: one world shader `assets/shaders/psx_lit.gdshader` (vertex snapping to the 320x180 grid, affine UV, nearest filter, per-pixel light so flashlight shadows work) applied by `PsxMaterial.apply_to`; one post shader `psx_post.gdshader` (5-bit colour, Bayer dither, vignette, colour grade) on the `Screen` SubViewportContainer. Related skills: gd-3d-essentials (lights, fog), gd-rendering-pipeline (low-res pipeline), gd-particles-vfx.

## 1. Basics
- `shader_type spatial | canvas_item | particles | sky | fog`. A `Shader` is the code, `ShaderMaterial` an instance holding uniform values.
- Uniform hints: `source_color` (colour picker + sRGB), `hint_range(min, max, step)`, `filter_nearest`, `filter_linear_mipmap`, `repeat_enable` / `repeat_disable`, `hint_normal`, `hint_screen_texture`, `hint_depth_texture`, `hint_normal_roughness_texture`.
- Set from code: `mat.set_shader_parameter(&"name", value)`. Per-instance values without duplicating the material: declare `instance uniform vec4 tint : source_color;` and call `mesh_instance.set_instance_shader_parameter(&"tint", c)` (works on `GeometryInstance3D`; practical maximum is 16 instance uniforms per shader; no textures or arrays).
- Global values shared by all shaders (PS1 jitter strength, dither on/off, time-of-day): `global uniform float psx_jitter;` in the shader plus a declaration under Project Settings > Shader Globals (`RenderingServer.global_shader_parameter_add()` also exists, but then the shader cannot be saved/compiled before it ran, so prefer Project Settings), then `RenderingServer.global_shader_parameter_set(&"psx_jitter", 0.5)`. A global must exist in Project Settings when the shader is saved or the shader fails to compile; setting an undeclared one from code only logs an error.
- `SCREEN_TEXTURE` / `DEPTH_TEXTURE` built-ins no longer exist (Godot 3): use `uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;`. On Forward+ reading it makes Godot copy the screen once per frame; keep the number of such shaders small.

## 2. Spatial shader skeleton for the PS1 world
```glsl
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;   // no PBR highlights; add vertex_lighting only if you drop per-pixel flashlights

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 grid = vec2(320.0, 180.0);           // snap resolution
global uniform float psx_jitter;                   // 0 = off, 1 = on (declare in Shader Globals)

varying vec3 affine_uv;                            // xy = UV * w, z = w

void vertex() {
    vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
    vec4 snapped = clip;
    snapped.xy = floor(clip.xy / clip.w * grid * 0.5 + 0.5) / (grid * 0.5) * clip.w;
    POSITION = mix(clip, snapped, psx_jitter);     // POSITION must be written on EVERY path once used
    affine_uv = vec3(UV * clip.w, clip.w);
}

void fragment() {
    vec2 uv = mix(UV, affine_uv.xy / affine_uv.z, step(0.5, psx_jitter));
    ALBEDO = texture(albedo_tex, uv).rgb * tint.rgb;
    ROUGHNESS = 1.0;
}
```
Why it works:
- Vertex snapping: the vertex is quantised in normalised device coordinates, so geometry wobbles on the low-res grid as the camera moves. Grid should match the SubViewport size (640x360 here; the project snaps at half that on purpose for chunkier wobble).
- Affine UV: Godot interpolates varyings perspective-correctly. Passing `UV * w` and `w` and dividing in `fragment()` cancels the correction and yields screen-linear (PS1) texture warping.
- Large meshes (floors, walls longer than ~6 m) must not be snapped or affine-mapped: one corner behind the camera plane sweeps across the screen. The project excludes meshes over `PsxMaterial.MAX_SNAPPED_SIZE`; subdivide big surfaces instead if you want the effect.
- **Lesson from this project:** if `POSITION` is assigned on only some code paths, the vertex lands at the origin and the picture tears into triangle fans. Always assign it unconditionally.
- `MODELVIEW_MATRIX`, `PROJECTION_MATRIX` are available in `vertex()`; with `render_mode skip_vertex_transform` you must transform `VERTEX`/`NORMAL` into view space yourself.
- Keep transparent materials on StandardMaterial3D or a separate shader; writing `ALPHA` moves the object to the transparent pass (sorted, no depth write by default).

## 3. Useful render modes (spatial)
`unshaded`, `wireframe`, `cull_back|front|disabled`, `depth_draw_opaque|always|never`, `depth_prepass_alpha`, `depth_test_disabled`, `blend_mix|add|sub|mul|premul_alpha`, `diffuse_burley|lambert|lambert_wrap|toon`, `specular_schlick_ggx|toon|disabled`, `vertex_lighting` (per-vertex lighting, cheap, gouraud look), `shadows_disabled`, `ambient_light_disabled`, `fog_disabled`, `world_vertex_coords`, `skip_vertex_transform`, `particle_trails`, `shadow_to_opacity`, `alpha_to_coverage`. Wrong names are compile errors, so copy from here or the docs.

## 4. Post-process on the low-res screen (canvas_item)
Put the shader on the `SubViewportContainer` (its `TEXTURE` is the rendered 640x360 frame), not on a full-screen ColorRect over everything, so the HUD stays crisp and unposterised.
```glsl
shader_type canvas_item;

uniform vec2 low_res = vec2(640.0, 360.0);
uniform float levels = 31.0;                        // 5 bits per channel
global uniform float psx_dither;                    // 0..1 strength
uniform float vignette : hint_range(0.0, 1.0) = 0.35;

const float BAYER[16] = float[16](
    0.0, 8.0, 2.0, 10.0,
    12.0, 4.0, 14.0, 6.0,
    3.0, 11.0, 1.0, 9.0,
    15.0, 7.0, 13.0, 5.0);

void fragment() {
    vec3 c = texture(TEXTURE, UV).rgb;
    ivec2 p = ivec2(UV * low_res) & ivec2(3);       // pixel in the 4x4 Bayer tile
    float t = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0;
    vec3 q = floor(c * levels + mix(vec3(0.5), vec3(t), psx_dither)) / levels;
    float v = smoothstep(0.85, 0.25, distance(UV, vec2(0.5)));
    COLOR = vec4(q * mix(1.0, v, vignette), 1.0);
}
```
- Sample with nearest filtering on the container and integer scaling, or the dither pattern shimmers.
- Order matters: tonemap and Environment effects run before this; dither last.
- Do dither/posterise in sRGB display space, not on linear HDR values; the canvas shader already sees the tonemapped 0-1 image.
- Accessibility: a "clean" setting should set `psx_dither`, vignette and jitter globals to 0 (the project's Settings does this).

## 5. Reading depth / screen in a spatial shader
```glsl
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
void fragment() {
    float depth = texture(depth_tex, SCREEN_UV).x;
    vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);        // Forward+ / Vulkan depth range 0..1
    vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
    view.xyz /= view.w;
    float linear_depth = -view.z;                          // metres in front of the camera
}
```
Use for soft particles, contact foam, ghost "intersection" glow. Needs a Forward+/Mobile renderer, fine here.

## 6. Particle and sky shaders
Only needed for effects `GPUParticles3D` + `ParticleProcessMaterial` cannot do (see gd-particles-vfx). Billboard card shader: `render_mode unshaded, blend_add, depth_draw_never;` and `MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);` in `vertex()` (that is the official billboard recipe; or just set `billboard_mode` on a StandardMaterial3D).

## 7. Compositor effects (advanced)
`CompositorEffect` (a `Compositor` on `WorldEnvironment` or `Camera3D`) injects compute/draw passes at PRE_OPAQUE, POST_OPAQUE, POST_SKY, PRE_TRANSPARENT, POST_TRANSPARENT; uses `RenderingDevice` directly and is GDScript-only friendly but heavy to write. Do not use it unless depth/normal-aware full-screen passes are really needed; the 2D post shader above covers this style.

## 8. Pitfalls
| Symptom | Cause / fix |
|---|---|
| Mesh collapses to a point/fans | `POSITION` not written on every path |
| Texture warps wildly on big walls | Affine mapping on long polygons; exclude or subdivide |
| Shader has no effect | `material_override` vs surface material precedence; `material_overlay` adds a second pass |
| Colours too dark/light | Missing `source_color` on colour uniforms or textures (sRGB vs linear) |
| Texture smooth instead of pixelated | Add `filter_nearest` on the sampler hint (not project default) |
| Compile error on `global uniform` | Not declared in Project Settings > Shader Globals (must exist when the shader is saved); names are case-sensitive |
| `textureQueryLod` compile error after upgrade | In 4.7 it is allowed only in `fragment()` |
| Shader cost in a crowded scene | Share one ShaderMaterial; use `instance uniform`/global uniforms for variation; do not create materials per frame |
| HUD gets dithered | Post shader is on a node above the HUD instead of on the world container |

## 9. Testing shaders
- Headless Godot does not compile spatial shaders for rendering; check with a real run (`--rendering-driver d3d12`) and read the Output panel for `SHADER ERROR`.
- Take a screenshot of the SubViewport (`get_texture().get_image().save_png("user://shot.png")`) and look at it at 1:1 before judging the dither.
