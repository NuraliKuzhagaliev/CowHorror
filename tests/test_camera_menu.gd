extends GutTest
## Arman's files on the camcorder (`CameraFiles`, `CameraMenu`): the list as the artist gave it, the photo by the size of
## the team, recordings from `ArmanReel`, everything missing shown as damaged, the way through the menu, and no heart
## giving out over it.

const LAB: PackedScene = preload("res://levels/test/tape_lab.tscn")

var _lab: TapeLab
var _log: TapeLog
var _player: Player
var _tool: CamcorderTool


func before_each() -> void:
	ArmanReel.clear()
	_lab = add_child_autofree(LAB.instantiate()) as TapeLab
	await wait_physics_frames(8)
	_log = _lab.tape
	_player = _lab.player
	_lab.put_player(Vector3.ZERO, _lab.cow.global_position)
	await wait_physics_frames(2)
	_tool = ItemTools.handler_for(ItemData.Tool.CAMCORDER) as CamcorderTool


func after_each() -> void:
	if is_instance_valid(_tool._menu):
		_tool._menu.close()
	ArmanReel.clear()


func _film(key: StringName, frames: int) -> void:
	var image: Image = Image.create(32, 24, false, Image.FORMAT_RGB8)
	image.fill(Color.DARK_RED)
	var clip: Array = []
	for index: int in frames:
		clip.append(image.save_png_to_buffer())
	ArmanReel.keep(key, clip)


## The click that opens the menu opens no file with it.
func _open() -> CameraMenu:
	_click()
	assert_false(_tool._menu.is_viewing)
	return _tool._menu


func _click() -> void:
	_tool.use_pressed(_player, _lab.camcorder)
	_tool.use_released(_player, _lab.camcorder)


func _named(files: Array[CameraFiles.Entry], id: String) -> CameraFiles.Entry:
	for file: CameraFiles.Entry in files:
		if file.id == id:
			return file
	return null


func test_the_list_is_the_artists_and_every_note_has_words() -> void:
	var files: Array[CameraFiles.Entry] = CameraFiles.all(1)
	assert_eq(files.size(), 18)
	assert_eq(files[0].record_key, ArmanReel.BEHIND_THE_TREE, "newest first")
	for file: CameraFiles.Entry in files:
		if file.is_broken:
			assert_true(file.is_damaged(), file.id)
			continue
		assert_ne(tr(file.note_key()), file.note_key(), file.id)
		if file.is_video:
			assert_has(ArmanReel.KEYS, file.record_key, file.id)
		else:
			assert_not_null(file.picture(), file.id)
			assert_false(file.is_damaged(), file.id)


func test_the_photo_under_the_bridge_shows_the_size_of_the_team() -> void:
	for players: int in [1, 2, 3, 4]:
		var photo: CameraFiles.Entry = _named(CameraFiles.all(players), "IMG_0028")
		assert_eq(photo.image, "IMG_0028_p%d.png" % players)
		assert_not_null(photo.picture())
	assert_eq(_named(CameraFiles.all(0), "IMG_0028").image, "IMG_0028_p1.png")
	assert_eq(_named(CameraFiles.all(9), "IMG_0028").image, "IMG_0028_p4.png")


func test_a_recording_never_made_is_damaged_and_one_that_was_plays() -> void:
	var file: CameraFiles.Entry = CameraFiles.all(1)[0]
	assert_true(file.is_damaged())
	_film(ArmanReel.BEHIND_THE_TREE, 6)
	assert_false(file.is_damaged())
	var menu: CameraMenu = _open()
	_click()
	assert_true(menu.is_viewing)
	assert_eq(menu.frame_index(file), 0)
	await wait_seconds(1.1)
	assert_gt(menu.frame_index(file), 1)
	await wait_seconds(1.4)
	assert_eq(menu.frame_index(file), 5, "it stops at its last frame")


func test_a_click_opens_and_another_goes_back_and_the_list_ends_with_the_teams_tape() -> void:
	var menu: CameraMenu = _open()
	assert_true(menu.is_open())
	assert_true(_player.input_locked)
	_click()
	assert_true(menu.is_viewing)
	menu.step(1)
	assert_eq(menu.index, 1)
	_click()
	assert_false(menu.is_viewing)
	for step: int in 40:
		menu.step(1)
	assert_null(menu.current(), "the last row is no file")
	_click()
	assert_false(menu.is_open())
	assert_true(_tool._gallery_is_open(), "the team's own tape")
	_tool._gallery.close()
	assert_false(_player.input_locked)


func test_every_file_can_be_looked_at_with_nothing_filmed() -> void:
	var menu: CameraMenu = _open()
	_click()
	for index: int in menu.files.size():
		await wait_process_frames(2)
		menu.step(1)
	assert_eq(menu.index, menu.files.size() - 1)
	menu.back()
	menu.back()
	assert_false(menu.is_open())
	assert_false(_player.input_locked)


func test_the_host_knows_who_is_watching() -> void:
	assert_false(_log.is_watching(1))
	var menu: CameraMenu = _open()
	await wait_process_frames(2)
	assert_true(_log.is_watching(1))
	menu.close()
	await wait_process_frames(2)
	assert_false(_log.is_watching(1))


func test_nobody_dies_of_fear_over_the_files() -> void:
	var director: StressDirector = StressDirector.new()
	director.forced_active = true
	add_child_autofree(director)
	watch_signals(director)
	var menu: CameraMenu = _open()
	director._meter(1).value = StressMeter.MAXIMUM
	director._meter(1).at_top = StressMeter.HEART_SECONDS - 0.05
	await wait_seconds(0.4)
	assert_signal_not_emitted(director, "heart_attack")
	menu.close()
	await wait_process_frames(2)
	assert_lt(director._meter(1).at_top, 1.0, "nor at once when it is closed")


## A kill scene hides the interface and shows it again as it was: the menu has to be shut before that.
func test_a_camera_that_leaves_the_hands_shuts_the_menu_at_once() -> void:
	var menu: CameraMenu = _open()
	_player.inventory.drop_all()
	assert_false(menu.is_open())
	assert_false((menu.get(&"_view") as Control).visible)
	assert_false(_player.input_locked)


func test_the_teams_tape_is_watching_too() -> void:
	var menu: CameraMenu = _open()
	menu.index = menu.files.size()
	_click()
	assert_true(_tool._gallery_is_open())
	await wait_process_frames(2)
	assert_true(_log.is_watching(1))
	_tool._gallery.close()
	await wait_process_frames(2)
	assert_false(_log.is_watching(1))


func test_no_heart_gives_out_while_every_eye_is_held_on_the_cow() -> void:
	var director: StressDirector = StressDirector.new()
	add_child_autofree(director)
	director._story_phase = int(SteppeStory.Phase.REVEAL)
	assert_true(director._is_tape_on())
	director._story_phase = int(SteppeStory.Phase.WALK)
	assert_false(director._is_tape_on())
