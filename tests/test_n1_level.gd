extends GutTest
## The level of chapter 1 loads with everything the story needs, in the places SPEC 1.1 gives.

const LEVEL: PackedScene = preload("res://levels/n1_station/n1_station.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player


func before_each() -> void:
	SeedService.seed_value = 4242
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(Notebook.new())
	add_child_autofree(DialogueDirector.new())
	add_child_autofree(TapeLog.new())
	add_child_autofree(ChapterDirector.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = Vector3(0.0, 0.5, 0.0)
	add_child_autofree(_player)
	await wait_physics_frames(2)


func test_the_level_has_what_the_story_needs() -> void:
	assert_eq(_level.get("spawn_point"), RiversideKit.SPAWN + Vector3(0.0, 0.4, 0.0))
	assert_not_null(_level.get_node("Riverside"), "the riverside stretch opens the chapter")
	for index: int in 5:
		assert_not_null(_level.get_node("Bike%d" % index) as Vehicle)
	for node_name: String in ["Arman", "Cow", "Outhouse", "Shop", "Camcorder", "PropJacket", "BloodTrail", "FarmZone", "Corn", "Story"]:
		assert_not_null(_level.get_node_or_null(node_name), node_name)
	var first: Checkpoint = _level.get_node("Checkpoint0") as Checkpoint
	assert_eq(first.checkpoint_id, "cp1_0")
	assert_eq(first.level_index, Chapters.level_index(1))
	assert_eq((_level.get_node("Checkpoint1") as Checkpoint).checkpoint_id, "cp1_1")
	assert_false((_level.get_node("Checkpoint1") as Checkpoint).monitoring, "the forecourt waits for the story")


func test_the_scenes_are_registered_for_every_peer() -> void:
	for scene_id: StringName in N1Scenes.IDS:
		assert_true(CutsceneLibrary.is_registered(scene_id), String(scene_id))
		assert_not_null(CutsceneLibrary.build(scene_id, {}), String(scene_id))
		assert_gt(CutsceneLibrary.seconds_of(scene_id), 1.0)


func test_the_recording_scene_lasts_about_22_seconds() -> void:
	assert_almost_eq(CutsceneLibrary.seconds_of(N1Scenes.LAST_RECORDING), 22.0, 0.6)


func test_bikes_ask_the_chapter_for_their_surface() -> void:
	var bike: Vehicle = _level.get_node("Bike0") as Vehicle
	assert_true(bike.surface_probe.is_valid())
	assert_eq(bike.surface_probe.call(Vector3(30.0, 0.0, -800.0)), &"road")
	assert_eq(bike.surface_probe.call(N1Rules.CORN_TRACK[2]), &"ruts")
	assert_eq(bike.surface_probe.call(Vector3(100.0, 0.0, -1450.0)), &"corn")
	assert_eq(bike.surface_probe.call(Vector3(-100.0, 0.0, -500.0)), &"grass")


func test_the_shop_holds_the_resource_table() -> void:
	var shop: N1Shop = _level.get_node("Shop") as N1Shop
	var counts: Dictionary[String, int] = {"Battery": 0, "ShelfBottle": 0, "StoreBottle": 0, "TrunkBottle": 0, "Matches": 0, "ShopFlare": 0}
	for child: Node in shop.get_children():
		if child is WorldItem:
			for key: String in counts:
				if String(child.name).begins_with(key):
					counts[key] += 1
	assert_eq(counts["Battery"], ResourcePlanner.batteries(1, 1))
	assert_eq(counts["ShelfBottle"] + counts["StoreBottle"] + counts["TrunkBottle"], ResourcePlanner.bottles(1), "4 bottles in all")
	assert_eq(counts["Matches"], 1)
	assert_eq(counts["ShopFlare"], ResourcePlanner.hand_flares(1))
	assert_eq(shop.spots.size(), 6, "three shelves, the drawer, the storeroom shelf and the trunk")


func test_the_shop_door_is_narrower_than_the_cow() -> void:
	var gap: float = absf(N1Shop.DOOR_GAP.y - N1Shop.DOOR_GAP.x)
	assert_lt(gap, 1.4, "Zorka's body is 1.4 m wide: she cannot enter")


func test_the_corn_is_drawn_without_collision_and_hides_a_crouched_player() -> void:
	var corn: N1Corn = _level.get_node("Corn") as N1Corn
	assert_gt(corn.clump_count, 20000)
	assert_true(corn.conceal.contains(Vector3(100.0, 1.0, -1450.0)))
	assert_false(corn.conceal.contains(Vector3(30.0, 1.0, -1450.0)))
	for holder: Node in corn.find_children("Stalks*", "MultiMeshInstance3D", false, false):
		assert_gt((holder as MultiMeshInstance3D).visibility_range_end, 0.0, "far chunks are not drawn")
