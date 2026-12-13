---
name: gd-rendering-pipeline
description: "Rendering strategy for a low-res PS1-style Forward+ game in Godot 4.7 - renderer and driver choice, light and shadow budgets, low-res SubViewport with integer scaling, AA and 3D scaling, quality presets, shader stutter, and measuring draw calls and GPU cost. Use when planning the look, frame budget or graphics settings."
---

# Rendering pipeline (CowHorror: Forward+, 640x360 SubViewport)

Per-node recipes (lights, fog, decals): gd-3d-essentials. Shaders and post-process: gd-shader-basics. Related: gd-ui, gd-hud-system, gd-particles-vfx.

## 1. Fixed project decisions
- Renderer: **Forward+** (`rendering/renderer/rendering_method = "forward_plus"`). Windows only, so Mobile/Compatibility are out of scope; do not add fallbacks for them.
- Driver: `rendering/rendering_device/driver.windows` = `d3d12` (project default), `vulkan` if the Steam overlay fails. Test both when touching shaders or post-process, they can differ in bugs, not in look.
- Check what actually runs: `RenderingServer.get_current_rendering_method()` (honours `--rendering-method` and fallback), `RenderingServer.get_video_adapter_name()`.
- Godot is 4.7.2, pinned for the whole project; do not use 4.8 features.

## 2. Low-res pipeline (PS1 look)
The 3D world renders into a `SubViewport` of 640x360 shown by a `SubViewportContainer` (the project calls it `Screen`) and scaled up by an integer factor with nearest filtering. HUD and menus live **outside** the SubViewport at native resolution, otherwise text is unreadable.

Rules:
- Container: `texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST`. Scale by integer steps only (floor of window / 640x360), centre it with letterboxing; fractional scale shimmers.
- A `SubViewport` has its own `msaa_3d`, `screen_space_aa`, `scaling_3d_*`, `use_taa`; none inherit from the root viewport. At 640x360 leave AA off for the PS1 look (the pixel grid is the aliasing); MSAA 2x only as an accessibility option. Do not use TAA or FSR: they smear pixels and fight the dither pass.
- With `SubViewportContainer.stretch = true` the SubViewport follows the container size, `stretch_shrink = N` renders at 1/N. A fixed 640x360 viewport (`stretch = false`) is simpler for a hard 640x360 target.
- Input reaches the world through the container; Controls inside the SubViewport receive events only if `_propagate_input_event` allows it (default: yes). Keep Controls out of it anyway.
- Mouse look and `Input.mouse_mode = MOUSE_MODE_CAPTURED` are unaffected by the SubViewport.
- Screenshots/QA: `get_viewport().get_texture().get_image()` on the SubViewport gives the 640x360 frame, the root gives the final upscaled frame.
- `Viewport.scaling_3d_mode = SCALING_3D_MODE_NEAREST` with `scaling_3d_scale = 0.5` is a cheaper way to get chunky pixels (values above 1.0 unsupported; use 1/N). The project uses the explicit SubViewport instead because the fixed grid also drives vertex snapping in `psx_lit`.
- Global shader parameters for the PS1 shader (jitter, affine, dither) are set through `RenderingServer.global_shader_parameter_set(name, value)`; they must be declared in Project Settings > Shader Globals first or the call logs an error and does nothing. The list-getter only works in the editor, so keep your own copy of the values (the project's `Settings` does).

## 3. Lighting and shadow budget (Forward+)
- 512 clustered elements in view (omni + spot lights, decals, reflection probes): `rendering/limits/cluster_builder/max_clustered_elements`.
- Shadows are the cost, not lights. Shadow atlas: `rendering/lights_and_shadows/positional_shadow/atlas_size`; directional: `directional_shadow/size`. Per-viewport: `SubViewport.positional_shadow_atlas_size` and `positional_shadow_atlas_quad_*` (each of the 4 quadrants picks a subdivision; a SubViewport has its own atlas, check it is not 0 or no point shadows render).
- Flashlights: 1-4 players, so up to 4 shadowed `SpotLight3D` in one room. Budget them: shadows only for the local flashlight and those within range; turn `shadow_enabled` off for the rest.
- Fade distant lights: `distance_fade_enabled`, `distance_fade_begin`, `distance_fade_length`, `distance_fade_shadow`.

## 4. Quality presets (the project's `Settings.quality`: 0 low, 1 medium, 2 high)
Presets must only **lower** what a level authored (never enable an effect the level was not lit for). Pattern: remember the level's authored values once, then AND them with the preset.
```gdscript
const LOW_RES_SCALE: Array[int] = [3, 2, 2]     # SubViewport divisor: low renders at 1/3 of screen

func apply_quality(level: int, env: Environment, flashlights: Array[SpotLight3D]) -> void:
    env.volumetric_fog_enabled = level >= 1 and _authored_fog
    env.ssao_enabled = level >= 2 and _authored_ssao
    for light in flashlights:
        light.shadow_enabled = level >= 1
    RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][level], true)
```
- Volumetric fog volume size/depth are project settings (`rendering/environment/volumetric_fog/volume_size`, `volume_depth`), read at startup; to change at runtime toggle fog on the Environment, not these settings.
- `rendering/anti_aliasing/*` project settings are read at startup; runtime changes go on the `Viewport`.
- Window options: `DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)`, `Engine.max_fps`, `get_window().mode = Window.MODE_EXCLUSIVE_FULLSCREEN`. Save with `ConfigFile` to `user://settings.cfg` (see gd-ui).
- Physics interpolation is on: it also covers cameras and lights, so move them in `_physics_process` and call `reset_physics_interpolation()` after a teleport (see gd-physics-system).

## 5. Shader compile stutter
- Godot 4.4+ compiles pipelines in the background (ubershaders): most first-use hitches are gone. `rendering/rendering_device/pipeline_cache/enable` (default on) speeds up the second launch.
- Remaining hitches (a new particle effect, first flashlight shadow): pre-warm by showing each effect once behind the loading screen (the project has one for level switching), off-camera.
- Shader Baker is an export-preset option (shaders precompiled at export; helps D3D12 first launch). Verify in the export dialog before relying on it.

## 6. Measuring
```gdscript
func _process(_delta: float) -> void:
    $Stats.text = "draws %d | prims %d | objs %d | vram %.0f MB | fps %d" % [
        Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
        Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
        Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
        Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
        Engine.get_frames_per_second()]
```
- `Viewport.debug_draw`: `DEBUG_DRAW_OVERDRAW` (fog/particle cost), `DEBUG_DRAW_UNSHADED`, `DEBUG_DRAW_LIGHTING`, `DEBUG_DRAW_OCCLUDERS`, `DEBUG_DRAW_CLUSTER_OMNI_LIGHTS` / `_SPOT_LIGHTS` / `_DECALS` (see how full the clusters are), `DEBUG_DRAW_SHADOW_ATLAS`, `DEBUG_DRAW_WIREFRAME` (call `RenderingServer.set_debug_generate_wireframes(true)` before the meshes load). Set it on the SubViewport that draws the world, not on the root.
- Editor: Debugger > Visual Profiler shows GPU time per pass. On-demand F3 overlay in debug builds is the project's choice for in-game numbers.
- Measure on the RTX 4060 8 GB target and a weak preset; 230+ FPS in a small barn proves nothing about the 4-flashlight, fog-heavy case.

## 7. Pitfalls
| Symptom | Cause / fix |
|---|---|
| HUD blurry or huge pixels | HUD is inside the low-res SubViewport; move it to the root canvas |
| Shimmering pixel grid | Non-integer scale of the container |
| Point-light shadows missing in the SubViewport | SubViewport positional shadow atlas size is 0 |
| Global shader parameter has no effect | Not declared in Project Settings > Shader Globals, or name mismatch |
| Settings AA/TAA change ignored | Project setting read at startup; set on the `Viewport` |
| Fog or flashlight beam too costly | Lower `volumetric_fog_length` / volume size, fewer volumetric lights |
| Everything looks different on D3D12 vs Vulkan | Compare with the same driver; report driver-specific bugs, keep the fallback switch |
