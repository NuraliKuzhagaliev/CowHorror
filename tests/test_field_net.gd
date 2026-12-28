extends GutTest
## The hunt in the field with a host and a guest in one process: the guest hears and sees the same (acts, claws, whose face
## the head goes to, the bar across the track), one who joins in the middle is told, and a guest cannot order her about.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 0.05

var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer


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
	for side: SubViewport in [_host, _client]:
		_build(side)
	await wait_seconds(0.2)


func after_each() -> void:
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		paths.append(side.get_path())
		side.get_parent().remove_child(side)
		side.free()
	await wait_process_frames(1)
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
	return view


## A flat field with a straight track along -Z, she and two people.
func _build(side: SubViewport) -> void:
	var level: Node3D = Node3D.new()
	level.name = "Level"
	side.add_child(level)
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 1400.0)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	level.add_child(floor_body)
	var cow: N1Zorka = N1Zorka.new()
	cow.name = "Cow"
	cow.visible = false
	level.add_child(cow)
	var stage: CowStage = CowStage.new(cow, func(shown: bool, at: Vector3, yaw: float) -> void:
		_show(shown, at, yaw))
	FieldRide.create(level, cow, stage, FieldRoute.through([Vector3.ZERO, Vector3(0.0, 0.0, -270.0), Vector3(0.0, 0.0, -540.0)]))
	for peer: int in [1, _client_api.get_unique_id()]:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(peer)
		side.add_child(player)
		player.set_physics_process(false)


## What the stories do by RPC.
func _show(shown: bool, at: Vector3, yaw: float) -> void:
	for side: SubViewport in [_host, _client]:
		var cow: N1Zorka = side.get_node(^"Level/Cow") as N1Zorka
		cow.visible = shown
		cow.is_kept_hidden = not shown
		cow.snap_to(at, yaw)


func _ride(side: SubViewport) -> FieldRide:
	return side.get_node(NodePath("Level/" + FieldRide.NODE_NAME)) as FieldRide


func _guest() -> int:
	return _client_api.get_unique_id()


func _put(metre: float, apart: float) -> void:
	for side: SubViewport in [_host, _client]:
		(side.get_node(^"1") as Player).global_position = Vector3(0.0, 0.05, -metre)
		(side.get_node(NodePath(str(_guest()))) as Player).global_position = Vector3(0.0, 0.05, -metre + apart)


func _team() -> Array[Player]:
	return [_host.get_node(^"1") as Player, _host.get_node(NodePath(str(_guest()))) as Player]


## Real seconds: her body and the messages take their time.
func _run(seconds: float, until: Callable = Callable()) -> void:
	var frames: int = int(seconds * 60.0)
	for frame: int in frames:
		await get_tree().physics_frame
		if _ride(_host).is_on:
			_ride(_host).tick(1.0 / 60.0, _team())
		if until.is_valid() and until.call():
			return


func _begin_over_them() -> void:
	_put(170.0, 2.0)
	var ride: FieldRide = _ride(_host)
	ride.side_of_ride = 1.0
	ride.begin(_team(), true)
	ride.hunt._enter(FieldHunt.Act.HUSH)


func test_the_guest_sees_the_same_ring_and_the_same_face() -> void:
	_begin_over_them()
	await _run(9.0, func() -> bool: return _ride(_host).hunt.act == FieldHunt.Act.OVER and _ride(_host).hunt.clock > 4.6)
	await wait_seconds(0.2)
	var here: FieldRide = _ride(_host)
	var there: FieldRide = _ride(_client)
	assert_eq(there.act, FieldHunt.Act.OVER)
	assert_not_null(there.claws)
	for index: int in 4:
		assert_almost_eq(there.claws.tip(index), here.claws.tip(index), Vector3.ONE * 0.05, "claw %d" % index)
		assert_eq(there.claws.claws[index].mode, FieldClaws.Mode.STAYS)
	assert_eq(there.watched, here.watched)
	assert_ne(there.watched, 0)
	assert_gt(there.claws.look, 0.8, "the head comes down there too")
	assert_almost_eq(there.claws._lift, here.claws._lift, 0.25)
	assert_eq(there.cow.collision_layer, 0)
	assert_true(there.cow.is_hushed)
	assert_has(there.presence.heard, "claw_near")
	assert_has(there.presence.heard, "heart")


func test_one_who_joins_in_the_middle_is_told() -> void:
	_begin_over_them()
	await _run(9.0, func() -> bool: return _ride(_host).hunt.act == FieldHunt.Act.OVER and _ride(_host).hunt.clock > 1.0)
	var there: FieldRide = _ride(_client)
	# As if it had heard nothing till now.
	there.act = FieldHunt.Act.DONE
	there.claws.leave()
	there.claws = null
	_ride(_host)._send_state(_guest())
	await wait_seconds(0.8)
	assert_eq(there.act, FieldHunt.Act.OVER)
	assert_not_null(there.claws)
	for index: int in 4:
		assert_almost_eq(there.claws.tip(index), _ride(_host).claws.tip(index), Vector3.ONE * 0.05)


func test_a_guest_cannot_order_her_about() -> void:
	_begin_over_them()
	await _run(0.5)
	var there: FieldRide = _ride(_client)
	there._apply_act.rpc(FieldHunt.Act.CHASE, true, 0)
	there._apply_event.rpc(FieldHunt.Kind.BAR, Vector3(0.0, 0.0, -100.0), 0, 0)
	await wait_seconds(0.3)
	assert_eq(_ride(_host).act, FieldHunt.Act.HUSH)
	assert_eq(_ride(_host).bar, INF)
	assert_engine_error("is not allowed on node", "the act")
	assert_engine_error("is not allowed on node", "the bar")


## The guest shines under her: the host sees the light of the guest's hand and takes the guest.
func test_the_guests_own_light_gives_the_guest_away() -> void:
	_begin_over_them()
	var taken: Array[int] = []
	_ride(_host).caught.connect(func(who: Player) -> void: taken.append(who.get_multiplayer_authority()))
	(_client.get_node(NodePath(str(_guest()))) as Player).pocket_light.shine(PocketLight.Kind.PHONE)
	await _run(9.0, func() -> bool: return not taken.is_empty())
	assert_eq(taken, [_guest()] as Array[int])


func test_the_end_is_the_end_everywhere() -> void:
	_begin_over_them()
	await _run(1.0)
	_ride(_host).stop()
	await wait_seconds(0.3)
	var there: FieldRide = _ride(_client)
	assert_eq(there.act, FieldHunt.Act.DONE)
	assert_null(there.claws)
	assert_false(there.cow.is_hushed)
	assert_eq(there.presence.hush(), -1.0)
