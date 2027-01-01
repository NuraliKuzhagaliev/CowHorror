extends GutTest
## What lies in wait on the farm (docs/SCARES.md, section 8): each has whoever comes, once for the whole party, never within a minute of another hit, and
## what was refused goes on waiting. What is left of it is there after a checkpoint, and nothing of it stays when the victim goes.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ALL: Array[String] = [FourthCarcass.ID, YourLetter.ID, TheFitting.ID, UnderTheBed.ID, HeRuns.ID]
const BY_THE_BED: Vector3 = Vector3(63.2, 3.62, -43.6)

var _level: Node3D
var _player: Player
var _scares: FarmsteadScares
var _post: Ambushes
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	Settings.scares = Settings.Scares.FULL
	ScareDirector.forget_the_evening()
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_scares = _level.scares
	_post = _scares.ambushes
	_player = _body(1, Vector3(20.0, 0.1, -20.0))
	await wait_physics_frames(3)
	_level.story.set_physics_process(false)
	_level.story.phase = FarmsteadStory.Phase.LOOK
	_level.hunters.farmer.set_physics_process(false)
	_level.hunters.farmer.global_position = Vector3(20.0, 0.1, -10.0)
	_post._age = _post.settles
	_scares.director.rhythm._last_hit = -INF


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	Settings.scares = Settings.Scares.FULL
	ScareDirector.forget_the_evening()


func _body(peer: int, at: Vector3) -> Player:
	var made: Player = PLAYER.instantiate() as Player
	made.name = str(peer)
	add_child_autofree(made)
	made.set_physics_process(false)
	made.global_position = at
	return made


func _card(id: String) -> Ambush:
	for card: Ambush in _post.cards:
		if card.id == id:
			return card
	return null


## As the host does ten times a second, for so long, with everybody where they stand.
func _ask(card: Ambush, seconds: float) -> Player:
	var left: float = seconds
	while left > 0.0:
		var found: Player = card.whom(_scares.director.team(), Ambushes.LOOK_EVERY)
		if found != null:
			return found
		left -= Ambushes.LOOK_EVERY
	return null


func _over() -> void:
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 12.0)


func test_five_lie_in_wait_and_no_two_are_alike() -> void:
	var sorts: Array[StringName] = []
	for id: String in ALL:
		assert_not_null(_card(id), id)
		if id != UnderTheBed.ID:
			assert_false(sorts.has(_card(id).sort), id)
		sorts.append(_card(id).sort)
		assert_false(_card(id).uses_up, "the evening's own number is for the deck")


func test_the_carcass_lets_them_go_by_and_has_them_on_the_way_back() -> void:
	var card: FourthCarcass = _card(FourthCarcass.ID) as FourthCarcass
	_player.global_position = Vector3(87.6, 0.1, -91.3)
	assert_null(_ask(card, 0.5), "on the way in")
	_player.global_position = Vector3(88.1, 0.1, -95.3)
	assert_null(_ask(card, 0.5), "at the bench")
	_player.global_position = Vector3(87.7, 0.1, -93.2)
	assert_eq(_ask(card, 0.3), _player)


func test_whoever_stands_at_the_bed_is_taken_once_for_the_whole_party() -> void:
	_player.global_position = BY_THE_BED
	var hits: Array[String] = []
	_post.struck.connect(func(id: String) -> void: hits.append(id))
	await wait_until(func() -> bool: return ScareDirector.has_been(UnderTheBed.ID), 4.0)
	await wait_physics_frames(3)
	assert_eq(hits, [UnderTheBed.ID] as Array[String])
	assert_true(_player.feet_locked, "the ankle is held")
	await wait_seconds(UnderTheBed.HOLDS + 0.2)
	assert_false(_player.feet_locked)
	await _over()
	_scares.director.rhythm._last_hit = -INF
	await wait_seconds(1.6)
	assert_eq(hits.size(), 1, "one for everybody, whoever stands there later")
	assert_false((_card(UnderTheBed.ID) as UnderTheBed).arm.visible)


func test_within_a_minute_of_a_hit_it_waits_and_is_not_lost() -> void:
	var card: Ambush = _card(FourthCarcass.ID)
	assert_true(_post.may(card))
	_scares.director.rhythm.note(ScareRhythm.Kind.MEDIUM)
	assert_false(_post.may(card))
	_scares.director.rhythm.advance(Ambushes.AFTER_HIT - 1.0)
	assert_false(_post.may(card))
	_scares.director.rhythm.advance(1.1)
	assert_true(_post.may(card))
	assert_false(ScareDirector.has_been(card.id))


func test_nothing_comes_while_he_hunts_near_or_in_another_part_of_the_evening() -> void:
	var card: Ambush = _card(FourthCarcass.ID)
	_level.hunters.farmer.is_active = true
	_level.hunters.farmer.global_position = card.lies_at() + Vector3(5.0, 0.0, 0.0)
	assert_false(_post.may(card))
	_level.hunters.farmer.global_position = card.lies_at() + Vector3(-40.0, 0.0, 0.0)
	assert_true(_post.may(card))
	_level.story.phase = FarmsteadStory.Phase.DONE if FarmsteadStory.Phase.has("DONE") else -1
	assert_false(_post.may(card))
	_level.story.phase = FarmsteadStory.Phase.LOOK
	_post._age = 0.0
	assert_false(_post.may(card), "nobody has only just come back")


func test_two_at_once_and_only_one_is_had() -> void:
	var other: Player = _body(2, Vector3(114.2, 0.1, -7.9))
	_player.global_position = Vector3(114.8, 0.1, -7.9)
	for player: Player in [_player, other] as Array[Player]:
		player.rotation.y = PI
	await wait_process_frames(2)
	await wait_until(func() -> bool: return ScareDirector.has_been(YourLetter.ID), 3.0)
	assert_eq(_scares.director.playing(), YourLetter.ID)
	var victim: int = _scares.director._run.victim_id
	assert_true(victim in [1, 2])
	await wait_seconds(0.5)
	assert_eq(_scares.director._run.victim_id, victim)
	assert_eq(ScareDirector.evening.count(YourLetter.ID), 1)


func test_when_the_victim_leaves_nothing_of_it_stays_but_its_trace() -> void:
	_player.global_position = Vector3(20.0, 0.1, -20.0)
	var other: Player = _body(2, BY_THE_BED)
	# The warming up (ScareWarmUp) puts every figure away again after its first frames.
	await wait_seconds(0.6)
	_scares.director.start(UnderTheBed.ID, 2)
	assert_eq(_scares.director.playing(), UnderTheBed.ID)
	await wait_physics_frames(6)
	assert_true((_card(UnderTheBed.ID) as UnderTheBed).arm.visible)
	other.remove_from_group(&"players")
	other.queue_free()
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 2.0)
	assert_false((_card(UnderTheBed.ID) as UnderTheBed).arm.visible)
	assert_true(ScareDirector.has_been(UnderTheBed.ID))


func test_what_is_left_is_there_after_a_checkpoint_and_nobody_comes_again() -> void:
	_player.global_position = Vector3(20.0, 0.1, -20.0)
	_scares.director.start(FourthCarcass.ID, 1)
	await _over()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_scares.director.get_state()))
	assert_true((saved["evening"] as Array).has(FourthCarcass.ID))
	_level.free()
	ScareDirector.forget_the_evening()
	_level = add_child_autofree(LEVEL.instantiate())
	_scares = _level.scares
	_post = _scares.ambushes
	await wait_physics_frames(2)
	assert_true((_card(FourthCarcass.ID) as FourthCarcass).vet.visible, "another evening he hangs there")
	_scares.director.set_state(saved)
	var card: FourthCarcass = _card(FourthCarcass.ID) as FourthCarcass
	assert_false(card.vet.visible)
	assert_true(is_instance_valid(card._tag))
	assert_true(ScareDirector.has_been(FourthCarcass.ID))


func test_a_checkpoint_from_before_it_does_not_bring_it_back() -> void:
	# The evening knows of it, the save does not.
	ScareDirector.evening.append(FourthCarcass.ID)
	await wait_seconds(0.4)
	assert_true(_scares.director.has_left(FourthCarcass.ID))
	assert_false((_card(FourthCarcass.ID) as FourthCarcass).vet.visible)


func test_in_the_soft_mode_nobody_is_held() -> void:
	Settings.scares = Settings.Scares.SOFT
	_player.global_position = BY_THE_BED
	await wait_physics_frames(2)
	_scares.director.start(UnderTheBed.ID, 1)
	await wait_seconds(0.3)
	assert_eq(_scares.director.playing(), UnderTheBed.ID)
	assert_false(_player.feet_locked)


func test_whoever_leaves_the_level_held_by_the_foot_can_walk_in_the_next() -> void:
	_player.global_position = BY_THE_BED
	await wait_physics_frames(2)
	_scares.director.start(UnderTheBed.ID, 1)
	await wait_physics_frames(6)
	assert_true(_player.feet_locked)
	_level.free()
	assert_false(_player.feet_locked)


func test_the_lamps_come_back() -> void:
	var lamp: SpotLight3D = SpotLight3D.new()
	lamp.light_cull_mask = 5
	_player.add_child(lamp)
	_scares.director.kit.lamps_out(0.2, _player.global_position)
	assert_eq(lamp.light_cull_mask, 0)
	await wait_seconds(0.5)
	assert_eq(lamp.light_cull_mask, 5)


func test_the_letter_has_the_victims_number() -> void:
	var card: YourLetter = _card(YourLetter.ID) as YourLetter
	_player.character = 2
	_player.global_position = YourLetter.BEFORE
	await wait_physics_frames(2)
	var run: ScareRun = _scares.director._new_run(1, Transform3D.IDENTITY, 1)
	run.place = card.pick_place(run)
	card.settle(run)
	var number: Label3D = card._left_here.find_children("*", "Label3D", true, false)[0] as Label3D
	assert_eq(number.text, EarTag.number_of(2))


func test_the_bed_has_a_guest_whose_body_stands_still_on_the_hosts_machine() -> void:
	# The host never moves a guest's body itself, so it does not know it to be on a floor.
	var guest: Player = _body(2, BY_THE_BED)
	assert_false(guest.is_on_floor())
	assert_eq(_ask(_card(UnderTheBed.ID), 2.0), guest)


func test_no_door_moves_by_itself_beside_one_of_them_and_none_comes_right_after() -> void:
	var ghost: Poltergeist = Poltergeist.of(_level)
	_player.global_position = YourLetter.BEFORE + Vector3(0.0, 0.0, -7.0)
	await wait_physics_frames(2)
	ghost._next_in = 0.0
	await wait_seconds(0.3)
	assert_gt(ghost._next_in, 0.0, "the lockers keep still for whoever comes to them")
	assert_true(_post.may(_card(YourLetter.ID)))
	ghost.stirred.emit(Poltergeist.Kind.SLAM)
	assert_false(_post.may(_card(YourLetter.ID)))
	_post._age += Ambushes.AFTER_STIR + 0.1
	assert_true(_post.may(_card(YourLetter.ID)))


func test_the_lockers_are_thrown_by_themselves_up_to_the_last_one() -> void:
	var card: YourLetter = _card(YourLetter.ID) as YourLetter
	_player.global_position = YourLetter.BEFORE
	await wait_physics_frames(2)
	var order: Array[Openables.Part] = card.order_for(_player)
	var stood: Array = order.map(func(part: Openables.Part) -> int: return part.state)
	_scares.director.start(YourLetter.ID, 1)
	await wait_seconds(YourLetter.STEPS[1] + 0.3)
	assert_ne(order[0].state, stood[0] as int)
	assert_gt(Poltergeist.of(_level)._next_in, 0.0)
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 20.0)
	assert_eq(order[order.size() - 1].state, Openables.State.OPEN, "and in it lies the letter")


func test_the_runner_comes_to_whoever_steals_through_the_yard_as_well() -> void:
	var card: HeRuns = _card(HeRuns.ID) as HeRuns
	(_player.get_node(^"%Stance") as Stance).is_crouched = true
	assert_true(_player.is_low())
	_player.global_position = Vector3(62.0, 0.1, -70.0)
	await wait_physics_frames(2)
	card._comes_in = 0.0
	for second: int in 10:
		card._take_his_place(_scares.director.team())
		if card._stands:
			break
	assert_true(card._stands)
	assert_true(HeRuns.is_in_yard(card.he.global_position))
