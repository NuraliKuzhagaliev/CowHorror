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


func test_the_way_out_of_a_monster_is_the_shortest_side_and_ends_inside_the_catch() -> void:
	var cow: Transform3D = Transform3D.IDENTITY
	var half: Vector2 = Vector2(0.55, 1.4)
	assert_eq(BodySeparation.way_out(Vector3(3.0, 0.0, 0.0), cow, half, 1.5), Vector3.ZERO, "far away: nothing")
	var side: Vector3 = BodySeparation.way_out(Vector3(0.5, 0.0, 0.2), cow, half, 1.5)
	assert_almost_eq(side, Vector3(0.35, 0.0, 0.0), Vector3.ONE * 0.001, "out across her flank, to 0.85 m")
	var front: Vector3 = BodySeparation.way_out(Vector3(0.0, 0.0, -1.2), cow, half, 1.5)
	assert_almost_eq(front, Vector3(0.0, 0.0, -0.25), Vector3.ONE * 0.001, "out past her head, only to 1.45 m: inside her 1.5 m reach")
	var turned: Transform3D = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	var flank: Vector3 = BodySeparation.way_out(Vector3(0.0, 0.0, -0.5), turned, half, 1.5)
	assert_almost_eq(flank, Vector3(0.0, 0.0, -0.35), Vector3.ONE * 0.001, "her box turns with her")
	var farmer: Vector3 = BodySeparation.way_out(Vector3(0.7, 0.0, 0.0), cow, Vector2(0.45, 0.45), 2.0)
	assert_almost_eq(farmer.length(), 0.05, 0.001, "the farmer keeps a player 0.75 m off, well inside his 2 m grab")


func test_sliding_out_drops_the_move_inward_and_caps_the_push() -> void:
	var push: Vector3 = Vector3(0.0, 0.0, 0.2)
	var into: Vector3 = BodySeparation.slide_out(Vector3(1.0, 0.0, -3.0), push, 1.0 / 60.0)
	assert_almost_eq(into.x, 1.0, 0.001, "the move along her side stays")
	assert_almost_eq(into.z, BodySeparation.PUSH_SPEED, 0.001, "nothing goes in; out at the capped speed")
	assert_eq(BodySeparation.slide_out(Vector3(1.0, 0.0, 2.0), Vector3.ZERO, 1.0 / 60.0), Vector3(1.0, 0.0, 2.0), "outside: untouched")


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


func test_a_player_cannot_walk_into_a_cow_and_stays_in_her_reach() -> void:
	_floor()
	var cow: Zorka = _still_cow(Vector3(0.0, 0.0, -3.0), 0.0)
	var player: Player = _player(1, Vector3.ZERO)
	Input.action_press(&"move_forward")
	await wait_seconds(2.0)
	var apart: float = _flat(player.global_position, cow.global_position)
	var half: Vector2 = BodySeparation.footprint(cow)
	assert_gt(half.y, 1.0, "her box is the long cow's")
	assert_gt(apart, cow.attack_range - BodySeparation.CATCH_MARGIN - 0.03, "the camera stayed out of her body")
	assert_lt(apart, cow.attack_range, "and the player is still in her catch range")


func test_a_cow_slides_off_a_player_and_never_pushes_him() -> void:
	_floor()
	var player: Player = _player(2, Vector3(0.0, 0.0, -1.0))
	var cow: Zorka = _still_cow(Vector3.ZERO, 0.0)
	await wait_physics_frames(1)
	var charge: Vector3 = Vector3(0.0, 0.0, -6.0)
	var kept: Vector3 = BodySeparation.keep_monster_off_players(cow, charge, 1.0 / 60.0)
	assert_gt(kept.z, 0.0, "charging into him she is turned back out instead")
	assert_lte(kept.length(), BodySeparation.PUSH_SPEED + 0.001, "softly")
	assert_almost_eq(player.global_position.z, -1.0, 0.001, "and he is not moved by it")
	player.set_dead(true)
	assert_eq(BodySeparation.keep_monster_off_players(cow, charge, 1.0 / 60.0), charge, "nobody there: she goes on")


## Even at the closest a body can come (a cow's nose at the edge of her catch, a few centimetres), the camera's near
## plane does not cut into it.
func test_the_camera_near_plane_is_closer_than_any_body_can_come() -> void:
	var player: Player = _player(1, Vector3.ZERO)
	var camera: Camera3D = player.get_node(^"%Camera") as Camera3D
	var closest_cow: float = BodySeparation.CATCH_MARGIN
	assert_lt(camera.near, closest_cow, "the near plane is inside the closest gap")
	assert_gte(camera.near, 0.02, "and not so close that depth precision suffers")


## The kill scene: the cow holds the caught player (State.HOLD) right against him; neither is pushed apart.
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
