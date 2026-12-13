# Shader and VFX recipes for CowHorror

Source: EL4CTEO/godot-skills 1.1.2 (MIT), `godot-shaders-vfx`, the release written for Godot 4.7 (the newer 2.0.0 line targets 4.8 and
adds Trail3D, `VisualShaderGroup`, `particle_flag_preserve_color`, `Shader.set_include_path`, bool-to-number constructors: none of
that is here, none of it exists in 4.7). Upstream states that its test suite compiled every example on Godot 4.7.2; I did not
recompile them, and the PS1 adaptations below are mine, so everything is **untested** until `scripts/shader_check.py` passes and a
render has been looked at (gd-capture). Dropped as not useful for a 3D first-person horror game: 2D outline, water, toon lighting,
compositor effect skeleton (gd-shader-basics section 7 explains why not).

PS1 base shaders are not repeated here: vertex snap, affine UV, per-pixel light, the dither/grade post shader, global uniforms
(`psx_snap_grid`, `psx_affine_strength`, `psx_dither`, `psx_vignette`) are in gd-shader-basics and in the project's
`assets/shaders/psx_lit.gdshader` and `psx_post.gdshader`.

## 1. Dissolve with burning edge, on the PS1 surface (monster death, ghost, burn)

Patch `psx_lit.gdshader` instead of writing a second material, so snapping and affine warp keep working. Per-instance control, no
material duplication (docs: practical maximum of 16 instance uniforms per shader):

```glsl
// add to psx_lit.gdshader, with the other uniforms
uniform sampler2D dissolve_noise : filter_nearest, repeat_enable, hint_default_white;
uniform vec4 dissolve_edge : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float dissolve_edge_width = 0.06;
instance uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

// in fragment(), after ALBEDO is set (needs the UV used for the texture, here `uv`)
if (dissolve > 0.0) {
	float n = texture(dissolve_noise, uv * 2.0).r;
	if (n < dissolve) {
		discard;
	}
	float edge = 1.0 - smoothstep(0.0, dissolve_edge_width, n - dissolve);
	EMISSION = dissolve_edge.rgb * edge * 3.0;
}
```

Notes: `discard` has a performance cost because it prevents the depth prepass (docs); keep it for the few objects that dissolve, not
for every `psx_lit` surface (use a separate `psx_lit_dissolve.gdshader` copy if the cost shows). Glow needs `glow_enabled` and an HDR
threshold below the emission (gd-3d-essentials). Drive it: `mesh.set_instance_shader_parameter(&"dissolve", value)` from a Tween.
A noise texture at 64x64 with nearest filtering keeps the PS1 look. If `PsxMaterial.apply_to` re-creates materials, check that the
instance uniform survives by looking at one render.

## 2. Hit flash per instance

```glsl
// uniforms in the world shader
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform vec4 flash_color : source_color = vec4(1.0);
// end of fragment():  ALBEDO = mix(ALBEDO, flash_color.rgb, flash);  EMISSION += flash_color.rgb * flash * 2.0;
```

```gdscript
extends GeometryInstance3D

@export var flash_time: float = 0.12
var _tween: Tween


func flash(color: Color = Color.WHITE) -> void:
	set_instance_shader_parameter(&"flash_color", color)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_flash, 1.0, 0.0, flash_time)


func _set_flash(value: float) -> void:
	set_instance_shader_parameter(&"flash", value)
```

(`tween_method(method, from, to, duration)` and `set_instance_shader_parameter` are standard 4.x; upstream used a lambda, a named method
is used here for strict typing.) A character model has many `MeshInstance3D`s: loop over them, or put the flash on a parent group.

## 3. Wind sway in the steppe grass, one global uniform

Declare `wind_strength` (float) in Project Settings > Shader Globals first, then set it with
`RenderingServer.global_shader_parameter_set(&"wind_strength", value)`. For the PS1 look sway on whole cards, not per-pixel.

```glsl
shader_type spatial;
render_mode cull_disabled, specular_disabled;

global uniform float wind_strength;
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform float alpha_cutoff : hint_range(0.0, 1.0) = 0.5;
uniform float sway : hint_range(0.0, 1.0) = 0.15;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = clamp(VERTEX.y, 0.0, 1.0);                       // anchor the base
	VERTEX.x += sin(TIME * 1.7 + world.x * 0.4 + world.z * 0.3) * sway * h * wind_strength;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cutoff;
}
```

Alpha scissor casts shadows and does not need sorting. Many cards: MultiMeshInstance3D (gd-3d-essentials section 8).

## 4. Screen vignette and chromatic aberration

Upstream puts this on a `ColorRect` over a `CanvasLayer` with a `hint_screen_texture` sampler
(`uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;`, read with `textureLod(screen_tex, SCREEN_UV, 0.0)`: the
docs example form). For CowHorror do not add a second full-screen pass: put the effect inside `psx_post.gdshader` (recipe in gd-vfx
`references/ps1-horror-recipes.md` section 4) so the HUD stays crisp and nothing is read twice.

## 5. Stencil x-ray / outline through walls (experimental, optional)

Docs (4.7): stencil support is experimental, "use at your own risk"; modes `read`, `write`, `write_if_depth_fail` and comparisons
`compare_always|equal|not_equal|less|less_or_equal|greater|greater_or_equal`; **a stencil can only be read in the transparent
pass**; compositor effects cannot copy the main stencil buffer. The upstream snippets below use a `stencil_mode write, compare_always, 1;`
form; the exact syntax is not shown in the 4.7 doc text I read, so compile it with `shader_check.py` before relying on it.
Use case here: show a teammate's outline through walls, or a monster silhouette during a scripted scare.

```glsl
// mask writer
shader_type spatial;
render_mode unshaded, depth_draw_never;
stencil_mode write, compare_always, 1;
void fragment() { ALBEDO = vec3(0.0); ALPHA = 0.0; }
```

```glsl
// revealed silhouette
shader_type spatial;
render_mode unshaded, depth_test_disabled;
stencil_mode read, compare_equal, 1;
uniform vec4 silhouette : source_color = vec4(0.3, 0.8, 1.0, 0.6);
void fragment() { ALBEDO = silhouette.rgb; ALPHA = silhouette.a; }
```

`StandardMaterial3D` has stencil outline/X-ray presets in its Stencil section (upstream says so; check the property names in the
editor docs before scripting them).

## 6. Custom particle process shader (spiral)

Only when `ParticleProcessMaterial` cannot do it (gd-particles-vfx first). `shader_type particles;` with `start()` and `process()`:

```glsl
shader_type particles;

uniform float radius = 1.0;
uniform float rise_speed = 1.5;
uniform float spin = 3.0;

void start() {
	float a = float(INDEX) * 0.618 * 6.2831853;
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + vec3(cos(a), 0.0, sin(a)) * radius;
	CUSTOM.x = a;
	VELOCITY = vec3(0.0, rise_speed, 0.0);
}

void process() {
	CUSTOM.x += spin * DELTA;
	vec3 center = EMISSION_TRANSFORM[3].xyz;
	TRANSFORM[3].x = center.x + cos(CUSTOM.x) * radius;
	TRANSFORM[3].z = center.z + sin(CUSTOM.x) * radius;
	COLOR.a = 1.0 - LIFETIME;
}
```

## 7. Particle scripts (cosmetic, run on every peer from an event)

One-shot impact that frees itself (`finished` fires when all particles are done and never for a non-one-shot, docs):

```gdscript
class_name ImpactBurst
extends GPUParticles3D


static func spawn(parent: Node, at: Vector3, normal: Vector3, packed: PackedScene) -> void:
	var fx: GPUParticles3D = packed.instantiate() as GPUParticles3D
	if fx == null:
		return
	parent.add_child(fx)
	fx.global_position = at
	if not normal.is_equal_approx(Vector3.UP) and not normal.is_equal_approx(Vector3.DOWN):
		fx.look_at(at + normal, Vector3.UP)
	fx.one_shot = true
	fx.explosiveness = 1.0
	fx.emitting = true
	fx.finished.connect(fx.queue_free)
```

Many impacts from one emitter (bullet holes, thrown-item hits): `amount` is the pool size, keep `amount_ratio = 0.0` so nothing emits on
its own, then `emit_particle(xform: Transform3D, velocity: Vector3, color: Color, custom: Color, flags: int)` with
`GPUParticles3D.EMIT_FLAG_POSITION | EMIT_FLAG_VELOCITY` (signature and flag names confirmed in the 4.7 docs; the `amount_ratio = 0`
trick is upstream's, **untested**). Given the project's own finding that billboard particles come out tiny at 640x360, look at the
result before choosing this over `Vfx.burst`.

## 8. First-compile hitches

4.4+ ubershaders and pipeline precompilation are automatic; the 4.5+ **shader baker** is an export option (see gd-export-pipeline,
which owns the export preset). Keep unique shader variants low: new `#define` toggles create new pipelines, uniform changes do not.
`gd-vfx` can pre-compile maneki effects with `Fx.warm_up(path, parent)` on a loading screen.
