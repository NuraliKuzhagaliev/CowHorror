class_name Asel
extends Node3D
## Asel, tag 0406, as every peer sees her (docs/SCARES.md): she goes on her hands and knees, she flees, she hides, and she has
## never laid a hand on anybody to hurt them. She is a picture that walks along fixed ways: no body, no mind, no navigation. In her
## own space -Z is ahead and Y is away from what she crawls on, a floor or a wall.

## She has come to the end of a way.
signal arrived

const MODEL: PackedScene = preload("res://assets/models/characters/asel/char_asel.glb")
## Metres a second that the clip was made for.
const CLIP_PACE: Dictionary[StringName, float] = {&"asel_scuttle": 3.0, &"asel_crawl": 0.44}
## From the joint of her head to the middle of her face (the bone's own space).
const FACE: Vector3 = Vector3(0.0, 0.085, 0.09)
## From the chin to the crown.
const FACE_HIGH: float = 0.25
## She turns into a new direction in about so long (seconds), and onto a wall.
const TURNS: float = 0.07
## A crawl is heard as one take of the table, from the beginning of the way.
const CRAWL_DB: float = 2.0
## After the scream she breathes: so loud, heard so far.
const BREATH_REACH: float = 7.0

var face: ScareFace
var is_running: bool = false

var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _head: int = -1
var _breath: AudioStreamPlayer3D
var _speaker: AudioStreamPlayer3D
var _way: Array[Transform3D] = []
var _pace: float = 0.0
var _leg: int = 0
var _done: float = 0.0


static func make() -> Asel:
	var made: Asel = Asel.new()
	made.name = "Asel"
	made._build()
	return made


func _build() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var model: Node3D = MODEL.instantiate() as Node3D
	model.rotation.y = PI
	one_sided(model)
	PsxMaterial.apply_to(model)
	add_child(model)
	face = ScareFace.of(model)
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_head = _skeleton.find_bone("head")
	_breath = _make_speaker("Breath", BREATH_REACH)
	_breath.stream = FarmScareSounds.loop("asel_breath")
	_speaker = _make_speaker("Crawl", 24.0)
	visible = false


## The models of the scares are painted on one side only; their files say otherwise, and such paint does not become the game's.
static func one_sided(model: Node) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var paint: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if paint != null:
				paint.cull_mode = BaseMaterial3D.CULL_BACK


func _make_speaker(called: String, reach: float) -> AudioStreamPlayer3D:
	var made: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	made.name = called
	made.unit_size = 3.0
	made.max_distance = reach
	made.bus = AudioMix.SCARE
	made.position = Vector3(0.0, 0.4, 0.0)
	add_child(made)
	return made


# ---- what she does ---------------------------------------------------------------------------------------------------

## She is here now, on this ground, doing this.
func appear(at: Transform3D, clip: StringName, from: float = 0.0) -> void:
	global_transform = at.orthonormalized()
	is_running = false
	visible = true
	play(clip, 1.0, 0.0)
	_anim.seek(from, true)


func vanish() -> void:
	visible = false
	is_running = false
	_anim.stop()
	hush()


func play(clip: StringName, speed: float = 1.0, blend: float = 0.08) -> void:
	_anim.play(clip, blend, speed)


func clip_length(clip: StringName) -> float:
	return _anim.get_animation(clip).length


func stands(clip: StringName) -> bool:
	return _anim.current_animation == clip or _anim.assigned_animation == clip


## Along these points, the Y axis of each of them away from the ground there, at so many metres a second.
func run(points: Array[Transform3D], pace: float, clip: StringName = &"asel_scuttle", sound: String = "asel_crawl_wood", volume_db: float = CRAWL_DB) -> void:
	_way = [global_transform]
	_way.append_array(points)
	_pace = pace
	_leg = 0
	_done = 0.0
	is_running = true
	play(clip, pace / CLIP_PACE[clip], 0.05)
	if sound != "":
		_speaker.stream = FarmScareSounds.stream(sound)
		_speaker.volume_db = volume_db + FarmScareSounds.soft_db()
		_speaker.pitch_scale = clampf(0.7 + pace * 0.12, 0.8, 1.6)
		_speaker.play()


static func metres(points: Array[Transform3D]) -> float:
	var sum: float = 0.0
	for index: int in range(1, points.size()):
		sum += points[index - 1].origin.distance_to(points[index].origin)
	return sum


## A point of a way: on a floor, or on a wall that looks along `normal`.
static func on(at: Vector3, normal: Vector3 = Vector3.UP) -> Transform3D:
	var ahead: Vector3 = normal.cross(Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.BACK).normalized()
	return Transform3D(Basis(ahead.cross(normal).normalized() * -1.0, normal, -ahead), at).orthonormalized()


## On this ground with her face to that point.
static func facing(at: Vector3, towards: Vector3) -> Transform3D:
	var to: Vector3 = (towards - at) * Vector3(1.0, 0.0, 1.0)
	return Transform3D(Basis(Vector3.UP, atan2(-to.x, -to.z)), at)


func breathe(volume_db: float = 0.0) -> void:
	_breath.volume_db = volume_db
	if not _breath.playing:
		_breath.play()


func hush() -> void:
	_breath.stop()


## The middle of her face (the world), as the clip has it now.
func face_point() -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_head) * FACE)


## A bone of hers (the world).
func bone(called: String) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(called)).origin


func _process(delta: float) -> void:
	if not is_running:
		return
	_done += _pace * delta
	while _leg < _way.size() - 1:
		var length: float = _way[_leg].origin.distance_to(_way[_leg + 1].origin)
		if _done < length:
			break
		_done -= length
		_leg += 1
	if _leg >= _way.size() - 1:
		global_position = _way[_way.size() - 1].origin
		is_running = false
		arrived.emit()
		return
	var from: Transform3D = _way[_leg]
	var to: Transform3D = _way[_leg + 1]
	var share: float = _done / maxf(from.origin.distance_to(to.origin), 0.001)
	global_position = from.origin.lerp(to.origin, share)
	var way: Vector3 = (to.origin - from.origin).normalized()
	var up: Vector3 = from.basis.y.slerp(to.basis.y, smoothstep(0.3, 0.9, share)) if from.basis.y.dot(to.basis.y) > -0.95 else to.basis.y
	up = up - way * up.dot(way)
	if up.length() < 0.05:
		return
	var wanted: Basis = Basis.looking_at(way, up.normalized())
	global_basis = global_basis.orthonormalized().slerp(wanted, 1.0 - exp(-delta / TURNS))
