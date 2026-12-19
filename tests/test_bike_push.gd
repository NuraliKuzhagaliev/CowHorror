extends GutTest
## Walking a bike by the handlebar: both hands on it from either side on every character, no running, and the two
## fit through the gap in the barrier on the broken bridge while the bike stays out of the blocks.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D


var _parked: Array[Transform3D] = []


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	await wait_physics_frames(4)
	for index: int in 4:
		_parked.append(_bike(index).global_transform)


## Every test starts from the bikes as the level parked them, the others out of the way of the first.
func before_each() -> void:
	for index: int in 4:
		_bike(index).global_transform = _parked[index].translated(Vector3(0.0, 0.0, 0.0) if index == 0 else Vector3(0.0, 0.0, -6.0 * index))


func after_all() -> void:
	_level.free()


func after_each() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	for index: int in 4:
		_push(index).release()


func _bike(index: int) -> Vehicle:
	return _level.get_node("Bike%d" % index) as Vehicle


func _push(index: int) -> BikePush:
	return _bike(index).get_node(BikePush.NODE_NAME) as BikePush


func _player(character: int) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.character = character
	# Not at the origin: that is past the end of location 1 and would set off the time skip.
	player.position = Vector3(0.0, 0.0, 400.0)
	add_child_autofree(player)
	return player


## Stands the player beside bike 0 (`on` -1 = on the bike's left) and takes it.
func _take(player: Player, on: int) -> void:
	var bike: Vehicle = _bike(0)
	player.global_position = bike.global_position + bike.global_basis.x * on * 0.8
	player.rotation.y = bike.rotation.y
	assert_true(_push(0).take(player), "the bike is taken")


func test_both_hands_hold_the_handlebar_from_either_side() -> void:
	for character: int in PlayerRegistry.CHARACTERS.size():
		for on: int in [-1, 1]:
			before_each()
			var player: Player = _player(character)
			await wait_physics_frames(3)
			_take(player, on)
			assert_eq(_push(0).side, -on, "the bike is on the far side of the body from where it was taken")
			await wait_seconds(1.0)
			var animator: CharacterAnimator = player.get_node(^"%Animator") as CharacterAnimator
			var modifier: InteractionPose = animator.pose_modifier()
			var skeleton: Skeleton3D = modifier.get_skeleton()
			var names: Array[StringName] = [RideMarkers.GRIP_LEFT, RideMarkers.GRIP_RIGHT]
			for side: int in 2:
				var palm: Vector3 = skeleton.global_transform * modifier.rig.to_skeleton(modifier.hand_position[side])
				var grip: Vector3 = RideMarkers.find(_bike(0), names[side]).global_position
				var off: float = palm.distance_to(grip)
				if off > 1.0:
					gut.p("   player %s bike %s pusher %d" % [player.global_position, _bike(0).global_position, _push(0).pusher])
				gut.p("%s bike %+d hand %d: %.3f m from its grip" % [PlayerRegistry.CHARACTERS[character], -on, side, off])
				# On the bar itself, near its own end (the hand reaching across may hold a little inwards).
				var left: Vector3 = RideMarkers.find(_bike(0), RideMarkers.GRIP_LEFT).global_position
				var right: Vector3 = RideMarkers.find(_bike(0), RideMarkers.GRIP_RIGHT).global_position
				var from_bar: float = palm.distance_to(Geometry3D.get_closest_point_to_segment(palm, left, right))
				assert_lt(from_bar, 0.05, "%s, hand %d, side %d: on the handlebar" % [PlayerRegistry.CHARACTERS[character], side, -on])
				assert_lt(off, 0.13, "%s, hand %d, side %d: near its end" % [PlayerRegistry.CHARACTERS[character], side, -on])
			_push(0).release()
			player.free()


func test_no_running_and_the_bike_keeps_up() -> void:
	var player: Player = _player(0)
	await wait_physics_frames(3)
	_take(player, -1)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await wait_seconds(1.5)
	var flat: float = Vector2(player.velocity.x, player.velocity.z).length()
	assert_false(player.is_sprinting)
	assert_between(flat, 1.0, player.walk_speed * BikePush.PACE + 0.1)
	assert_lt(_bike(0).global_position.distance_to(player.global_position), 0.6)


## The barrier is a chicane of concrete blocks: finds a way through it that the walker and the bike both fit, then
## really walks it. Coordinates are (metres past the gap's marker, metres to the right of it).
func test_the_bike_and_its_walker_fit_through_the_barrier() -> void:
	var entry: Vector3 = RiversideKit.to_world(Vector3(1505.9, 9.6, -54.0))
	var way: Vector3 = (RiversideKit.to_world(Vector3(1505.7, 9.9, -40.0)) - entry).normalized()
	way = Vector3(way.x, 0.0, way.z).normalized()
	var across: Vector3 = way.cross(Vector3.UP)
	for on: int in [-1, 1]:
		var player: Player = _player(0)
		await wait_physics_frames(3)
		_take(player, on)
		var route: Array[Vector3] = _route(entry, way, across, _push(0).side)
		assert_gt(route.size(), 0, "a way through with the bike on side %d" % _push(0).side)
		if route.is_empty():
			return
		player.global_position = route[0] + Vector3.UP * 0.3
		player.rotation.y = atan2(-way.x, -way.z)
		await wait_seconds(0.5)
		Input.action_press(&"move_forward")
		var next: int = 1
		for tick: int in 1200:
			if next >= route.size():
				break
			var to: Vector3 = route[next] - player.global_position
			if Vector2(to.x, to.z).length() < 0.35:
				next += 1
				continue
			player.rotation.y = atan2(-to.x, -to.z)
			await wait_physics_frames(1)
		Input.action_release(&"move_forward")
		assert_eq(next, route.size(), "bike on side %d: stuck %.1f m past the marker at %s" % [
			_push(0).side, (player.global_position - entry).dot(way), player.global_position])
		_push(0).release()
		player.free()


## The whole narrow edge past the hole, with the pieces falling under the walker's feet on the way, and the jump down
## onto the sunken span at its end.
func test_the_bike_gets_along_the_narrow_edge_while_it_breaks() -> void:
	var from: Vector3 = RiversideKit.to_world(Vector3(1505.6, 10.7, -18.9))
	var to: Vector3 = RiversideKit.to_world(Vector3(1503.6, 9.4, -2.6))
	var way: Vector3 = to - from
	way = Vector3(way.x, 0.0, way.z).normalized()
	var across: Vector3 = way.cross(Vector3.UP)
	for on: int in [-1, 1]:
		var player: Player = _player(0)
		await wait_physics_frames(3)
		_take(player, on)
		var route: Array[Vector3] = _route(from, way, across, _push(0).side, 64)
		assert_gt(route.size(), 0, "a way along with the bike on side %d" % _push(0).side)
		if route.is_empty():
			return
		route.append(RiversideKit.to_world(Vector3(1502.6, 7.1, 0.6)))
		route.append(RiversideKit.to_world(Vector3(1500.0, 6.8, 5.0)))
		player.global_position = route[0] + Vector3.UP * 0.3
		player.rotation.y = atan2(-way.x, -way.z)
		await wait_seconds(0.5)
		Input.action_press(&"move_forward")
		var next: int = 1
		for tick: int in 2400:
			if next >= route.size():
				break
			var ahead: Vector3 = route[next] - player.global_position
			if Vector2(ahead.x, ahead.z).length() < 0.35:
				next += 1
				continue
			player.rotation.y = atan2(-ahead.x, -ahead.z)
			await wait_physics_frames(1)
		Input.action_release(&"move_forward")
		assert_eq(next, route.size(), "bike on side %d stuck at %s" % [_push(0).side, player.global_position])
		_push(0).release()
		player.free()
	assert_true(_level.collapse.has_fallen, "the edge broke on the way")


## Breadth-first search on a 0.25 m grid with the body's capsule and the bike's box, both facing along the bridge.
func _route(entry: Vector3, way: Vector3, across: Vector3, side: int, goal: int = 32) -> Array[Vector3]:
	const CELL: float = 0.25
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.4
	var box: BoxShape3D = BoxShape3D.new()
	box.size = BikePush.BOX_SIZE + Vector3(0.12, 0.0, 0.0)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 1
	query.exclude = [_bike(0).get_rid()]
	var turn: Basis = Basis(Vector3.UP, atan2(-way.x, -way.z))
	var ground: Callable = func(at: Vector3) -> Vector3:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 2.0, 1)
		var hit: Dictionary = space.intersect_ray(ray)
		return hit["position"] as Vector3 if not hit.is_empty() else Vector3.INF
	var fits: Callable = func(at: Vector3) -> bool:
		query.shape = capsule
		query.transform = Transform3D(turn, at + Vector3.UP * 1.05)
		if not space.intersect_shape(query, 1).is_empty():
			return false
		query.shape = box
		query.transform = Transform3D(turn, at + turn * Vector3(side * BikePush.SIDE, BikePush.BOX_HEIGHT, BikePush.ALONG))
		if not space.intersect_shape(query, 1).is_empty():
			return false
		var bar: BoxShape3D = BoxShape3D.new()
		bar.size = BikePush.BAR_SIZE + Vector3(0.06, 0.0, 0.06)
		query.shape = bar
		query.transform = Transform3D(
			turn, at + turn * Vector3(side * BikePush.SIDE, BikePush.BAR_HEIGHT, BikePush.ALONG + BikePush.BAR_ALONG))
		return space.intersect_shape(query, 1).is_empty()
	var from: Vector2i = Vector2i(-20, 0)
	var came: Dictionary = {from: from}
	var todo: Array[Vector2i] = [from]
	var last: Vector2i = from
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_front()
		if cell.x >= goal:
			last = cell
			break
		for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0)]:
			var near: Vector2i = cell + step
			if came.has(near) or near.x < -22 or absi(near.y) > 16:
				continue
			var at: Vector3 = ground.call(entry + way * (near.x * CELL) + across * (near.y * CELL))
			if at.is_finite() and fits.call(at):
				came[near] = cell
				todo.append(near)
	var route: Array[Vector3] = []
	if last == from:
		return route
	while last != from:
		route.push_front(ground.call(entry + way * (last.x * CELL) + across * (last.y * CELL)))
		last = came[last]
	route.push_front(ground.call(entry + way * (from.x * CELL)))
	return route


func test_taking_a_bike_gets_a_crouching_walker_up() -> void:
	var player: Player = _player(0)
	await wait_physics_frames(3)
	Input.action_press(&"crouch")
	await wait_seconds(0.6)
	_take(player, -1)
	await wait_seconds(0.6)
	Input.action_release(&"crouch")
	assert_false((player.get(&"_stance") as Stance).is_crouched)


func test_riding_onto_the_bridge_puts_the_rider_on_foot_with_the_bike() -> void:
	var player: Player = _player(0)
	await wait_physics_frames(3)
	var bike: Vehicle = _bike(1)
	bike.global_position = RiversideKit.to_world(Vector3(1505.9, 9.7, -50.0))
	player.global_position = bike.global_position
	await wait_physics_frames(2)
	bike._on_interacted(player)
	assert_true(bike.is_pushed(), "E on the bridge takes the handlebar")
	assert_eq(bike.occupants.count(0), bike.occupants.size(), "nobody sits on it")

