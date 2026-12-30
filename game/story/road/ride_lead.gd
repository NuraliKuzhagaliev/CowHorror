class_name RideLead
extends RefCounted
## How a friend leads the team along a way, as pure arithmetic in metres along it (no nodes; RiversideStory uses it,
## any other story can). `pace()` gives his speed for this tick:
##  - everybody rides: he pulls ahead and keeps `gap` metres before the foremost, never far from the last one;
##  - the last one is far behind and does not come: he brakes and waits (`is_waiting`) until they are beside him, then
##    speeds up and leads again;
##  - somebody is ahead of him: he goes faster than a bike until he leads.
## `share()` is the other half: how much of their speed somebody far ahead of the whole company still has, so that the
## foremost eases down and stops. Both are smooth: no jump in speed, and waiting has a hysteresis.

## His top speed on the bike (m/s): more than any player's bike, so that he can always come to the front.
const BIKE_TOP: float = 8.5
const BIKE_GAP: float = 6.0
const ACCELERATION: float = 2.4
const BRAKING: float = 3.6
## He is at the most this far before the last one while both ride: more than FREE_AHEAD, or he could never come before a
## foremost who keeps their distance.
const REAR_REACH: float = 20.0
## He starts to wait for somebody this far behind who hardly comes nearer, or this far behind at any pace; he rides on
## when the last one is this near.
const WAIT_FROM: float = 12.0
const LOST_FROM: float = 26.0
const GO_AT: float = 8.0
## Slower than this (m/s along the way) somebody does not ride with him.
const RIDES_FROM: float = 1.2
## He is the first to move: before a company that hesitates he goes on this fast until he waits for them (m/s).
const LEAD_ON: float = 2.5
## How strongly a gap that is too short or too long changes his speed (1/s).
const PULL: float = 0.7
## At the end of the way he does not crawl slower than this, else he would never quite arrive.
const ARRIVE_SPEED: float = 1.5
## This far before the last of the company one is slowed down, and this far one stands (metres of the way).
const FREE_AHEAD: float = 12.0
const STOP_AHEAD: float = 30.0
## The speed of the first and the last is measured over about this long (s); a longer step in one tick than JUMP metres
## is a placement, not a ride.
const SMOOTH_SECONDS: float = 0.5
const JUMP: float = 3.0

var top: float
var gap: float
var speed: float = 0.0
var is_waiting: bool = false

var _front: float = NAN
var _rear: float = NAN
var _front_rate: float = 0.0
var _rear_rate: float = 0.0


func _init(top_speed: float = BIKE_TOP, before_the_first: float = BIKE_GAP) -> void:
	top = top_speed
	gap = before_the_first


## A new way: nothing of the last one counts. `at_speed` is how fast he goes already.
func reset(at_speed: float = 0.0) -> void:
	speed = at_speed
	is_waiting = false
	_front = NAN
	_rear = NAN
	_front_rate = 0.0
	_rear_rate = 0.0


## His speed now. `his` is his progress along the way, `riders` that of everybody worth waiting for, `end` where he has to
## stop (the end of the way, or a place before it).
## `beside`: he rides level with somebody who is there (metres along the way), not before the foremost.
func pace(his: float, riders: Array[float], end: float, delta: float, beside: float = NAN) -> float:
	if riders.is_empty() or delta <= 0.0:
		return speed
	var front: float = riders.max() if is_nan(beside) else beside
	var rear: float = riders.min()
	_front_rate = _rate(_front_rate, _front, front, delta)
	_rear_rate = _rate(_rear_rate, _rear, rear, delta)
	_front = front
	_rear = rear
	_decide(his - rear)
	var wanted: float = 0.0 if is_waiting else _wanted(his, front, rear, end)
	speed = move_toward(speed, wanted, (ACCELERATION if wanted > speed else BRAKING) * delta)
	return speed


func _decide(behind: float) -> void:
	if is_waiting:
		is_waiting = behind > GO_AT
	else:
		is_waiting = behind > LOST_FROM or behind > WAIT_FROM and _rear_rate < RIDES_FROM


func _wanted(his: float, front: float, rear: float, end: float) -> float:
	var by_rear: float = _rear_rate + PULL * (rear + REAR_REACH - his)
	var by_front: float = maxf(_front_rate + PULL * (front + gap - his), minf(LEAD_ON, top))
	# The brake that brings him to a stand at the end.
	var by_end: float = maxf(sqrt(2.0 * BRAKING * 0.7 * maxf(end - his, 0.0)), ARRIVE_SPEED)
	if front + gap >= end:
		by_front = top
	return clampf(minf(by_end, minf(by_rear, by_front)), 0.0, top) if his < end else 0.0


static func _rate(old: float, was: float, now: float, delta: float) -> float:
	if is_nan(was) or absf(now - was) > JUMP:
		return old
	return lerpf(old, maxf((now - was) / delta, 0.0), 1.0 - exp(-delta / SMOOTH_SECONDS))


## How much (1 to 0) of their speed forward along the way somebody still has who is at `along`, with the last of the
## others (the friend among them) at `last`.
static func share(along: float, last: float) -> float:
	return 1.0 - smoothstep(FREE_AHEAD, STOP_AHEAD, along - last)


## The same with more room before anybody holds the foremost.
static func share_from(free: float, along: float, last: float) -> float:
	return share(along - free + FREE_AHEAD, last)


## Metres along a way; someone who has not reached its start counts from where they stand.
static func progress(way: PackedVector3Array, at: Vector3) -> float:
	var along: float = PathWalker.project(way, at)
	return along if along > 0.01 else -Vector2(at.x - way[0].x, at.z - way[0].z).length()


## Host, a few times a second: whoever is far ahead of the last of the others (the friend at `his` among them) loses
## their speed along `way`, in the saddle only: on foot, sideways and back everybody goes where they like.
## `free`: nobody is held who is no further ahead than this (metres).
static func hold_back_the_foremost(riders: Array[Player], way: PackedVector3Array, his: float, free: float = FREE_AHEAD) -> void:
	for player: Player in riders:
		var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), player.get_tree())
		if bike == null:
			continue
		var along: float = progress(way, player.global_position)
		var last: float = his
		for other: Player in riders:
			if other != player:
				last = minf(last, progress(way, other.global_position))
		var left: float = share_from(free, along, last)
		if left < 1.0:
			bike.hold_back(bike.max_speed * left, PathWalker.heading_at(way, along))
