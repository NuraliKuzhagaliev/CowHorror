class_name N2Chase
extends Node
## The car chase of chapter 2 (docs/story/NEW_MECHANICS.md M10): the cow runs the car's own trail behind it (`CarPursuit`
## of WP-C: it keeps her real place, tops out at 15 m/s on asphalt where the car does 19.4, gives up at a 60 m gap there,
## falls back on a shot or a flare). Rams are allowed in this chapter: four wreck the UAZ and everybody aboard dies
## (the team reloads cp2_3). The pursuit keeps 0.05 L in the tank while she runs; after she gave up this node keeps it
## so the engine dies at the village sign, not on the road.

signal began
signal gave_up
signal wrecked

var pursuit: CarPursuit
var running: bool = false
var vehicle: Vehicle
var cow: N2Cow
var rams: int = 0

## Who was aboard on the last tick (a wreck throws everybody out before `crashed` is told).
var _aboard: Array[int] = []
var _floor: float = float(Ch5Rules.CHASE["chase_fuel_floor"])


## Host: the chase starts now, from where she really stands (`keep_position`).
func begin(car: Vehicle, monster: N2Cow) -> void:
	if not multiplayer.is_server() or running:
		return
	vehicle = car
	cow = monster
	rams = 0
	if pursuit == null:
		pursuit = CarPursuit.new()
		pursuit.name = "Pursuit"
		add_child(pursuit)
		pursuit.crashed.connect(_on_crashed)
		pursuit.rammed.connect(_on_rammed)
		pursuit.gave_up.connect(_on_pursuit_gave_up)
	pursuit.begin(car, monster, true)
	cow.drive(pursuit)
	running = true
	began.emit()


## Ends the chase for good (a stall, a wreck, a reload); `keep_floor` false also frees the tank.
func stop(keep_floor: bool = false) -> void:
	running = false
	if pursuit != null:
		pursuit.stop()
	if vehicle != null and vehicle.fuel != null:
		vehicle.fuel.floor_litres = _floor if keep_floor else 0.0


func _physics_process(_delta: float) -> void:
	if running and is_instance_valid(vehicle):
		_aboard = vehicle.occupants.duplicate()


func _on_pursuit_gave_up() -> void:
	if not running:
		return
	stop(true)
	# She stops, turns back and walks off into the dark.
	var back: Vector3 = cow.global_position - vehicle.global_position
	back.y = 0.0
	cow.walk_away(cow.global_position + back.normalized() * 120.0)
	gave_up.emit()


func _on_rammed(count: int) -> void:
	rams = count


## Four rams: the car is a wreck and everybody aboard dies; the team reloads the last checkpoint (cp2_3).
func _on_crashed() -> void:
	stop()
	wrecked.emit()
	if DeathDirector.current == null:
		return
	for peer: int in _aboard:
		if peer != 0:
			DeathDirector.current.kill(peer)
