extends GutTest
## The place in each dream that leads astray (DreamTrap): how it takes one, that it goes on for ever, and the way out of it.


func after_each() -> void:
	Input.action_release(&"move_forward")
	Input.action_release(&"move_back")


func _dream(theme: int) -> Dream:
	var dream: Dream = Dream.create(theme, 11, [-1] as Array[int])
	add_child_autofree(dream)
	await wait_physics_frames(3)
	dream.friends.finish()
	dream.scares.is_quiet = true
	return dream


## The middle of a piece with a trap in it, the sleeper beside it.
func _beside_trap(dream: Dream) -> Vector3:
	for reach: int in range(2, 9):
		for x: int in range(-reach, reach + 1):
			for z: int in range(-reach, reach + 1):
				if dream.world.scenery.is_trap_piece(Vector2i(x, z)):
					var middle: Vector3 = Vector3(x, 0.0, z) * DreamScenery.PIECE
					dream.walker.frozen = true
					dream.walker.place(middle + Vector3(0.0, 0.1, 6.5))
					await wait_physics_frames(60)
					dream.walker.frozen = false
					return middle
	fail_test("no trap near the start of %s" % dream.theme)
	return Vector3.INF


func test_round_a_trap_the_ground_is_whole() -> void:
	for theme: StringName in [&"bridge", &"field", &"tree"]:
		var scenery: DreamScenery = DreamScenery.create(theme, 21)
		var traps: int = 0
		for x: int in range(-8, 9):
			for z: int in range(-8, 9):
				if scenery.is_trap_piece(Vector2i(x, z)):
					traps += 1
					for off: Vector2 in [Vector2.ZERO, Vector2(8.5, 0.0), Vector2(-8.0, 8.0), Vector2(3.0, -8.5)]:
						assert_gt(scenery.holes.distance(x * 16.0 + off.x, z * 16.0 + off.y), 0.0, theme)
		assert_gt(traps, 10, theme)
		scenery.holes.spare(Vector3(100.0, 0.0, 60.0))
		assert_gt(scenery.holes.distance(104.0, 66.0), 0.0)


func test_the_stairs_go_down_for_ever_and_up_only_once() -> void:
	var dream: Dream = await _dream(0)
	var middle: Vector3 = await _beside_trap(dream)
	var stairs: DreamTrapStairs = dream.trap as DreamTrapStairs
	var walker: DreamWalker = dream.walker
	# Down the first flight, on the left.
	walker.place(middle + Vector3(-0.75, 0.1, 2.3))
	walker.rotation.y = 0.0
	Input.action_press(&"move_forward")
	await wait_until(func() -> bool: return stairs.is_in, 3.0)
	assert_true(stairs.is_in)
	assert_true(dream.way.is_waiting, "no marks meanwhile")
	await wait_until(func() -> bool: return walker.position.y < -1.4, 3.0)
	assert_almost_eq(walker.position.y, -1.5, 0.15, "the first landing")
	Input.action_release(&"move_forward")
	var lowest: float = 0.0
	for landing: int in 6:
		walker.place(middle + Vector3(0.0, -DreamTrapStairs.STOREY * 2.0 - 1.45, -2.4))
		await wait_physics_frames(6)
		lowest = minf(lowest, walker.position.y)
		assert_true(walker.is_on_floor(), "lifted onto the same landing")
	assert_eq(stairs.loops, 6)
	assert_almost_eq(lowest, -DreamTrapStairs.STOREY - 1.5, 0.15)
	assert_false(dream.is_over)
	walker.place(middle + Vector3(0.0, 0.1, 2.4))
	await wait_physics_frames(3)
	assert_false(stairs.is_in, "out")
	assert_false(dream.way.is_waiting)
	assert_eq(dream.world.falls_from, DreamWorld.FALL_DEPTH)


func test_the_hall_behind_the_door_lets_one_fall_slowly_and_out_at_the_bottom() -> void:
	var dream: Dream = await _dream(1)
	dream.walker.place(Vector3(-20.0, 0.1, -16.0))
	await wait_until(func() -> bool: return dream.way.right_place().is_finite(), 10.0)
	var way: DreamWayHouse = dream.way as DreamWayHouse
	var house: DreamHouse = dream.world.scenery as DreamHouse
	var key: Vector3i = house.standing().keys().filter(func(one: Vector3i) -> bool: return one.y == -1 and not house.kinds.has(one))[0]
	house.set_kind(key, DreamDoor.Kind.TRAP)
	assert_almost_eq(house.doors[key]._hinge.rotation.y, DreamDoor.AJAR, 0.001, "ajar")
	for style: int in 2:
		dream.walker.place(way._place_of(key, -0.45) + Vector3.UP * 0.1)
		dream.walker.rotation.y = 0.0 if key.z < 0 else PI
		await wait_until(func() -> bool: return dream.trap.is_in, 3.0)
		assert_true(dream.trap.is_in)
		var hall: Vector3 = (dream.trap as DreamTrapRoom)._hall.position
		assert_gt(dream.walker.position.y, hall.y + 9.0, "up under the ceiling")
		Input.action_press(&"move_forward")
		var fastest: float = 0.0
		for tick: int in 240:
			await wait_physics_frames(1)
			fastest = maxf(fastest, -dream.walker.velocity.y)
		Input.action_release(&"move_forward")
		assert_almost_eq(dream.walker.position.y, hall.y, 0.2, "down")
		assert_between(fastest, 4.0, DreamTrapRoom.FALL_SPEED + 0.1)
		assert_false(dream.is_over)
		dream.walker.place(hall + DreamTrapRoom.LOW_DOOR + Vector3(-0.45, 0.1, 0.0))
		dream.walker.rotation.y = -PI / 2.0
		await wait_until(func() -> bool: return not dream.trap.is_in, 3.0)
		assert_false(dream.trap.is_in)
		assert_almost_eq(dream.walker.position.y, 0.05, 0.2, "in the corridor again")
		assert_true(house.is_in_corridor(dream.walker.position))
		assert_eq(house.kinds.get(key, DreamDoor.Kind.LOCKED), DreamDoor.Kind.LOCKED)
		dream.trap._rests = 0.0
		house.set_kind(key, DreamDoor.Kind.TRAP)
		await wait_seconds(1.0)


func test_the_tree_over_the_corn_is_elsewhere_for_who_looks_away() -> void:
	var dream: Dream = await _dream(3)
	var middle: Vector3 = await _beside_trap(dream)
	var corn: DreamTrapCorn = dream.trap as DreamTrapCorn
	dream.walker.place(middle + Vector3(0.0, 0.1, 3.0))
	await wait_physics_frames(3)
	assert_true(corn.is_in)
	assert_true(dream.world.scenery.is_swallowed)
	var tree: Vector3 = corn._tree.position
	_look_at(dream, tree)
	await wait_seconds(DreamTrapCorn.MOVES_AFTER + 0.4)
	assert_eq(corn._tree.position, tree, "looked at it stays")
	dream.walker.rotation.y += PI
	await wait_seconds(DreamTrapCorn.MOVES_AFTER + 0.2)
	assert_ne(corn._tree.position, tree, "looked away, it is somewhere else")
	dream.walker.place(corn._tree.position + Vector3(5.0, 0.1, 0.0))
	await wait_physics_frames(3)
	assert_false(corn.is_in)
	assert_false(dream.world.scenery.is_swallowed)
	assert_false(dream.way.is_waiting)
	await wait_physics_frames(5)
	assert_true(dream.walker.is_on_floor(), "and stands on whole ground")


func _look_at(dream: Dream, at: Vector3) -> void:
	var to: Vector3 = at - dream.walker.position
	dream.walker.rotation.y = atan2(-to.x, -to.z)


func test_out_of_the_ring_leads_only_going_backwards_with_the_eyes_on_the_lantern() -> void:
	var dream: Dream = await _dream(2)
	var middle: Vector3 = await _beside_trap(dream)
	var ring: DreamTrapRing = dream.trap as DreamTrapRing
	dream.walker.place(middle + Vector3(0.0, 0.1, 3.0))
	await wait_physics_frames(3)
	assert_true(ring.is_in)
	# Along a path, as one goes: it leads into the ring again.
	dream.walker.place(middle + Vector3(0.0, 0.1, 20.0))
	dream.walker.rotation.y = PI
	await wait_seconds(0.5)
	assert_true(ring.is_in)
	assert_eq(ring.loops, 1)
	assert_almost_eq(ring._middle, middle + Vector3(0.0, 0.0, DreamTrapRing.APART), Vector3.ONE * 0.01)
	# The scarecrows come nearer where one does not look.
	dream.walker.place(ring._middle + Vector3(0.0, 0.1, 1.0))
	dream.walker.rotation.y = 0.0
	await wait_seconds(1.5)
	assert_lt(Array(ring._off).min(), DreamTrapRing.RING - 0.5)
	assert_eq(Array(ring._off).max(), DreamTrapRing.RING)
	# Backwards.
	dream.walker.place(ring._middle + Vector3(0.0, 0.1, 4.0))
	dream.walker.rotation.y = 0.0
	Input.action_press(&"move_back")
	await wait_until(func() -> bool: return not ring.is_in, 6.0)
	Input.action_release(&"move_back")
	assert_false(ring.is_in, "out")
	assert_false(dream.way.is_waiting)
	assert_false(dream.is_over)


func test_the_place_goes_on_rotting_in_a_trap_and_the_scale_loses_nothing_for_it() -> void:
	var dream: Dream = await _dream(3)
	var middle: Vector3 = await _beside_trap(dream)
	var value: float = dream.scale_of_it.value
	dream.walker.place(middle + Vector3(0.0, 0.1, 3.0))
	await wait_physics_frames(3)
	var known_for: float = dream.scale_of_it.known_for
	await wait_seconds(1.0)
	assert_gt(dream.scale_of_it.known_for, known_for + 0.8)
	assert_eq(dream.scale_of_it.value, value)
