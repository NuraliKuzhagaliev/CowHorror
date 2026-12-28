extends GutTest
## The lamps of the farm go out with the parts of the truck (`FarmDusk`).

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const PARTS: Array[int] = [FarmsteadRules.Step.FUEL, FarmsteadRules.Step.BATTERY, FarmsteadRules.Step.BELT, FarmsteadRules.Step.JACK_DOWN, FarmsteadRules.Step.KEYS]

var _level: Node3D
var _player: Player
var _dusk: FarmDusk
var _pickup: FarmPickup


func before_each() -> void:
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = FarmPickup.AT + Vector3(0.0, 0.3, 3.0)
	await wait_physics_frames(4)
	_level.story.set_physics_process(false)
	_dusk = _level.dusk
	_pickup = _level.pickup
	await wait_seconds(FarmDusk.LOOK_EVERY + 0.1)


func _dark() -> Array[String]:
	var found: Array[String] = []
	for lamps: Array in FarmDusk.STEPS:
		for lamp: String in lamps:
			if _dusk.is_out(lamp):
				found.append(lamp)
	return found


func test_every_lamp_of_the_list_is_on_the_map_and_shines() -> void:
	for lamps: Array in FarmDusk.STEPS:
		for lamp: String in lamps:
			var mesh: MeshInstance3D = _dusk._lamp(lamp)
			assert_not_null(mesh, lamp)
			if mesh != null and lamp != "farm_house_windows_lit":
				assert_gt(_dusk._lights_of(lamp, mesh).size(), 0, lamp + " has a light")
	assert_eq(_dark().size(), 0)


func test_how_many_are_dark_for_each_part() -> void:
	var dark: int = 0
	for parts: int in FarmDusk.STEPS.size() + 1:
		_dusk._show(parts)
		assert_eq(_dark().size(), dark, "%d parts" % parts)
		dark += FarmDusk.STEPS[parts].size() if parts < FarmDusk.STEPS.size() else 0
	var fence: Node3D = _level.farm.find_child("light_l_farm_fence_01", true, false) as Node3D
	assert_false(fence.visible)
	assert_null((_level.farm.find_child("farm_lantern_fence_01_halo", true, false) as MeshInstance3D).mesh)
	_dusk._show(0)
	assert_true(fence.visible, "lit again")
	assert_not_null((_level.farm.find_child("farm_lantern_fence_01_halo", true, false) as MeshInstance3D).mesh)
	assert_eq(_dark().size(), 0)
	var barn: Node3D = _level.farm.find_child("light_d_barn_flicker", true, false) as Node3D
	_dusk._show(4)
	assert_true(barn.visible, "the lamp over the board and the sack stays")


## One after the other, and only when somebody is outside to see it.
func test_they_wait_until_somebody_comes_out() -> void:
	watch_signals(_dusk)
	_pickup._apply_step(PARTS[0])
	await wait_seconds(FarmDusk.SEEN_FOR + 1.5)
	assert_eq(_dark().size(), 0, "everybody is still in the garage")
	_player.global_position = Vector3(80.0, 0.3, -60.0)
	await wait_seconds(FarmDusk.SEEN_FOR + 1.0)
	assert_signal_emitted_with_parameters(_dusk, "went_out", [1])
	assert_between(_dark().size(), 1, 4, "one after the other")
	await wait_seconds(FarmDusk.BETWEEN * 5.0)
	assert_eq(_dark().size(), FarmDusk.STEPS[0].size())


func test_a_checkpoint_shows_them_as_they_have_to_be() -> void:
	for part: int in PARTS.slice(0, 3):
		_pickup._apply_step(part)
	await wait_seconds(FarmDusk.LOOK_EVERY + 0.2)
	assert_eq(_dusk.step, 3, "three parts at once: that is a save")
	_pickup._apply_all(false, [])
	await wait_seconds(FarmDusk.LOOK_EVERY + 0.2)
	assert_eq(_dark().size(), 0, "lit again")


func test_somebody_says_it() -> void:
	var story: FarmsteadStory = _level.story
	story._on_lamps_out(1)
	for step: int in 10:
		story._talk.tick(1.0, _player.global_position)
	assert_has(story.narrator.heard, "FST_LAMP_1")
	story._on_lamps_out(2)
	assert_true(story._talk.is_over())
	story._on_lamps_out(3)
	for step: int in 10:
		story._talk.tick(1.0, _player.global_position)
	assert_has(story.narrator.heard, "FST_LAMP_3")
