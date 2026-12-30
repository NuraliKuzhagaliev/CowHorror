class_name CornLane
extends ScareCard
## An oddity of the corn, when she has gone: far beside the track the stalks part, and a lane comes straight at the last of them.
## A metre away it stops. Nothing comes out of it; the stalks stand up again. Something small that lives round the farm; her own
## steps it never has (docs/COW_VOICE.md), and nobody is hurt by it.

const ID: String = "corn_lane"
const SOUND: String = "corn_lane"
## It begins so far ahead of them and beside the track (metres), and comes for so long (seconds).
const AHEAD: float = 9.0
const ASIDE: float = 13.0
const COMES_FOR: float = 3.4
const STOPS_BEFORE: float = 1.2
const STANDS_UP: float = 2.4
const STEP: float = 1.4
const WIDE: float = 2.4

var _way: Array[Vector4] = []


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.ODD
	sort = &"in_the_corn"
	delay = Vector2(0.0, 0.6)
	longest = 8.0


## They have the tall corn round them, and she is out of the world: whatever is seen now is not she.
static func is_the_lull(run: ScareRun) -> bool:
	var ride: FieldRide = run.level.get_node_or_null(FieldRide.NODE_NAME) as FieldRide
	return ride != null and ride.is_on and ride.hunt != null and ride.hunt.is_quiet()


## The last of them who has stalks to both sides.
static func last_in_the_corn(run: ScareRun) -> Player:
	var ride: FieldRide = run.level.get_node_or_null(FieldRide.NODE_NAME) as FieldRide
	var last: Player = null
	for player: Player in run.team():
		var metre: float = ride.route.project(player.global_position).x
		if metre > FieldRide.LOW_FROM - 25.0 or metre < 0.0:
			continue
		if last == null or metre < ride.route.project(last.global_position).x:
			last = player
	return last


## A place beside the track, seen from this player (metres ahead, metres aside).
static func beside(run: ScareRun, ahead: float, aside: float) -> Vector3:
	var ride: FieldRide = run.level.get_node(FieldRide.NODE_NAME) as FieldRide
	return ride.ground(Vector2(ride.route.project(run.victim().global_position).x + ahead, aside))


func is_ready(run: ScareRun) -> bool:
	return is_the_lull(run) and last_in_the_corn(run) != null


func pick_victim(run: ScareRun) -> Player:
	return last_in_the_corn(run)


func pick_place(run: ScareRun) -> Transform3D:
	return Transform3D(Basis.IDENTITY, beside(run, AHEAD, ASIDE * (1.0 if randf() < 0.5 else -1.0)))


func begin(run: ScareRun) -> void:
	_way.clear()
	run.kit.hit(SOUND, run.place.origin, 0.0, 40.0)


func tick(run: ScareRun, delta: float) -> bool:
	var victim: Player = run.victim()
	if victim == null:
		return true
	if run.clock <= COMES_FOR:
		var from: Vector3 = run.place.origin
		var to: Vector3 = victim.global_position
		var short: Vector3 = to + (from - to).normalized() * STOPS_BEFORE
		var tip: Vector3 = from.lerp(short, pow(run.clock / COMES_FOR, 1.3))
		if _way.is_empty() or Vector2(_way[0].x - tip.x, _way[0].y - tip.z).length() >= STEP:
			_way.push_front(Vector4(tip.x, tip.z, 1.0, WIDE))
			_way.resize(mini(_way.size(), WindSway.WAKES))
	else:
		# It stops, and so does the sound of it.
		run.kit.cut_off(SOUND)
		for index: int in _way.size():
			_way[index].z = maxf(_way[index].z - delta / STANDS_UP, 0.0)
	WindSway.wake(_way)
	return run.clock >= COMES_FOR + STANDS_UP


func end(run: ScareRun) -> void:
	run.kit.cut_off(SOUND)
	_way.clear()
	WindSway.wake([])
