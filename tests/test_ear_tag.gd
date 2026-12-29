extends GutTest
## The cow tag on the wrist of whomever the farmer has locked up (`EarTag`, `FarmCages`), his board (`HerdBoard`), and the
## seconds one is left alone after a cage.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _player: Player
var _cages: FarmCages
var _board: HerdBoard
var _story: FarmsteadStory


func before_each() -> void:
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = Vector3(60.0, 0.3, -20.0)
	await wait_physics_frames(4)
	_cages = _level.cages
	_board = _level.board
	_story = _level.story
	_story.set_physics_process(false)


func _lock_up(times: int) -> void:
	_cages.catches[1] = times
	_player.global_position = _cages.bed(0)
	_cages.shut_in(1, 0)
	await wait_physics_frames(3)


func _worn() -> EarTag:
	return _player.get_meta(FarmCages.TAG_META) as EarTag if _player.has_meta(FarmCages.TAG_META) else null


func test_yellow_after_the_first_time_red_after_the_second() -> void:
	assert_eq(_cages.tag_of(1), EarTag.Colour.NONE)
	assert_null(_worn())
	await _lock_up(1)
	assert_eq(_cages.tag_of(1), EarTag.Colour.YELLOW)
	assert_eq(_worn().colour, EarTag.Colour.YELLOW)
	assert_eq(_worn()._label.text, EarTag.number_of(_player.character))
	await _lock_up(2)
	assert_eq(_worn().colour, EarTag.Colour.RED)
	assert_eq(_cages.strokes_of(1), 2)
	_cages.reset()
	assert_eq(_worn().colour, EarTag.Colour.YELLOW, "a checkpoint takes the red away, not the tag")
	assert_eq(_cages.strokes_of(1), 0)


func test_death_takes_the_red_away() -> void:
	await _lock_up(2)
	_player.is_dead = true
	await wait_seconds(FarmCages.LOOK_EVERY + 0.2)
	assert_eq(_cages.tag_of(1), EarTag.Colour.YELLOW)
	assert_eq(_cages.strokes_of(1), 0)
	_player.is_dead = false


## The taking of the whole team counts as no catch, and yet nobody is left without a tag.
func test_the_taking_of_them_all_gives_everybody_one() -> void:
	_cages.in_basement = true
	_cages.move_below(_player)
	await wait_physics_frames(3)
	assert_eq(_cages.tag_of(1), EarTag.Colour.YELLOW)
	assert_eq(_cages.strokes_of(1), 0)


func test_whoever_joins_late_sees_the_same_tags() -> void:
	_cages._apply_all({}, {1: [EarTag.Colour.RED, 2]})
	assert_eq(_worn().colour, EarTag.Colour.RED)
	_cages._on_peer_left(1)
	assert_eq(_cages.tag_of(1), EarTag.Colour.NONE)


## The next evening the game goes on from its save, and they are other peers: who was in a cage still wears the tag.
func test_the_tag_is_in_the_save() -> void:
	await _lock_up(2)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_story.get_state())) as Dictionary
	_cages._on_peer_left(1)
	await wait_seconds(FarmCages.LOOK_EVERY + 0.1)
	assert_eq(_cages.tag_of(1), EarTag.Colour.NONE)
	_story.set_state(saved)
	assert_eq(_cages.tag_of(1), EarTag.Colour.YELLOW)
	assert_eq(_worn().colour, EarTag.Colour.YELLOW)
	_cages._on_peer_left(1)
	for nonsense: Variant in [null, "all", [NAN, "0", [], -4]]:
		_cages.tag_again(nonsense)
	assert_eq(_cages.tag_of(1), EarTag.Colour.NONE)


func test_it_goes_when_the_farm_goes() -> void:
	_cages._apply_tag(1, EarTag.Colour.YELLOW, 1, false)
	var tag: EarTag = _worn()
	assert_not_null(tag)
	_level.remove_child(_cages)
	await wait_physics_frames(2)
	assert_false(is_instance_valid(tag))
	assert_false(_player.has_meta(FarmCages.TAG_META))
	_cages.free()


## The wrist comes up before the eyes once, after they wake with a tag that is new to them.
func test_one_looks_at_a_new_tag_once() -> void:
	await _lock_up(1)
	assert_true(_player.is_asleep)
	_cages.dreams.wake(1)
	await wait_seconds(Dream.EYES_SHUT + EarTag.LOOK_AFTER + EarTag.LIFT_SECONDS + 0.4)
	assert_almost_eq(_worn().lifted(), 1.0, 0.01)
	var view: Transform3D = _player.view_transform()
	var seen: Vector3 = view.affine_inverse() * _worn()._plate.global_position
	assert_lt(seen.z, -0.2, "before the eyes: %s" % seen)
	assert_lt(absf(seen.x / seen.z), 0.6)
	assert_lt(absf(seen.y / seen.z), 0.7)
	await wait_seconds(EarTag.LOOK_SECONDS + 0.3)
	assert_almost_eq(_worn().lifted(), 0.0, 0.01, "and sinks again")
	_player.set_asleep(true)
	await wait_physics_frames(3)
	_player.set_asleep(false)
	await wait_seconds(EarTag.LOOK_AFTER + 0.5)
	assert_almost_eq(_worn().lifted(), 0.0, 0.01, "the same tag is no news")


func test_what_is_said_on_waking() -> void:
	watch_signals(_player)
	await _lock_up(1)
	_story._wonder_at_the_tag(_player)
	for step: int in 10:
		_story._talk.tick(1.0, _player.global_position)
	assert_has(_story.narrator.heard, "FST_TAG_1")
	_story._wonder_at_the_tag(_player)
	assert_true(_story._talk.is_over(), "said once")
	await _lock_up(2)
	_story._wonder_at_the_tag(_player)
	for step: int in 10:
		_story._talk.tick(1.0, _player.global_position)
	assert_has(_story.narrator.heard, "FST_TAG_2")
	await wait_seconds(FarmsteadStory.RED_TOLD_AFTER + 0.2)
	assert_signal_emitted_with_parameters(_player, "message_requested", ["FST_MSG_TAG_RED"])


func test_one_is_left_alone_for_a_moment_after_the_cage() -> void:
	await _lock_up(1)
	var farmer: FarmsteadFarmer = _level.hunters.farmer
	assert_true(farmer._is_left_alone(1))
	_cages.open(0)
	_cages.dreams.wake(1)
	await wait_seconds(1.0)
	assert_false(_cages.is_held(1))
	assert_true(_cages.is_spared(1))
	assert_true(farmer._is_left_alone(1), "he does not wait at the door")
	_cages._held_at[1] -= FarmCages.SPARED_MSEC
	assert_false(_cages.is_spared(1))
	assert_false(farmer._is_left_alone(1), "then he hunts them again")


# ---- the board -------------------------------------------------------------------------------------------------------

func test_fourteen_nails_and_only_those_who_play() -> void:
	_player.character = 2
	var entries: Dictionary[int, Dictionary] = _board.entries_now()
	assert_eq(entries.size(), 14)
	assert_eq(entries[410]["name"], "CHAR_DANIL")
	assert_eq(entries[410]["tag"], EarTag.Colour.YELLOW, "his tag still hangs there")
	assert_eq(entries[409]["name"], "", "Alina is not in the game")
	assert_eq(entries[412]["name"], FarmSack.ARMAN)
	assert_true(entries[404]["gone"])
	assert_false(entries[412]["gone"], "nobody knows of Arman yet")
	_level.arman.was_seen = true
	assert_true(_level.board.entries_now()[412]["gone"], "and now they do")
	assert_eq(entries[417]["tag"], EarTag.Colour.NONE)
	_cages._apply_tag(1, EarTag.Colour.RED, 2, false)
	entries = _board.entries_now()
	assert_eq(entries[410]["tag"], EarTag.Colour.NONE, "it is on his wrist now")
	assert_eq(entries[410]["strokes"], 2)
	await wait_seconds(HerdBoard.LOOK_EVERY + 0.1)
	assert_eq(_board._drawn, str(entries))


func test_the_board_hangs_free_on_its_wall() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		var face: Vector3 = _board.to_global(Vector3(corner.x * HerdBoard.SIZE.x / 2.0, corner.y * HerdBoard.SIZE.y / 2.0, 0.0))
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(face + Vector3(0.0, 0.0, -3.0), face + Vector3(0.0, 0.0, 1.0), 1)
		var hit: Dictionary = space.intersect_ray(ray)
		assert_false(hit.is_empty())
		if not hit.is_empty():
			assert_almost_eq((hit["position"] as Vector3).z, face.z, 0.08, "the wall is right behind it")


func test_the_board_is_read_line_after_line() -> void:
	_story._on_board_read(_player)
	for step: int in 20:
		_story._talk.tick(1.0, _player.global_position)
	assert_eq(_story.narrator.heard, ["FST_BOARD_1", "FST_BOARD_2", "FST_BOARD_3"] as Array[String])
	_story._on_board_read(_player)
	assert_false(_story._talk.is_over())
	for table: Array in [FarmTalks.TAG_FIRST, FarmTalks.TAG_RED, FarmTalks.BOARD, FarmTalks.BOARD_AGAIN, FarmTalks.BOARD_TAGGED]:
		for beat: Array in table:
			assert_ne(tr(str(beat[1])), str(beat[1]))
	for key: String in ["FST_MSG_TAG_RED", "FST_PROMPT_BOARD"] + HerdBoard.GONE.values():
		assert_ne(tr(key), key)
