extends GutTest
## The cow in the field (`FieldHunt`), thought through without a world: whole rides are played in metres along the track.
## Quiet riding is never punished before the last act, a loud team is warned and then loses one, standing still in the dark
## is always safe under her, and at the end full speed with a swerve gets away.

const STEP: float = 1.0 / 30.0
## Where the farm's chase takes over (some 540 m of track, `FieldEnd.HANDS_OVER`).
const RIDE: float = 495.0
const LIMIT: float = 240.0


## One rider of the simulation. The callables are told the ride.
class Bot:
	extends RefCounted
	var peer: int
	var at: Vector2
	var speed: float = 0.0
	var is_lit: bool = false
	var is_dead: bool = false
	## func(ride: Ride, bot: Bot) -> float: how fast they want to go now.
	var pace: Callable
	## func(ride: Ride, bot: Bot) -> bool.
	var shines: Callable = func(_ride: Ride, _bot: Bot) -> bool: return false
	var swerves: bool = true
	var slowed_to: float = INF

	func _init(number: int, start: float, how: Callable) -> void:
		peer = number
		at = Vector2(start, 0.0)
		pace = how


class Ride:
	extends RefCounted
	var hunt: FieldHunt
	var bots: Array[Bot] = []
	var cow: Vector2
	var time: float = 0.0
	var heard: Array[FieldHunt.Kind] = []
	var said: Array[FieldHunt.Line] = []
	var when: Dictionary[FieldHunt.Kind, float] = {}
	var acts: Array[FieldHunt.Act] = []
	var act_at: Dictionary[FieldHunt.Act, float] = {}
	var taken: Array[int] = []
	var taken_in: Array[FieldHunt.Act] = []
	var downs: int = 0
	var closest: float = 0.0
	var nearest_in_chase: float = INF
	var mark: Vector2 = Vector2.INF
	var mark_age: float = 0.0
	var crossed_at: float = INF
	## A kill takes her so long (s): the hunt stands still meanwhile, the riders do not.
	var kill_for: float = 0.0
	var held: float = 0.0
	var halted: Dictionary[int, float] = {}
	var said_at: Dictionary[FieldHunt.Line, Array] = {}
	## When something was done to frighten them in the chase.
	var beats: Array[float] = []

	func living() -> Array[Bot]:
		return bots.filter(func(bot: Bot) -> bool: return not bot.is_dead)

	func first() -> float:
		return living().reduce(func(most: float, bot: Bot) -> float: return maxf(most, bot.at.x), -INF)

	func last_said(line: FieldHunt.Line) -> float:
		return said_at[line][-1] if said_at.has(line) else INF

	func step(delta: float) -> void:
		time += delta
		mark_age += delta
		var riders: Array[FieldHunt.Rider] = []
		for bot: Bot in living():
			var wish: float = bot.pace.call(self, bot)
			bot.is_lit = bot.shines.call(self, bot)
			# A bike: 3.2 m/s² up, a hard brake down.
			bot.speed = move_toward(bot.speed, wish, (3.2 if wish > bot.speed else 9.0) * delta)
			if bot.at.x > hunt.bar - 1.6:
				bot.speed = 0.0
			bot.at.x += bot.speed * delta
			_steer(bot, delta)
			var rider: FieldHunt.Rider = FieldHunt.Rider.new(bot.peer, bot.at, bot.speed)
			rider.is_lit = bot.is_lit
			riders.append(rider)
		if held > 0.0:
			held -= delta
			if held <= 0.0:
				hunt.go_on()
			return
		hunt.step(delta, cow, riders)
		cow += (hunt.goal - cow).limit_length(hunt.speed * delta)
		if acts.is_empty() or acts[-1] != hunt.act:
			acts.append(hunt.act)
			if not act_at.has(hunt.act):
				act_at[hunt.act] = time
		closest = maxf(closest, hunt.closeness)
		if hunt.act == FieldHunt.Act.CHASE:
			for bot: Bot in living():
				nearest_in_chase = minf(nearest_in_chase, bot.at.x - cow.x)
		for event: FieldHunt.Event in hunt.events:
			_happens(event)
		if hunt.taken != 0:
			taken.append(hunt.taken)
			taken_in.append(hunt.act)
			for bot: Bot in bots:
				if bot.peer == hunt.taken:
					bot.is_dead = true
			held = kill_for
			if held <= 0.0:
				hunt.go_on()

	func _happens(event: FieldHunt.Event) -> void:
		heard.append(event.kind)
		if not when.has(event.kind):
			when[event.kind] = time
		if hunt.act == FieldHunt.Act.CHASE and event.kind in [FieldHunt.Kind.STAB, FieldHunt.Kind.NEAR]:
			beats.append(time)
		match event.kind:
			FieldHunt.Kind.SAY:
				said.append(event.index as FieldHunt.Line)
				said_at.get_or_add(event.index as FieldHunt.Line, []).append(time)
			FieldHunt.Kind.HALT:
				_bot(event.peer).speed = 0.0
				halted[event.peer] = time
			FieldHunt.Kind.DOWN:
				downs += 1
				_bot(event.peer).speed *= 0.2
			FieldHunt.Kind.MARK:
				mark = event.at
				mark_age = 0.0
			FieldHunt.Kind.STAB:
				mark = Vector2.INF
			FieldHunt.Kind.BURST:
				cow = event.at

	func _bot(peer: int) -> Bot:
		return bots.filter(func(bot: Bot) -> bool: return bot.peer == peer)[0]

	## Whoever swerves begins 0.4 s after the ground has cracked, away from the crack, as fast as a bike's handlebar allows.
	func _steer(bot: Bot, delta: float) -> void:
		if bot.swerves and mark.is_finite() and mark_age >= 0.4:
			var away: float = signf(bot.at.y - mark.y) if absf(bot.at.y - mark.y) > 0.01 else 1.0
			bot.at.y += away * bot.speed * sin(minf((mark_age - 0.4) * 1.9, 1.0)) * delta
		elif not mark.is_finite():
			bot.at.y = move_toward(bot.at.y, 0.0, 1.2 * delta)


func _ride(bots: Array[Bot], side: float = 1.0, again: bool = false) -> Ride:
	var ride: Ride = Ride.new()
	ride.hunt = FieldHunt.new(side, again)
	ride.bots = bots
	ride.cow = Vector2(-22.0, 1.0)
	return ride


## To the end of the ride; the level changes on the way as the game does it.
func _play(ride: Ride, until: Callable = Callable()) -> Ride:
	while ride.time < LIMIT and not ride.living().is_empty() and ride.first() < RIDE:
		ride.step(STEP)
		if ride.hunt.is_quiet() and not ride.hunt.may_end and ride.first() >= 220.0:
			ride.hunt.cross()
			ride.crossed_at = ride.time
		if until.is_valid() and until.call(ride):
			break
	return ride


# What riders do.

## Obeys the ear: quiet before the last act, still under her, all they can when she comes.
static func _wise(ride: Ride, _bot: Bot) -> float:
	match ride.hunt.act:
		FieldHunt.Act.TAKE when ride.hunt._runs_after:
			return 0.0
		FieldHunt.Act.CHASE:
			return FieldHunt.FULL
		FieldHunt.Act.HUSH, FieldHunt.Act.RING, FieldHunt.Act.OVER, FieldHunt.Act.WHISTLE:
			return 0.0
		FieldHunt.Act.SILENCE:
			return FieldHunt.FULL
	return 2.7


static func _always_fast(_ride: Ride, _bot: Bot) -> float:
	return FieldHunt.FULL


static func _team(count: int, how: Callable, apart: float = 1.6) -> Array[Bot]:
	var bots: Array[Bot] = []
	for index: int in count:
		bots.append(Bot.new(index + 1, 4.0 - index * apart, how))
	return bots


# ---- whole rides ----------------------------------------------------------------------------------------------------

func test_a_quiet_team_is_never_touched_and_hears_the_whole_scene_in_order() -> void:
	for count: int in [1, 2, 4]:
		for side: float in [-1.0, 1.0]:
			var ride: Ride = _play(_ride(_team(count, _wise), side))
			assert_eq(ride.taken.size(), 0, "%d riders" % count)
			assert_eq(ride.downs, 0, "%d riders: the swerve is enough" % count)
			assert_lt(ride.closest, 1.0, "%d riders" % count)
			assert_gte(ride.first(), RIDE, "%d riders get there" % count)
			assert_does_not_have(ride.heard, FieldHunt.Kind.RAISE, "no warning for the quiet")
			assert_eq(ride.said, [FieldHunt.Line.SLOW, FieldHunt.Line.LIGHTS, FieldHunt.Line.WHISTLE, FieldHunt.Line.RELIEF, FieldHunt.Line.GO] as Array[FieldHunt.Line])
			var order: Array[FieldHunt.Act] = [
				FieldHunt.Act.SILENCE, FieldHunt.Act.LISTEN, FieldHunt.Act.HUSH, FieldHunt.Act.RING, FieldHunt.Act.OVER,
				FieldHunt.Act.WHISTLE, FieldHunt.Act.GOES, FieldHunt.Act.LULL, FieldHunt.Act.BEEP, FieldHunt.Act.CHASE,
			]
			assert_eq(ride.acts, order)


## The beats keep their seconds: eight of silence, then a crack, then the whisper; four claws; a beep, a second, she.
func test_the_beats_come_when_they_should() -> void:
	var ride: Ride = _play(_ride(_team(2, _wise)))
	assert_almost_eq(ride.when[FieldHunt.Kind.CRACK], FieldHunt.SILENT_FOR, 0.1)
	assert_eq(ride.heard.count(FieldHunt.Kind.CLAW), 4)
	assert_between(ride.act_at[FieldHunt.Act.WHISTLE] - ride.act_at[FieldHunt.Act.OVER], 6.0, 10.5, "seconds under her")
	assert_almost_eq(ride.when[FieldHunt.Kind.BURST] - ride.when[FieldHunt.Kind.BEEP], FieldHunt.BEEP_FOR, 0.1)
	assert_between(ride.act_at[FieldHunt.Act.BEEP] - ride.act_at[FieldHunt.Act.LULL], 8.0, 40.0, "nothing happens, long enough to believe it")
	assert_between(ride.hunt.burst_at - FieldHunt.CORN_ENDS, 4.0, 16.0, "the wall of corn is right behind the last of them")


func test_a_loud_team_is_warned_and_then_loses_one() -> void:
	for count: int in [1, 4]:
		var ride: Ride = _play(_ride(_team(count, _always_fast)), func(now: Ride) -> bool: return not now.taken.is_empty())
		assert_eq(ride.taken.size(), 1, "%d riders" % count)
		assert_has(ride.heard, FieldHunt.Kind.STAB)
		assert_lt(ride.heard.find(FieldHunt.Kind.STAB), ride.heard.size() - 1)
		assert_eq(ride.taken_in[0], FieldHunt.Act.TAKE, "in the corn, before she stands over them")
		assert_gt(ride.time - ride.when[FieldHunt.Kind.STAB], 5.0, "the warning is long enough to be understood")
		assert_lt(ride.first(), FieldHunt.FREEZE_FROM + 15.0)


## The rule is heard within a second and a half: quiet again, she stands still and falls behind.
func test_quiet_riding_loses_her_at_once() -> void:
	var how: Callable = func(ride: Ride, _bot: Bot) -> float:
		return FieldHunt.FULL if ride.time < 12.5 else 2.6
	var ride: Ride = _ride(_team(1, how))
	_play(ride, func(now: Ride) -> bool: return now.time >= 12.5)
	var loud: float = ride.hunt.closeness
	var gap: float = ride.first() - ride.cow.x
	assert_gt(loud, 0.45)
	var stood: Array[bool] = [false]
	_play(ride, func(now: Ride) -> bool:
		stood[0] = stood[0] or now.hunt.speed < 0.1 and now.time > 12.7
		return now.time >= 15.2)
	assert_true(stood[0], "her steps stop")
	assert_lt(ride.hunt.closeness, loud - 0.05)
	assert_gt(ride.first() - ride.cow.x, gap + 1.5, "and she is farther behind")


## Once she comes to listen by herself; the quiet are not found, and she goes on along the other side.
func test_she_comes_to_listen_once() -> void:
	var near: Array[float] = [INF]
	var ride: Ride = _play(_ride(_team(2, _wise)), func(now: Ride) -> bool:
		if now.hunt.act == FieldHunt.Act.LISTEN and now.first() > FieldHunt.COMES_TO_LISTEN:
			near[0] = minf(near[0], now.cow.distance_to(now.bots[0].at))
		return now.hunt.act == FieldHunt.Act.HUSH)
	assert_almost_eq(ride.closest, FieldHunt.LISTENS_AT, 0.02)
	assert_between(near[0], 4.0, 10.0, "a few steps beside them")
	assert_eq(ride.taken.size(), 0)
	assert_eq(ride.hunt.side, -1.0, "she has crossed behind them")
	assert_lt(ride.hunt.closeness, 0.3, "and lost them")


func test_a_light_on_her_and_a_bell_draw_her() -> void:
	var bots: Array[Bot] = _team(1, _wise)
	var ride: Ride = _play(_ride(bots), func(now: Ride) -> bool: return now.time > 16.0)
	var before: float = ride.hunt.closeness
	ride.hunt.hear(1, 0.35)
	ride.step(STEP)
	assert_gt(ride.hunt.closeness, before + 0.2, "a bell")
	before = ride.hunt.closeness
	for step: int in 30:
		var rider: FieldHunt.Rider = FieldHunt.Rider.new(1, bots[0].at, 2.5)
		rider.finds_her = true
		ride.hunt.step(STEP, ride.cow, [rider])
	assert_gt(ride.hunt.closeness, before + 0.15, "a light that finds her")


## She stops when they stop, one step later, and starts one step after them.
func test_she_stops_and_starts_one_step_after_them() -> void:
	var how: Callable = func(ride: Ride, _bot: Bot) -> float:
		return 0.0 if ride.time > 14.0 and ride.time < 20.0 else 2.8
	var ride: Ride = _ride(_team(1, how))
	var stops: Array[float] = []
	var starts: Array[float] = []
	_play(ride, func(now: Ride) -> bool:
		if now.time > 13.0 and now.hunt.speed < 0.05 and stops.is_empty() and now.time > 14.0:
			stops.append(now.time)
		if now.time > 20.0 and now.hunt.speed > 0.3 and starts.is_empty():
			starts.append(now.time)
		return now.time > 23.0)
	assert_between(stops[0], 14.2, 15.6)
	assert_between(starts[0], 20.5, 22.0)


# ---- under her ------------------------------------------------------------------------------------------------------

func test_still_and_dark_is_always_safe_under_her_and_a_mover_is_not() -> void:
	for count: int in [1, 2, 4]:
		for mover: int in range(1, count + 1):
			var how: Callable = func(ride: Ride, bot: Bot) -> float:
				if ride.hunt.act == FieldHunt.Act.OVER and bot.peer == mover and ride.hunt.clock > 4.0 and ride.hunt.clock < 5.5:
					return 1.6
				return _wise(ride, bot)
			var ride: Ride = _play(_ride(_team(count, how)), func(now: Ride) -> bool: return now.hunt.act == FieldHunt.Act.GOES)
			assert_eq(ride.taken, [mover] as Array[int], "%d riders, %d moves" % [count, mover])


func test_a_light_or_a_shout_gives_away_the_one_whose_it_is() -> void:
	var bots: Array[Bot] = _team(3, _wise)
	bots[1].shines = func(ride: Ride, _bot: Bot) -> bool: return ride.hunt.act == FieldHunt.Act.OVER and ride.hunt.clock > 3.5
	var ride: Ride = _play(_ride(bots), func(now: Ride) -> bool: return now.hunt.act == FieldHunt.Act.GOES)
	assert_eq(ride.taken, [2] as Array[int])
	bots = _team(2, _wise)
	ride = _ride(bots)
	_play(ride, func(now: Ride) -> bool:
		if now.hunt.act == FieldHunt.Act.OVER and now.hunt.clock > 4.0 and now.taken.is_empty():
			now.hunt.hear(1, 0.4)
		return now.hunt.act == FieldHunt.Act.GOES)
	assert_eq(ride.taken, [1] as Array[int])


## The lights may burn and the wheels may roll until the time that was given is over.
func test_the_grace_is_kept() -> void:
	var how: Callable = func(ride: Ride, bot: Bot) -> float:
		if ride.hunt.act == FieldHunt.Act.RING or ride.hunt.act == FieldHunt.Act.OVER and ride.hunt.clock < FieldHunt.GRACE - 0.4:
			return 2.5
		return _wise(ride, bot)
	var bots: Array[Bot] = _team(2, how)
	bots[0].shines = func(ride: Ride, _bot: Bot) -> bool: return ride.hunt.act != FieldHunt.Act.OVER or ride.hunt.clock < FieldHunt.GRACE - 0.1
	var ride: Ride = _play(_ride(bots), func(now: Ride) -> bool: return now.hunt.act == FieldHunt.Act.GOES)
	assert_eq(ride.taken.size(), 0)


## The head goes from one to the next and ends with the one who was loudest; it is down before the end.
func test_the_head_ends_with_the_noisiest() -> void:
	var how: Callable = func(ride: Ride, bot: Bot) -> float:
		if bot.peer == 2 and ride.hunt.act == FieldHunt.Act.LISTEN and ride.hunt.closeness < 0.7:
			return 3.7
		return _wise(ride, bot)
	var seen: Array[int] = []
	var deepest: Array[float] = [0.0]
	_play(_ride(_team(3, how, 1.2)), func(now: Ride) -> bool:
		if now.hunt.act == FieldHunt.Act.OVER:
			deepest[0] = maxf(deepest[0], now.hunt.head_down)
			if now.hunt.watches != 0 and (seen.is_empty() or seen[-1] != now.hunt.watches):
				seen.append(now.hunt.watches)
		return now.hunt.act == FieldHunt.Act.WHISTLE)
	assert_eq(seen.size(), 3, "everybody once: %s" % [seen])
	assert_eq(seen[-1], 2)
	assert_almost_eq(deepest[0], 1.0, 0.01)


# ---- who is slow, idle or late --------------------------------------------------------------------------------------

func test_who_stands_or_dawdles_for_a_minute_is_never_taken_before_the_end() -> void:
	for pace: float in [0.0, 1.0, 2.5, 3.1]:
		var how: Callable = func(ride: Ride, bot: Bot) -> float:
			return _wise(ride, bot) if ride.hunt.is_over_them() or ride.hunt.act in [FieldHunt.Act.HUSH, FieldHunt.Act.WHISTLE] else pace
		var ride: Ride = _play(_ride(_team(1, how)), func(now: Ride) -> bool: return now.time > 75.0 or now.hunt.act == FieldHunt.Act.LULL)
		assert_eq(ride.taken.size(), 0, "at %.1f m/s" % pace)
		assert_lte(ride.closest, FieldHunt.LISTENS_AT, "at %.1f m/s" % pace)


## The first is stopped by a claw across the track until the last is there; nobody waits for one who sits still for ever.
func test_the_foremost_is_held_until_the_last_is_near() -> void:
	var bots: Array[Bot] = _team(2, _wise)
	bots[1].at.x = -45.0
	var ride: Ride = _play(_ride(bots), func(now: Ride) -> bool: return now.hunt.act == FieldHunt.Act.RING)
	assert_has(ride.heard, FieldHunt.Kind.BAR)
	assert_lt(bots[0].at.x - bots[1].at.x, FieldHunt.TOGETHER + 1.0)
	assert_eq(ride.taken.size(), 0)


func test_one_who_never_moves_neither_dies_nor_holds_the_team_up() -> void:
	var bots: Array[Bot] = _team(3, _wise)
	bots[2].pace = func(_ride: Ride, _bot: Bot) -> float: return 0.0
	var ride: Ride = _play(_ride(bots))
	assert_eq(ride.taken.size(), 0)
	assert_gte(ride.first(), RIDE)
	assert_lt(ride.time, 150.0)
	assert_lt(bots[2].at.x, 10.0, "still at home")


## One rides on alone and two are under her: the level must not change on them.
func test_the_level_changes_only_when_she_has_gone() -> void:
	var how: Callable = func(ride: Ride, bot: Bot) -> float:
		if bot.peer == 1 and ride.hunt.act in [FieldHunt.Act.RING, FieldHunt.Act.OVER]:
			return FieldHunt.FULL
		return _wise(ride, bot)
	var quiet_under_her: Array[bool] = [false]
	var ride: Ride = _play(_ride(_team(3, how)), func(now: Ride) -> bool:
		if now.hunt.act in [FieldHunt.Act.HUSH, FieldHunt.Act.RING, FieldHunt.Act.OVER, FieldHunt.Act.WHISTLE, FieldHunt.Act.GOES]:
			quiet_under_her[0] = quiet_under_her[0] or now.hunt.is_quiet()
		return now.hunt.act == FieldHunt.Act.LULL)
	assert_false(quiet_under_her[0])
	assert_true(ride.hunt.is_quiet())
	assert_eq(ride.taken, [1] as Array[int], "who runs away under her is hers")


# ---- the last act ---------------------------------------------------------------------------------------------------

func test_full_speed_with_a_swerve_always_gets_away() -> void:
	for count: int in [1, 2, 3, 4]:
		for apart: float in [0.8, 2.0, 4.0]:
			var ride: Ride = _play(_ride(_team(count, _wise, apart), 1.0 if count % 2 == 0 else -1.0))
			assert_eq(ride.downs, 0, "%d riders %.1f m apart" % [count, apart])
			assert_eq(ride.taken.size(), 0, "%d riders %.1f m apart" % [count, apart])
			var beats: Array[FieldHunt.Beat] = FieldHunt.SOLO_BEATS if count == 1 else FieldHunt.BEATS
			assert_eq(ride.heard.count(FieldHunt.Kind.MARK), beats.size() - beats.count(FieldHunt.Beat.SURGE))
			assert_between(ride.nearest_in_chase, FieldHunt.SURGE_TO, 22.0, "%d riders: near, not on them" % count)


func test_one_hit_costs_the_lead_and_two_are_death() -> void:
	var bots: Array[Bot] = _team(1, _wise)
	bots[0].swerves = false
	var ride: Ride = _play(_ride(bots))
	assert_eq(ride.downs, 2)
	assert_eq(ride.taken, [1] as Array[int])
	assert_eq(ride.taken_in[0], FieldHunt.Act.CHASE)
	# With only the first one hit they still get through.
	bots = _team(1, _wise)
	bots[0].swerves = false
	ride = _play(_ride(bots), func(now: Ride) -> bool:
		if now.downs == 1:
			now.bots[0].swerves = true
		return false)
	assert_eq(ride.downs, 1)
	assert_eq(ride.taken.size(), 0)
	assert_lt(ride.nearest_in_chase, 12.0, "but she has come nearer")


func test_who_dawdles_or_stops_in_the_chase_is_hers() -> void:
	for pace: float in [0.0, 3.0, 4.6]:
		var how: Callable = func(ride: Ride, bot: Bot) -> float:
			return pace if ride.hunt.act == FieldHunt.Act.CHASE else _wise(ride, bot)
		var ride: Ride = _play(_ride(_team(1, how)))
		assert_eq(ride.taken.size(), 1, "at %.1f m/s" % pace)
		assert_has(ride.heard, FieldHunt.Kind.NEAR, "after a warning")


# ---- a death and the retry ------------------------------------------------------------------------------------------

func test_the_second_time_the_silence_is_short() -> void:
	var ride: Ride = _play(_ride(_team(1, _wise), 1.0, true), func(now: Ride) -> bool: return now.heard.has(FieldHunt.Kind.CRACK))
	assert_almost_eq(ride.time, FieldHunt.SILENT_AGAIN, 0.1)


## After one is dead the others are hunted on; those who lie under her still have to be quiet.
func test_the_others_go_on_after_a_death() -> void:
	var how: Callable = func(ride: Ride, bot: Bot) -> float:
		if ride.hunt.act == FieldHunt.Act.OVER and bot.peer == 1 and ride.hunt.clock > 3.5:
			return 3.0
		if ride.hunt.act == FieldHunt.Act.OVER and bot.peer == 2 and ride.taken.size() == 1 and ride.hunt.clock > FieldHunt.GRACE + 1.0:
			return 3.0
		return _wise(ride, bot)
	var ride: Ride = _play(_ride(_team(4, how)))
	assert_eq(ride.taken, [1, 2] as Array[int], "one after the other")
	assert_gte(ride.first(), RIDE, "the two who kept still ride on")


## A retry of the last act: the lull again, short, and she.
func test_the_last_act_can_begin_again_by_itself() -> void:
	var bots: Array[Bot] = _team(2, _wise)
	for bot: Bot in bots:
		bot.at.x += 236.0
	var ride: Ride = _ride(bots)
	ride.hunt.begin_in_the_lull()
	_play(ride)
	assert_eq(ride.acts, [FieldHunt.Act.LULL, FieldHunt.Act.BEEP, FieldHunt.Act.CHASE] as Array[FieldHunt.Act])
	assert_eq(ride.taken.size(), 0)
	assert_lt(ride.act_at[FieldHunt.Act.CHASE], 12.0)


## Somebody stands still in the middle of the lull for ever: it ends all the same.
func test_the_lull_does_not_last_for_ever() -> void:
	var how: Callable = func(ride: Ride, bot: Bot) -> float:
		return 0.0 if ride.hunt.act == FieldHunt.Act.LULL and ride.hunt.may_end else _wise(ride, bot)
	var ride: Ride = _play(_ride(_team(1, how)), func(now: Ride) -> bool: return now.hunt.act == FieldHunt.Act.CHASE)
	assert_eq(ride.hunt.act, FieldHunt.Act.CHASE)
	assert_lt(ride.time - ride.crossed_at, FieldHunt.LULL_LIMIT + 3.0)


# ---- nobody dies without being told and without the time to obey -----------------------------------------------------

## A friend is taken under her, and the kill takes nine seconds. Whoever rides away meanwhile, quietly or as fast as they
## can, has got away: she has nobody under her any more, and the whistle comes.
func test_who_rides_off_while_she_has_a_friend_has_got_away() -> void:
	for count: int in [2, 4]:
		for pace: float in [2.7, FieldHunt.FULL]:
			var how: Callable = func(ride: Ride, bot: Bot) -> float:
				if bot.peer == 1 and ride.hunt.act == FieldHunt.Act.OVER and ride.hunt.clock > 4.0:
					return 1.6
				if not ride.taken.is_empty() and ride.hunt.act != FieldHunt.Act.CHASE:
					return pace
				return _wise(ride, bot)
			var ride: Ride = _ride(_team(count, how))
			ride.kill_for = 9.0
			_play(ride)
			assert_eq(ride.taken, [1] as Array[int], "%d riders at %.1f m/s" % [count, pace])
			assert_has(ride.acts, FieldHunt.Act.WHISTLE)
			assert_gte(ride.first(), RIDE)


## Whoever is still under her when she is done is told again, stopped, and has the whole grace again.
func test_who_is_still_under_her_after_a_kill_is_told_again() -> void:
	for obeys: bool in [true, false]:
		var how: Callable = func(ride: Ride, bot: Bot) -> float:
			if bot.peer == 1 and ride.hunt.act == FieldHunt.Act.OVER and ride.hunt.clock > 4.0:
				return 1.6
			if bot.peer == 2 and ride.taken == ([1] as Array[int]) and ride.hunt.act == FieldHunt.Act.OVER:
				# Sets out at the end of the kill, and stops two seconds after the line.
				if ride.held > 0.0:
					return 2.7 if ride.held < 2.0 else 0.0
				return 0.0 if obeys and ride.time - ride.last_said(FieldHunt.Line.LIGHTS) > 2.0 else 2.7
			return _wise(ride, bot)
		var ride: Ride = _ride(_team(3, how))
		ride.kill_for = 9.0
		var dead_at: Array[float] = []
		_play(ride, func(now: Ride) -> bool:
			if dead_at.size() < now.taken.size():
				dead_at.append(now.time)
			return now.hunt.act == FieldHunt.Act.GOES)
		assert_eq(ride.taken, ([1] if obeys else [1, 2]) as Array[int])
		var again: float = ride.last_said(FieldHunt.Line.LIGHTS)
		assert_between(again - dead_at[0], 9.0, 9.5, "said again as soon as the kill is over")
		assert_between(ride.halted[2] - again, 0.0, 0.6, "a claw stops the wheel")
		if not obeys:
			assert_gte(dead_at[1] - again, FieldHunt.GRACE)


## Six seconds after somebody and still far from them: she has not got them.
func test_she_takes_nobody_whom_she_has_not_reached() -> void:
	for runs_after: bool in [true, false]:
		var hunt: FieldHunt = FieldHunt.new(1.0)
		hunt._enter(FieldHunt.Act.TAKE)
		hunt._target = 1
		hunt._runs_after = runs_after
		var seen: Array[int] = [0]
		for step: int in int((FieldHunt.TAKE_LIMIT + 0.5) / STEP):
			if hunt.act == FieldHunt.Act.TAKE:
				hunt.step(STEP, Vector2(100.0, 0.0), [FieldHunt.Rider.new(1, Vector2(140.0, 0.0), 6.0)])
				seen[0] = maxi(seen[0], hunt.taken)
		assert_eq(seen[0], 0)
		assert_eq(hunt.act, FieldHunt.Act.WHISTLE if runs_after else FieldHunt.Act.LISTEN)


## Alone, at full speed, not knowing the rule. It is told with the first whisper and again after the stab; whoever obeys
## even slowly lives.
func test_one_alone_who_learns_the_rule_from_the_hint_lives() -> void:
	for lesson: FieldHunt.Line in [FieldHunt.Line.SLOW, FieldHunt.Line.HEARD]:
		for thinks_for: float in [1.0, 5.0]:
			var how: Callable = func(ride: Ride, bot: Bot) -> float:
				if ride.hunt.act in [FieldHunt.Act.LISTEN, FieldHunt.Act.WARNING, FieldHunt.Act.TAKE]:
					return 2.8 if ride.time - ride.last_said(lesson) > thinks_for else FieldHunt.FULL
				return _wise(ride, bot)
			var ride: Ride = _play(_ride(_team(1, how)))
			var what: String = "%s, obeyed after %.1f s" % [FieldHunt.Line.keys()[lesson], thinks_for]
			assert_eq(ride.taken.size(), 0, what)
			assert_gte(ride.first(), RIDE, what)
			assert_eq(ride.heard.has(FieldHunt.Kind.RAISE), lesson == FieldHunt.Line.HEARD, what + ": the stab is the second lesson")


## The last run never goes flat: from the first claw to the fence something happens at least every eight seconds.
func test_the_chase_has_no_empty_stretch() -> void:
	for count: int in [1, 2, 4]:
		var ride: Ride = _play(_ride(_team(count, _wise)))
		var times: Array[float] = ride.beats.duplicate()
		times.append(ride.time)
		var longest: float = 0.0
		for index: int in range(1, times.size()):
			longest = maxf(longest, times[index] - times[index - 1])
		gut.p("%d riders: beats %s, longest gap %.1f s" % [count, times, longest])
		assert_lte(longest, 8.0, "%d riders" % count)
		assert_eq(ride.taken.size(), 0)


## She has one of two in the chase, the other rides on for nine seconds: no claw comes down on them from sixty metres away,
## and what was due meanwhile does not come all at once.
func test_no_claw_reaches_farther_than_she_is() -> void:
	var how: Callable = func(ride: Ride, bot: Bot) -> float:
		return 0.0 if bot.peer == 2 and ride.hunt.act == FieldHunt.Act.CHASE and ride.first() > ride.hunt.burst_at + 20.0 else _wise(ride, bot)
	var ride: Ride = _ride(_team(2, how))
	ride.kill_for = 9.0
	var farthest: Array[float] = [0.0]
	_play(ride, func(now: Ride) -> bool:
		if now.held <= 0.0 and now.hunt.events.any(func(event: FieldHunt.Event) -> bool: return event.kind == FieldHunt.Kind.MARK):
			farthest[0] = maxf(farthest[0], now.first() - now.cow.x)
		return false)
	assert_eq(ride.taken, [2] as Array[int])
	assert_gte(ride.first(), RIDE)
	assert_lt(farthest[0], FieldHunt.CLAWS_REACH + 1.0)
	for index: int in range(1, ride.beats.size()):
		assert_gt(ride.beats[index] - ride.beats[index - 1], 3.0)


## Alone, only the first two claws are meant for one: what comes after them frightens and cannot kill.
func test_the_later_beats_do_not_kill_one_alone() -> void:
	var how: Callable = func(ride: Ride, bot: Bot) -> float: return _wise(ride, bot)
	var bots: Array[Bot] = _team(1, how)
	var ride: Ride = _play(_ride(bots), func(now: Ride) -> bool:
		now.bots[0].swerves = now.first() < now.hunt.burst_at + 100.0 or not is_finite(now.hunt.burst_at)
		return false)
	assert_eq(ride.downs, 0)
	assert_eq(ride.taken.size(), 0)
	assert_gte(ride.first(), RIDE)


## Sixty metres behind and as quiet as can be: she stands over the others already. They come under her, are stopped and
## told, and have their own grace from there.
func test_a_straggler_is_told_when_they_come_under_her() -> void:
	for behind: float in [50.0, 60.0, 70.0]:
		var how: Callable = func(ride: Ride, bot: Bot) -> float:
			if bot.peer == 2 and ride.hunt.act in [FieldHunt.Act.HUSH, FieldHunt.Act.RING, FieldHunt.Act.OVER]:
				# Knows nothing until it concerns them; then two seconds to understand.
				return 0.0 if ride.halted.has(2) and ride.time - ride.halted[2] > 2.0 else 2.7
			return 2.7 if bot.peer == 2 and ride.hunt.act == FieldHunt.Act.SILENCE else _wise(ride, bot)
		var bots: Array[Bot] = _team(2, how)
		bots[1].at.x = bots[0].at.x - behind
		var ride: Ride = _play(_ride(bots))
		assert_eq(ride.taken.size(), 0, "%.0f m behind" % behind)
		assert_has(ride.said, FieldHunt.Line.WAIT, "the first is told to wait, the last to hurry")
		assert_gte(ride.first(), RIDE)


## The hunt knows why it has taken somebody: the card says it.
func test_the_cause_of_a_death_is_known() -> void:
	var loud: Ride = _play(_ride(_team(1, _always_fast)))
	assert_eq(loud.hunt.cause, FieldHunt.Cause.HEARD)
	var bots: Array[Bot] = _team(1, _wise)
	bots[0].shines = func(ride: Ride, _bot: Bot) -> bool: return ride.hunt.act == FieldHunt.Act.OVER
	assert_eq(_play(_ride(bots)).hunt.cause, FieldHunt.Cause.LIGHT)
	var how: Callable = func(ride: Ride, bot: Bot) -> float: return 1.6 if ride.hunt.act == FieldHunt.Act.OVER else _wise(ride, bot)
	assert_eq(_play(_ride(_team(1, how))).hunt.cause, FieldHunt.Cause.MOVED)
	how = func(ride: Ride, bot: Bot) -> float: return 0.0 if ride.hunt.act == FieldHunt.Act.CHASE else _wise(ride, bot)
	assert_eq(_play(_ride(_team(1, how))).hunt.cause, FieldHunt.Cause.CHASED)


## She has gone, and they still stand there: somebody says that they should go, once; after that only the far whistle.
func test_who_stays_put_in_the_lull_is_told_to_ride_on() -> void:
	var how: Callable = func(ride: Ride, bot: Bot) -> float: return 0.0 if ride.hunt.act == FieldHunt.Act.LULL else _wise(ride, bot)
	var ride: Ride = _play(_ride(_team(1, how)), func(now: Ride) -> bool:
		return now.act_at.has(FieldHunt.Act.LULL) and now.time - now.act_at[FieldHunt.Act.LULL] > 60.0)
	assert_eq(ride.said.count(FieldHunt.Line.RIDE_ON), 1)
	assert_between(ride.last_said(FieldHunt.Line.RIDE_ON) - ride.act_at[FieldHunt.Act.LULL], 14.0, 17.0)
	assert_gt(ride.heard.count(FieldHunt.Kind.NOTE_AGAIN), 1, "the silence has an end")
	assert_does_not_have(_play(_ride(_team(2, _wise))).said, FieldHunt.Line.RIDE_ON, "not to whoever rides")
