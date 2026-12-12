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
		assert_eq((player.stream as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD)
