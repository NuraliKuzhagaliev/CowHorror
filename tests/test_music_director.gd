extends GutTest
## The score follows the cow.


func test_tension_rises_as_she_closes_in() -> void:
	assert_eq(MusicDirector.tension_for(100.0, false), 0.0)
	assert_gt(MusicDirector.tension_for(8.0, false), MusicDirector.tension_for(25.0, false))
	assert_lt(MusicDirector.tension_for(3.0, false), 0.5, "wandering cow alone never reaches full chase music")
	assert_gte(MusicDirector.tension_for(25.0, true), 0.7, "a hunting cow is always tense")
	assert_eq(MusicDirector.tension_for(3.0, true), 1.0)


func test_the_chase_layer_only_comes_in_when_tense() -> void:
	assert_eq(MusicDirector.layer_levels(0.0)[&"chase"], 0.0)
	assert_eq(MusicDirector.layer_levels(1.0)[&"chase"], 1.0)
	assert_gt(MusicDirector.layer_levels(0.0)[&"drone"], 0.0)
	assert_lt(MusicDirector.layer_levels(1.0)[&"ambience"], MusicDirector.layer_levels(0.0)[&"ambience"])


func test_loops_are_set_and_layers_play() -> void:
	var music: MusicDirector = add_child_autofree(MusicDirector.new())
	assert_eq(music.get_child_count(), 3)
	for child: Node in music.get_children():
		var player: AudioStreamPlayer = child as AudioStreamPlayer
		assert_true((player.stream as AudioStreamOggVorbis).loop)


func test_a_quiet_scene_turns_the_score_down() -> void:
	var music: MusicDirector = add_child_autofree(MusicDirector.new())
	await wait_process_frames(2)
	var usual: float = music._drone.volume_db
	var scene: Node = autofree(Node.new())
	scene.add_to_group(MusicDirector.QUIET)
	add_child(scene)
	await wait_seconds(1.2)
	assert_almost_eq(music._drone.volume_db, usual + linear_to_db(MusicDirector.QUIET_LEVEL), 0.5)
	scene.remove_from_group(MusicDirector.QUIET)
	await wait_seconds(1.2)
	assert_almost_eq(music._drone.volume_db, usual, 0.5)


## Under the sunset by the river there is no drone: it comes with the night.
func test_the_drone_comes_with_the_night() -> void:
	var level: Node3D = add_child_autofree((load("res://levels/riverside_road/riverside_road.tscn") as PackedScene).instantiate()) as Node3D
	assert_true(bool(level.call(&"is_without_drone")))
	level.call(&"set_night", true)
	assert_false(bool(level.call(&"is_without_drone")))
	var music: MusicDirector = add_child_autofree(MusicDirector.new())
	assert_true(music.has_drone(), "a level that says nothing has it")
