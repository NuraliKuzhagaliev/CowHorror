extends N3TestBase
## Chapter 3 played through the real level with the bot (tests/bot/bot_n3.gd): both fuel routes, the real UAZ ignition,
## the real police TV, the verdicts, the walk-out, the attack and the end. The story clock follows the physics frames.

const SPEED_UP: int = 8

var _requested: Array[int] = []


## The clock runs `SPEED_UP` times faster than real time with the same 1/60 s step per physics frame.
func before_each() -> void:
	Engine.physics_ticks_per_second = TICKS * SPEED_UP
	Engine.time_scale = float(SPEED_UP)


func after_each() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = TICKS
	super()


func _frames(seconds: float) -> void:
	var frames: int = int(seconds * float(TICKS))
	for frame: int in frames:
		_story().tick(1.0 / float(TICKS))
		await get_tree().physics_frame


func _bot() -> BotN3:
	return BotN3.new(_level, _players, _frames)


func _watch_end() -> void:
	_requested.clear()
	_chapters.level_requested.connect(func(index: int) -> void: _requested.append(index))


func test_the_canister_route_and_a_strong_tape_play_to_the_forest() -> void:
	await _start(2)
	_watch_end()
	var bot: BotN3 = _bot()
	assert_true(await bot.arrive(), "the tank is dry at the start")
	assert_true(await bot.fetch_and_pour_canister(), "10 L poured with a real hold")
	assert_true(await bot.drive_to_the_post(), "cranked and driven to the post")
	assert_true(await bot.show_tape([[Filmable.Category.ZORKA_ATTACK, 88]] as Array[Array]), "the real TV played it")
	assert_true(await bot.follow_the_officers_and_survive_the_attack())
	assert_true(await bot.run_into_the_forest())
	assert_eq(_story().verdict, N3Rules.Verdict.BELIEVE)
	assert_true(_chapters.flag(&"police_believed", false))
	assert_eq(_chapters.flag(&"flares", -1), 2)
	assert_eq(_requested, [Chapters.level_index(4)], "the next level is asked for once")
	for player: Player in _players:
		assert_false(player.is_dead, "nobody died on the way")
	assert_eq(bot.beats, ["arrive", "canister", "poured", "cranked", "drive", "post", "shown", "walk_out", "attack", "run", "forest"])


func test_the_siphon_route_and_silence_play_to_the_forest_without_the_gifts() -> void:
	await _start(1, 99)
	_watch_end()
	var bot: BotN3 = _bot()
	assert_true(await bot.arrive())
	assert_true(await bot.siphon_and_pour(), "exactly 6 L from the Moskvich is enough")
	assert_almost_eq(_uaz().fuel.litres, 6.0, 0.001)
	assert_true(await bot.drive_to_the_post())
	await bot.stay_silent()
	assert_true(await bot.follow_the_officers_and_survive_the_attack())
	assert_true(await bot.run_into_the_forest())
	assert_eq(_story().verdict, N3Rules.Verdict.SCEPTICAL)
	assert_false(_chapters.flag(&"police_believed", true))
	assert_eq(_chapters.flag(&"flares", -1), 0)
	assert_eq(_requested, [Chapters.level_index(4)])
