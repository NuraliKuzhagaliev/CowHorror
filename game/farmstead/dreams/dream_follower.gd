class_name DreamFollower
extends Node3D
## Since the friends are gone somebody stands behind the sleeper, a step away, to the end of the dream. However fast one
## turns, he is behind already: one hears him hurry round, his steps, his breath, a crack of his neck. He is never seen, but
## for his shadow, when a lamp is behind them both, and at the very end (`come_round`): then he stands before the face.

## The end: he has them.
signal caught

const BEHIND: float = 0.98
## He comes so long after the friends are gone, running up from so far.
const COMES_AFTER: float = 2.6
const COMES_FROM: float = 7.0
const RUN_UP: float = 6.5
## How fast he follows a turn (per second), and how far apart his steps are when he hurries round and when he walks.
const TURNS: float = 20.0
const HURRY_STEP: float = 0.17
const WALK_STEP: float = 0.62
## He stops a little later than the sleeper.
const LAGS: float = 3.6
const CATCHES_UP: float = 7.0
const NO_SHADOW_FROM: float = 8.5
const BREATH_DB: Vector2 = Vector2(-13.0, -1.0)
const HUSHED_DB: float = -30.0
## The end: round them in so long, then his face in theirs, and so long until it is over.
const ROUND_IN: float = 0.42
const LUNGE_IN: float = 0.16
const OVER_AFTER: float = 1.45
const SCREAM_DB: float = -8.0
const SOUNDS: String = "res://assets/audio/dream/dream_%s.wav"

## How bad the scale stands (0..1): the worse, the louder he breathes. And 1 while a right mark has hushed everything.
var dread: float = 0.0
var hush: float = 0.0
var creature: DreamCreature

var _world: DreamWorld
var _comes_in: float = -1.0
var _yaw: float = 0.0
var _far: float = BEHIND
var _last: Vector3 = Vector3.INF
var _last_look: float = 0.0
## Way round them, and way after them, that no step has been heard for yet.
var _round: float = 0.0
var _trail: float = 0.0
var _late: float = 0.0
var _still_for: float = 0.0
var _patter: float = 0.0
var _step_in: float = 0.0
var _crack_in: float = 9.0
var _whisper_in: float = 20.0
var _end: float = -1.0
var _shadow_lamp: OmniLight3D
var _face_light: OmniLight3D
var _breath: AudioStreamPlayer3D
var _feet: AudioStreamPlayer3D


static func create(world: DreamWorld) -> DreamFollower:
	var follower: DreamFollower = DreamFollower.new()
	follower.name = "Follower"
	follower._world = world
	return follower


## The friends are gone.
func come() -> void:
	_comes_in = COMES_AFTER


func is_there() -> bool:
	return creature != null


func _arrive() -> void:
	creature = DreamCreature.new()
	add_child(creature)
	_show_as(GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	_yaw = _world.walker.rotation.y
	_last_look = _yaw
	_far = COMES_FROM
	_patter = 1.3
	_feet = _speaker("step_1", 3.0, 24.0)
	_breath = _speaker("breath", 1.2, 20.0)
	_breath.volume_db = BREATH_DB.x
	_breath.finished.connect(_breath.play)
	_breath.play()


func _speaker(sound: String, unit_size: float, reach: float) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = load(SOUNDS % sound) as AudioStream
	speaker.unit_size = unit_size
	speaker.max_distance = reach
	speaker.bus = AudioMix.SFX
	add_child(speaker)
	return speaker


func _show_as(shadow: GeometryInstance3D.ShadowCastingSetting) -> void:
	for mesh: Node in creature.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).cast_shadow = shadow


func _physics_process(delta: float) -> void:
	if _world.walker == null:
		return
	if creature == null:
		if _comes_in > 0.0:
			_comes_in -= delta
			if _comes_in <= 0.0:
				_arrive()
		return
	var feet: Vector3 = _world.walker.position
	# The world has shifted under them, or they were put somewhere.
	if not _last.is_finite() or _last.distance_to(feet) > 3.0:
		_last = feet
	var went: float = DreamWay.flat(feet - _last).length()
	_last = feet
	if _end >= 0.0:
		_go_round(delta, feet)
		return
	_follow(delta, feet, went)
	_step(delta)
	_be_heard(delta)
	_cast_shadow(_lamp_behind(feet))


func _follow(delta: float, feet: Vector3, went: float) -> void:
	var look: float = _world.walker.rotation.y
	var turn: float = angle_difference(_yaw, look) * (1.0 - exp(-delta * TURNS))
	_yaw += turn
	_round += absf(turn) * _far
	_trail += went
	_still_for = _still_for + delta if went < 0.002 and absf(turn) < 0.02 else 0.0
	_late = move_toward(_late, _trail, delta * (LAGS if _still_for < 0.05 else CATCHES_UP))
	_far = move_toward(_far, BEHIND, delta * RUN_UP)
	var back: Vector3 = Vector3(sin(_yaw), 0.0, cos(_yaw))
	creature.position = DreamWay.flat(feet + back * _room_behind(feet, back, _far)) + Vector3.UP * feet.y
	creature.rotation.y = _yaw


## Not inside a wall: he presses himself against it.
func _room_behind(feet: Vector3, back: Vector3, far: float) -> float:
	var from: Vector3 = _world.to_global(feet + Vector3.UP)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + back * (far + 0.3), DreamWorld.SOLID))
	return far if hit.is_empty() else maxf(0.42, from.distance_to(hit["position"]) - 0.3)


func _step(delta: float) -> void:
	_step_in -= delta
	_patter -= delta
	if _still_for > 4.0 and randf() < delta * 0.12:
		# They have stood too long: he shifts from foot to foot.
		_patter = randf_range(0.35, 0.8)
		_still_for = 0.0
	if _step_in > 0.0:
		return
	if _round > HURRY_STEP:
		_round = fmod(_round, HURRY_STEP)
		_tread(randf_range(0.95, 1.35), -4.0, randf_range(0.045, 0.07))
	elif _patter > 0.0:
		_tread(randf_range(1.0, 1.3), -7.0, randf_range(0.07, 0.11))
	elif _late > WALK_STEP:
		_late -= WALK_STEP
		_trail -= WALK_STEP
		_tread(randf_range(0.8, 1.0), -11.0, 0.12)


func _tread(pitch: float, volume_db: float, rest: float) -> void:
	_step_in = rest
	creature.walk(0.3)
	_feet.position = creature.position
	_feet.stream = load(SOUNDS % ("step_%d" % randi_range(1, 5))) as AudioStream
	_feet.pitch_scale = pitch
	_feet.volume_db = volume_db + HUSHED_DB * hush
	_feet.play()


func _be_heard(delta: float) -> void:
	_breath.position = creature.position + Vector3.UP * 1.7
	_breath.volume_db = move_toward(_breath.volume_db, lerpf(BREATH_DB.x, BREATH_DB.y, dread) + HUSHED_DB * hush, delta * 22.0)
	_breath.pitch_scale = lerpf(0.92, 1.18, dread)
	_crack_in -= delta * (1.0 + dread)
	if _crack_in <= 0.0:
		_crack_in = randf_range(9.0, 19.0)
		_once("crack_%d" % randi_range(1, 3), creature.position + Vector3.UP * 1.7, -5.0)
	_whisper_in -= delta
	if _whisper_in <= 0.0:
		_whisper_in = randf_range(24.0, 45.0)
		_once("whisper_%d" % randi_range(1, 2), creature.position + Vector3.UP * 1.6, -8.0)


func _once(sound: String, at: Vector3, volume_db: float) -> void:
	var speaker: AudioStreamPlayer3D = _speaker(sound, 3.0, 24.0)
	speaker.position = at
	speaker.volume_db = volume_db
	speaker.finished.connect(speaker.queue_free)
	speaker.play()


## A lamp behind them both throws his shadow before the sleeper's feet. Only this one lamp casts shadows, and only he does.
func _lamp_behind(feet: Vector3) -> OmniLight3D:
	var best: OmniLight3D = null
	var nearest: float = NO_SHADOW_FROM
	var back: Vector3 = _world.walker.basis.z
	for lamp: OmniLight3D in _world.scenery.lamps:
		if not is_instance_valid(lamp) or not lamp.is_visible_in_tree() or lamp.light_energy < 0.2:
			continue
		var to: Vector3 = _world.to_local(lamp.global_position) - feet
		if to.length() < minf(nearest, lamp.omni_range) and to.dot(back) > 1.2:
			nearest = to.length()
			best = lamp
	return best


func _cast_shadow(lamp: OmniLight3D) -> void:
	if lamp == _shadow_lamp:
		return
	if is_instance_valid(_shadow_lamp):
		_shadow_lamp.shadow_enabled = false
	_shadow_lamp = lamp
	if lamp != null:
		lamp.shadow_enabled = true
		lamp.shadow_bias = 0.04


## The scale is down: he comes round them, and that is the end.
func come_round() -> void:
	if _end >= 0.0:
		return
	if creature == null:
		_arrive()
	_end = 0.0
	_yaw = _world.walker.rotation.y
	_show_as(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_once("rush", creature.position + Vector3.UP, -6.0)


## The dream goes on after all: he is behind them again.
func go_back() -> void:
	if _end < 0.0:
		return
	_end = -1.0
	creature.jaw = 0.0
	creature.reach = 0.0
	if _face_light != null:
		_face_light.queue_free()
		_face_light = null
	_show_as(GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)


func _go_round(delta: float, feet: Vector3) -> void:
	var before: float = _end
	_end += delta
	var look: float = _world.walker.rotation.y
	# From behind them (0) round to before their face (half a turn).
	var angle: float = look + PI * smoothstep(0.0, 1.0, minf(_end / ROUND_IN, 1.0))
	var out: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
	var lunge: float = smoothstep(ROUND_IN, ROUND_IN + LUNGE_IN, _end)
	var far: float = lerpf(1.9, 1.12 - 0.08 * absf(sin(_end * 23.0)), lunge)
	far = maxf(minf(far, _room_behind(feet, out, far)), 1.0 * lunge)
	creature.position = feet + out * far
	creature.rotation.y = angle
	creature.jaw = lunge * (0.85 + 0.15 * sin(_end * 60.0))
	creature.reach = lunge * 0.9
	if _end < ROUND_IN:
		creature.walk(delta * 7.0)
	elif lunge > 0.0:
		# His face to theirs, whatever their height.
		creature.position.y += (_world.walker.camera.global_position.y - creature.face().y) * lunge
	if before < ROUND_IN and _end >= ROUND_IN:
		_scream(out)
	if before < OVER_AFTER and _end >= OVER_AFTER:
		caught.emit()


func _scream(out: Vector3) -> void:
	_once("scream", creature.position + Vector3.UP * 1.6, SCREAM_DB)
	_breath.stop()
	_world.walker.shake(1.0)
	_face_light = OmniLight3D.new()
	# Weak, pale and from the side, with a shadow: dirty bone, and half the skull in the dark. The red is the sky's.
	_face_light.light_color = Color(0.8, 0.78, 0.72)
	_face_light.light_energy = 0.5
	_face_light.omni_range = 2.0
	_face_light.shadow_enabled = true
	_face_light.light_cull_mask = DreamBuilder.LAYER
	_face_light.layers = DreamBuilder.LAYER
	creature.add_child(_face_light)
	_face_light.position = Vector3(-0.5, 1.7, -1.15)
	_world.walker.rotation.y = atan2(-out.x, -out.z)
