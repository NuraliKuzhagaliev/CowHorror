class_name FarmFinaleShow
extends CowFarmerFight
## What the team sees from the stalled truck at the end of chapter 2, live and with everybody in their seats: the farmer
## runs up the track, the cow comes out of the corn, beats him down, lifts him and tears him apart; lightning, and she
## stands on two legs. If nobody drives off she comes for them, and every peer gets her in the face.
##
## The strongest beats of `CowFarmerBeats` at their own pace (`BEATS`); `clock` runs from -RUN_SECONDS (he sets out) over
## 0 (he is caught) on. Every peer plays it by its own clock from one start; `FarmFinale` keeps the same times.

## He runs so long before she has him.
const RUN_SECONDS: float = 6.5
## She comes apart with him, and the bolt that ends it.
const TORN: float = 3.7
const STRIKE: float = 4.3
## [this scene's clock, second of `CowFarmerBeats`].
const BEATS: Array = [[-0.9, 5.4], [0.5, 10.0], [1.5, 12.0], [2.1, 13.0], [2.7, 14.6], [TORN, 16.4]]
## The way the artist's stage lies here: she comes out of the corn north of the track, between him and the truck.
const TURN: float = -1.25
## Where he runs from (the stage's space is no help here): straight back towards the gate.
const RUNS_FROM: float = 37.0
const RUNS_UPRIGHT: float = 0.35
const HIS_LIGHT: float = 4.0
const HIS_LIGHT_REACH: float = 14.0
## Where she stands up: this share of the way from him to the truck.
const STANDS: float = 0.12
const CHUNKS: int = 14
const CHUNK_SECONDS: float = 6.0
const BLOOD: String = "event_farmer_blood"
## She rushes them for so long, then is in every face for so long.
const RUSH_SECONDS: float = 0.8
const FACE_SECONDS: float = 1.25
const FACE_AHEAD: Vector2 = Vector2(2.2, 0.95)
## Her last head above her feet and ahead of them (her last body's own metres).
const HEAD: Vector3 = Vector3(0.0, 2.5, -0.35)
const SCREAM_LIFTS: float = 0.3
const FOLDER: String = "res://assets/audio/sfx/"
const RUSH_SOUND: String = "res://assets/audio/map_v15/cow_thunder_chase.wav"
const FACE_SOUND: String = "res://assets/audio/sfx/cow/cow_roar_2.wav"

var storm: Storm
var farm: Node3D
var truck: Node3D
## Names of what has happened (tests read it).
var seen: Array[StringName] = []

var _from: Vector3 = Vector3.ZERO
var _light: OmniLight3D
var _chunks: Array[MeshInstance3D] = []
var _throws: PackedVector3Array = []
var _sounded: float = -INF
var _rush_at: float = -1.0
var _rush_from: Transform3D
var _scare_light: OmniLight3D


## `caught` is where he is when she gets him, `gate` where he comes from.
static func play(level: Node3D, caught: Vector3, gate: Vector3, since: float) -> FarmFinaleShow:
	var show: FarmFinaleShow = FarmFinaleShow.new()
	show.name = "FinaleShow"
	show.clock = since
	show.position = caught
	show.rotation.y = TURN
	var back: Vector3 = ((gate - caught) * Vector3(1.0, 0.0, 1.0)).normalized()
	show._from = caught + back * RUNS_FROM
	level.add_child(show)
	return show


func _ready() -> void:
	super._ready()
	_light = OmniLight3D.new()
	_light.name = "Lantern"
	_light.light_color = Color(1.0, 0.66, 0.3)
	_light.light_energy = HIS_LIGHT
	_light.omni_range = HIS_LIGHT_REACH
	add_child(_light)
	_show_cow(false)
	_fill.visible = false


func _process(delta: float) -> void:
	clock += delta
	if _rush_at >= 0.0:
		_rush(delta)
	elif clock < float(BEATS[0][0]):
		_pose_farmer(float(BEATS[0][1]), delta)
	else:
		if not seen.has(&"cow"):
			seen.append(&"cow")
			_show_cow(true)
		pose(second(clock), delta)
	if clock >= TORN and not seen.has(&"torn"):
		seen.append(&"torn")
		_tear_apart()
	if clock >= STRIKE and not seen.has(&"strike"):
		seen.append(&"strike")
		if storm != null:
			storm.strike(_cow.global_position + global_basis * Vector3(-2.0, 0.0, 2.5))
	_light.global_position = _lantern.global_position
	_fly(delta)


## The second of the long scene for this clock. With the bolt she is through her change at once.
static func second(at: float) -> float:
	if at >= STRIKE:
		return CowFarmerBeats.NEW_BODY - 0.05 + (at - STRIKE)
	for index: int in range(1, BEATS.size()):
		if at <= float(BEATS[index][0]):
			var before: Array = BEATS[index - 1]
			return remap(at, float(before[0]), float(BEATS[index][0]), float(before[1]), float(BEATS[index][1]))
	return float(BEATS[BEATS.size() - 1][1])


func _show_cow(shown: bool) -> void:
	_cow.visible = shown
	_moon.visible = shown
	_maw.visible = shown


# ---- him ------------------------------------------------------------------------------------------------------

func _pose_farmer(t: float, delta: float) -> void:
	if clock >= TORN:
		_farmer.visible = false
		return
	if clock >= 0.0:
		super._pose_farmer(t, delta)
		return
	var goal: Vector3 = to_global(CowFarmerBeats.farmer_ground(0.0))
	var at: Vector3 = _on_ground(_from.lerp(goal, clampf(1.0 + clock / RUN_SECONDS, 0.0, 1.0)))
	_farmer.global_position = at
	var way: Vector3 = goal - _from
	_farmer.global_rotation.y = atan2(-way.x, -way.z)
	_last_feet = at
	rig.upright = RUNS_UPRIGHT
	rig.look_at = truck.global_position + Vector3.UP if is_instance_valid(truck) else Vector3.INF
	rig.drive(delta, _from.distance_to(goal) / RUN_SECONDS, INF)


func _on_ground(at: Vector3) -> Vector3:
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at + Vector3.DOWN * 3.0, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(down)
	return hit["position"] as Vector3 if not hit.is_empty() else at


## What is left of him flies: blood on the track, and lumps of him that stay where they land.
func _tear_apart() -> void:
	var at: Vector3 = _farmer.global_position + Vector3.UP * 1.6
	var ground: float = global_position.y
	for wave: int in 3:
		KillVfx.splash(self, at, Vector3.UP + global_basis * Vector3(wave - 1.0, 0.0, 0.4), 31 + wave, 60, 9.0, ground)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 15
	for index: int in CHUNKS:
		var chunk: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(rng.randf_range(0.12, 0.3), rng.randf_range(0.1, 0.2), rng.randf_range(0.25, 0.75))
		var flesh: StandardMaterial3D = StandardMaterial3D.new()
		flesh.albedo_color = KillVfx.COLORS[index % KillVfx.COLORS.size()].lerp(Color(0.3, 0.2, 0.13), 0.6 if index % 3 == 0 else 0.0)
		flesh.roughness = 0.5
		box.material = flesh
		chunk.mesh = box
		chunk.top_level = true
		add_child(chunk)
		chunk.global_position = at + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-1.0, 1.0), rng.randf_range(-0.4, 0.4))
		_chunks.append(chunk)
		_throws.append(Vector3(rng.randf_range(-6.0, 6.0), rng.randf_range(2.0, 8.0), rng.randf_range(-6.0, 6.0)))
	_mark_blood(true)
	_sound(FOLDER + "cow/cow_kill_hit_2.wav", at, 8.0, 0.7)
	_sound(FOLDER + "farmer/neck_snap.ogg", at, 8.0, 0.7)


func _fly(delta: float) -> void:
	if _chunks.is_empty() or clock > TORN + CHUNK_SECONDS:
		return
	for index: int in _chunks.size():
		var chunk: MeshInstance3D = _chunks[index]
		if _throws[index] == Vector3.ZERO:
			continue
		_throws[index] += Vector3.DOWN * KillVfx.GRAVITY * delta
		chunk.global_position += _throws[index] * delta
		chunk.rotate_x(5.0 * delta)
		chunk.rotate_y(3.0 * delta)
		if chunk.global_position.y <= global_position.y + 0.08:
			chunk.global_position.y = global_position.y + 0.08
			_throws[index] = Vector3.ZERO


func _mark_blood(shown: bool) -> void:
	if not is_instance_valid(farm):
		return
	for mark: Node in farm.find_children(BLOOD, "MeshInstance3D", true, false):
		(mark as MeshInstance3D).visible = shown


func _exit_tree() -> void:
	_mark_blood(false)


# ---- her ------------------------------------------------------------------------------------------------------

func _pose_cow(t: float) -> void:
	super._pose_cow(t)
	_play_sounds(t)
	if clock < STRIKE or not is_instance_valid(truck):
		return
	# On two legs over his lantern in the middle of the track, and she looks at them.
	_cow.global_position = _on_ground(global_position.lerp(truck.global_position, STANDS))
	var to: Vector3 = truck.global_position - _cow.global_position
	_cow.global_rotation.y = atan2(-to.x, -to.z)


## The sounds of the long scene that belong to the beats played here.
func _play_sounds(t: float) -> void:
	for cue: Array in CowFarmerBeats.SOUNDS:
		var at: float = float(cue[0])
		if at <= t and at > _sounded and at >= float(BEATS[0][1]) and at <= CowFarmerBeats.NEW_BODY + 0.1:
			if at > float(BEATS[BEATS.size() - 1][1]) and at < CowFarmerBeats.NEW_BODY:
				continue
			var where: Vector3 = _farmer.global_position if StringName(cue[2]) in [&"farmer", &"lantern"] else _cow.global_position
			_sound(String(cue[1]), where + Vector3.UP * 3.0, float(cue[3]) + 3.0, float(cue[4]))
	_sounded = t


func _sound(path: String, at: Vector3, level: float, pitch: float) -> void:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = load(path) as AudioStream
	speaker.volume_db = level
	speaker.pitch_scale = pitch
	speaker.max_distance = 110.0
	speaker.unit_size = 9.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.global_position = at
	speaker.play()


## Every peer: nobody has driven off, she comes.
func rush() -> void:
	if _rush_at >= 0.0:
		return
	_rush_at = 0.0
	_rush_from = _cow.global_transform
	_sound(RUSH_SOUND, _cow.global_position, 8.0, 1.0)


func _rush(delta: float) -> void:
	_rush_at += delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(truck):
		return
	if _rush_at < RUSH_SECONDS:
		var share: float = _rush_at / RUSH_SECONDS
		var from: Vector3 = _rush_from.origin
		var to: Vector3 = camera.global_position
		var at: Vector3 = _on_ground(from.lerp(to, share * share * 0.85))
		_cow.global_position = at
		_cow.global_rotation = Vector3(0.0, atan2(at.x - to.x, at.z - to.z), 0.0)
		return
	if not seen.has(&"face"):
		seen.append(&"face")
		_begin_face()
	# In front of the eyes of this peer, wherever they look; she jerks nearer.
	var held: float = clampf((_rush_at - RUSH_SECONDS) / FACE_SECONDS, 0.0, 1.0)
	var view: Transform3D = camera.global_transform
	var near: float = lerpf(FACE_AHEAD.x, FACE_AHEAD.y, 1.0 - pow(1.0 - minf(held * 3.0, 1.0), 3.0))
	var ahead: Vector3 = -view.basis.z
	var yaw: float = atan2(ahead.x, ahead.z)
	var shiver: Vector3 = Vector3(sin(clock * 61.0), sin(clock * 47.0), 0.0) * 0.035
	_cow.global_rotation = Vector3(0.0, yaw, shiver.x * 2.0)
	# The scream throws her head up: she sinks by as much.
	var raised: Vector3 = Vector3.UP * SCREAM_LIFTS * minf(held * 2.5, 1.0)
	var head: Vector3 = _cow.global_basis * ((HEAD + raised) * CowFarmerBeats.S4_SCALE)
	_cow.global_position = view.origin + ahead * near + shiver - head
	_scare_light.global_position = view.origin + ahead * 0.15 + Vector3.UP * 0.25


func _begin_face() -> void:
	_scare_light = OmniLight3D.new()
	_scare_light.light_color = Color(1.0, 0.75, 0.7)
	_scare_light.light_energy = 1.4
	_scare_light.omni_range = 4.0
	add_child(_scare_light)
	form.cue(ZorkaClips.Intent.SCREAM)
	var roar: AudioStreamPlayer = AudioStreamPlayer.new()
	roar.stream = load(FACE_SOUND) as AudioStream
	roar.volume_db = 6.0
	roar.bus = Settings.BUS_SFX
	add_child(roar)
	roar.play()
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			(node as Player).shake(1.0)
