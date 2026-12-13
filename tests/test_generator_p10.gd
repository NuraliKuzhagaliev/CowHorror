extends GutTest
## MA-17: puzzle P10 follows GDD section 11 and 8 (4C): fuel, then the spark plug, then the choke
## (held or wedged), then three pulls that each make noise; the running engine is heard 25 m around.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const CANISTER: ItemData = preload("res://game/items/data/canister.tres")
const SPARK_PLUG: ItemData = preload("res://game/items/data/spark_plug.tres")
const WRENCH: ItemData = preload("res://game/items/data/wrench.tres")

var _noise: NoiseSystem
var _radii: Array[float] = []


func before_each() -> void:
	_radii.clear()
	_noise = add_child_autofree(NoiseSystem.new())
	_noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _peer: int) -> void: _radii.append(radius))


func _generator(needs_fuel: bool = false) -> FarmGenerator:
	var generator: FarmGenerator = FarmGenerator.new()
	generator.plug_item = SPARK_PLUG
	generator.wrench_item = WRENCH
	if needs_fuel:
		generator.fuel = CANISTER
	add_child_autofree(generator)
	return generator


func _player() -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	return player


func _carry(player: Player, data: ItemData) -> void:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = data
	add_child_autofree(item)
	player.inventory.pick_up(item)
	await wait_physics_frames(1)


func test_the_running_engine_is_heard_25_m_around() -> void:
	assert_eq(Generator.RUN_NOISE_RADIUS, 25.0)
	var generator: FarmGenerator = _generator()
	generator._apply_stage(Generator.Stage.RUNNING)
	generator._physics_process(0.1)
	assert_eq(_radii, [25.0] as Array[float])


func test_each_of_the_three_pulls_makes_noise_and_the_last_one_starts_the_engine_loudly() -> void:
	var generator: FarmGenerator = _generator()
	var player: Player = _player()
	await wait_physics_frames(2)
	generator._apply_plug(true)
	generator._apply_wedged(true)
	for pull: int in 3:
		generator._on_cord(player)
	assert_true(generator.is_running())
	assert_eq(_radii.size(), 3, "one noise event per pull")
	assert_eq(_radii[0], FarmGenerator.PULL_RADIUS)
	assert_eq(_radii[1], FarmGenerator.PULL_RADIUS)
	assert_eq(_radii[2], Generator.START_NOISE_RADIUS, "a successful start is loud")


func test_the_base_generator_start_is_loud_too() -> void:
	var generator: Generator = add_child_autofree(Generator.new())
	var player: Player = _player()
	await wait_physics_frames(2)
	generator._apply_stage(Generator.Stage.CHOKED)
	generator._on_cord(player)
	assert_true(generator.is_running())
	assert_has(_radii, Generator.START_NOISE_RADIUS)


func test_the_phases_go_fuel_plug_choke_run() -> void:
	var generator: FarmGenerator = _generator(true)
	var player: Player = _player()
	await wait_physics_frames(2)
	assert_eq(generator.phase(), FarmGenerator.Phase.EMPTY)
	generator._apply_stage(Generator.Stage.FUELED)
	assert_eq(generator.phase(), FarmGenerator.Phase.FUELED)
	generator._apply_plug(true)
	assert_eq(generator.phase(), FarmGenerator.Phase.PLUGGED)
	generator._choke.set_holding(player, true)
	assert_eq(generator.phase(), FarmGenerator.Phase.CHOKED, "held by a friend")
	generator._choke.set_holding(player, false)
	assert_eq(generator.phase(), FarmGenerator.Phase.PLUGGED)
	generator._apply_wedged(true)
	assert_eq(generator.phase(), FarmGenerator.Phase.CHOKED, "or wedged with the wrench")
	generator._apply_stage(Generator.Stage.RUNNING)
	assert_eq(generator.phase(), FarmGenerator.Phase.RUNNING)


func test_the_plug_goes_in_only_after_the_fuel() -> void:
	var generator: FarmGenerator = _generator(true)
	var player: Player = _player()
	await wait_physics_frames(2)
	await _carry(player, SPARK_PLUG)
	generator._on_plug(player)
	assert_false(generator.plug_installed, "no fuel yet: the plug stays in the hand")
	assert_not_null(player.inventory.find_item(SPARK_PLUG))
	generator._apply_stage(Generator.Stage.FUELED)
	generator._on_plug(player)
	assert_true(generator.plug_installed)


func test_the_wrench_wedge_needs_fuel_and_the_plug_first_and_is_kept_in_hand_until_then() -> void:
	var generator: FarmGenerator = _generator(true)
	var player: Player = _player()
	await wait_physics_frames(2)
	await _carry(player, WRENCH)
	generator._on_wedge(player)
	assert_false(generator.wedged)
	generator._apply_stage(Generator.Stage.FUELED)
	generator._on_wedge(player)
	assert_false(generator.wedged, "still no plug")
	assert_not_null(player.inventory.find_item(WRENCH), "the wrench was not used up")
	generator._apply_plug(true)
	generator._on_wedge(player)
	assert_true(generator.wedged)


func test_a_pull_without_the_choke_coughs_and_starts_over() -> void:
	var generator: FarmGenerator = _generator()
	var player: Player = _player()
	await wait_physics_frames(2)
	generator._apply_plug(true)
	generator._apply_wedged(true)
	generator._on_cord(player)
	generator._on_cord(player)
	generator._apply_wedged(false)
	_radii.clear()
	generator._on_cord(player)
	assert_eq(generator.pulls, 0)
	assert_eq(_radii, [Generator.COUGH_RADIUS] as Array[float])
