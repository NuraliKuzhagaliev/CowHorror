class_name Farmer
extends Zorka
## Grigory Kremen, the farmer (docs/GDD.md section 7.2): 2.5 m of bare grey hulk. He reuses the
## cow's brain (sight, noise, chase, hiding checks) but is slow, lunges instead of charging,
## opens doors, breaks locked ones, and hums an old farm song while he walks.

const FARMER_MODEL: PackedScene = preload("res://assets/models/farmer/char_farmer.glb")
## The model is 2.18 m to the top of the hat and used as it is (1 unit = 1 m).
const MODEL_SCALE: float = 1.0
## The model faces +Z; monsters face -Z.
const MODEL_YAW: float = PI
## The box of his body: width, depth and the standing height (the height follows the pose, see FarmerRig).
const BODY_WIDTH: float = 0.9
## A ceiling closer than his standing height above the floor makes him stoop too.
const CEILING_PROBE_AHEAD: float = 0.9
## docs/GDD.md section 9.3: walk 1.6, stalk 2.6, hurry 3.6, lunge 6 m/s for 0.6 s within 3 m.
const WALK: float = 1.6
const STALK: float = 2.6
const HURRY: float = 3.6
const LUNGE_MIN_RANGE: float = 1.0
const LUNGE_MAX_RANGE: float = 3.0
const LUNGE_SPEED: float = 6.0
const LUNGE_SECONDS: float = 0.6
const RECOVER: float = 1.0
const GRAB_RANGE: float = 2.0
## 110 degree cone, 14 m in the dark, 30 m if the player is lit; he remembers a sighting for 60 s.
const SIGHT_HALF: float = deg_to_rad(55.0)
const SIGHT_DARK_RANGE: float = 14.0
const SIGHT_LIT_RANGE: float = 30.0
const MEMORY_SECONDS: float = 60.0
## Only loud events reach him: sprinting (14 m), slammed doors, glass, bangs, shouting.
const LOUDEST_IGNORED: float = 9.0
## The sight meter fills twice as fast within 5 m and half as fast at the edge of his range.
const CLOSE_SIGHT: float = 5.0
## How far ahead he reaches for a door (metres).
const DOOR_REACH: float = 1.8
## Breaking a locked door takes this long, standing still and loud: a bang every second.
## A door this much higher or lower is on another floor.
const DOOR_FLOOR: float = 1.6
const BREAK_SECONDS: float = 4.0
const BREAK_NOISE_EVERY: float = 1.0
const BREAK_NOISE_RADIUS: float = 15.0
## A locked door counts as "on his path" when it lies within this many metres of the line to his goal.
const PATH_DOOR_WIDTH: float = 1.5
## Stooping through a doorway slows him for this long.
const DUCK_SECONDS: float = 1.0
## Through a normal door he stoops and moves at this speed (metres per second).
const DUCK_SPEED: float = 0.8
const HUM_EVERY: float = 7.0
## After a flare he covers his eyes for 3 s (the stun), then hurries for 10 s (docs/GDD.md 9.3).
const HURRY_SECONDS: float = 10.0
## Of the cow's flare stun, how much works on him.
const FLARE_STUN_SHARE: float = 0.6
const SOUND_FILES: Dictionary[String, String] = {
	"bell": "res://assets/audio/sfx/farmer_hum.wav",
	"bellow": "res://assets/audio/sfx/cow_bellow.wav",
	"breath": "res://assets/audio/sfx/cow_breath.wav",
}

var doors_broken: int = 0
## Seconds between two of his hums.
var hum_every: float = HUM_EVERY

var _hurry_until: float = 0.0
## The flare (instance id) he last went to look at.
var _drawn_by: int = 0

var _breaking: Door
## The bang of the door he throws open himself is no reason to go and look.
var _own_noise: bool = false
var _break_left: float = 0.0
var _break_noise_in: float = 0.0
var _ducking: float = 0.0
var _hum_clock: float = 0.0
var _rig: FarmerRig
var _body_box: BoxShape3D
var _last_position: Vector3 = Vector3.ZERO
var _ground_speed: float = 0.0


func _ready() -> void:
	walk_speed = WALK
	trot_speed = STALK
	chase_speed = HURRY
	charge_seconds = LUNGE_SECONDS
	recover_seconds = RECOVER
	attack_range = GRAB_RANGE
	sight_half_angle = SIGHT_HALF
	sight_dark = SIGHT_DARK_RANGE
	sight_lit = SIGHT_LIT_RANGE
	lose_seconds = MEMORY_SECONDS
	min_noise_radius = LOUDEST_IGNORED
	charge_min_range = LUNGE_MIN_RANGE
	charge_max_range = LUNGE_MAX_RANGE
	charge_speed = LUNGE_SPEED
	super._ready()
	_agent.radius = 0.5
	_agent.height = 2.6


func is_farmer() -> bool:
	return true


## A burning hand flare draws him (GDD 9.3 [SHOULD]): when he is not hunting he goes to look at its light,
## once per flare, and only inside his draw range.
func _flare_drawn(flare: WorldItem) -> bool:
	if is_hunting() or state in [State.STUNNED, State.FLEE, State.CHECK_SPOT]:
		return true
	var id: int = flare.get_instance_id()
	if _drawn_by != id and _flat_distance(flare.global_position) <= HandFlares.FARMER_DRAW_RANGE:
		_drawn_by = id
		_goal = flare.global_position
		_enter(State.INVESTIGATE, INVESTIGATE_SECONDS)
	return true


## After 2 escapes in the zone he checks one spot per search on a weak cue, 3 times a chapter.
func _may_use_weak_cue(spot: HideSpot) -> bool:
	if _weak_check_used or MonsterDirector.current == null or not HidingRules.reachable_by(spot.kind, true):
		return false
	var tracker: EscalationTracker = MonsterDirector.current.escalation
	return tracker.can_weak_check(tracker.zone_of(get_tree(), spot.global_position))


func _commit_weak_check() -> void:
	if MonsterDirector.current != null:
		MonsterDirector.current.escalation.commit_weak_check()


## His own column of the difficulty table, quicker the closer the player is.
func sight_fill_seconds() -> float:
	return difficulty.farmer_sight_seconds


## Twice as fast within 5 m, half as fast at the edge of his range, in between a straight slope.
func sight_rate(distance: float) -> float:
	if distance <= CLOSE_SIGHT:
		return 2.0
	return lerpf(1.0, 0.5, clampf((distance - CLOSE_SIGHT) / (SIGHT_DARK_RANGE - CLOSE_SIGHT), 0.0, 1.0))


## He shrugs a flare off sooner than the cow does.
func on_stunned(seconds: float) -> void:
	super.on_stunned(seconds * FLARE_STUN_SHARE)


func _physics_process(delta: float) -> void:
	_ducking = maxf(_ducking - delta, 0.0)
	_update_rig(delta)
	if multiplayer.is_server() and state != State.BACKSTAGE:
		if _breaking != null:
			_continue_break(delta)
		else:
			_handle_doors()
	elif _breaking != null:
		_breaking = null
	super._physics_process(delta)


## Eyes uncovered, he hurries for 10 s to the place he was heading for, and is immune to flares
## through the hurry and the 30 s after it.
func _after_stun() -> void:
	_hurry_until = _clock + HURRY_SECONDS
	_immune_until = _hurry_until + IMMUNE_SECONDS
	_goal = _last_known if _last_known != Vector3.ZERO else _goal
	_enter(State.INVESTIGATE, HURRY_SECONDS)


## The brain asks to walk; a door being broken holds him still, a low doorway slows him.
func _walk_to(goal: Vector3, speed: float, delta: float) -> void:
	if _breaking != null:
		return
	var pace: float = maxf(speed, HURRY) if _clock < _hurry_until else speed
	var stooping: bool = _ducking > 0.0 or (_rig != null and _rig.is_leaning())
	super._walk_to(goal, minf(pace, DUCK_SPEED) if stooping else pace, delta)


## Opens the closed door he is walking into. A locked one he breaks only if the level allows it
## (`breakable_by_monsters`, not puzzle doors) and it is on the way to his goal: he stands there
## for 4 s making a bang every second, then it gives way.
func _handle_doors() -> void:
	var forward: Vector3 = -global_basis.z
	for node: Node in get_tree().get_nodes_in_group(Door.GROUP):
		var door: Door = node as Door
		if door == null or door.is_wide():
			continue
		var offset: Vector3 = door.global_position - global_position
		if absf(offset.y) > DOOR_FLOOR:
			continue
		offset.y = 0.0
		if offset.length() > DOOR_REACH or offset.normalized().dot(forward) < 0.2:
			continue
		if not door.is_locked:
			_own_noise = true
			var opened: bool = door.monster_open(global_position, true, _opens_by_hand())
			_own_noise = false
			if opened:
				_ducking = DUCK_SECONDS
			return
		if door.breakable_by_monsters and is_on_path_to_goal(door.global_position):
			_breaking = door
			_break_left = BREAK_SECONDS
			_break_noise_in = 0.0
			return


## Whether he takes the handle now; else he throws the door open.
func _opens_by_hand() -> bool:
	return false


## Whether a point lies on the way to the place he is heading for (his goal, or where he last saw somebody).
func is_on_path_to_goal(point: Vector3) -> bool:
	var goal: Vector3 = _last_known if is_hunting() else _goal
	var line: Vector2 = Vector2(goal.x - global_position.x, goal.z - global_position.z)
	var to_point: Vector2 = Vector2(point.x - global_position.x, point.z - global_position.z)
	if line.length() < 0.5:
		return false
	var along: float = to_point.dot(line.normalized())
	if along < 0.0 or along > line.length() + PATH_DOOR_WIDTH:
		return false
	return absf(to_point.cross(line.normalized())) <= PATH_DOOR_WIDTH


## Busy with a door he ignores noise (most of it is his own banging).
func _on_noise(at: Vector3, radius: float, kind: int, source_peer: int) -> void:
	if _breaking != null or _own_noise:
		return
	super._on_noise(at, radius, kind, source_peer)


func _continue_break(delta: float) -> void:
	if not is_instance_valid(_breaking) or not _breaking.is_locked or _breaking.is_open or is_hunting_elsewhere():
		_breaking = null
		return
	_break_noise_in -= delta
	if _break_noise_in <= 0.0:
		_break_noise_in = BREAK_NOISE_EVERY
		NoiseSystem.report(_breaking.global_position, BREAK_NOISE_RADIUS, NoiseSystem.Kind.DOOR)
	_break_left -= delta
	if _break_left <= 0.0:
		var door: Door = _breaking
		_breaking = null
		if door.monster_open(global_position, true):
			doors_broken += 1
			_ducking = DUCK_SECONDS


## He gives up on the door if the door is no longer where he is going (he was stunned or sent away).
func is_hunting_elsewhere() -> bool:
	return state in [State.STUNNED, State.FLEE]


## His voice: the hum while he walks about unaware, a roar before a lunge, heavy breathing hunting.
func _update_audio(delta: float) -> void:
	if state != _audio_state:
		_audio_state = state
		if state in [State.ALERT, State.WINDUP]:
			_play("bellow", 0.6)
	if state == State.BACKSTAGE:
		return
	_hum_clock -= delta
	if state in [State.PATROL, State.INVESTIGATE, State.SEARCH] and _hum_clock <= 0.0:
		_hum_clock = hum_every
		_play("bell")
	_breath_clock -= delta
	if is_hunting() and _breath_clock <= 0.0:
		_breath_clock = BREATH_EVERY
		_play("breath", 0.7)


## He keeps his own hum, bellow and breath (the cow's generated takes are hers).
func _voice_take(_sound: String) -> AudioStream:
	return null


func _make_player(sound: String) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = super._make_player(sound)
	player.stream = load(SOUND_FILES[sound]) as AudioStream
	return player


func _build_body() -> void:
	_body_shape = CollisionShape3D.new()
	_body_box = BoxShape3D.new()
	_body_box.size = Vector3(BODY_WIDTH, FarmerRig.STAND_HEIGHT, BODY_WIDTH)
	_body_shape.shape = _body_box
	_body_shape.position.y = FarmerRig.STAND_HEIGHT / 2.0
	add_child(_body_shape)
	var model: Node3D = PsxMaterial.spawn(FARMER_MODEL, MODEL_SCALE)
	model.rotation.y = MODEL_YAW
	add_child(model)
	_rig = FarmerRig.new()
	add_child(_rig)
	_rig.setup(model)
	if OS.is_debug_build():
		_label = Label3D.new()
		_label.position = Vector3(0.0, 3.0, 0.0)
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.font_size = 48
		add_child(_label)


## Every peer: the clip follows his real ground speed and a doorway or a low ceiling ahead; on the
## host the collision box takes the height of the pose, so he fits the frame only while he stoops.
func _update_rig(delta: float) -> void:
	if _rig == null or delta <= 0.0:
		return
	var flat: Vector3 = Vector3(global_position.x - _last_position.x, 0.0, global_position.z - _last_position.z)
	_last_position = global_position
	_ground_speed = lerpf(_ground_speed, flat.length() / delta, clampf(delta * 8.0, 0.0, 1.0))
	_rig.update(_ground_speed, _must_stoop())
	if multiplayer.is_server():
		var height: float = _rig.body_height(global_position.y)
		if absf(height - _body_box.size.y) > 0.02:
			_body_box.size.y = height
			_body_shape.position.y = height / 2.0


## A doorway straight ahead, or a ceiling lower than he stands.
func _must_stoop() -> bool:
	var points: Array[Vector3] = []
	for node: Node in get_tree().get_nodes_in_group(Door.GROUP):
		points.append((node as Node3D).global_position)
	if FarmerRig.door_ahead(global_position, -global_basis.z, points):
		return true
	return _ceiling_below(FarmerRig.STAND_HEIGHT)


## Whether something solid hangs lower than `height` above the floor just ahead of him.
func _ceiling_below(height: float) -> bool:
	if not is_inside_tree():
		return false
	var start: Vector3 = global_position + Vector3.UP * 0.3 - global_basis.z * CEILING_PROBE_AHEAD
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, start + Vector3.UP * (height - 0.25), 1)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
