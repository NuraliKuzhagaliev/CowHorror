# PS1 horror recipes (CowHorror, Godot 4.7 Forward+, 640x360 SubViewport)

Marks: **docs** = property or method confirmed on docs.godotengine.org/en/4.7 on 2026-12-13; **project** = read in
D:\CowHorror; **untested** = my code or number, not compiled or run here. Every GDScript block below is **untested**
(typed to match the project's strict warnings, but never compiled). Look at the result in a render before keeping it.

Already covered elsewhere, linked instead of copied: decal placement basis, `FlickerLight`, volumetric fog settings and
the `FogVolume` outline (gd-3d-essentials); GPUParticles3D sparks/smoke/dust (gd-particles-vfx); vertex snap, affine UV, the
dither post shader (gd-shader-basics); trauma shake (gd-camera-system); stings and bus layout (gd-audio-system).

Name clash to avoid: the project has `class_name Vfx` (`game/rendering/vfx.gd`, with `Vfx.burst(anchor, where, color,
count, speed, size, gravity, life)` for tweened box sparks, **project**). Preload the addon under another name
(`const Fx := preload("res://addons/maneki_vfx/maneki_vfx.gd")`), never `Vfx` or `ManekiVfx` (that is the autoload name).
The project's own note says billboard particles came out far too small inside the low-res viewport: check every effect at the
real 640x360 size and keep particles at least about 0.05 m.

## 1. Blood splatter and decals

- Spray: `Vfx.burst(self, hit_point, Color(0.4, 0.02, 0.02), 14, 3.0, 0.05, 9.0)` (project). Darker colour, short life.
- Mark: a pooled `Decal` ring buffer. Decal facts (**docs**): project along local -Y, i.e. the node's +Y must be the surface normal;
  Forward+/Mobile only; `size` default (2,2,2); `cull_mask` selects which `VisualInstance3D.layers` receive it (keep players and
  items on another layer); `normal_fade` 0 = project at any angle, 1 = only nearly perpendicular surfaces; `upper_fade` and
  `lower_fade` default 0.3; `modulate` multiplies albedo and emission (alpha only affects albedo); `distance_fade_enabled/begin/length`
  default off/40/10; decals cannot change the surface's transparency; Mobile has a limit of 8 decals per mesh, and the Forward+
  decal cap is **untested** (the docs I read state none; gd-3d-essentials quotes a shared cluster budget).

```gdscript
class_name BloodDecalPool
extends Node3D
## Reusable decals: the oldest mark is recycled, never freed. Cosmetic: call from an event on every peer.

const MAX_LIVE: int = 40
@export var textures: Array[Texture2D] = []
@export var world_layer_mask: int = 1

var _pool: Array[Decal] = []
var _next: int = 0


func splat(point: Vector3, normal: Vector3, size: float = 0.7) -> void:
	if textures.is_empty():
		return
	var decal: Decal = _take()
	decal.texture_albedo = textures[randi() % textures.size()]
	decal.size = Vector3(size, 0.4, size)
	decal.cull_mask = world_layer_mask
	decal.normal_fade = 0.3
	decal.upper_fade = 0.3
	decal.lower_fade = 0.3
	var up: Vector3 = normal.normalized()
	var ref: Vector3 = Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.99 else Vector3.RIGHT
	var side: Vector3 = up.cross(ref).normalized()
	var basis: Basis = Basis(side, up, side.cross(up)).rotated(up, randf() * TAU)
	decal.global_transform = Transform3D(basis, point)
	decal.visible = true


func _take() -> Decal:
	if _pool.size() < MAX_LIVE:
		var fresh: Decal = Decal.new()
		fresh.distance_fade_enabled = true
		fresh.distance_fade_begin = 15.0
		fresh.distance_fade_length = 5.0
		add_child(fresh)
		_pool.append(fresh)
		return fresh
	var reused: Decal = _pool[_next]
	_next = (_next + 1) % MAX_LIVE
	return reused
```

- Textures: 64x64 or 128x128 blood shapes, nearest filter, hand-made in Krita or from a script; vary 4-6 so repeats are hidden.
- A growing pool on a flat floor: maneki `decal` layer (floor only, straight down) with an erode node; or tween
  `Decal.size` from small to full over 2 s.
- Wet blood vs dry: tween `modulate` toward a darker colour over seconds (**untested** look).

## 2. Flickering and dying lights

Steady flicker from noise: `FlickerLight` in gd-3d-essentials (`FastNoiseLite.get_noise_1d(x)` returns float, **docs**). A light that
dies after stuttering, with the bulb mesh kept in step (`light_energy`, **docs**; `emission_energy_multiplier` on the bulb material):

```gdscript
class_name DyingLight
extends Node
## Child of any Light3D. die() stutters the light and the bulb, then leaves both off.

signal went_out

@export var base_energy: float = 1.5
@export var stutters: int = 6
@export var bulb_material: StandardMaterial3D

var _light: Light3D
var _tween: Tween


func _ready() -> void:
	_light = get_parent() as Light3D


func die() -> void:
	if _light == null:
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	for i: int in stutters:
		_tween.tween_callback(_set_level.bind(randf_range(0.0, 0.3)))
		_tween.tween_interval(randf_range(0.02, 0.09))
		_tween.tween_callback(_set_level.bind(randf_range(0.6, 1.0)))
		_tween.tween_interval(randf_range(0.05, 0.25))
	_tween.tween_callback(_set_level.bind(0.0))
	_tween.tween_callback(went_out.emit)


func _set_level(level: float) -> void:
	_light.light_energy = base_energy * level
	if bulb_material != null:
		bulb_material.emission_energy_multiplier = level
```

- `Node.create_tween()` binds the tween to the node, so it dies with it (**docs**). `tween_callback`, `tween_interval`, `Callable.bind`
  are standard; chained order is sequential by default.
- The host decides when a light dies (noise events, the monster's presence); send one event, each peer plays its own stutter.
  Seed the stutter from the event if peers must match (cosmetic, usually not).
- `Light3D.light_negative = true` reverses the light and darkens the area (**docs**); a cheap "something dark is here" blob near a
  monster. Look is **untested**.
- Cost control: lights with shadows are the main GPU cost (gd-3d-essentials, gd-optimization). A flickering light that does not
  need shadows keeps `shadow_enabled = false` (default false, **docs**).
- maneki alternative for a torch or fire with its own light and flipbook flames: `examples/environment/torch_3d.vfx.json`
  (a `light` layer with `flicker`, `flicker_rate`).

## 3. Fog and volumetric

- Global rules (**docs**): `FogVolume` is visible only if `Environment.volumetric_fog_enabled` is true; keep
  `volumetric_fog_density` at 0 so fog exists only inside volumes. `FogMaterial`: `density` 1.0, `albedo`, `emission`, `edge_fade` 0.1
  (higher = softer), `height_falloff` 0.0 (0 = uniform), `density_texture` (Texture3D). A negative `density` subtracts fog from other
  volumes or the global fog (values between -0.001 and 0.001 act as 0); this does not apply to `Environment.volumetric_fog_density`.
  `FogVolume.shape` takes `RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID | CONE | CYLINDER | BOX | WORLD`; `size` default (2,2,2).
- A ground-mist bank: **untested**

```gdscript
static func make_fog_bank(box_size: Vector3, density: float = 0.6) -> FogVolume:
	var volume: FogVolume = FogVolume.new()
	volume.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	volume.size = box_size
	var material: FogMaterial = FogMaterial.new()
	material.density = density
	material.albedo = Color(0.7, 0.75, 0.8)
	material.edge_fade = 0.3
	material.height_falloff = 2.0
	volume.material = material
	return volume
```

- Project reality (**project**): the barn uses plain depth fog (`fog_enabled`, density 0.03) and the Low quality preset has no fog;
  volumetric fog is not on. So volumetric recipes need the flashlight beam or a quality gate. Cheaper stand-in that needs no volumetric
  fog: maneki `examples/environment/fog_bank_3d.vfx.json` (stacked soft slices with `depth_fade`, a prewarmed wisp stream; measure its
  overdraw with `Viewport.debug_draw` before using it widely).
- Fog and the post shader: fog colour is graded and quantised by the post pass; tune fog colour and density in a render of the
  final 640x360 frame, not in the editor viewport.
- Cow breath, ground mist near the stalls: a small `FogVolume` per spot, or the `breath` recipe in gd-particles-vfx.

## 4. VHS / CRT / dither / glitch post effects

The world is rendered to the 640x360 SubViewport and `psx_post.gdshader` runs on the `Screen` container (**project**: it reads
`texture(TEXTURE, UV)`, uses `TEXTURE_PIXEL_SIZE`, global uniforms `psx_dither` and `psx_vignette`). The 4.7 docs on
SubViewportContainer are silent about materials; the container-plus-shader approach is project-proven, not docs-proven.
Add the effects to that one shader (one extra pass costs more than three extra texture reads), before the dither/quantise step so the
dither also quantises the glitch. Canvas_item built-ins used (**docs**): `TIME`, `UV`, `TEXTURE`, `TEXTURE_PIXEL_SIZE`, `SCREEN_UV`.
Globals are declared in Project Settings > Shader Globals (gd-shader-basics section 1); ask the user before editing project settings.

```glsl
// Add near the top of psx_post.gdshader. untested (not compiled)
global uniform float fx_glitch;   // 0 = off .. 1 = full, driven from code
global uniform float fx_scan;     // 0 = off, CRT row darkening strength 0..1

float hash11(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

vec3 sample_glitched(vec2 uv) {
	float rows = 90.0;                                       // 4 low-res rows per band at 360 rows
	float band = floor(uv.y * rows);
	float tick = floor(TIME * 12.0);                         // stepped, 12 changes a second
	float hit = step(0.85, hash11(band * 1.7 + tick * 3.1));
	float shift = (hash11(band + tick) - 0.5) * 0.08 * hit * fx_glitch;
	vec2 p = vec2(clamp(uv.x + shift, 0.0, 1.0), uv.y);
	vec2 split = vec2(0.004 * fx_glitch, 0.0);               // chroma split
	float r = texture(TEXTURE, clamp(p + split, 0.0, 1.0)).r;
	float g = texture(TEXTURE, p).g;
	float b = texture(TEXTURE, clamp(p - split, 0.0, 1.0)).b;
	return vec3(r, g, b);
}
```

In `fragment()` replace `vec3 colour = texture(TEXTURE, UV).rgb;` with `vec3 colour = sample_glitched(UV);` and, after the
grade, darken alternate rows: `float row = mod(floor(UV.y / TEXTURE_PIXEL_SIZE.y), 2.0); colour *= 1.0 - fx_scan * row * 0.25;`.
Keep both globals at 0 by default: with `fx_glitch` 0 the shader samples the same pixel three times (same result as before).

Drive it from a small node, not from per-frame code:

```gdscript
class_name PostFx
extends Node
## Pulses the post-shader globals. Cosmetic; every peer runs its own copy from the same event.

var _tween: Tween


func glitch_pulse(strength: float = 1.0, seconds: float = 0.4) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_glitch, strength, 0.0, seconds).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _set_glitch(value: float) -> void:
	RenderingServer.global_shader_parameter_set(&"fx_glitch", value)
```

(`tween_method(method: Callable, from, to, duration)`, `set_trans`, `set_ease`, `Tween.TRANS_EXPO`, `Tween.EASE_OUT`,
`RenderingServer.global_shader_parameter_set(name: StringName, value)` all confirmed in the 4.7 docs.)

- The project's "clean" accessibility preset must also zero `fx_glitch`/`fx_scan` (gd-shader-basics, accessibility note).
- CRT barrel curvature: warp UV `uv = uv * 2.0 - 1.0; uv *= 1.0 + dot(uv, uv) * k; uv = uv * 0.5 + 0.5;` and black outside 0..1.
  Costs picture edge; use only for a camera/TV scene (**untested**).
- Reading the screen instead (`hint_screen_texture`, `repeat_disable, filter_nearest`) is for a ColorRect over the viewport; the 2D
  screen copy happens the first time such a node is drawn (**docs**). The container shader above avoids the extra copy.

## 5. Jump-scare flash and vignette

- Layering (**docs**): a `CanvasLayer` with `layer` (int, default 1; lower is behind). Put the scare layer above the 3D screen and
  below the HUD, so the HUD stays readable. Full-rect `ColorRect`, `mouse_filter = MOUSE_FILTER_IGNORE`.
- Photosensitivity: keep to no more than three flashes in any one second (WCAG 2.1 SC 2.3.1), scale all flash and shake by an
  accessibility multiplier, and make the "clean" preset set it to 0 (maneki exposes `Fx.flash_scale` 0..1 and `Fx.shake_scale` for
  its own `screen_flash` layers, **addon source**).

```gdscript
class_name ScareFlash
extends CanvasLayer
## Full-screen flash. Cosmetic: call from the same event as the sting.

@export var intensity_scale: float = 1.0        # bind to the accessibility setting; 0 disables

var _rect: ColorRect
var _tween: Tween


func _ready() -> void:
	layer = 5
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_rect)


func flash(color: Color = Color(1.0, 1.0, 1.0), peak: float = 0.85, seconds: float = 0.3) -> void:
	var alpha: float = peak * intensity_scale
	if alpha <= 0.0:
		return
	if _tween != null:
		_tween.kill()
	_rect.color = Color(color.r, color.g, color.b, alpha)
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_property(_rect, "color:a", 0.0, seconds).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
```

- Dark scare variant: colour `Color(0, 0, 0)` for a blackout, `Color(0.35, 0, 0)` for blood.
- Vignette pulse: add `global uniform float fx_scare;` to the post shader and, before the final `COLOR`, `colour =
  mix(colour, vec3(0.35, 0.0, 0.0), fx_scare * edge);` using the existing `edge` value; tween `fx_scare` with the `PostFx` pattern
  above. The existing `psx_vignette` is the user's setting, so do not tween it directly (**untested**).
- Camera punch: tween `Camera3D.fov` (default 75, **docs**) relative to the user's FOV setting and back, and use
  `h_offset`/`v_offset` (default 0, **docs**) or the gd-camera-system trauma shake for the shake.
- Timing: one event drives sting, flash, shake and the monster's reveal; the host sends it once. Start the sting first (audio
  latency), flash on the same frame, shake about 0.05 s later (**untested** feel).
- maneki: a `screen_flash` layer (`mode` `flash`/`dim`/`chroma`) plus `events` `shake` and `cue` give the same beat as data; hook
  `fx.shake` and `fx.hit_stop` signals to the camera and gameplay. `examples/screen/low_health_pulse_2d.vfx.json` (a looping
  screen layer, `space: 2d`, spawn it under a CanvasLayer) is the heartbeat/low-health vignette.

## 6. Dust motes

- Barn ambience: gd-particles-vfx (section 3, "Dust motes") with the visibility AABB sized to the room and shadows off.
- Seen only in light: maneki `examples/environment/dust_motes_3d.vfx.json` puts motes in a `volume` with `follow_camera` false, so dust
  exists only where a light shaft is. For a flashlight, parent a small emitter to the `SpotLight3D` (it points along -Z, **docs**), box
  emission about `spot_range` long, 20-40 particles, `local_coords = false`, local player only (**untested**).
- Particles must be visible at 640x360: below about 0.03 m they alias or disappear.

## 7. Flashlight cone

SpotLight3D (**docs**): `spot_range` 5.0, `spot_attenuation` 1.0 (0 = constant until the edge, 2 = inverse square), `spot_angle` 45.0
(angular **radius** in degrees from -Z, so 45 means a 90 degree cone), `spot_angle_attenuation` 1.0; shadow defaults on the spot are
`shadow_bias` 0.03 and `shadow_normal_bias` 1.0 (Light3D: 0.1 / 2.0). Light3D: `light_energy` 1.0, `light_color`, `light_specular`,
`light_volumetric_fog_energy` 1.0 (0 skips the fog calculation), `distance_fade_*` for Omni/Spot only.

- Cone: `spot_angle` around 22-30 with `spot_angle_attenuation` above 1 for a soft edge, `spot_range` 12-18, warm colour such as
  `Color(1.0, 0.92, 0.75)`. These numbers are starting points, **untested**; judge them in a render.
- Cookie: `light_projector` (a Texture2D) "requires `shadow_enabled`" (**docs**). The project's Low preset turns flashlight shadows off, so the
  smudged-lens cookie only works on Medium and High; on Low accept a plain cone.
- Remote players' flashlights: `shadow_enabled = false` (gd-3d-essentials); only the local one casts shadows.
- Visible beam: needs volumetric fog on and `light_volumetric_fog_energy` above 0 (gd-3d-essentials section 4). Without fog, a
  cone mesh with an unshaded additive material and a `depth_fade` node (maneki) is a candidate (**untested**).
- Dying battery: put `DyingLight` (section 2) under the `SpotLight3D`; drive `base_energy` down as the battery drains.

## Checklist before keeping any of these

1. Render at 640x360 and look at it dithered, with and without the clean preset (gd-capture, gd-vfx-review).
2. Cosmetic only, no state replicated: effects start from an event on every peer (gd-event-bus).
3. Counts: live decals capped, lights with shadows few (gd-optimization), globals zero under the clean preset.
4. Everything marked untested above gets one run and one screenshot before it is called working.
