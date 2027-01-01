extends GutTest
## Arman knocked off his bike (ArmanKnock): he falls, says something, gets up by himself and rides on; the falls are the whole party's; the
## tenth is the scare, once an evening; and nothing of it keeps him, the story or anybody's feet.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const BEHIND: float = 1.4

var _level: Node3D
var _friend: RoadFriend
var _narrator: StoryNarrator
var _knock: ArmanKnock
var _bike: Vehicle
var _player: Player


func before_each() -> void:
	ArmanKnock.forget()
	ScareDirector.forget_the_evening()
	_level = Node3D.new()
	add_child_autofree(_level)
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(400.0, 1.0, 400.0)
	ground.position.y = -0.5
	ground.add_child(shape)
	_level.add_child(ground)
	_narrator = StoryNarrator.new()
	_level.add_child(_narrator)
	_friend = RoadFriend.new()
	_friend.name = "Friend"
	_level.add_child(_friend)
	_friend.mount()
	_friend.start(PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, -200.0)]), 0.0)
	_knock = ArmanKnock.create(_level, _friend, _narrator)
	_bike = Vehicle.create(Vehicle.Kind.BIKE)
	_bike.name = "Bike0"
	_bike.position = Vector3(0.0, 0.1, 30.0)
	_level.add_child(_bike)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = Vector3(0.5, 0.1, 30.0)
	_level.add_child(_player)
	await wait_physics_frames(3)
	_bike.seat(_player)
	await wait_physics_frames(2)
	_knock._rested = 100.0


func after_each() -> void:
	ArmanKnock.forget()
	ScareDirector.forget_the_evening()
	Settings.scares = Settings.Scares.FULL


## Full speed into his back wheel.
func _ram() -> void:
	_bike.global_position = _friend.global_position + Vector3(0.1, 0.1, BEHIND)
	_bike.rotation = Vector3.ZERO
	_bike.speed = 6.0
	_knock._asked_at.clear()
	_knock._ask(1, 6.0)


func _until_up(seconds: float = 16.0) -> void:
	await wait_until(func() -> bool: return not _knock.is_on(), seconds)
	assert_false(_knock.is_on(), "he is up again")


func test_the_bike_s_own_wheels_feel_him() -> void:
	_bike.global_position = _friend.global_position + Vector3(0.1, 0.1, 2.6)
	_bike.speed = 6.0
	await wait_until(func() -> bool: return _knock.is_on(), 2.0)
	assert_true(_knock.is_on())
	assert_eq(ArmanKnock.falls, 1)
	assert_lt(_bike.speed, 4.0, "it costs the one who did it their speed")


func test_he_falls_says_it_gets_up_and_rides_on() -> void:
	var was: float = _friend.distance
	_ram()
	assert_true(_knock.is_on())
	assert_false(_friend.is_riding)
	assert_not_null(_friend.parked_bike(), "his bike lies there")
	await wait_seconds(ArmanKnock.SPEAKS_AT + 0.4)
	assert_eq(_narrator.heard, ["KNOCK_1"] as Array[String])
	await _until_up(5.0)
	assert_true(_friend.is_riding and not _friend.is_taken)
	assert_null(_friend.parked_bike())
	assert_gte(_friend.distance, was, "he loses no ground")
	was = _friend.distance
	_friend.speed = 5.0
	await wait_seconds(0.5)
	assert_gt(_friend.distance, was + 1.5, "and he does ride on")
	assert_false(_player.is_dead)


func test_touching_is_no_ram() -> void:
	_bike.global_position = _friend.global_position + Vector3(0.1, 0.1, BEHIND)
	_bike.speed = ArmanKnock.HITS_FROM - 1.0
	_knock._ask(1, _bike.speed)
	assert_false(_knock.is_on())
	assert_false(ArmanKnock.is_touching(Transform3D(Basis.IDENTITY, Vector3(1.1, 0.0, 0.0)), Vector3.ZERO), "beside him, as in his game")
	_knock.is_rough = func() -> bool: return true
	_bike.speed = ArmanKnock.HITS_FROM + 0.5
	_knock._asked_at.clear()
	_knock._ask(1, _bike.speed)
	assert_false(_knock.is_on(), "in his game it takes more")


func test_not_when_the_story_needs_him_nor_at_once_again_nor_from_afar() -> void:
	_knock.may_fall = func() -> bool: return false
	_ram()
	assert_false(_knock.is_on())
	_knock.may_fall = func() -> bool: return true
	_knock._rested = 0.5
	_ram()
	assert_false(_knock.is_on())
	_knock._rested = 100.0
	_bike.global_position = _friend.global_position + Vector3(0.0, 0.1, 20.0)
	_knock._asked_at.clear()
	_knock._ask(1, 6.0)
	assert_false(_knock.is_on(), "only who is there")
	_knock._asked_at.clear()
	_knock._ask(7, 6.0)
	assert_false(_knock.is_on(), "only who rides")


func test_every_fall_has_its_own_word_and_the_later_ones_are_quiet() -> void:
	var said: Dictionary[String, bool] = {}
	for key: String in ArmanKnock.SAID + [ArmanKnock.WARNED, ArmanKnock.SCREAMED, ArmanKnock.AS_IF_NOTHING]:
		assert_ne(TranslationServer.translate(key), StringName(key), key)
		said[key] = true
	assert_eq(said.size(), ArmanKnock.TENTH + 2)
	assert_eq(SpeechVoice.mood_of("KNOCK_9"), SpeechVoice.Mood.WHISPER)
	assert_eq(SpeechVoice.mood_of("KNOCK_SCREAM"), SpeechVoice.Mood.PANIC)
	ArmanKnock.falls = 7
	_ram()
	await wait_seconds(ArmanKnock.SPEAKS_AT + 0.4)
	assert_eq(_narrator.heard, ["KNOCK_8"] as Array[String])


func test_the_tenth_takes_hold_of_whoever_it_was_and_lets_go() -> void:
	ArmanKnock.falls = 9
	_ram()
	assert_true(_knock.is_tenth)
	await wait_until(func() -> bool: return _knock.step == ArmanKnock.Step.HOLDS, 12.0)
	assert_has(_narrator.heard, "KNOCK_WARNED")
	await wait_seconds(0.4)
	assert_lt(_friend.global_position.distance_to(_player.global_position), 1.6, "face to face")
	assert_eq(_bike.speed, 0.0)
	assert_eq(_friend.scene_face, ArmanNpc.Face.RAGE)
	assert_has(_narrator.heard, "KNOCK_SCREAM")
	await _until_up()
	assert_has(_narrator.heard, "KNOCK_AFTER")
	assert_true(_friend.is_riding)
	assert_eq(_friend.scene_face, ArmanNpc.Face.CALM)
	assert_false(_player.feet_locked or _player.is_dead)
	assert_lte(ArmanKnock.HOLDS_FOR, ScareKit.SEIZE_MOST, "nobody's eyes are held for longer")
	assert_true(ScareDirector.has_been(ArmanKnock.ID))
	# The eleventh: a look, and not a word.
	_narrator.heard.clear()
	_knock._rested = 100.0
	_ram()
	assert_false(_knock.is_tenth)
	await wait_until(func() -> bool: return _knock.step == ArmanKnock.Step.WARNS, 5.0)
	assert_eq(_knock.step, ArmanKnock.Step.WARNS)
	await _until_up()
	assert_eq(_narrator.heard.size(), 0)


func test_somebody_on_foot_gets_their_feet_back() -> void:
	ArmanKnock.falls = 9
	_ram()
	_bike.release_rider(1)
	await wait_until(func() -> bool: return _knock.step == ArmanKnock.Step.HOLDS, 12.0)
	assert_true(_player.feet_locked)
	_knock.stop()
	assert_false(_player.feet_locked)
	assert_true(_friend.is_riding)


func test_far_away_he_is_there_all_the_same_and_without_them_he_just_rides_on() -> void:
	ArmanKnock.falls = 9
	_ram()
	_bike.return_to(_friend.global_position + Vector3(0.0, 0.1, -60.0))
	_bike.seat(_player)
	await wait_until(func() -> bool: return _knock.step == ArmanKnock.Step.HOLDS, 12.0)
	await wait_process_frames(2)
	assert_lt(_friend.global_position.distance_to(_player.global_position), 1.6)
	_player.is_dead = true
	await _until_up(7.0)
	assert_true(_friend.is_riding)


func test_the_soft_mode_keeps_him_further_off_and_turns_nobody() -> void:
	Settings.scares = Settings.Scares.SOFT
	ArmanKnock.falls = 9
	_ram()
	await wait_until(func() -> bool: return _knock.step == ArmanKnock.Step.HOLDS, 12.0)
	var looked: float = _player.view_heading()
	await wait_seconds(1.0)
	assert_almost_eq(_player.view_heading(), looked, 0.01)
	assert_gt(_friend.global_position.distance_to(_player.view_transform().origin * Vector3(1.0, 0.0, 1.0)), 0.5)
	await _until_up()


func test_the_count_comes_out_of_a_save() -> void:
	ArmanKnock.restore(6.0)
	assert_eq(ArmanKnock.state(), 6)
	for broken: Variant in [null, "x", [], {}]:
		ArmanKnock.restore(broken)
		assert_eq(ArmanKnock.state(), 6)
	ArmanKnock.restore(-4)
	assert_eq(ArmanKnock.state(), 6)
	ArmanKnock.restore(2)
	assert_eq(ArmanKnock.state(), 6, "a checkpoint from before takes none back")
	ArmanKnock.forget()
	assert_eq(ArmanKnock.state(), 0, "a new game does")
	assert_has(ScareDirector.TOLD, ArmanKnock.ID, "a save may say that it has been")
