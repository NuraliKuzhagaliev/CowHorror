class_name StarterPalm
extends ScareCard
## The second try of the starter: it coughs, and a palm hits the windscreen before the driver, flat, with all fingers. Then the lantern, and behind the glass his
## face. He looks at every one of them. He does not find the handle; he goes round the truck. The third try starts.

const ID: String = "starter_palm"
## Seconds after the cough: the palm; the lantern and the face; he goes on.
const HITS_AT: float = 0.55
const FACE_AT: float = 1.35
const GOES_AT: float = 3.1
const HEARD_AT: float = 9.0

var glass: FarmerAtGlass

var _has_hit: bool = false
var _is_there: bool = false


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.MEDIUM
	way = ScareRhythm.Way.NONE
	sort = &"glass"
	longest = 6.0


func is_ready(_run: ScareRun) -> bool:
	return false


func begin(run: ScareRun) -> void:
	_has_hit = false
	_is_there = false
	run.kit.hush(0.1, 5.0, 3.0)


func tick(run: ScareRun, _delta: float) -> bool:
	var victim: Player = run.victim()
	if victim == null or not glass.is_on():
		return true
	if not _has_hit and run.clock >= HITS_AT:
		_has_hit = true
		_hit(run)
	glass.look_at_them(victim.view_transform().origin)
	if not _is_there and run.clock >= FACE_AT:
		_is_there = true
		glass.show_step(FarmerAtGlass.Step.FACE)
		FarmScareSounds.hit(run.kit, "he_is_there", _face(), 0.0, 18.0)
	if _is_there:
		_light(run)
	return run.clock >= GOES_AT


func _face() -> Vector3:
	return glass.farmer.to_global(glass.farmer.rig().face())


func _hit(run: ScareRun) -> void:
	glass.show_step(FarmerAtGlass.Step.PALM)
	var at: Vector3 = glass.truck.to_global(FarmerAtGlass.PALM_ON)
	FarmScareSounds.hit(run.kit, "palm_on_glass", Vector3.INF if run.is_mine() else at, 0.0, 30.0)
	if run.is_mine():
		run.kit.hide_screen(FACE_AT)
		run.kit.tear()
	var own: Player = run.kit.own()
	if own != null and own.global_position.distance_to(at) < HEARD_AT:
		run.kit.jolt(0.45 if run.is_mine() else 0.3)
	if run.level.multiplayer.is_server() and StressDirector.current != null:
		StressDirector.current.add_stress(run.victim_id, 10.0)


func _light(run: ScareRun) -> void:
	if run.kit.eye() == null:
		return
	var from: Vector3 = run.kit.eye().global_position
	if from.distance_to(_face()) < HEARD_AT:
		run.kit.light_face(_face(), from, 0.8, DenLurk.FLAME_COLOUR.lerp(Color.WHITE, 0.3))


func end(run: ScareRun) -> void:
	run.kit.dark()
	if _is_there and glass.is_on():
		glass.show_step(FarmerAtGlass.Step.ROUND)
	elif glass.is_on():
		glass.show_step(FarmerAtGlass.Step.OFF)
