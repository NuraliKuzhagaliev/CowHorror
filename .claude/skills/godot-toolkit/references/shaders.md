# Shaders - Verify They Compile, Attach Them, Drive Uniforms

Godot 4.7 does not complain at draw time about a shader that fails to compile: the item is silently
drawn with the default material, the frame looks plausible, the effect is missing and nothing in the
log says why. Coding agents also write Godot 3 names (`hint_color`, `SCREEN_TEXTURE`, `WORLD_MATRIX`)
or plain GLSL from memory. So after every shader edit run the compile check at the bottom of this page
(`check_project`) and the linter (`lint_project.py`, category `godot3_shader`). The upstream skill's
shader template library was removed from this copy; write shaders in the project's own `shaders/` folder.

## Attach to a 3D mesh

| Slot | Property path | Use it when |
| --- | --- | --- |
| Whole mesh | `material_override` | one look for every surface (the usual choice) |
| One surface | `surface_material_override/0` | the mesh has several materials and only one changes — **indexed**, so pass it in `indexed_properties` |
| Second pass | `<the material>:next_pass` | outlines, rim passes drawn on top of an existing material |

```bash
godot --headless --path /absolute/path/to/project \
  --script /absolute/path/to/godot/scripts/core/dispatcher.gd \
  configure_node '{"scene_path":"scenes/world.tscn","node_path":"root/Character","indexed_properties":{"surface_material_override/0":{"__resource":"res://materials/toon.tres"}}}'
```

### Typed values for uniforms — the one trap

`set_indexed_properties` does not coerce. A colour must be typed JSON:

| Uniform type | JSON |
| --- | --- |
| `float` / `int` / `bool` | `0.5` / `3` / `true` |
| `vec2` / `vec3` / `vec4` (plain) | `{"__type":"Vector2","x":1,"y":0}`, `{"__type":"Vector3",…}`, `{"__type":"Vector4",…}` |
| `vec4 : source_color` | `{"__type":"Color","r":1,"g":0,"b":0,"a":1}` |
| `vec4[] : source_color` | `{"__type":"PackedColorArray","values":[{"__type":"Color","r":1,"g":0,"b":0,"a":1}]}` |
| `sampler2D` | `{"__resource":"res://art/noise.png"}` |

A `"#rrggbb"` / `"#rrggbbaa"` string (or a named colour) also works wherever the uniform is declared
`source_color`: the codec reads the parameter's declared type off the `ShaderMaterial` and converts
it, and a string that is not a colour fails the op instead of being stored. That needs the `shader`
to be assigned first — before it, the material has no `shader_parameter/*` entries to read a type from.

## Set And Animate Uniforms

```gdscript
var material := sprite.material as ShaderMaterial
material.set_shader_parameter("flash_amount", 1.0)
var current: float = material.get_shader_parameter("flash_amount")
```

A **Tween** is the usual driver for a one-shot effect:

```gdscript
func flash() -> void:
    var material := (sprite.material as ShaderMaterial)
    var tween := create_tween()
    tween.tween_method(
        func(value: float) -> void: material.set_shader_parameter("flash_amount", value),
        1.0, 0.0, 0.12)
```

An **AnimationPlayer** value track drives a uniform through the node's property path
(`<node>:material:shader_parameter/<name>`), verified working on 4.7:

```bash
godot --headless --path /absolute/path/to/project \
  --script /absolute/path/to/godot/scripts/core/dispatcher.gd \
  build_animation '{"animation_name":"hit_flash","length":0.2,"loop_mode":"none","tracks":[{"type":"value","path":"Sprite2D:material:shader_parameter/flash_amount","update_mode":"continuous","keys":[{"time":0.0,"value":1.0},{"time":0.2,"value":0.0}]}],"scene_path":"scenes/player.tscn","player_node_path":"root/AnimationPlayer","resource_save_path":"anims/hit_flash.tres"}'
```

For a 3D mesh the path is `Character:material_override:shader_parameter/<name>`, and for an outline
`Character:material_override:next_pass:shader_parameter/<name>`.

In a **scenario**, the `set_property` step uses the same path, which is how a test sweeps a uniform
and screenshots each value without writing a script:

```json
{
  "scene_path": "scenes/player.tscn",
  "viewport_size": {"width": 128, "height": 128},
  "steps": [
    {"type": "screenshot", "path": "/tmp/flash_off.png"},
    {"type": "set_property", "node_path": "Sprite2D", "property": "material:shader_parameter/flash_amount", "value": 1.0},
    {"type": "screenshot", "path": "/tmp/flash_on.png", "expect": {"not_blank": true}}
  ],
  "assertions": []
}
```

## One Material, Many Nodes

A `ShaderMaterial` is a resource, so **every node that references it shares one set of uniform
values**. `set_shader_parameter` on a shared material flashes every enemy at once. Three ways out,
cheapest first:

1. **Per-instance uniforms** — declare the uniform `instance uniform` and set it per node. One
   material, one batch, independent values. Verified on 4.7 for **both** `canvas_item`
   (`CanvasItem.set_instance_shader_parameter`) and `spatial`
   (`GeometryInstance3D.set_instance_shader_parameter`):

   ```glsl
   instance uniform float flash_amount : hint_range(0.0, 1.0, 0.01) = 0.0;
   ```
   ```gdscript
   sprite.set_instance_shader_parameter("flash_amount", 1.0)
   mesh.set_instance_shader_parameter("albedo", Color.RED)
   ```
   Limits (both verified on 4.7 — the compiler says `The 'SCOPE_INSTANCE' qualifier is not
   supported for …`): an instance uniform can be neither a **uniform array** nor a **sampler**.
   `hint_range` and a default value are fine. 

2. **`resource_local_to_scene = true`** on the material — every *instance of the owning scene* gets
   its own copy, made when the scene is instantiated. Right for "each enemy scene owns its material".

   ```bash
   godot --headless --path /absolute/path/to/project \
     --script /absolute/path/to/godot/scripts/core/dispatcher.gd \
     configure_node '{"scene_path":"scenes/enemy.tscn","node_path":"root/Sprite2D","properties":{"material":{"__resource_type":"ShaderMaterial","properties":{"shader":{"__resource":"res://shaders/flash.gdshader"}}}}}'
   godot --headless --path /absolute/path/to/project \
     --script /absolute/path/to/godot/scripts/core/dispatcher.gd \
     configure_node '{"scene_path":"scenes/enemy.tscn","node_path":"root/Sprite2D","indexed_properties":{"material:resource_local_to_scene":true}}'
   ```
   (Only meaningful for a material stored **inside** that scene; a shared external `.tres` is
   duplicated per scene instance too, which is usually not what you want.)

3. **`duplicate()` at runtime** — `sprite.material = sprite.material.duplicate()` in `_ready`. One
   extra material (and one extra draw batch) per node; simplest, least efficient.

## Godot 4.7 Shading-Language Facts

Each of these was measured on `4.7.stable`, not remembered.

- **A failed shader compile is silent at draw time.** The item renders with the default material and
  nothing appears in the log. `check_project` is what surfaces it: it assigns every `.gdshader` to a
  `ShaderMaterial`, which forces the compile, and prints `SHADER ERROR` with a line number.
  Run it after every shader edit.
- **No shader warnings outside the editor.** Godot's shader warning checker (unused uniform, unused
  varying, …) is editor-only, so a headless run reports errors and nothing else. "Zero warnings"
  from a headless pass means "none were looked for".
- **`COLOR` in `fragment()` already holds `texture(TEXTURE, UV) * modulate * self_modulate`.**
  A shader that writes `COLOR = texture(TEXTURE, UV)` therefore throws the node's modulate away, and
  every `modulate` fade, tint and `AnimationPlayer` track on that node stops working. Read and write
  `COLOR` when you can.
- **`MODULATE` does not exist.** It is documented, but on 4.7 it fails to compile in `vertex()`,
  `fragment()` and `light()` alike (`Unknown identifier in expression: 'MODULATE'`) — and because of
  the silent fallback above, a shader using it *renders as if nothing was wrong*. When a shader has
  to sample `TEXTURE` at other UVs (outline, pixelate, scroll, wave), capture the tint in
  `vertex()` instead, where `COLOR` is the vertex colour = `modulate * self_modulate` with no
  texture in it:

  ```glsl
  varying vec4 tint;
  void vertex() { tint = COLOR; }
  void fragment() { COLOR = texture(TEXTURE, some_other_uv) * tint; }
  ```
- **Stage built-ins are not visible inside user functions.** `TEXTURE`, `UV`, `SCREEN_UV`… exist only
  inside `vertex`/`fragment`/`light`; a helper function has to take them as parameters. A *uniform*
  sampler can be passed as an argument, but passing the `TEXTURE` built-in makes the compiler log
  `Condition "!actions.custom_samplers.has(...)" is true` — keep those taps inline.
- **Depth reads differ by renderer.** Reconstructing view-space depth from `hint_depth_texture`
  needs `ndc.z = raw` on Forward+ and Mobile, and `ndc.z = raw * 2.0 - 1.0` on Compatibility.
  Using the wrong one does not error; it saturates, and the effect reads as "always at maximum
  depth". A shader that needs this should expose a `compatibility_depth` uniform, and what decides it is the renderer the engine **actually ended up running**, not the one
  the project asked for:

  ```gdscript
  material.set_shader_parameter("compatibility_depth",
      RenderingServer.get_current_rendering_method() == "gl_compatibility")
  ```

  `ProjectSettings.get_setting("rendering/renderer/rendering_method")` is the wrong source and fails on
  exactly the machines that need this flag: on a GPU-less Linux box (Ubuntu 24.04 under Xvfb, Godot 4.7,
  windowed) the engine silently falls back to OpenGL — `RenderingServer.get_current_rendering_method()`
  returns `gl_compatibility` and `get_current_rendering_driver_name()` returns `opengl3` — while the
  project setting still reads `forward_plus`. Trust the runtime method.
- **`hint_normal_roughness_texture` compiles on all three renderers but is documented as Forward+
  only** — what it returns on Mobile and Compatibility was *not* measured here, so treat it as
  unavailable there.
- **`hint_screen_texture` works on all three renderers** and the engine inserts the framebuffer copy
  itself; no `BackBufferCopy` node is required. Measured, not assumed: the CRT pass over a
  128x128 noise field changes 99.9 % of the frame under `forward_plus`, `mobile` and
  `gl_compatibility` alike. 
- **Uniform arrays have no default value**, so an unfilled slot is zero. Always set the companion
  "how many are in use" uniform (e.g. a `color_count`).
- `PI`, `TAU`, `E` are built-in constants; `discard`, `const` arrays, `?:`, `for`/`break` and `out`
  parameters all work.

## Godot 3 To 4 Renames

`scripts/debug/lint_project.py` flags these in `.gdshader` files and in `.tscn`/`.tres` embedded
shader code under the category `godot3_shader`. Run the
linter over the project (add `--only godot3_shader` to see just the shader rules, and
`--list-rules` to confirm the category is present in your copy of the skill):

```bash
python3 /absolute/path/to/godot/scripts/debug/lint_project.py /absolute/path/to/project --pretty
```

| Godot 3 | Godot 4 |
| --- | --- |
| `hint_color`, `hint_albedo` | `source_color` |
| `hint_black`, `hint_white` | `hint_default_black`, `hint_default_white` |
| `hint_aniso` | `hint_anisotropy` |
| `SCREEN_TEXTURE` | `uniform sampler2D screen_texture : hint_screen_texture;` |
| `DEPTH_TEXTURE` | `uniform sampler2D depth_texture : hint_depth_texture;` |
| `NORMAL_ROUGHNESS_TEXTURE` | `uniform sampler2D … : hint_normal_roughness_texture;` (Forward+ only) |
| `WORLD_MATRIX` | `MODEL_MATRIX` |
| `CAMERA_MATRIX` | `INV_VIEW_MATRIX` |
| `INV_CAMERA_MATRIX` | `VIEW_MATRIX` |
| `TRANSMISSION` | `BACKLIGHT` |
| `ALPHA_SCISSOR` | `ALPHA_SCISSOR_THRESHOLD` |
| `.shader` file extension | `.gdshader` |


## Performance

- **A screen read breaks batching.** Every item using `hint_screen_texture` forces a framebuffer copy
  and ends the current 2D batch. One full-screen post-process is cheap; one screen-reading material
  on fifty sprites is not.
- **`discard` disables early-Z**, which costs real time on tiled mobile GPUs. Fine for a handful of
  objects, not for a screen full.
- **Transparency sorts per object, not per pixel.** Two overlapping blended meshes can pop as the
  camera moves. Splitting the mesh or accepting it are the only options.
- **Multi-tap shaders cost taps** (blur is `(2*samples+1)^2`, triplanar is 3, 6 with a normal map).
- **Turning an effect off**: set its amount uniform to 0 rather than clearing `material`. Swapping
  materials re-batches; a uniform write does not.

## Verify It Without Looking

Two checks, then a render. **1. Does it compile?** — the only way to find out, because
draw time will not tell you:

```bash
godot --headless --debug --ignore-error-breaks --path /absolute/path/to/project \
  --script /absolute/path/to/godot/scripts/core/dispatcher.gd check_project '{"project_path":"res://shaders"}' \
  2>&1 | python3 /absolute/path/to/godot/scripts/debug/godot_log_parser.py - --pretty
```

**2. Is the project still sane with the material attached?**

```bash
python3 /absolute/path/to/godot/scripts/debug/validate_project.py /absolute/path/to/project --pretty
```

`check_project` prints `[INFO] Compiling shader: res://…` before each file, and
`godot_log_parser.py` uses that marker to attribute an otherwise pathless `SHADER ERROR` to the
right file — so capture **stdout and stderr into one stream** (`2>&1`), not separately, or every
error is blamed on the last shader compiled.

**3. Does it change the picture?** Render with `run_scenario.py` (a `screenshot` step with `expect`
and `compare_to`; the runner opens a real window for it, see `automation_api.md` "screenshot") and look at the PNG, or
compare numbers with `inspect_image`.
