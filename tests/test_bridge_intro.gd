extends GutTest
## The first scene: the list on his camera, two lines, the picture, and everybody is free; everybody who is there is filmed,
## unless they ride off.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: RiversideStory
var _player: Player


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/riverside_road/riverside_road.tscn").instantiate())
	_story = _level.story
	_story.set_physics_process(false)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child_autofree(_player)
	await wait_physics_frames(3)


func _run(seconds: float) -> void:
	for step: int in int(seconds * 20.0):
		_story.tick(0.05)


func test_it_begins_in_the_dark_and_the_picture_comes_with_his_answer() -> void:
	assert_eq(_level._black.color.a, 1.0)
	_run(BridgeIntro.LIST_AT + 1.0)
	assert_eq(_story.narrator.heard, [] as Array[String])
	assert_not_null(_story.intro._opening, "the list of his files is before the eyes")
	_run(6.0)
	assert_true(_story.intro._opening.is_queued_for_deletion(), "it goes with the picture")
	assert_eq(_story.narrator.heard.slice(0, 2), ["S1_RECORDING", "S1_YES"] as Array[String])
	await wait_seconds(BridgeIntro.FADE_IN + 0.2)
	assert_almost_eq(_level._black.color.a, 0.0, 0.01)


func test_the_feet_are_free_with_the_first_picture() -> void:
	_run(0.2)
	# Being brought to their place frees the feet for a moment; the scene holds them again with its next tick.
	await wait_physics_frames(2)
	assert_true(_player.feet_locked)
	assert_false(_player.input_locked, "the head is free")
	_run(BridgeIntro.LIST_AT + CameraOpening.OVER_AT)
	assert_false(_player.feet_locked)
	assert_does_not_have(_story.narrator.heard, "S1_MEET_S_TIM", "before he has said anything to them")
	_run(120.0)
	for key: String in ["S1_MEET_S_TIM", "S1_EMPTY", "S1_PLAN_1", "S1_PLAN_2", "S1_PLAN_3"]:
		assert_has(_story.narrator.heard, key)
	assert_eq(_story._gather_step == RiversideStory.GatherStep.INTRO, false)


func test_he_presents_only_those_who_are_there() -> void:
	var kira: Player = PLAYER.instantiate() as Player
	kira.name = "2"
	kira.character = 3
	kira.position = _level.spawn_point + Vector3(1.0, 0.0, 0.0)
	add_child_autofree(kira)
	_run(120.0)
	assert_eq(_story.narrator.heard.slice(0, 7),
		["S1_RECORDING", "S1_YES", "S1_CREW", "S1_TIM", "S1_EMPTY", "S1_KIR", "S1_PUMP"] as Array[String])
	assert_does_not_have(_story.narrator.heard, "S1_DAN")


func test_the_four_places_are_on_the_ground_apart_and_before_him() -> void:
	var his: Vector3 = _story.friend.global_position
	var places: Array[Vector3] = []
	for index: int in 4:
		var at: Vector3 = BridgeIntro.place_of(his, index)
		var floor_y: float = RoadFriend.floor_height(_level.get_world_3d(), at, 1.5, 2.0)
		assert_false(is_nan(floor_y), "ground under place %d" % index)
		for other: Vector3 in places:
			assert_gt(at.distance_to(other), 1.0)
		for bike: Node in get_tree().get_nodes_in_group(&"vehicles"):
			assert_gt((bike as Node3D).global_position.distance_to(at), 0.9, "clear of %s" % bike.name)
		places.append(at)


func test_a_game_saved_after_it_does_not_show_it_again() -> void:
	_story.set_state({"phase": 0, "met": true})
	assert_eq(_story.intro.step, BridgeIntro.Step.OVER)
	assert_eq(_level._black.color.a, 0.0)
	assert_null(_story.intro._opening, "no list")
	_run(3.0)
	await wait_physics_frames(3)
	assert_false(_player.feet_locked)
	assert_does_not_have(_story.narrator.heard, "S1_RECORDING")


## The cursor stands on the newest, which nobody dares to open, and runs down to the very first.
func test_the_cursor_runs_from_the_newest_to_the_first() -> void:
	var files: Array[CameraFiles.Entry] = CameraFiles.folders(1)[0].files
	assert_eq(files[0].id, "VID_04_TREE")
	assert_eq(files[files.size() - 1].id, "VID_01_BRIDGE")
	assert_eq(CameraOpening.row_at(CameraOpening.RUNS_AT - 0.01, files.size()), 0)
	var last: int = 0
	for step: int in 20:
		var row: int = CameraOpening.row_at(CameraOpening.RUNS_AT + CameraOpening.RUNS_FOR * step / 19.0, files.size())
		assert_gte(row, last, "never back up")
		last = row
	assert_eq(last, files.size() - 1)
	var opening: CameraOpening = CameraOpening.show_on(self, 0.0)
	await wait_process_frames(3)
	assert_eq(opening.current().id, "VID_04_TREE")
	assert_false(opening.is_viewing)
	opening._process(CameraOpening.PLAY_AT)
	assert_eq(opening.current().id, "VID_01_BRIDGE")
	assert_true(opening.is_viewing, "and it plays")
	opening._process(CameraOpening.OVER_AT - CameraOpening.PLAY_AT)
	assert_true(opening.is_queued_for_deletion(), "gone by itself")
