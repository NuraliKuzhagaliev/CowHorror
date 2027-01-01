extends GutTest
## The recordings on Arman's camera can be read at a glance (the owner, 2027-01-01): whoever is filmed is large and in the middle, he
## is in the film himself when he is taken, and the camera has one clock.

var _level: Node3D
var _story: SteppeStory


func _steppe() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	await wait_physics_frames(4)


func _frame(shade: float = 0.5) -> PackedByteArray:
	var image: Image = Image.create_empty(TapeLens.SIZE.x, TapeLens.SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(Color(shade, shade, shade))
	return TapeFrame.encode(image)


## Where a point is in the picture of a shot: -1 to 1 both ways.
func _in_picture(shot: TapeShot, at: Vector3) -> Vector2:
	var local: Vector3 = shot.from.affine_inverse() * at
	assert_lt(local.z, 0.0, "before the lens")
	var tall: float = tan(deg_to_rad(shot.fov) * 0.5)
	return Vector2(local.x / -local.z / tall * TapeLens.SIZE.y / TapeLens.SIZE.x, local.y / -local.z / tall)


# ---- how he films ---------------------------------------------------------------------------------------------------

func test_one_alone_is_large_and_in_the_middle_however_far_he_is() -> void:
	for away: float in [4.0, 9.0, 16.0]:
		var at: Vector3 = Vector3(away * 0.6, -0.5, -away * 0.8)
		var shot: TapeShot = TapeShot.of_people(Vector3(0.0, 1.5, 0.0), [at] as Array[Vector3], TapeShot.Light.LAMP)
		var feet: Vector2 = _in_picture(shot, at)
		var head: Vector2 = _in_picture(shot, at + Vector3.UP * 1.8)
		assert_lt(absf(head.x), 0.34, "the middle third at %.0f m" % away)
		assert_between(head.y - feet.y, 1.0, 1.7, "half of the picture and more at %.0f m" % away)
		assert_lt(head.y, 1.0, "with his head")


func test_a_face_is_in_it_when_somebody_stands_right_before_the_lens() -> void:
	var shot: TapeShot = TapeShot.of_people(Vector3(0.0, 1.5, 0.0), [Vector3(0.0, 0.0, -1.1)] as Array[Vector3], TapeShot.Light.DAY)
	assert_lt(absf(_in_picture(shot, Vector3(0.0, 1.6, -1.1)).y), 0.6)
	assert_lte(shot.fov, TapeShot.WIDEST)


func test_four_side_by_side_are_all_in_it() -> void:
	var feet: Array[Vector3] = []
	for index: int in 4:
		feet.append(Vector3(-2.2 + index * 1.4, 0.0, -11.0 - 0.3 * index))
	var shot: TapeShot = TapeShot.of_people(Vector3(0.0, 1.5, 0.0), feet, TapeShot.Light.NIGHT_SHOT)
	for at: Vector3 in feet:
		assert_lt(absf(_in_picture(shot, at + Vector3.UP).x), 0.98)


func test_one_who_has_gone_off_does_not_make_the_others_small() -> void:
	var near: Array[Vector3] = [Vector3(0.0, 0.0, -8.0)]
	var alone: float = TapeShot.of_people(Vector3.UP, near, TapeShot.Light.DAY).fov
	near.append(Vector3(15.0, 0.0, -20.0))
	assert_almost_eq(TapeShot.of_people(Vector3.UP, near, TapeShot.Light.DAY).fov, alone, 0.01)


func test_with_nobody_before_the_lens_he_turns_it_to_them() -> void:
	var at: Vector3 = Vector3(3.0, 0.0, 9.0)
	var rack: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.8, 0.0))
	var shot: TapeShot = ArmanFootage.turned_to(rack, [at] as Array[Vector3], TapeShot.Light.DAY)
	assert_lt(_in_picture(shot, at + Vector3.UP).length(), 0.5)
	assert_gt(shot.from.origin.dot(at.normalized()), 1.0, "past himself")
	var beside: Vector3 = Vector3(0.9, 0.0, 0.4)
	shot = ArmanFootage.turned_to(rack, [beside] as Array[Vector3], TapeShot.Light.DAY)
	assert_lt(absf(_in_picture(shot, beside + Vector3.UP).x), 0.9)
	assert_lt(absf(_in_picture(shot, Vector3.UP).x), 0.9, "both of them")
	assert_gt(shot.from.origin.distance_to(beside), 2.0, "and not inside of him")


# ---- the frames -----------------------------------------------------------------------------------------------------

func test_a_frame_comes_back_as_it_was_and_is_small() -> void:
	var bytes: PackedByteArray = _frame(0.5)
	assert_lt(bytes.size(), TapeFrame.MAX_BYTES)
	var image: Image = TapeFrame.decode(bytes)
	assert_eq(image.get_size(), TapeLens.SIZE)
	assert_almost_eq(image.get_pixel(100, 100).r, 0.5, 0.03)
	assert_true(TapeFrame.encode(null).is_empty())


func test_hostile_bytes_never_reach_the_decoder() -> void:
	var good: PackedByteArray = _frame()
	var claims: PackedByteArray = good.duplicate()
	var at: int = 2
	while claims[at + 1] not in TapeFrame.SIZE_MARKERS:
		at += 2 + ((claims[at + 2] << 8) | claims[at + 3])
	claims[at + 5] = 0xFF
	assert_null(TapeFrame.decode(claims), "a header that claims a gigantic picture")
	assert_null(TapeFrame.decode(good.slice(0, 20)))
	assert_null(TapeFrame.decode(PackedByteArray([0xFF, 0xD8]) + PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24])))
	var much: PackedByteArray = good.duplicate()
	much.resize(TapeFrame.MAX_BYTES + 1)
	assert_null(TapeFrame.decode(much))


func test_what_is_held_stays_on_the_part_and_the_fall_is_never_pushed_off() -> void:
	var footage: ArmanFootage = ArmanFootage.create(add_child_autofree(Node.new()))
	var tree: int = ArmanFootage.Part.TREE
	footage.put(tree, _frame(0.1))
	footage.put(tree, _frame(0.1))
	footage.hold(ArmanFootage.Part.TREE)
	for index: int in ArmanFootage.KEEP[tree] + 5:
		footage.put(tree, _frame(0.9))
	assert_eq(footage.counts()[tree], ArmanFootage.KEEP[tree])
	assert_lt(footage.image(tree, 1).get_pixel(9, 9).r, 0.3, "where they were, first")
	assert_gt(footage.image(tree, 2).get_pixel(9, 9).r, 0.7)
	var taken: int = ArmanFootage.Part.TAKEN
	footage.put(taken, _frame(0.1))
	for index: int in ArmanFootage.KEEP[taken] + 5:
		footage.put(taken, _frame(0.9))
	assert_eq(footage.counts()[taken], ArmanFootage.KEEP[taken])
	assert_lt(footage.image(taken, 0).get_pixel(9, 9).r, 0.3)


# ---- behind the tree ------------------------------------------------------------------------------------------------

func test_nobody_he_films_is_behind_the_trunk() -> void:
	await _steppe()
	var taken: TreeTaken = _story.footage.director
	assert_not_null(taken)
	var bikes: Vector3 = (_story.get(&"_marks") as Dictionary)["marker_bikes_parked"]
	for aside: float in [-4.0, -1.0, 0.0, 2.0, 5.0]:
		var feet: Array[Vector3] = [bikes + Vector3(aside, 0.0, 0.0)]
		taken.of_the_others(feet, 9.0)
		assert_gte(taken._room_at(taken._aside, feet), TreeTaken.PAST_THE_TRUNK - 0.001, "%.0f m aside" % aside)


func test_he_is_seen_in_the_grass_and_then_he_is_gone() -> void:
	await _steppe()
	var taken: TreeTaken = _story.footage.director
	_story.friend.place(_story.loss.spot, 0.0)
	_story.loss.skip_to_end()
	var shot: TapeShot = taken.from_the_grass(1.2)
	assert_true(taken.visible)
	var head: Vector2 = _in_picture(shot, taken._rig.global_position)
	assert_true(head.is_finite())
	for mesh: Node in taken.find_children("*", "MeshInstance3D", true, false):
		assert_eq((mesh as MeshInstance3D).layers & ~TapeLens.LAYER, 0, "no eyes of the players see him")
	taken.from_the_grass(7.0)
	assert_false(taken.visible, "the empty grass")


# ---- one clock ------------------------------------------------------------------------------------------------------

func test_the_tape_has_the_day_and_the_hour_of_the_file_it_is() -> void:
	var file: CameraFiles.Entry = CameraFiles.folders(1)[0].files[0]
	assert_eq(ArmanTapeView.DAY, file.date)
	var view: ArmanTapeView = add_child_autofree(ArmanTapeView.new()) as ArmanTapeView
	view.set_process(false)
	view.begin(null, [20, 32, 40] as Array[int])
	view.clock = RoadScenes.layout(view.counts)["start"][2] + 0.5
	assert_true(view.time_of(ArmanFootage.Part.TAKEN).begins_with(file.time), view.time_of(ArmanFootage.Part.TAKEN))


# ---- the flip screen ------------------------------------------------------------------------------------------------

func test_every_hint_of_the_flip_screen_fits_beside_the_crack() -> void:
	for locale: String in ["en", "ru"]:
		var words: Translation = TranslationServer.get_translation_object(locale)
		for key: String in ["CAM_HINT_LIST", "CAM_HINT_FOLDER", "CAM_HINT_FILE", "CAM_HINT_HOLDER", "CAM_HINT_LOOKER"]:
			assert_lt(Pixel.width_of(words.get_message(key)), CameraMenu.SCREEN.x - 8 - int(CameraMenu.CRACKED_CORNER), "%s %s" % [locale, key])


func test_a_recording_is_shown_in_the_list_by_a_frame_of_its_middle() -> void:
	var frames: Array = []
	for index: int in 20:
		frames.append(_frame(index / 20.0))
	ArmanReel.keep(ArmanReel.BEHIND_THE_TREE, frames)
	var file: CameraFiles.Entry = CameraFiles.folders(1)[0].files[0]
	assert_eq(file.preview_frame(), 9)
	assert_almost_eq(file.seconds(), 5.0, 0.01, "as quick as it was filmed")
	ArmanReel.clear()


func test_the_viewfinder_lies_under_what_is_said_and_goes_with_the_interface() -> void:
	var finder: TapeViewfinder = add_child_autofree(TapeViewfinder.new()) as TapeViewfinder
	var hud: CanvasLayer = autofree(CanvasLayer.new()) as CanvasLayer
	assert_lt(finder._lens.layer, hud.layer, "the words are not seen through the lens")
	finder._view.visible = false
	assert_false(finder._lens.visible, "a scene that hides the interface")
	finder._view.visible = true
	assert_true(finder._lens.visible)


func test_a_folder_shows_something_that_can_be_made_out() -> void:
	ArmanReel.clear()
	for folder: CameraFiles.Folder in CameraFiles.folders(2):
		if folder.files.size() > 1:
			assert_ne(folder.face().id, CameraFiles.LAST_TAPE, folder.name)
	assert_null(CameraFiles.Folder.new().face())
