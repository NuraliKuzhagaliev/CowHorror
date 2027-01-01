class_name Ambush
extends ScareCard
## A scare that lies in wait at a place of its own (docs/SCARES.md, section 8): whoever comes sets it off, once for the whole party. The deck
## never draws it; `Ambushes` asks it on the host, ten times a second, whom it has. Refused, it goes on waiting.

const SHAKES: float = 0.55
const STRESS: float = 12.0
## No face is nearer to the eyes than this (metres).
const NEAREST: float = 0.27

## Who sends for it; set by `Ambushes`.
var post: Ambushes
## The sounds it will want, read ahead.
var sounds: PackedStringArray = []
## While it waits and somebody is this near to it, no door and no drawer moves by itself (metres).
var stills: float = 4.0


func _init() -> void:
	kind = ScareRhythm.Kind.MEDIUM
	uses_up = false


func is_ready(_run: ScareRun) -> bool:
	return false


## Every peer, when the level is built: what is there before anything happens.
func furnish(_level: Node3D) -> void:
	pass


## Every peer: the figures it has, for the warming up.
func figures() -> Array[Node3D]:
	return []


## Where it lies (world): nothing may hunt near it.
func lies_at() -> Vector3:
	return Vector3.INF


## Host: who has come, or null. `delta`: since the last time it was asked.
func whom(_team: Array[Player], _delta: float) -> Player:
	return null


## Host: it may not come now: whatever it had begun to count is forgotten.
func forget() -> void:
	pass


## Every peer, every frame before it has been.
func idle(_team: Array[Player], _delta: float) -> void:
	pass


## Every peer: the host has got it ready, or has thought better of it.
func get_ready(_at: Transform3D, _on: bool) -> void:
	pass


func leaves_something() -> bool:
	return true


## The level is being left in the middle of it: then nothing is put into it any more.
static func is_left(run: ScareRun) -> bool:
	return not run.kit.is_inside_tree()


## Every peer, every drawn frame while it plays, after the eyes have moved: what goes along with somebody who rides is put here, or it
## trails behind them by a tick.
func follow(_run: ScareRun) -> void:
	pass


## The hit, for the victim and for those who look on: one sound, the screen bare, the jolt; on the host the fear.
func strike(run: ScareRun, sound: String, at: Vector3, screen: float = 1.9) -> void:
	post.struck.emit(id)
	if run.is_mine():
		StruckSounds.hit(run.kit, sound)
		run.kit.hide_screen(screen)
		run.kit.tear()
		run.kit.jolt(SHAKES)
	else:
		StruckSounds.hit(run.kit, sound, at, 2.0, 60.0)
	if run.level.multiplayer.is_server() and StressDirector.current != null:
		StressDirector.current.add_stress(run.victim_id, STRESS)


## A face before the victim's eyes, as near as this machine's player can bear it, and lit. `aside`, `up`: of the middle of the view.
func hold_face(run: ScareRun, who: Struck, victim: Player, closer: float = 1.0, aside: float = 0.0, up: float = -0.03) -> void:
	var eyes: Transform3D = victim.view_transform()
	var near: float = maxf(run.kit.face_distance(Struck.FACE_HIGH) * closer, NEAREST)
	who.bring_face_to(eyes.origin - eyes.basis.z * near + eyes.basis.x * aside + eyes.basis.y * up)
	run.kit.light_face(who.face_point(), eyes.origin)
