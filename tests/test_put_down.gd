extends GutTest
## Laying a thing down (PutDown, Inventory): it goes to where the eyes rest and nobody hears it; walking, it falls and is heard.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const TABLE_TOP: float = 0.8

var _player: Player
var _heard: Array[float] = []


func before_each() -> void:
	_heard.clear()
	_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position.y = 0.02
	add_child_autofree(_player)
	await wait_physics_frames(5)


func after_each() -> void:
	Input.action_release(&"move_forward")


func _box(size: Vector3, at: Vector3, tilt: float = 0.0) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	body.rotation.x = tilt
	add_child_autofree(body)
	return body


func _table(front: float = -0.6) -> StaticBody3D:
	return _box(Vector3(1.6, TABLE_TOP, 0.8), Vector3(0.0, TABLE_TOP / 2.0, front - 0.4))


func _holding(kind: String) -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = load("res://game/items/data/%s.tres" % kind) as ItemData
	add_child_autofree(item)
	item.global_position = Vector3(3.0, 0.4, 3.0)
	item.made_noise.connect(func(radius: float) -> void: _heard.append(radius))
	_player.inventory.pick_up(item)
	await wait_seconds(0.5)
	return item


## The eyes on a point of the world in front of the player.
func _look_at(point: Vector3) -> void:
	var way: Vector3 = point - (_player.global_position + Vector3.UP * Stance.STAND_EYE)
	_player.set_pitch(atan2(way.y, Vector2(way.x, way.z).length()))
	await wait_process_frames(2)


func test_a_table_a_wall_a_slope_and_a_low_shelf() -> void:
	var item: WorldItem = await _holding("bottle")
	_table()
	await wait_physics_frames(2)
	await _look_at(Vector3(0.0, TABLE_TOP, -0.9))
	var place: Transform3D = PutDown.where_looked(_player, item)
	assert_almost_eq(place.origin.y, TABLE_TOP + item.data.size.y / 2.0, 0.01, "it stands on the table")
	assert_almost_eq(place.origin.z, -0.9, 0.03, "where one looks")
	# Near the edge it is moved inwards... and a wall in front of it has no place at all.
	await _look_at(Vector3(0.0, TABLE_TOP, -0.61))
	var at_edge: Transform3D = PutDown.where_looked(_player, item)
	assert_false(at_edge.origin.is_finite() and at_edge.origin.y > 0.5 and at_edge.origin.z > -0.62, "nothing hangs over the edge")
	_box(Vector3(2.0, 3.0, 0.1), Vector3(0.0, 1.5, -0.5))
	await wait_physics_frames(2)
	await _look_at(Vector3(0.0, 1.5, -0.5))
	assert_false(PutDown.where_looked(_player, item).origin.is_finite(), "nothing is laid on a wall")


func test_no_room_and_too_steep() -> void:
	var item: WorldItem = await _holding("bottle")
	_table()
	# A shelf 20 cm over the table: the bottle is 28 cm high.
	_box(Vector3(1.6, 0.04, 0.6), Vector3(0.0, TABLE_TOP + 0.22, -1.15))
	await wait_physics_frames(2)
	await _look_at(Vector3(0.0, TABLE_TOP, -0.92))
	var place: Transform3D = PutDown.where_looked(_player, item)
	assert_true(not place.origin.is_finite() or place.origin.z > -0.83, "not under the shelf")
	var slope: StaticBody3D = _box(Vector3(2.0, 0.1, 2.0), Vector3(3.0, 0.8, -1.0), deg_to_rad(50.0))
	_player.global_position = Vector3(3.0, 0.02, 0.0)
	await wait_physics_frames(3)
	await _look_at(slope.global_position)
	assert_false(PutDown.where_looked(_player, item).origin.is_finite(), "nothing lies on a slope of 50 degrees")


func test_laid_down_it_rests_where_one_looked_and_nobody_hears_it() -> void:
	for kind: String in ["wrench", "bottle"]:
		var item: WorldItem = await _holding(kind)
		var table: StaticBody3D = _table()
		await wait_physics_frames(2)
		await _look_at(Vector3(0.0, TABLE_TOP, -0.85))
		_player.inventory.put_down()
		var place: Vector3 = _player.inventory._laying_at.origin
		assert_true(_player.inventory.is_laying())
		await wait_seconds(PutDown.SECONDS * 0.6)
		assert_eq(item.state, WorldItem.State.HELD, "still in the hand on the way")
		await wait_seconds(1.2)
		assert_eq(item.state, WorldItem.State.IN_WORLD)
		assert_lt(item.global_position.distance_to(place), 0.012, "%s lies where it was laid" % kind)
		assert_eq(_heard, [] as Array[float], "nobody hears it")
		assert_eq(_player.animator.item_amount(item), 0.0)
		item.use_up()
		table.free()


func test_low_down_one_kneels_and_gets_up_again() -> void:
	var item: WorldItem = await _holding("wrench")
	await _look_at(Vector3(0.0, 0.0, -0.8))
	_player.inventory.put_down()
	await wait_seconds(0.25)
	assert_true((_player.get_node(^"%Stance") as Stance).is_crouched, "on a knee")
	await wait_seconds(1.2)
	assert_false((_player.get_node(^"%Stance") as Stance).is_crouched, "up again")
	assert_eq(item.state, WorldItem.State.IN_WORLD)
	assert_lt(item.global_position.y, 0.05)
	assert_eq(_heard, [] as Array[float])


func test_looking_at_nothing_it_is_laid_before_the_feet() -> void:
	var item: WorldItem = await _holding("wrench")
	await _look_at(Vector3(0.0, 1.6, -5.0))
	_player.inventory.put_down()
	await wait_seconds(1.2)
	assert_lt(Vector2(item.global_position.x, item.global_position.z).length(), 0.9)
	assert_eq(_heard, [] as Array[float])


func test_walking_it_falls_and_is_heard() -> void:
	var item: WorldItem = await _holding("wrench")
	Input.action_press(&"move_forward")
	await wait_seconds(0.4)
	_player.inventory.put_down()
	assert_false(_player.inventory.is_laying())
	await wait_seconds(1.5)
	assert_eq(item.state, WorldItem.State.IN_WORLD)
	assert_gt(_heard.size(), 0, "it clatters")
	assert_gte(_heard.max() if not _heard.is_empty() else 0.0, 6.0)


func test_the_host_believes_no_place_far_away_or_behind_a_wall() -> void:
	var item: WorldItem = await _holding("wrench")
	assert_true(PutDown.is_allowed(_player, item, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, -0.8))))
	assert_false(PutDown.is_allowed(_player, item, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, -5.0))), "five metres away")
	assert_false(PutDown.is_allowed(_player, item, PutDown.NOWHERE))
	assert_false(PutDown.is_allowed(_player, item, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 9.0), Vector3(0.0, 0.02, -0.8))))
	_box(Vector3(2.0, 3.0, 0.1), Vector3(0.0, 1.5, -0.5))
	await wait_physics_frames(2)
	assert_false(PutDown.is_allowed(_player, item, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, -0.9))), "behind a wall")


func test_a_floor_says_what_it_sounds_like() -> void:
	var table: StaticBody3D = _table()
	await wait_physics_frames(2)
	assert_eq(PutDown.surface(_player, Vector3(0.0, TABLE_TOP, -0.9)), "on_wood")
	assert_eq(PutDown.surface(_player, Vector3(2.0, 0.0, 2.0)), "on_stone")
	table.set_meta(&"surface", &"metal")
	assert_eq(PutDown.surface(_player, Vector3(0.0, TABLE_TOP, -0.9)), "on_metal")
	for sound: String in PutDown.BY_MARK.values() + PutDown.BY_NAME.values() + ["set_heavy", "set_glass", "set_soft", "set_light", "set_metal"]:
		assert_true(WorldSfx.has(sound), sound)
