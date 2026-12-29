extends GutTest
## Under the tables of the farm (TableCrawl): whoever goes for one crouched gets under every one of them and out again,
## cannot stand up there, is seen to lie low, and is not seen through the top.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const TABLES: int = 19
## So far in under the edge of the top the middle of the body gets at every table (metres).
const IN: float = 0.12

var _level: Node3D
var _player: Player
var _stance: Stance


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	Settings.crouch_toggle = false
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child(_player)
	_player.global_position = _level.get(&"spawn_point")
	_stance = _player.get_node(^"%Stance") as Stance
	await wait_physics_frames(3)


func after_all() -> void:
	_let_go()
	_player.free()
	_level.free()


func after_each() -> void:
	_let_go()


func _let_go() -> void:
	for action: StringName in [&"crouch", &"move_forward"]:
		Input.action_release(action)


## A free place beside the table from which one can crawl in, and the way in; the shorter way through comes first.
func _way_into(table: TableCrawl.Table) -> Array[Vector3]:
	var out: Transform3D = table.into.affine_inverse()
	var ways: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
	if table.half.y < table.half.x:
		ways.reverse()
	for side: Vector3 in ways:
		var edge: float = table.half.x if side.x != 0.0 else table.half.y
		var wide: float = table.half.y if side.x != 0.0 else table.half.x
		for aside: float in [0.0, 0.3, -0.3, 0.6, -0.6]:
			if absf(aside) > wide - IN:
				continue
			var across: Vector3 = Vector3(side.z, 0.0, side.x).abs() * aside
			var is_free: bool = _fits(out * (side * (edge + 0.55) + across), Stance.CROUCH_HEIGHT)
			for far: float in [0.3, 0.15, 0.0, -IN - 0.02]:
				is_free = is_free and _fits(out * (side * (edge + far) + across), Stance.TABLE_HEIGHT)
			if is_free:
				return [out * (side * (edge + 0.55) + across) + Vector3.UP * 0.07, out.basis * -side]
	return []


func _fits(at: Vector3, height: float) -> bool:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = 0.3
	body.height = height
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	query.margin = 0.0
	# On the boards, or on a rug or a toy that lies there.
	for lies: float in [0.02, 0.06]:
		query.transform.origin = at + Vector3.UP * (height * 0.5 + lies)
		if _level.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return true
	return false


func test_one_crawls_under_every_table_and_out_again() -> void:
	assert_eq(TableCrawl.current.tables.size(), TABLES)
	var tried: int = 0
	for index: int in TableCrawl.current.tables.size():
		var table: TableCrawl.Table = TableCrawl.current.tables[index]
		var way: Array[Vector3] = _way_into(table)
		assert_false(way.is_empty(), "table %d at %s has a way in" % [index + 1, table.middle])
		if way.is_empty():
			continue
		tried += 1
		_player.global_position = way[0]
		_player.velocity = Vector3.ZERO
		_player.rotation.y = atan2(-way[1].x, -way[1].z)
		Input.action_press(&"crouch")
		await wait_physics_frames(12)
		assert_false(_stance.is_under_table, "table %d: beside it one only crouches" % [index + 1])
		Input.action_press(&"move_forward")
		await wait_until(func() -> bool: return table.outside(_player.global_position) < -IN, 3.0)
		Input.action_release(&"move_forward")
		assert_lt(table.outside(_player.global_position), -IN * 0.7, "table %d: in under the top" % [index + 1])
		assert_true(_stance.is_under_table)
		Input.action_release(&"crouch")
		await wait_physics_frames(20)
		assert_true(_stance.is_under_table and _stance.is_crouched, "table %d: no getting up through it" % [index + 1])
		assert_true(_player.gait.crawls, "table %d: everybody sees it crawl" % [index + 1])
		assert_lt(_stance.eye_height, table.room, "table %d: the eyes are under the top" % [index + 1])
		Input.action_press(&"crouch")
		_player.rotation.y += PI
		Input.action_press(&"move_forward")
		await wait_until(func() -> bool: return table.outside(_player.global_position) > 0.45, 3.0)
		_let_go()
		await wait_physics_frames(12)
		assert_false(_stance.is_crouched, "table %d: up again beside it" % [index + 1])
	assert_eq(tried, TABLES)


func test_nobody_is_seen_through_the_top_and_seen_when_beside_it() -> void:
	var table: TableCrawl.Table = TableCrawl.current.tables[14]
	var zorka: Zorka = autofree(Zorka.new()) as Zorka
	_player.global_position = table.middle + Vector3.UP * 0.02
	_stance.is_crouched = true
	for height: float in zorka.sight_heights(_player):
		assert_lt(height, table.room, "below the top")
	_player.global_position = table.middle + Vector3(0.0, 0.0, 3.0)
	assert_eq(zorka.sight_heights(_player)[0], 0.9)
	_stance.is_crouched = false


func test_a_table_on_another_floor_is_none() -> void:
	var table: TableCrawl.Table = TableCrawl.current.tables[0]
	assert_not_null(TableCrawl.table_at(table.middle))
	assert_null(TableCrawl.table_at(table.middle + Vector3.UP * 3.0))
	assert_eq(TableCrawl.lowness(table.middle + Vector3.UP * 3.0), 0.0)
	assert_between(TableCrawl.lowness(table.middle), 0.2, 1.0)


func test_only_who_goes_for_it_goes_under() -> void:
	var table: TableCrawl.Table = TableCrawl.current.tables[0]
	var beside: Vector3 = table.into.affine_inverse() * Vector3(table.half.x + 0.36, 0.0, 0.0)
	var way_in: Vector3 = (table.middle - beside).normalized()
	assert_false(TableCrawl.goes_under(beside, Vector3.ZERO, false), "standing still")
	assert_false(TableCrawl.goes_under(beside, -way_in, false), "going away")
	assert_true(TableCrawl.goes_under(beside, way_in, false))
	assert_false(TableCrawl.goes_under(beside, way_in.cross(Vector3.UP), false), "along its edge")
	assert_true(TableCrawl.goes_under(table.middle, -way_in, true), "still under it")
	assert_false(TableCrawl.goes_under(beside, -way_in, true), "out again")
