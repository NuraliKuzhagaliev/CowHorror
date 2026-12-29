extends GutTest
## The recordings on Arman's camcorder: kept by the camera's file keys from level to level, checked frame by frame.


func before_each() -> void:
	ArmanReel.clear()


func after_all() -> void:
	ArmanReel.clear()


func _frame(shade: float) -> PackedByteArray:
	var image: Image = Image.create_empty(ArmanFootage.SIZE.x, ArmanFootage.SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(Color(shade, shade, shade))
	return TapeStills.encode(image, ArmanFootage.SIZE)


func test_a_recording_outlives_the_level_it_was_filmed_in() -> void:
	var footage: ArmanFootage = ArmanFootage.create(add_child_autofree(Node.new()))
	footage.film_clip(ArmanReel.BY_THE_RIVER, 5.0)
	assert_true(footage.is_filming_clip())
	footage._clip.append(_frame(0.4))
	footage.end_clip()
	assert_false(footage.is_filming_clip())
	footage.get_parent().free()
	assert_true(ArmanReel.has(ArmanReel.BY_THE_RIVER))
	assert_not_null(ArmanReel.texture(ArmanReel.BY_THE_RIVER, 0))
	assert_null(ArmanReel.texture(ArmanReel.BY_THE_RIVER, 1))


func test_the_first_recording_of_the_day_empties_an_old_camera() -> void:
	ArmanReel.keep(ArmanReel.BEHIND_THE_TREE, [_frame(0.1)])
	var footage: ArmanFootage = ArmanFootage.create(add_child_autofree(Node.new()))
	footage.film_clip(ArmanReel.UNDER_THE_BRIDGE, 5.0)
	assert_false(ArmanReel.has(ArmanReel.BEHIND_THE_TREE))


func test_a_clip_with_no_frames_is_not_kept() -> void:
	var footage: ArmanFootage = ArmanFootage.create(add_child_autofree(Node.new()))
	footage.film_clip(ArmanReel.AFTER_THE_BRIDGE, 5.0)
	footage.end_clip()
	assert_false(ArmanReel.has(ArmanReel.AFTER_THE_BRIDGE), "the camera shows it as damaged")


func test_frames_from_the_network_are_checked() -> void:
	ArmanReel.add_frame(ArmanReel.BY_THE_RIVER, 0, PackedByteArray([1, 2, 3]))
	assert_false(ArmanReel.has(ArmanReel.BY_THE_RIVER))
	ArmanReel.add_frame(&"nonsense", 0, _frame(0.5))
	assert_false(ArmanReel.has(&"nonsense"))
	ArmanReel.add_frame(ArmanReel.BY_THE_RIVER, 1, _frame(0.5))
	assert_false(ArmanReel.has(ArmanReel.BY_THE_RIVER), "a gap is refused")
	ArmanReel.add_frame(ArmanReel.BY_THE_RIVER, 0, _frame(0.5))
	assert_eq(ArmanReel.count(ArmanReel.BY_THE_RIVER), 1)


func test_every_video_key_of_the_camera_is_one_of_ours() -> void:
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/items/photos/camera_files.json")) as Dictionary
	for file: Variant in parsed["files"]:
		var key: String = str((file as Dictionary).get("record_key", ""))
		if key != "":
			assert_has(ArmanReel.KEYS, StringName(key))
