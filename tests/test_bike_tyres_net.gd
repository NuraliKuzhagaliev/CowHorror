extends GutTest
## A host and a guest in one process (as in test_tree_loss_net.gd): a guest who kneels at a flat tyre turns the wheel with
## their keys, whoever does not hold it cannot, and both see the same thorns, out and in.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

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
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike1"
		side.add_child(bike)
		bike.set_physics_process(false)
		for peer: int in [1, _client_api.get_unique_id()]:
			var player: Player = PLAYER.instantiate() as Player
			player.name = str(peer)
			player.position = Vector3(0.8, 0.0, 0.5) if peer != 1 else Vector3(-0.8, 0.0, 0.5)
			side.add_child(player)
			player.set_physics_process(false)
			(player.get_node(^"%Interactor") as Node).set_physics_process(false)
	await wait_seconds(0.2)


func after_each() -> void:
	Input.action_release(&"move_right")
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


func _tyres(side: SubViewport) -> BikeTyres:
	return (side.get_node(^"Bike1") as Vehicle).tyres


func _guest(side: SubViewport) -> Player:
	return side.get_node(NodePath(str(_client_api.get_unique_id()))) as Player


func test_only_the_hand_on_the_wheel_turns_it() -> void:
	_tyres(_host).puncture()
	await wait_until(func() -> bool: return _tyres(_client).state == BikeTyres.State.FLAT, 2.0)
	assert_eq(_tyres(_client).feel.holes, _tyres(_host).feel.holes, "the same thorns on both")
	for attempt: int in 10:
		_tyres(_client)._request_turn.rpc_id(1, 1.0)
	await wait_seconds(0.3)
	assert_almost_eq(_tyres(_host).feel.angle, 0.0, 0.0001, "nobody holds it")
	# The guest holds it, and presses the key.
	_tyres(_client).interactable().own_hand = _guest(_client)
	_tyres(_host).interactable().set_holding(_guest(_host), true)
	Input.action_press(&"move_right")
	await wait_seconds(0.5)
	assert_gt(absf(_tyres(_client).feel.angle), 0.5, "it answers at once here")
	assert_gt(absf(_tyres(_host).feel.angle), 0.3, "and turns at the host")
	Input.action_release(&"move_right")
	await wait_seconds(0.6)
	assert_almost_eq(_tyres(_client).feel.angle, _tyres(_host).feel.angle, 0.06, "and comes to rest at the same place")
	_tyres(_client)._request_turn.rpc_id(1, NAN)
	await wait_seconds(0.1)
	assert_true(is_finite(_tyres(_host).feel.angle))


func test_the_thorns_come_out_on_both_and_a_late_guest_finds_them_out() -> void:
	_tyres(_host).puncture()
	_tyres(_host).interactable().set_holding(_guest(_host), true)
	var feel: TyreFeel = _tyres(_host).feel
	feel.angle = wrapf(feel.palm - feel.holes[1], -PI, PI)
	await wait_until(func() -> bool: return _tyres(_client).feel != null and _tyres(_client).feel.is_out[1], 2.0)
	assert_true(_tyres(_client).feel.is_out[1])
	assert_false(_tyres(_client).feel.is_out[0])
	_tyres(_client).state = BikeTyres.State.WHOLE
	_tyres(_host).send_state(_client_api.get_unique_id())
	await wait_until(func() -> bool: return _tyres(_client).state == BikeTyres.State.FLAT, 2.0)
	assert_eq(_tyres(_client).feel.is_out, feel.is_out, "whoever comes later finds one out and one in")


## The lamp of a bike is switched by who rides it, and by nobody else.
func test_only_the_rider_switches_the_lamp() -> void:
	var here: Vehicle = _host.get_node(^"Bike1") as Vehicle
	var there: Vehicle = _client.get_node(^"Bike1") as Vehicle
	there.lamp._request_lit.rpc_id(1, false)
	await wait_seconds(0.2)
	assert_true(here.lamp.is_lit, "nobody of theirs is on it")
	here.seat(_guest(_host))
	await wait_until(func() -> bool: return there.driver() == _client_api.get_unique_id(), 2.0)
	there.lamp.press()
	await wait_until(func() -> bool: return not here.lamp.is_lit, 2.0)
	assert_false(here.lamp.is_lit)
	assert_false(there.lamp.is_lit)


## The host takes no more clicks than a thumb makes, and whoever was too quick is told how it is.
func test_the_host_takes_only_so_many_clicks_of_a_lamp() -> void:
	var here: Vehicle = _host.get_node(^"Bike1") as Vehicle
	var there: Vehicle = _client.get_node(^"Bike1") as Vehicle
	here.seat(_guest(_host))
	await wait_until(func() -> bool: return there.driver() == _client_api.get_unique_id(), 2.0)
	var changes: Array[bool] = []
	for click: int in 20:
		there.lamp._request_lit.rpc_id(1, click % 2 == 1)
		await wait_physics_frames(1)
		if changes.is_empty() or changes.back() != here.lamp.is_lit:
			changes.append(here.lamp.is_lit)
	await wait_seconds(0.2)
	assert_lte(changes.size(), 4, "20 clicks in a third of a second")
	assert_eq(there.lamp.is_lit, here.lamp.is_lit)
	assert_false(VehicleRules.takes_switch(true, true, 100000), "it is so already")
	assert_false(VehicleRules.takes_switch(false, true, VehicleRules.SWITCH_MSEC - 1))
	assert_true(VehicleRules.takes_switch(false, true, VehicleRules.SWITCH_MSEC))


func test_nobody_pumps_from_across_the_map() -> void:
	_tyres(_host).set_to(BikeTyres.State.SEALED)
	var use: Interactable = _tyres(_host).interactable()
	# The guest's own machine says where they are.
	_guest(_client).global_position = Vector3(40.0, 0.0, 0.0)
	await wait_until(func() -> bool: return _guest(_host).global_position.x > 39.0, 3.0)
	assert_gt(_guest(_host).global_position.x, 39.0)
	for press: int in 3:
		use.set_holding(_guest(_host), true)
		await wait_seconds(0.4)
		use.set_holding(_guest(_host), false)
	assert_eq(_tyres(_host)._strokes, 0)


func test_a_guest_pumps_press_by_press() -> void:
	_tyres(_host).set_to(BikeTyres.State.SEALED)
	await wait_until(func() -> bool: return _tyres(_client).state == BikeTyres.State.SEALED, 2.0)
	var use: Interactable = _tyres(_host).interactable()
	for press: int in BikeTyres.STROKES:
		use.set_holding(_guest(_host), true)
		await wait_seconds(0.05)
		use.set_holding(_guest(_host), false)
		await wait_seconds(0.35)
	await wait_until(func() -> bool: return _tyres(_client).state == BikeTyres.State.MENDED, 2.0)
	assert_eq(_tyres(_client).state, BikeTyres.State.MENDED)
