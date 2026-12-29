class_name FarmerDay
extends RefCounted
## Host: his day on the farm, always the same round: wood at the block, a rest on the bed, the tally in the barn, a bucket
## into the trough of the cows that died long ago, a look at the truck. Whoever watches him for a few minutes knows where he goes next, and
## his own noise is their cover: over the blow of the axe he hears nothing. Once three parts are in he does not rest any
## more and comes back to the truck after every other job, and stands there in the dark. Everything that all peers need of
## it (places, beats, how long) is static; the show of it is `WorkShow`.

enum Job { NONE = -1, CHOP = 0, BED = 1, TALLY = 2, PEN = 3, TRUCK = 4, WINDED = 5 }

const ROUND: Array[Job] = [Job.CHOP, Job.BED, Job.TALLY, Job.PEN, Job.TRUCK]
const ROUND_LATE: Array[Job] = [Job.CHOP, Job.TRUCK, Job.TALLY, Job.PEN, Job.TRUCK]
const LATE_FROM: int = 3
## Where he stands for it, and the point he turns to (the artist's map).
const PLACES: Dictionary[Job, Vector3] = {
	Job.CHOP: Vector3(79.25, 0.0, -63.2), Job.BED: Vector3(63.3, 3.6, -43.7), Job.TALLY: Vector3(19.45, 0.0, -64.5),
	Job.PEN: Vector3(37.0, 0.0, -6.6), Job.TRUCK: Vector3(91.6, 0.0, -68.3),
}
const FACES: Dictionary[Job, Vector3] = {
	Job.CHOP: Vector3(80.6, 0.5, -63.2), Job.BED: Vector3(63.3, 4.9, -41.5), Job.TALLY: Vector3(19.45, 1.9, -63.57),
	Job.PEN: Vector3(35.0, 0.3, -6.7), Job.TRUCK: Vector3(92.6, 1.15, -69.1),
}
const SECONDS: Dictionary[Job, float] = {
	Job.CHOP: 23.0, Job.BED: 25.0, Job.TALLY: 11.0, Job.PEN: 14.0, Job.TRUCK: 12.0, Job.WINDED: 4.6,
}
## In the dark beside the truck he waits longer.
const LURKS: float = 20.0
## What is heard of a job: the first time (x), then every so many seconds (y), so often (z).
const BEATS: Dictionary[Job, Vector3] = {
	Job.CHOP: Vector3(2.2, 2.4, 9.0), Job.BED: Vector3(0.9, 11.5, 3.0), Job.TALLY: Vector3(2.0, 1.5, 5.0),
	Job.PEN: Vector3(2.0, 6.0, 2.0), Job.TRUCK: Vector3(3.0, 3.4, 2.0), Job.WINDED: Vector3(0.5, 9.0, 1.0),
}
## So long after a beat (and `EARLY` before it) his own noise is in his ears, and what is left then of everybody else's.
const LOUD_FOR: Dictionary[Job, float] = {Job.CHOP: 0.6, Job.BED: 1.2, Job.PEN: 4.0, Job.TRUCK: 0.6, Job.WINDED: 3.4}
const EARLY: float = 0.3
## Taking something up again he needs a moment before the next beat of it.
const TAKES_UP: float = 1.0
const OVER_A_BLOW: float = 0.2
const OVER_THE_REST: float = 0.4
const OVER_THE_TUNE: float = 0.6
## Somebody sits in a cage: this near to it he has nothing to do.
const CAGES_AT: Vector3 = Vector3(12.0, 0.0, -68.0)
const LEAVES_CAGES: float = 45.0
## After a job, so often, he walks past somebody first.
const STROLLS: float = 0.35

var is_on: bool = false
## How many parts are in the truck.
var parts: int = 0
var job: Job = Job.NONE
## He is at it (the clock of it is `WorkShow.clock`); before that he is on his way.
var is_at_it: bool = false
## First of all he walks to where `FarmsteadFarmer` sends him: away from a cage, past somebody.
var strolls: bool = false
## Rounds he has done since the day began.
var rounds: int = 0
## Seconds of the job that are done already: something made him let it lie, and he goes on from there.
var done_for: float = 0.0
var _step: int = 0
var _seconds: float = 0.0
var _rest: float = 0.0


# ---- the same for everybody ------------------------------------------------------------------------------------------

static func round_for(parts_in: int) -> Array[Job]:
	return ROUND_LATE if parts_in >= LATE_FROM else ROUND


static func is_open(which: Job, is_caged: bool) -> bool:
	return not is_caged or not PLACES.has(which) or PLACES[which].distance_to(CAGES_AT) >= LEAVES_CAGES


## Seconds from the last beat of a job, INF before the first one; below 0: so long until the next, when it is nearer
## than `EARLY`.
static func since_beat(which: Job, clock: float) -> float:
	if not BEATS.has(which):
		return INF
	var beats: Vector3 = BEATS[which]
	var at: float = (clock - beats.x) / beats.y
	var next: float = maxf(floorf(at) + 1.0, 0.0)
	if next < beats.z and (next - at) * beats.y <= EARLY:
		return (at - next) * beats.y
	if at < 0.0:
		return INF
	return clock - (beats.x + minf(floorf(at), beats.z - 1.0) * beats.y)


## How many beats have been heard by then.
static func beats_by(which: Job, clock: float) -> int:
	if not BEATS.has(which) or clock < BEATS[which].x:
		return 0
	return mini(int((clock - BEATS[which].x) / BEATS[which].y) + 1, int(BEATS[which].z))


## What is left of a noise somebody else makes now (a share of how far it carries).
static func cover(which: Job, clock: float, is_whistling: bool = false) -> float:
	var left: float = OVER_THE_TUNE if is_whistling else 1.0
	if LOUD_FOR.has(which) and since_beat(which, clock) <= LOUD_FOR[which]:
		left = minf(left, OVER_A_BLOW if which == Job.CHOP else OVER_THE_REST)
	return left


## From three parts on he does not touch the truck and has turned his lantern down.
static func lurks(which: Job, parts_in: int) -> bool:
	return which == Job.TRUCK and parts_in >= LATE_FROM


static func seconds_of(which: Job, parts_in: int) -> float:
	return LURKS if lurks(which, parts_in) else SECONDS.get(which, 0.0)


## Where he goes on with a job he left at `clock`: no beat is heard twice and none right away.
static func resumes_at(which: Job, clock: float) -> float:
	var done: int = beats_by(which, clock)
	if not BEATS.has(which) or done >= int(BEATS[which].z):
		return clock
	return maxf(minf(clock, BEATS[which].x + done * BEATS[which].y - TAKES_UP), 0.0)


# ---- the host's ------------------------------------------------------------------------------------------------------

func begin() -> void:
	is_on = true
	job = Job.NONE
	is_at_it = false
	done_for = 0.0
	strolls = false
	rounds = 0
	_step = -1


func stop() -> void:
	is_on = false
	job = Job.NONE
	is_at_it = false
	strolls = false


## What comes next. Something is always left: only the tally is near the cages.
func go_on(is_caged: bool) -> void:
	var all: Array[Job] = round_for(parts)
	is_at_it = false
	done_for = 0.0
	for tries: int in all.size():
		_step += 1
		if _step >= all.size():
			_step = 0
			rounds += 1
		if is_open(all[_step], is_caged):
			break
	job = all[_step]
	_seconds = seconds_of(job, parts)


## He is out of breath where he stands; then he goes home and sits for so long, and his round goes on from there.
func give_up(rests_for: float) -> void:
	job = Job.WINDED
	is_at_it = false
	done_for = 0.0
	strolls = false
	_seconds = SECONDS[Job.WINDED]
	_rest = rests_for


func go_home() -> void:
	job = Job.BED
	is_at_it = false
	done_for = 0.0
	_step = ROUND.find(Job.BED)
	_seconds = _rest


func seconds() -> float:
	return _seconds


## Something came between after so many seconds of it: he will go on with it, or whoever stands about in the dark would keep
## him at the first blow for ever. Out of breath he is only once.
func leave_it(clock: float = 0.0) -> void:
	if is_at_it:
		done_for = resumes_at(job, clock)
	is_at_it = false
	if job == Job.WINDED:
		go_home()
