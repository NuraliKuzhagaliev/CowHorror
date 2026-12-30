class_name DogGrowl
extends ScareCard
## An oddity of the station: the stray that sleeps by the bowl lifts its head and growls. Not at the one who stands before
## it: past them, at the empty place beside them. Then it lays its head down again.

const ID: String = "dog_growl"
const NEAR: Vector2 = Vector2(1.2, 4.2)
## It looks so far beside them (metres), at the height of a face.
const BESIDE: float = 1.5
const HIGH: float = 1.55
const LIFTS: float = 0.7
const LOOKS: float = 5.2
const LAYS_DOWN: float = 0.9
const GROWLS_AT: PackedFloat32Array = [0.6, 3.0]
const REACH: float = 18.0

var _growled: int = 0


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.ODD
	delay = Vector2(0.0, 1.5)
	longest = 9.0


static func _dog(run: ScareRun) -> StrayDog:
	return run.level.get(&"dog") as StrayDog


func is_ready(run: ScareRun) -> bool:
	return pick_victim(run) != null


## Who stands before it, and has it before their eyes.
func pick_victim(run: ScareRun) -> Player:
	var dog: StrayDog = _dog(run)
	if dog == null or dog.state != StrayDog.State.SLEEPING or dog.is_being_fed():
		return null
	for player: Player in run.team():
		var off: float = player.global_position.distance_to(dog.global_position)
		if off > NEAR.x and off < NEAR.y and is_in_view([player], dog.global_position):
			return player
	return null


## The empty place: on the side where none of the others stands.
func pick_place(run: ScareRun) -> Transform3D:
	var victim: Player = run.victim()
	var dog: StrayDog = _dog(run)
	if victim == null or dog == null:
		return Transform3D.IDENTITY
	var way: Vector3 = ((victim.global_position - dog.global_position) * Vector3(1.0, 0.0, 1.0)).normalized()
	var aside: Vector3 = way.cross(Vector3.UP) * BESIDE
	var places: Array[Vector3] = [victim.global_position + aside, victim.global_position - aside]
	places.sort_custom(func(a: Vector3, b: Vector3) -> bool: return _room(run, a) > _room(run, b))
	return Transform3D(Basis.IDENTITY, places[0] + Vector3.UP * HIGH)


static func _room(run: ScareRun, at: Vector3) -> float:
	var least: float = 100.0
	for player: Player in run.team():
		if player != run.victim():
			least = minf(least, player.global_position.distance_to(at))
	return least


func begin(_run: ScareRun) -> void:
	_growled = 0


func tick(run: ScareRun, _delta: float) -> bool:
	var dog: StrayDog = _dog(run)
	if dog == null or dog.state != StrayDog.State.SLEEPING or dog.is_being_fed():
		return true
	var lifted: float = smoothstep(0.0, LIFTS, run.clock) * (1.0 - smoothstep(LOOKS, LOOKS + LAYS_DOWN, run.clock))
	dog.lift_head(maxf(lifted, 0.001), run.place.origin)
	if _growled < GROWLS_AT.size() and run.clock >= GROWLS_AT[_growled]:
		_growled += 1
		run.kit.hit("dog_growl", dog.global_position + Vector3.UP * 0.3, 0.0, REACH)
	return run.clock >= LOOKS + LAYS_DOWN


func end(run: ScareRun) -> void:
	run.kit.cut_off("dog_growl")
	var dog: StrayDog = _dog(run)
	if dog != null and dog.state == StrayDog.State.SLEEPING and not dog.is_being_fed():
		dog.lift_head(0.0, run.place.origin)
