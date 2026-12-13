extends GutTest
## MA-19: the farmer breaks locked doors only when allowed, only on his way, in 4 s, loudly.

const DOOR: PackedScene = preload("res://game/interaction/door.tscn")

var _noise: NoiseSystem
var _farmer: Farmer
var _door: Door


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(100.0, 1.0, 100.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_farmer = Farmer.new()
	_farmer.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(_farmer)
	_door = DOOR.instantiate() as Door
	_door.is_locked = true
	_door.position = Vector3(0.0, 0.0, -1.2)
	add_child_autofree(Node3D.new()).add_child(_door)
	await wait_physics_frames(3)


func _walk_towards_the_door() -> void:
	_farmer._goal = Vector3(0.0, 0.0, -10.0)
	_farmer._patrol_until = 0.0


func test_a_puzzle_door_is_never_broken() -> void:
	_door.breakable_by_monsters = false
	_walk_towards_the_door()
	await wait_seconds(5.5)
	assert_true(_door.is_locked)
	assert_false(_door.is_open)
	assert_eq(_farmer.doors_broken, 0)


func test_a_breakable_door_on_his_way_takes_four_seconds_and_is_loud() -> void:
	_walk_towards_the_door()
	watch_signals(_noise)
	await wait_seconds(3.0)
	assert_true(_door.is_locked, "still holding after 3 s")
	await wait_seconds(1.8)
	assert_false(_door.is_locked)
	assert_true(_door.is_open)
	assert_eq(_farmer.doors_broken, 1)
	assert_gte(get_signal_emit_count(_noise, "noise_made"), 4, "a bang every second while he breaks it")


func test_a_locked_door_that_is_not_on_his_way_is_left_alone() -> void:
	_farmer._goal = Vector3(0.0, 0.0, 10.0)
	_farmer._patrol_until = 9999.0
	await wait_seconds(5.0)
	assert_true(_door.is_locked)


func test_the_farmer_stands_still_while_he_breaks_the_door() -> void:
	_walk_towards_the_door()
	await wait_physics_frames(5)
	var at: Vector3 = _farmer.global_position
	await wait_seconds(2.0)
	assert_lt(_farmer.global_position.distance_to(at), 0.3)
