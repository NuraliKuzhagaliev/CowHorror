extends GutTest
## The main menu's quiet things: which build it is, and that nothing beeps in the room behind it.

const STAMP: String = "user://test_build_version.txt"


func after_each() -> void:
	if FileAccess.file_exists(STAMP):
		DirAccess.remove_absolute(STAMP)


func test_a_stamped_build_shows_its_date_and_commit() -> void:
	_write("2026-12-23 abc1234\nmore\n")
	assert_eq(BuildVersion.label(STAMP), "v 2026-12-23 abc1234")


func test_without_a_stamp_it_is_a_dev_copy() -> void:
	assert_eq(BuildVersion.label(STAMP), "dev")
	_write("\n")
	assert_eq(BuildVersion.label(STAMP), "dev", "an empty stamp")


func test_the_menu_shows_it_in_the_bottom_left_corner() -> void:
	var menu: MainMenu = add_child_autofree(MainMenu.new())
	await wait_process_frames(2)
	var line: Label = menu.get_node(^"Version") as Label
	assert_eq(line.text, BuildVersion.label())
	assert_lt(line.position.x, 40.0)
	assert_gt(line.position.y + line.size.y, menu.size.y - 40.0)


## The owner's note of 2026-12-23: a test beeper stood in the sandbox, the level behind the menu.
func test_nothing_plays_by_itself_in_the_rooms_behind_the_menu() -> void:
	for path: String in ["res://levels/sandbox/sandbox.tscn", "res://levels/sandbox/sandbox_b.tscn"]:
		var room: Node = add_child_autofree((load(path) as PackedScene).instantiate())
		await wait_physics_frames(3)
		var playing: Array[String] = []
		for node: Node in room.find_children("*", "", true, false):
			if (node is AudioStreamPlayer3D or node is AudioStreamPlayer) and bool(node.get(&"playing")):
				playing.append(node.name)
		assert_eq(playing, [] as Array[String], path)


func _write(text: String) -> void:
	var file: FileAccess = FileAccess.open(STAMP, FileAccess.WRITE)
	file.store_string(text)
	file.close()
