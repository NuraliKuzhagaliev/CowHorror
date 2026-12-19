class_name SackWalk
extends Node3D
## The first meeting: a lantern comes across the yard, the farmer carries something heavy in sackcloth to the barn and
## whistles. Only to be looked at: every peer walks him along the same line from the same start (`play`).

signal finished

const SPEED: float = 2.2
const WAY: Array[Vector3] = [
	Vector3(86.0, 0.0, -34.0), Vector3(74.0, 0.0, -25.0), Vector3(49.5, 0.0, -26.5), Vector3(47.8, 0.0, -42.0), Vector3(30.0, 0.0, -56.0),
	Vector3(15.3, 0.0, -61.0), Vector3(15.3, 0.0, -66.0),
]
const WHISTLE_EVERY: float = 7.0

var is_playing: bool = false

var _rig: FarmerRig
var _walked: float = 0.0
var _voice: AudioStreamPlayer3D
var _whistle_in: float = 0.5


func _ready() -> void:
	visible = false
	_rig = FarmsteadFarmer.dress(self)
	_voice = AudioStreamPlayer3D.new()
	_voice.stream = FarmsteadFarmer.WHISTLE
	_voice.max_distance = 70.0
	_voice.unit_size = 5.0
	_voice.bus = Settings.BUS_SFX
	_voice.position.y = 1.8
	add_child(_voice)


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
	sack.position = Vector3(-0.28, 1.72, 0.12)
	sack.rotation_degrees = Vector3(78.0, 0.0, 8.0)
	add_child(sack)


func play() -> void:
	_walked = 0.0
	is_playing = true
	visible = true
	_place()
	reset_physics_interpolation()


func stop() -> void:
	is_playing = false
	visible = false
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
	_rig.update(SPEED, false)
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
