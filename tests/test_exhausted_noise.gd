extends GutTest
## MA-29: being out of breath makes a 4 m noise for 4 s, the host knows it for clients through
## PlayerSync.net_exhausted, and a climb makes a 4 m noise when it starts.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _noise: NoiseSystem
var _heard: Array[Dictionary] = []


func before_each() -> void:
	_heard.clear()
	_noise = add_child_autofree(NoiseSystem.new())
	_noise.noise_made.connect(func(_at: Vector3, radius: float, kind: int, peer: int) -> void:
		_heard.append({"radius": radius, "kind": kind, "peer": peer}))
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5


func _player(peer_id: int) -> Player:
	var player: Player = PLAYER.instantiate()
	player.name = str(peer_id)
	player.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(player)
	return player


func _breaths() -> int:
	var count: int = 0
	for noise: Dictionary in _heard:
		if noise["kind"] == NoiseSystem.Kind.GASP and noise["radius"] == 4.0:
			count += 1
	return count


func test_the_timing_is_one_pulse_a_second_for_four_seconds() -> void:
	var breath: BreathNoise = BreathNoise.new()
	var pulses: int = 0
	for step: int in 100:
		if breath.tick(0.1, true):
			pulses += 1
	assert_eq(pulses, 4, "10 s out of breath, but only the first 4 s are loud")
	assert_false(breath.tick(0.1, false))
	assert_true(breath.tick(0.1, true), "a new exhaustion starts at once")


func test_recovering_early_stops_the_pulses() -> void:
	var breath: BreathNoise = BreathNoise.new()
	assert_true(breath.tick(0.1, true))
	for step: int in 20:
		assert_false(breath.tick(0.05, false))
	assert_false(breath.tick(0.5, false))


func test_a_player_who_runs_out_of_stamina_pants_at_four_metres() -> void:
	var player: Player = _player(1)
	await wait_physics_frames(2)
	(player.get_node(^"%Stamina") as Stamina).spend(1000.0)
	await wait_physics_frames(2)
	assert_gte(_breaths(), 1, "the first pulse comes at once")
	assert_eq(_heard[0]["peer"], 1)


func test_a_rested_player_is_silent() -> void:
	_player(1)
	await wait_physics_frames(10)
	assert_eq(_breaths(), 0)


func test_the_host_hears_a_client_through_the_synced_flag() -> void:
	var remote: Player = _player(2)
	await wait_physics_frames(2)
	assert_eq(_breaths(), 0)
	(remote.get_node(^"Sync") as PlayerSync).net_exhausted = true
	await wait_physics_frames(2)
	assert_gte(_breaths(), 1)
	assert_eq(_heard[_heard.size() - 1]["peer"], 2)


func test_the_owner_publishes_the_exhausted_flag_and_it_is_replicated() -> void:
	var player: Player = _player(1)
	await wait_physics_frames(2)
	var sync: PlayerSync = player.get_node(^"Sync") as PlayerSync
	assert_false(sync.net_exhausted)
	(player.get_node(^"%Stamina") as Stamina).spend(1000.0)
	await wait_physics_frames(2)
	assert_true(sync.net_exhausted)
	var config: SceneReplicationConfig = sync.replication_config
	assert_true(config.get_properties().has(NodePath("Sync:net_exhausted")))


func test_a_dead_player_does_not_pant() -> void:
	var player: Player = _player(1)
	await wait_physics_frames(2)
	player.is_dead = true
	(player.get_node(^"%Stamina") as Stamina).spend(1000.0)
	await wait_physics_frames(5)
	assert_eq(_breaths(), 0)


func test_a_climb_makes_a_four_metre_noise_when_it_starts() -> void:
	var player: Player = _player(1)
	await wait_physics_frames(2)
	_heard.clear()
	player.climb_to(Vector3(0.0, 1.0, -1.0))
	var climbs: int = 0
	for noise: Dictionary in _heard:
		if noise["kind"] == NoiseSystem.Kind.CLIMB:
			climbs += 1
			assert_eq(noise["radius"], 4.0)
	assert_eq(climbs, 1)
