# Spatial Verification (Without Eyes)

Read this when the thing you cannot see is **where something is in the world** — the player, the floor, the level, the
camera, the light — rather than where a Control is on the screen. `ui_report` covers the UI; `spatial_report` covers everything else, and it is the only check that catches these:

| The bug | What it looks like when you cannot see | What catches it |
| --- | --- | --- |
| Player spawned outside the camera view | The game "runs fine", screen is empty | `expect_on_screen` → `not_on_screen` |
| Player spawned inside the floor | Falls through, or jitters, or stands on nothing | `embedded_in_static` |
| 3D scene with no camera | Black frame, no error | `no_camera_3d` |
| 3D scene with no light | Black shapes on a grey frame, no error | `no_light_3d` |
| 3D camera pointing the wrong way | Black frame, no error | `not_in_frustum` / `behind_camera` |
| A node scaled to 0, or 100000 units away | Invisible, no error | `zero_scale`, `far_from_origin` |

It is a **scenario step**, so it sees the live, running scene — after `_ready`, after your spawn code, after the input
steps you drove. Run it with `scripts/debug/run_scenario.py`; it never needs a rendered window.

The parameter table and the full result shape are in `automation_api.md` → *spatial_report*. This file is the 3D recipe; the 2D recipes (tile levels, sprites) were removed from this copy.

---

## Recipe — "Does the 3D scene have a camera and a light, and is the mesh in view?"

Three separate reasons a 3D scene renders an empty frame, none of which produces an error. One step covers all three.

A scene with a floor, a crate, a hero and a camera — and deliberately no light:

```bash
godot --headless --path /absolute/path/to/project \
  --script /absolute/path/to/godot/scripts/core/dispatcher.gd \
  scene_batch '{
    "scene_path": "scenes/level3d.tscn", "create_if_missing": true,
    "root_node_type": "Node3D", "root_node_name": "Level3D",
    "actions": [
      {"type":"add_node","node_type":"StaticBody3D","node_name":"Ground"},
      {"type":"add_node","parent_node_path":"root/Ground","node_type":"CollisionShape3D","node_name":"CollisionShape3D",
       "properties":{"shape":{"__resource_type":"BoxShape3D",
                              "properties":{"size":{"__type":"Vector3","x":16,"y":0.5,"z":16}}},
                     "position":{"__type":"Vector3","x":0,"y":-0.25,"z":0}}},
      {"type":"add_node","node_type":"MeshInstance3D","node_name":"Crate",
       "properties":{"mesh":{"__resource_type":"BoxMesh",
                             "properties":{"size":{"__type":"Vector3","x":1,"y":1,"z":1}}},
                     "position":{"__type":"Vector3","x":0,"y":1,"z":0}}},
      {"type":"add_node","node_type":"CharacterBody3D","node_name":"Hero",
       "properties":{"position":{"__type":"Vector3","x":2,"y":1,"z":0}}},
      {"type":"add_node","parent_node_path":"root/Hero","node_type":"CollisionShape3D","node_name":"CollisionShape3D",
       "properties":{"shape":{"__resource_type":"CapsuleShape3D","properties":{"radius":0.4,"height":1.8}}}},
      {"type":"add_node","node_type":"Camera3D","node_name":"Camera3D",
       "properties":{"position":{"__type":"Vector3","x":0,"y":2,"z":6}}}
    ]}'
cat > /absolute/path/to/project/scenario3d.json <<'JSON'
{
  "scene_path": "scenes/level3d.tscn",
  "viewport_size": {"width": 640, "height": 360},
  "steps": [
    {"type": "spatial_report", "label": "render-check", "ascii": true,
     "ascii_size": {"cols": 48, "rows": 16},
     "expect_on_screen": ["Crate"],
     "fail_on": ["no_camera_3d", "no_light_3d", "not_in_frustum", "behind_camera", "embedded_in_static"]}
  ],
  "assertions": []
}
JSON
```

With a camera but no light, that scenario exits `1`:

<!-- replay: fails -->
```bash
python3 /absolute/path/to/godot/scripts/debug/run_scenario.py /absolute/path/to/project \
  /absolute/path/to/project/scenario3d.json --log-file /absolute/path/to/project/run3d.log --pretty
```

```text
[SCENARIO] spatial_report render-check dim=3d nodes=6 on_screen=5 off_screen=0 screen_space=0 findings=1 (no_light_3d:1) camera=Camera3D
[SCENARIO] spatial_report render-check finding no_light_3d: No visible Light3D with energy above zero and no
Environment ambient/sky light — a lit (non-unshaded) material renders black here. Add a DirectionalLight3D, or a
WorldEnvironment whose Environment sets ambient_light_source/background to a sky or colour. Lights found: 0.
No Environment on the camera, the World3D or the project's fallback.
[SCENARIO] spatial_report render-check ascii 48x16 bounds=[-12.48, -8.32, 24.96, 16.64] x right, z down (top-down XZ)
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
::::::::bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb::::::::
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
        bbbbbbbbbbbbbbbccbbeebbbbbbbbbbb
        bbbbbbbbbbbbbbbccbbeebbbbbbbbbbb
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
        bbbbbbbbbbbbbbbb^bbbbbbbbbbbbbbb
::::::::bbbbbbbbbbbbbbbb@bbbbbbbbbbbbbbb::::::::
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
        bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
  : = camera frustum footprint
  b = Ground/CollisionShape3D (CollisionShape3D)
  c = Crate (MeshInstance3D)
  e = Hero/CollisionShape3D (CollisionShape3D)
  @ = Camera3D (Camera3D)
  ^ = camera facing
```

The map is **XZ seen from above with +Z down the page**, so `@` at the bottom with `^` above it means a camera at
positive Z looking toward the origin — which is what "the camera is behind the scene looking at it" reads like
without a picture. Add the light and the same step exits `0` with `findings=0`:

```bash
godot --headless --path /absolute/path/to/project \
  --script /absolute/path/to/godot/scripts/core/dispatcher.gd \
  add_node '{"scene_path":"scenes/level3d.tscn","parent_node_path":"root","node_type":"DirectionalLight3D",
             "node_name":"Sun","properties":{"rotation_degrees":{"__type":"Vector3","x":-45,"y":-30,"z":0}}}'
python3 /absolute/path/to/godot/scripts/debug/run_scenario.py /absolute/path/to/project \
  /absolute/path/to/project/scenario3d.json --log-file /absolute/path/to/project/run3d.log --pretty
```

The two ways to make it `lit`:

- adding a `DirectionalLight3D` → `"lighting": {"lit": true, "lights": ["DirectionalLight3D"], "environment_light": false}`
- adding a `WorldEnvironment` whose `Environment` has `ambient_light_source = 2` (colour) and
  `ambient_light_energy = 1.0` → `"lighting": {"lit": true, "lights": [], "environment_light": true}`

`no_light_3d` is a *report*, not a verdict: a shader or `StandardMaterial3D` with `shading_mode = unshaded` renders
fine with no light at all. It is loud because the case it catches — a lit material in an unlit scene — is otherwise
completely silent. Leave it out of `fail_on` for an unshaded/2.5D project.

Turn the camera around and the message names the geometry instead of guessing:

```
[SCENARIO] spatial_report looking-away ... findings=2 (no_light_3d:1, behind_camera:1) camera=Camera3D
[SCENARIO] spatial_report looking-away finding behind_camera: expect_on_screen: Crate (MeshInstance3D) at
[0, 1, 0] is behind the camera at [0, 2, 6] looking [0, 0, 1] — turn the camera around or move the node in front of it.
```

A node that is in front of the camera but outside the cone gets `not_in_frustum` with the camera's `fov` and `far`,
so you can tell "aimed wrong" from "too far away" without a screenshot. When the node **is** in the frustum, the
entry carries `screen_pos` — the pixel `Camera3D.unproject_position` puts it at — which is how you check a 3D object
lines up with a 2D HUD marker. `screen_pos` is omitted when the node is behind the camera, because `unproject_position`
returns a mirrored point there.

---

## Reading the numbers

- **`rect` vs `screen_rect` (2D).** `rect` is the world rect — the one that matches the `.tscn` and the one to reason
  about placement with. `screen_rect` is that rect through the viewport's canvas transform, which already contains the
  active `Camera2D`'s zoom, offset, rotation, limits and current smoothing position. `on_screen` is
  `screen_rect` intersecting the viewport, so a partially visible node counts as on screen (same rule as `ui_report`'s
  `offscreen`).
- **Screen space.** Anything under a `CanvasLayer` is placed in screen space, not world space. Those entries get
  `"space": "screen"`, their `rect` equals their `screen_rect`, they are never compared with the world view rect, and
  they are left off the world ASCII map. A HUD lives there; use `ui_report` for its layout.
- **Where a rect comes from** (`kind`): `texture` = `Sprite2D.get_rect()` / the current `SpriteFrames` frame texture;
  `shape` = `Shape2D.get_rect()` or `Shape3D.get_debug_mesh().get_aabb()`; `shapes` = the union of a
  `CollisionObject2D/3D`'s own shape owners, which is why a bare `CharacterBody2D` still has a rect; `tiles` =
  `get_used_rect()` × `TileSet.tile_size` (or a `GridMap`'s used cells × `cell_size`); `polygon`, `light`, `control`,
  `point`, `camera` as named. A node with none of those — a plain `Node2D`, a `MeshInstance3D` with no mesh — is not
  listed, and naming it in `expect_on_screen` says so instead of passing silently.
- **`distance_to_camera`** is measured to the AABB centre, not the node origin.
- **Rotation.** A rotated `Camera2D` makes `view_rect` the axis-aligned bound of the rotated view, and a rotated node's
  `rect` the axis-aligned bound of its rotated rect. Both are therefore slightly generous; `rotation_degrees` on the
  camera entry tells you when that applies.

## How it fits the other text read-backs

| Question | Tool |
| --- | --- |
| Where are the Controls, do they overlap, is one zero-sized? | `ui_report` step |
| What nodes exist and what are their property values? | `dump_tree` step |
| Where is everything in the world, can the camera see it, is it in the floor? | `spatial_report` step |
| Did the frame actually draw anything? | `screenshot` step with `expect.not_blank` |
| What does this PNG contain? | `inspect_image` op |

`spatial_report` and `screenshot` answer different halves of "is it visible": `spatial_report` proves the node is
positioned where the camera can see it and that the scene has a camera and a light; a `screenshot` with
`{"not_blank": true}` proves pixels actually came out. Run the spatial gate on every scenario (it is free and
headless) and the screenshot gate where a framebuffer exists.

## Limits

- Everything is measured **now**, in the frame the step runs. The step awaits `settle_frames` process frames and one
  physics frame first, so a transform written by an earlier `set_property` is already flushed to the physics server.
- `embedded_in_static` only knows about shapes that exist as nodes or shape owners at that moment. A collider a script
  adds later, or a one-way platform's direction, is invisible to it.
- Visibility is geometric. A node inside the frustum can still be hidden by `modulate.a = 0`, a material that discards
  every fragment, `visibility_layer`/`cull_mask` bits, or another object in front of it (`check_occlusion` is a
  best-effort physics ray, off by default, and only sees colliders).
- `no_camera_2d` is only raised when the world content actually reaches past the raw viewport; a small scene that fits
  on screen needs no camera and is not nagged about one.
- The ASCII map samples the world at one point per character cell, so a level much larger than the grid is decimated
  the way a downscaled image is. Raise `ascii_size` or narrow the walk with `node_path`/`classes` when detail matters.
- `dimension: "auto"` picks `3d` as soon as the subtree holds any `Node3D`. A scene with both a 3D world and a 2D HUD
  reports the 3D world; read the HUD with `ui_report`.
