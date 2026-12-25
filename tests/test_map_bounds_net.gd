extends GutTest
## A host and a client in one process (ENet over localhost, each with its own World3D): both build the same walls,
## the host alone brings the client's player back, and the client's "I am pushing" reaches the host.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")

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
		_build(side)


func after_each() -> void:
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


func _session(session_name: String) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = session_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	return view


func _build(side: SubViewport) -> void:
	var level: Node3D = Node3D.new()
	level.name = "Level"
	side.add_child(level)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	level.add_child(ground)
	var config: MapBoundsConfig = MapBoundsConfig.new()
	config.outline = PackedVector2Array([Vector2(-20.0, -20.0), Vector2(20.0, -20.0), Vector2(20.0, 20.0), Vector2(-20.0, 20.0)])
	config.fallback_spawn = Vector3(0.0, 0.1, 0.0)
	MapBounds.add_to(level, config)
	for peer: int in [1, _client_id]:
		var player: Player = PLAYER_SCENE.instantiate() as Player
		player.name = str(peer)
		player.character = 1
		player.position = Vector3(0.0 if peer == 1 else 2.0, 0.1, 0.0)
		side.add_child(player)


func _player(side: SubViewport, peer: int) -> Player:
	return side.get_node(str(peer)) as Player


func _bounds(side: SubViewport) -> MapBounds:
	return side.get_node(^"Level/MapBounds") as MapBounds


func test_both_peers_build_the_same_walls() -> void:
	assert_eq(_bounds(_host).ring, _bounds(_client).ring)
	assert_eq(_bounds(_host).body.get_child_count(), _bounds(_client).body.get_child_count())


func test_the_host_brings_back_a_client_that_left_the_map() -> void:
	await wait_seconds(MapBounds.START_QUIET_SECONDS + 1.0)
	var own: Player = _player(_client, _client_id)
	own.global_position = Vector3(-6.0, 0.05, 4.0)
	await wait_seconds(1.0)
	watch_signals(own)
	own.global_position = Vector3(-6.0, -30.0, 4.0)
	await wait_seconds(1.5)
	assert_signal_not_emitted(own, "message_requested")
	assert_not_null(_client.get_node_or_null(^"Level/UnderMap"), "the one who fell sees it")
	assert_null(_host.get_node_or_null(^"Level/UnderMap"), "and nobody else")
	assert_lt(own.global_position.distance_to(Vector3(-6.0, 0.0, 4.0)), 1.0, "the client's own body is back")
	assert_lt(_player(_host, _client_id).global_position.distance_to(own.global_position), 0.5, "and the host sees it there")


func test_the_clients_pushing_reaches_the_host_only_as_the_sender() -> void:
	await wait_seconds(0.5)
	_bounds(_client).report_push()
	await wait_seconds(0.5)
	var seen: Dictionary = _bounds(_host).get(&"_push_age") as Dictionary
	assert_true(seen.has(_client_id))
	assert_false(seen.has(1), "nothing for the host's own player")


func test_the_host_alone_judges_a_clients_fall() -> void:
	for side: SubViewport in [_host, _client]:
		var falls: FallWatch = FallWatch.new()
		falls.config = _bounds(side).config
		falls.config.lethal_fall = 5.0
		side.add_child(falls)
		watch_signals(falls)
		falls.name = "Falls"
	var own: Player = _player(_client, _client_id)
	for fall: Vector2 in [Vector2(4.0, 0.0), Vector2(7.0, 1.0)]:
		# Held in the air until the judge has got used to the new place.
		own.set_physics_process(false)
		own.global_position = Vector3(-6.0, fall.x, 4.0)
		await wait_seconds(1.2)
		own.velocity = Vector3.ZERO
		own.set_physics_process(true)
		await wait_seconds(2.0)
		assert_signal_emit_count(_host.get_node(^"Falls"), "fell", int(fall.y), "from %d m" % int(fall.x))
	assert_signal_not_emitted(_client.get_node(^"Falls"), "fell")
	var parameters: Array = get_signal_parameters(_host.get_node(^"Falls"), "fell")
	assert_eq(parameters[0], _player(_host, _client_id))


func test_a_client_who_says_it_is_stuck_is_moved_by_the_host_and_not_twice_at_once() -> void:
	await wait_seconds(MapBounds.START_QUIET_SECONDS + 0.5)
	var own: Player = _player(_client, _client_id)
	var before: Vector3 = own.global_position
	var hosts_place: Vector3 = _player(_host, 1).global_position
	watch_signals(own)
	_bounds(_client).ask_unstuck()
	await wait_seconds(0.8)
	assert_signal_emitted_with_parameters(own, "message_requested", [MapBounds.MSG_STUCK])
	assert_between(own.global_position.distance_to(before), 0.5, 4.0, "beside, not far away")
	assert_almost_eq(_player(_host, 1).global_position, hosts_place, Vector3.ONE * 0.1, "nobody else is moved")
	var after: Vector3 = own.global_position
	_bounds(_client).ask_unstuck()
	await wait_seconds(0.8)
	assert_signal_emitted_with_parameters(own, "message_requested", [MapBounds.MSG_UNSTUCK_WAIT])
	assert_almost_eq(own.global_position, after, Vector3.ONE * 0.1)


func test_nobody_frees_themselves_from_a_monsters_hands_or_from_death() -> void:
	await wait_seconds(MapBounds.START_QUIET_SECONDS + 0.5)
	var seen: Player = _player(_host, _client_id)
	assert_true(_bounds(_host).may_be_freed(seen))
	seen.is_asleep = true
	assert_false(_bounds(_host).may_be_freed(seen), "asleep")
	seen.is_asleep = false
	var hands: CarrySeat = CarrySeat.new()
	seen.carrier = hands
	assert_false(_bounds(_host).may_be_freed(seen), "carried")
	seen.carrier = null
	hands.free()
	seen.is_dead = true
	assert_false(_bounds(_host).may_be_freed(seen), "dead")
	seen.is_dead = false
