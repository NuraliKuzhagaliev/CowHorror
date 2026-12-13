extends GutTest
## The sound library: every name the code promises has a file, and picking works.


func test_every_promised_sound_exists_and_loads() -> void:
	for sound: String in Sfx.all_names():
		var path: String = Sfx.FOLDER % sound
		assert_true(ResourceLoader.exists(path), "missing %s" % path)
		assert_not_null(load(path), "cannot load %s" % path)


func test_a_name_with_variants_gives_a_stream() -> void:
	for base: String in Sfx.VARIANTS:
		assert_not_null(Sfx.stream(base), base)


func test_an_unknown_name_gives_nothing() -> void:
	assert_null(Sfx.stream("no_such_sound"))
	assert_push_warning_count(1)


func test_every_item_impact_sound_is_in_the_library() -> void:
	var folder: String = "res://game/items/data/"
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".tres"):
			continue
		var data: ItemData = load(folder + file) as ItemData
		assert_true(Sfx.VARIANTS.has(data.impact_sound) or Sfx.SINGLE.has(data.impact_sound), "%s: %s" % [file, data.impact_sound])


func test_a_crowd_of_one_shots_is_capped() -> void:
	var anchor: Node3D = autofree(Node3D.new())
	add_child(anchor)
	for _i: int in range(Sfx.MAX_ONE_SHOTS + 10):
		Sfx.play_at(anchor, "click", Vector3.ZERO)
	assert_eq(get_tree().get_nodes_in_group(Sfx.GROUP).size(), Sfx.MAX_ONE_SHOTS)
	for speaker: Node in get_tree().get_nodes_in_group(Sfx.GROUP):
		speaker.queue_free()
