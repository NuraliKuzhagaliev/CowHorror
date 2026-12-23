extends GutTest
## What a guest believes of an altered host, and a host of an altered guest (the security review of 2026-12-23).

const MAIN: GDScript = preload("res://core/main.gd")
const FOREIGN: Array[String] = [
	"//server/share/x.tscn", "\\\\server\\share\\x.tscn", "C:/x.tscn", "file:///C:/x.tscn", "user://x.tscn", "http://a/x.tscn", "",
	"res://levels/../../x.tscn", "res://levels//server/x.tscn", "res://levels/C:/x.tscn", "res://levels/x.gd", "res://core/main.tscn", "uid://abc",
	" res://levels/sandbox/sandbox.tscn", "res://levels/..\\..\\x.tscn",
]


func test_only_levels_of_the_game_are_loaded() -> void:
	for path: String in MAIN.get_script_constant_map()["LEVELS"]:
		assert_true(LevelLoader.is_level(path), path)
	for path: String in FOREIGN:
		assert_false(LevelLoader.is_level(path), path)


## A real file with a scene in it, outside the game: neither way of asking for it even begins to read it.
func test_a_foreign_scene_is_not_even_read() -> void:
	var packed: PackedScene = PackedScene.new()
	var node: Node = Node.new()
	packed.pack(node)
	node.free()
	var inside: String = "user://foreign_level_test.tscn"
	assert_eq(ResourceSaver.save(packed, inside), OK)
	var loader: LevelLoader = LevelLoader.new()
	add_child_autofree(loader)
	for path: String in [inside, ProjectSettings.globalize_path(inside)]:
		loader._apply_ahead(path)
		assert_eq(loader._ahead_path, "")
		loader._apply_prepare(path, false)
		assert_false(loader.is_loading)
		assert_eq(loader._path, "")
		assert_eq(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "never asked for")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(inside))


func test_a_pose_is_a_place_on_a_map() -> void:
	assert_true(PoseCheck.is_pose(Transform3D(Basis.from_euler(Vector3(0.3, 2.0, -0.4)), Vector3(1500.0, 20.0, -1200.0))))
	for bad: Transform3D in [
			Transform3D(Basis(), Vector3(3.0e38, 0.0, 0.0)), Transform3D(Basis(), Vector3(0.0, NAN, 0.0)),
			Transform3D(Basis().scaled(Vector3.ONE * 50.0), Vector3.ZERO), Transform3D(Basis().scaled(Vector3(1.0, 0.0, 1.0)), Vector3.ZERO),
			Transform3D(Basis().scaled(Vector3(-1.0, 1.0, 1.0)), Vector3.ZERO), Transform3D(Basis().scaled(Vector3.ONE * INF), Vector3.ZERO)]:
		assert_false(PoseCheck.is_pose(bad), str(bad))
	for bad: float in [1.0e300, -1.0e300, INF, NAN]:
		assert_false(PoseCheck.is_angle(bad))
		assert_false(PoseCheck.is_speed(bad))
	assert_true(PoseCheck.is_angle(-PI) and PoseCheck.is_speed(-14.0))
