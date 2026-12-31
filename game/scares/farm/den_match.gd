class_name DenMatch
extends ScareCard
## The key is in his den, and it is dark in there. Somebody takes it, and in the corner a match is struck: he has been sitting there all the time. A face
## painted like a clown's, lit from below; the mouth stays shut. He looks at them. Then the lantern, and he gets up, all three metres of him under
## a low ceiling. The way out is free, and he does not go after them yet: he counts (`DenLurk`).

const ID: String = "den_match"
## Seconds: the flame, his face; he gets up; he begins to count.
const FLAME_AT: float = 0.22
const RISES_AT: float = 1.45
const COUNTS_AT: float = DenLurk.HOLDS_FLAME
const EYES_FOR: float = 1.1
const NEAR_BY: float = 9.0

var lurk: DenLurk

var _burns: bool = false
var _is_up: bool = false


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.BIG
	way = ScareRhythm.Way.NONE
	sort = &"face"
	longest = 6.0


func is_ready(_run: ScareRun) -> bool:
	return false


func begin(run: ScareRun) -> void:
	_burns = false
	_is_up = false
	run.kit.hush(0.05, 6.0, 4.0)
	FarmScareSounds.hit(run.kit, "match", lurk.seat() + Vector3.UP * 1.4, 0.0, 22.0)
	if run.is_mine():
		run.kit.hide_screen(COUNTS_AT)
		run.kit.seize(ID, _face(), EYES_FOR)


func _face() -> Vector3:
	return lurk.farmer.to_global(lurk.farmer.rig().face())


func tick(run: ScareRun, _delta: float) -> bool:
	var victim: Player = run.victim()
	if victim == null or not lurk.is_on():
		return true
	var eyes: Vector3 = victim.view_transform().origin
	lurk.look_at_them(eyes)
	run.kit.keep_eyes_on(_face())
	if not _burns and run.clock >= FLAME_AT:
		_burns = true
		lurk.show_step(DenLurk.Step.MATCH)
		lurk.look_at_them(eyes)
	if not _is_up and run.clock >= RISES_AT:
		_is_up = true
		_rise(run)
	if _burns:
		_light(run)
	if run.clock < COUNTS_AT:
		return false
	if run.level.multiplayer.is_server():
		lurk.count(run.victim_id)
	return true


## Hard and from below: by the flame, then by his lantern.
func _light(run: ScareRun) -> void:
	var face: Vector3 = _face()
	var from: Vector3 = run.kit.eye().global_position if run.kit.eye() != null else face + lurk.faces()
	if from.distance_to(face) < NEAR_BY:
		run.kit.light_face(face, from, 0.6 if not _is_up else 0.95, DenLurk.FLAME_COLOUR.lerp(Color.WHITE, 0.3))


func _rise(run: ScareRun) -> void:
	var victim: Player = run.victim()
	lurk.leap(victim.view_transform().origin)
	FarmScareSounds.hit(run.kit, "he_rises", Vector3.INF if run.is_mine() else _face(), 0.0, 40.0)
	if run.is_mine():
		run.kit.tear()
	var own: Player = run.kit.own()
	if own != null and own.global_position.distance_to(lurk.seat()) < NEAR_BY:
		run.kit.jolt(0.5 if run.is_mine() else 0.3)
	if run.level.multiplayer.is_server() and StressDirector.current != null:
		StressDirector.current.add_stress(run.victim_id, 14.0)


## Cut short (the victim has left, a checkpoint): the host says what becomes of him, and every peer hears it. With others about he counts all the same.
func end(run: ScareRun) -> void:
	run.kit.dark()
	if not run.level.is_inside_tree() or not run.level.multiplayer.is_server() or not lurk.is_on() or lurk.is_counting():
		return
	var others: Array[Player] = run.team().filter(func(player: Player) -> bool: return DenLurk.is_in_room(player.global_position))
	if others.is_empty():
		lurk.stop()
	else:
		lurk.count(others[0].get_multiplayer_authority())
