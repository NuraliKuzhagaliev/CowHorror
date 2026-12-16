extends GutTest
## Bodies do not pass through each other: players meet other players' capsules and slide off them; a cow or the
## farmer and a player are kept apart softly (BodySeparation), never so far that the catch cannot happen; a hidden,
## riding or dead player is no obstacle.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
## Two player capsules (radius 0.3) meet at 0.6 m between their middles; this much give for the physics margin.
const CAPSULES_MEET: float = 0.56


func after_each() -> void:
	for action: StringName in [&"move_forward", &"sprint"]:
		Input.action_release(action)


func _floor() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	add_child_autofree(ground)
	ground.global_position = Vector3(0.0, -0.5, 0.0)


func _player(peer: int, at: Vector3) -> Player:
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = str(peer)
	player.character = 1
	add_child_autofree(player)
	player.global_position = at
	return player


## A cow standing still (not thinking) with her middle at `at`, turned `yaw` radians.
func _still_cow(at: Vector3, yaw: float) -> Zorka:
	var cow: Zorka = Zorka.new()
	cow.position = at
	cow.rotation.y = yaw
	add_child_autofree(cow)
	cow.process_mode = Node.PROCESS_MODE_DISABLED
	return cow


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func test_a_player_stops_at_another_players_body() -> void:
	_floor()
	var walker: Player = _player(1, Vector3.ZERO)
	var other: Player = _player(2, Vector3(0.0, 0.0, -2.0))
	assert_false(other.is_multiplayer_authority(), "the other one is someone else's body, moved by the network")
	Input.action_press(&"move_forward")
	await wait_seconds(1.5)
	assert_lt(walker.global_position.z, -1.0, "the walker went forward")
	assert_gt(_flat(walker.global_position, other.global_position), CAPSULES_MEET, "and stopped at the other body")
	assert_almost_eq(other.global_position.z, -2.0, 0.001, "without moving it")


func test_a_player_slides_past_another_player() -> void:
	_floor()
	var walker: Player = _player(1, Vector3.ZERO)
	var other: Player = _player(2, Vector3(0.15, 0.0, -1.5))
	Input.action_press(&"move_forward")
	await wait_seconds(2.0)
	assert_lt(walker.global_position.z, -2.5, "slid round the other body, not stuck on it")
	assert_gt(_flat(walker.global_position, other.global_position), CAPSULES_MEET)


func test_a_hidden_riding_or_dead_player_is_no_obstacle() -> void:
	_floor()
	var player: Player = _player(1, Vector3.ZERO)
	await wait_physics_frames(2)
	assert_true(player.get_collision_layer_value(5), "standing: solid to the others")
	assert_true(player.get_collision_layer_value(2), "and on the player layer for triggers")
	var spot: HideSpot = HideSpot.new()
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	spot.add_child(interactable)
	spot.position = Vector3(5.0, 0.0, 0.0)
	add_child_autofree(spot)
	player.hiding.begin(spot, 0)
	await wait_physics_frames(2)
	assert_false(player.get_collision_layer_value(5), "hidden: no body to bump into")
	player.hiding.reset()
	player.global_position = Vector3.ZERO
	await wait_physics_frames(2)
	assert_true(player.get_collision_layer_value(5), "out again: solid")
	player.is_climbing = true
	await wait_physics_frames(1)
	assert_false((player.get_node(^"Sync") as PlayerSync).net_solid, "climbing: the owner tells the others it is not solid")
	player.is_climbing = false
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child_autofree(bike)
	bike.global_position = Vector3(3.0, 0.0, 0.0)
	bike.occupants[0] = 1
	player.board(bike, 0)
	await wait_physics_frames(2)
	assert_false(player.get_collision_layer_value(5), "riding: no body to bump into")
	assert_true(player.get_collision_layer_value(2), "still a player to triggers and monsters")
	bike.occupants[0] = 0
	player.leave_vehicle(Vector3(0.0, 0.0, 2.0))
	await wait_physics_frames(2)
	assert_true(player.get_collision_layer_value(5), "off the bike: solid again")
	player.set_dead(true)
	assert_eq(player.collision_layer, 0, "dead: nothing")
	player.set_dead(false)
	await wait_physics_frames(2)
	assert_true(player.get_collision_layer_value(5), "back: solid again")


func test_a_monster_holding_a_caught_player_stays_where_it_is_next_to_him() -> void:
	_floor()
	var cow: Zorka = _still_cow(Vector3(0.0, 0.0, -0.4), 0.0)
	cow.state = Zorka.State.HOLD
	var player: Player = _player(1, Vector3.ZERO)
	var stand: Vector3 = player.global_position
	assert_eq(BodySeparation.keep_monster_off_players(cow, Vector3.ZERO, 1.0 / 60.0), Vector3.ZERO, "she is not pushed off him")
	await wait_physics_frames(30)
	assert_almost_eq(_flat(player.global_position, stand), 0.0, 0.01, "he is not pushed out of her")
	assert_almost_eq(cow.global_position, Vector3(0.0, 0.0, -0.4), Vector3.ONE * 0.001, "she stays put")
	cow.state = Zorka.State.CHASE
	await wait_physics_frames(30)
	assert_gt(_flat(player.global_position, cow.global_position), 0.8, "once she lets go, they come apart again")


## Every cow form and the farmer, while hunting: the zone never reaches past the catch, from any side, so a sidestep
## cannot dodge a charge; while not hunting it keeps the eye off her box ends.
func test_the_zone_stays_inside_the_catch_while_hunting_and_off_her_box_otherwise() -> void:
	var boxes: Array[Vector3] = []
	for stage: int in ZorkaClips.BOX_SIZE:
		boxes.append(ZorkaClips.BOX_SIZE[stage])
	boxes.append(ZorkaClips.FOLDED_BOX)
	var reaches: Array[float] = []
	reaches.resize(boxes.size())
	reaches.fill(Zorka.ATTACK_RANGE)
	boxes.append(Vector3(0.9, 1.8, 0.9))
	reaches.append(Farmer.GRAB_RANGE)
	for i: int in boxes.size():
		var half: Vector2 = Vector2(boxes[i].x, boxes[i].z) / 2.0
		var cap: float = reaches[i] - BodySeparation.CATCH_MARGIN
		for step: int in 72:
			var angle: float = TAU * step / 72.0
			var at_reach: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * (cap + 0.005)
			assert_lte(BodySeparation.exit(at_reach, Transform3D.IDENTITY, half, cap).w, 0.0, "box %s: nobody is pushed off at the catch edge" % boxes[i])
		var past_end: Vector3 = Vector3(0.0, 0.0, half.y + 0.25)
		assert_gt(BodySeparation.exit(past_end, Transform3D.IDENTITY, half, INF).w, 0.0, "box %s: not hunting, the eye stays off her end" % boxes[i])
		assert_gt(BodySeparation.exit(Vector3(half.x + 0.25, 0.0, 0.0), Transform3D.IDENTITY, half, INF).w, 0.0, "box %s: and off her flank" % boxes[i])


func test_a_charge_still_gores_a_player_off_her_line() -> void:
	# She charges straight along -Z; he stands 0.5 m to the side. She slides along the zone and ends inside her reach.
	var half: Vector2 = Vector2(0.55, 1.4)
	var cap: float = Zorka.ATTACK_RANGE - BodySeparation.CATCH_MARGIN
	var victim: Vector3 = Vector3(0.5, 0.0, -6.0)
	var cow: Transform3D = Transform3D.IDENTITY
	var nearest: float = INF
	for tick: int in 120:
		var way: Vector4 = BodySeparation.exit(victim, cow, half, cap)
		var velocity: Vector3 = BodySeparation.slide_out(Vector3(0.0, 0.0, -6.0), Vector4(-way.x, -way.y, -way.z, way.w), 1.0 / 60.0)
		cow.origin += velocity / 60.0
		nearest = minf(nearest, _flat(cow.origin, victim))
	assert_lt(nearest, Zorka.ATTACK_RANGE, "the catch range is reached")


func test_the_way_out_and_the_slide() -> void:
	var half: Vector2 = Vector2(0.55, 1.4)
	assert_eq(BodySeparation.exit(Vector3(3.0, 0.0, 0.0), Transform3D.IDENTITY, half, INF), Vector4.ZERO, "far away: nothing")
	var flank: Vector4 = BodySeparation.exit(Vector3(0.5, 0.0, 0.2), Transform3D.IDENTITY, half, INF)
	assert_almost_eq(Vector3(flank.x, flank.y, flank.z), Vector3.RIGHT, Vector3.ONE * 0.001, "out across her flank")
	assert_almost_eq(flank.w, 0.35, 0.001, "to 0.85 m")
	var turned: Vector4 = BodySeparation.exit(Vector3(0.0, 0.0, -0.5), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO), half, INF)
	assert_almost_eq(Vector3(turned.x, turned.y, turned.z), Vector3.FORWARD, Vector3.ONE * 0.001, "her box turns with her")
	var edge: Vector4 = BodySeparation.exit(Vector3(0.86, 0.0, 0.0), Transform3D.IDENTITY, half, INF)
	assert_lt(edge.w, 0.0, "just outside, within the skin")
	var resting: Vector3 = BodySeparation.slide_out(Vector3(-2.0, 0.0, 1.0), edge, 1.0 / 60.0)
	assert_almost_eq(resting, Vector3(0.0, 0.0, 1.0), Vector3.ONE * 0.001, "at the edge: no step in, no push, the rest of the move stays")
	var pushed: Vector3 = BodySeparation.slide_out(Vector3(-2.0, 0.0, 0.0), flank, 1.0 / 60.0)
	assert_almost_eq(pushed.x, BodySeparation.PUSH_SPEED, 0.001, "inside: out at the capped speed")


func test_a_monster_on_another_floor_is_not_in_the_way() -> void:
	var upstairs: Node3D = Node3D.new()
	var below: Node3D = Node3D.new()
	add_child_autofree(upstairs)
	add_child_autofree(below)
	upstairs.global_position = Vector3(0.3, 2.8, 0.0)
	assert_false(BodySeparation.is_near(upstairs, below), "a floor up is not near")
	upstairs.global_position = Vector3(0.3, 0.4, 0.0)
	assert_true(BodySeparation.is_near(upstairs, below), "a step up is")


func test_a_player_cannot_walk_into_a_cow() -> void:
	_floor()
	var cow: Zorka = _still_cow(Vector3(0.0, 0.0, -3.5), 0.0)
	var player: Player = _player(1, Vector3.ZERO)
	Input.action_press(&"move_forward")
	await wait_seconds(2.0)
	var half: Vector2 = BodySeparation.footprint(cow)
	var apart: float = _flat(player.global_position, cow.global_position)
	assert_gt(apart, half.y + BodySeparation.PLAYER_RADIUS - BodySeparation.EDGE_SKIN - 0.01, "not hunting: the eye stays off her end")


func test_a_hunting_cow_keeps_a_player_in_her_reach() -> void:
	_floor()
	var cow: Zorka = _still_cow(Vector3(0.0, 0.0, -3.5), 0.0)
	cow.state = Zorka.State.CHASE
	var player: Player = _player(1, Vector3.ZERO)
	Input.action_press(&"move_forward")
	await wait_seconds(2.0)
	var apart: float = _flat(player.global_position, cow.global_position)
	assert_lt(apart, cow.attack_range, "he can be caught")
	assert_gt(apart, cow.attack_range - BodySeparation.CATCH_MARGIN - BodySeparation.EDGE_SKIN - 0.01, "and is not inside her")


func test_a_cow_slides_off_a_player_and_never_pushes_him() -> void:
	_floor()
	var player: Player = _player(2, Vector3(0.0, 0.0, -1.0))
	var cow: Zorka = _still_cow(Vector3.ZERO, 0.0)
	await wait_physics_frames(1)
	var charge: Vector3 = Vector3(0.0, 0.0, -6.0)
	var kept: Vector3 = BodySeparation.keep_monster_off_players(cow, charge, 1.0 / 60.0)
	assert_gt(kept.z, 0.0, "walking into him she is turned back out instead")
	assert_lte(kept.length(), BodySeparation.PUSH_SPEED + 0.001, "softly")
	assert_almost_eq(player.global_position.z, -1.0, 0.001, "and he is not moved by it")
	player.set_dead(true)
	assert_eq(BodySeparation.keep_monster_off_players(cow, charge, 1.0 / 60.0), charge, "nobody there: she goes on")


func test_a_teammate_standing_in_a_doorway_traps_nobody() -> void:
	_floor()
	for side: float in [-0.75, 0.75]:
		var wall: StaticBody3D = StaticBody3D.new()
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(0.6, 3.0, 6.0)
		shape.shape = box
		wall.add_child(shape)
		add_child_autofree(wall)
		wall.global_position = Vector3(side, 1.5, -2.0)
	var walker: Player = _player(1, Vector3.ZERO)
	var blocker: Player = _player(2, Vector3(0.0, 0.0, -2.0))
	Input.action_press(&"move_forward")
	await wait_seconds(3.0)
	Input.action_release(&"move_forward")
	assert_lt(walker.global_position.z, -3.0, "pressed on through the teammate in the 0.9 m gap")
	assert_almost_eq(blocker.global_position.z, -2.0, 0.001, "who was not pushed")
	await wait_seconds(0.8)
	assert_true(walker.get_collision_mask_value(5), "clear of him: solid again")
	assert_true(walker.get_collision_layer_value(5))


func test_two_players_put_on_one_spot_ease_apart_instead_of_being_shoved() -> void:
	_floor()
	var walker: Player = _player(1, Vector3.ZERO)
	var other: Player = _player(2, Vector3(0.1, 0.0, 0.0))
	await wait_physics_frames(6)
	assert_lt(_flat(walker.global_position, Vector3.ZERO), 0.15, "not shoved out: eased, at most 1 m/s")
	assert_false(walker.get_collision_mask_value(5), "inside another: passing through")
	await wait_seconds(1.5)
	assert_gt(_flat(walker.global_position, other.global_position), 0.45, "drifted out of him by itself")
	assert_almost_eq(other.global_position, Vector3(0.1, 0.0, 0.0), Vector3(0.001, 0.1, 0.001), "the other body is only moved by its own peer")
	assert_true(walker.get_collision_mask_value(5), "and is solid again")
