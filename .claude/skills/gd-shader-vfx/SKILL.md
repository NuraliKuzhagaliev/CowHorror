---
name: gd-shader-vfx
description: "Use when writing shader-based effects in Godot 4.7: dissolve, hit flash, wind sway, stencil x-ray, custom particle shaders, instance/global uniforms, and compile-checking .gdshader files headless with scripts/shader_check.py. PS1 base shaders are in gd-shader-basics."
---

# gd-shader-vfx (Godot 4.7)

From EL4CTEO/godot-skills 1.1.2 `godot-shaders-vfx` (MIT, the Godot 4.7 line; the 2.0.0 line is 4.8 and was not used: Trail3D,
`VisualShaderGroup`, `Shader.set_include_path` and `particle_flag_preserve_color` do not exist in 4.7). Reduced and adapted to
CowHorror. **Read gd-shader-basics first**: the PS1 world shader (`psx_lit`), the post shader (`psx_post`), global uniforms,
render modes, depth/screen reads and pitfalls live there and are not repeated. Related: gd-vfx (effects as JSON, post recipes,
decals/lights/fog), gd-particles-vfx (GPUParticles3D), gd-3d-essentials, gd-capture (look at the result).

## 1. Check every shader edit

```bash
GODOT_EXE='D:/godot/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe' \
  python -I .claude/skills/gd-shader-vfx/scripts/shader_check.py --project D:/CowHorror assets/shaders/psx_lit.gdshader
```

- Prints one JSON object `{"ok", "checked", "errors": [{"file","line","msg"}]}`; exit 0 only if `ok`. Without paths it checks every
  `.gdshader` in the project except the top-level `addons/`. `.gdshaderinc` files are checked through the shaders that include them
  (errors inside an include point at the include file).
- It runs the engine's shader front end headless (`--headless --script scripts/shader_check.gd`), which parses and checks syntax,
  render modes, built-ins and uniform hints. gd-shader-basics notes that a headless run does not exercise the renderer: a clean
  result does not prove the picture, and driver-level problems (D3D12) only show in a real window. Look at a render
  (gd-capture, 640x360) after every shader change; a shader that fails at draw time falls back to the default material silently.
- Side effects on this project: Godot starts with the project, so the GodotSteam GDExtension loads like in any headless run; the
  checker script frees the project's autoloads before it loads shaders (upstream comment; behaviour on this project **untested**).
  It reads `.gdshader` files and writes one temp file, deleted afterwards.
- Only needs Python 3.9+ standard library. First use: say so to the user and run it once on `assets/shaders/` to see a clean baseline.

Security review of the kept scripts (done 2026-12-13): `shader_check.py`, `shader_check.gd`, `_godotx.py` contain no network code,
no `eval`/`exec`, no shell (`subprocess.run` with a fixed argument list and `stdin=DEVNULL`), no secrets or credentials. They launch the
Godot executable only (found through `GODOT_EXE`/`GODOT`/`GODOT_BIN`, then PATH, then `D:/godot`); write one temp file
(deleted); read project `.gdshader` files. `_godotx.py` is trimmed from upstream (dropped the cache directory, message parsing and
.NET detection that this check never used).

## 2. Language facts worth keeping (4.7 docs)

- First line `shader_type spatial | canvas_item | particles | sky | fog;`; entry points `vertex()`, `fragment()`, `light()`,
  `start()`/`process()` for particles. An invalid render mode is a compile error.
- Hints: `source_color` (required for colour uniforms and albedo textures in Forward+ and Mobile), `hint_range(min, max[, step])`,
  `hint_default_white|black`, `hint_normal`, `hint_screen_texture`, `hint_depth_texture`, `hint_normal_roughness_texture` (Forward+
  only), `filter_nearest`, `filter_linear_mipmap`, `repeat_enable|disable`; group uniforms in the inspector with `group_uniforms Name;`
  ... `group_uniforms;`.
- `instance uniform` (per-object, set with `set_instance_shader_parameter`): practical maximum 16 per shader. `global uniform`:
  declared in Project Settings > Shader Globals, set with `RenderingServer.global_shader_parameter_set(name, value)`.
- `#include` takes only `.gdshaderinc` files (never a `.gdshader`), absolute `res://` or relative path, depth limit 25, no cycles;
  `#define`, `#if`, `#ifdef` work.
- Screen reads: `uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;` and
  `textureLod(screen_tex, SCREEN_UV, 0.0)`. In 3D the screen is captured after the opaque pass, so transparent objects are not in it.
- `discard` prevents the depth prepass: use sparingly on opaque shaders.
- Stencil: experimental in 4.7, readable only in the transparent pass (recipe 5 in the reference).
- Shader stutter: ubershaders and pipeline precompilation are automatic (4.4+); the shader baker is a 4.5+ export option owned by
  gd-export-pipeline.

## 3. Recipes

`references/shader-recipes.md`: dissolve with burning edge patched into `psx_lit` (instance uniform), per-instance hit flash with a
Tween driver, wind sway driven by a global uniform for steppe grass, stencil x-ray (experimental), a custom particle process shader,
impact-burst and `emit_particle` scripts, and a pointer for vignette/chromatic aberration (done inside `psx_post`, see gd-vfx).
Dropped on purpose: 2D outline, water, toon lighting, compositor effect skeleton.

## 4. Rules

- Never add a second full-screen pass when `psx_post` can take the effect; never put a post shader above the HUD.
- Share materials; vary with `instance uniform` or globals; do not create materials per frame.
- A shader snippet is not done until `shader_check.py` returned `ok` and one screenshot of the result was looked at.
- Cosmetic shader effects start from events on every peer; do not replicate shader parameters over the network.
