class_name ArmanNpc
extends Node3D
## Arman, the fifth friend (character 5, the yellow windbreaker). A story character, not a player. He uses the shared
## `rig_human` of the players plus three clips of his own (`p5_walk_away`, `p5_at_tree`, `p5_dead`).
##
## What the story does with him (all from the host's `_apply_*` calls, so every peer shows the same):
##  - on a bike (a sibling node `BikeModel` that is visible) he is seated on the saddle and pedals: `bike_ride`,
##    `bike_ride_talk` while he speaks, `bike_idle` when the bike stands;
##  - `walk_away()` plays the one wave-and-look-back cycle, then he walks on (`walk`);
##  - `play(&"p5_at_tree")` is the loop at the trunk;
##  - `pose_dead_at_trunk()` is the final pose with the `dead` material variant, back to the trunk.

signal died

const MODEL: PackedScene = preload("res://assets/models/characters/p5/char_p5.glb")
const DEAD_TEXTURE: Texture2D = preload("res://assets/models/characters/p5/tex_p5_dead.png")
## His face is a drawing on his head, and there are more of it (tools/scares/build_arman_fear.py): frightened, the same with the eyes
## cast down, with the mouth torn open, and one that is not his (ArmanKnock); and so far the jaw comes down for each.
enum Face { CALM, AFRAID, LOOKS_DOWN, SHOUTS, RAGE }
const FACES: Dictionary[Face, Texture2D] = {
	Face.AFRAID: preload("res://assets/models/characters/p5/tex_p5_afraid.png"),
	Face.LOOKS_DOWN: preload("res://assets/models/characters/p5/tex_p5_afraid_down.png"),
	Face.SHOUTS: preload("res://assets/models/characters/p5/tex_p5_shout.png"),
	Face.RAGE: preload("res://assets/models/characters/p5/tex_p5_rage.png"),
}
const JAWS: Dictionary[Face, float] = {Face.CALM: 0.0, Face.AFRAID: 0.25, Face.LOOKS_DOWN: 0.2, Face.SHOUTS: 1.0, Face.RAGE: 1.45}
## The jaw goes from one to the other in about so many seconds.
const JAW_SECONDS: float = 0.07
const HEAD_MESH: String = "p5_head"

const CLIP_WALK_AWAY: StringName = &"p5_walk_away"
const CLIP_AT_TREE: StringName = &"p5_at_tree"
const CLIP_DEAD: StringName = &"p5_dead"
## His flight: a clip of his own in a file of its own (art_source/animations/build_panic_run.py).
const CLIP_PANIC: StringName = &"p5_panic_run"
const PANIC_FILE: PackedScene = preload("res://assets/models/characters/p5/p5_panic_run.glb")
## The ground speed the panic clip was keyed for (m/s).
const PANIC_PACE: float = 4.8
const BIKE_NODE: StringName = &"BikeModel"

const VARIANT_ALIVE: StringName = &"alive"
const VARIANT_DEAD: StringName = &"dead"

## The code moves him this fast during the walk-away clip (m/s); the clip lasts WALK_AWAY_SECONDS.
const WALK_AWAY_SPEED: float = 1.02
const WALK_AWAY_SECONDS: float = 4.8
## Where the trunk of the last pose stands relative to his root, facing -Z in the game (the art notes give x = -0.155, 0.91 m
## behind him in Blender; measured on the head bone the back of the head then stood 7 cm off the trunk, so 0.84; the
## model is turned half a turn inside the game).
const TRUNK_OFFSET: Vector3 = Vector3(0.155, 0.0, 0.84)
const FALL_SECONDS: float = 0.7
## Below this ground speed a bike stands (m/s).
const MOVING: float = 0.3

var is_dead: bool = false
var variant: StringName = VARIANT_ALIVE
## What his face says now; whoever shows him sets it (RoadFriend). Running for his life he is afraid whatever they say.
var face: Face = Face.CALM
## Seconds he keeps talking with his hands (the bike talk, or the standing `talk`).
var talk_left: float = 0.0

var _player: AnimationPlayer
## Falls over when he is killed (the cutscene's `fall`); the rig inside is turned half a turn.
var _model: Node3D
var _rig: Node3D
var _skeleton: Skeleton3D
var _clip: StringName = &""
var _dead_pose: bool = false
var _speed: float = 0.0
var _last_position: Vector3
var _bike: Node3D
var _riding: bool = false
var _alive_texture: Texture2D
var _shown_face: Face = Face.CALM
var _jaw: ScareFace
var _head: MeshInstance3D


func _ready() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)
	_rig = MODEL.instantiate()
	_rig.rotation.y = HumanRig.MODEL_YAW
	_model.add_child(_rig)
	HumanRig.prepare(_rig)
	PsxMaterial.apply_to(_model)
	_alive_texture = _current_texture()
	_head = _rig.find_child(HEAD_MESH, true, false) as MeshInstance3D
	_jaw = ScareFace.of(_rig)
	_skeleton = _rig.find_child("Skeleton3D", true, false) as Skeleton3D
	_player = _rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _player != null:
		HumanRig.set_loops(_player)
		_add_panic_run()
		_set_own_loops()
		_player.animation_finished.connect(_on_clip_finished)
	_last_position = global_position
	play(&"idle")


## Plays a clip of the shared rig or one of his own. Refused (false) when there is no such clip, and while he is
## in the last pose or on a bike (the bike decides his clip).
func play(animation: StringName) -> bool:
	if _player == null or not _player.has_animation(animation):
		return false
	if _dead_pose or _riding:
		return false
	_start(animation)
	return true


## The wave and the look back, once; then he walks.
func walk_away() -> bool:
	return play(CLIP_WALK_AWAY)


## Keeps the hands talking for a while: on the bike `bike_ride_talk`, standing the `talk` clip.
func talk_for(seconds: float) -> void:
	talk_left = maxf(talk_left, seconds)
	if not _riding and not _dead_pose and not is_dead and (_clip == &"idle" or _clip == &""):
		_start(&"talk")


## The material variant of both meshes (`p5_body` and `p5_head`): alive (the usual atlas) or dead.
## The importer keeps only the usual material of the glb's KHR_materials_variants, so the dead atlas is put on as the base colour.
func set_variant(new_variant: StringName) -> void:
	variant = new_variant
	var texture: Texture2D = DEAD_TEXTURE if new_variant == VARIANT_DEAD else _alive_texture
	_shown_face = Face.CALM
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		_paint(node as MeshInstance3D, texture)


static func _paint(mesh: MeshInstance3D, texture: Texture2D) -> void:
	for surface: int in mesh.mesh.get_surface_count():
		var material: Material = mesh.get_active_material(surface)
		if material is ShaderMaterial:
			(material as ShaderMaterial).set_shader_parameter(&"albedo_tex", texture)
		elif material is StandardMaterial3D:
			(material as StandardMaterial3D).albedo_texture = texture


## The face that is shown: the wanted one, the frightened one while he runs for his life, his own when he is dead.
func shown_face() -> Face:
	if variant == VARIANT_DEAD:
		return Face.CALM
	return Face.AFRAID if face == Face.CALM and _clip == CLIP_PANIC else face


func _show_face(delta: float) -> void:
	var wanted: Face = shown_face()
	if wanted != _shown_face and _head != null and variant == VARIANT_ALIVE:
		_shown_face = wanted
		_paint(_head, FACES.get(wanted, _alive_texture))
	var open: float = _jaw.amount_of(ScareFace.MOUTH)
	if not is_equal_approx(open, JAWS[wanted]):
		_jaw.put(ScareFace.MOUTH, move_toward(open, JAWS[wanted], delta / JAW_SECONDS))


## The base colour texture on the first surface now (the usual atlas, before any variant is chosen).
func _current_texture() -> Texture2D:
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var material: Material = mesh.get_active_material(0)
		if material is ShaderMaterial:
			return (material as ShaderMaterial).get_shader_parameter(&"albedo_tex") as Texture2D
		if material is StandardMaterial3D:
			return (material as StandardMaterial3D).albedo_texture
	return null


## The final scene: back to the trunk at `trunk`, looking away from it along `away` (the horizontal direction),
## the dead material on both meshes, the still pose held.
func pose_dead_at_trunk(trunk: Vector3, away: Vector3) -> void:
	var flat: Vector3 = Vector3(away.x, 0.0, away.z).normalized()
	rotation.y = atan2(-flat.x, -flat.z)
	global_position = trunk - global_basis * TRUNK_OFFSET
	_dead_pose = true
	_riding = false
	_leave_bike()
	set_variant(VARIANT_DEAD)
	_start(CLIP_DEAD)


## The cutscene kills him: he stops and drops backwards onto the ground. (No dedicated fall clip yet; this turns the
## standing pose into a fall until one is animated.)
func die() -> void:
	if is_dead:
		return
	is_dead = true
	if _player != null:
		_player.stop()
	var fall: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_model, "rotation:x", -PI / 2.0, FALL_SECONDS)
	fall.parallel().tween_property(_model, "position:y", 0.12, FALL_SECONDS)
	fall.tween_callback(died.emit)


## The clip now playing (tests and the capture read it).
func current_clip() -> StringName:
	return _clip


func is_riding() -> bool:
	return _riding


func _process(delta: float) -> void:
	_show_face(delta)
	if _player == null or is_dead:
		return
	if delta > 0.0:
		var moved: float = (global_position - _last_position).length() / delta
		_speed = lerpf(_speed, minf(moved, 12.0), clampf(delta * 8.0, 0.0, 1.0))
	_last_position = global_position
	talk_left = maxf(talk_left - delta, 0.0)
	if _dead_pose:
		return
	var bike: Node3D = _find_bike()
	var on_bike: bool = bike != null and bike.visible
	if on_bike != _riding:
		_riding = on_bike
		if not on_bike:
			_leave_bike()
	if _riding:
		_ride(bike)
	else:
		if talk_left <= 0.0 and _clip == &"talk":
			_start(&"idle")
		if _clip == CLIP_PANIC:
			_player.speed_scale = clampf(_speed / PANIC_PACE, 0.8, 1.2)
		else:
			_player.speed_scale = HumanRig.pace(_clip, _speed) if _clip == &"walk" or _clip == &"run" else 1.0


## The bike is a sibling under the same mover; a model with no such sibling never rides.
func _find_bike() -> Node3D:
	if _bike != null and is_instance_valid(_bike):
		return _bike
	var parent: Node = get_parent()
	if parent == null:
		return null
	_bike = parent.get_node_or_null(NodePath(BIKE_NODE)) as Node3D
	if _bike != null:
		RideMarkers.add_bike(_bike)
	return _bike


func _ride(bike: Node3D) -> void:
	var clip: StringName = &"bike_idle"
	if talk_left > 0.0:
		clip = &"bike_ride_talk"
	elif _speed > MOVING:
		clip = &"bike_ride"
	if clip != _clip:
		_start(clip)
	_player.speed_scale = HumanRig.pace(&"bike_ride", _speed) if clip != &"bike_idle" else 1.0
	_seat(bike)


## Hips on the saddle, the same way the players' bodies are seated.
func _seat(bike: Node3D) -> void:
	var saddle: Node3D = RideMarkers.find(bike, RideMarkers.SADDLE)
	if saddle == null or _skeleton == null:
		return
	var seat_bone: int = _skeleton.find_bone(HumanRig.BIKE_SEAT_BONE)
	_rig.position = Vector3.ZERO
	var rest_world: Vector3 = _skeleton.to_global(_skeleton.get_bone_global_rest(seat_bone).origin)
	var target: Vector3 = saddle.global_position - Vector3.UP * HumanRig.SADDLE_SINK
	_rig.global_position += target - rest_world


func _leave_bike() -> void:
	if _rig != null:
		_rig.position = Vector3.ZERO
	if _player != null:
		_player.speed_scale = 1.0
	if _clip.begins_with("bike_"):
		_start(&"idle")


func _start(animation: StringName) -> void:
	_clip = animation
	_player.play(animation)


## `p5_walk_away` is one cycle, then the plain walk; the one-shots end where they are.
func _on_clip_finished(animation: StringName) -> void:
	if animation == CLIP_WALK_AWAY and not _dead_pose and not _riding and not is_dead:
		_start(&"walk")


func _add_panic_run() -> void:
	var source: Node = PANIC_FILE.instantiate()
	var from: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var clip: Animation = from.get_animation(from.get_animation_list()[0])
	clip.loop_mode = Animation.LOOP_LINEAR
	var library: AnimationLibrary = _player.get_animation_library(&"")
	if not library.has_animation(CLIP_PANIC):
		library.add_animation(CLIP_PANIC, clip)
	source.free()


## The loops of his own clips: the tree loop repeats, the walk-away is played once, the last pose is held.
func _set_own_loops() -> void:
	if _player.has_animation(CLIP_AT_TREE):
		_player.get_animation(CLIP_AT_TREE).loop_mode = Animation.LOOP_LINEAR
		_player.get_animation(CLIP_AT_TREE).length = minf(_player.get_animation(CLIP_AT_TREE).length, 7.0)
	if _player.has_animation(CLIP_WALK_AWAY):
		_player.get_animation(CLIP_WALK_AWAY).loop_mode = Animation.LOOP_NONE
		_player.get_animation(CLIP_WALK_AWAY).length = minf(_player.get_animation(CLIP_WALK_AWAY).length, WALK_AWAY_SECONDS)
	if _player.has_animation(CLIP_DEAD):
		_player.get_animation(CLIP_DEAD).loop_mode = Animation.LOOP_NONE

