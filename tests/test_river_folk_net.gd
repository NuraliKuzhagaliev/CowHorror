extends GutTest
## The man on the walkway over the network: a host and a guest in one process (as in test_mug_net.gd). He stands where the host
## has him, stops when the host says so, and a guest whose copy is off glides after without ever walking backwards.

var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer


func before_each() -> void:
	_host = _session("Host")
	_client = _session("Client")
	var port: int = 21000 + randi() % 8000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	_host_api = SceneMultiplayer.new()
	_host_api.multiplayer_peer = server
	get_tree().set_multiplayer(_host_api, _host.get_path())
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	_client_api = SceneMultiplayer.new()
	_client_api.multiplayer_peer = joiner
	get_tree().set_multiplayer(_client_api, _client.get_path())
	RiverFolk.create(_level(_client))


func after_each() -> void:
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		paths.append(side.get_path())
		side.get_parent().remove_child(side)
		side.free()
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in [_client_api, _host_api]:
		api.multiplayer_peer.close()
	await wait_process_frames(2)


func _session(session_name: String) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = session_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	var level: Node3D = Node3D.new()
	level.name = "Level"
	view.add_child(level)
	return view


func _level(side: SubViewport) -> Node3D:
	return side.get_node(^"Level") as Node3D


func _folk(side: SubViewport) -> RiverFolk:
	return side.get_node(^"Level/RiverFolk") as RiverFolk


func _meet() -> void:
	RiverFolk.create(_level(_host))
	await wait_until(func() -> bool: return _host_api.get_peers().size() == 1, 5.0)


func _apart() -> float:
	return absf(_folk(_host).along - _folk(_client).along)


func test_a_copy_that_is_off_glides_to_where_the_host_has_him() -> void:
	await _meet()
	_folk(_host)._apply_walk.rpc(80.0)
	await wait_seconds(0.3)
	assert_lt(_apart(), 0.5)
	_folk(_client).along = 84.0
	_folk(_client)._told = 84.0
	var before: float = _folk(_client).along
	await wait_seconds(RiverFolk.TELLS_EVERY + 4.5)
	assert_lt(_apart(), 0.5, "behind: he hurries a little")
	_folk(_client).along -= 2.5
	_folk(_client)._told -= 2.5
	before = _folk(_client).along
	for step: int in 20:
		await wait_seconds(0.2)
		assert_lte(_folk(_client).along, before + 0.001, "never backwards")
		before = _folk(_client).along
	assert_lt(_apart(), 0.5, "ahead: he takes his time")


func test_he_stands_for_everybody_when_he_stands_for_the_host() -> void:
	await _meet()
	_folk(_host)._apply_walk.rpc(80.0)
	await wait_seconds(0.2)
	_folk(_host)._looks_left = RiverFolk.LOOKS_FOR
	await wait_seconds(0.3)
	assert_true(_folk(_client).is_standing)
	await wait_seconds(0.8)
	var at: float = _folk(_client).along
	await wait_seconds(0.4)
	assert_almost_eq(_folk(_client).along, at, 0.05, "he stands")
	assert_lt(_apart(), 0.3)
	await wait_seconds(RiverFolk.LOOKS_FOR)
	assert_false(_folk(_client).is_standing)
	assert_lt(_folk(_client).along, at - 0.2, "and goes on")


## A rider tears past the guest's copy only: that is for the host to see.
func test_a_guest_stops_him_for_nobody_by_itself() -> void:
	await _meet()
	_folk(_host)._apply_walk.rpc(80.0)
	await wait_seconds(0.3)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	_client.add_child(bike)
	bike.set_physics_process(false)
	bike.occupants[0] = 1
	bike.speed = RiverFolk.FAST + 2.0
	bike.global_position = _folk(_client).walker.global_position + Vector3(2.0, 0.0, 0.0)
	_folk(_host).walker.global_position += Vector3.UP * 100.0
	_folk(_client)._walk(0.1)
	assert_false(_folk(_client).is_standing)


func test_whoever_comes_while_he_stands_sees_him_stand_there() -> void:
	RiverFolk.create(_level(_host))
	_folk(_host).along = 60.0
	_folk(_host).is_walking = true
	_folk(_host)._looks_left = 30.0
	await wait_until(func() -> bool: return _folk(_client).is_walking, 5.0)
	await wait_seconds(0.2)
	assert_true(_folk(_client).is_standing)
	assert_lt(_apart(), 0.3)
