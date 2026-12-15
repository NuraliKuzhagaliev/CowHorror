extends GutTest
## Two peers, one process: a host and a client over ENet on the loopback address, each with its own multiplayer branch
## and its own copy of Zorka at the same relative path (`<side>/Zorka`), the way two computers would have her. The host's
## brain changes her when a player comes within 10 m; the client must show the same change at the same moment, look
## the same (progress, tentacles, lift) and change back with the host. Tentacle grabs travel the same way.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const PORT: int = 24791
const TIMEOUT_SECONDS: float = 3.0
## The client hears of the change a frame or two after the host (loopback): this much progress apart at most.
const PROGRESS_TOLERANCE: float = 0.12

var _host_side: Node3D
var _client_side: Node3D
var _host_cow: Zorka
var _client_cow: Zorka
var _player: Player


func before_each() -> void:
	_ground()
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	_host_side = _side("HostSide")
	_client_side = _side("ClientSide")
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(PORT, 2), OK)
	_host_side.multiplayer.multiplayer_peer = server
	var client: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(client.create_client("127.0.0.1", PORT), OK)
	_client_side.multiplayer.multiplayer_peer = client
	await wait_until(func() -> bool: return _host_side.multiplayer.get_peers().size() == 1, TIMEOUT_SECONDS)
	await wait_until(func() -> bool: return _client_side.multiplayer.get_unique_id() != 1 and client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, TIMEOUT_SECONDS)
	_host_cow = _cow(_host_side)
	_client_cow = _cow(_client_side)
	# The player lives outside both branches (offline): only the host's brain looks at the "players" group.
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 60.0)
	add_child_autofree(_player)
	await wait_physics_frames(5)


func after_each() -> void:
	for side: Node3D in [_client_side, _host_side]:
		if is_instance_valid(side):
			side.multiplayer.multiplayer_peer.close()
			get_tree().set_multiplayer(null, side.get_path())
			side.free()


func _ground() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(200.0, 1.0, 200.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5


func _side(side_name: String) -> Node3D:
	var side: Node3D = Node3D.new()
	side.name = side_name
	# The branch must have its own multiplayer before anything below it is ready.
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), NodePath(str(get_path()) + "/" + side_name))
	add_child(side)
	return side


func _cow(side: Node3D) -> Zorka:
	var cow: Zorka = Zorka.new()
	cow.name = "Zorka"
	cow.position = Vector3(0.0, 0.05, 0.0)
	cow.rotation.y = PI
	side.add_child(cow)
	return cow


func test_the_two_branches_are_host_and_client() -> void:
	assert_true(_host_cow.multiplayer.is_server())
	assert_false(_client_cow.multiplayer.is_server())


func test_the_client_changes_with_the_host_and_looks_the_same() -> void:
	watch_signals(_client_cow.form)
	# Without a kill scene listening she would kill the player, nobody would be near, and she would change back.
	_host_cow.caught_player.connect(func(_p: Player, _d: Vector3) -> void: pass)
	_player.global_position = Vector3(0.0, 0.05, 8.0)
	await wait_until(func() -> bool: return _host_cow.combat, 4.0)
	assert_true(_host_cow.combat, "the host saw the player within 10 m and changed")
	await wait_until(func() -> bool: return _client_cow.combat, 0.5)
	assert_true(_client_cow.combat, "the client heard it")
	assert_signal_emitted_with_parameters(_client_cow.form, "combat_started", [true])
	# During the change both draw the same moment of it.
	for sample: int in 6:
		await wait_seconds(0.15)
		var host_p: float = _host_cow.form.combat_progress
		var client_p: float = _client_cow.form.combat_progress
		assert_almost_eq(client_p, host_p, PROGRESS_TOLERANCE, "same moment of the change (%.2f / %.2f)" % [host_p, client_p])
	await wait_seconds(ZorkaCombat.TRANSFORM_SECONDS)
	assert_eq(_host_cow.form.combat_progress, 1.0)
	assert_eq(_client_cow.form.combat_progress, 1.0)
	assert_almost_eq(_client_cow.form.model_node().position.y, _host_cow.form.model_node().position.y, 0.01, "same lift")
	assert_true(_client_cow.form.tentacles.get_node("TentacleMesh").visible)
	# The whips do not walk: they wave on the shared clock of the change, so they are in the same place relative to
	# her body on both peers (up to the frame or two the message took).
	for whip: int in [ZorkaTentacles.WALKERS, ZorkaTentacles.WALKERS + 1]:
		var on_host: Vector3 = _host_cow.global_transform.affine_inverse() * _host_cow.form.tentacles.tips[whip]
		var on_client: Vector3 = _client_cow.global_transform.affine_inverse() * _client_cow.form.tentacles.tips[whip]
		assert_lt(on_host.distance_to(on_client), 0.35, "whip %d waves in step (%s / %s)" % [whip, on_host, on_client])


func test_the_client_follows_her_run_and_her_tentacles_walk() -> void:
	_host_cow.set_combat(true, false)
	_host_cow.caught_player.connect(func(_p: Player, _d: Vector3) -> void: pass)
	_player.global_position = Vector3(0.0, 0.05, 9.0)
	await wait_until(func() -> bool: return _host_cow.state == Zorka.State.CHASE, 3.0)
	var start_steps: int = _client_cow.form.tentacles.steps_done
	for tick: int in 90:
		_player.global_position = _host_cow.global_position + (-_host_cow.global_basis.z) * 4.0 + Vector3.UP * 0.05
		await wait_physics_frames(1)
	assert_lt(_client_cow.global_position.distance_to(_host_cow.global_position), 1.0, "the client's cow is where the host's is")
	assert_gt(_client_cow.form.tentacles.steps_done - start_steps, 6, "her tentacles step on the client too")


## Behind her (she faces +z) and within 40 m: unseen, so she keeps the form she has.
func _player_behind() -> void:
	_player.global_position = Vector3(0.0, 0.05, -25.0)
	await wait_physics_frames(2)


func test_the_client_changes_back_with_the_host() -> void:
	await _player_behind()
	_host_cow.set_combat(true, false)
	await wait_until(func() -> bool: return _client_cow.combat, 1.0)
	assert_eq(_client_cow.form.combat_progress, 1.0, "a jump, not a change: both at once")
	_player.global_position = Vector3(0.0, 0.05, 60.0)
	await wait_until(func() -> bool: return not _host_cow.combat, 1.0)
	assert_false(_host_cow.combat, "not hunting and nobody within 40 m")
	await wait_until(func() -> bool: return not _client_cow.combat, 0.5)
	assert_false(_client_cow.combat)
	await wait_seconds(ZorkaCombat.REVERT_SECONDS + 0.2)
	assert_eq(_host_cow.form.combat_progress, 0.0)
	assert_eq(_client_cow.form.combat_progress, 0.0)


func test_a_lost_message_is_repaired_by_the_regular_sync() -> void:
	await _player_behind()
	_host_cow.set_combat(true, false)
	await wait_until(func() -> bool: return _client_cow.combat, 1.0)
	# As if the client had missed the reliable call (a late joiner): the few-times-a-second sync puts it right.
	_client_cow._apply_combat_form(false, false)
	assert_false(_client_cow.combat)
	await wait_until(func() -> bool: return _client_cow.combat, Zorka.SYNC_REPAIR_SECONDS + 1.0)
	assert_true(_client_cow.combat)
	assert_eq(_client_cow.form.combat_progress, 1.0)


func test_a_grab_on_the_host_shows_on_the_client() -> void:
	await _player_behind()
	_host_cow.set_combat(true, false)
	var target: Node3D = Node3D.new()
	target.name = "Victim"
	target.position = Vector3(0.0, 0.0, -2.0)
	var client_target: Node3D = target.duplicate() as Node3D
	_host_side.add_child(target)
	_client_side.add_child(client_target)
	await wait_until(func() -> bool: return _client_cow.combat, 1.0)
	_host_cow.reach_for(target)
	await wait_until(func() -> bool: return _client_cow.form.tentacles.is_reaching(), 1.0)
	assert_eq(_client_cow.form.tentacles.reach_target, client_target, "the client grabs its own copy of the same node")
	_host_cow.retract()
	await wait_until(func() -> bool: return not _client_cow.form.tentacles.is_reaching(), 1.0)
	assert_false(_client_cow.form.tentacles.is_reaching())
