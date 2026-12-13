---
name: gd-3d-essentials
description: "3D lighting, materials, fog, decals and culling recipes for a dark first-person horror scene in Godot 4.7 Forward+ (flashlight, volumetric fog, blood decals, occlusion). Use when building or tuning 3D levels and lights."
---

# 3D essentials for the horror scene (Godot 4.7, Forward+)

Project context: PS1 look, scene drawn into a 640x360 SubViewport, per-pixel lights, one `psx_lit` shader, volumetric fog, Jolt physics. Related skills: gd-rendering-pipeline, gd-shader-basics, gd-particles-vfx, gd-physics-system.

## 1. Basics worth remembering
- Right-handed, 1 unit = 1 m. Forward is **-Z** (`Camera3D`, lights, `look_at`, `Basis.looking_at`).
- A scene needs a `Camera3D`, a light or ambient source, and a `WorldEnvironment` (Godot warns about extra ones: keep exactly one per scene tree, either in `Main` or in the level, not both).
- In a horror level the "black scene" bug is usually `ambient_light_source` = Disabled plus no lights. Set ambient on purpose (see 2).

## 2. Darkness and ambient (Environment)
Darkness is a budget decision: ambient decides how readable the level is without the flashlight.
```gdscript
var env := Environment.new()
env.background_mode = Environment.BG_COLOR
env.background_color = Color(0.02, 0.02, 0.03)
env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
env.ambient_light_color = Color(0.10, 0.11, 0.14)
env.ambient_light_energy = 0.4
env.tonemap_mode = Environment.TONE_MAPPER_FILMIC   # LINEAR, REINHARDT, FILMIC, ACES, AGX
env.adjustment_enabled = true                       # brightness / contrast / saturation / color_correction LUT
$WorldEnvironment.environment = env
```
- Tonemapper constants: `TONE_MAPPER_LINEAR`, `TONE_MAPPER_REINHARDT` (note spelling), `TONE_MAPPER_FILMIC`, `TONE_MAPPER_ACES`, `TONE_MAPPER_AGX`. Pick once, then tune light energy, not the other way round.
- The project's dither/colour-grade post-process is a 2D shader on the `Screen` container, so Environment adjustments and the shader grade stack; change only one of them when tuning the look.
- Glow: `env.glow_enabled`, `glow_intensity`, `glow_hdr_threshold`; emissive screens/lamps bloom only when above the threshold.
- Do not enable SDFGI/SSIL/SSR for this style: costly and it fights the flat PS1 look. SSAO is optional and cheap enough.

## 3. Lights
| Light | Notes |
|---|---|
| `SpotLight3D` | The flashlight. `spot_range`, `spot_angle` (half-angle in degrees), `spot_attenuation`, optional `light_projector` texture (cookie). |
| `OmniLight3D` | Lamps. `omni_range`, `omni_attenuation`. Shadows use a dual-paraboloid/cube map: expensive. |
| `DirectionalLight3D` | Moon through windows; use only outdoors, `directional_shadow_max_distance` as low as the yard allows. |

Rules for this game:
- Shadow-casting lights are the main GPU cost. Budget: the local flashlight + a few lamps near the player. Remote players' flashlights: `shadow_enabled = false`, or enable shadows only for flashlights within ~15 m of the local camera.
- `light_energy` is HDR; use `light_color` for mood (sodium-yellow lamps, cold blue moon).
- Acne: raise `shadow_normal_bias` before `shadow_bias`; if shadows detach from casters (peter-panning) lower `shadow_bias`.
- Set `light_volumetric_fog_energy` to 0 on lights that should not produce visible beams (e.g. fill lights).
- Flicker: drive `light_energy` from a noise or from a Tween, never from a per-frame `randf()` on dozens of lights.
```gdscript
class_name FlickerLight extends OmniLight3D

@export var base_energy: float = 1.5
@export var flicker_speed: float = 6.0
var _noise := FastNoiseLite.new()

func _ready() -> void:
    _noise.seed = randi()

func _process(_delta: float) -> void:
    var t := Time.get_ticks_msec() * 0.001 * flicker_speed
    light_energy = base_energy * remap(_noise.get_noise_1d(t * 100.0), -1.0, 1.0, 0.3, 1.0)
```
- Light baking: `light_bake_mode` Disabled (fully dynamic, ignored by GI), Static (fully baked), Dynamic (direct real-time, indirect baked). A pre-baked `LightmapGI` for static rooms gives soft bounce for free but needs UV2 (set the import option Meshes > Light Baking = Static Lightmaps) and a bake in the editor; consider it for the barn once the layout is final. Flashlights and flickering lamps stay Disabled/Dynamic.

## 4. Fog
Three tools; the project uses volumetric fog on Forward+.
```gdscript
var env: Environment = $WorldEnvironment.environment
# Cheap depth/height fog
env.fog_enabled = true
env.fog_light_color = Color(0.05, 0.06, 0.08)
env.fog_density = 0.02
env.fog_height = 0.0               # fog gets thicker below this Y
env.fog_height_density = 0.3
# Volumetric fog: lights produce beams, FogVolume nodes shape local mist
env.volumetric_fog_enabled = true
env.volumetric_fog_density = 0.01
env.volumetric_fog_albedo = Color(0.8, 0.85, 0.9)
env.volumetric_fog_length = 32.0   # shorter = less banding indoors
env.volumetric_fog_temporal_reprojection_enabled = true
```
- Local mist: add a `FogVolume` (`shape`, `size`, `material` = `FogMaterial` with `density`, `albedo`, `emission`). Keep global `volumetric_fog_density` at 0 and place volumes where fog should be (cellar, ditch, breath of the cow). A negative `FogMaterial.density` carves fog away.
- Volumetric fog resolution is project-level (`rendering/environment/volumetric_fog/volume_size` / `volume_depth`); lower both on the low graphics preset.
- Visible flashlight beam: SpotLight3D + volumetric fog on; tune with the light's `light_volumetric_fog_energy`.
- Fog blending changed in Godot 4.6. If a level looks different from older reference screenshots, tune density and light fog energy rather than assuming a bug.

## 5. Materials
- `StandardMaterial3D` is for imported/untextured props; world surfaces go through the project's `PsxMaterial.apply_to`, which swaps in the `psx_lit` shader. Transparent, emissive, double-sided and normal-mapped materials are intentionally left alone.
- Do not mutate a shared material at runtime (all users change). Per-instance changes: `material_override = mat.duplicate()` or use `set_instance_shader_parameter()` (shader needs `instance uniform`).
- Transparency: Alpha Scissor is fast and casts shadows (fences, leaves); Alpha Hash dithers and suits the PS1 look; plain Alpha does not cast proper shadows and sorts badly (glass, ghosts).
- Emission: `emission_enabled`, `emission`, `emission_energy_multiplier`; a lit lamp bulb is emission + glow, not a light.
- Nearest filtering: `texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST` (the `psx_lit` shader does this itself).

## 6. Decals (blood, stains, scorch)
Forward+ and Mobile only. A decal projects along its local -Y and its box must overlap the surface.
```gdscript
func spawn_decal(tex: Texture2D, point: Vector3, normal: Vector3, size: float = 0.6) -> Decal:
    var decal := Decal.new()
    decal.size = Vector3(size, 0.3, size)          # Y = projection depth
    decal.texture_albedo = tex
    decal.distance_fade_enabled = true
    decal.distance_fade_begin = 15.0
    decal.distance_fade_length = 5.0
    decal.cull_mask = 1                            # only layer 1 (world), not players or items
    add_child(decal)
    var up := normal.normalized()
    var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.99 else Vector3.RIGHT).normalized()
    decal.global_transform = Transform3D(Basis(side, up, side.cross(up)), point)
    return decal
```
- Decals count against the 512 clustered-element budget shared with omni/spot lights and reflection probes. Cap live decals (ring buffer, `queue_free` the oldest).
- Decals in a networked game are cosmetic: spawn them on every peer from an RPC about the event, do not replicate the decal nodes.

## 7. Reflection probes
Only where shiny surfaces matter (puddles, windows, the car). `ReflectionProbe.size`, `update_mode = UPDATE_ONCE`, `interior = true` for indoor rooms (disables sky ambient and box-projects).

## 8. Culling and LOD
- **Occlusion culling**: enable `rendering/occlusion_culling/use_occlusion_culling`, add an `OccluderInstance3D` covering walls/floors in each interior (barn walls, hayloft floor), Bake Occluders from static geometry only. Worth it in the barn: the player sees little of the other rooms.
- Level geometry built by script (like the barn graybox) needs `OccluderInstance3D.occluder` set to `BoxOccluder3D`/`ArrayOccluder3D` by hand; the editor bake works only on scene nodes.
- **Mesh LOD** is generated on import for glTF; PS1-budget models (800-1500 tris) gain nothing, so skip it. Use `visibility_range_begin/end` (+ `visibility_range_fade_mode`) to hide small props far away.
- **MultiMeshInstance3D** for repeated props (hay bales, fence posts, grass): set `multimesh.transform_format`, then `instance_count` **before** `set_instance_transform()`.
- Shadow casting off for tiny props: `cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF`.

## 9. Pitfalls
| Symptom | Fix |
|---|---|
| Everything black | Ambient disabled and no lights; check `WorldEnvironment.environment` is set and that a second WorldEnvironment is not overriding it |
| Striped shadows | Raise `shadow_normal_bias` |
| Decals invisible | Box does not overlap the surface, wrong `cull_mask`, Compatibility renderer |
| Fog flat/grey in the flashlight | `light_volumetric_fog_energy` 0, or volumetric fog disabled on the low preset |
| MultiMesh invisible | `instance_count` set after transforms, or no `mesh` |
| Light or fog leaking through thin walls | Thicken wall meshes |
| FPS drop when many lights | Count shadow-casting lights in view, not total lights |
