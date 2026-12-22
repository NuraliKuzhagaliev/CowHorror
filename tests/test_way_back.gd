extends GutTest
## The way back after a death: nobody is left without a screen, with old fear or without the light they are owed.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _scenes: bool


func before_each() -> void:
	_scenes = CutscenePlayer.enabled


func after_each() -> void:
	CutscenePlayer.enabled = _scenes
	Engine.time_scale = 1.0


func _players(count: int, holder: Node) -> Array[Player]:
	var made: Array[Player] = []
	for index: int in count:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(index + 1)
		player.position = Vector3(index * 2.0, 0.05, 0.0)
		holder.add_child(player)
		made.append(player)
	return made


func test_two_hearts_at_once_leave_nobody_stuck() -> void:
	var deaths: DeathDirector = add_child_autofree(DeathDirector.new())
	var stress: StressDirector = add_child_autofree(StressDirector.new())
	stress.set_physics_process(false)
	stress.forced_active = true
	# There is no second peer here to send the values to.
	stress._send_clock = INF
	var holder: Node3D = add_child_autofree(Node3D.new())
	var team: Array[Player] = _players(2, holder)
	await wait_physics_frames(2)
	for peer: int in [1, 2]:
		stress._meter(peer).value = 100.0
	for _i: int in 200:
		if deaths.is_doomed:
			break
		stress._physics_process(0.05)
	assert_eq(deaths.dead_count(), 2)
	assert_engine_error("unknown peer ID: 2", "nobody is there to be told of the second heart")
	for _i: int in 80:
		stress._physics_process(0.05)
	deaths.reset()
	stress.relieve(2, 40.0)
	for _i: int in 1200:
		stress._physics_process(0.05)
	assert_false(stress._meter(2).failed, "the second heart stays failed")
	assert_lt(stress.value_of(2), 100.0)


func test_hud_after_kill_scene_and_team_death() -> void:
	CutscenePlayer.enabled = true
	var level: Node3D = Node3D.new()
	level.name = "Level"
	get_tree().root.add_child(level)
	var deaths: DeathDirector = add_child_autofree(DeathDirector.new())
	var holder: Node3D = add_child_autofree(Node3D.new())
	var team: Array[Player] = _players(2, holder)
	var hud: Control = add_child_autofree(Control.new())
	hud.add_to_group(CutscenePlayer.HUD_GROUP)
	await wait_physics_frames(2)
	var event: KillEvent = KillEvent.new()
	deaths.kill(2)
	event.id = "k1_a"
	event.victim_peer = 1
	event.victim_at = Vector3.ZERO
	event.cow_at = Vector3(0.0, 0.0, -2.0)
	event.catch_seconds = 1.0
	event.seed_value = 5
	var scene: KillScene = KillScene.new()
	level.add_child(scene)
	scene.finished.connect(func(_s: KillScene) -> void: deaths.kill(1))
	scene.start(event, team[0], null, KillRemains.ensure_in(level), 0.0)
	await wait_until(func() -> bool: return deaths.is_doomed, 25.0)
	await wait_seconds(0.5)
	assert_true(CutscenePlayer.is_any_running(), "the scene of the death runs")
	assert_false(hud.visible, "the kill scene let go, the scene of the death still holds the screen")
	var own: Camera3D = team[0].get_node(^"%Camera") as Camera3D
	assert_false(own.current, "the victim sees the scene too")
	await wait_seconds(5.5)
	assert_true(hud.visible, "the hud is back")
	level.queue_free()
	await wait_process_frames(2)


func test_a_spare_still_owed_survives_a_reload() -> void:
	var holder: Node3D = add_child_autofree(Node3D.new())
	var team: Array[Player] = _players(1, holder)
	var places: Array[Vector3] = [Vector3(3.0, 0.5, 0.0)]
	var spares: FlashlightSpares = FlashlightSpares.create(holder, places)
	await wait_physics_frames(2)
	assert_null(spares.battery_dead(Vector3.ZERO), "watched: it waits")
	spares.set_state(JSON.parse_string(JSON.stringify(spares.get_state())) as Dictionary)
	team[0].global_position = Vector3(50.0, 0.0, 0.0)
	await wait_seconds(2.5)
	assert_true(spares.shown.has(0), "the spare comes once nobody looks")


func test_the_living_leave_their_fear_behind() -> void:
	var main: Node = (load("res://core/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await wait_seconds(0.5)
	main.call(&"_start_chapter", 3)
	await wait_seconds(3.0)
	var stress: StressDirector = StressDirector.current
	var level: Node = main.get_node(^"Screen/SubViewport/Level")
	stress.add_stress(1, 80.0)
	var service: CheckpointService = CheckpointService.current
	service.last = service.snapshot(level, "cp3_1", Vector3(0.0, 1.0, 0.0), 10)
	main.call(&"_reload_checkpoint")
	await wait_seconds(1.5)
	assert_lt(stress.value_of(1), 5.0, "a new start at the checkpoint")
	main.free()
	await wait_process_frames(2)


func test_a_reload_by_hand_during_the_scene_is_the_only_one() -> void:
	var deaths: DeathDirector = add_child_autofree(DeathDirector.new())
	var holder: Node3D = add_child_autofree(Node3D.new())
	_players(2, holder)
	await wait_physics_frames(2)
	watch_signals(deaths)
	deaths.kill(1)
	deaths.kill(2)
	assert_true(deaths.is_going_back())
	deaths.reset()
	assert_false(deaths.is_going_back())
	await wait_seconds(DeathDirector.SCENE_SECONDS + DeathDirector.FADE_SECONDS + 0.5)
	assert_signal_emit_count(deaths, "restart_requested", 0)


func test_the_way_back_lasts_until_the_world_is_restored() -> void:
	var deaths: DeathDirector = add_child_autofree(DeathDirector.new())
	var holder: Node3D = add_child_autofree(Node3D.new())
	var team: Array[Player] = _players(1, holder)
	await wait_physics_frames(2)
	deaths.restart_requested.connect(func() -> void:
		deaths.reset()
		deaths.restoring())
	watch_signals(deaths)
	deaths.kill(1)
	await wait_seconds(DeathDirector.FADE_SECONDS * 3.0 + 0.5)
	assert_true(deaths.is_going_back(), "the level still loads")
	deaths.kill(1)
	assert_false(team[0].is_dead, "nobody dies on the way")
	deaths.restored()
	await wait_seconds(0.3)
	assert_false(deaths.is_going_back())
	assert_signal_emit_count(deaths, "restart_requested", 1)
