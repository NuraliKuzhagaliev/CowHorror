extends GutTest
## The kill scene (docs/KILL_SCENE.md): its timeline, the event that carries it, the remains it leaves (limit, save and
## restore) and one whole kill in a solo game: Zorka in her combat form catches the player, the stages run in order,
## the victim dies at the end, the arm and the body stay, nothing is removed later.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
## The whole scene runs this much faster in the solo test (physics too), so it takes a few seconds.
const SPEED_UP: float = 3.0

var _root: Node3D


func before_each() -> void:
	_root = Node3D.new()
	_root.name = "KillTestRoot"
	add_child(_root)


func after_each() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(_root):
		_root.free()
	await wait_process_frames(2)


# ---- timeline -----------------------------------------------------------------------------------------------------

func test_stages_run_in_order_and_the_turn_only_when_needed() -> void:
	var with_turn: KillTimeline = KillTimeline.make(1.0, true)
	var order: Array[int] = []
	var t: float = 0.0
	while t < with_turn.total():
		var stage: int = with_turn.stage_at(t)
		if order.is_empty() or order[order.size() - 1] != stage:
			order.append(stage)
		t += 0.05
	assert_eq(order, [0, 1, 2, 3, 4, 5], "CATCH TURN ARM_RIP GUT_STAB HEAD_EAT DONE")
	var straight: KillTimeline = KillTimeline.make(1.0, false)
	order.clear()
	t = 0.0
	while t < straight.total():
		var stage: int = straight.stage_at(t)
		if order.is_empty() or order[order.size() - 1] != stage:
			order.append(stage)
		t += 0.05
	assert_eq(order, [0, 2, 3, 4, 5], "no TURN for a victim who faces her")
	assert_almost_eq(with_turn.total() - straight.total(), KillTimeline.TURN_SECONDS, 0.001)


func test_moments_are_in_time_order_and_the_point_of_no_return_is_the_rip() -> void:
	var timeline: KillTimeline = KillTimeline.make(2.0, true)
	var names: Array[StringName] = []
	var last: float = -1.0
	for moment: Array in timeline.moments():
		assert_gte(float(moment[0]), last)
		last = float(moment[0])
		names.append(moment[1] as StringName)
	assert_eq(names, [&"grab", &"wrench", &"rip", &"stab", &"bite", &"drop", &"land"])
	var rip: float = timeline.start_of(KillTimeline.Stage.ARM_RIP) + KillTimeline.RIP_AT
	assert_false(timeline.is_committed(rip - 0.01))
	assert_true(timeline.is_committed(rip))


func test_catch_length_follows_her_decay_within_limits() -> void:
	assert_eq(KillTimeline.catch_for_decay(ZorkaCombat.TOTAL, ZorkaCombat.TOTAL), KillTimeline.CATCH_MIN)
	assert_almost_eq(KillTimeline.catch_for_decay(ZorkaCombat.TOTAL - 2.0, ZorkaCombat.TOTAL), 2.0, 0.001)
	assert_eq(KillTimeline.catch_for_decay(0.0, ZorkaCombat.TOTAL), KillTimeline.CATCH_MAX)


func test_facing_her_needs_no_turn_side_and_back_do() -> void:
	# Yaw 0 looks along -Z.
	assert_false(KillTimeline.needs_turn(0.0, Vector3(0.0, 0.0, -3.0)), "facing her")
	assert_false(KillTimeline.needs_turn(0.0, Vector3(1.0, 0.0, -3.0)), "a little off")
	assert_true(KillTimeline.needs_turn(0.0, Vector3(3.0, 0.0, 0.0)), "she is at the side")
	assert_true(KillTimeline.needs_turn(0.0, Vector3(0.0, 0.0, 3.0)), "she is behind")


# ---- event --------------------------------------------------------------------------------------------------------

func test_the_event_survives_the_trip_and_junk_is_refused() -> void:
	var event: KillEvent = _event()
	var back: KillEvent = KillEvent.from_array(event.to_array())
	assert_not_null(back)
	assert_eq(back.id, event.id)
	assert_eq(back.victim_peer, 7)
	assert_eq(back.victim_at, event.victim_at)
	assert_eq(back.seed_value, event.seed_value)
	assert_eq(back.arm_side, 1)
	var bad: Array = event.to_array()
	bad[4] = NAN
	assert_null(KillEvent.from_array(bad), "not a number")
	bad = event.to_array()
	bad[2] = 9
	assert_null(KillEvent.from_array(bad), "no such character")
	bad = event.to_array()
	bad[0] = "../../x"
	assert_null(KillEvent.from_array(bad), "an id that is a path")
	assert_null(KillEvent.from_array([1, 2, 3]), "too short")


# ---- remains ------------------------------------------------------------------------------------------------------

func test_a_body_and_an_arm_are_built_and_saved_and_come_back_the_same() -> void:
	_floor()
	var store: KillRemains = KillRemains.ensure_in(_root)
	var lie: Transform3D = Transform3D(Basis(Vector3.UP, 0.7), Vector3(2.0, 0.0, -1.0))
	store.add_corpse("k1_body", 1, 0, lie)
	store.add_arm("k1_arm", 1, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0)), Vector3(2.0, 1.0, 0.0), Vector3.ZERO)
	assert_eq(store.entries.size(), 2)
	var corpse: KillBody = store.node_of("k1_body").get_node(^"Corpse") as KillBody
	assert_not_null(corpse)
	assert_false(corpse.has_part(KillPose.HEAD), "the head was eaten")
	assert_false(corpse.has_part(KillPose.ARM_RIGHT), "the right arm is gone")
	assert_true(corpse.has_part(KillPose.ARM_LEFT))
	var arm: RigidBody3D = store.node_of("k1_arm") as RigidBody3D
	assert_not_null(arm, "the arm is a rigid body")
	assert_gt((arm.get_node(^"Mesh") as MeshInstance3D).mesh.get_surface_count(), 0, "cut from the character's mesh")
	await wait_until(func() -> bool: return bool(store.entries[1]["settled"]), KillRemains.SETTLE_SECONDS + 2.0)
	assert_true(bool(store.entries[1]["settled"]), "it came to rest")
	assert_lt(arm.global_position.y, 0.5, "on the floor, not in the air")
	var resting: Transform3D = arm.global_transform
	await wait_seconds(1.0)
	assert_true(is_instance_valid(arm) and arm.is_inside_tree(), "nothing is removed by a timer")
	var state: Dictionary = store.get_state()
	var json: String = JSON.stringify(state)
	store.set_state({"remains": []})
	await wait_process_frames(2)
	assert_eq(store.entries.size(), 0, "an empty save clears them")
	store.set_state(JSON.parse_string(json) as Dictionary)
	await wait_process_frames(2)
	assert_eq(store.entries.size(), 2, "back from the save (through JSON, as on disk)")
	var again: Node3D = store.node_of("k1_arm")
	assert_lt(again.global_position.distance_to(resting.origin), 0.001, "where it lay")
	assert_true((again as RigidBody3D).freeze, "a settled arm comes back at rest")
	assert_lt(store.node_of("k1_body").global_position.distance_to(lie.origin), 0.001)


func test_over_the_limit_the_oldest_lose_physics_but_stay() -> void:
	var store: KillRemains = KillRemains.ensure_in(_root)
	var count: int = KillRemains.MAX_LIVE + 3
	for index: int in count:
		store.add_arm("a%d" % index, 2, index % 2, Transform3D(Basis.IDENTITY, Vector3(float(index), 5.0, 0.0)), Vector3.ZERO, Vector3.ZERO)
	assert_eq(store.entries.size(), count, "nothing is deleted")
	assert_eq(store.live_count(), KillRemains.MAX_LIVE)
	for index: int in 3:
		var oldest: RigidBody3D = store.node_of("a%d" % index) as RigidBody3D
		assert_true(bool(store.entries[index]["inert"]))
		assert_true(oldest.freeze, "frozen where it is")
		assert_true((oldest.get_child(1) as CollisionShape3D).disabled, "no shape")
		assert_true(oldest.is_inside_tree(), "still there")
	assert_false((store.node_of("a3") as RigidBody3D).freeze, "the newer ones still fall")


func test_a_broken_list_is_read_without_harm() -> void:
	var junk: Array = [
		{"id": "ok_1", "kind": "arm", "ch": 0, "side": 0, "t": KillRemains.pack(Transform3D.IDENTITY)},
		{"id": "../x", "kind": "arm", "ch": 0, "side": 0, "t": KillRemains.pack(Transform3D.IDENTITY)},
		{"id": "bad_kind", "kind": "head", "ch": 0, "side": 0, "t": KillRemains.pack(Transform3D.IDENTITY)},
		{"id": "bad_ch", "kind": "arm", "ch": 12, "side": 0, "t": KillRemains.pack(Transform3D.IDENTITY)},
		{"id": "bad_t", "kind": "corpse", "ch": 0, "side": 0, "t": [1, 2, 3]},
		{"id": "zero_t", "kind": "corpse", "ch": 0, "side": 0, "t": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
		"not a dictionary",
	]
	var read: Array[Dictionary] = KillRemains.read_list(junk)
	assert_eq(read.size(), 1)
	assert_eq(read[0]["id"], "ok_1")
	assert_eq(KillRemains.read_list("nope").size(), 0)


# ---- one kill, solo -----------------------------------------------------------------------------------------------

func test_a_solo_kill_plays_every_stage_kills_and_leaves_remains() -> void:
	_floor()
	_root.add_child(NoiseSystem.new())
	var deaths: DeathDirector = DeathDirector.new()
	_root.add_child(deaths)
	var director: KillDirector = KillDirector.new()
	director.deaths = deaths
	_root.add_child(director)
	var cow: Zorka = Zorka.new()
	cow.name = "Zorka"
	_root.add_child(cow)
	cow.global_position = Vector3(0.0, 0.05, 0.0)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	player.character = 1
	_root.add_child(player)
	# She stands at the origin; the player 1.4 m off along -Z, looking along -Z: the back to her.
	player.global_position = Vector3(0.0, 0.05, -1.4)
	player.rotation.y = 0.0
	await wait_physics_frames(3)
	cow.set_combat(true, false)
	await wait_physics_frames(2)
	assert_true(cow.combat, "in her combat form")
	var stages: Array[int] = []
	var moments: Array[StringName] = []
	cow._catch(player)
	assert_eq(cow.state, Zorka.State.HOLD, "she holds the victim for the scene")
	assert_eq(director.scenes.size(), 1, "the scene started")
	var scene: KillScene = director.scenes.values()[0] as KillScene
	scene.stage_changed.connect(func(stage: KillTimeline.Stage) -> void: stages.append(int(stage)))
	scene.moment_reached.connect(func(moment: StringName) -> void: moments.append(moment))
	stages.append(int(scene.stage))
	assert_true(scene.camera != null, "the victim's own peer gets the kill camera")
	assert_false((player.get_node(^"%Body") as Node3D).visible, "the real body is hidden")
	assert_true(player.input_locked, "no control")
	var total: float = scene.timeline.total()
	Engine.time_scale = SPEED_UP
	# GUT's waits run on the scaled clock too: this is game time.
	await wait_until(func() -> bool: return player.is_dead, total + 3.0)
	Engine.time_scale = 1.0
	assert_true(player.is_dead, "dead at the end")
	assert_eq(stages, [0, 1, 2, 3, 4, 5], "every stage, in order, with the turn (the back was to her)")
	assert_eq(moments, [&"grab", &"wrench", &"rip", &"stab", &"bite", &"drop", &"land"])
	assert_ne(cow.state, Zorka.State.HOLD, "she let go")
	var store: KillRemains = _root.get_node(^"KillRemains") as KillRemains
	assert_eq(store.entries.size(), 2, "the arm and the body")
	await wait_seconds(1.5)
	assert_eq(store.entries.size(), 2, "still there after the death")
	assert_false(player.input_locked, "controls given back (the spectator needs the mouse)")


func test_noise_and_a_second_catch_do_not_break_her_hold() -> void:
	_floor()
	_root.add_child(NoiseSystem.new())
	var director: KillDirector = KillDirector.new()
	_root.add_child(director)
	var cow: Zorka = Zorka.new()
	cow.name = "Zorka"
	_root.add_child(cow)
	var player: Player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	_root.add_child(player)
	player.global_position = Vector3(0.0, 0.05, -1.4)
	await wait_physics_frames(3)
	cow.set_combat(true, false)
	await wait_physics_frames(2)
	cow._catch(player)
	assert_eq(cow.state, Zorka.State.HOLD)
	cow._on_noise(cow.global_position + Vector3(3.0, 0.0, 0.0), 30.0, 0, 0)
	assert_eq(cow.state, Zorka.State.HOLD, "a teammate's noise does not pull her off the kill")
	cow._catch(player)
	assert_eq(director.scenes.size(), 1, "caught once, one scene")


func test_the_victims_peer_holds_the_kill_camera_until_the_death_is_in() -> void:
	var scene: KillScene = await _bare_scene()
	assert_not_null(scene.camera)
	assert_true(scene.camera.current, "the kill camera is the view")
	scene.time = scene.timeline.total() - 0.01
	await wait_process_frames(3)
	assert_true(is_instance_valid(scene), "waiting for the host's word")
	assert_true(scene.camera.current)


func test_a_rescue_lets_the_victim_go_and_a_commit_drops_the_body() -> void:
	var scene: KillScene = await _bare_scene()
	var player: Player = scene.victim
	scene.end_early(KillScene.Ending.RESCUED)
	assert_eq(scene.ending, KillScene.Ending.RESCUED)
	assert_true((player.get_node(^"%Body") as Node3D).visible, "the real body is back")
	assert_false(player.input_locked)
	await wait_process_frames(2)
	assert_false(is_instance_valid(scene), "the scene is gone")
	var late: KillScene = await _bare_scene()
	late.time = late.timeline.start_of(KillTimeline.Stage.ARM_RIP) + KillTimeline.RIP_AT + 0.05
	await wait_process_frames(2)
	assert_eq(late.remains.entries.size(), 1, "the arm is off")
	late.end_early(KillScene.Ending.COMMITTED)
	assert_eq(late.stage, KillTimeline.Stage.DONE, "past the rip the host commits: it drops dead")
	assert_eq(late.ending, KillScene.Ending.NONE, "the drop still plays")
	assert_eq(late.moments_done(), 6, "grab, wrench, rip, stab, bite, drop: the skipped ones happened silently")


func test_a_peer_ahead_of_the_hosts_rescue_takes_its_arm_back() -> void:
	var scene: KillScene = await _bare_scene()
	scene.time = scene.timeline.start_of(KillTimeline.Stage.ARM_RIP) + KillTimeline.RIP_AT + 0.02
	await wait_process_frames(2)
	assert_eq(scene.remains.entries.size(), 1, "this peer already tore it off")
	var store: KillRemains = scene.remains
	scene.end_early(KillScene.Ending.RESCUED)
	assert_eq(store.entries.size(), 0, "the host never did: the arm goes, as on the host")
	assert_true((scene.victim.get_node(^"%Body") as Node3D).visible, "the victim lives")


# ---- helpers ------------------------------------------------------------------------------------------------------

func _event() -> KillEvent:
	var event: KillEvent = KillEvent.new()
	event.id = "k1_ab"
	event.victim_peer = 7
	event.character = 2
	event.cow_path = "../Zorka"
	event.victim_at = Vector3(1.0, 0.0, -2.0)
	event.victim_yaw = 0.3
	event.cow_at = Vector3(0.0, 0.0, 0.0)
	event.seed_value = 1234
	event.catch_seconds = 1.2
	event.arm_side = 1
	return event


func _floor() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	_root.add_child(ground)


## A scene with a real (offline, own) victim and no cow.
func _bare_scene() -> KillScene:
	if _root.get_node_or_null(^"Ground") == null:
		_floor()
	var player: Player = _root.get_node_or_null(^"1") as Player
	if player == null:
		player = PLAYER_SCENE.instantiate() as Player
		player.name = "1"
		player.character = 0
		_root.add_child(player)
		await wait_physics_frames(2)
	var event: KillEvent = _event()
	event.victim_peer = 1
	event.character = 0
	var scene: KillScene = KillScene.new()
	_root.add_child(scene)
	scene.start(event, player, null, KillRemains.ensure_in(_root))
	await wait_process_frames(2)
	return scene
