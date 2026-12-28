extends GutTest
## The old pickup: which seat one gets, the way to its door, getting in and out, the steering and the springs.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _truck: PickupTruck
var _player: Player


func before_each() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child_autofree(ground)
	_truck = PickupTruck.make()
	_truck.name = "Truck"
	_truck.position.y = 0.05
	add_child_autofree(_truck)


func after_each() -> void:
	for key: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"jump"]:
		Input.action_release(key)


func _add_player(at: Vector3, character: int = 0) -> void:
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = character
	_player.position = at
	add_child_autofree(_player)
	await wait_physics_frames(3)


func _get_in(at: Vector3, character: int = 0) -> void:
	await _add_player(at, character)
	_truck._on_interacted(_player)
	await wait_until(func() -> bool: return _truck.moves.is_empty(), 6.0)


func _peers(list: Array[int]) -> Array[int]:
	return list


func test_the_door_one_stands_at_is_the_seat_one_gets() -> void:
	var nobody: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	assert_eq(TruckLayout.seat_for(Vector3(-1.4, 0.0, -0.4), nobody), 0)
	assert_eq(TruckLayout.seat_for(Vector3(1.4, 0.0, -0.4), nobody), 1)
	assert_eq(TruckLayout.seat_for(Vector3(-1.4, 0.0, 0.8), nobody), 2)
	assert_eq(TruckLayout.seat_for(Vector3(1.4, 0.0, 0.8), nobody), 3)
	assert_eq(TruckLayout.seat_for(Vector3(0.4, 0.0, 3.2), nobody), 5, "by the cab first")
	var some: Array[int] = [9, 0, 0, 0, 8, 7, 0, 0]
	assert_eq(TruckLayout.seat_for(Vector3(-1.4, 0.0, -0.4), some), -1, "nobody is pushed to another door")
	assert_eq(TruckLayout.seat_for(Vector3(-0.2, 0.0, 3.2), some), 6)


## Standing between two doors, the one that is looked at.
func test_the_door_one_looks_at_counts_and_not_only_the_place() -> void:
	var between: Vector3 = Vector3(-1.9, 0.0, 0.3)
	assert_lt(TruckLayout.meant(between, Vector3(0.8, 0.0, -0.6)).z, TruckLayout.DOOR_SPLIT, "the driver's door")
	assert_gt(TruckLayout.meant(between, Vector3(0.9, 0.0, 0.3)).z, TruckLayout.DOOR_SPLIT, "the one behind it")
	assert_eq(TruckLayout.meant(between, Vector3(-1.0, 0.0, 0.0)), between, "looking away: the place")
	assert_almost_eq(TruckLayout.meant(between, Vector3(0.3, 0.0, -0.95)).z, 0.3 - TruckLayout.LOOK_ALONG, 0.001, "not a door far off")


## From anywhere round the truck the way in stays out of its body and ends where the clip starts.
func test_the_way_to_a_door_goes_round_the_truck() -> void:
	for seat: int in TruckLayout.SEAT_COUNT:
		var spot: Vector3 = TruckClips.spot(0, seat)
		var side: float = signf(TruckLayout.SEATS[seat].x)
		var starts: Array = [Vector3(0.6 * side, 0.0, 3.6), Vector3(1.6 * side, 0.0, 2.0)] if TruckLayout.is_bed(seat) \
			else [Vector3(1.4 * side, 0.0, TruckLayout.HINGE_Z[seat] + 0.2), Vector3(2.4 * side, 0.0, 0.3), Vector3(1.5 * side, 0.0, 1.4), Vector3(0.2 * side, 0.0, -3.2), Vector3(0.9 * side, 0.0, -3.0)]
		for from: Vector3 in starts:
			var way: PackedVector3Array = TruckLayout.way_in(from, seat, spot)
			assert_almost_eq(way[way.size() - 1], spot, Vector3.ONE * 0.001)
			for step: int in 21:
				var at: Vector3 = TruckLayout.along(way, step / 20.0)
				assert_false(absf(at.x) < 1.2 and absf(at.z) < 2.75, "seat %d from %s goes through the truck at %s" % [seat, from, at])


func test_one_walks_to_the_door_sits_down_and_it_shuts() -> void:
	await _add_player(Vector3(-1.9, 0.1, -0.2))
	_truck._on_interacted(_player)
	assert_eq(_truck.occupants[0], 1)
	assert_eq(_player.vehicle, _truck)
	assert_false(_truck.moves.is_empty(), "on the way")
	assert_lt(_player.global_position.distance_to(Vector3(-1.9, 0.05, -0.2)), 0.6, "no jump into the seat")
	await wait_seconds(0.9)
	assert_gt(_truck.body.door_now[0], 0.8, "the door is open for them")
	await wait_until(func() -> bool: return _truck.moves.is_empty(), 4.0)
	assert_lt(_truck.to_local(_player.global_position).distance_to(_truck.seat_offsets[0]), 0.05)
	await wait_seconds(0.6)
	assert_eq(_truck.body.door_now[0], 0.0, "and shut again")


func test_one_gets_out_by_the_door_and_can_walk() -> void:
	await _get_in(Vector3(1.9, 0.1, -0.2))
	assert_eq(_truck.seat_of(1), 1)
	_truck.request_exit()
	assert_eq(_truck.seat_of(1), -1)
	assert_true(_truck.carries(1), "still climbing out")
	assert_eq(_player.vehicle, _truck)
	await wait_until(func() -> bool: return _player.vehicle == null, 4.0)
	assert_null(_player.vehicle)
	assert_false(_player.input_locked)
	var at: Vector3 = _truck.to_local(_player.global_position)
	assert_between(at.x, 1.1, 1.6)
	await wait_physics_frames(20)
	assert_almost_eq(_player.global_position.y, 0.0, 0.1, "on the ground beside it")


func test_every_character_fits_every_seat_at_their_own_size() -> void:
	for character: int in 4:
		for seat: int in TruckLayout.SEAT_COUNT:
			assert_true(TruckClips.spot(character, seat).is_finite())
	await _get_in(Vector3(0.3, 0.1, 3.9), 3)
	assert_eq(_truck.seat_of(1), 5, "over the tail gate into the bed")
	var model: Node3D = (_player.get_node(^"%Body") as Node3D).get_child(0) as Node3D
	assert_almost_eq(model.global_basis.get_scale(), Vector3.ONE, Vector3.ONE * 0.001)
	var animator: CharacterAnimator = _player.get_node(^"%Animator") as CharacterAnimator
	var eye: Vector3 = _truck.to_local(animator.ride_eye())
	assert_between(eye.y, 1.3, 1.75)
	assert_between(eye.z, 1.1, 1.7, "with the back to the cab")


func test_nobody_drives_off_while_somebody_climbs_in() -> void:
	await _get_in(Vector3(-1.9, 0.1, -0.2))
	_truck._apply_engine(Vehicle.EngineState.RUNNING)
	_truck.fuel.litres = 10.0
	var next: Array[int] = [1, 0, 0, 0, 0, 0, 0, 0]
	_truck.moves[77] = TruckMove.entering(77, 1, Vector3(2.0, 0.0, 0.4), 0.0, TruckClips.spot(1, 1))
	assert_false(_truck._may_drive())
	assert_true(_truck.is_door_busy(1))
	assert_eq(_truck.occupants, next)
	_truck.moves.erase(77)
	Input.action_press(&"move_forward")
	await wait_seconds(1.0)
	assert_gt(_truck.speed, 2.5)
	_truck.request_exit()
	assert_eq(_truck.seat_of(1), 0, "nobody steps out of a moving truck")


func test_it_turns_about_its_rear_axle_and_not_on_the_spot() -> void:
	await _get_in(Vector3(-1.9, 0.1, -0.2))
	_truck._apply_engine(Vehicle.EngineState.RUNNING)
	_truck.fuel.litres = 10.0
	Input.action_press(&"move_left")
	await wait_seconds(0.6)
	assert_almost_eq(_truck.rotation.y, 0.0, 0.01, "standing, only the wheels turn")
	assert_gt(_truck.wheel_turn(), 0.7 * TruckBody.RIM_SHARE, "to the left")
	Input.action_press(&"move_forward")
	await wait_seconds(0.8)
	var rear: Vector3 = _truck.to_global(Vector3(0.0, 0.0, TruckBody.HUBS[2].z))
	await wait_physics_frames(1)
	var moved: Vector3 = _truck.to_global(Vector3(0.0, 0.0, TruckBody.HUBS[2].z)) - rear
	assert_gt(_truck.rotation.y, 0.1, "to the left")
	assert_lt(absf(moved.normalized().dot(_truck.global_basis.x)), 0.12, "the rear wheels roll, they do not slide")
	Input.action_release(&"move_left")
	await wait_seconds(0.8)
	assert_almost_eq(_truck.wheel_turn(), 0.0, 0.01, "the wheel comes back by itself")


func test_the_springs_come_to_rest_and_a_missing_wheel_lets_a_corner_down() -> void:
	await wait_seconds(0.5)
	var level: Transform3D = _truck.body.sprung.transform
	assert_almost_eq(level.origin.y, 0.0, 0.06)
	_truck.body.set_corner(false, false)
	await wait_seconds(1.8)
	var corner: Vector3 = _truck.body.sprung.transform * Vector3(0.8, 0.0, 1.77)
	assert_lt(corner.y, level.origin.y - 0.08, "down on the side without a wheel")
	_truck.body.set_corner(false, true)
	await wait_seconds(2.2)
	corner = _truck.body.sprung.transform * Vector3(0.8, 0.0, 1.77)
	assert_gt(corner.y, level.origin.y, "the jack lifts it")


## Over a log, up a slope and against a wall with somebody at the wheel: it climbs, it stops, nobody falls out.
func test_it_takes_a_bump_and_a_wall_with_the_driver_in_the_seat() -> void:
	_block(Vector3(4.0, 0.16, 0.3), Vector3(0.0, 0.08, -7.0))
	_block(Vector3(10.0, 3.0, 1.0), Vector3(0.0, 1.5, -24.0))
	await _get_in(Vector3(-1.9, 0.1, -0.2))
	_truck._apply_engine(Vehicle.EngineState.RUNNING)
	_truck.fuel.litres = 10.0
	Input.action_press(&"move_forward")
	var tipped: float = 0.0
	var seat_gap: float = 0.0
	for tick: int in 300:
		await wait_physics_frames(1)
		tipped = maxf(tipped, absf(_truck.body.sprung.transform.basis.get_euler().x))
		seat_gap = maxf(seat_gap, _truck.to_local(_player.global_position).distance_to(_truck.seat_offsets[0]))
	assert_lt(_truck.global_position.z, -19.0, "over the log and on")
	assert_gt(_truck.global_position.z, -21.6, "the wall holds it")
	assert_between(tipped, 0.004, 0.25, "the springs work, and not wildly")
	assert_lt(seat_gap, 0.05)
	assert_between(_truck.global_position.y, -0.05, 0.1, "on the ground")
	assert_lt(absf(_truck.speed), 1.0)


func _block(size: Vector3, at: Vector3) -> void:
	var block: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	block.add_child(shape)
	block.position = at
	add_child_autofree(block)


func test_a_checkpoint_puts_a_rider_on_the_ground_at_once() -> void:
	await _get_in(Vector3(-1.9, 0.1, -0.2))
	_truck.set_state(_truck.get_state())
	assert_null(_player.vehicle)
	assert_true(_truck.moves.is_empty())


## From the bonnet or out of the bed there is no way on foot, and with a wall at the tail gate none round it.
func test_without_a_way_to_the_door_one_sits_at_once() -> void:
	await _add_player(Vector3(0.2, 0.85, 1.9))
	_truck._on_interacted(_player)
	assert_eq(_truck.seat_of(1), 5)
	assert_true(_truck.moves.is_empty(), "not down through the floor of the bed")
	await wait_physics_frames(2)
	assert_almost_eq(_truck.to_local(_player.global_position), _truck.seat_offsets[5], Vector3.ONE * 0.05)


func test_a_wall_behind_the_tail_gate_is_not_walked_through() -> void:
	_block(Vector3(8.0, 2.0, 0.2), Vector3(0.0, 1.0, 3.35))
	await _add_player(Vector3(1.5, 0.05, 2.0))
	_truck._on_interacted(_player)
	assert_between(_truck.seat_of(1), 4, 7)
	assert_true(_truck.moves.is_empty())


func test_who_sits_at_once_looks_the_way_of_the_seat() -> void:
	await _add_player(Vector3(0.2, 0.85, 1.9))
	_player.rotation.y = 2.0
	_truck._on_interacted(_player)
	await wait_physics_frames(2)
	assert_almost_eq(angle_difference(_player.rotation.y, _truck.rotation.y + _truck.seat_yaw(5)), 0.0, 0.01)


func test_nobody_climbs_from_seat_to_seat() -> void:
	await _get_in(Vector3(1.9, 0.1, -0.2))
	assert_eq(_truck.seat_of(1), 1)
	_truck._request_cycle()
	assert_eq(_truck.seat_of(1), 1, "not even when a client asks the host past its own copy")


func test_the_wheel_and_the_left_elbow_stay_inside_the_glass() -> void:
	await _get_in(Vector3(-1.9, 0.1, -0.2))
	var rim: Transform3D = _truck.body.frame().affine_inverse() * _truck.body.steer_marker.global_transform
	for angle: float in [0.0, 0.5, 1.0, PI / 2.0, 2.1, 2.6, PI]:
		var at: Vector3 = rim * (Vector3(cos(angle), sin(angle), 0.0) * 0.18)
		# The windscreen goes from (y 1.199, z -0.776) to (y 1.943, z -0.421).
		assert_gt(at.z, remap(at.y, 1.199, 1.943, -0.776, -0.421) + 0.03, "the rim at %.1f" % angle)
	var pose: InteractionPose = _player.find_children("*", "InteractionPose", true, false)[0] as InteractionPose
	for key: StringName in [&"move_left", &"move_right"]:
		Input.action_press(key)
		await wait_physics_frames(60)
		var skeleton: Skeleton3D = pose.get_skeleton()
		await skeleton.skeleton_updated
		var elbow: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(pose.rig.forearm[0]).origin
		assert_gt((_truck.body.frame().affine_inverse() * elbow).x, -0.76, "the elbow beside the window")
		Input.action_release(key)


## The right hand goes to the key while the engine is being started, and back to the wheel.
func test_a_hand_turns_the_key() -> void:
	await _get_in(Vector3(-1.9, 0.1, -0.2), 1)
	await wait_seconds(0.6)
	_truck.set_physics_process(false)
	var pose: InteractionPose = (_player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
	var hand: Callable = func() -> Vector3: return pose.get_skeleton().global_transform * pose.rig.to_skeleton(pose.hand_position[RigMeasure.RIGHT])
	var on_the_wheel: float = (hand.call() as Vector3).distance_to(_truck.body.key_place())
	_truck.engine = Vehicle.EngineState.CRANKING
	await wait_seconds(0.5)
	assert_lt((hand.call() as Vector3).distance_to(_truck.body.key_place()), 0.16, "at the key")
	assert_gt(on_the_wheel, 0.2)
	_truck.engine = Vehicle.EngineState.RUNNING
	await wait_seconds(0.5)
	assert_almost_eq((hand.call() as Vector3).distance_to(_truck.body.key_place()), on_the_wheel, 0.05, "back at the wheel")


func test_the_hands_of_the_driver_stay_on_the_wheel() -> void:
	for character: int in [0, 1]:
		await _get_in(Vector3(-1.9, 0.1, -0.2), character)
		await wait_seconds(0.6)
		var pose: InteractionPose = (_player.get_node(^"%Animator") as CharacterAnimator).pose_modifier()
		for turn: float in [0.0, 1.0, -1.0]:
			_truck.controls.x = turn
			_truck.set_physics_process(false)
			_truck.body.steer = turn * TruckBody.MAX_STEER
			_truck.body._show()
			await wait_physics_frames(8)
			var wheel: Node3D = RideMarkers.find(_truck, RideMarkers.WHEEL)
			for side: int in 2:
				var palm: Vector3 = pose.get_skeleton().global_transform * pose.rig.to_skeleton(pose.hand_position[side])
				var on_wheel: Vector3 = wheel.global_transform.affine_inverse() * palm
				assert_between(Vector2(on_wheel.x, on_wheel.y).length(), 0.1, 0.24, "character %d, hand %d, turn %.0f: %s" % [character, side, turn, on_wheel])
				assert_lt(absf(on_wheel.z), 0.09)
		_truck.set_physics_process(true)
		_truck._apply_occupants(_peers([0, 0, 0, 0, 0, 0, 0, 0]))
		_player.free()
		_truck.moves.clear()
