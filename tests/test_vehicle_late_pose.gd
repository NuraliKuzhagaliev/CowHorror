extends GutTest
## A bike with a client on it, moved by the host: a pose the rider sent before the move and that arrives after it (over
## the internet it does) must not pull the bike back to the old map. Host and client in one process.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const PORT: int = 24793
const FAR: Vector3 = Vector3(600.0, 0.5, 0.0)

var _ends: Array[Node] = []


func after_each() -> void:
	for end: Node in _ends:
		var path: NodePath = end.get_path()
		end.multiplayer.multiplayer_peer.close()
		end.free()
		get_tree().set_multiplayer(null, path)
	_ends.clear()
	await wait_process_frames(2)


func _end(peer: ENetMultiplayerPeer) -> SubViewport:
	var end: SubViewport = SubViewport.new()
	end.name = "End%d" % _ends.size()
	end.own_world_3d = true
	var api: MultiplayerAPI = MultiplayerAPI.create_default_interface()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, NodePath(str(get_path()) + "/" + end.name))
	add_child(end)
	_ends.append(end)
	return end


func _build(end: Node, client_id: int) -> Vehicle:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(3000.0, 1.0, 100.0)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	end.add_child(floor_body)
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike"
	bike.position = Vector3(0.0, 0.5, 0.0)
	end.add_child(bike)
	for peer: int in [1, client_id]:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(peer)
		player.position = Vector3(3.0 if peer == 1 else -3.0, 0.1, 0.0)
		end.add_child(player)
	return bike


func test_a_pose_from_before_the_move_is_dropped() -> void:
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(PORT, 2), OK)
	var host: SubViewport = _end(server)
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	joiner.create_client("127.0.0.1", PORT)
	var client: SubViewport = _end(joiner)
	await wait_until(func() -> bool: return host.multiplayer.get_peers().size() == 1 and client.multiplayer.get_peers().size() == 1, 3.0)
	var id: int = client.multiplayer.get_unique_id()
	var hosts: Vehicle = _build(host, id)
	var theirs: Vehicle = _build(client, id)
	hosts.seat(host.get_node(str(id)) as Player)
	await wait_seconds(0.5)
	assert_eq(theirs.driver(), id)
	var old_pose: Transform3D = theirs.global_transform
	var old_revision: int = theirs.seat_revision
	hosts.return_to(FAR)
	hosts.seat(host.get_node(str(id)) as Player)
	await wait_seconds(0.3)
	assert_almost_eq(theirs.global_position.x, FAR.x, 2.0)
	theirs._apply_pose.rpc_id(1, old_pose, 6.0, Vector3.ZERO, old_revision)
	await wait_physics_frames(1)
	var nearest: float = INF
	for frame: int in 10:
		await wait_physics_frames(1)
		nearest = minf(nearest, hosts.global_position.x)
	assert_gt(nearest, FAR.x - 5.0, "the host's copy stays on the new map")


func test_a_team_set_rolling_does_not_crash_into_whoever_still_seems_to_stand() -> void:
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(PORT + 2, 2), OK)
	var host: SubViewport = _end(server)
	var behind: Vehicle = _build(host, 77)
	behind.position = Vector3(20.0, 0.1, 1.6)
	var ahead: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	ahead.name = "Ahead"
	ahead.position = Vector3(20.0, 0.1, 0.0)
	host.add_child(ahead)
	await wait_physics_frames(5)
	# Word of the other rider's start is still on its way: their bike stands here.
	ahead.occupants = [77]
	behind.seat(host.get_node(^"1") as Player)
	await wait_physics_frames(5)
	behind.roll(6.0)
	await wait_seconds(0.6)
	assert_eq(behind.driver(), 1, "still in the saddle")
	assert_eq(ahead.driver(), 77)
	assert_lt(behind.global_position.z, 0.0, "rode past")


func test_a_newcomer_is_told_where_a_parked_bike_stands() -> void:
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(PORT + 1, 2), OK)
	var host: SubViewport = _end(server)
	var hosts: Vehicle = _build(host, 77)
	await wait_physics_frames(2)
	hosts.rotation.y = 1.0
	hosts.return_to(Vector3(40.0, 0.5, 3.0))
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	joiner.create_client("127.0.0.1", PORT + 1)
	var client: SubViewport = _end(joiner)
	var theirs: Vehicle = _build(client, 77)
	await wait_until(func() -> bool: return client.multiplayer.get_peers().size() == 1, 3.0)
	await wait_seconds(0.5)
	assert_almost_eq(theirs.global_position.x, 40.0, 0.5)
	assert_almost_eq(theirs.rotation.y, 1.0, 0.1)
	assert_eq(theirs.seat_revision, hosts.seat_revision)


func test_a_pose_that_is_no_place_is_dropped() -> void:
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(PORT, 2), OK)
	var host: SubViewport = _end(server)
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	joiner.create_client("127.0.0.1", PORT)
	var client: SubViewport = _end(joiner)
	await wait_until(func() -> bool: return host.multiplayer.get_peers().size() == 1 and client.multiplayer.get_peers().size() == 1, 3.0)
	var id: int = client.multiplayer.get_unique_id()
	var hosts: Vehicle = _build(host, id)
	var theirs: Vehicle = _build(client, id)
	hosts.seat(host.get_node(str(id)) as Player)
	await wait_seconds(0.5)
	assert_eq(theirs.driver(), id)
	theirs.set_physics_process(false)
	for bad: Transform3D in [
		Transform3D(Basis.IDENTITY, Vector3(NAN, 0.0, 0.0)), Transform3D(Basis.IDENTITY, Vector3(0.0, INF, 0.0)),
		Transform3D(Basis(Vector3(NAN, 0.0, 0.0), Vector3.UP, Vector3.BACK), Vector3.ZERO), Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO),
	]:
		theirs._apply_pose.rpc_id(1, bad, 0.0, Vector3.ZERO, theirs.seat_revision)
		await wait_physics_frames(6)
		assert_true(hosts._target_pose.is_finite())
		assert_almost_eq(hosts._target_pose.basis.determinant(), 1.0, 0.05)
		assert_true(hosts.global_transform.is_finite())
