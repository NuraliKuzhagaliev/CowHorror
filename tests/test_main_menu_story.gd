extends GutTest
## The main menu of the four-chapter story: endings found x / 2 and an old save that cannot be continued.

const PROFILE: String = "user://test_menu_profile.cfg"

var _menu: MainMenu


func before_each() -> void:
	SaveData.remove(SaveData.PATH)


func after_each() -> void:
	SaveData.remove(SaveData.PATH)
	DirAccess.remove_absolute(PROFILE)


func _labels() -> Array[String]:
	var found: Array[String] = []
	for node: Node in _menu.find_children("*", "Label", true, false):
		found.append(tr((node as Label).text))
	return found


func _button(text_key: String) -> Button:
	for node: Node in _menu.find_children("*", "Button", true, false):
		if tr((node as Button).text) == tr(text_key):
			return node as Button
	return null


func _old_save() -> void:
	DirAccess.make_dir_recursive_absolute(SaveData.resolve(SaveData.PATH).get_base_dir())
	var file: FileAccess = FileAccess.open(SaveData.resolve(SaveData.PATH), FileAccess.WRITE)
	file.store_string(JSON.stringify({"save_version": 1}))
	file.close()


func test_the_endings_line_counts_x_of_two() -> void:
	_menu = add_child_autofree(MainMenu.new())
	var expected: int = Profile.new().endings_found()
	var line: String = tr("MENU_ENDINGS") % [expected, Profile.ENDINGS_TOTAL]
	if expected == 0:
		assert_does_not_have(_labels(), line, "nothing found: no line")
	else:
		assert_has(_labels(), line)
	assert_eq(Profile.ENDINGS_TOTAL, 2)


func test_an_old_save_hides_continue_and_says_why() -> void:
	_old_save()
	_menu = add_child_autofree(MainMenu.new())
	var button: Button = _button("MENU_CONTINUE")
	assert_not_null(button)
	assert_false(button.visible)
	assert_has(_labels(), tr("MSG_SAVE_OLD"))


func test_nothing_saved_nothing_to_continue() -> void:
	_menu = add_child_autofree(MainMenu.new())
	assert_false(_button("MENU_CONTINUE").visible)
	assert_does_not_have(_labels(), tr("MSG_SAVE_OLD"))


func test_a_saved_evening_is_the_first_line_and_has_the_keys() -> void:
	DirAccess.make_dir_recursive_absolute(SaveData.resolve(SaveData.PATH).get_base_dir())
	var file: FileAccess = FileAccess.open(SaveData.resolve(SaveData.PATH), FileAccess.WRITE)
	file.store_string(JSON.stringify({"save_version": SaveData.VERSION, "level_index": 12}))
	file.close()
	_menu = add_child_autofree(MainMenu.new())
	await wait_process_frames(1)
	assert_eq((get_viewport().gui_get_focus_owner() as Button).text, "MENU_CONTINUE")
