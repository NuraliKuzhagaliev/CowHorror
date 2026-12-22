extends GutTest
## How the friend is taken behind the lone tree (TreeTaking): the limb is the cow's own, as long as the way from the
## thicket to him, what stays behind stays, and a saved game goes on after it.

const STEP: float = 0.05

var _level: Node3D
var _story: SteppeStory


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/steppe_road/steppe_road.tscn").instantiate())
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	await wait_physics_frames(4)


func _player_at(at: Vector3) -> Player:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.global_position = at
	return player


func _begin() -> TreeTaking:
	var taking: TreeTaking = _story.taking
	_story.friend.place(taking.spot, 0.0)
	taking.begin()
	taking.set_process(false)
	return taking


func _advance_to(taking: TreeTaking, until: float) -> void:
	while taking.is_running and taking.clock < until:
		taking.advance(STEP)


func _limb(taking: TreeTaking) -> FleshTentacle:
	return taking.find_children("*", "FleshTentacle", true, false)[0] as FleshTentacle


func test_the_limb_is_as_long_as_the_way_to_him() -> void:
	var taking: TreeTaking = _story.taking
	assert_gt(_limb(taking).length, taking.mouth.distance_to(taking.spot), "it reaches from the thicket to him")
	var near: FleshTentacle = autofree(FleshTentacle.create(8.0))
	var far: FleshTentacle = autofree(FleshTentacle.create(30.0))
	assert_between(near.length, 8.0, 12.0)
	assert_between(far.length, 30.0, 34.0)


func test_it_comes_from_the_thicket_and_holds_his_leg() -> void:
	var taking: TreeTaking = _begin()
	var limb: FleshTentacle = _limb(taking)
	var tip: int = limb.bone_count() - 1
	_advance_to(taking, 1.0)
	assert_lt(limb.bone_at(tip).distance_to(taking.mouth), taking.mouth.distance_to(taking.spot) * 0.5, "still near the thicket")
	assert_gt(limb.bone_at(tip).distance_to(taking.spot), 5.0)
	_advance_to(taking, TreeTaking.HIT_AT)
	assert_lt(limb.bone_at(tip).distance_to(taking.spot + Vector3.UP * 1.2), 1.5, "the blow reaches him")
	_advance_to(taking, TreeTaking.DRAG_AT + 0.6)
	assert_lt(limb.bone_at(tip).distance_to(taking.friend.global_position), 1.6, "it has him by the leg")
	assert_gt(taking.dragged(), 2.0, "and drags him")


func test_he_ends_in_the_mist_and_his_arm_stays() -> void:
	var taking: TreeTaking = _begin()
	watch_signals(taking)
	_advance_to(taking, taking.swallowed_at - 0.1)
	assert_true(taking.friend.visible, "seen until he is in the mist")
	assert_lt(taking.friend.global_position.distance_to(taking.mouth), 1.5)
	_advance_to(taking, taking.total + 1.0)
	assert_signal_emit_count(taking, "finished", 1)
	assert_true(taking.is_done)
	assert_false(taking.friend.visible)
	assert_false(_limb(taking).visible)
	var arm: Node3D = taking.stage.get_node(^"TornArm") as Node3D
	assert_true(arm.visible, "the torn arm stays")
	assert_lt(arm.global_position.distance_to(taking.stage.camera_rest().origin), 1.0, "flung off with his camcorder still in its hand")
	assert_not_null(arm.get_node_or_null(^"Mesh"), "it is his own arm, cut from his model")
	assert_gt(taking.stage.find_children("*", "Decal", true, false).size(), 10, "blood where he stood and all the way")


## The limb has to lie on the hill: not in the air and not under it.
func test_the_lying_limb_follows_the_ground() -> void:
	var taking: TreeTaking = _begin()
	_advance_to(taking, TreeTaking.REAR_AT - 0.2)
	var limb: FleshTentacle = _limb(taking)
	var checked: int = 0
	for index: int in limb.bone_count():
		var at: Vector3 = limb.bone_at(index)
		if at.distance_to(taking.mouth) < 1.5 or at.distance_to(taking.spot) < 5.0 or at.y < taking.mouth.y - 0.5:
			continue
		assert_between(at.y - taking.stage.ground_under(at).y, -0.15, 0.75, "bone %d" % index)
		checked += 1
	assert_gt(checked, 20)


func test_his_voice_is_there_in_both_languages() -> void:
	for line: String in ["call", "notice", "run", "drag", "hit"]:
		for locale: String in ["ru", "en"]:
			assert_true(ResourceLoader.exists(DialogueDirector.VOICE_FOLDER % [locale, "arman_take_" + line]), "%s %s" % [locale, line])


## It waits for somebody to see it, and does not wait for ever.
func test_it_begins_when_a_player_is_there_to_see_it() -> void:
	var player: Player = _player_at(_mark("marker_group_wait"))
	_story.friend.place(_story.taking.spot, 0.0)
	_story._at_the_tree()
	player.global_position = _story.taking.spot + Vector3(-60.0, 0.5, -17.0)
	for step: int in int((SteppeStory.FILM_SECONDS + 8.0) / STEP):
		_story.tick(STEP)
	assert_eq(_story.phase, SteppeStory.Phase.WAIT, "nobody near: he calls and waits")
	player.global_position = _story.taking.spot + Vector3(0.0, 0.5, -11.0)
	player.look_at(Vector3(_story.taking.spot.x, player.global_position.y, _story.taking.spot.z), Vector3.UP)
	player.reset_physics_interpolation()
	await wait_process_frames(2)
	_story.tick(STEP)
	assert_eq(_story.phase, SteppeStory.Phase.SCREAM, "a player is there")


func test_a_saved_game_goes_on_after_it() -> void:
	_story.set_state({"phase": int(SteppeStory.Phase.AFTER)})
	assert_eq(_story.phase, SteppeStory.Phase.AFTER)
	assert_true(_story.taking.is_done)
	assert_false(_story.friend.visible)
	assert_true((_story.taking.stage.get_node(^"TornArm") as Node3D).visible)
	assert_true(_story.tape_seen)


func test_a_saved_game_goes_on_as_he_walks_off() -> void:
	_story.set_state({"phase": int(SteppeStory.Phase.LEAVES)})
	assert_eq(_story.phase, SteppeStory.Phase.LEAVES)
	assert_true(_story.friend.is_moving)
	assert_true(_story.friend.visible)


## The host's call to play a recording finds its node on every peer, on both levels of the road.
func test_the_levels_carry_the_cutscene_node_from_the_start() -> void:
	assert_eq(_level.find_children("*", "CutscenePlayer", true, false).size(), 1)
	var riverside: Node = add_child_autofree(load("res://levels/riverside_road/riverside_road.tscn").instantiate())
	assert_eq(riverside.find_children("*", "CutscenePlayer", true, false).size(), 1)


func _mark(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.get(&"steppe") as Node3D, name_of)
