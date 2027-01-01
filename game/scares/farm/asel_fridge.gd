class_name AselFridge
extends ScareCard
## The first time anybody sees Asel. The door of the fridge falls shut, and behind it, on the kitchen counter, a woman crouches with her face
## before his eyes. She is more afraid than he is: a scream that becomes a moo, and she is gone over the counter, along the wall and
## down into the cellar, where she is heard to run into a bowl. Her wet hand stays on the door. Whoever leaves the fridge open has her
## before him when he turns away. Nobody is touched.

const ID: String = "asel_fridge"
const FURNITURE: String = "house_fridge"
## On the counter, in the corner that the open door hides.
const CORNER: Vector3 = Vector3(64.5, 1.45, -47.52)
## The door is this far shut when she comes out from behind it (seconds after it was set going), or he has just turned.
const SHOWN_AFTER: float = 0.5
const TURNED_AFTER: float = 0.12
const LUNGE: float = 0.09
const HOLDS: float = 0.62
const FLEES_AT: float = 7.2
## She is heard to run into a bowl in the cellar, so long after she has gone down; the picture is quiet again at the end.
const BOWL_BELOW: Vector3 = Vector3(63.05, -1.7, -43.3)
const BOWL_AFTER: float = 0.2
const TAIL: float = 1.6
## Her face in the clip `asel_rear` (her own space), and how far under his eyes it comes to rest.
const FACE_REARED: Vector3 = Vector3(0.0, 1.37, -0.25)
const UNDER_EYES: float = 0.07
const NEAREST: float = 0.3
## Her face is a little bigger than the kit's measure: she is that near.
const CLOSER: float = 0.76
## His eyes follow her as she goes (how fast, 1/s), and the look is his own again after so long.
const EYES_FOLLOW: float = 7.0
const EYES_FOR: float = 1.45
const FROM: float = 0.95
## Her way: the counter, the wall over the stove, a leap, the hatch.
const WAY: Array[Vector3] = [
	Vector3(63.7, 1.5, -47.45), Vector3(62.95, 2.05, -47.8), Vector3(62.1, 2.3, -47.8), Vector3(61.75, 0.66, -46.0), Vector3(61.95, 0.45, -45.0), Vector3(62.4, -1.5, -44.6),
]
const ON_THE_WALL: Array[int] = [1, 2]
## From before somebody who has turned away she goes straight over the floor.
const SHORT_FROM: int = 3
## What friends in the same room see and hear of it.
const NEAR_BY: float = 9.0

var asel: Asel
var furniture: Openables
var print_on: MeshInstance3D

var _is_shown: bool = false
var _is_gone: bool = false
var _has_fallen: bool = false
var _starts: float = 0.0
var _toward: Vector3 = Vector3.FORWARD
var _eyes_on: Vector3


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.BIG
	way = ScareRhythm.Way.LEFT
	sort = &"face"
	longest = 8.0


## The deck never draws it: somebody has to shut that door (`FarmsteadScares`).
func is_ready(_run: ScareRun) -> bool:
	return false


## From behind the door, or right before whoever has turned away from it: where her face comes from, and which way she looks.
func pick_place(run: ScareRun) -> Transform3D:
	var victim: Player = run.victim()
	if victim == null:
		return Transform3D(Basis.IDENTITY, CORNER)
	var eyes: Transform3D = victim.view_transform()
	var to: Vector3 = (CORNER - eyes.origin) * Vector3(1.0, 0.0, 1.0)
	if is_open():
		to = -eyes.basis.z * Vector3(1.0, 0.0, 1.0)
	return Transform3D(Basis.looking_at(-to.normalized()), eyes.origin + to.normalized() * FROM)


func is_open() -> bool:
	return furniture.parts_of(FURNITURE).any(func(part: Openables.Part) -> bool: return part.state == Openables.State.OPEN)


func begin(run: ScareRun) -> void:
	_is_shown = false
	_is_gone = false
	_has_fallen = false
	_starts = TURNED_AFTER if is_open() else SHOWN_AFTER
	_toward = run.place.basis.z
	run.kit.hush(0.25, 3.0, 5.0)


func tick(run: ScareRun, delta: float) -> bool:
	var since: float = run.clock - _starts
	var victim: Player = run.victim()
	if since < 0.0 or victim == null:
		return false
	if not _is_shown:
		_is_shown = true
		_show(run, victim)
	if since < HOLDS:
		_hold(run, victim, since)
		return false
	if not _is_gone:
		_is_gone = true
		_flee(run)
	if asel.is_running:
		_eyes_on = _eyes_on.lerp(asel.global_position + Vector3.UP * 0.25, 1.0 - exp(-EYES_FOLLOW * delta))
		run.kit.keep_eyes_on(_eyes_on)
	if not _has_fallen and not asel.is_running and since > HOLDS + 0.5:
		_has_fallen = true
		_starts += since - HOLDS
		asel.vanish()
		run.level.get_tree().create_timer(BOWL_AFTER, false).timeout.connect(FarmScareSounds.hit.bind(run.kit, "bowl_falls", BOWL_BELOW, 6.0, 15.0))
		return false
	return _has_fallen and since > HOLDS + TAIL


func _show(run: ScareRun, victim: Player) -> void:
	asel.appear(Transform3D(run.place.basis, run.place.origin - run.place.basis * FACE_REARED), &"asel_rear", 0.03)
	asel.face.scream(1.0)
	_hold(run, victim, 0.0)
	var here: Vector3 = run.kit.eye().global_position if run.kit.eye() != null else Vector3.INF
	if run.is_mine():
		FarmScareSounds.hit(run.kit, "asel_scream")
		run.kit.hide_screen(1.9)
		run.kit.tear()
		run.kit.jolt(0.55)
		run.kit.seize(ID, asel.face_point(), EYES_FOR)
	else:
		FarmScareSounds.hit(run.kit, "asel_scream", asel.face_point(), 2.0, 60.0)
		if here.distance_to(asel.global_position) < NEAR_BY:
			run.kit.jolt(0.2)
	if run.level.multiplayer.is_server() and StressDirector.current != null:
		StressDirector.current.add_stress(run.victim_id, 14.0)


## Out of the corner in a jerk, then still nearer, a finger's width at a time.
func _hold(run: ScareRun, victim: Player, since: float) -> void:
	var eyes: Vector3 = victim.view_transform().origin
	var near: float = maxf(run.kit.face_distance(Asel.FACE_HIGH) * CLOSER, NEAREST)
	var out: float = lerpf(FROM, near + 0.07, 1.0 - pow(1.0 - clampf(since / LUNGE, 0.0, 1.0), 2.0)) - 0.07 * smoothstep(LUNGE, HOLDS, since)
	var goal: Vector3 = eyes - _toward * -out + Vector3.DOWN * UNDER_EYES
	var frame: Basis = Basis.looking_at(-_toward)
	asel.global_transform = Transform3D(frame, goal - frame * FACE_REARED)
	run.kit.light_face(asel.face_point(), eyes)
	_eyes_on = asel.face_point()
	run.kit.keep_eyes_on(_eyes_on)


func _flee(run: ScareRun) -> void:
	run.kit.dark()
	asel.face.put(ScareFace.MOUTH, 0.35)
	asel.run(way_out(_starts == TURNED_AFTER), FLEES_AT)
	FarmScareSounds.hit(run.kit, "asel_moo", asel.global_position, 0.0, 40.0)
	if run.is_mine():
		run.kit.aftermath(5.0)
	leave_print()


static func way_out(is_short: bool = false) -> Array[Transform3D]:
	var points: Array[Transform3D] = []
	for index: int in range(SHORT_FROM if is_short else 0, WAY.size()):
		points.append(Asel.on(WAY[index], Vector3.BACK if ON_THE_WALL.has(index) else Vector3.UP))
	return points


func end(run: ScareRun) -> void:
	if not _has_fallen:
		asel.vanish()
	asel.face.rest()
	run.kit.dark()
	leave_print()


func leaves_something() -> bool:
	return true


func settle(_run: ScareRun) -> void:
	leave_print()


## Her hand on the door, wet, beside the handle.
func leave_print() -> void:
	if is_instance_valid(print_on):
		return
	var door: Openables.Part = furniture.parts_of(FURNITURE)[0]
	var leaf: AABB = door.node.mesh.get_aabb()
	var at: Vector3 = Vector3(leaf.get_center().x, leaf.position.y + leaf.size.y * 0.72, leaf.end.z + 0.004)
	print_on = WetPalm.on(door.node, Transform3D(Basis(Vector3.BACK, 0.3) * Basis(Vector3.RIGHT, PI / 2.0), at), true)
