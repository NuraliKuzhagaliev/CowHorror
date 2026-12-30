extends GutTest
## The dreams of the captured: the host's rules, the worlds from a seed, and the whole way from falling asleep to waking.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRIEND: int = 7

var _level: Node3D
var _me: Player
var _dreams: DreamDirector


func before_each() -> void:
	_level = add_child_autofree(Node3D.new())
	_level.name = "DreamTestLevel"
	Graybox.box(_level, Vector3(60.0, 1.0, 60.0), Vector3(0.0, -0.5, 0.0), Color.GRAY)
	_me = add_child_autofree(PLAYER.instantiate())
	_me.global_position = Vector3(0.0, 0.1, 0.0)
	_dreams = DreamDirector.create(_level)
	await wait_physics_frames(3)


func _friend(peer: int, at: Vector3) -> Player:
	var friend: Player = PLAYER.instantiate()
	friend.name = str(peer)
	friend.set_multiplayer_authority(peer)
	add_child_autofree(friend)
	friend.global_position = at
	return friend


# ---- rules -------------------------------------------------------------------------------------------------

func test_two_sleepers_are_never_in_the_same_world() -> void:
	for roll: float in [0.0, 0.3, 0.6, 0.999]:
		var taken: Array[int] = []
		for sleeper: int in 4:
			var theme: int = DreamRules.pick_theme(taken, -1, roll)
			assert_does_not_have(taken, theme)
			taken.append(theme)


func test_the_next_dream_is_another_one_unless_no_other_is_free() -> void:
	for roll: float in [0.0, 0.5, 0.999]:
		assert_ne(DreamRules.pick_theme([], 2, roll), 2)
	assert_eq(DreamRules.pick_theme([0, 1, 3], 2, 0.5), 2)


func test_a_shout_beside_the_body_wakes_and_a_whisper_far_away_does_not() -> void:
	assert_almost_eq(DreamRules.voice_pressure(DreamRules.LOUD_VOICE, 1.0), 1.0, 0.001)
	assert_almost_eq(DreamRules.voice_pressure(DreamRules.QUIET_VOICE, 1.0), 0.0, 0.001)
	assert_almost_eq(DreamRules.voice_pressure(1.0, DreamRules.VOICE_FAR + 1.0), 0.0, 0.001)
	assert_gt(DreamRules.voice_pressure(0.2, 2.0), DreamRules.voice_pressure(0.1, 2.0))


func test_a_dream_kills_only_from_half_the_pressure() -> void:
	assert_false(DreamRules.is_lethal(0.49))
	assert_true(DreamRules.is_lethal(0.5))
	assert_true(DreamRules.believes_death(&"shadow", 1.0, 5.0))
	assert_false(DreamRules.believes_death(&"shadow", INF, 5.0))
	assert_true(DreamRules.believes_death(&"behind", INF, DreamRules.SOONEST_DEATH), "their scale can be down by now")
	assert_false(DreamRules.believes_death(&"nonsense", 0.0, 100.0))


func test_only_a_death_in_the_dream_leaves_a_pounding_heart() -> void:
	for how: StringName in DreamRules.DEATHS:
		assert_true(DreamRules.leaves_a_pounding_heart(how), how)
	for how: StringName in [&"shaken", &"loud", &"found", &"over", &"called"]:
		assert_false(DreamRules.leaves_a_pounding_heart(how), how)


func test_no_dream_goes_on_for_ever() -> void:
	assert_false(DreamRules.must_end(DreamRules.LONGEST - 1.0, 0.0))
	assert_true(DreamRules.must_end(DreamRules.LONGEST, 0.0))
	assert_true(DreamRules.must_end(0.0, DreamRules.LOUD_SECONDS))


func test_arman_leads_and_the_others_follow() -> void:
	assert_eq(DreamRules.friends([]), [-1] as Array[int], "alone: only Arman")
	assert_eq(DreamRules.friends([2, 3, 1]), [-1, 2, 3, 1] as Array[int])


# ---- the worlds --------------------------------------------------------------------------------------------

func _world(theme: StringName, number: int) -> DreamWorld:
	var world: DreamWorld = DreamWorld.create(theme, number)
	add_child_autofree(world)
	return world


## Where the solid things of a world stand.
func _solids(world: DreamWorld) -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	for node: Node in world.find_children("*", "CollisionShape3D", true, false):
		found.append((node as CollisionShape3D).global_position)
	return found


func test_the_same_seed_makes_the_same_world() -> void:
	for theme: StringName in DreamRules.THEMES:
		var one: PackedVector3Array = _solids(_world(theme, 42))
		assert_eq(one, _solids(_world(theme, 42)), theme)
		assert_ne(one, _solids(_world(theme, 43)), theme)


## Every corner of what is seen of a piece, and its solid things.
func _corners(piece: Node3D) -> Array:
	var found: Array = []
	for node: Node in piece.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for surface: int in mesh.get_surface_count():
			found.append(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	for node: Node in piece.find_children("*", "CollisionShape3D", true, false):
		found.append((node as CollisionShape3D).position)
	return found


func test_a_far_piece_is_made_over_some_ticks_and_is_the_same_as_one_made_at_once() -> void:
	for theme: StringName in DreamRules.THEMES:
		var world: DreamWorld = _world(theme, 42)
		for at: Vector2i in [Vector2i(5, 4), Vector2i(4, 5), Vector2i(-5, 4)]:
			var work: DreamPiece = world._begin(at)
			var ticks: int = 1
			while not work.work(0):
				ticks += 1
				assert_false(work.node.visible, "%s: nobody sees it half made" % theme)
			assert_gt(ticks, 4, "%s: in small steps" % theme)
			world._put(work)
			assert_true(work.node.visible)
			var slowly: Array = _corners(work.node)
			world._build(at)
			assert_false(work.node.visible, "the older one is gone")
			assert_eq(slowly, _corners(world._pieces[at]), "%s %s" % [theme, at])


func test_what_is_half_made_when_the_world_changes_is_left() -> void:
	var dream: Dream = Dream.create(2, 9, [-1] as Array[int])
	add_child_autofree(dream)
	var world: DreamWorld = dream.world
	await wait_until(func() -> bool: return world._work != null, 3.0)
	var half_made: Node3D = world._work.node
	world.renew()
	assert_null(world._work)
	assert_true(half_made.is_queued_for_deletion())
	await wait_until(func() -> bool: return world._stale.is_empty() and world._work == null and world.piece_count() == 49, 10.0)
	assert_eq(world.piece_count(), 49, "all of it stands")
	assert_true(world._stale.is_empty())


func test_every_material_of_the_worlds_is_in_the_artists_file() -> void:
	for theme: StringName in DreamRules.THEMES:
		for number: int in [1, 2]:
			for node: Node in _world(theme, number).find_children("*", "MeshInstance3D", true, false):
				var mesh: Mesh = (node as MeshInstance3D).mesh
				for surface: int in mesh.get_surface_count():
					assert_not_null(mesh.surface_get_material(surface), "%s %s" % [theme, node.get_path()])
				assert_eq((node as MeshInstance3D).layers, DreamBuilder.LAYER)
	assert_not_null(DreamKit.shell())


## A machine that has never drawn a dream needs up to 0.7 s to get ready for one: it does so while the farm is loading.
func test_all_a_dream_is_drawn_with_is_there_once_while_the_farm_loads() -> void:
	assert_true(FileAccess.get_file_as_string("res://game/farmstead/dreams/dream_director.gd").contains("DreamWarmUp.create(self)"))
	var warm: DreamWarmUp = DreamWarmUp.create(_level)
	var shown: Array[Material] = []
	for node: Node in warm.find_children("*", "GeometryInstance3D", true, false):
		var thing: GeometryInstance3D = node as GeometryInstance3D
		assert_eq(thing.layers, DreamBuilder.LAYER, "%s is seen by nobody on the farm" % thing.name)
		var mesh: Mesh = (thing as MeshInstance3D).mesh if thing is MeshInstance3D else null
		if mesh != null and thing.material_override == null:
			for surface: int in mesh.get_surface_count():
				shown.append(mesh.surface_get_material(surface))
	for material: StringName in DreamKit.materials():
		assert_has(shown, DreamKit.materials()[material], material)
	await wait_process_frames(DreamWarmUp.FRAMES + 2)
	assert_false(is_instance_valid(warm), "and then it goes")


func test_the_friends_have_a_free_way() -> void:
	for theme: StringName in DreamRules.THEMES:
		var world: DreamWorld = _world(theme, 5)
		world.position = Vector3(0.0, -300.0, 0.0)
		for tick: int in 49:
			world._follow(Vector2i(0, -1))
		await wait_physics_frames(3)
		assert_eq(world.scenery.routes.size(), 3, theme)
		for route: DreamRoute in world.scenery.routes:
			for index: int in route.points.size() - 1:
				var from: Vector3 = route.points[index] + Vector3.UP
				assert_true(world.is_clear(from, route.points[index + 1] + Vector3.UP), "%s leg %d" % [theme, index])
			for point: Vector3 in route.points:
				assert_true(world.has_ground(point), "%s ground at %s" % [theme, point])
		assert_true(world.has_ground(DreamWorld.START_AT), theme)
		assert_true(world.has_ground(world.scenery.realize_at + Vector3(0.0, 0.0, 3.0)), theme)
		world.free()


func test_a_face_looks_to_the_side_of_its_normal() -> void:
	var build: DreamBuilder = DreamBuilder.new()
	build.box(Vector3.ZERO, Vector3.ONE, &"m")
	var holder: Node3D = add_child_autofree(Node3D.new())
	build.commit(holder, {})
	var arrays: Array = (holder.get_child(0) as MeshInstance3D).mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	assert_eq(points.size(), 36)
	for index: int in range(0, points.size(), 3):
		var wound: Vector3 = (points[index + 2] - points[index]).cross(points[index + 1] - points[index])
		assert_gt(wound.dot(normals[index]), 0.0, "clockwise from the front, as Godot wants")
		assert_gt((points[index] - Vector3.ONE * 0.5).dot(normals[index]), 0.0, "outwards")


# ---- asleep and awake ----------------------------------------------------------------------------------------

func test_the_sleeper_lies_and_sees_the_dream() -> void:
	_dreams.sleep(1)
	await wait_physics_frames(5)
	assert_true(_dreams.is_asleep(1))
	assert_true(_me.is_asleep)
	assert_not_null(_dreams.dream)
	assert_true(_me.get_viewport().get_camera_3d() == _dreams.dream.walker.camera)
	assert_true(VoiceChat.is_asleep, "nobody hears a sleeper")
	await wait_seconds(CharacterAnimator.LIE_DOWN_SECONDS + 0.2)
	assert_eq((_me.get_node(^"%Animator") as CharacterAnimator).lying(), 1.0)


func test_waking_gives_everything_back() -> void:
	_dreams.sleep(1)
	await wait_physics_frames(5)
	watch_signals(_dreams)
	_dreams.wake(1, &"shaken")
	assert_signal_emitted_with_parameters(_dreams, "woke", [_me, &"shaken"])
	await wait_seconds(Dream.EYES_SHUT + 0.3)
	assert_false(_me.is_asleep)
	assert_false(_me.input_locked)
	assert_false(VoiceChat.is_asleep)
	assert_false(VoiceChat.sleeping_ears.is_valid())
	assert_true(_me.get_viewport().get_camera_3d() == _me.get_node(^"%Camera"))
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioMix.MASTER)))
	await wait_seconds(CharacterAnimator.GET_UP_SECONDS + 0.3)
	assert_eq((_me.get_node(^"%Animator") as CharacterAnimator).lying(), 0.0)


func test_a_friend_at_the_body_can_shake_them_awake() -> void:
	var friend: Player = _friend(FRIEND, Vector3(3.0, 0.1, 0.0))
	await wait_physics_frames(2)
	_dreams.sleep(FRIEND)
	await wait_physics_frames(3)
	assert_true(friend.is_asleep)
	assert_null(_dreams.dream, "their dream is on their own machine")
	var hold: Interactable = DreamDirector._touch_of(_dreams._sleepers[FRIEND])
	assert_eq(hold.hold_seconds, DreamRules.SHAKE_SECONDS)
	hold.progress = 0.7
	_dreams._tick(FRIEND, _dreams._sleepers[FRIEND], 0.016)
	assert_true(DreamRules.is_lethal(_dreams.pressure_of(FRIEND)), "shaking makes the dream deadly")
	hold.interacted.emit(_me)
	assert_false(_dreams.is_asleep(FRIEND))


func test_a_death_is_believed_only_when_the_dream_can_kill() -> void:
	_friend(FRIEND, Vector3(3.0, 0.1, 0.0))
	_dreams.sleep(1)
	await wait_physics_frames(3)
	_dreams._ask_died(&"shadow")
	assert_true(_dreams.is_asleep(1), "a calm dream kills nobody")
	_dreams.set_wake_pressure(1, 0.8)
	await wait_physics_frames(2)
	_dreams._ask_died(&"nonsense")
	assert_true(_dreams.is_asleep(1))
	_dreams._ask_died(&"shadow")
	assert_false(_dreams.is_asleep(1))


func test_who_dies_in_the_dream_wakes_with_a_pounding_heart_and_who_is_shaken_does_not() -> void:
	var stress: StressDirector = StressDirector.new()
	stress.name = "DreamTestStress"
	stress.forced_active = true
	add_child_autofree(stress)
	await wait_physics_frames(2)
	_dreams.sleep(1)
	_dreams.wake(1, &"shaken")
	assert_lt(stress.value_of(1), 5.0, "only the dark they stand in")
	await wait_seconds(Dream.EYES_SHUT + 0.2)
	_dreams.sleep(1)
	_dreams._sleepers[1].asleep_for = DreamRules.SOONEST_DEATH
	_dreams._ask_died(&"behind")
	assert_false(_dreams.is_asleep(1))
	assert_eq(stress.value_of(1), DreamRules.POUNDING_STRESS)
	stress.relieve(1, 60.0)
	assert_eq(stress.value_of(1), DreamRules.POUNDING_STRESS, "no sweet helps")
	await wait_until(func() -> bool: return stress.own_pounding, 3.0)
	assert_true(stress.own_pounding, "their own machine shows and beats it")


func test_a_dream_that_will_not_end_is_ended() -> void:
	_dreams.sleep(1)
	_dreams._tick(1, _dreams._sleepers[1], DreamRules.LONGEST - 1.0)
	assert_true(_dreams.is_asleep(1))
	assert_eq(_dreams.pressure_of(1), 0.0, "nobody woke them")
	_dreams._tick(1, _dreams._sleepers[1], 2.0)
	assert_false(_dreams.is_asleep(1))


func test_a_reset_wakes_everybody_at_once() -> void:
	_friend(FRIEND, Vector3(3.0, 0.1, 0.0))
	_dreams.sleep(1)
	_dreams.sleep(FRIEND)
	await wait_physics_frames(2)
	_dreams.reset()
	assert_true(_dreams.sleepers().is_empty())
	assert_false(_me.is_asleep)
	assert_false(_me.input_locked)
	assert_null(_dreams.dream)


func test_a_sleeper_who_leaves_leaves_nothing() -> void:
	var friend: Player = _friend(FRIEND, Vector3(3.0, 0.1, 0.0))
	_dreams.sleep(FRIEND)
	friend.remove_from_group(&"players")
	_dreams._on_peer_left(FRIEND)
	await wait_physics_frames(2)
	assert_true(_dreams.sleepers().is_empty())
	assert_eq(_dreams.find_children("Touch*", "", true, false).size(), 0)


# ---- in the dream ----------------------------------------------------------------------------------------------

func test_a_pit_spits_back_when_calm_and_kills_when_woken() -> void:
	_friend(FRIEND, Vector3(3.0, 0.1, 0.0))
	_dreams.sleep(1)
	await wait_physics_frames(5)
	var dream: Dream = _dreams.dream
	watch_signals(dream)
	dream.walker.position.y = DreamWorld.FALL_DEPTH - 1.0
	await wait_physics_frames(2)
	assert_signal_not_emitted(dream, "died")
	assert_gt(dream.walker.position.y, -1.0)
	dream.set_pressure(0.9)
	dream.walker.position.y = DreamWorld.FALL_DEPTH - 1.0
	await wait_physics_frames(2)
	assert_signal_emitted_with_parameters(dream, "died", [&"fall"])


func test_the_friends_part_ways_and_the_sleeper_understands() -> void:
	for theme: int in DreamRules.THEMES.size():
		var dream: Dream = Dream.create(theme, 9, [-1, 0, 1, 2] as Array[int])
		add_child(dream)
		await wait_physics_frames(3)
		assert_eq(dream.friends.count_in_sight(), 4, dream.theme)
		assert_true(dream.walker.slow)
		dream.walker.frozen = true
		var seconds: float = 0.0
		while not dream.is_realized and seconds < 60.0:
			dream.friends._physics_process(0.05)
			seconds += 0.05
		assert_between(seconds, 15.0, 45.0, "%s: gone, and a while later one knows" % dream.theme)
		assert_false(dream.walker.slow)
		dream.free()


func test_a_runner_dissolves_before_a_calm_sleeper_and_catches_a_woken_one() -> void:
	var dream: Dream = Dream.create(3, 9, [-1] as Array[int])
	add_child_autofree(dream)
	await wait_physics_frames(3)
	watch_signals(dream)
	dream.friends.finish()
	dream.scares.scare(0.7)
	await wait_until(func() -> bool: return dream.scares.ghost_count() == 0, 10.0)
	assert_eq(dream.scares.ghost_count(), 0)
	assert_signal_not_emitted(dream, "died")
	dream.set_pressure(1.0)
	await wait_physics_frames(2)
	dream.scares.scare(0.1)
	await wait_until(func() -> bool: return dream.is_over, 10.0)
	assert_signal_emitted_with_parameters(dream, "died", [&"shadow"])


func test_the_big_lean_obeys_the_camera_shake_but_the_feet_slide_all_the_same() -> void:
	var before: float = Settings.camera_shake
	var walker: DreamWalker = DreamWalker.create(Environment.new())
	add_child_autofree(walker)
	walker.tilt = Dream.LEAN.y
	Settings.camera_shake = 0.0
	walker._process(0.016)
	assert_lt(walker.camera.global_basis.y.angle_to(Vector3.UP), deg_to_rad(3.0), "whoever gets sick sees nearly nothing of it")
	var slides: Vector3 = walker._slide()
	assert_gt(slides.length(), 1.0)
	Settings.camera_shake = 0.5
	walker._process(0.016)
	assert_between(walker.camera.global_basis.y.angle_to(Vector3.UP), Dream.LEAN.y * 0.45, Dream.LEAN.y * 0.6)
	Settings.camera_shake = 1.0
	walker._process(0.016)
	assert_almost_eq(walker.camera.global_basis.y.angle_to(Vector3.UP), Dream.LEAN.y, 0.01)
	assert_eq(walker._slide(), slides, "whatever the setting")
	Settings.camera_shake = before


func test_the_sky_breaks_faster_when_woken() -> void:
	var dream: Dream = Dream.create(2, 9, [-1] as Array[int])
	add_child_autofree(dream)
	await wait_physics_frames(2)
	dream.friends.finish()
	dream._break_sky(DreamRules.SKY_DELAY)
	dream._break_sky(12.0)
	assert_almost_eq(dream.sky_broken, 0.1, 0.02)
	dream.set_pressure(1.0)
	dream._break_sky(1.5)
	assert_almost_eq(dream.sky_broken, 0.61, 0.03)


func test_the_noise_comes_with_what_happens_and_ebbs() -> void:
	var dream: Dream = Dream.create(2, 9, [-1] as Array[int])
	add_child_autofree(dream)
	await wait_physics_frames(2)
	dream.set_process(false)
	dream.shock(&"jump")
	dream._drive_noise(0.5)
	assert_lt(dream.noise, 0.05, "who does not know that it is a dream sees an honest sky")
	dream.friends.finish()
	dream.scares.set_physics_process(false)
	dream.shock(&"jump")
	dream._drive_noise(0.5)
	assert_eq(dream.noise, 1.0)
	dream.shock(&"whisper")
	assert_eq(dream._shock.x, 1.0, "a whisper does not end a scare")
	for tick: int in 160:
		dream._drive_noise(0.05)
	assert_lt(dream.noise, 0.05, "calm again")
	dream.set_pressure(DreamRules.NOISE_FULL_AT)
	for tick: int in 10:
		dream._drive_noise(0.05)
	assert_eq(dream.noise, 1.0, "shaken")


func test_the_holes_are_where_the_ground_says() -> void:
	for theme: StringName in DreamRules.THEMES:
		var world: DreamWorld = _world(theme, 21)
		world.position = Vector3(0.0, -300.0, 0.0)
		for x: int in range(-4, 5):
			for z: int in range(-4, 5):
				if not world._pieces.has(Vector2i(x, z)):
					world._build(Vector2i(x, z))
		await wait_physics_frames(3)
		var holes: int = 0
		var wrong: int = 0
		for x: int in range(-60, 61, 2):
			for z: int in range(-60, 61, 2):
				var at: Vector3 = Vector3(x + 0.13, 0.0, z + 0.31)
				var gap: float = world.scenery.holes.distance(at.x, at.z)
				holes += int(gap < 0.0)
				# The wells of the stairs are openings of their own.
				var is_trap: bool = world.scenery.is_trap_piece(DreamWorld.piece_of(at))
				if absf(gap) > 0.6 and not is_trap and world.has_ground(at) != (gap > 0.0):
					wrong += 1
				if world.is_ground(at, 0.31):
					wrong += int(not world.has_ground(at))
				if world.scenery.in_intro(at.x, at.z):
					wrong += int(gap < 1.0)
		assert_gt(holes, 20, "%s has holes" % theme)
		assert_eq(wrong, 0, theme)
		world.free()


func test_nothing_of_the_nightmare_works_while_the_friends_still_walk_ahead() -> void:
	for theme: int in DreamRules.THEMES.size():
		var dream: Dream = Dream.create(theme, 9, [-1, 0] as Array[int])
		add_child(dream)
		await wait_physics_frames(3)
		watch_signals(dream.scares)
		watch_signals(dream.way)
		# On the brink of the first scare; and long enough for the places of a fork to be found.
		dream.scares._clock = 1000.0
		await wait_physics_frames(150)
		assert_false(dream.is_realized, dream.theme)
		assert_false(dream.way.is_physics_processing(), "%s: the way" % dream.theme)
		assert_false(dream.scares.is_physics_processing(), "%s: the scares" % dream.theme)
		assert_false(dream.trap.is_physics_processing(), "%s: the trap" % dream.theme)
		assert_signal_not_emitted(dream.scares, "happened", dream.theme)
		assert_signal_not_emitted(dream.way, "reached", dream.theme)
		assert_eq(dream.way.find_children("*", "DreamMark", true, false).size(), 0, "%s: marks" % dream.theme)
		assert_false(dream.way.right_place().is_finite(), dream.theme)
		assert_eq(dream.scale_of_it.value, 0.0, dream.theme)
		dream.friends.finish()
		assert_true(dream.way.is_physics_processing() and dream.scares.is_physics_processing() and dream.trap.is_physics_processing(), "%s: now it does" % dream.theme)
		dream.free()
