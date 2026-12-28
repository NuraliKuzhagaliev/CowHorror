class_name LampHum
extends Node
## A steady lamp hums, only right under it: riding through the pools of light becomes hum, silence, hum. Two voices that go
## to the two nearest lamps; local to every peer.

const VOICES: int = 2
const LEVEL_DB: float = -22.0
const SILENT_DB: float = -60.0
const REACH: float = 8.0
const UNIT: float = 2.4
const LOOK_EVERY: float = 0.3
## A voice that has gone to another lamp comes in this fast (dB a second).
const COMES_IN: float = 90.0
const LOOP: String = "lamp_buzz_loop"

var _voices: Array[AudioStreamPlayer3D] = []
var _at: Array[Light3D] = []
var _clock: float = 0.0


static func create(level: Node3D) -> LampHum:
	var made: LampHum = LampHum.new()
	made.name = "LampHum"
	level.add_child(made)
	return made


func _ready() -> void:
	for index: int in VOICES:
		var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		voice.stream = AiSfx.loop(LOOP)
		voice.bus = Settings.BUS_SFX
		voice.unit_size = UNIT
		voice.max_distance = REACH + 6.0
		voice.volume_db = SILENT_DB
		# Never two that hum in step.
		voice.pitch_scale = 0.94 + 0.09 * index
		voice.area_mask = 1
		add_child(voice)
		_voices.append(voice)
		_at.append(null)


func _process(delta: float) -> void:
	_clock -= delta
	if _clock <= 0.0:
		_clock = LOOK_EVERY
		var camera: Camera3D = get_viewport().get_camera_3d()
		if camera != null:
			follow(nearest(camera.global_position))
	for index: int in VOICES:
		var hums: bool = is_instance_valid(_at[index]) and _at[index].is_visible_in_tree()
		_voices[index].volume_db = move_toward(_voices[index].volume_db, LEVEL_DB if hums else SILENT_DB, COMES_IN * delta)
		if _voices[index].playing and not hums and _voices[index].volume_db <= SILENT_DB:
			_voices[index].stop()


## The lamps that hum near this point, the nearest first. The way counts on the ground: they all hang as high.
func nearest(eye: Vector3) -> Array[Light3D]:
	var found: Array[Light3D] = []
	for node: Node in get_tree().get_nodes_in_group(LampTable.HUMS):
		var lamp: Light3D = node as Light3D
		if lamp != null and lamp.is_visible_in_tree() and _flat(lamp, eye) <= REACH:
			found.append(lamp)
	found.sort_custom(func(one: Light3D, other: Light3D) -> bool: return _flat(one, eye) < _flat(other, eye))
	return found.slice(0, VOICES)


## A voice that is at one of them stays there; the others go to the lamps nobody hums at.
func follow(lamps: Array[Light3D]) -> void:
	for index: int in VOICES:
		if not lamps.has(_at[index]):
			_at[index] = null
	for lamp: Light3D in lamps:
		var free: int = _at.find(null)
		if _at.has(lamp) or free < 0:
			continue
		_at[free] = lamp
		# At the height of the ears: a lamp of a street hangs too high to be heard from.
		_voices[free].global_position = Vector3(lamp.global_position.x, lamp.global_position.y - 4.0, lamp.global_position.z)
		_voices[free].volume_db = SILENT_DB
		_voices[free].play()


static func _flat(lamp: Light3D, eye: Vector3) -> float:
	return Vector2(lamp.global_position.x - eye.x, lamp.global_position.z - eye.z).length()
