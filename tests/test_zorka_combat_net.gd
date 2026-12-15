extends GutTest
## Two peers, one process: a host and a client over ENet on the loopback address, each with its own multiplayer branch
## and its own copy of Zorka at the same relative path (`<side>/Zorka`), the way two computers would have her. The host
## decides the decay and the regeneration; the client must draw the same moment of the timeline, have the fallen face
## where the host's lies, repair itself when it missed a message (a late joiner) and let the face melt with the host.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const PORT: int = 24791
const TIMEOUT_SECONDS: float = 3.0
## The client hears of a change a frame or two after the host (loopback): this many seconds of the timeline apart.
const TIME_TOLERANCE: float = 0.15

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
	# Behind her (she faces +z) and within 25 m: unseen, and she is never alone, so she keeps the form she has.
	_player.position = Vector3(0.0, 0.05, -15.0)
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


## Host: into the tentacle form with the face on the ground (the decay played from just before the face falls).
func _host_in_tentacle_form() -> void:
	_host_cow.set_combat(true, true)
	_host_cow._apply_decay.rpc(ZorkaCombat.HEAD_DROP_AT - 0.05, 1)
	await wait_until(func() -> bool: return _client_cow.fallen_face() != null, 1.0)
	_host_cow.set_combat(true, false)
	await wait_until(func() -> bool: return _client_cow.is_in_tentacle_form(), 1.0)


func test_the_two_branches_are_host_and_client() -> void:
	assert_true(_host_cow.multiplayer.is_server())
	assert_false(_client_cow.multiplayer.is_server())


func test_a_hunt_on_the_host_decays_her_on_the_client_too() -> void:
	watch_signals(_client_cow.form)
	_host_cow.caught_player.connect(func(_p: Player, _d: Vector3) -> void: pass)
	_player.global_position = Vector3(0.0, 0.05, 4.0)
	await wait_until(func() -> bool: return _host_cow.combat, 4.0)
	assert_true(_host_cow.combat, "the host saw the player within 10 m and began")
	await wait_until(func() -> bool: return _client_cow.combat, 0.5)
	assert_true(_client_cow.combat, "the client heard it")
	assert_signal_emitted_with_parameters(_client_cow.form, "combat_started", [true])


func test_the_client_draws_the_same_moment_and_the_face_lies_where_the_hosts_does() -> void:
	_host_cow.set_combat(true, true)
	await wait_until(func() -> bool: return _client_cow.combat, 1.0)
	for sample: int in 8:
		await wait_seconds(0.2)
		var on_host: float = _host_cow.form.decay_time
		var on_client: float = _client_cow.form.decay_time
		assert_almost_eq(on_client, on_host, TIME_TOLERANCE, "same moment (%.2f / %.2f)" % [on_host, on_client])
	await wait_until(func() -> bool: return _client_cow.fallen_face() != null, ZorkaCombat.HEAD_DROP_AT)
	var host_face: ZorkaHead = _host_cow.fallen_face()
	var client_face: ZorkaHead = _client_cow.fallen_face()
	assert_not_null(host_face, "one reliable event made it on the host")
	assert_not_null(client_face, "and on the client")
	assert_true(client_face.freeze, "the client does not simulate it")
	assert_false(host_face.freeze, "the host does")
	await wait_until(func() -> bool: return _client_cow.is_in_tentacle_form(), ZorkaCombat.TOTAL)
	assert_true(_host_cow.is_in_tentacle_form())
	assert_true(_client_cow.is_in_tentacle_form())
	await wait_seconds(0.5)
	var gap: float = host_face.global_position.distance_to(client_face.global_position)
	assert_lt(gap, 0.1, "the face lies in the same place on both (%.3f m apart)" % gap)
	assert_lt(client_face.global_position.y, 0.4, "on the ground")


func test_a_client_that_missed_everything_is_repaired_by_the_regular_sync() -> void:
	await _host_in_tentacle_form()
	# As if the client had joined late or lost the reliable calls: another stage, no decay, no face.
	_client_cow._apply_form(ZorkaClips.Stage.S1, false)
	_client_cow._free_face()
	_client_cow._set_decay_here(ZorkaCombat.start_of(ZorkaClips.Stage.S1), 0)
	assert_false(_client_cow.combat)
	await wait_until(func() -> bool: return _client_cow.is_in_tentacle_form() and _client_cow.fallen_face() != null, Zorka.SYNC_REPAIR_SECONDS + 1.5)
	assert_eq(_client_cow.form_stage, ZorkaClips.Stage.S0, "the stage is the host's")
	assert_true(_client_cow.is_in_tentacle_form(), "the decay is the host's")
	assert_not_null(_client_cow.fallen_face(), "and the face lies on the floor for the late joiner too")
	await wait_seconds(0.5)
	var gap: float = _host_cow.fallen_face().global_position.distance_to(_client_cow.fallen_face().global_position)
	assert_lt(gap, 0.1, "in the host's place (%.3f m)" % gap)


func test_the_client_regenerates_with_the_host_and_the_face_melts_there_too() -> void:
	await _host_in_tentacle_form()
	_player.global_position = Vector3(0.0, 0.05, -60.0)
	await wait_until(func() -> bool: return _host_cow.is_regenerating(), ZorkaCombat.REGEN_DELAY + 1.0)
	assert_true(_host_cow.is_regenerating(), "alone for 4 s")
	await wait_until(func() -> bool: return _client_cow.is_regenerating(), 0.5)
	assert_true(_client_cow.is_regenerating())
	await wait_seconds(1.0)
	assert_almost_eq(_client_cow.form.decay_time, _host_cow.form.decay_time, TIME_TOLERANCE, "in step on the way back")
	await wait_until(func() -> bool: return not _client_cow.combat and not _host_cow.combat, ZorkaCombat.TOTAL / ZorkaCombat.REGEN_RATE + 1.0)
	assert_false(_host_cow.combat)
	assert_false(_client_cow.combat)
	assert_null(_host_cow.fallen_face())
	assert_null(_client_cow.fallen_face(), "the client's face melted away too")


func test_a_grab_on_the_host_shows_on_the_client() -> void:
	await _host_in_tentacle_form()
	var target: Node3D = Node3D.new()
	target.name = "Victim"
	target.position = Vector3(0.0, 0.0, -2.0)
	var client_target: Node3D = target.duplicate() as Node3D
	_host_side.add_child(target)
	_client_side.add_child(client_target)
	_host_cow.reach_for(target)
	await wait_until(func() -> bool: return _client_cow.form.is_reaching(), 1.0)
	assert_eq(_client_cow.form._leg_reach.target, client_target, "the client grabs its own copy of the same node")
	_host_cow.retract()
	await wait_until(func() -> bool: return not _client_cow.form.is_reaching(), 1.0)
	assert_false(_client_cow.form.is_reaching())
