class_name SackWalk
extends Node3D
## The first meeting: a lantern comes across the yard, the farmer carries something heavy in sackcloth to the barn and
## whistles. Only to be looked at: every peer walks him along the same line from the same start (`play`).

signal finished

## Under a load: some three quarters of a minute from the house to the barn.
const SPEED: float = 2.4
## Out of the main door of the house, round its northern side behind the washing line (in view from the back door of the
## garage), between the trough and the woodpile and into the barn.
const WAY: Array[Vector3] = [
	Vector3(75.2, 0.0, -39.7), Vector3(79.5, 0.0, -44.0), Vector3(79.5, 0.0, -66.4), Vector3(66.0, 0.0, -65.2),
	Vector3(34.0, 0.0, -65.2), Vector3(29.5, 0.0, -59.6), Vector3(15.3, 0.0, -60.6), Vector3(15.3, 0.0, -66.0),
]
const WHISTLE_EVERY: float = 7.0
## Half as loud to the ear as when he is met later (dB): the tune lies under the scene, not over it.
const WHISTLE_LEVEL: float = -10.0

var is_playing: bool = false

var _rig: GiantRig
var _sack: MeshInstance3D
var _walked: float = 0.0
var _voice: AudioStreamPlayer3D
var _whistle_in: float = 0.5
var _feet: AudioStreamPlayer3D


func _ready() -> void:
	visible = false
	_rig = FarmsteadFarmer.dress(self)
	_voice = AudioStreamPlayer3D.new()
	_voice.stream = FarmsteadFarmer.WHISTLE
	_voice.volume_db = WHISTLE_LEVEL
	_voice.max_distance = 70.0
	_voice.unit_size = 5.0
	_voice.bus = Settings.BUS_SFX
	_voice.position.y = FarmVoice.MOUTH
	add_child(_voice)
	_feet = AudioStreamPlayer3D.new()
	_feet.bus = Settings.BUS_SFX
	_feet.max_distance = FarmVoice.STEP_WALK.x
	_feet.volume_db = FarmVoice.STEP_WALK.y
	_feet.unit_size = 5.0
	add_child(_feet)
	_rig.carry = 1.0
	_rig.stepped.connect(_on_step)


## The sack over his shoulder.
func load_sack(cloth: Material) -> void:
	var sack: MeshInstance3D = MeshInstance3D.new()
	sack.name = "Sack"
	var form: CapsuleMesh = CapsuleMesh.new()
	form.radius = 0.24
	form.height = 1.35
	form.radial_segments = 7
	form.rings = 2
	sack.mesh = form
	sack.material_override = cloth
	sack.rotation_degrees = Vector3(78.0, 0.0, 8.0)
	sack.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(sack)
	_sack = sack


func _process(_delta: float) -> void:
	if is_playing and _sack != null:
		_sack.position = _rig.shoulder() + Vector3(0.0, -0.02, 0.1)


func _on_step(_at: Vector3, _running: float) -> void:
	if is_playing:
		_feet.stream = load(FarmVoice.FOLDER % ("stomp_%d" % randi_range(1, 3))) as AudioStream
		_feet.play()


func play() -> void:
	_walked = 0.0
	is_playing = true
	visible = true
	add_to_group(MusicDirector.QUIET)
	_place()
	reset_physics_interpolation()


func stop() -> void:
	is_playing = false
	visible = false
	if is_in_group(MusicDirector.QUIET):
		remove_from_group(MusicDirector.QUIET)
	_voice.stop()


static func length() -> float:
	var total: float = 0.0
	for index: int in WAY.size() - 1:
		total += WAY[index].distance_to(WAY[index + 1])
	return total


func _physics_process(delta: float) -> void:
	if not is_playing:
		return
	_walked += SPEED * delta
	_place()
	_rig.drive(delta, SPEED, FarmsteadFarmer.free_height(self, []))
	_whistle_in -= delta
	if _whistle_in <= 0.0:
		_whistle_in = WHISTLE_EVERY
		_voice.play()
	if _walked >= length():
		stop()
		finished.emit()


func _place() -> void:
	var left: float = _walked
	for index: int in WAY.size() - 1:
		var leg: float = WAY[index].distance_to(WAY[index + 1])
		if left <= leg or index == WAY.size() - 2:
			var ahead: Vector3 = (WAY[index + 1] - WAY[index]).normalized()
			var yaw: float = atan2(-ahead.x, -ahead.z)
			position = WAY[index] + ahead * minf(left, leg)
			rotation.y = lerp_angle(rotation.y, yaw, 0.08) if _walked > 0.1 else yaw
			return
		left -= leg
