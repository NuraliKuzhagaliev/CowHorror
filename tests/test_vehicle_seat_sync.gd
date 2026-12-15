extends GutTest
## Vehicle seats over a real network: a host and a client in one process, each with its own multiplayer
## branch, talking ENet over the loopback address. Each branch has its own 3D world (a SubViewport), so the
## two copies of the bike and the players do not bump into each other.

const PORT: int = 24781
const TIMEOUT_SECONDS: float = 3.0
## Long enough for the rider audit (Vehicle.SEAT_AUDIT_SECONDS) to run once and its answer to arrive.
const HEAL_SECONDS: float = Vehicle.SEAT_AUDIT_SECONDS * 2.5 + 0.5
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")

var _ends: Array[Node] = []
var _client_id: int = 0
var _messages: Array[String] = []


## One side of the session: its vehicle and both players as that side sees them.
class PeerView:
	extends RefCounted
	var end: Node
	var ride: Vehicle
	var host_player: Player
	var client_player: Player


func after_each() -> void:
	# Freed while each branch still has its API, so the synchronizers leave the API that tracks them.
	for end: Node in _ends:
		var path: NodePath = end.get_path()
		_go_offline(end)
		end.free()
		get_tree().set_multiplayer(null, path)
	_ends.clear()
	_messages.clear()
	await wait_process_frames(2)


# ---- the race -------------------------------------------------------------------------------------

func test_both_press_e_in_the_same_frame_only_one_rides_and_the_other_walks_free() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	# The same physics frame: the host's own E goes straight to the bike, the client's travels to the host.
	host.ride.get_node(^"Interactable").call(&"interact", host.host_player)
	_client_presses_e(client, host)
	await _settle(host, client)
	assert_eq(host.ride.occupants, [1] as Array[int], "the host decides: first come, first seated")
	assert_eq(client.ride.occupants, host.ride.occupants, "the client's copy agrees with the host")
	assert_eq(host.host_player.vehicle, host.ride)
	assert_null(client.client_player.vehicle, "the loser is not seated on its own screen")
	assert_false(client.client_player.input_locked, "and is free to walk")
	assert_has(_messages, "MSG_VEHICLE_FULL", "the loser is told the seat is taken")
	assert_false(client.host_player.is_riding() and client.client_player.is_riding())


func test_when_the_clients_request_lands_first_the_client_rides_and_the_host_is_refused() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return host.ride.occupants[0] == _client_id, TIMEOUT_SECONDS)
	host.ride.get_node(^"Interactable").call(&"interact", host.host_player)
	await _settle(host, client)
	assert_eq(host.ride.occupants, [_client_id] as Array[int])
	assert_eq(client.ride.occupants, host.ride.occupants)
	assert_eq(client.client_player.vehicle, client.ride)
	assert_null(host.host_player.vehicle)
	assert_false(host.host_player.input_locked)
	assert_eq(client.ride.get_multiplayer_authority(), _client_id, "the client driver simulates its bike")
	assert_eq(host.ride.get_multiplayer_authority(), _client_id)


func test_a_double_press_before_the_answer_still_seats_the_client() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	_client_presses_e(client, host)
	_client_presses_e(client, host)
	await _settle(host, client)
	await wait_seconds(0.3)
	assert_eq(host.ride.occupants, [_client_id] as Array[int], "a second press is not a dismount")
	assert_eq(client.ride.occupants, host.ride.occupants)
	assert_eq(client.client_player.vehicle, client.ride)


# ---- board and dismount ---------------------------------------------------------------------------

func test_a_client_boards_and_gets_off_with_the_button() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.ride, TIMEOUT_SECONDS)
	assert_eq(client.client_player.vehicle, client.ride)
	assert_true(client.client_player.input_locked)
	client.ride.request_exit()
	await wait_until(func() -> bool: return client.client_player.vehicle == null, TIMEOUT_SECONDS)
	assert_null(client.client_player.vehicle, "the client driver gets off on its own screen")
	assert_false(client.client_player.input_locked)
	assert_eq(host.ride.occupants, [0] as Array[int])
	assert_eq(client.ride.occupants, [0] as Array[int])
	assert_eq(client.ride.get_multiplayer_authority(), 1, "the empty bike goes back to the host")
	assert_gt(client.client_player.global_position.distance_to(client.ride.global_position), 1.0, "beside the bike")


func test_the_host_boards_and_gets_off_and_the_client_sees_both() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	host.ride.get_node(^"Interactable").call(&"interact", host.host_player)
	await wait_until(func() -> bool: return client.ride.occupants[0] == 1, TIMEOUT_SECONDS)
	assert_true(client.host_player.is_riding(), "the client sees the host on the bike")
	host.ride.request_exit()
	await wait_until(func() -> bool: return client.ride.occupants[0] == 0, TIMEOUT_SECONDS)
	assert_null(host.host_player.vehicle)
	assert_false(client.host_player.is_riding())


# ---- desync and recovery --------------------------------------------------------------------------

func test_a_client_seated_only_on_its_own_screen_is_put_back_on_its_feet() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	# The broken state of the bug: the client's copy seats it and it rides, the host has nobody on the bike.
	# Only the host's answer to the rider audit can show the client it is wrong.
	client.ride.occupants = [_client_id] as Array[int]
	client.client_player.board(client.ride, 0)
	assert_true(client.client_player.input_locked)
	await wait_until(func() -> bool: return client.client_player.vehicle == null, HEAL_SECONDS)
	assert_null(client.client_player.vehicle, "the rider audit stands the client up")
	assert_false(client.client_player.input_locked)
	assert_eq(host.ride.occupants, [0] as Array[int])


func test_the_button_gets_a_desynced_rider_off_at_once() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	client.ride.occupants = [_client_id] as Array[int]
	client.client_player.board(client.ride, 0)
	client.ride._audit_clock = 99.0
	client.ride.request_exit()
	await wait_until(func() -> bool: return client.client_player.vehicle == null, 0.5)
	assert_null(client.client_player.vehicle, "the host answers a rider it does not seat with its list")
	assert_eq(host.ride.occupants, [0] as Array[int])


func test_a_seat_held_by_a_player_who_was_sent_away_is_freed() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.ride, TIMEOUT_SECONDS)
	# The host sends the client to a spawn point while seated (a room change): the client stands up there.
	host.client_player.respawn.rpc(Vector3(6.0, 0.1, 6.0))
	await wait_until(func() -> bool: return host.ride.occupants[0] == 0, HEAL_SECONDS)
	assert_eq(host.ride.occupants, [0] as Array[int], "the seat does not stay taken by nobody")
	assert_eq(client.ride.occupants, [0] as Array[int])
	assert_null(client.client_player.vehicle)
	assert_false(client.client_player.input_locked)


func test_a_caught_rider_is_taken_off_and_one_who_leaves_frees_the_seat() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.ride, TIMEOUT_SECONDS)
	host.ride.release_rider(_client_id)
	await wait_until(func() -> bool: return client.client_player.vehicle == null, TIMEOUT_SECONDS)
	assert_null(client.client_player.vehicle, "a caught rider is taken off the bike on its own screen")
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return host.ride.occupants[0] == _client_id, TIMEOUT_SECONDS)
	_go_offline(client.end)
	await wait_until(func() -> bool: return host.ride.occupants[0] == 0, TIMEOUT_SECONDS + 5.0)
	assert_eq(host.ride.occupants, [0] as Array[int], "a rider who leaves the game frees the seat")
	assert_eq(host.ride.get_multiplayer_authority(), 1)


func test_a_late_release_does_not_throw_off_a_rider_who_sat_down_again() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.ride, TIMEOUT_SECONDS)
	var old_revision: int = client.ride.seat_revision
	client.ride.request_exit()
	await wait_until(func() -> bool: return client.client_player.vehicle == null, TIMEOUT_SECONDS)
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.ride, TIMEOUT_SECONDS)
	# A release meant for the first ride arrives only now.
	client.ride._request_release.rpc_id(1, old_revision)
	await wait_seconds(0.3)
	assert_eq(host.ride.occupants, [_client_id] as Array[int], "a stale release is ignored")
	assert_eq(client.client_player.vehicle, client.ride)


func test_a_release_is_refused_while_the_body_is_still_on_a_moving_car() -> void:
	var sides: Array[PeerView] = await _session(1, Vehicle.Kind.CAR)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.ride, TIMEOUT_SECONDS)
	host.ride.speed = 10.0
	client.ride.speed = 10.0
	client.ride._request_release.rpc_id(1, client.ride.seat_revision)
	await wait_seconds(0.3)
	assert_eq(host.ride.occupants[0], _client_id, "no stepping out of a moving car by saying 'I am not here'")


# ---- two seats ------------------------------------------------------------------------------------

func test_two_seats_hold_a_driver_and_a_passenger_and_both_get_off() -> void:
	var sides: Array[PeerView] = await _session(2)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	host.ride.get_node(^"Interactable").call(&"interact", host.host_player)
	_client_presses_e(client, host)
	await _settle(host, client)
	assert_eq(host.ride.occupants, [1, _client_id] as Array[int], "driver and passenger")
	assert_eq(client.ride.occupants, host.ride.occupants)
	assert_eq(host.host_player.seat, 0)
	assert_eq(client.client_player.vehicle, client.ride)
	assert_eq(client.client_player.seat, 1)
	assert_eq(client.ride.get_multiplayer_authority(), 1, "the host drives, so the host simulates")
	client.ride.request_exit()
	await wait_until(func() -> bool: return client.client_player.vehicle == null, TIMEOUT_SECONDS)
	assert_eq(host.ride.occupants, [1, 0] as Array[int], "the passenger got off, the driver stays")
	assert_eq(host.host_player.vehicle, host.ride)
	host.ride.request_exit()
	await wait_until(func() -> bool: return client.ride.occupants == ([0, 0] as Array[int]), TIMEOUT_SECONDS)
	assert_null(host.host_player.vehicle)


func test_a_client_driver_and_a_host_passenger_both_get_off() -> void:
	var sides: Array[PeerView] = await _session(2)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.ride, TIMEOUT_SECONDS)
	host.ride.get_node(^"Interactable").call(&"interact", host.host_player)
	await _settle(host, client)
	assert_eq(host.ride.occupants, [_client_id, 1] as Array[int])
	assert_eq(client.ride.occupants, host.ride.occupants)
	host.ride.request_exit()
	await wait_until(func() -> bool: return client.ride.occupants[1] == 0, TIMEOUT_SECONDS)
	client.ride.request_exit()
	await wait_until(func() -> bool: return client.client_player.vehicle == null, TIMEOUT_SECONDS)
	assert_null(client.client_player.vehicle)
	assert_null(host.host_player.vehicle)
	assert_eq(host.ride.occupants, [0, 0] as Array[int])
	assert_eq(client.ride.occupants, [0, 0] as Array[int])


func test_the_host_hurting_a_client_driven_bike_reaches_the_client() -> void:
	var sides: Array[PeerView] = await _session(1)
	var host: PeerView = sides[0]
	var client: PeerView = sides[1]
	_client_presses_e(client, host)
	await wait_until(func() -> bool: return client.client_player.vehicle == client.ride, TIMEOUT_SECONDS)
	host.ride.hurt(10.0)
	await wait_until(func() -> bool: return client.ride.health < client.ride.max_health, TIMEOUT_SECONDS)
	assert_almost_eq(client.ride.health, host.ride.health, 0.001, "host broadcasts are not refused by the driver")


func test_a_seat_list_from_the_network_must_fit_the_seats() -> void:
	assert_true(VehicleRules.valid_occupants([0, 5] as Array[int], 2))
	assert_false(VehicleRules.valid_occupants([5] as Array[int], 2), "wrong length")
	assert_false(VehicleRules.valid_occupants([5, 5] as Array[int], 2), "one peer in two seats")
	assert_false(VehicleRules.valid_occupants([-3, 0] as Array[int], 2))


# ---- helpers --------------------------------------------------------------------------------------

## The client's E on the bike as it reaches the host (Interactor._use sends the host's path of the target).
func _client_presses_e(client: PeerView, host: PeerView) -> void:
	var interactor: Interactor = client.client_player.get_node(^"%Interactor")
	interactor._request_interact.rpc_id(1, host.ride.get_node(^"Interactable").get_path())


## Waits until both copies agree and the host has had time to answer every request in flight.
func _settle(host: PeerView, client: PeerView) -> void:
	await wait_seconds(0.25)
	await wait_until(func() -> bool: return client.ride.occupants == host.ride.occupants, TIMEOUT_SECONDS)
	await wait_physics_frames(3)


## A connected host and client, each with a bike of `seats` seats and both players near it.
func _session(seats: int, kind: Vehicle.Kind = Vehicle.Kind.BIKE) -> Array[PeerView]:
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
	var sides: Array[PeerView] = [_build_side(host_end, seats, kind), _build_side(client_end, seats, kind)]
	sides[1].client_player.message_requested.connect(func(key: String) -> void: _messages.append(key))
	await wait_physics_frames(5)
	return sides


func _build_side(end: Node, seats: int, kind: Vehicle.Kind) -> PeerView:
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
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	world.add_child(ground)
	var ride: Vehicle = Vehicle.create(kind)
	ride.name = "Bike"
	if seats == 2 and kind == Vehicle.Kind.BIKE:
		ride.seat_offsets = [Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.1, 0.6)]
	world.add_child(ride)
	var side: PeerView = PeerView.new()
	side.end = end
	side.ride = ride
	side.host_player = _add_player(world, 1, Vector3(1.6, 0.05, 0.0))
	side.client_player = _add_player(world, _client_id, Vector3(-1.6, 0.05, 0.0))
	return side


func _add_player(world: Node3D, peer_id: int, at: Vector3) -> Player:
	var player: Player = PLAYER_SCENE.instantiate()
	player.name = str(peer_id)
	player.position = at
	world.add_child(player)
	return player


## Leaves the session the way the game does (Net.leave): close the peer and fall back to offline at once.
func _go_offline(end: Node) -> void:
	var current: MultiplayerPeer = end.multiplayer.multiplayer_peer
	if current != null and not current is OfflineMultiplayerPeer:
		current.close()
		end.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _new_end(end_name: String) -> Node:
	var end: Node = Node.new()
	end.name = end_name
	# The branch must exist before anything inside it reads `multiplayer`.
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), NodePath(str(get_path()) + "/" + end_name))
	add_child(end)
	_ends.append(end)
	return end
