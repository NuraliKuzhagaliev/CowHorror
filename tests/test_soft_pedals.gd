extends GutTest
## "Hold Ctrl to pedal softly": whoever obeys the hint is quiet soon, also with the forward key still down, whatever the
## crouch setting is, and also as a guest.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
## The pace a rider comes through the corn with when the hint is given (m/s), and how soon it has to be quiet (seconds).
const COMES_AT: float = 6.4
const SOON: float = 1.5

var _toggle_before: bool = true


func before_each() -> void:
	_toggle_before = Settings.crouch_toggle


func after_each() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"crouch", &"jump"]:
		Input.action_release(action)
	Settings.crouch_toggle = _toggle_before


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


## A rider in the saddle of a bike that rolls already.
func _rider(parent: Node, peer: int, at_speed: float) -> Vehicle:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike1"
	bike.max_speed = SteppeStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
	parent.add_child(bike)
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	parent.add_child(player)
	bike.occupants[0] = peer
	bike.set_multiplayer_authority(peer)
	player.board(bike, 0)
	bike.speed = at_speed
	return bike


func _world() -> Node3D:
	return add_child_autofree(Node3D.new()) as Node3D


func test_the_key_slows_the_bike_with_the_pedals_still_held(is_toggle: bool = use_parameters([false, true])) -> void:
	Settings.crouch_toggle = is_toggle
	var world: Node3D = _world()
	_ground(world)
	var bike: Vehicle = _rider(world, 1, COMES_AT)
	await wait_physics_frames(3)
	Input.action_press(&"move_forward")
	Input.action_press(&"crouch")
	await wait_physics_frames(int(SOON * 60.0))
	assert_lt(bike.speed, FieldHunt.QUIET, "quiet for her")
	await wait_physics_frames(120)
	assert_between(bike.speed, Vehicle.SOFT_PEDALS - 0.6, Vehicle.SOFT_PEDALS + 0.1, "and it rolls on softly")
	Input.action_release(&"crouch")
	await wait_physics_frames(90)
	assert_gt(bike.speed, 5.0, "let go it is an ordinary ride again")
	var player: Player = bike.get_parent().get_node(^"1") as Player
	player.leave_vehicle(bike.exit_point(0))
	await wait_physics_frames(5)
	assert_false((player.get_node(^"%Stance") as Stance).is_crouched, "nobody gets off crouched")


func test_down_a_slope_it_is_quiet_too() -> void:
	var world: Node3D = _world()
	_ground(world, -0.08)
	var bike: Vehicle = _rider(world, 1, COMES_AT)
	await wait_physics_frames(10)
	assert_lt(bike.slope_rise(), -0.05, "the way goes down")
	Input.action_press(&"move_forward")
	Input.action_press(&"crouch")
	await wait_physics_frames(int(SOON * 60.0) + 30)
	assert_lt(bike.speed, FieldHunt.QUIET)


func test_from_standing_the_soft_pedals_move_it() -> void:
	var world: Node3D = _world()
	_ground(world)
	var bike: Vehicle = _rider(world, 1, 0.0)
	await wait_physics_frames(3)
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	await wait_physics_frames(120)
	assert_between(bike.speed, 2.2, FieldHunt.QUIET)


func test_without_the_key_nothing_is_slower() -> void:
	var world: Node3D = _world()
	_ground(world)
	var bike: Vehicle = _rider(world, 1, COMES_AT)
	await wait_physics_frames(3)
	Input.action_press(&"move_forward")
	await wait_physics_frames(120)
	assert_almost_eq(bike.speed, bike.max_speed, 0.1)


## The guest's own game slows the guest's bike, and the host, who listens for her, measures it.
func test_a_guest_who_obeys_is_quiet_for_the_host() -> void:
	var sides: Array[SubViewport] = []
	var apis: Array[SceneMultiplayer] = []
	var port: int = 20000 + randi() % 9000
	for index: int in 2:
		var view: SubViewport = SubViewport.new()
		view.name = "Soft%d" % index
		view.own_world_3d = true
		view.size = Vector2i(64, 64)
		add_child(view)
		var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
		assert_eq(peer.create_server(port, 4) if index == 0 else peer.create_client("127.0.0.1", port), OK)
		var api: SceneMultiplayer = SceneMultiplayer.new()
		api.multiplayer_peer = peer
		get_tree().set_multiplayer(api, view.get_path())
		sides.append(view)
		apis.append(api)
	await wait_until(func() -> bool: return apis[1].multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	var bikes: Array[Vehicle] = []
	for side: SubViewport in sides:
		_ground(side)
		bikes.append(_rider(side, apis[1].get_unique_id(), COMES_AT))
	Input.action_press(&"move_forward")
	Input.action_press(&"crouch")
	await wait_physics_frames(int(SOON * 60.0) + 30)
	assert_lt(bikes[1].speed, FieldHunt.QUIET, "at the guest's")
	var from: Vector3 = bikes[0].global_position
	await wait_physics_frames(60)
	var pace: float = from.distance_to(bikes[0].global_position)
	assert_between(pace, 1.5, FieldHunt.QUIET, "what the host sees of it in a second")
	var paths: Array[NodePath] = []
	for side: SubViewport in sides:
		paths.append(side.get_path())
		remove_child(side)
		side.free()
	await wait_process_frames(1)
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in apis:
		api.multiplayer_peer.close()
	await wait_process_frames(2)
