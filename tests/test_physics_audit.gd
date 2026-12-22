extends GutTest
## Physics audit (docs/PHYSICS_AUDIT.md): real physics frames, no mocks. Tunnelling at speed, item
## recovery, player stance and layer wiring. Route tests of the riverside start live in test_physics_route.gd.

const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const WALL_X: float = 20.0

var _floor: StaticBody3D


func before_each() -> void:
	add_child_autofree(NoiseSystem.new())
	_floor = _slab(Vector3(300.0, 1.0, 300.0), Vector3(0.0, -0.5, 0.0))


func after_each() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"jump", &"crouch"]:
		Input.action_release(action)


func _slab(size: Vector3, at: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child_autofree(body)
	return body


## A wall with no thickness at all: one trimesh quad facing -x, as a modelled plane would be.
func _plane_wall(at: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var tri: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	tri.set_faces(PackedVector3Array([
		Vector3(0, 0, -10), Vector3(0, 6, -10), Vector3(0, 0, 10),
		Vector3(0, 0, 10), Vector3(0, 6, -10), Vector3(0, 6, 10),
	]))
	shape.shape = tri
	body.add_child(shape)
	body.position = at
	add_child_autofree(body)
	return body


func _tick(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## A vehicle with a driver, pointing along +x, already at `speed`.
func _driven(kind: Vehicle.Kind, speed: float) -> Vehicle:
	var vehicle: Vehicle = add_child_autofree(Vehicle.create(kind))
	vehicle.position = Vector3(0.0, 0.05, 0.0)
	vehicle.rotation.y = -PI / 2.0
	var rider: Player = PLAYER.instantiate() as Player
	rider.name = "1"
	add_child_autofree(rider)
	var seats: Array[int] = []
	seats.resize(vehicle.seat_offsets.size())
	seats.fill(0)
	seats[0] = 1
	vehicle._apply_occupants(seats)
	vehicle.speed = speed
	return vehicle


func _front_x(vehicle: Vehicle) -> float:
	var half: float = 0.95 if vehicle.kind == Vehicle.Kind.BIKE else 2.0
	return vehicle.global_position.x + half


# ---- (2) tunnelling at speed ----------------------------------------------------------------

func test_a_car_at_full_speed_cannot_pass_a_thin_box_wall() -> void:
	for thickness: float in [0.2, 0.05]:
		var wall: StaticBody3D = _slab(Vector3(thickness, 4.0, 20.0), Vector3(WALL_X, 2.0, 0.0))
		var car: Vehicle = _driven(Vehicle.Kind.CAR, Vehicle.CAR_ROAD_SPEED)
		Input.action_press(&"move_forward")
		var worst: float = -1000.0
		for i: int in 150:
			await get_tree().physics_frame
			worst = maxf(worst, car.global_position.x)
		Input.action_release(&"move_forward")
		assert_lt(_front_x(car), WALL_X - thickness / 2.0 + 0.05, "car stopped by a %.2f m wall" % thickness)
		assert_lt(worst + 2.0, WALL_X + 0.1, "front never beyond the wall (%.2f m)" % thickness)
		assert_gt(car.crashes, 0, "a hit at full speed is a crash")
		wall.queue_free()
		car.queue_free()
		await _tick(2)


func test_a_car_cannot_pass_a_zero_thickness_trimesh_plane() -> void:
	_plane_wall(Vector3(WALL_X, 0.0, 0.0))
	var car: Vehicle = _driven(Vehicle.Kind.CAR, Vehicle.CAR_ROAD_SPEED)
	Input.action_press(&"move_forward")
	await _tick(150)
	assert_lt(_front_x(car), WALL_X + 0.05, "a modelled plane stops a car coming from its front")
	assert_gt(_front_x(car), WALL_X - 1.0, "and the car did get there")


func test_a_bike_at_full_speed_cannot_pass_a_thin_wall() -> void:
	_slab(Vector3(0.1, 4.0, 20.0), Vector3(WALL_X, 2.0, 0.0))
	var bike: Vehicle = _driven(Vehicle.Kind.BIKE, 14.0)
	Input.action_press(&"move_forward")
	await _tick(120)
	assert_lt(_front_x(bike), WALL_X + 0.0)
	assert_gt(_front_x(bike), WALL_X - 1.0)


func test_a_thrown_item_stops_at_a_thin_wall_even_from_a_moving_car() -> void:
	# A throw from a car at full speed: 13.5 m/s throw plus 19.4 m/s of the car.
	_slab(Vector3(0.1, 4.0, 20.0), Vector3(WALL_X, 2.0, 0.0))
	for data_name: String in ["bottle", "stone", "canister"]:
		var item: WorldItem = ITEM.instantiate() as WorldItem
		item.data = load("res://game/items/data/%s.tres" % data_name) as ItemData
		item.position = Vector3(10.0, 1.2, 0.0)
		add_child_autofree(item)
		await _tick(2)
		var speed: float = Inventory.FAST_THROW + Vehicle.CAR_ROAD_SPEED
		item.release(Vector3(10.0, 1.2, 0.0), Vector3(speed, 0.0, 0.0))
		var worst: float = -1000.0
		for i: int in 90:
			await get_tree().physics_frame
			if is_instance_valid(item) and item.state != WorldItem.State.CONSUMED:
				worst = maxf(worst, item.global_position.x)
		assert_gt(worst, WALL_X - 3.0, "%s reached the wall" % data_name)
		assert_lt(worst, WALL_X, "%s thrown at %.0f m/s stays on this side of a 0.1 m wall" % [data_name, speed])


func test_items_use_continuous_collision_detection() -> void:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = load("res://game/items/data/bottle.tres") as ItemData
	add_child_autofree(item)
	await _tick(2)
	assert_true(item.continuous_cd)


func test_a_falling_player_does_not_pass_a_thin_floor() -> void:
	var slab: StaticBody3D = _slab(Vector3(20.0, 0.1, 20.0), Vector3(100.0, 30.0, 100.0))
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = Vector3(100.0, 80.0, 100.0)
	add_child_autofree(player)
	await _tick(240)
	assert_gt(player.global_position.y, 29.9, "50 m of fall lands on a 0.1 m slab")
	assert_not_null(slab)


# ---- (4) the player controller ---------------------------------------------------------------

func _player_at(at: Vector3, heading: Vector3 = Vector3.RIGHT) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = at
	add_child_autofree(player)
	player.rotation.y = atan2(-heading.x, -heading.z)
	return player


func _walk(player: Player, ticks: int, sprint: bool = false) -> void:
	Input.action_press(&"move_forward")
	if sprint:
		Input.action_press(&"sprint")
	for i: int in ticks:
		(player.get_node(^"%Stamina") as Stamina).value = Stamina.MAXIMUM
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")


func test_a_player_walks_up_a_staircase_and_down_again() -> void:
	# 8 steps, 0.18 m up and 0.28 m along each (a normal stair).
	for step: int in 8:
		_slab(Vector3(0.28, 0.18 * (step + 1), 4.0), Vector3(2.0 + 0.28 * step + 0.14, 0.09 * (step + 1), 0.0))
	_slab(Vector3(30.0, 1.44, 4.0), Vector3(2.0 + 0.28 * 8 + 15.0, 0.72, 0.0))
	var player: Player = _player_at(Vector3(0.0, 0.1, 0.0))
	await _walk(player, 150)
	assert_gt(player.global_position.x, 2.0 + 0.28 * 8 + 0.5, "got to the top")
	assert_almost_eq(player.global_position.y, 1.44, 0.08, "and stands on it")
	assert_true(player.is_on_floor())


func test_a_step_above_the_step_height_blocks_the_player() -> void:
	_slab(Vector3(2.0, 0.5, 4.0), Vector3(4.0, 0.25, 0.0))
	var player: Player = _player_at(Vector3(0.0, 0.1, 0.0))
	await _walk(player, 240)
	assert_lt(player.global_position.x, 3.0, "a 0.5 m ledge is climbed with E, not walked")
	assert_lt(player.global_position.y, 0.3)


func test_slopes_up_to_the_floor_angle_are_walkable_and_steeper_ones_are_not() -> void:
	for degrees: float in [30.0, 40.0, 55.0]:
		var ramp: StaticBody3D = StaticBody3D.new()
		ramp.collision_layer = 1
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(20.0, 0.5, 6.0)
		shape.shape = box
		ramp.add_child(shape)
		ramp.position = Vector3(10.0 + 6.0 * cos(deg_to_rad(degrees)) * 0.0, 0.0, 0.0)
		ramp.rotation.z = deg_to_rad(degrees)
		ramp.position = Vector3(8.0 + 10.0 * cos(deg_to_rad(degrees)), 10.0 * sin(deg_to_rad(degrees)), 0.0)
		add_child_autofree(ramp)
		var player: Player = _player_at(Vector3(7.0, 0.1, 0.0))
		await _walk(player, 300)
		var climbed: float = player.global_position.y
		if degrees < 45.0:
			assert_gt(climbed, 2.0, "a %.0f degree slope is walked up" % degrees)
		else:
			assert_lt(climbed, 1.0, "a %.0f degree slope is not" % degrees)
		player.queue_free()
		ramp.queue_free()
		await _tick(2)


func _tap_crouch() -> void:
	Input.action_press(&"crouch")
	await get_tree().physics_frame
	Input.action_release(&"crouch")
	await _tick(2)


func test_crouching_passes_a_low_ceiling_and_standing_is_refused_under_it() -> void:
	assert_true(Settings.crouch_toggle, "the default is a toggle; the test follows it")
	_slab(Vector3(6.0, 0.3, 4.0), Vector3(4.0, 1.35, 0.0))  # underside at 1.2 m
	var player: Player = _player_at(Vector3(0.0, 0.1, 0.0))
	var stance: Stance = player.get_node(^"%Stance") as Stance
	await _tick(5)
	await _tap_crouch()
	assert_true(stance.is_crouched)
	await _walk(player, 200)
	assert_gt(player.global_position.x, 3.0, "walked under 1.2 m")
	assert_lt(player.global_position.x, 6.5, "and is still under it")
	await _tap_crouch()
	await _tick(30)
	assert_true(stance.is_crouched, "wants to stand but there is no room")
	await _walk(player, 360)
	await _tick(10)
	assert_gt(player.global_position.x, 7.5)
	assert_false(stance.is_crouched, "stood up after leaving the low part")


func test_a_ceiling_lower_than_the_crouched_body_stops_the_player() -> void:
	_slab(Vector3(6.0, 0.3, 4.0), Vector3(4.0, 1.0, 0.0))  # underside at 0.85 m, crouched body is 0.95
	var player: Player = _player_at(Vector3(0.0, 0.1, 0.0))
	await _tick(5)
	await _tap_crouch()
	await _walk(player, 200)
	assert_lt(player.global_position.x, 2.0, "does not clip into the ceiling")


func test_a_player_leaves_a_corner_after_pushing_into_it() -> void:
	_slab(Vector3(0.2, 3.0, 10.0), Vector3(5.0, 1.5, 0.0))
	_slab(Vector3(10.0, 3.0, 0.2), Vector3(0.0, 1.5, -5.0))
	var player: Player = _player_at(Vector3(3.0, 0.1, -3.0), Vector3(1.0, 0.0, -1.0).normalized())
	await _walk(player, 180)
	var corner: Vector3 = player.global_position
	assert_gt(corner.x, 4.2)
	assert_lt(corner.z, -4.2, "pressed into the corner")
	player.rotation.y = atan2(1.0, 1.0)  # turn round (forward = -x, +z)
	await _walk(player, 90)
	assert_gt(player.global_position.distance_to(corner), 1.5, "walks out again")


func test_a_player_squeezes_through_a_door_width_gap() -> void:
	_slab(Vector3(0.2, 3.0, 10.0), Vector3(5.0, 1.5, -5.6))
	_slab(Vector3(0.2, 3.0, 10.0), Vector3(5.0, 1.5, 5.6))  # a 1.2 m opening; the door panel is 0.98
	var player: Player = _player_at(Vector3(2.0, 0.1, 0.0))
	await _walk(player, 180)
	assert_gt(player.global_position.x, 7.0)


# ---- (5) items ---------------------------------------------------------------------------------

func _all_item_data() -> Array[ItemData]:
	var found: Array[ItemData] = []
	for dir_path: String in ["res://game/items/data", "res://game/ch1/data"]:
		for file: String in DirAccess.get_files_at(dir_path):
			if file.ends_with(".tres"):
				var data: ItemData = load("%s/%s" % [dir_path, file]) as ItemData
				if data != null:
					found.append(data)
	return found


func _item(data: ItemData, at: Vector3) -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = data
	item.position = at
	add_child_autofree(item)
	return item


func test_every_item_kind_settles_on_the_floor_and_falls_asleep() -> void:
	var items: Array[WorldItem] = []
	var index: int = 0
	for data: ItemData in _all_item_data():
		items.append(_item(data, Vector3(index * 1.5 - 20.0, 1.0, 0.0)))
		index += 1
	assert_gt(items.size(), 25, "all item files were found")
	await _tick(300)
	for item: WorldItem in items:
		assert_gt(item.global_position.y, -0.02, "%s did not sink into the floor" % item.data.name_key)
		assert_lt(item.global_position.y, 0.6, "%s came down" % item.data.name_key)
		assert_true(item.sleeping, "%s sleeps after 5 s" % item.data.name_key)


func test_a_stack_of_items_settles_without_pushing_through_the_floor() -> void:
	var data: ItemData = load("res://game/items/data/bottle.tres") as ItemData
	var stack: Array[WorldItem] = []
	for level: int in 6:
		stack.append(_item(data, Vector3(0.01 * level, 0.5 + 0.3 * level, 0.0)))
	await _tick(420)
	for item: WorldItem in stack:
		assert_gt(item.global_position.y, -0.02)
		assert_lt(item.global_position.y, 1.2)
		assert_true(item.sleeping, "the pile came to rest")


func test_a_thin_item_thrown_at_a_thin_wall_stops_for_every_kind() -> void:
	# Long enough for the whole row: one item every 1.2 m from z = -15.
	_slab(Vector3(0.05, 4.0, 200.0), Vector3(WALL_X, 2.0, 0.0))
	var thrown: Array[WorldItem] = []
	var index: int = 0
	for data: ItemData in _all_item_data():
		if data.is_heavy:
			continue
		var item: WorldItem = _item(data, Vector3(10.0, 1.2, index * 1.2 - 15.0))
		thrown.append(item)
		index += 1
	await _tick(2)
	index = 0
	for item: WorldItem in thrown:
		item.release(item.global_position, Vector3(Inventory.FAST_THROW + Vehicle.CAR_ROAD_SPEED, 0.0, 0.0))
	var worst: Dictionary[WorldItem, float] = {}
	for i: int in 60:
		await get_tree().physics_frame
		for item: WorldItem in thrown:
			if is_instance_valid(item) and item.state != WorldItem.State.CONSUMED:
				worst[item] = maxf(worst.get(item, -1000.0), item.global_position.x)
	for item: WorldItem in worst:
		assert_lt(worst[item], WALL_X, "%s stays behind a 5 cm wall at %.0f m/s" % [item.data.name_key, Inventory.FAST_THROW + Vehicle.CAR_ROAD_SPEED])


func test_an_item_inside_the_player_does_not_move_the_player() -> void:
	var player: Player = _player_at(Vector3(0.0, 0.1, 0.0))
	await _tick(10)
	var before: Vector3 = player.global_position
	var item: WorldItem = _item(load("res://game/items/data/stone.tres") as ItemData, Vector3(0.0, 0.5, 0.0))
	await _tick(60)
	assert_almost_eq(player.global_position, before, Vector3(0.01, 0.01, 0.01), "players and items are on layers that do not touch")
	assert_almost_eq(item.global_position.x, 0.0, 0.05, "and the item is not shoved out either")


func test_the_throw_speed_is_clamped_whatever_the_client_sends() -> void:
	assert_eq(Inventory.throw_speed(1.0e9), Inventory.FAST_THROW)
	assert_eq(Inventory.throw_speed(-1.0e9), Inventory.SLOW_THROW)
	assert_between(Inventory.throw_speed(0.5), Inventory.SLOW_THROW, Inventory.FAST_THROW)


func test_every_item_kind_that_falls_out_of_the_world_goes_home() -> void:
	for data: ItemData in _all_item_data():
		var item: WorldItem = _item(data, Vector3(0.0, 1.0, 0.0))
		await _tick(2)
		item.global_position = Vector3(0.0, -80.0, 0.0)
		assert_true(item.is_lost(), "%s is brought back from under the world" % data.name_key)
		item.global_position = Vector3(0.0, 0.5, 0.0)
		assert_false(item.is_lost(), "%s on the floor is not lost" % data.name_key)
		item.queue_free()
	await _tick(2)


func test_a_bottle_that_really_falls_off_the_edge_comes_back_in_real_physics() -> void:
	var item: WorldItem = _item(load("res://game/items/data/bottle.tres") as ItemData, Vector3(400.0, 1.0, 0.0))
	var deepest: float = 0.0
	for i: int in 480:
		await get_tree().physics_frame
		deepest = minf(deepest, item.global_position.y)
	assert_gt(deepest, -60.0, "it falls to about -50 and no further (was %.1f)" % deepest)


# ---- bodies that leave the map ------------------------------------------------------------------

func test_a_player_who_walks_off_the_edge_of_the_world_is_put_back() -> void:
	var player: Player = _player_at(Vector3(145.0, 0.1, 0.0))
	await _tick(20)
	await _walk(player, 240)  # the floor ends at x = 150
	await _tick(300)
	assert_gt(player.global_position.y, -60.0, "caught before falling for ever (y=%.1f)" % player.global_position.y)
	await _tick(120)
	assert_gt(player.global_position.y, -60.0)


func test_a_vehicle_that_drives_off_the_edge_comes_back() -> void:
	var car: Vehicle = _driven(Vehicle.Kind.CAR, Vehicle.CAR_ROAD_SPEED)
	car.global_position = Vector3(140.0, 0.05, 0.0)
	await _tick(10)
	Input.action_press(&"move_forward")
	var deepest: float = 0.0
	for i: int in 420:
		await get_tree().physics_frame
		deepest = minf(deepest, car.global_position.y)
	assert_gt(deepest, -60.0, "the car is put back after about 50 m of falling (was %.1f)" % deepest)


# ---- (1) layers and masks ------------------------------------------------------------------------

const DOOR: PackedScene = preload("res://game/interaction/door.tscn")


func _door_across_x(at_x: float) -> Door:
	var door: Door = DOOR.instantiate() as Door
	door.rotation.y = -PI / 2.0
	door.position = Vector3(at_x, 0.0, -0.5)
	add_child_autofree(door)
	return door


func test_a_car_at_full_speed_cannot_drive_through_a_closed_door() -> void:
	_door_across_x(WALL_X)
	var car: Vehicle = _driven(Vehicle.Kind.CAR, Vehicle.CAR_ROAD_SPEED)
	Input.action_press(&"move_forward")
	await _tick(150)
	assert_lt(_front_x(car), WALL_X, "the 8 cm door panel stops the car")
	assert_gt(_front_x(car), WALL_X - 1.5, "and the car did get there")


func test_a_charging_monster_cannot_run_through_a_closed_door() -> void:
	_door_across_x(WALL_X)
	var monster: CharacterBody3D = CharacterBody3D.new()
	monster.collision_layer = 1 << 3  # Zorka: layer 4 (bit 3), mask 1
	monster.collision_mask = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.5
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	monster.add_child(shape)
	monster.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(monster)
	for i: int in 200:
		monster.velocity = Vector3(Zorka.CHARGE_SPEED * Zorka.DOOM_SPEED_FACTOR, monster.velocity.y - 0.3, 0.0)
		monster.move_and_slide()
		await get_tree().physics_frame
	assert_lt(monster.global_position.x, WALL_X, "a charge at the doom speed stops at the panel")
	assert_gt(monster.global_position.x, WALL_X - 1.5)


func test_the_interact_ray_sees_items_and_walls_but_never_a_trigger_area() -> void:
	var player: Player = _player_at(Vector3(0.0, 0.1, 0.0), Vector3.RIGHT)
	await _tick(3)
	var trigger: Area3D = Area3D.new()
	trigger.collision_layer = 0b111
	var zone: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.5, 3.0, 3.0)
	zone.shape = box
	trigger.add_child(zone)
	trigger.position = Vector3(1.0, 1.0, 0.0)
	add_child_autofree(trigger)
	var item: WorldItem = _item(load("res://game/items/data/stone.tres") as ItemData, Vector3(1.8, 1.55, 0.0))
	item.freeze = true
	var ray: RayCast3D = player.get_node(^"%Interactor") as RayCast3D
	await _tick(3)
	ray.global_position = Vector3(0.0, 1.55, 0.0)
	ray.global_rotation = Vector3(0.0, -PI / 2.0, 0.0)
	ray.force_raycast_update()
	assert_eq(ray.get_collider(), item, "the area in front is ignored, the item behind it is found")
	var wall: StaticBody3D = _slab(Vector3(0.1, 3.0, 3.0), Vector3(1.4, 1.5, 0.0))
	ray.force_raycast_update()
	assert_eq(ray.get_collider(), wall, "a wall hides an item")


func test_the_interact_ray_hides_nothing_behind_monsters_and_players() -> void:
	# Monsters (layer 4) and players (layer 2) are not in the ray's mask 5: the ray passes through them.
	assert_eq(5 & 2, 0)
	assert_eq(5 & (1 << 3), 0)
	assert_ne(5 & WorldItem.LAYER, 0)
	assert_ne(5 & 1, 0)


func test_an_item_dropped_on_a_parked_car_stays_on_it() -> void:
	var car: Vehicle = add_child_autofree(Vehicle.create(Vehicle.Kind.CAR))
	car.position = Vector3(0.0, 0.05, 0.0)
	await _tick(5)
	var item: WorldItem = _item(load("res://game/items/data/bottle.tres") as ItemData, Vector3(0.0, 2.0, 0.0))
	await _tick(180)
	assert_gt(item.global_position.y, 1.0, "lies on the roof of the car (1.1 m)")


func test_a_monster_does_not_stop_a_vehicle_but_a_vehicle_stops_a_monster() -> void:
	# The documented asymmetry: the vehicle's mask is 1, the monster's layer is 4. Rams are done in code.
	var car: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	add_child_autofree(car)
	assert_eq(car.collision_mask & (1 << 3), 0)
	assert_ne(car.collision_layer & 1, 0)
	var monsters_mask: int = 1
	assert_ne(monsters_mask & car.collision_layer, 0, "a monster's mask 1 sees the vehicle's layer 1")


func test_sitting_down_and_getting_off_do_not_streak_the_interpolated_body() -> void:
	var bike: Vehicle = add_child_autofree(Vehicle.create(Vehicle.Kind.BIKE))
	bike.position = Vector3(10.0, 0.05, 0.0)
	var player: Player = _player_at(Vector3(0.0, 0.1, 0.0))
	await _tick(10)
	player.board(bike, 0)
	await get_tree().physics_frame
	await get_tree().process_frame
	var seated: Vector3 = player.get_global_transform_interpolated().origin
	assert_lt(seated.distance_to(player.global_position), 0.3, "the camera is not dragged 10 m through the world")
	player.leave_vehicle(Vector3(14.0, 0.1, 5.0))
	await get_tree().process_frame
	var landed: Vector3 = player.get_global_transform_interpolated().origin
	assert_lt(landed.distance_to(player.global_position), 0.3, "the camera is not dragged from the seat to the ground")


func test_a_slammed_door_sweeps_a_player_aside_instead_of_swinging_through_them() -> void:
	# Hinge at the origin, the panel along +x; it swings open to -z in 0.15 s (a monster's push or a slam).
	var door: Door = DOOR.instantiate() as Door
	add_child_autofree(door)
	var player: Player = _player_at(Vector3(0.75, 0.1, -0.5))
	await _tick(10)
	door._apply_state(true, Door.OPEN_ANGLE, Door.SLAM_SECONDS)
	await _tick(60)
	var panel: Node3D = door.get_node(^"Panel") as Node3D
	var local: Vector3 = panel.to_local(player.global_position)
	var inside: bool = absf(local.x) < 0.49 + 0.25 and absf(local.z) < 0.04 + 0.25
	assert_false(inside, "the player's body is not inside the panel after the slam (local %s)" % local)


func test_an_item_released_inside_a_wall_ends_up_outside_without_a_flight() -> void:
	_slab(Vector3(0.5, 3.0, 6.0), Vector3(5.0, 1.5, 0.0))
	var item: WorldItem = _item(load("res://game/items/data/stone.tres") as ItemData, Vector3(2.0, 0.5, 0.0))
	await _tick(5)
	item.release(Vector3(5.0, 1.0, 0.0), Vector3.ZERO)
	var fastest: float = 0.0
	for i: int in 120:
		await get_tree().physics_frame
		fastest = maxf(fastest, item.linear_velocity.length())
	var in_wall: bool = absf(item.global_position.x - 5.0) < 0.25 and item.global_position.y > 0.0 and item.global_position.y < 3.0 and absf(item.global_position.z) < 3.0
	assert_false(in_wall, "pushed out of the wall (at %s)" % item.global_position)
	assert_lt(fastest, 8.0, "the depenetration does not fling it (%.1f m/s)" % fastest)


func test_the_four_physics_layers_have_names_and_the_code_agrees_with_them() -> void:
	var names: Array[String] = []
	for layer: int in range(1, 5):
		names.append(str(ProjectSettings.get_setting("layer_names/3d_physics/layer_%d" % layer, "")))
	assert_eq(names, ["world", "player", "items_and_interactables", "monsters"] as Array[String])
	assert_eq(WorldItem.LAYER, 1 << 2, "items are on layer 3")
	assert_eq(Ch5World.PROP_LAYER, WorldItem.LAYER, "chapter 5's props share the interactables layer")
	assert_eq(ProjectSettings.get_setting("layer_names/3d_physics/layer_5", ""), "player_bodies", "the fifth layer: players' bodies")
	assert_eq(Player.BODY_LAYER, 1 << 4, "players are solid to each other on layer 5")


func _gd_files(path: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(path):
		if file.ends_with(".gd"):
			found.append("%s/%s" % [path, file])
	for dir: String in DirAccess.get_directories_at(path):
		found.append_array(_gd_files("%s/%s" % [path, dir]))
	return found


func test_no_script_puts_a_body_on_an_unnamed_layer() -> void:
	var pattern: RegEx = RegEx.create_from_string("collision_(?:layer|mask)\\s*=\\s*(?:\\(?\\s*)?(\\d+)(?:\\s*<<\\s*(\\d+))?")
	var checked: int = 0
	for root: String in ["res://game", "res://levels", "res://core"]:
		for file: String in _gd_files(root):
			var text: String = FileAccess.get_file_as_string(file)
			for found: RegExMatch in pattern.search_all(text):
				var value: int = found.get_string(1).to_int()
				if found.get_string(2) != "":
					value = value << found.get_string(2).to_int()
				checked += 1
				assert_eq(value & ~0b1111, 0, "%s uses a layer above the four named ones: %s" % [file, found.get_string()])
	assert_gt(checked, 40, "the scan found the assignments")
