extends GutTest
## Asel in the house (docs/SCARES.md, chapter 2): the quiet signs of her, the fridge that strikes the first time anybody opens it, and
## what is left of it: never twice, never while something else goes on, and not lost when it was refused.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const AT_FRIDGE: Vector3 = Vector3(64.15, 0.65, -46.75)
const FRIDGE_LOOK: Vector3 = Vector3(65.3, 1.45, -47.25)
const YARD: Vector3 = Vector3(60.0, 0.1, -20.0)

var _level: Node3D
var _player: Player
var _scares: FarmsteadScares
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	ScareDirector.forget_the_evening()
	ScareKit.forget_seized()
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_scares = _level.scares
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = YARD
	_player.set_physics_process(false)
	await wait_physics_frames(3)
	_story().set_physics_process(false)
	_story().phase = FarmsteadStory.Phase.LOOK
	_scares.set_physics_process(false)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	ScareDirector.forget_the_evening()
	ScareKit.forget_seized()


func _story() -> FarmsteadStory:
	return _level.story as FarmsteadStory


func _look_from(feet: Vector3, at: Vector3) -> void:
	_player.global_position = feet
	var to: Vector3 = at - feet - Vector3.UP * 1.62
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
	# The eyes follow the body with the next picture.
	await wait_process_frames(3)


## At the fridge in the first second of a new game: nothing else is made true for it.
func _get_ready() -> void:
	await _look_from(AT_FRIDGE, FRIDGE_LOOK)


func _door() -> Openables.Part:
	return _level.furniture.parts_of(AselFridge.FURNITURE)[0]


func _set_door(open: bool) -> void:
	if (_door().state == Openables.State.OPEN) != open:
		_level.furniture._on_used(_player, _door())


func test_the_fridge_waits_for_nothing_but_the_farmer_beside_it() -> void:
	assert_true(FarmScareRules.may_fridge(true, 0.0), "before he is home he is in nobody's way")
	assert_false(FarmScareRules.may_fridge(false, 3.0), "he stands beside it")
	assert_true(FarmScareRules.may_fridge(false, 12.0), "he is in another room")


func test_in_the_first_second_with_a_big_scare_just_gone_and_while_they_talk() -> void:
	ScareDirector.rhythm.note(ScareRhythm.Kind.BIG)
	_story().say([["*", "F2_GRP_BACK", 30.0]], YARD)
	assert_false(_scares.director.is_free(), "the deck has to wait")
	await _get_ready()
	_set_door(true)
	_set_door(false)
	assert_eq(_scares.director.playing(), AselFridge.ID)


func test_a_farmer_beside_it_puts_it_off_and_the_next_time_has_it() -> void:
	await _get_ready()
	_story().phase = FarmsteadStory.Phase.SEARCH
	var farmer: FarmsteadFarmer = (_level.hunters as FarmHunters).farmer
	farmer.set_physics_process(false)
	farmer.global_position = Vector3(63.0, 0.65, -46.0)
	_set_door(true)
	_set_door(false)
	assert_false(_scares.director.is_playing())
	farmer.global_position = Vector3(90.0, 0.3, -60.0)
	_set_door(true)
	_set_door(false)
	assert_eq(_scares.director.playing(), AselFridge.ID)


func test_whoever_shuts_the_fridge_has_her_before_him_and_only_once() -> void:
	await _get_ready()
	_set_door(true)
	await _look_from(AT_FRIDGE, FRIDGE_LOOK)
	_set_door(false)
	assert_eq(_scares.director.playing(), AselFridge.ID)
	assert_true(ScareDirector.evening.has(AselFridge.ID))
	await wait_seconds(AselFridge.SHOWN_AFTER + 0.3)
	assert_true(_scares.asel.visible)
	var eyes: Transform3D = _player.view_transform()
	var to: Vector3 = _scares.asel.face_point() - eyes.origin
	assert_lt(to.length(), 0.75, "her face is before his eyes")
	assert_gt((-eyes.basis.z).dot(to.normalized()), 0.8, "and he looks into it")
	assert_false(_player.is_dead)
	await wait_until(func() -> bool: return not _scares.director.is_playing(), 6.0)
	assert_false(_scares.asel.visible, "she is gone")
	assert_eq(_scares.signs.bowl_at, HouseSigns.BOWLS.size(), "her bowl lies in the cellar")
	assert_not_null(_door().node.get_node_or_null(^"Palm"), "her hand stays on the door")
	ScareDirector.rhythm.advance(3000.0)
	_set_door(true)
	_set_door(false)
	assert_false(_scares.director.is_playing(), "never twice")


func _watch(times: int = 1) -> void:
	for time: int in times:
		_scares._watch_the_fridge(FarmsteadScares.LOOK_EVERY)


func test_whoever_leaves_it_open_has_her_before_him_when_he_turns_away() -> void:
	_level.furniture.set_open(_door(), false)
	await _get_ready()
	_set_door(true)
	_watch()
	assert_false(_scares.director.is_playing(), "he still looks in")
	await _look_from(AT_FRIDGE, Vector3(61.0, 1.6, -44.0))
	_watch()
	assert_eq(_scares.director.playing(), AselFridge.ID)


## The artist left it open: nobody has to touch the door.
func test_it_stands_open_and_a_glance_is_not_enough_but_a_look_is() -> void:
	_level.furniture.set_open(_door(), true)
	var away: Vector3 = Vector3(61.0, 1.6, -44.0)
	await _get_ready()
	_watch()
	await _look_from(AT_FRIDGE, away)
	_watch()
	assert_false(_scares.director.is_playing(), "he only came by")
	await _get_ready()
	_watch(ceili(FarmsteadScares.LOOKED_IN / FarmsteadScares.LOOK_EVERY))
	await _look_from(AT_FRIDGE + Vector3(-3.0, 0.0, 1.8), FRIDGE_LOOK)
	_watch()
	assert_eq(_scares.director.playing(), AselFridge.ID, "backwards out of it as well")


func test_whoever_takes_the_soda_out_and_goes_has_her_before_him() -> void:
	_level.furniture.set_open(_door(), true)
	await _get_ready()
	await wait_physics_frames(3)
	_watch()
	var soda: WorldItem = (_level.get_node(FarmSupplies.NODE_NAME) as FarmSupplies).items[FarmsteadScares.FRIDGE_LOOT]
	_player.inventory.pick_up(soda)
	assert_eq(soda.state, WorldItem.State.HELD)
	_scares._looks.clear()
	await _look_from(AT_FRIDGE, Vector3(61.0, 1.6, -44.0))
	_watch()
	assert_eq(_scares.director.playing(), AselFridge.ID)


func test_a_refused_scare_leaves_a_fridge_that_opens_and_shuts() -> void:
	await _get_ready()
	_story().phase = FarmsteadStory.Phase.MEETING
	for time: int in 4:
		_level.furniture._on_used(_player, _door())
		assert_false(_scares.director.is_playing())
	assert_null(_door().node.get_node_or_null(^"Palm"))
	assert_eq(_scares.signs.bowl_at, 0)


func test_the_bowl_is_seen_and_stands_elsewhere_when_nobody_looks() -> void:
	var signs: HouseSigns = _scares.signs
	var team: Array[Player] = [_player]
	await _look_from(Vector3(63.6, 0.65, -45.6), HouseSigns.BOWLS[0])
	signs.tick(1.0, team, true)
	assert_true(signs.noticed.has(int(HouseSigns.Sign.BOWL)))
	signs.tick(HouseSigns.BOWL_MOVES_AFTER, team, true)
	assert_eq(signs.bowl_at, 0, "not before his eyes")
	await _look_from(YARD, YARD + Vector3(0.0, 1.0, 10.0))
	signs.tick(1.0, team, true)
	assert_eq(signs.bowl_at, 1)
	signs.tick(500.0, team, false)
	assert_eq(signs.bowl_at, 1, "and never while something else goes on")


func test_nobody_sees_her_things_through_a_wall() -> void:
	await _look_from(Vector3(60.6, 0.65, -40.2), HouseSigns.BOWLS[0])
	assert_false(HouseSigns.sees(_player, HouseSigns.BOWLS[0], 20.0))


func test_the_heel_goes_down_the_hole_once_and_only_over_an_empty_room() -> void:
	var signs: HouseSigns = _scares.signs
	var under: Player = add_child_autofree(PLAYER.instantiate())
	under.set_physics_process(false)
	under.global_position = Vector3(66.0, 0.65, -50.0)
	await _look_from(Vector3(68.4, 3.65, -50.6), HouseSigns.HOLE + Vector3.UP * 0.2)
	signs._next_in = 0.0
	signs._steps = HouseSigns.MOST_STEPS
	signs._trails = HouseSigns.MOST_TRAILS
	signs.tick(1.0, [_player, under] as Array[Player], true)
	assert_false(signs.heel_shown, "whoever stands below would have her on his head")
	signs.tick(1.0, [_player] as Array[Player], true)
	assert_true(signs.heel_shown)
	assert_true(signs.noticed.has(int(HouseSigns.Sign.HEEL)))
	await wait_until(func() -> bool: return not _scares.asel.visible, 4.0)
	assert_false(_scares.asel.visible)


func test_the_prints_of_her_hands_follow_the_floor_and_dry() -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for index: int in HouseSigns.TRAIL.size() - 1:
		var from: Vector3 = HouseSigns.TRAIL[index] + Vector3.UP * 0.35
		var to: Vector3 = HouseSigns.TRAIL[index + 1] + Vector3.UP * 0.35
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		assert_true(hit.is_empty(), "leg %d goes through %s" % [index, hit])
	for hand: Transform3D in HouseSigns.hands_along(HouseSigns.TRAIL):
		var under: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(hand.origin + Vector3.UP * 0.2, hand.origin + Vector3.DOWN * 0.2, 1))
		assert_false(under.is_empty(), "no boards under %v" % hand.origin)
		if not under.is_empty():
			assert_almost_eq((under["position"] as Vector3).y, hand.origin.y, 0.02)
	_scares.signs._apply_trail(HouseSigns.DRIES - 0.1)
	await wait_seconds(0.3)
	assert_false(_scares.signs._trail.visible)


func test_a_saved_game_keeps_what_was_seen_and_bad_numbers_do_no_harm() -> void:
	_scares.signs.noticed = {0: true, 2: true}
	_scares.signs._put_bowl(2)
	var saved: Dictionary = _scares.get_state()
	_scares.set_state({"hidings": NAN, "signs": {"noticed": ["x", 99, -1], "bowl": 77, "steps": -4}})
	assert_eq(_scares.hidings, 0)
	assert_eq(_scares.signs.count(), 0)
	assert_eq(_scares.signs.bowl_at, HouseSigns.BOWLS.size())
	_scares.set_state(JSON.parse_string(JSON.stringify(saved)) as Dictionary)
	assert_eq(_scares.signs.count(), 2)
	assert_eq(_scares.signs.bowl_at, 2)


func test_his_note_by_the_fridge_is_read_in_both_languages() -> void:
	var note: Node3D = _scares.signs.get_node(^"FoodNote") as Node3D
	assert_not_null(note)
	var uses: Array[Node] = note.find_children("*", "Interactable", true, false)
	assert_eq(uses.size(), 1)
	assert_true((uses[0] as Interactable).is_local)
	var before: String = TranslationServer.get_locale()
	var words: Dictionary[String, String] = {}
	for language: String in ["en", "ru"]:
		TranslationServer.set_locale(language)
		words[language] = tr("FST_FOOD_NOTE")
		assert_string_contains(words[language], "0406")
	TranslationServer.set_locale(before)
	assert_ne(words["en"], words["ru"])
