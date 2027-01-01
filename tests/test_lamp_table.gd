extends GutTest
## The lamps of the maps (LampTable), the pools they make with real dark between them, which of them throw shadows
## (LampShadows) and which hum (LampHum).

## A lamp of the steppe road hangs so high, and the next one stands so far off (metres).
const HEIGHT: float = 8.8
const APART: float = 34.0

var _level: Node3D
var _quality: int


func before_each() -> void:
	_quality = Settings.quality
	_level = add_child_autofree(Node3D.new()) as Node3D


func after_each() -> void:
	Settings.quality = _quality


func _lamp(called: String, at: Vector3) -> Light3D:
	var light: Light3D = LampTable.make(called)
	var anchor: Node3D = Node3D.new()
	anchor.name = called
	anchor.add_child(light)
	_level.add_child(anchor)
	anchor.global_position = at
	return light


func test_every_lamp_of_the_maps_has_a_kind_and_gives_light() -> void:
	for scene: String in ["res://assets/farm/models/env_farm.glb", "res://assets/riverside/models/env_riverside_seg01.glb", "res://assets/riverside/models/env_riverside_seg02.glb"]:
		var state: SceneState = (load(scene) as PackedScene).get_state()
		var count: int = 0
		for index: int in state.get_node_count():
			var called: String = state.get_node_name(index)
			if not called.begins_with("light_"):
				continue
			count += 1
			var light: Light3D = autofree(LampTable.make(called)) as Light3D
			assert_gt(light.light_energy, 0.2, called)
			assert_true(LampTable.TABLE.has(LampTable.kind_of(called)), called)
		assert_gt(count, 10, scene)
	assert_eq(LampTable.kind_of("light_u_azs_02"), LampTable.Kind.CANOPY)
	assert_eq(LampTable.kind_of("light_u_azs_06"), LampTable.Kind.HALL)
	assert_eq(LampTable.kind_of("light_u_azs_spill_1"), LampTable.Kind.SPILL)
	assert_eq(LampTable.kind_of("light_u_01"), LampTable.Kind.UNDERPASS)
	assert_eq(LampTable.kind_of("light_d_garage_gate_flicker"), LampTable.Kind.COLD_BULB)
	assert_eq(LampTable.kind_of("light_s_farm_yard"), LampTable.Kind.YARD)
	assert_eq(LampTable.kind_of("light_sw_03_flicker"), LampTable.Kind.STREET)


func test_the_road_is_pools_of_light_with_dark_between() -> void:
	var under: float = LampTable.light_on_the_ground(LampTable.Kind.STREET, HEIGHT, 0.0)
	assert_gt(under, 1.5, "right under it one is in the light")
	assert_gt(LampTable.light_on_the_ground(LampTable.Kind.STREET, HEIGHT, 4.0), under * 0.3)
	assert_lt(LampTable.light_on_the_ground(LampTable.Kind.STREET, HEIGHT, APART * 0.5), 0.05, "half way to the next it is dark")


func test_as_many_lamps_cast_shadows_as_the_setting_pays_for() -> void:
	for index: int in 5:
		_lamp("light_s_%02d" % index, Vector3(index * 5.0, HEIGHT, 0.0))
	var shadows: LampShadows = LampShadows.create(_level)
	shadows.set_process(false)
	var most: Dictionary[int, int] = {Settings.Quality.VERY_LOW: 0, Settings.Quality.LOW: 0, Settings.Quality.MEDIUM: 1, Settings.Quality.HIGH: 3}
	for quality: int in most:
		Settings.quality = quality
		shadows.choose(Vector3.ZERO, Settings.lamp_shadows())
		assert_eq(shadows.casting.size(), most[quality], "the low settings pay for no street lamp")
		assert_eq(_casting(), most[quality], "and the others do not")


func test_the_low_settings_keep_the_bulb_of_the_room_and_his_lantern() -> void:
	for quality: int in [Settings.Quality.VERY_LOW, Settings.Quality.LOW]:
		_keeps_the_bulb_and_the_lantern(quality)


func _keeps_the_bulb_and_the_lantern(quality: int) -> void:
	for old: Node in _level.get_children():
		old.free()
	Settings.quality = quality
	_lamp("light_s_00", Vector3(1.0, HEIGHT, 0.0))
	var bulb: OmniLight3D = OmniLight3D.new()
	bulb.omni_range = 6.0
	bulb.position = Vector3(2.0, 2.0, 0.0)
	bulb.add_to_group(LampTable.CASTS)
	_level.add_child(bulb)
	var shadows: LampShadows = LampShadows.create(_level)
	shadows.set_process(false)
	shadows.choose(Vector3.ZERO, Settings.lamp_shadows())
	assert_eq(shadows.casting, [bulb] as Array[Light3D])
	var lantern: Light3D = _lamp("light_l_his", Vector3(5.0, 1.0, 0.0))
	lantern.add_to_group(LampTable.CASTS_FIRST)
	shadows.choose(Vector3.ZERO, Settings.lamp_shadows())
	assert_eq(shadows.casting, [lantern] as Array[Light3D], "one at a time, and his comes first")


func _casting() -> int:
	var count: int = 0
	for node: Node in _level.find_children("Light", "Light3D", true, false):
		count += int((node as Light3D).shadow_enabled)
	return count


func test_the_story_comes_first_and_dark_lamps_never() -> void:
	var near: Light3D = _lamp("light_s_00", Vector3(2.0, HEIGHT, 0.0))
	var burst: Light3D = _lamp("light_s_01", Vector3(1.0, HEIGHT, 0.0))
	burst.visible = false
	var lantern: Light3D = _lamp("light_l_his", Vector3(15.0, 1.0, 0.0))
	lantern.add_to_group(LampTable.CASTS_FIRST)
	var shadows: LampShadows = LampShadows.create(_level)
	shadows.set_process(false)
	shadows.choose(Vector3.ZERO, 1)
	assert_true(lantern.shadow_enabled, "his lantern, though a lamp is nearer")
	assert_false(near.shadow_enabled)
	shadows.choose(Vector3.ZERO, 3)
	assert_true(near.shadow_enabled)
	assert_false(burst.shadow_enabled, "a lamp that has burst casts none")
	lantern.visible = false
	shadows.choose(Vector3.ZERO, 1)
	assert_true(near.shadow_enabled)
	assert_false(lantern.shadow_enabled)


func test_between_two_lamps_the_shadows_do_not_jump_to_and_fro() -> void:
	var one: Light3D = _lamp("light_s_00", Vector3(-6.0, HEIGHT, 0.0))
	var other: Light3D = _lamp("light_s_01", Vector3(6.0, HEIGHT, 0.0))
	var shadows: LampShadows = LampShadows.create(_level)
	shadows.set_process(false)
	shadows.choose(Vector3(-1.0, HEIGHT, 0.0), 1)
	assert_true(one.shadow_enabled)
	for step: int in 10:
		shadows.choose(Vector3(0.6 if step % 2 == 0 else -0.6, HEIGHT, 0.0), 1)
		assert_true(one.shadow_enabled and not other.shadow_enabled, "the first keeps them")
	shadows.choose(Vector3(3.0, HEIGHT, 0.0), 1)
	assert_true(other.shadow_enabled and not one.shadow_enabled, "until the other is clearly nearer")


func test_a_street_lamp_has_its_pool_and_loses_it_with_its_light() -> void:
	var light: Light3D = _lamp("light_h_07", Vector3(0.0, HEIGHT, 0.0))
	MapDress.glow(light, LampTable.halo_of("light_h_07"), LampTable.pool_of("light_h_07"), HEIGHT)
	var pool: MeshInstance3D = light.get_node(^"Pool") as MeshInstance3D
	assert_almost_eq(pool.global_position.y, MapDress.POOL_LIFT, 0.01, "on the ground")
	assert_gt(pool.global_basis.y.y, 0.99, "it lies flat")
	light.visible = false
	assert_false(pool.is_visible_in_tree())


func test_only_the_steady_lamps_near_hum() -> void:
	var steady: Light3D = _lamp("light_h_01", Vector3(2.0, HEIGHT, 0.0))
	_lamp("light_h_02_flicker", Vector3(1.0, HEIGHT, 0.0))
	_lamp("light_h_03", Vector3(LampHum.REACH + 5.0, HEIGHT, 0.0))
	var hum: LampHum = LampHum.create(_level)
	hum.set_process(false)
	assert_eq(hum.nearest(Vector3.ZERO), [steady] as Array[Light3D])
	hum.follow(hum.nearest(Vector3.ZERO))
	hum.follow(hum.nearest(Vector3.ZERO))
	assert_eq(hum._at.count(steady), 1, "one voice at one lamp")


func test_a_lamp_gives_up_for_a_moment_and_comes_back_as_it_was() -> void:
	var light: Light3D = _lamp("light_h_05", Vector3(0.0, HEIGHT, 0.0))
	MapDress.glow(light, 3.4, 7.5, HEIGHT)
	var base: float = light.light_energy
	assert_eq(LampDip.lamp_over(get_tree(), Vector3(3.0, 0.0, 0.0), 10.0), light)
	LampDip.play(light)
	LampDip.play(light)
	assert_eq(light.find_children("Dies*", "AudioStreamPlayer3D", false, false).size(), 1, "one hears it give up, once")
	await wait_seconds(0.25)
	assert_lt(light.light_energy, base * 0.2, "nearly dark")
	assert_false((light.get_node(^"Cone") as Node3D).visible, "its cone goes with it")
	await wait_seconds(0.8)
	assert_almost_eq(light.light_energy, base, 0.001, "asked twice, it still comes back to what it was")
	assert_true((light.get_node(^"Cone") as Node3D).visible)
	assert_false(LampDip.is_down(light))
