extends GutTest
## The feel of the tag in numbers: riders made of arithmetic against `TagRider`, with the speeds and the breath of the game.

const STEP: float = 1.0 / 60.0
const PACE: float = RiversideStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
const DRAIN: float = 14.0
const BACK: float = 20.0
const REACH: float = MugGame.REACH

## A player: how they move across, and how long until they press when they could.
class Rider:
	var at: Vector3 = Vector3(0.0, 0.0, PACE)
	var breath: float = 100.0
	var spent: bool = false
	var rest: float = 0.0
	var turns: float = 2.0

	func ride(dash: bool, side: float, delta: float) -> void:
		var dashes: bool = dash and not spent
		if dashes:
			breath -= DRAIN * delta
			rest = 1.2
			spent = breath <= 0.0
		else:
			rest -= delta
			if rest <= 0.0:
				breath = minf(breath + BACK * delta, 100.0)
			if breath >= 35.0:
				spent = false
		at.z = move_toward(at.z, BikeDash.SPEED if dashes else PACE, (BikeDash.ACCELERATION if dashes else 3.0) * delta)
		at.y = move_toward(at.y, side, turns * delta)
		at.x += at.z * delta


func _arman(at: Vector3, tag: TagRider) -> Vector3:
	return Vector3(at.x + tag.speed * STEP, move_toward(at.y, tag.side, tag.side_speed * STEP), tag.speed)


## Seconds until this player has him; `answers` is how long after they could they press, `wastes` seconds between two dashes.
func _catch(answers: float, turns: float, wastes: float) -> float:
	var tag: TagRider = TagRider.new()
	tag.reset(PACE)
	var me: Rider = Rider.new()
	me.turns = turns
	var his: Vector3 = Vector3(TagRider.TEASES_AT, 0.0, PACE)
	var near_for: float = 0.0
	var clock: float = 0.0
	var idle: float = 0.0
	while clock < 60.0:
		clock += STEP
		idle = maxf(idle - STEP, 0.0)
		if me.spent:
			idle = wastes
		me.ride(idle <= 0.0, his.y + (-1.0 if his.y > 0.0 else 1.0), STEP)
		tag.flee(his, me.at, STEP)
		his = _arman(his, tag)
		near_for = near_for + STEP if Vector2(his.x - me.at.x, his.y - me.at.y).length() <= REACH else 0.0
		if near_for >= answers:
			return clock
	return INF


## Seconds until he has a player who flees like this; INF: not in 20 s.
func _caught(flees: bool, weaves: bool, from: float) -> float:
	var tag: TagRider = TagRider.new()
	tag.reset(PACE)
	var me: Rider = Rider.new()
	var his: Vector3 = Vector3(-from, 0.0, PACE)
	var clock: float = 0.0
	while clock < 20.0:
		clock += STEP
		var gap: float = me.at.x - his.x
		var side: float = 0.0 if not weaves or gap > 4.0 else (-1.2 if his.y > 0.0 else 1.2)
		me.ride(flees and gap < 7.0, side, STEP)
		var has: bool = tag.hunt(his, me.at, STEP)
		his = _arman(his, tag)
		if has:
			return clock
	return INF


func test_good_riding_catches_him_in_eight_to_twenty_seconds() -> void:
	var all: Array[float] = []
	for answers: float in [0.2, 0.35, 0.5]:
		for turns: float in [1.5, 2.2]:
			for wastes: float in [0.0, 1.5]:
				all.append(_catch(answers, turns, wastes))
	all.sort()
	gut.p("caught after %s" % str(all.map(func(seconds: float) -> String: return "%.1f" % seconds)))
	assert_between(all[all.size() / 2], 8.0, 20.0)
	assert_gt(all[0], 5.0, "never at once")
	assert_lt(all[-1], 25.0, "never hopeless")


func test_whoever_only_rides_on_does_not_catch_him() -> void:
	var tag: TagRider = TagRider.new()
	tag.reset(PACE)
	var his: Vector3 = Vector3(1.0, 0.0, PACE)
	var me: Vector3 = Vector3(0.0, 0.0, PACE)
	for tick: int in 900:
		me.x += PACE * STEP
		tag.flee(his, me, STEP)
		his = _arman(his, tag)
	assert_between(his.x - me.x, 2.5, 6.0, "he teases, near enough")


func test_whoever_rides_on_is_soon_caught_and_whoever_flees_has_a_chance() -> void:
	assert_between(_caught(false, false, 6.0), 1.0, 7.0)
	var got: Array[String] = []
	var escapes: int = 0
	var tries: int = 0
	for weaves: bool in [false, true]:
		for from: float in [3.0, 5.0, 7.0, 9.0]:
			var seconds: float = _caught(true, weaves, from)
			got.append("%s%.0f:%.1f" % ["w" if weaves else "s", from, seconds])
			tries += 1
			# He gives up after so long.
			escapes += 1 if seconds > MugGame.HUNTS_AT_MOST else 0
	gut.p("fleeing: %s" % str(got))
	assert_between(float(escapes) / tries, 0.25, 0.8)


func test_he_holds_still_for_whoever_does_not_play() -> void:
	var tag: TagRider = TagRider.new()
	tag.reset(PACE)
	var his: Vector3 = Vector3(5.0, 0.0, PACE)
	var me: Vector3 = Vector3(0.0, 0.0, PACE)
	for tick: int in 240:
		me.x += PACE * STEP
		tag.offer(his, me, STEP)
		his = _arman(his, tag)
	assert_lt(Vector2(his.x - me.x, his.y - me.y).length(), REACH - 0.2, "one press away")
	assert_gt(absf(his.y - me.y), 0.8, "not through them")


func test_his_burst_after_the_trick_gets_anybody() -> void:
	var tag: TagRider = TagRider.new()
	tag.reset(PACE)
	var his: Vector3 = Vector3(-6.0, 0.0, PACE)
	var me: Rider = Rider.new()
	var clock: float = 0.0
	while clock < 10.0:
		clock += STEP
		me.ride(true, 0.0, STEP)
		if tag.hunt(his, me.at, STEP, true):
			break
		his = _arman(his, tag)
	assert_lt(clock, 6.0)
