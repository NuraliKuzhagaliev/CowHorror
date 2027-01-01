extends GutTest
## The bikes of the party over the network (TeamBikes): a host and a guest in one process, as in test_mug_net.gd. The same ones
## stand on both sides, also for whoever joins later.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer
var _port: int = 0


func before_each() -> void:
	_host = _session("Host")
	_port = 21000 + randi() % 8000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(_port, 4), OK)
	_host_api = SceneMultiplayer.new()
	_host_api.multiplayer_peer = server
	get_tree().set_multiplayer(_host_api, _host.get_path())
	_place(_host)


func after_each() -> void:
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		if side != null and is_instance_valid(side):
			paths.append(side.get_path())
			side.get_parent().remove_child(side)
			side.free()
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in [_client_api, _host_api]:
		if api != null and api.multiplayer_peer != null:
			api.multiplayer_peer.close()
	_client = null
	_client_api = null
	await wait_process_frames(2)


func _session(session_name: String) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = session_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	return view


func _place(side: SubViewport) -> void:
	for index: int in 4:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = TeamBikes.NAME % index
		bike.position = Vector3(1.5 * index, 0.0, 0.0)
		side.add_child(bike)
		bike.set_physics_process(false)
	var world: Node3D = Node3D.new()
	world.name = "World"
	side.add_child(world)
	var made: TeamBikes = TeamBikes.new()
	made.name = TeamBikes.NODE_NAME
	made._level = world
	for index: int in 4:
		made._bikes.append(side.get_node(TeamBikes.NAME % index) as Vehicle)
	side.add_child(made)
	made.set_physics_process(false)


func _add(side: SubViewport, peer: int) -> void:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	side.add_child(player)
	player.set_physics_process(false)


func _team(side: SubViewport) -> TeamBikes:
	return side.get_node(NodePath(TeamBikes.NODE_NAME)) as TeamBikes


func _join() -> int:
	_client = _session("Client")
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", _port), OK)
	_client_api = SceneMultiplayer.new()
	_client_api.multiplayer_peer = joiner
	get_tree().set_multiplayer(_client_api, _client.get_path())
	_place(_client)
	await wait_until(func() -> bool: return _host_api.get_peers().size() == 1, 5.0)
	var peer: int = _client_api.get_unique_id()
	for side: SubViewport in [_host, _client]:
		_add(side, 1)
		_add(side, peer)
	await wait_seconds(0.2)
	return peer


func test_a_guest_sees_the_same_ones_and_gets_their_own() -> void:
	# Not simply the first ones: the host's is the third.
	_team(_host)._apply_used.rpc(4)
	await _join()
	assert_eq(_team(_client)._mask(), 4, "whoever joins later is told")
	_team(_host).settle()
	await wait_seconds(0.3)
	assert_eq(_team(_host).used().size(), 2)
	assert_eq(_team(_client)._mask(), _team(_host)._mask())


func test_a_guest_decides_nothing() -> void:
	await _join()
	_team(_client).settle(true)
	_team(_client).set_state({"used": 15})
	assert_eq(_team(_client)._mask(), _team(_host)._mask())
