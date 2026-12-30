extends GutTest
## "Two rings means: I'm here": the bell says how its rider is, Arman answers each of them, also a guest; and a hill is rolled
## down with the feet still.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TICK: float = 1.0 / 60.0

var _sides: Array[SubViewport] = []
var _apis: Array[SceneMultiplayer] = []


func after_each() -> void:
	for action: StringName in [&"move_forward", &"bike_bell"]:
		Input.action_release(action)
	var paths: Array[NodePath] = []
	for side: SubViewport in _sides:
		paths.append(side.get_path())
		remove_child(side)
		side.free()
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in _apis:
		api.multiplayer_peer.close()
	_sides.clear()
	_apis.clear()
	await wait_process_frames(2)


func _ground(parent: Node, slope: float = 0.0) -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 400.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	ground.rotation.x = slope
	parent.add_child(ground)


func _rider(parent: Node, peer: int, at_speed: float) -> Vehicle:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike%d" % peer
	bike.max_speed = RiversideStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
	bike.position.x = 0.0 if peer == 1 else 3.0
	parent.add_child(bike)
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	parent.add_child(player)
	bike.occupants[0] = peer
	bike.set_multiplayer_authority(peer)
	player.board(bike, 0)
	bike.speed = at_speed
	return bike


## Arman in the saddle, with his bell.
func _arman(parent: Node) -> ArmanBell:
	var friend: RoadFriend = RoadFriend.new()
	friend.name = "Friend"
	friend.position = Vector3(6.0, 0.0, 0.0)
	parent.add_child(friend)
	return ArmanBell.create(parent, friend)


func _world() -> Node3D:
	return add_child_autofree(Node3D.new()) as Node3D


# ---- the hill -----------------------------------------------------------------------------------------------------------

func test_level_ground_and_uphill_slow_a_bike_as_ever() -> void:
	assert_eq(VehicleRules.coast_drag(3.0, 0.0), 3.0)
	assert_eq(VehicleRules.coast_drag(3.0, 0.1), 3.0)
	assert_eq(VehicleRules.coast_drag(3.0, -0.01), 3.0, "nobody rolls on what looks level")
	assert_almost_eq(VehicleRules.coast_drag(3.0, -0.07), VehicleRules.COAST_DRAG, 0.001)


func test_a_hill_is_rolled_down_without_pedalling_and_never_as_fast_as_a_crash() -> void:
	for sine: float in [0.05, 0.07, 0.12, 0.25]:
		var world: Node3D = _world()
		_ground(world, -asin(sine))
		var bike: Vehicle = _rider(world, 1, 2.0)
		await wait_physics_frames(8)
		var fastest: float = 0.0
		var feet: float = 0.0
		for step: int in 6:
			await wait_physics_frames(60)
			fastest = maxf(fastest, bike.speed)
			feet = maxf(feet, bike.controls.y)
		gut.p("a slope of %.2f: %.1f m/s" % [sine, fastest])
		assert_gt(fastest, 3.5, "it rolls by itself on %.2f" % sine)
		assert_lt(fastest, Vehicle.CRASH_SPEED - 0.1)
		assert_eq(feet, 0.0, "without a turn of the pedals")
		world.free()


## Who sits on it and waits stays where they are; one push on the pedals and the hill does the rest.
func test_one_push_is_enough() -> void:
	var world: Node3D = _world()
	_ground(world, -0.07)
	var bike: Vehicle = _rider(world, 1, 0.0)
	await wait_physics_frames(60)
	assert_lt(absf(bike.speed), 0.1, "nobody has pushed yet")
	Input.action_press(&"move_forward")
	await wait_physics_frames(12)
	Input.action_release(&"move_forward")
	await wait_physics_frames(300)
	assert_gt(bike.speed, 3.0)


func test_a_bike_let_go_on_a_hill_stays_there() -> void:
	var world: Node3D = _world()
	_ground(world, -0.07)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	world.add_child(bike)
	await wait_physics_frames(10)
	var from: Vector3 = bike.global_position
	await wait_physics_frames(90)
	assert_lt(bike.global_position.distance_to(from), 0.2)


# ---- the voices ---------------------------------------------------------------------------------------------------------

func test_it_rings_as_its_rider_is() -> void:
	var world: Node3D = _world()
	var player: Player = _rider(world, 1, 0.0).get_parent().get_node(^"1") as Player
	assert_eq(BikeBell.voice_of(player), BikeBell.Voice.CALM)
	var stamina: Stamina = player.get_node(^"%Stamina") as Stamina
	stamina.value = 20.0
	assert_eq(BikeBell.voice_of(player), BikeBell.Voice.HURRIED, "out of breath")
	player.shaken_left = 5.0
	assert_eq(BikeBell.voice_of(player), BikeBell.Voice.WEAK, "after a fall, or the locusts")
	player.vehicle.is_outing = true
	for number: int in 400:
		player._physics_process(TICK)
	assert_eq(BikeBell.voice_of(player), BikeBell.Voice.CALM, "in the saddle one gets one's breath back")
	assert_eq(BikeBell.voice_from(99), BikeBell.Voice.CALM, "nonsense from the network")
	for voice: BikeBell.Voice in BikeBell.TAKES:
		assert_true(AiSfx.SETS.has(BikeBell.TAKES[voice]))


# ---- his answer ---------------------------------------------------------------------------------------------------------

func test_he_answers_each_of_them_once_a_ring() -> void:
	var world: Node3D = _world()
	var bell: ArmanBell = _arman(world)
	bell.set_physics_process(false)
	var bikes: Array[Vehicle] = [_rider(world, 1, 0.0), _rider(world, 2, 0.0)]
	watch_signals(bell)
	bikes[0]._sound_signal(1, BikeBell.Voice.CALM)
	bikes[1]._sound_signal(2, BikeBell.Voice.WEAK)
	assert_signal_emit_count(bell, "rung", 2)
	for step: int in 240:
		bell._physics_process(TICK)
	assert_signal_emit_count(bell, "answered", 2, "both, one after the other")
	for number: int in 20:
		bell.heard_bell(bikes[0], 1, BikeBell.Voice.CALM)
		bell._physics_process(0.1)
	for step: int in 240:
		bell._physics_process(TICK)
	assert_lte(int(get_signal_emit_count(bell, "answered")), 5, "whoever hammers on it is not answered every time")
	bell.answers = false
	bell.heard_bell(bikes[0], 1, BikeBell.Voice.CALM)
	for step: int in 240:
		bell._physics_process(TICK)
	assert_signal_emitted_with_parameters(bell, "rung", [1, BikeBell.Voice.CALM])
	assert_lte(int(get_signal_emit_count(bell, "answered")), 5, "there is nobody to answer")


func test_a_stranger_cannot_ring_somebody_elses_bell() -> void:
	var world: Node3D = _world()
	var bell: ArmanBell = _arman(world)
	watch_signals(bell)
	_rider(world, 1, 0.0)._sound_signal(7, BikeBell.Voice.CALM)
	assert_signal_not_emitted(bell, "rung")


## The guest presses the key: the host hears it, he answers, and the guest hears him.
func test_a_guest_rings_and_is_answered() -> void:
	var port: int = 20000 + randi() % 9000
	for index: int in 2:
		var view: SubViewport = SubViewport.new()
		view.name = "Bell%d" % index
		view.own_world_3d = true
		view.size = Vector2i(64, 64)
		add_child(view)
		_sides.append(view)
		var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
		assert_eq(peer.create_server(port, 4) if index == 0 else peer.create_client("127.0.0.1", port), OK)
		var api: SceneMultiplayer = SceneMultiplayer.new()
		api.multiplayer_peer = peer
		get_tree().set_multiplayer(api, view.get_path())
		_apis.append(api)
	await wait_until(func() -> bool: return _apis[1].multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	var guest: int = _apis[1].get_unique_id()
	var bells: Array[ArmanBell] = []
	var bikes: Array[Vehicle] = []
	for side: SubViewport in _sides:
		_ground(side)
		bells.append(_arman(side))
		bikes.append(_rider(side, guest, 0.0))
	await wait_physics_frames(5)
	watch_signals(bells[0])
	watch_signals(bells[1])
	var rider: Player = _sides[1].get_node(str(guest)) as Player
	rider.shaken_left = 30.0
	bikes[1].ring(rider)
	await wait_seconds(0.3)
	assert_signal_emitted_with_parameters(bells[0], "rung", [guest, BikeBell.Voice.WEAK])
	assert_signal_not_emitted(bells[1], "rung")
	var before: int = get_tree().get_node_count_in_group(Sfx.GROUP)
	await wait_seconds(ArmanBell.AFTER)
	assert_signal_emit_count(bells[0], "answered", 1)
	assert_gte(get_tree().get_node_count_in_group(Sfx.GROUP) - before, 2, "heard on both machines")
