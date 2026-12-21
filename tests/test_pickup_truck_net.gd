extends GutTest
## The pickup over a real network: a host and a client in one process, each with its own multiplayer branch and its own 3D
## world, talking ENet over the loopback address.

const PORT: int = 24793
const TIMEOUT_SECONDS: float = 4.0
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")

var _ends: Array[Node] = []
var _client_id: int = 0


## One side of the session: its truck and both players as that side sees them.
class TruckSide:
	extends RefCounted
	var end: Node
	var truck: PickupTruck
	var host_player: Player
	var client_player: Player


func after_each() -> void:
	for key: StringName in [&"move_forward", &"move_left"]:
		Input.action_release(key)
	for end: Node in _ends:
		var path: NodePath = end.get_path()
		end.multiplayer.multiplayer_peer.close()
		end.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		end.free()
		get_tree().set_multiplayer(null, path)
	_ends.clear()
	await wait_process_frames(2)


func test_both_get_in_by_their_own_doors_on_both_screens() -> void:
	var sides: Array[TruckSide] = await _session(Vector3(-1.9, 0.05, 0.0), Vector3(0.4, 0.05, 3.9))
	var host: TruckSide = sides[0]
	var client: TruckSide = sides[1]
	host.truck._on_interacted(host.host_player)
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.truck, TIMEOUT_SECONDS)
	assert_eq(host.truck.occupants, [1, 0, 0, 0, 0, _client_id, 0, 0] as Array[int])
	assert_true(host.truck.moves.has(_client_id), "the host sees the client climb")
	assert_true(client.truck.moves.has(1), "and the client sees the host get in")
	await _all_sit(sides)
	assert_eq(client.truck.occupants, host.truck.occupants)
	for side: TruckSide in sides:
		assert_lt(_eye(side, side.host_player).distance_to(_eye(host, host.host_player)), 0.03, "the host's body is in the same place")
		assert_lt(_eye(side, side.client_player).distance_to(_eye(host, host.client_player)), 0.03, "and so is the client's")


func test_a_client_drives_and_the_host_rides_along() -> void:
	var sides: Array[TruckSide] = await _session(Vector3(1.9, 0.05, 0.0), Vector3(-1.9, 0.05, 0.0))
	var host: TruckSide = sides[0]
	var client: TruckSide = sides[1]
	_client_presses_e(client, host)
	host.truck._on_interacted(host.host_player)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.truck, TIMEOUT_SECONDS)
	await _all_sit(sides)
	assert_eq(host.truck.occupants.slice(0, 2), [_client_id, 1] as Array[int])
	assert_eq(host.truck.get_multiplayer_authority(), _client_id, "who drives simulates")
	for side: TruckSide in sides:
		side.truck._apply_engine(Vehicle.EngineState.RUNNING)
		side.truck.fuel.litres = 10.0
	Input.action_press(&"move_forward")
	Input.action_press(&"move_left")
	await wait_seconds(1.6)
	Input.action_release(&"move_forward")
	await wait_physics_frames(6)
	assert_gt(client.truck.global_position.length(), 3.0, "it drives")
	assert_gt(host.truck.body.steer_share(), 0.2, "the host sees the front wheels over")
	assert_almost_eq(host.truck.body.steer_share(), client.truck.body.steer_share(), 0.2)
	assert_lt(host.truck.to_local(host.host_player.global_position).distance_to(host.truck.seat_offsets[1]), 0.1, "the passenger comes along")
	Input.action_release(&"move_left")


## The client at the wheel cranks the farm's truck: with the jack still under it the client is told so; with all of it
## in, it coughs twice and runs at the third try on both screens.
func test_a_client_driver_cranks_and_hears_why_it_will_not_start() -> void:
	var sides: Array[TruckSide] = await _session(Vector3(1.9, 0.05, 0.0), Vector3(-1.9, 0.05, 0.0))
	var host: TruckSide = sides[0]
	var client: TruckSide = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.truck, TIMEOUT_SECONDS)
	await _all_sit(sides)
	var ready: Array[bool] = [false]
	for side: TruckSide in sides:
		side.truck.ignition_required = true
	host.truck.coughs_left = FarmsteadRules.COUGHS
	host.truck.fuel.litres = FarmsteadRules.PETROL_LITRES
	host.truck.can_start = func() -> bool: return ready[0]
	host.truck.wont_start_message = func() -> String: return "F2_WONT_JACK"
	watch_signals(client.client_player)
	await _client_cranks(client)
	assert_signal_emitted_with_parameters(client.client_player, "message_requested", ["F2_WONT_JACK"])
	ready[0] = true
	for attempt: int in 3:
		await _client_cranks(client)
	for side: TruckSide in sides:
		assert_eq(side.truck.engine, Vehicle.EngineState.RUNNING, "it runs on the %s" % side.end.name)
	assert_signal_emitted_with_parameters(client.client_player, "message_requested", ["VEH_MSG_COUGH"], 1)
	assert_signal_emitted_with_parameters(client.client_player, "message_requested", ["VEH_MSG_COUGH"], 2)


## The client holds E in the driver's seat until the crank is over.
func _client_cranks(client: TruckSide) -> void:
	client.truck._send_hold(true)
	await wait_seconds(VehicleRules.CRANK_HOLD + VehicleRules.CRANK_SECONDS + 0.3)
	client.truck._send_hold(false)
	await wait_seconds(0.2)


func test_the_client_gets_out_for_everybody() -> void:
	var sides: Array[TruckSide] = await _session(Vector3(-1.9, 0.05, 0.0), Vector3(1.9, 0.05, 0.9))
	var host: TruckSide = sides[0]
	var client: TruckSide = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.truck, TIMEOUT_SECONDS)
	await _all_sit(sides)
	assert_eq(host.truck.seat_of(_client_id), 3)
	client.truck.request_exit()
	await wait_until(func() -> bool: return host.truck.seat_of(_client_id) < 0, TIMEOUT_SECONDS)
	assert_true(host.truck.carries(_client_id), "still in the door on the host's screen")
	await wait_until(func() -> bool: return client.client_player.vehicle == null, TIMEOUT_SECONDS)
	await wait_until(func() -> bool: return host.truck.moves.is_empty(), TIMEOUT_SECONDS)
	await wait_seconds(0.4)
	assert_false(client.client_player.input_locked)
	var on_client: Vector3 = client.truck.to_local(client.client_player.global_position)
	var on_host: Vector3 = host.truck.to_local(host.client_player.global_position)
	assert_gt(on_client.x, 1.1, "beside the truck")
	assert_lt(on_client.distance_to(on_host), 0.15, "in the same place for both")


## Sent to a spawn point half way out: the host does not keep the body at the truck until the clip would be over.
func test_a_respawn_while_getting_out_is_seen_at_once() -> void:
	var sides: Array[TruckSide] = await _session(Vector3(8.0, 0.05, 8.0), Vector3(0.4, 0.05, 3.9))
	var host: TruckSide = sides[0]
	var client: TruckSide = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.truck, TIMEOUT_SECONDS)
	await _all_sit(sides)
	client.truck.request_exit()
	await wait_until(func() -> bool: return host.truck.moves.has(_client_id), TIMEOUT_SECONDS)
	await wait_seconds(0.4)
	host.client_player.respawn.rpc_id(_client_id, Vector3(-30.0, 0.1, 0.0))
	await wait_seconds(0.5)
	assert_false(host.truck.carries(_client_id))
	assert_lt(host.client_player.global_position.x, -25.0, "the host has the body where it is")
	assert_false(client.client_player.input_locked)


## The truck is longer than an arm's reach: the host measures to its nearest side, not to its middle.
func test_a_client_at_the_tail_is_near_enough() -> void:
	var sides: Array[TruckSide] = await _session(Vector3(8.0, 0.05, 8.0), Vector3(0.4, 0.05, 3.9))
	var reach: Interactor = sides[0].client_player.get_node(^"%Interactor") as Interactor
	assert_lt(reach._distance_to(sides[0].truck), 1.5)
	assert_gt((sides[0].host_player.get_node(^"%Interactor") as Interactor)._distance_to(sides[0].truck), Interactor.MAX_REQUEST_DISTANCE)


func test_both_at_one_door_only_one_gets_in() -> void:
	var sides: Array[TruckSide] = await _session(Vector3(-1.9, 0.05, -0.3), Vector3(-2.3, 0.05, 0.1))
	var host: TruckSide = sides[0]
	var client: TruckSide = sides[1]
	host.truck._on_interacted(host.host_player)
	_client_presses_e(client, host)
	await _all_sit(sides)
	assert_eq(host.truck.occupants, [1, 0, 0, 0, 0, 0, 0, 0] as Array[int])
	assert_eq(client.truck.occupants, host.truck.occupants)
	assert_null(client.client_player.vehicle)
	assert_false(client.client_player.input_locked, "the other one walks on")


func test_who_joins_later_finds_them_seated() -> void:
	var sides: Array[TruckSide] = await _session(Vector3(-1.9, 0.05, 0.0), Vector3(8.0, 0.05, 8.0))
	var host: TruckSide = sides[0]
	var client: TruckSide = sides[1]
	host.truck._on_interacted(host.host_player)
	await _all_sit(sides)
	# What a late joiner gets: an empty truck with everybody already in the place of their seat, then the state.
	client.truck.occupants = [0, 0, 0, 0, 0, 0, 0, 0] as Array[int]
	client.truck.moves.clear()
	host.truck._send_state(_client_id)
	await wait_until(func() -> bool: return client.truck.seat_of(1) == 0, TIMEOUT_SECONDS)
	assert_true(client.truck.moves.is_empty(), "nobody climbs in a second time")


# ---- helpers --------------------------------------------------------------------------------------

## A player's eyes in the space of the truck, as that side shows them.
func _eye(side: TruckSide, player: Player) -> Vector3:
	return side.truck.to_local((player.get_node(^"%Animator") as CharacterAnimator).ride_eye())


func _all_sit(sides: Array[TruckSide]) -> void:
	await wait_seconds(0.3)
	await wait_until(func() -> bool: return sides.all(func(side: TruckSide) -> bool: return side.truck.moves.is_empty()), 6.0)
	await wait_seconds(0.3)


## The client's E on the truck as it reaches the host (Interactor._use sends the host's path of the target).
func _client_presses_e(client: TruckSide, host: TruckSide) -> void:
	(client.client_player.get_node(^"%Interactor") as Interactor)._request_interact.rpc_id(1, host.truck.get_node(^"Interactable").get_path())


func _session(host_at: Vector3, client_at: Vector3) -> Array[TruckSide]:
	var host_end: Node = _new_end("HostEnd")
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(PORT, 3), OK)
	host_end.multiplayer.multiplayer_peer = server
	var client_end: Node = _new_end("ClientEnd")
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(peer.create_client("127.0.0.1", PORT), OK)
	client_end.multiplayer.multiplayer_peer = peer
	await wait_until(func() -> bool: return host_end.multiplayer.get_peers().size() == 1 and client_end.multiplayer.get_peers().has(1), TIMEOUT_SECONDS)
	_client_id = client_end.multiplayer.get_unique_id()
	var sides: Array[TruckSide] = [_build_side(host_end, host_at, client_at), _build_side(client_end, host_at, client_at)]
	await wait_physics_frames(12)
	return sides


func _build_side(end: Node, host_at: Vector3, client_at: Vector3) -> TruckSide:
	var view: SubViewport = SubViewport.new()
	view.name = "View"
	view.own_world_3d = true
	view.size = Vector2i(32, 32)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	end.add_child(view)
	var world: Node3D = Node3D.new()
	world.name = "World"
	view.add_child(world)
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(120.0, 1.0, 120.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	world.add_child(ground)
	var side: TruckSide = TruckSide.new()
	side.end = end
	side.truck = PickupTruck.make()
	side.truck.name = "Truck"
	side.truck.position.y = 0.05
	world.add_child(side.truck)
	side.host_player = _add_player(world, 1, 0, host_at)
	side.client_player = _add_player(world, _client_id, 3, client_at)
	return side


func _add_player(world: Node3D, peer_id: int, character: int, at: Vector3) -> Player:
	var player: Player = PLAYER_SCENE.instantiate()
	player.name = str(peer_id)
	player.character = character
	player.position = at
	world.add_child(player)
	return player


func _new_end(end_name: String) -> Node:
	var end: Node = Node.new()
	end.name = end_name
	# The branch must exist before anything inside it reads `multiplayer`.
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), NodePath(str(get_path()) + "/" + end_name))
	add_child(end)
	_ends.append(end)
	return end
