class_name LocustGuests
extends Node3D
## A few locusts that sit down on a bike standing in the swarm: on the bars, the frame, right before the rider's hands. They
## turn, crawl a little, open their wings, and fly off one after another; the last one stays longest. Only looks.

const COUNT: int = 7
const STAYS: float = 5.5
## Where on a bike (its own space: the bars are 0.31 ahead of its middle, about a metre up).
const PLACES: Array[Vector3] = [
	Vector3(0.21, 1.03, -0.30), Vector3(-0.17, 1.035, -0.33), Vector3(0.05, 1.04, -0.36), Vector3(-0.27, 1.02, -0.26),
	Vector3(0.0, 0.86, -0.12), Vector3(0.30, 1.02, -0.24), Vector3(-0.06, 0.98, -0.42),
]
const SIZE: float = 1.25

class Guest:
	var body: MeshInstance3D
	var at: Vector3
	var yaw: float
	var turns: float = 0.0
	var walks: float = 0.0
	var mind: float = 0.0
	var lands_at: float
	var goes_at: float
	var gone_for: float = -1.0

var _guests: Array[Guest] = []
var _clock: float = 0.0
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


static func sit_down(bike: Vehicle, seconds: float) -> LocustGuests:
	var made: LocustGuests = LocustGuests.new()
	made.name = "LocustGuests"
	made._dice.seed = hash(bike.name)
	bike.add_child(made)
	made._land(maxf(seconds, 1.0))
	return made


func _land(seconds: float) -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 1.0
	for index: int in COUNT:
		var one: Guest = Guest.new()
		one.body = MeshInstance3D.new()
		one.body.mesh = LocustMesh.mesh()
		one.body.material_override = paint
		one.body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.body.visible = false
		add_child(one.body)
		one.at = PLACES[index % PLACES.size()]
		one.yaw = _dice.randf() * TAU
		one.lands_at = _dice.randf_range(0.0, 2.5)
		one.goes_at = seconds + STAYS * float(index) / COUNT
		_guests.append(one)


## All of them off at once (it is over).
func leave() -> void:
	for one: Guest in _guests:
		one.goes_at = minf(one.goes_at, _clock + _dice.randf_range(0.2, 6.0))


func _process(delta: float) -> void:
	_clock += delta
	var left: int = 0
	for one: Guest in _guests:
		if one.gone_for > 1.2:
			one.body.visible = false
			continue
		left += 1
		if _clock < one.lands_at:
			continue
		one.body.visible = true
		if _clock >= one.goes_at:
			_fly_off(one, delta)
			continue
		one.mind -= delta
		if one.mind <= 0.0:
			one.mind = _dice.randf_range(0.2, 1.4)
			one.turns = _dice.randf_range(-3.0, 3.0) if _dice.randf() < 0.5 else 0.0
			one.walks = _dice.randf_range(0.01, 0.045) if _dice.randf() < 0.55 else 0.0
		one.yaw += one.turns * delta
		var facing: Basis = Basis(Vector3.UP, one.yaw)
		# Along the bars more than off them.
		var step: Vector3 = facing * Vector3.FORWARD * one.walks * delta
		one.at += Vector3(step.x, 0.0, step.z * 0.15)
		one.at.x = clampf(one.at.x, -0.32, 0.32)
		var comes: float = clampf((_clock - one.lands_at) / 0.25, 0.0, 1.0)
		one.body.transform = Transform3D(facing.scaled(Vector3.ONE * SIZE), one.at + Vector3(0.5, 0.5, 0.2) * (1.0 - comes))
	if left == 0:
		queue_free()


func _fly_off(one: Guest, delta: float) -> void:
	if one.gone_for < 0.0:
		one.gone_for = 0.0
		AiSfx.play_at(self, "locust_pass", one.body.global_position, -13.0, 8.0)
	one.gone_for += delta
	one.at += Vector3(-1.6 + sin(_clock * 30.0), 1.8, -2.4) * delta * (1.0 + one.gone_for * 2.0)
	one.body.transform = Transform3D(Basis(Vector3.UP, one.yaw).scaled(Vector3(1.0 + absf(sin(_clock * 60.0)), 1.0, 1.0) * SIZE), one.at)
