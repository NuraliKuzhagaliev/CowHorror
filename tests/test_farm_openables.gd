extends GutTest
## The furniture of the farm that opens (Openables): every piece can be used, drawers carry what lies in them, nothing is
## taken through a shut door, the doors of a wardrobe close behind whoever hides, and the state is kept and told.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const PIECES: int = 66

var _level: Node3D
var _furniture: Openables
var _supplies: FarmSupplies


func before_each() -> void:
	_level = add_child_autofree(LEVEL.instantiate()) as Node3D
	(_level.get(&"story") as Node).set_physics_process(false)
	_furniture = _level.furniture
	_supplies = _level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies
	await wait_physics_frames(3)


func _part(id: String) -> Openables.Part:
	for part: Openables.Part in _furniture.parts:
		if part.id == id:
			return part
	fail_test("no piece '%s'" % id)
	return null


func test_every_piece_of_the_map_opens_and_shuts() -> void:
	assert_gte(_furniture.parts.size(), PIECES)
	for part: Openables.Part in _furniture.parts:
		assert_true(_furniture.furniture_of(part.id) != "" or part.id.begins_with("house_desk"), part.id)
		var shut: bool = part.state != Openables.State.OPEN
		assert_eq(part.prompt.prompt_key, "PROMPT_OPEN" if shut else "PROMPT_CLOSE", part.id)
		if _furniture.is_in_the_way(part):
			assert_true(Openables.WAITS.has(part.id), part.id)
			continue
		part.prompt.interact(null)
		if Openables.LOCKED.has(part.id):
			assert_eq(part.state, Openables.State.SHUT, "%s is for nobody's hand" % part.id)
			continue
		assert_eq(part.state == Openables.State.OPEN, shut, part.id)
	await wait_seconds(0.8)
	for part: Openables.Part in _furniture.parts:
		assert_almost_eq(part.share, 1.0 if part.state == Openables.State.OPEN else 0.0, 0.001, part.id)


func test_a_drawer_carries_its_things_and_keeps_them_while_shut() -> void:
	var part: Openables.Part = _part("house_nightstand_a2")
	var bar: WorldItem = _supplies.items["BarNightstand"]
	_furniture.set_open(part, false)
	await wait_seconds(0.6)
	_furniture.set_open(part, true)
	await wait_seconds(0.6)
	var out: Vector3 = bar.global_position
	assert_true(bar.visible)
	assert_eq(bar.collision_layer, WorldItem.LAYER)
	_furniture.set_open(part, false)
	await wait_seconds(0.6)
	assert_almost_eq(bar.global_position.distance_to(out), part.reach, 0.02, "it slid in with the drawer")
	assert_false(bar.visible)
	assert_eq(bar.collision_layer, 0, "nobody takes it through the wood")


func test_what_was_taken_out_does_not_go_back_and_a_checkpoint_lays_it_in_again() -> void:
	var fridge: Openables.Part = _part("house_fridge_a")
	var soda: WorldItem = _supplies.items["SodaFridge"]
	_furniture.set_open(fridge, true)
	await wait_seconds(0.7)
	var saved: Dictionary = soda.get_state()
	var player: Player = add_child_autofree(PLAYER.instantiate()) as Player
	player.global_position = Vector3(64.0, 0.7, -47.0)
	soda.take(player)
	await wait_physics_frames(2)
	soda.release(Vector3(60.0, 1.5, -40.0), Vector3.ZERO)
	await wait_physics_frames(6)
	assert_false(soda.freeze, "an ordinary item now")
	assert_true(soda.visible)
	_furniture.set_open(fridge, false)
	soda.set_state(saved)
	await wait_seconds(0.8)
	assert_eq(soda.collision_layer, 0, "back behind the shut door")
	assert_lt(soda.global_position.distance_to(_furniture.mark("loot_house_fridge_02").global_position), 0.2)


func test_the_doors_close_behind_whoever_hides() -> void:
	var player: Player = add_child_autofree(PLAYER.instantiate()) as Player
	await wait_physics_frames(2)
	for called: String in ["HideBedroomWardrobe", "HideGrandpaWardrobe", "HideNwWardrobe", "HideLandingWardrobe"]:
		var spot: HideSpot = _level.get_node(NodePath(called)) as HideSpot
		var doors: Array[Openables.Part] = _furniture.parts_of(_furniture._shelters[spot])
		assert_eq(doors.size(), 2, called)
		player.global_position = spot.exit_position()
		await wait_physics_frames(2)
		assert_true(player.fits_at(spot.exit_position() + Vector3.UP * 0.1), "%s: one can get out" % called)
		spot._on_interacted(player)
		await wait_seconds(Openables.DRAWN_TO_AFTER + 0.15)
		for door: Openables.Part in doors:
			assert_eq(door.state, Openables.State.AJAR, called)
			door.prompt.interact(player)
			assert_eq(door.state, Openables.State.AJAR, "nobody opens it on them")
		spot._apply_leave(1)
		await wait_until(func() -> bool: return not player.hiding.is_in_spot(), 3.0)
		await wait_physics_frames(3)
		for door: Openables.Part in doors:
			assert_eq(door.state, Openables.State.OPEN, called)


func test_the_state_is_kept() -> void:
	var before: Dictionary = JSON.parse_string(JSON.stringify(_furniture.get_state()))
	var chest: Openables.Part = _part("barn_box")
	var was: Openables.State = chest.state
	_furniture.set_open(chest, was != Openables.State.OPEN)
	_furniture.set_state(before)
	assert_eq(chest.state, was)
	assert_almost_eq(chest.share, 0.0 if was == Openables.State.SHUT else 1.0, 0.001, "at once")
	_furniture.set_state({})
	assert_eq(_furniture._states(), _furniture._first, "a save from before the furniture")
	_furniture._apply(9999, Openables.State.OPEN, false)
	pass_test("an unknown piece is ignored")
