extends GutTest
## What one sees of the farmer without seeing him (HisLight): his lantern under a shut door with the shadows of his legs,
## the dust that falls where he steps overhead, the bulbs that swing (SwingLamp).

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _farmer: FarmsteadFarmer
var _his: HisLight
var _door: Door
var _middle: Vector3
var _into: Vector3


func before_all() -> void:
	add_child(NoiseSystem.new())
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	(_level.story as Node).set_physics_process(false)
	await wait_physics_frames(3)
	_farmer = _level.hunters.farmer
	_his = _level.get_node(^"HisLight") as HisLight
	_his.set_process(false)
	_door = _level.farm.get_node(^"BedroomDoor") as Door
	_middle = _door.to_global(HisLight.leaf_of(_door).get_center())
	_into = _door.global_basis.z.normalized()
	_level.hunters.wake_farmer(Vector3(84.0, 0.1, -44.0))
	_farmer.set_physics_process(false)
	_farmer.set_process(false)


func after_all() -> void:
	_level.free()


## He stands so far behind the door, a little to a side of its middle; his lantern hangs where his hand is.
func _stand(behind: float, aside: float = 0.0) -> OmniLight3D:
	_farmer.global_position = _middle - _into * behind + _door.global_basis.x * aside + Vector3.DOWN * 1.05
	_farmer.look_at(_farmer.global_position + _into)
	_farmer.force_update_transform()
	_farmer.rig().drive(1.0 / 60.0, 0.0, INF)
	return _his.lantern()


func _eye(before: float) -> Vector3:
	return _middle + _into * before + Vector3.UP * 0.4


func test_his_light_comes_under_a_shut_door_with_his_legs_in_it() -> void:
	var light: OmniLight3D = _stand(1.3)
	assert_not_null(light, "he carries it")
	var near: float = _his.strength_at(_door, light, _eye(2.5))
	assert_gt(near, 0.2)
	var legs: Vector2 = _his.legs_under(_door, _door.to_local(light.global_position))
	var wide: float = HisLight.leaf_of(_door).size.x
	assert_true(legs.x > 0.0 and legs.x < wide or legs.y > 0.0 and legs.y < wide, "a leg stands in it: %s" % legs)
	assert_lt(_his.strength_at(_door, _stand(4.5), _eye(2.5)), near * 0.6, "farther off it is weaker")
	assert_true(_his._show_under(_door, _stand(1.3), _eye(2.5), 0))
	assert_true(_his._lines[0].visible and _his._fans[0].visible)
	var fan: Vector3 = _his._fans[0].global_position
	assert_gt((fan - _middle).dot(_into), 0.2, "it lies on the side of the eyes")


func test_no_light_without_a_reason() -> void:
	var light: OmniLight3D = _stand(1.3)
	assert_eq(_his.strength_at(_door, light, _eye(-3.0)), 0.0, "he and the eyes are on one side")
	assert_eq(_his.strength_at(_door, light, _eye(HisLight.EYES_NEAR + 2.0)), 0.0, "too far to see")
	assert_eq(_his.strength_at(_door, _stand(HisLight.LANTERN_NEAR + 2.0), _eye(2.5)), 0.0, "he is too far")
	light = _stand(1.3)
	_farmer.global_position.y -= 3.0
	_farmer.force_update_transform()
	_farmer.rig().drive(1.0 / 60.0, 0.0, INF)
	assert_eq(_his.strength_at(_door, _his.lantern(), _eye(2.5)), 0.0, "he is a floor below")
	light = _stand(1.3)
	_door.is_open = true
	assert_eq(_his.strength_at(_door, light, _eye(2.5)), 0.0, "the door is open")
	_door.is_open = false
	_farmer.rig().lantern.visible = false
	assert_null(_his.lantern(), "on all fours he goes without it")
	_farmer.rig().lantern.visible = true


func test_a_step_overhead_brings_down_dust_exactly_there() -> void:
	watch_signals(_his)
	var eye: Vector3 = Vector3(62.6, -0.2, -45.2)
	var foot: Vector3 = Vector3(61.6, 0.6, -45.6)
	var ceiling: Vector3 = _his.ceiling_under(foot, eye)
	assert_true(ceiling.is_finite(), "the cellar has a ceiling")
	assert_almost_eq(ceiling.x, foot.x, 0.01)
	assert_between(ceiling.y, 0.2, 0.62)
	assert_false(_his.ceiling_under(foot, Vector3(62.6, 2.2, -45.2)).is_finite(), "on one floor with him nothing falls")
	assert_false(_his.ceiling_under(foot, eye + Vector3(0.0, 0.0, -HisLight.SIDEWAYS - 2.0)).is_finite(), "too far aside")


func test_his_steps_swing_the_bulb_under_them_alone() -> void:
	var cellar: SwingLamp = _level.farm.find_child("farm_house_bulb_cellar", true, false).get_node(^"Swing") as SwingLamp
	var kitchen: SwingLamp = _level.farm.find_child("farm_house_bulb_kitchen", true, false).get_node(^"Swing") as SwingLamp
	_rest(cellar)
	_rest(kitchen)
	_his.kick_near(Vector3(cellar.top().x + 0.8, 0.6, cellar.top().z), HisLight.KICK, HisLight.KICK_REACH, true)
	assert_gt(cellar.speed.length(), 0.05, "the one in the cellar turns")
	assert_eq(kitchen.speed.length(), 0.0, "the one over his head does not")
	var light: Light3D = cellar.get_parent().get_node(^"light_d_house_cellar_flicker/Light") as Light3D
	var before: Vector3 = light.global_position
	for frame: int in 20:
		cellar._process(1.0 / 60.0)
	assert_gt(light.global_position.distance_to(before), 0.005, "its light goes with it")
	_rest(cellar)


func test_a_bulb_never_flies_and_comes_to_rest() -> void:
	var lamp: SwingLamp = _level.farm.find_child("farm_basement_bulb", true, false).get_node(^"Swing") as SwingLamp
	for push: int in 12:
		lamp.kick(0.4)
	var widest: float = 0.0
	var seconds: float = 0.0
	while seconds < 20.0 and (lamp.lean != Vector2.ZERO or lamp.speed != Vector2.ZERO):
		lamp._process(1.0 / 60.0)
		widest = maxf(widest, lamp.lean.length())
		seconds += 1.0 / 60.0
	assert_lte(widest, SwingLamp.WIDEST + 0.0001)
	assert_lt(seconds, 14.0, "it hangs still again")
	assert_almost_eq((lamp.get_parent() as Node3D).transform.origin.length(), 0.0, 0.01, "where it hung before")


func _rest(lamp: SwingLamp) -> void:
	lamp.lean = Vector2.ZERO
	lamp.speed = Vector2.ZERO


func test_whoever_has_him_overhead_for_three_steps_says_so_once() -> void:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.set_physics_process(false)
	player.global_position = Vector3(62.6, -1.8, -45.2)
	await wait_physics_frames(2)
	_his._is_said = false
	_his._over.clear()
	_his._mind_the_team(Vector3(62.0, 0.6, -45.0))
	_his._time += 1.0
	_his._mind_the_team(Vector3(62.4, 0.6, -45.0))
	assert_false(_his._is_said, "two steps may be anybody's")
	_his._time += 10.0
	_his._mind_the_team(Vector3(62.4, 0.6, -45.0))
	assert_false(_his._is_said, "it must be three in a row")
	for step: int in 2:
		_his._time += 1.0
		_his._mind_the_team(Vector3(62.4, 0.6, -45.0))
	assert_true(_his._is_said)
	for key: String in ["L4_UPSTAIRS", "L4_UPSTAIRS_S"]:
		assert_ne(tr(key), key)


func test_his_lantern_is_the_only_red_light_of_the_farm() -> void:
	var light: OmniLight3D = _farmer.rig().lantern.get_node(^"Light") as OmniLight3D
	assert_true(light.is_in_group(LampTable.CASTS_FIRST), "its shadows come before every lamp's")
	for kind: LampTable.Kind in [LampTable.Kind.STREET, LampTable.Kind.BULB, LampTable.Kind.YARD, LampTable.Kind.PARK, LampTable.Kind.COLD_BULB, LampTable.Kind.GREEN_BULB]:
		var other: Color = LampTable.TABLE[kind]["colour"]
		assert_gt(other.g / other.r, light.light_color.g / light.light_color.r + 0.1, "%s" % kind)
