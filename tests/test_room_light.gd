extends GutTest
## Walls stop light (RoomLight): each room of the maps is found where it is, the two faces of one wall are in and out, a
## lamp belongs to the room it hangs in, the eyes get used to the dark and lose it with the first light.

const FARM: String = "res://levels/farmstead/farmstead.tscn"
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _rooms: RoomLight


func _light_rooms(plans: Array[RoomLight.Room], holder: Node3D = null) -> RoomLight:
	var level: Node3D = add_child_autofree(Node3D.new()) as Node3D
	_rooms = RoomLight.create(level, holder if holder != null else level, plans)
	return _rooms


func test_every_place_of_the_farm_is_in_its_own_room() -> void:
	_light_rooms(RoomPlans.farm())
	assert_lte(_rooms.rooms.size(), RoomLight.MOST)
	for place: Array in [
		["house_ground", Vector3(62.0, 1.8, -44.0)], ["house_up", Vector3(66.0, 5.0, -35.0)], ["cellar", Vector3(62.0, -1.0, -46.0)],
		["underground", Vector3(30.0, -1.6, -57.0)], ["underground", Vector3(85.0, -1.4, -88.0)], ["cowshed", Vector3(38.0, 1.6, -20.0)],
		["barn", Vector3(16.0, 1.5, -68.0)], ["hayloft", Vector3(17.0, 1.5, -30.0)], ["garage", Vector3(94.0, 1.5, -70.0)],
		["hangar", Vector3(110.0, 1.5, -18.0)], ["hangar", Vector3(110.0, 8.3, -18.0)], ["slaughterhouse", Vector3(86.0, 1.5, -92.0)],
	]:
		var room: RoomLight.Room = _rooms.room_at(place[1])
		assert_not_null(room, "%s at %s" % place)
		if room != null:
			assert_eq(room.called, str(place[0]))
			assert_lt(_rooms.share_at(place[1]), 0.35, "%s is dark" % place[0])
	for open: Vector3 in [Vector3(84.0, 1.65, -44.0), Vector3(76.0, 1.7, -3.0), Vector3(73.5, 1.5, -40.0), Vector3(38.0, 1.6, -1.0)]:
		assert_null(_rooms.room_at(open), "in the open at %s" % open)
		assert_eq(_rooms.share_at(open), 1.0)
	assert_eq(_rooms.number_at(Vector3(110.0, 1.5, -18.0)), _rooms.number_at(Vector3(110.0, 8.3, -18.0)), "the boxes of the hangar are one room")


func test_the_two_faces_of_one_wall_are_in_and_out() -> void:
	_light_rooms(RoomPlans.farm())
	var inner: Vector3 = Vector3(71.85, 1.8, -45.0)
	var outer: Vector3 = Vector3(72.15, 1.8, -45.0)
	assert_lt(_rooms.share_at(inner, Vector3.LEFT), 0.2)
	assert_eq(_rooms.share_at(outer, Vector3.RIGHT), 1.0)
	assert_lt(_rooms.share_at(Vector3(60.0, 0.6, -45.0), Vector3.UP), 0.2, "the floor belongs to the room over it")
	assert_eq(_rooms.room_at(Vector3(60.0, 3.4, -45.0) + Vector3.DOWN * 0.25).called, "house_ground", "a ceiling to the one under it")
	assert_eq(_rooms.room_at(Vector3(60.0, 3.6, -45.0) + Vector3.UP * 0.25).called, "house_up")


func test_the_toilet_is_found_before_the_shop_it_is_in() -> void:
	_light_rooms(RoomPlans.station())
	assert_eq(_rooms.room_at(RiversideKit.to_world(Vector3(1572.5, 10.5, -106.0))).called, "toilet")
	assert_eq(_rooms.room_at(RiversideKit.to_world(Vector3(1576.7, 10.8, -100.0))).called, "shop")
	assert_eq(_rooms.room_at(RiversideKit.to_world(Vector3(1583.0, 10.8, -106.0))).called, "shop")
	assert_null(_rooms.room_at(RiversideKit.to_world(Vector3(1576.0, 10.4, -90.0))), "the forecourt")
	assert_lt(_rooms.share_at(RiversideKit.to_world(Vector3(1572.5, 10.5, -106.0))), 0.2)
	assert_eq(_rooms.share_at(RiversideKit.to_world(Vector3(1576.7, 10.8, -100.0))), 1.0, "the shop is as light as it was")


func test_the_table_says_what_the_rooms_say() -> void:
	var plans: Array[RoomLight.Room] = RoomPlans.station()
	var image: Image = RoomLight.table(plans)
	assert_eq(image.get_size(), Vector2i(RoomLight.COLUMNS, RoomLight.MOST))
	for index: int in plans.size():
		var place: Color = image.get_pixel(0, index)
		var turn: Color = image.get_pixel(1, index)
		assert_almost_eq(place.r, plans[index].box.get_center().x, 0.01)
		assert_almost_eq(place.b, plans[index].box.size.x * 0.5, 0.001)
		assert_almost_eq(turn.r, cos(plans[index].yaw), 0.001)
		assert_almost_eq(image.get_pixel(2, index).r, plans[index].share, 0.001)


func test_lamps_belong_to_the_room_they_hang_in() -> void:
	var farm: Node3D = add_child_autofree(Node3D.new()) as Node3D
	for lamp: Array in [["light_d_house_kitchen", Vector3(62.6, 2.8, -44.8)], ["light_d_garage", Vector3(94.0, 2.65, -70.0)], ["light_s_farm_yard", Vector3(81.35, 5.5, -46.1)]]:
		var light: OmniLight3D = OmniLight3D.new()
		light.name = "Light"
		var anchor: Node3D = Node3D.new()
		anchor.name = lamp[0]
		anchor.add_child(light)
		farm.add_child(anchor)
		anchor.position = lamp[1]
	_light_rooms(RoomPlans.farm(), farm)
	assert_eq(RoomLight.number_of(farm.get_node(^"light_d_house_kitchen/Light") as Light3D), _rooms.number_at(Vector3(62.6, 2.8, -44.8)))
	assert_gt(RoomLight.number_of(farm.get_node(^"light_d_garage/Light") as Light3D), 0)
	assert_eq(RoomLight.number_of(farm.get_node(^"light_s_farm_yard/Light") as Light3D), 0, "the lamp of the yard lights everything")
	assert_eq(RoomLight.number_of(autofree(OmniLight3D.new()) as Light3D), 0, "a light nobody has marked, too")


func test_the_eyes_get_used_to_the_dark_and_lose_it_at_once() -> void:
	_light_rooms(RoomPlans.farm())
	_rooms.set_process(false)
	_rooms._is_lit = false
	_step_eyes(2.0)
	assert_eq(_rooms.eyes, 0.0, "black at first")
	_step_eyes(7.5)
	assert_eq(_rooms.eyes, 1.0)
	assert_eq(Settings.shader_value(&"room_eyes"), 1.0)
	var dark: float = _rooms.share_at(Vector3(62.0, 1.8, -44.0))
	_rooms._is_lit = true
	_step_eyes(0.4)
	assert_eq(_rooms.eyes, 0.0, "one light, and it is gone")
	assert_gt(dark, _rooms.share_at(Vector3(62.0, 1.8, -44.0)) * 2.0)
	_rooms._is_lit = false
	_step_eyes(1.0)
	assert_eq(_rooms.eyes, 0.0, "it begins anew")


func _step_eyes(seconds: float) -> void:
	for tick: int in roundi(seconds * 60.0):
		_rooms._get_used(1.0 / 60.0)


func test_ones_own_torch_and_a_friends_keep_the_eyes_from_it() -> void:
	_light_rooms(RoomPlans.farm())
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	await wait_physics_frames(2)
	var eye: Vector3 = player.global_position + Vector3.UP * 1.6
	assert_false(_rooms.is_lit_at(eye))
	player.flashlight.visible = true
	assert_true(_rooms.is_lit_at(eye))
	assert_false(_rooms.is_lit_at(eye + Vector3(RoomLight.TORCH_NEAR + 2.0, 0.0, 0.0)), "far from it one is in the dark")


func test_a_level_that_goes_takes_its_rooms_with_it() -> void:
	var level: Node3D = Node3D.new()
	add_child(level)
	RoomLight.create(level, level, RoomPlans.farm())
	assert_eq(Settings.shader_value(&"room_count"), float(RoomPlans.FARM.size()))
	level.free()
	assert_eq(Settings.shader_value(&"room_count"), 0.0)
	assert_null(RoomLight.current)


func test_the_words_the_other_looks_search_for_are_still_in_the_shader() -> void:
	var code: String = PsxMaterial.SHADER.code
	for word: String in ["varying vec2 uv_affine;", "\tALBEDO = colour;", "void vertex() {", "render_mode "]:
		assert_eq(code.count(word), 1, "'%s' is there once" % word)
