---
name: gd-animation-system
description: "3D character animation in Godot 4.7 - AnimationPlayer and AnimationTree for imported glb skeletons, state machine and blend spaces, one-shot actions, call-method and audio tracks, head look and IK modifiers, procedural limb swing, first-person viewmodels and remote-player animation driven by replicated state. Use when animating characters, monsters, doors or held items."
---

# Animation system (Godot 4.7, 3D)

Project context: four player characters and monsters are low-poly glb models with a skeleton (animations idle, walk, run, crouch_idle, crouch_walk, jump, sit, carry, throw, interact); `CharacterAnimator` picks the clip for other players' bodies from replicated state; `LimbAnimator` swings monster/vehicle limbs procedurally from real movement (no network traffic); own body is shown with the head hidden. Related skills: gd-state-machine, gd-player-controller, gd-tween-animation, gd-audio-system, gd-physics-system.

## 1. Choosing the tool
| Need | Tool |
|---|---|
| Play a clip, door swing, item pickup, cutscene | `AnimationPlayer` |
| Blend walk/run, layer upper body, state transitions | `AnimationTree` (state machine / blend tree) over an AnimationPlayer |
| Simple code-driven A -> B | `Tween` (gd-tween-animation) |
| Limbs from real velocity (cows, wheels) | Procedural: set bone/node rotation from speed in `_process` |
| Head/eyes aim at a point | `LookAtModifier3D` (4.4+) or a small script |
| Feet/hands on targets | `TwoBoneIK3D` and other `IKModifier3D` solvers (4.6+; `TwoBoneIK3D`, `CCDIK3D`, `FABRIK3D`, `JacobianIK3D`, `SplineIK3D`) |
Start with AnimationPlayer; add AnimationTree when blending/transitions get tangled.

## 2. AnimationPlayer
```gdscript
@onready var _anim: AnimationPlayer = %AnimationPlayer

func _ready() -> void:
    _anim.playback_default_blend_time = 0.15      # cross-fade between clips
    _anim.animation_finished.connect(_on_animation_finished)

func play_state(clip: StringName) -> void:
    if _anim.current_animation != clip:           # play() with the same name on a playing clip does not restart
        _anim.play(clip)

_anim.play(&"interact", 0.1, 1.0)                 # name, custom_blend, custom_speed, from_end
_anim.queue(&"idle")                              # after the current clip
_anim.speed_scale = 1.5
_anim.seek(0.5, true)                             # update immediately
```
- `play(name, custom_blend = -1.0, custom_speed = 1.0, from_end = false)`. `set_blend_time(from, to, sec)` per pair. `play_section(name, start, end)` and `play_section_with_markers(...)` for named regions inside a clip (animation markers, 4.4+).
- Signals: `animation_finished(anim_name)`, `animation_started`, `current_animation_changed(name)`. A looping clip never emits `animation_finished`.
- Loop mode is set on the **Animation** resource (Loop / Ping-pong / None); imported clips default to none, set it in the import dock (Animation > loop) or in a script: `_anim.get_animation(&"walk").loop_mode = Animation.LOOP_LINEAR`.
- Tracks: property, position/rotation/scale 3D (bones), **Call Method** (game logic at an exact frame: hit, footstep, throw release), **Audio** playback, Bezier, Animation Playback. Method-call tracks run on every peer playing the animation, so keep gameplay-decisive calls on the host (check `multiplayer.is_server()` inside), cosmetic ones everywhere.
- `callback_mode_process`: `ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS` for anything that moves physical bodies (doors with `AnimatableBody3D`), because physics interpolation is on; idle/visual-only can stay on idle. `callback_mode_method = DEFERRED` (default) is safe.
- Animate through `AnimationLibrary`: put reusable clips from other glb files in a library and add with `add_animation_library(&"", lib)`. Retargeting to a shared skeleton: set the glb import "Skeleton > Retarget" with a `SkeletonProfileHumanoid` or use the same Blender armature for all characters (the project does).
- Animation paths are node paths relative to the player's `root_node`; renaming nodes breaks tracks silently. Keep the model scene structure stable and check the Output for "node not found" warnings.
- `AnimationMixer.active`, `deterministic`, `reset_on_save` (resets to the RESET track on save) exist on both players and trees.

## 3. AnimationTree (state machine + blend space)
```
Character
  AnimationPlayer            (clips)
  AnimationTree              (tree_root = AnimationNodeStateMachine, anim_player -> ..., active = true)
```
```gdscript
@onready var _tree: AnimationTree = %AnimationTree
@onready var _playback: AnimationNodeStateMachinePlayback = _tree.get("parameters/playback")

func _process(_delta: float) -> void:
    _tree.set("parameters/Move/blend_position", _speed / RUN_SPEED)      # BlendSpace1D inside a state
    _tree.set("parameters/conditions/crouching", _crouching)              # transition condition
    if _jumped:
        _playback.travel(&"Jump")
```
- `travel(state)` follows transitions along the shortest path (blends); `start(state)` jumps. `get_current_node()` reads the state (switches at the start of a cross-fade). Conditions: set `parameters/conditions/<name>` bools and reference the name on transitions; expressions are an alternative.
- Locomotion: a `BlendSpace1D` (idle 0, walk 0.5, run 1.0) driven by speed, or 2D for strafe. Use the same normalised speed for walk/run so footsteps match.
- 4.7: `AnimationNodeBlendSpace1D/2D` replaced bool `sync` with the `sync_mode` enum property (default freezes inactive animations; pick the independent/cyclic modes if a tree that worked on 4.6 now stops transitioning). `add_blend_point` takes an optional `name` and `find_blend_point_by_name()` exists.
- One-shot actions over locomotion: `AnimationNodeOneShot` in a blend tree, fire with `_tree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)`; use `AnimationNodeBlend2` + a bone filter for upper-body-only actions (carry, throw while walking).
- Root motion is not needed (CharacterBody3D moves the body): leave `root_motion_track` empty; for imported clips with baked root movement, remove the root translation in Blender or the import dock.
- Parameter paths are strings; typos fail silently. Log `_tree.get_property_list()` once or keep paths in constants.
- Set parameters in `_process` or `_physics_process` consistently with the tree's `callback_mode_process`.

## 4. Remote players (replicated animation state)
Do not replicate bone transforms. Replicate a small state (enum for crouch/sit/carry/jump, a speed value, optional action trigger) and let each peer derive the clip.
```gdscript
class_name CharacterAnimator extends Node
enum Pose { STAND, CROUCH, SIT, CARRY }

func update(speed: float, pose: Pose, grounded: bool) -> void:
    var clip: StringName = &"idle"
    if not grounded:
        clip = &"jump"
    elif pose == Pose.SIT:
        clip = &"sit"
    elif pose == Pose.CROUCH:
        clip = &"crouch_walk" if speed > 0.2 else &"crouch_idle"
    elif speed > 4.2:
        clip = &"run"
    elif speed > 0.2:
        clip = &"walk"
    _anim.play(clip)       # same clip -> no restart
```
- One-shot actions (`throw`, `interact`) are sent as a reliable event ("peer X threw") and played locally on everyone; the authority decides whether the action happens.
- The speed for remote bodies comes from interpolated position deltas (`get_real_velocity()` is not available on non-simulated bodies), smoothed so animations do not flicker.
- Own body in first person: hide the head mesh (separate `Head` node) but keep its shadow: `cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY`; a separate arms/viewmodel layer for held items.
- Head look: head turns first, body follows after ~50 deg (project's `head_look.gd`, `body_turn.gd`). `LookAtModifier3D` is the built-in option: child of `Skeleton3D`, `bone_name`, `target_node`, `forward_axis`, angle limits, `influence`. In 4.7 `relative` defaults to false (was true only in 4.6.0): set explicitly if the head rotates oddly.

## 5. Procedural animation
Limb swing from movement (the project's `LimbAnimator`): phase += speed * delta * stride_factor; limb.rotation.x = sin(phase) * amplitude * clamp(speed / max, 0, 1); wheel rotation = distance / radius. It runs locally from observed motion, so it needs no network traffic and always matches what is seen. Use `Skeleton3D.set_bone_pose_rotation(bone, quat)` for skeleton bones (modifiers and AnimationPlayer may overwrite it: apply procedural poses in a `SkeletonModifier3D` subclass `_process_modification()` for correct order) or plain node rotation for box-built monsters.

## 6. Held items and viewmodel
- Attach held items to a `BoneAttachment3D` on the hand bone (others' view) or a `Marker3D` rig under the camera (own view). Moving items between slots: tween position/scale (0.2 s), no AnimationTree needed.
- Do not parent a held-item mesh straight to the camera if it clips walls and sinks when looking down; follow the body with limited pitch (the project's `HeldPose`).

## 7. Performance and pitfalls
- Animate only visible characters: `VisibleOnScreenNotifier3D` -> `AnimationPlayer.process_mode`/`active` off; skeletons far away can update at lower rate (`Skeleton3D.modifier_callback_mode_process`).
- Many skinned meshes are costly; PS1 budgets (1000 tris, one texture) are fine for 4 players + 2 monsters.
| Symptom | Fix |
|---|---|
| Pops instead of blending | `playback_default_blend_time` / transition xfade time 0.1-0.2 |
| `travel()` does nothing | Tree not `active`, wrong state name, no connecting transition (it teleports) |
| Animation resets every frame | Calling `play(clip)` with `from_end`/restart logic, or `seek` each frame |
| Call-method track silent | Method name typo, target path wrong, or target freed |
| Foot sliding | Match animation speed to movement speed (`speed_scale = speed / clip_speed`) |
| Different animation on peers | Using local input instead of replicated state |
