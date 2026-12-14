class_name VehTestBase
extends GutTest
## Shared helpers of the vehicle scene tests: a long floor with surface strips, a car with a driver, manual stepping.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ROAD_LENGTH: float = 6000.0


## A floor strip `length` long along -Z starting at z = `from_z` (z decreasing), with the "surface" metadata.
func strip(surface: StringName, from_z: float, length: float, width: float = 40.0, at_x: float = 0.0) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(width, 1.0, length)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(at_x, -0.5, from_z - length / 2.0)
	body.set_meta(&"surface", surface)
	add_child_autofree(body)
	return body


var _floor: StaticBody3D


## A wide floor under the origin so that bodies do not fall away in the middle of a test.
func ensure_floor() -> void:
	if _floor != null and is_instance_valid(_floor):
		return
	_floor = StaticBody3D.new()
	_floor.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	shape.shape = box
	_floor.add_child(shape)
	_floor.position = Vector3(0.0, -0.52, 0.0)
	add_child_autofree(_floor)


func make_player(peer: int = 1) -> Player:
	ensure_floor()
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = str(peer)
	add_child_autofree(player)
	return player


## A car with ignition, placed at the origin facing -Z, with `litres` in the tank and a player in seat 0.
func make_car(litres: float, ignition: bool = true) -> Vehicle:
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR, ignition)
	car.fuel.litres = litres
	add_child_autofree(car)
	car.global_position = Vector3(0.0, 0.05, 0.0)
	return car


func seat_driver(car: Vehicle, player: Player) -> void:
	car._on_interacted(player)


## One host tick done by hand: the same functions the engine calls in a physics frame, without waiting.
func step(car: Vehicle, delta: float = 1.0 / 60.0) -> void:
	car._physics_process(delta)


func run_for(car: Vehicle, seconds: float) -> void:
	for tick: int in int(seconds * 60.0):
		step(car)


func release_inputs() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"jump"]:
		Input.action_release(action)


func after_each() -> void:
	release_inputs()
