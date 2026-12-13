extends GutTest
## The chapter's puzzles at the level of single rules: the generator's co-op and solo ways, the window and
## loft reach numbers, the hint ladder entries, and key items that cannot be lost.

const LEVEL: PackedScene = preload("res://levels/farm/farm.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SPARK_PLUG: ItemData = preload("res://game/items/data/spark_plug.tres")
const WRENCH: ItemData = preload("res://game/items/data/wrench.tres")

var _holders: Array[Node] = []


func before_all() -> void:
	SeedService.seed_value = 4242
	for node: Node in [NoiseSystem.new(), DeathDirector.new(), Notebook.new()]:
		add_child(node)
		_holders.append(node)


func after_all() -> void:
	for node: Node in _holders:
		node.free()


func _generator() -> FarmGenerator:
	var generator: FarmGenerator = FarmGenerator.new()
	generator.plug_item = SPARK_PLUG
	generator.wrench_item = WRENCH
	add_child_autofree(generator)
	generator._apply_plug(true)
	return generator


func _player() -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	return player


func test_co_op_one_holds_the_choke_while_the_other_pulls_three_times() -> void:
	var generator: FarmGenerator = _generator()
	var player: Player = _player()
	await wait_physics_frames(2)
	assert_false(generator.is_choke_set())
	generator._choke.set_holding(player, true)
	assert_true(generator.is_choke_held(), "a friend holds E on the choke")
	generator._on_cord(player)
	generator._on_cord(player)
	assert_eq(generator.pulls, 2)
	generator._on_cord(player)
	assert_true(generator.is_running())


func test_letting_go_of_the_choke_makes_the_next_pull_cough_and_start_over() -> void:
	var generator: FarmGenerator = _generator()
	var player: Player = _player()
	await wait_physics_frames(2)
	generator._choke.set_holding(player, true)
	generator._on_cord(player)
	generator._on_cord(player)
	generator._choke.set_holding(player, false)
	generator._on_cord(player)
	assert_eq(generator.pulls, 0, "pulls start over")
	assert_false(generator.is_running())


func test_pulling_at_the_cord_makes_noise_each_time() -> void:
	var generator: FarmGenerator = _generator()
	var player: Player = _player()
	await wait_physics_frames(2)
	watch_signals(NoiseSystem.current)
	generator.wedged = true
	generator._on_cord(player)
	generator._on_cord(player)
	assert_signal_emit_count(NoiseSystem.current, "noise_made", 2)


func test_hints_for_the_generator_wait_until_the_step_is_open() -> void:
	var generator: FarmGenerator = _generator()
	assert_true(generator.is_solved, "not open yet counts as solved")
	generator.hints_open = true
	assert_false(generator.is_solved)
	generator.wedged = true
	generator.stage = Generator.Stage.RUNNING
	assert_true(generator.is_solved)


func test_the_wrench_is_used_up_by_the_wedge_and_the_plug_by_its_socket() -> void:
	var generator: FarmGenerator = _generator()
	generator._apply_plug(false)
	var player: Player = _player()
	await wait_physics_frames(2)
	generator._on_wedge(player)
	assert_false(generator.wedged, "no wrench, no wedge")
	generator._on_plug(player)
	assert_false(generator.plug_installed, "no plug, no socket")


func test_the_window_sill_is_out_of_reach_alone_and_in_reach_with_a_boost_or_the_crate() -> void:
	assert_gt(FarmHouse.SILL_HEIGHT, Climbable.MAX_HEIGHT, "alone from the ground: too high")
	assert_lte(FarmHouse.SILL_HEIGHT, Climbable.MAX_HEIGHT + BoostSpot.EXTRA_HEIGHT, "with a boost: reachable")
	assert_lte(FarmHouse.SILL_HEIGHT - 1.0, Climbable.MAX_HEIGHT, "from the crate (1 m): reachable")
	assert_gt(FarmBarn.LOFT_TOP - 1.2, Climbable.MAX_HEIGHT, "the loft from the hay bale needs a boost")
	assert_lte(FarmBarn.LOFT_TOP - 1.2, Climbable.MAX_HEIGHT + BoostSpot.EXTRA_HEIGHT)
	assert_lte(1.2, Climbable.MAX_HEIGHT, "the hay bale itself can be climbed alone")


func test_a_real_climb_up_to_the_window_sill() -> void:
	var level: Node3D = add_child_autofree(LEVEL.instantiate())
	var player: Player = _player()
	level.monsters.zorka.process_mode = Node.PROCESS_MODE_DISABLED
	var sill: Climbable = level.house.window_sill
	player.global_position = Vector3(34.0, 0.05, -54.8)
	player.rotation.y = PI
	await wait_physics_frames(3)
	sill._on_interacted(player)
	await wait_physics_frames(3)
	assert_false(player.is_climbing, "from the ground the sill is too high")
	(sill.boost as BoostSpot)._apply_boost(true, 1)
	sill._on_interacted(player)
	await wait_physics_frames(2)
	assert_true(player.is_climbing, "a boost gets a player up")
	await wait_seconds(1.5)
	assert_gt(player.global_position.y, 1.5)
	(sill.boost as BoostSpot)._apply_boost(false, 0)
	# The crate under the sill: standing on it, the sill is a short step.
	level.house.crate_step.collision_layer = 1
	player.global_position = Vector3(34.0, 1.05, -54.7)
	player.rotation.y = PI
	await wait_physics_frames(3)
	sill._on_interacted(player)
	await wait_physics_frames(2)
	assert_true(player.is_climbing, "from the crate the sill is a short climb")


func test_each_puzzle_without_nodes_of_its_own_has_three_hints_that_wait_until_open() -> void:
	var level: Node3D = add_child_autofree(LEVEL.instantiate())
	await wait_physics_frames(2)
	var hoist_hint: HintPuzzle = level.get_node("Hint_farm_hoist") as HintPuzzle
	assert_eq(hoist_hint.hint_keys.size(), 3)
	assert_true(hoist_hint.is_solved, "closed until the power is on")
	level.progress.set_flag(&"power")
	assert_false(hoist_hint.is_solved)
	var directors: HintDirector = add_child_autofree(HintDirector.new())
	var loft: HintPuzzle = level.get_node("Hint_farm_loft") as HintPuzzle
	assert_false(loft.is_solved)
	# Only the loft is open and unsolved for the ladder; the others are shut or belong to later steps.
	for node: Node in get_tree().get_nodes_in_group(&"puzzles"):
		if node != loft:
			node.remove_from_group(&"puzzles")
	directors.advance(0.0)
	directors.advance(181.0)
	assert_eq(directors.rung(), 1, "after 3 minutes the first rung is spoken")
	directors.advance(180.0)
	assert_true(Notebook.current.has_note("C4_HINT_LOFT_2"), "after 6 minutes")
	directors.advance(240.0)
	assert_true(Notebook.current.has_note("C4_HINT_LOFT_3"), "after 10 minutes")
	# P7 and P10 carry hints of their own.
	assert_eq(level.barn.tank_lock.hint_keys.size(), 3)
	assert_eq(level.power.generator.hint_keys.size(), 3)


func test_a_key_item_out_of_reach_for_thirty_seconds_goes_home() -> void:
	var keeper: KeyItemKeeper = add_child_autofree(KeyItemKeeper.new())
	var item: WorldItem = (load("res://game/items/world_item.tscn") as PackedScene).instantiate() as WorldItem
	item.data = load("res://game/ch4/data/fuse_red.tres") as ItemData
	item.position = Vector3(2.0, 0.3, 2.0)
	add_child_autofree(item)
	keeper.guard(item)
	item.global_position = Vector3(2.0, -30.0, 2.0)
	keeper._check(item, 20.0)
	assert_lt(item.global_position.y, -20.0, "not yet")
	keeper._check(item, 10.0)
	assert_almost_eq(item.global_position, Vector3(2.0, 0.3, 2.0), Vector3(0.01, 0.01, 0.01))
	item.global_position = Vector3(30.0, -3.7, -40.0)
	keeper._check(item, 60.0)
	assert_lt(item.global_position.y, -3.0, "an item on the cellar floor is not lost")
