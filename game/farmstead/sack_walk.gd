class_name SackWalk
extends Node3D
## The first meeting: a lantern comes across the yard, the farmer carries something heavy in sackcloth to the barn and
## whistles; with every other step something in it clinks. In the barn he bends and lays it down with care. Only to be
## looked at: every peer walks him along the same line from the same start (`play`).

signal finished
## The sack is on the ground (every peer; the host tells where it stays: `FarmSack`).
signal laid_down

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
## He bends, the sack is on the ground after so long, and he is up again (seconds).
const LAY_SECONDS: float = 1.7
const RISE_SECONDS: float = 1.1
## So low he folds over it (the free height his body is told).
const BENT: float = 2.05
const CLINK_DB: float = -3.0
const CLINK_REACH: float = 45.0

var is_playing: bool = false

var _rig: GiantRig
var _sack: MeshInstance3D
var _steps: int = 0
## Since he has come to the end of his way.
var _laying: float = 0.0
var _is_down: bool = false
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
	var sack: MeshInstance3D = FarmSack.bundle(cloth)
	sack.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(sack)
	_sack = sack


func _process(_delta: float) -> void:
	if not is_playing or _sack == null or _is_down:
		return
	# Along his back; laid down it lies as it stays there.
	var carried: Transform3D = Transform3D(Basis(Vector3.BACK, 0.12) * Basis(Vector3.RIGHT, -0.2) * Basis(Vector3.UP, PI / 2.0), _rig.shoulder() + Vector3(0.0, -0.2, 0.1))
	var down: float = smoothstep(0.25, LAY_SECONDS, _laying)
	if down > 0.0:
		var there: Transform3D = global_transform.affine_inverse() * Transform3D(Basis(Vector3.UP, FarmSack.PLACE_YAW), FarmSack.PLACE)
		carried = carried.interpolate_with(there, down)
	_sack.transform = carried


func _on_step(_at: Vector3, _running: float) -> void:
	if is_playing:
		_feet.stream = load(FarmVoice.FOLDER % ("stomp_%d" % randi_range(1, 3))) as AudioStream
		_feet.play()
		_steps += 1
		if _steps % 2 == 0:
			WorldSfx.play_at(self, "enamel_clink", to_global(_rig.shoulder()), CLINK_DB, 1.0, CLINK_REACH)


func play() -> void:
	_walked = 0.0
	_laying = 0.0
	_is_down = false
	_steps = 0
	if _sack != null:
		_sack.visible = true
	is_playing = true
	visible = true
	add_to_group(MusicDirector.QUIET)
	_place()
	reset_physics_interpolation()


func stop() -> void:
	is_playing = false
	visible = false
	_rig.rest_hands()
	_rig.carry = 1.0
	if is_in_group(MusicDirector.QUIET):
		remove_from_group(MusicDirector.QUIET)
	_voice.stop()


## Metres of his way behind him.
func walked() -> float:
	return _walked


static func length() -> float:
	var total: float = 0.0
	for index: int in WAY.size() - 1:
		total += WAY[index].distance_to(WAY[index + 1])
	return total


func _physics_process(delta: float) -> void:
	if not is_playing:
		return
	if _walked >= length():
		_lay_down(delta)
		return
	_walked += SPEED * delta
	_place()
	_rig.drive(delta, SPEED, FarmsteadFarmer.free_height(self, []))
	_whistle_in -= delta
	if _whistle_in <= 0.0:
		_whistle_in = WHISTLE_EVERY
		_voice.play()


## He turns to the place by the wall, folds over it and lets it down slowly: he is careful with it.
func _lay_down(delta: float) -> void:
	_laying += delta
	var to: Vector3 = FarmSack.PLACE - position
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-4.0 * delta))
	var bent: float = smoothstep(0.0, LAY_SECONDS * 0.8, _laying) - smoothstep(LAY_SECONDS + 0.15, LAY_SECONDS + RISE_SECONDS, _laying)
	_rig.carry = 1.0 - smoothstep(0.2, 0.9, _laying)
	_rig.reach = bent
	_rig.reach_to = _sack.global_position + Vector3.UP * 0.2 if _sack != null else FarmSack.PLACE
	_rig.drive(delta, 0.0, lerpf(GiantRig.TALL + 0.2, BENT, bent))
	if _laying >= LAY_SECONDS and not _is_down:
		_is_down = true
		if _sack != null:
			_sack.visible = false
		laid_down.emit()
	if _laying >= LAY_SECONDS + RISE_SECONDS:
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
