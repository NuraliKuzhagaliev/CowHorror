extends GutTest
## A friend who is close to breaking is seen to be, and one who is thrown down lies there and pushes himself up: from the
## one number his own machine sends about his body.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")


func before_each() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	body.add_child(shape)
	add_child_autofree(body)
	body.global_position = Vector3(0.0, -0.5, 0.0)


func _player(peer: int) -> Player:
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = str(peer)
	player.character = 1
	add_child_autofree(player)
	return player


## Another peer's body, shown from what comes over the network.
func _show(player: Player, bits: int, crouched: bool, seconds: float) -> void:
	var sync: PlayerSync = player.get_node(^"Sync") as PlayerSync
	var left: float = seconds
	while left > 0.0:
		sync.net_body = bits
		sync.net_crouched = crouched
		sync.net_position = Vector3(0.0, 0.0, 0.0)
		sync._on_synchronized()
		await get_tree().physics_frame
		left -= 1.0 / 60.0


func _head_height(player: Player) -> float:
	var pose: InteractionPose = player.animator.pose_modifier()
	var skeleton: Skeleton3D = pose.get_skeleton()
	var seen: Array[float] = []
	var look: Callable = func() -> void: seen.append((skeleton.global_transform * skeleton.get_bone_global_pose(pose.rig.head)).origin.y)
	skeleton.skeleton_updated.connect(look)
	await wait_process_frames(2)
	skeleton.skeleton_updated.disconnect(look)
	return seen[-1]


func test_the_levels_of_the_bar() -> void:
	assert_eq([0.0, 29.0, 30.0, 49.0, 50.0, 74.0, 75.0, 100.0].map(PlayerSync.fear_level), [0, 0, 1, 1, 2, 2, 3, 3])


func test_a_made_up_number_does_no_harm() -> void:
	var friend: Player = _player(2)
	await _show(friend, 0x7fffff00 | 15, true, 0.1)
	var sync: PlayerSync = friend.get_node(^"Sync") as PlayerSync
	assert_eq(sync.net_body, 15)
	assert_eq(sync.shown_fear(), 3)


func test_fear_is_seen_in_the_body() -> void:
	var friend: Player = _player(2)
	await _show(friend, PlayerSync.BODY_STANDS, false, 1.0)
	var calm: float = await _head_height(friend)
	await _show(friend, PlayerSync.BODY_STANDS | (3 << PlayerSync.BODY_FEAR), false, 1.4)
	assert_eq(friend.gait.fear, 3)
	var afraid: float = await _head_height(friend)
	gut.p("the head is at %.3f m calm, %.3f m afraid" % [calm, afraid])
	assert_lt(afraid, calm - 0.03, "bent")
	await _show(friend, PlayerSync.BODY_STANDS, false, 1.2)
	assert_almost_eq(await _head_height(friend), calm, 0.02, "and upright again")


func test_a_friend_thrown_down_lies_and_gets_up() -> void:
	var friend: Player = _player(2)
	await _show(friend, PlayerSync.BODY_STANDS, false, 0.5)
	await _show(friend, PlayerSync.BODY_STANDS | PlayerSync.BODY_LIES, true, 0.25)
	assert_lt(await _head_height(friend), 0.5, "on the ground in a quarter of a second")
	await _show(friend, PlayerSync.BODY_STANDS | PlayerSync.BODY_LIES, true, 0.5)
	await _show(friend, PlayerSync.BODY_STANDS, true, Stance.RISES_FOR)
	await _show(friend, PlayerSync.BODY_STANDS, false, 0.3)
	assert_gt(await _head_height(friend), 1.3, "up again 0.3 s after")


func test_ones_own_knock_goes_out_and_ends() -> void:
	var own: Player = _player(1)
	await wait_seconds(0.3)
	var sync: PlayerSync = own.get_node(^"Sync") as PlayerSync
	assert_true(sync.says_it_stands())
	own.knock.rpc_id(1, Vector3(0.0, 0.5, 2.0), 1.3)
	await wait_seconds(0.3)
	assert_true(sync.says_it_lies())
	assert_eq(own.gait.flat, 1.0)
	await wait_seconds(0.8)
	assert_false(sync.says_it_lies(), "pushing up already")
	await wait_seconds(0.6)
	assert_eq(own.gait.flat, 0.0)
	assert_eq(own.gait.crawl, 0.0)


func test_a_saddle_ends_the_fall() -> void:
	var own: Player = _player(1)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	add_child_autofree(bike)
	own.knock.rpc_id(1, Vector3.ZERO, 1.5)
	await wait_seconds(0.4)
	assert_gt(own.gait.flat, 0.9)
	bike.seat(own)
	await wait_seconds(0.2)
	assert_eq(own.gait.flat, 0.0, "back in a saddle is back up")
