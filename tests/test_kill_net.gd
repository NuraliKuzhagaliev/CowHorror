extends GutTest
## The kill scene over the network (docs/KILL_SCENE.md): a host and a client in one process, each its own branch with its
## own SceneMultiplayer, ENet over localhost and its own World3D (as in test_hands_two_peers.gd). The victim is the
## client, the host watches. Both must play the same scene from the one event, at the same time, and leave the same
## remains; the victim leaving the game cancels it; a peer that comes later gets every remain where the host has it.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
## Loopback: the client hears of a stage this much after the host (seconds).
const TIME_TOLERANCE: float = 0.2


## Records whom the host would have killed, without the doom and restart of the real one.
class FakeDeaths:
	extends DeathDirector
	var killed: Array[int] = []

	func kill(peer_id: int) -> void:
		killed.append(peer_id)


var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer
var _client_id: int = 0
var _port: int = 0


func before_each() -> void:
	_host = _session("Host")
	_port = 21000 + randi() % 8000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(_port, 4), OK)
	_host_api = SceneMultiplayer.new()
	_host_api.multiplayer_peer = server
	get_tree().set_multiplayer(_host_api, _host.get_path())


func after_each() -> void:
	Engine.time_scale = 1.0
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		if side != null and is_instance_valid(side):
			paths.append(side.get_path())
			side.get_parent().remove_child(side)
			side.free()
	# At once, before the next poll: a packet still on its way would otherwise land on a freed world.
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


func _join_client() -> void:
	_client = _session("Client")
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", _port), OK)
	_client_api = SceneMultiplayer.new()
	_client_api.multiplayer_peer = joiner
	get_tree().set_multiplayer(_client_api, _client.get_path())
	await wait_until(func() -> bool: return _client_api.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	await wait_until(func() -> bool: return _host_api.get_peers().size() == 1, 2.0)
	_client_id = _client_api.get_unique_id()


## Ground, the cow (her brain switched off: the test decides), the players, a fake death director and the kill director.
func _build_world(side: SubViewport, peers: Array[int]) -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	side.add_child(ground)
	var deaths: FakeDeaths = FakeDeaths.new()
	deaths.name = "DeathDirector"
	side.add_child(deaths)
	var director: KillDirector = KillDirector.new()
	director.deaths = deaths
	side.add_child(director)
	var cow: Zorka = Zorka.new()
	cow.name = "Zorka"
	side.add_child(cow)
	cow.global_position = Vector3(0.0, 0.05, 0.0)
	cow.set_physics_process(false)
	for peer: int in peers:
		var player: Player = PLAYER_SCENE.instantiate() as Player
		player.name = str(peer)
		player.character = 2 if peer != 1 else 1
		side.add_child(player)
		# The client stands 1.4 m off her, sideways to her; the host farther away.
		player.global_position = Vector3(0.0, 0.05, -1.4) if peer != 1 else Vector3(4.0, 0.05, -4.0)
		player.rotation.y = PI * 0.5
	KillRemains.ensure_in(side)


func _two_sessions() -> void:
	await _join_client()
	_build_world(_host, [1, _client_id])
	_build_world(_client, [1, _client_id])
	await wait_physics_frames(10)


func _director(side: SubViewport) -> KillDirector:
	return side.get_node(^"KillDirector") as KillDirector


func _cow(side: SubViewport) -> Zorka:
	return side.get_node(^"Zorka") as Zorka


func _store(side: SubViewport) -> KillRemains:
	return side.get_node(^"KillRemains") as KillRemains


## Host: she is in her combat form and catches the client.
func _catch_the_client() -> void:
	var cow: Zorka = _cow(_host)
	cow.set_combat(true, false)
	await wait_until(func() -> bool: return _cow(_client).combat, 1.0)
	cow._catch(_host.get_node(str(_client_id)) as Player)
	await wait_until(func() -> bool: return _director(_client).scenes.size() == 1, 1.0)


func test_the_victim_and_the_watcher_see_the_same_scene() -> void:
	await _two_sessions()
	var times: Dictionary[String, Array] = {"host": [], "client": []}
	await _catch_the_client()
	assert_eq(_director(_host).scenes.size(), 1, "the host plays it")
	assert_eq(_director(_client).scenes.size(), 1, "the client plays it")
	var on_host: KillScene = _director(_host).scenes.values()[0] as KillScene
	var on_client: KillScene = _director(_client).scenes.values()[0] as KillScene
	var kill_id: String = on_host.event.id
	var total: float = on_host.timeline.total()
	assert_eq(on_client.event.to_array(), on_host.event.to_array(), "one event, the same numbers")
	assert_null(on_host.camera, "the watcher keeps their own eyes")
	assert_not_null(on_client.camera, "the victim gets the kill camera")
	var victim_seen: Player = _host.get_node(str(_client_id)) as Player
	assert_false((victim_seen.get_node(^"%Body") as Node3D).visible, "the watcher sees the copy, not the real body")
	on_host.stage_changed.connect(func(_s: KillTimeline.Stage) -> void: times["host"].append(Time.get_ticks_msec()))
	on_client.stage_changed.connect(func(_s: KillTimeline.Stage) -> void: times["client"].append(Time.get_ticks_msec()))
	var stages_host: Array[int] = []
	var stages_client: Array[int] = []
	on_host.stage_changed.connect(func(s: KillTimeline.Stage) -> void: stages_host.append(int(s)))
	on_client.stage_changed.connect(func(s: KillTimeline.Stage) -> void: stages_client.append(int(s)))
	# Halfway through the stab both copies of the body hang in the same place.
	var stab: float = on_host.timeline.start_of(KillTimeline.Stage.GUT_STAB) + 0.9
	await wait_until(func() -> bool: return on_host.time >= stab, stab + 2.0)
	await wait_until(func() -> bool: return on_client.time >= on_host.time, 0.5)
	assert_lt(on_client.body.global_position.distance_to(on_host.body.global_position), 0.1, "the same pose on both screens")
	var fake: FakeDeaths = _host.get_node(^"DeathDirector") as FakeDeaths
	await wait_until(func() -> bool: return not fake.killed.is_empty(), total + 2.0)
	assert_eq(fake.killed, [_client_id], "the host killed the victim at the end")
	assert_eq(stages_host, stages_client, "the same stages")
	assert_eq(stages_host, [1, 2, 3, 4, 5], "TURN (sideways to her) ARM_RIP GUT_STAB HEAD_EAT DONE after CATCH")
	for index: int in mini(times["host"].size(), times["client"].size()):
		var gap: float = absf(float(times["host"][index]) - float(times["client"][index])) / 1000.0
		assert_lt(gap, TIME_TOLERANCE, "stage %d at the same time (%.3f s apart)" % [index, gap])
	assert_ne(_cow(_host).state, Zorka.State.HOLD, "she let go")
	var host_store: KillRemains = _store(_host)
	var client_store: KillRemains = _store(_client)
	assert_eq(host_store.entries.size(), 2)
	assert_eq(client_store.entries.size(), 2, "the arm and the body on the client too")
	var body_id: String = kill_id + "_body"
	assert_lt(host_store.node_of(body_id).global_transform.origin.distance_to(client_store.node_of(body_id).global_transform.origin), 0.001, "the body lies in the same place")
	var arm_id: String = kill_id + "_arm"
	await wait_until(func() -> bool: return bool(client_store.entries[0]["settled"]), KillRemains.SETTLE_SECONDS + 1.0)
	var gap_arm: float = host_store.node_of(arm_id).global_position.distance_to(client_store.node_of(arm_id).global_position)
	assert_lt(gap_arm, 0.01, "the arm rests where the host's does (%.4f m)" % gap_arm)
	assert_true((client_store.node_of(arm_id) as RigidBody3D).freeze, "the client never simulates it")


func test_the_victim_leaving_cancels_the_scene() -> void:
	await _two_sessions()
	await _catch_the_client()
	var on_host: KillScene = _director(_host).scenes.values()[0] as KillScene
	var kill_id: String = on_host.event.id
	var endings: Array[int] = []
	on_host.finished.connect(func(scene: KillScene) -> void: endings.append(int(scene.ending)))
	await wait_seconds(0.5)
	# The victim's game closes (its whole world goes, as when the window is shut), then its connection.
	var client_path: NodePath = _client.get_path()
	_client.get_parent().remove_child(_client)
	_client.free()
	_client = null
	# At once, before the next poll: a packet still on its way would otherwise land on the freed world.
	get_tree().set_multiplayer(null, client_path)
	_client_api.multiplayer_peer.close()
	await wait_until(func() -> bool: return not endings.is_empty(), 3.0)
	assert_eq(endings, [KillScene.Ending.CANCELLED], "cancelled on the host")
	var fake: FakeDeaths = _host.get_node(^"DeathDirector") as FakeDeaths
	assert_true(fake.killed.is_empty(), "nobody killed")
	assert_ne(_cow(_host).state, Zorka.State.HOLD, "she let go")
	assert_false(_store(_host).has_entry(kill_id + "_body"), "no body: the victim left, they did not die")


func test_she_lets_go_before_the_rip_and_the_victim_lives_on_both() -> void:
	await _two_sessions()
	await _catch_the_client()
	var on_host: KillScene = _director(_host).scenes.values()[0] as KillScene
	var on_client: KillScene = _director(_client).scenes.values()[0] as KillScene
	var endings: Array[int] = []
	on_client.finished.connect(func(scene: KillScene) -> void: endings.append(int(scene.ending)))
	await wait_seconds(0.4)
	# A flare, the Director: anything that ends her hold.
	_cow(_host).release_hold()
	await wait_until(func() -> bool: return not endings.is_empty(), 2.0)
	assert_eq(endings, [KillScene.Ending.RESCUED], "the host's decision, on the client too")
	assert_false(is_instance_valid(on_host) and not on_host.is_over(), "over on the host")
	for side: SubViewport in [_host, _client]:
		var victim: Player = side.get_node(str(_client_id)) as Player
		assert_true((victim.get_node(^"%Body") as Node3D).visible, "the victim's body is back on %s" % side.name)
		assert_eq(_store(side).entries.size(), 0, "no remains on %s" % side.name)
	assert_true((_host.get_node(^"DeathDirector") as FakeDeaths).killed.is_empty(), "nobody killed")


func test_a_late_joiner_gets_every_remain_where_the_host_has_it() -> void:
	# No players: only the remains matter here (a joiner's bodies come through the lobby in the game).
	_build_world(_host, [])
	var host_store: KillRemains = _store(_host)
	host_store.add_corpse("k1_body", 1, 0, Transform3D(Basis(Vector3.UP, 1.1), Vector3(3.0, 0.0, 2.0)))
	host_store.add_arm("k1_arm", 1, 0, Transform3D(Basis.IDENTITY, Vector3(1.0, 1.0, 1.0)), Vector3(1.0, 2.0, 0.0), Vector3(3.0, 0.0, 1.0))
	await wait_until(func() -> bool: return bool(host_store.entries[1]["settled"]), KillRemains.SETTLE_SECONDS + 1.0)
	# One still in the air when the new peer arrives.
	host_store.add_arm("k2_arm", 2, 1, Transform3D(Basis.IDENTITY, Vector3(-2.0, 6.0, 0.0)), Vector3.ZERO, Vector3(2.0, 2.0, 0.0))
	await _join_client()
	_build_world(_client, [])
	var client_store: KillRemains = _store(_client)
	await wait_until(func() -> bool: return client_store.entries.size() == 3, 2.0)
	assert_eq(client_store.entries.size(), 3, "the whole list arrived")
	for id: String in ["k1_body", "k1_arm"]:
		var gap: float = host_store.node_of(id).global_position.distance_to(client_store.node_of(id).global_position)
		assert_lt(gap, 0.001, "%s where the host has it" % id)
	await wait_until(func() -> bool: return bool(host_store.entries[2]["settled"]) and bool(client_store.entries[2]["settled"]), KillRemains.SETTLE_SECONDS + 1.5)
	var landed: float = host_store.node_of("k2_arm").global_position.distance_to(client_store.node_of("k2_arm").global_position)
	assert_lt(landed, 0.001, "the falling arm landed in the same place for the late joiner")
