---
name: gd-tween-animation
description: "Tween usage in Godot 4.7 - property/method/callback tweeners, sequencing and parallel steps, easing, lifecycle (kill before replace, pause and process modes), and horror-game recipes (light flicker, fades, door swing, UI lift, camera kick, item slide). Use for code-driven motion and timing."
---

# Tweens (Godot 4.7)

Project uses: hotbar slot lift (0.15 s), held item slide to hip (0.2 s), fades for the doom sequence and loading screens, light flicker, door swings, ghost/flash effects. Related skills: gd-animation-system (keyframed clips), gd-ui, gd-hud-system, gd-physics-system, gd-shader-basics.

## 1. Tween or AnimationPlayer
Tween: short, procedural, parameters come from code (fade to a value, lift a slot, slide an item). AnimationPlayer: artist-authored multi-track clips, repeatable, with Call Method/audio tracks. Tweens are not reusable and not blendable.

`create_tween()` (on any `Node`) makes a tween bound to that node: it stops when the node is freed and follows its pause/process settings. It **starts immediately** on the next frame. `get_tree().create_tween()` makes one not bound to a node.

## 2. Tweeners
```gdscript
var tween := create_tween()
tween.tween_property(_panel, "modulate:a", 0.0, 0.3)          # property path, sub-properties with ':'
tween.tween_interval(1.0)                                      # wait
tween.tween_callback(_panel.hide)                              # call at this point
tween.tween_method(_set_vignette, 0.0, 0.6, 1.5)              # drive any setter: Callable receives the interpolated value
tween.tween_await(some_signal)                                 # (4.7 class has AwaitTweener) pause the sequence until a signal
```
- `tween_property(object, property, final_value, duration)` returns a `PropertyTweener` with `.from(v)`, `.from_current()`, `.as_relative()`, `.set_delay(s)`, `.set_trans()`, `.set_ease()`, `.set_custom_interpolator()`.
- Also `tween_subtween(other_tween)` and `interpolate_value()` (static).
- Shader parameters: `tween.tween_property(material, "shader_parameter/dissolve", 1.0, 0.8)` (property path `shader_parameter/<name>` works on `ShaderMaterial`); global shader parameters cannot be tweened as properties, use `tween_method` + `RenderingServer.global_shader_parameter_set`.
- Light energy: `tween_property(light, "light_energy", 0.0, 0.2)`; emission: `tween_property(mat, "emission_energy_multiplier", ...)`.

## 3. Sequencing
- Default: steps run one after another.
- `set_parallel(true)`: all following tweeners run together; `chain()` returns to sequential; `parallel()` makes only the next tweener run alongside the previous.
```gdscript
var t := create_tween().set_parallel(true)
t.tween_property(self, "position:y", 0.2, 0.4)
t.tween_property(self, "scale", Vector3.ONE * 0.5, 0.4)
t.chain().tween_callback(queue_free)            # after both
```
- Loops: `set_loops(n)` (0 = infinite; infinite loops need non-zero duration). `finished` is not emitted for infinite loops; `loop_finished(loop_count)` fires after every loop except the last; `step_finished(idx)` after each step. `get_loops_left()`.

## 4. Easing
`set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)` on the tween (default for later tweeners) or on a single tweener. Defaults are `TRANS_LINEAR` and `EASE_IN_OUT`. Transitions: LINEAR, SINE, QUINT, QUART, QUAD, EXPO, ELASTIC, CUBIC, CIRC, BOUNCE, BACK, SPRING. Ease: IN, OUT, IN_OUT, OUT_IN. Typical: CUBIC+OUT for UI, SINE+IN_OUT for light breathing, BACK+OUT for small pops, LINEAR for fades with sound sync. Horror UI should be restrained: slow fades, no cartoon bounce.

## 5. Lifecycle (most bugs live here)
- **Kill before replace**: starting a second tween on the same property fights the first. Keep the reference:
```gdscript
var _tween: Tween

func fade_to(alpha: float, seconds: float) -> void:
    if _tween != null and _tween.is_valid():
        _tween.kill()
    _tween = create_tween()
    _tween.tween_property(self, "modulate:a", alpha, seconds)
```
- A finished or killed tween becomes invalid (`is_valid()`); appending to it errors. Create a new one for each animation. `has_tweeners()` (const) is false for an empty tween; kill empty ones when tweeners are added conditionally.
- Control: `pause()`, `play()`, `stop()`, `kill()`, `set_speed_scale(x)`, `custom_step(delta)` (manual stepping, tests), `bind_node(node)`.
- **Process mode**: `set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)` for tweens that move physics objects (doors with `AnimatableBody3D`, platforms, vehicle parts) so they step with the physics tick and play nicely with physics interpolation; default `TWEEN_PROCESS_IDLE` for UI and visuals. A transform tweened on an interpolated body in idle mode jitters.
- **Pause**: `set_pause_mode(TWEEN_PAUSE_BOUND)` (default, follows the bound node), `TWEEN_PAUSE_STOP` (pauses when the tree is paused), `TWEEN_PAUSE_PROCESS` (keeps running while paused, for pause-menu animations). The project's pause menu does not stop the world in co-op, so game tweens keep running unless the node is `PROCESS_MODE_PAUSABLE` and the tree is paused.
- `Engine.time_scale` affects tweens; `set_ignore_time_scale(true)` for UI tweens during slow motion.
- Tweens run after `_process` in the frame.
- Do not `await tween.finished` in code that can be freed first; if the bound node is freed the tween is killed, `finished` never emits, and the awaiting coroutine hangs forever (it is dropped if the awaiting node itself is freed). For flow control prefer `tween_callback` or a signal you control.
- Lambdas in `tween_callback` capturing a freed node error: use `bind_node` or check validity inside.

## 6. Recipes
```gdscript
# Fade the screen (UI ColorRect) and run something at black
func fade_out_in(rect: ColorRect, midpoint: Callable) -> void:
    var t := create_tween()
    t.tween_property(rect, "color:a", 1.0, 0.6)
    t.tween_callback(midpoint)
    t.tween_property(rect, "color:a", 0.0, 0.8)

# Door swing for an AnimatableBody3D pivot: physics-stepped
func swing(pivot: Node3D, to_angle: float, seconds: float = 0.7) -> Tween:
    var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
    t.tween_property(pivot, "rotation:y", to_angle, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    return t

# Light flicker burst (not infinite): 6 random steps then restore
func flicker(light: Light3D, base: float) -> void:
    var t := create_tween()
    for i in 6:
        t.tween_property(light, "light_energy", base * randf_range(0.0, 0.8), randf_range(0.02, 0.08))
    t.tween_property(light, "light_energy", base, 0.1)

# Held item slides to the hip and shrinks (0.2 s), then hides
func holster(item: Node3D, hip: Vector3) -> void:
    var t := create_tween().set_parallel(true)
    t.tween_property(item, "position", hip, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
    t.tween_property(item, "scale", Vector3.ONE * 0.2, 0.2)
    t.chain().tween_callback(item.hide)

# Camera kick (decays to zero)
func kick(cam_rig: Node3D, strength: float) -> void:
    var t := create_tween()
    t.tween_property(cam_rig, "rotation:x", deg_to_rad(strength), 0.05)
    t.tween_property(cam_rig, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
```
- Screen shake: noise or a decaying sum in the `CameraRig` is better than tweening random positions; respect the camera shake setting (On / Reduced / Off).
- Pulsing glow: `create_tween().set_loops()` with `tween_property` up and down (SINE, IN_OUT), stored so it can be killed when the object stops pulsing.
- Counters: `tween_method(func(v: float): label.text = str(int(v)), 0.0, 100.0, 1.0)`.

## 7. Multiplayer
Tweens are local presentation. Never rely on a tween's end to change authoritative state on clients; the host decides state (door open) and sends the state, each peer plays its own tween (or animation) to show it. When a late joiner appears, set the final state directly without playing.

## 8. Pitfalls
| Symptom | Fix |
|---|---|
| Value jitters | Two tweens on one property; kill the old one |
| Nothing happens | Node freed or tween invalid/empty; path typo in `"property:sub"` |
| Runs while paused / stops during pause | `set_pause_mode(...)` |
| Callback at wrong time | After `set_parallel(true)` use `chain()` before the callback |
| Relative loop drifts | `as_relative()` accumulates per loop; use absolute values for loops |
| Physics body jitters when tweened | Use `TWEEN_PROCESS_PHYSICS` |
| `from()` ignored | It applies when that tweener starts, not at creation |
