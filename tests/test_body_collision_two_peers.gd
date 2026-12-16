extends GutTest
## Two peers over ENet in one process (each its own branch and physics world): the client walks into the host's body
## and stops at it on its own screen, where that body is only a copy moved by snapshots; the host sees the two apart too.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
## Two player capsules (radius 0.3) meet at 0.6 m between their middles; this much give for the physics margin.
const CAPSULES_MEET: float = 0.56

var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer
var _client_id: int = 0


func before_each() -> void:
	_host = _session("Host")
	_client = _session("Client")
	var port: int = 20000 + randi() % 9000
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
	await wait_until(func() -> bool: return _client_api.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	_client_id = _client_api.get_unique_id()
	for side: SubViewport in [_host, _client]:
		_build_world(side)


func after_each() -> void:
	# The bodies leave while their sessions still run, so each synchronizer is let go by its own session.
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		if is_instance_valid(side):
			paths.append(side.get_path())
			side.get_parent().remove_child(side)
			side.free()
	await wait_process_frames(1)
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in [_client_api, _host_api]:
		if api != null and api.multiplayer_peer != null:
			api.multiplayer_peer.close()
	await wait_process_frames(2)


## A branch with its own physics world.
func _session(session_name: String) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = session_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	return view


func _build_world(side: SubViewport) -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	side.add_child(ground)
	for peer: int in [1, _client_id]:
		var player: Player = PLAYER_SCENE.instantiate() as Player
		player.name = str(peer)
		player.character = 1
		side.add_child(player)
		# The host stands 2.5 m in front of the client, who faces him.
		player.global_position = Vector3(0.0, 0.0, -2.5 if peer == 1 else 0.0)


func _player(side: SubViewport, peer: int) -> Player:
	return side.get_node(str(peer)) as Player


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func test_the_client_stops_at_the_hosts_body_on_both_screens() -> void:
	# Input is shared by the two sessions in one process: only the client's body may walk.
	_player(_host, 1).input_locked = true
	await wait_seconds(0.3)
	Input.action_press(&"move_forward")
	await wait_seconds(1.5)
	Input.action_release(&"move_forward")
	await wait_seconds(0.5)
	var walker: Player = _player(_client, _client_id)
	var host_copy: Player = _player(_client, 1)
	assert_lt(walker.global_position.z, -1.0, "the client walked up to the host")
	assert_gt(_flat(walker.global_position, host_copy.global_position), CAPSULES_MEET, "and stopped at his body on the client's screen")
	var host_view: float = _flat(_player(_host, 1).global_position, _player(_host, _client_id).global_position)
	assert_gt(host_view, CAPSULES_MEET, "the host sees them apart too")
	assert_almost_eq(_player(_host, 1).global_position.z, -2.5, 0.01, "the host was not pushed")
