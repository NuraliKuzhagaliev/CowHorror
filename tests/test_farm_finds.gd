extends GutTest
## What lies in the furniture of the farm: every chest is hollow and nobody falls into it, each find shows with its piece and says a line of its own,
## and the larder gives each further player two more things.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CHESTS: Array[String] = ["barn_box", "house_trunk", "house_far_trunk", "house_attic_trunk", "house_freezer", "house_ruin_trunk", "house_nw_box",
	"house_west_crate", "house_attic_crate"]
## A hand gets at least so deep into any of them (metres).
const DEEP: float = 0.25

var _level: Node3D
var _furniture: Openables
var _finds: FarmFinds
var _larder: FarmLarder
var _player: Player


func before_all() -> void:
	ScareDirector.forget_the_evening()
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_furniture = _level.furniture
	_finds = _level.get_node(FarmFinds.NODE_NAME) as FarmFinds
	_larder = _level.get_node(FarmLarder.NODE_NAME) as FarmLarder
	_player = PLAYER.instantiate() as Player
	add_child(_player)
	_player.global_position = Vector3(60.0, 0.1, -20.0)
	_player.set_physics_process(false)
	_level.story.set_physics_process(false)
	_level.scares.set_physics_process(false)
	(_level.get_node(Poltergeist.NODE_NAME) as Node).set_physics_process(false)
	await wait_physics_frames(4)


func after_all() -> void:
	_player.free()
	_level.free()
	ScareDirector.forget_the_evening()


func _set_all(open: bool) -> void:
	for part: Openables.Part in _furniture.parts:
		_furniture.set_open(part, open)
	await wait_seconds(0.9)


func test_1_shut_away_nothing_is_seen_nor_touched() -> void:
	await _set_all(false)
	assert_gt(_finds.finds.size(), 30)
	for find: Node3D in _finds.finds:
		assert_false(find.visible, find.name)
		assert_eq(_finds.finds[find].collision_layer, 0, find.name)


func test_2_every_chest_is_hollow_and_bears_whoever_steps_on_it() -> void:
	await _set_all(true)
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for chest: String in CHESTS:
		var body: MeshInstance3D = (_level.farm as Node3D).find_child("openable_" + chest, true, false) as MeshInstance3D
		var around: AABB = body.get_aabb()
		for share: float in [0.15, 0.5, 0.85]:
			var mouth: Vector3 = body.global_transform * Vector3(lerpf(around.position.x, around.end.x, share), around.end.y, around.get_center().z)
			var hand: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(mouth + Vector3.UP * 0.05, mouth + Vector3.DOWN * 1.2, 1))
			assert_false(hand.is_empty(), chest)
			if not hand.is_empty():
				assert_gt(mouth.y - (hand["position"] as Vector3).y, DEEP, "%s has a hollow" % chest)
			var foot: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(mouth + Vector3.UP * 0.05, mouth + Vector3.DOWN * 1.2, _player.collision_mask))
			assert_almost_eq((foot.get("position", Vector3.ZERO) as Vector3).y, mouth.y, 0.02, "nobody falls into %s" % chest)


func test_3_each_find_shows_with_its_piece_and_says_its_own_line() -> void:
	await _set_all(true)
	var locale: String = TranslationServer.get_locale()
	var said: Array[String] = []
	_player.message_requested.connect(func(key: String) -> void: said.append(key))
	for find: Node3D in _finds.finds:
		if _furniture.gap_before(find) < 1.0:
			# The one cupboard beside the fridge that waits for its door.
			assert_string_contains(find.name, "house_sink_r")
			continue
		assert_true(find.visible, find.name)
		assert_eq(_finds.finds[find].collision_layer, WorldItem.LAYER, find.name)
		said.clear()
		(_finds.finds[find].get_node(^"Interactable") as Interactable).interact(_player)
		assert_eq(said.size(), 1, find.name)
		for language: String in ["en", "ru"]:
			TranslationServer.set_locale(language)
			assert_ne(tr(said[0]), said[0], "%s in %s" % [said[0], language])
	TranslationServer.set_locale(locale)


func test_4_a_piece_with_a_find_is_not_called_empty() -> void:
	for part: Openables.Part in _furniture.parts:
		if part.id == "house_hall_a3":
			assert_true(_furniture._holds_anything(part))
		if part.id == "house_vanity_l_a1":
			assert_false(_furniture._holds_anything(part), "an honest empty one")


func test_5_the_larder_has_two_more_for_each_further_player() -> void:
	var there: Callable = func() -> int: return _larder.items.values().filter(func(item: WorldItem) -> bool: return not item.dormant).size()
	assert_eq(there.call(), 6)
	for players: int in [2, 3, 4]:
		var team: Array[Player] = []
		team.resize(players)
		team.fill(_player)
		_larder._fill(team)
		assert_eq(there.call(), 4 + 2 * players, "%d players" % players)
	var saved: Dictionary = _larder.get_state()
	_larder._apply_filled(1)
	_larder.set_state(saved)
	assert_eq(there.call(), 12, "a checkpoint keeps it")


func test_6_what_lies_in_the_larder_is_got_by_the_hand() -> void:
	await _set_all(false)
	# Each with its own piece open and no other: an open drawer covers the one below it.
	for item: WorldItem in _larder.items.values():
		for part: Openables.Part in _furniture._shutting(_furniture._stowed[item]):
			_furniture.set_open(part, true)
	await wait_seconds(0.9)
	for called: String in _larder.items:
		var item: WorldItem = _larder.items[called]
		assert_true(item.visible, called)
		assert_true(_is_got(item, item.global_position, _furniture._stowed[item]), "%s at %s" % [called, item.global_position])


func test_7_every_find_is_met_by_the_eyes() -> void:
	for find: Node3D in _finds.finds:
		await _set_all(false)
		for part: Openables.Part in _furniture._shutting(find):
			_furniture.set_open(part, true)
		await wait_seconds(0.8)
		var shape: Node3D = _finds.finds[find].get_child(0) as Node3D
		assert_true(_is_got(_finds.finds[find], shape.global_position, find), find.name)


## Whether the ray of the use button hits it, from somewhere before its furniture, standing or crouched.
func _is_got(body: Node, at: Vector3, mark: Node3D) -> bool:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var out: Vector3 = mark.global_basis.z
	for part: Openables.Part in _furniture._shutting(mark):
		var furniture: Node3D = _furniture._bodies.get(_furniture.furniture_of(part.id)) as Node3D
		out = furniture.global_basis.z if furniture != null else part.node.global_basis.z
	for off: float in [0.45, 0.7, 0.95, 1.2, 1.5]:
		for eye: float in [0.95, 1.62]:
			for aside: float in [0.0, -0.35, 0.35]:
				var from: Vector3 = at + out * off + out.cross(Vector3.UP) * aside
				from.y = minf(_finds_floor(from), at.y) + eye
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + (at - from).normalized() * 2.2, 5)).get("collider") == body:
					return true
	return false


func _finds_floor(at: Vector3) -> float:
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.4, at + Vector3.DOWN * 3.0, 1)
	return (_level.get_world_3d().direct_space_state.intersect_ray(down).get("position", at) as Vector3).y
