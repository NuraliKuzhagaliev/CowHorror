class_name CoatComesOff
extends ScareCard
## The third time by the coat upstairs. Whoever has gone by it hears it come off its hook: the farmer, his mouth open, both arms out. For a little over a
## second he only reaches; then he is after them, and it is the chase they know. The eyes are not turned for them: it is behind them.

const ID: String = "coat_comes_off"
## Seconds until he runs.
const RUNS_AT: float = 1.2
const NEAR_BY: float = 7.0

var hook: CoatHook

var _runs: bool = false


func _init() -> void:
	id = ID
	kind = ScareRhythm.Kind.MEDIUM
	way = ScareRhythm.Way.NONE
	sort = &"behind"
	longest = 3.0


func is_ready(_run: ScareRun) -> bool:
	return false


func begin(run: ScareRun) -> void:
	_runs = false
	hook.show_step(CoatHook.Step.REACHES)
	run.kit.hush(0.05, 4.0, 3.0)
	FarmScareSounds.hit(run.kit, "off_hook", hook.face_point(), 0.0, 30.0)
	var own: Player = run.kit.own()
	if own != null and own.global_position.distance_to(hook.global_position) < NEAR_BY:
		run.kit.jolt(0.4 if run.is_mine() else 0.25)
	if run.is_mine():
		run.kit.hide_screen(RUNS_AT)
	if run.level.multiplayer.is_server() and StressDirector.current != null:
		StressDirector.current.add_stress(run.victim_id, 10.0)


func tick(run: ScareRun, _delta: float) -> bool:
	if not hook.is_on():
		return true
	var victim: Player = run.victim()
	if victim != null:
		hook.reach_for(victim.view_transform().origin, run.clock)
	var eye: Camera3D = run.kit.eye()
	if eye != null and eye.global_position.distance_to(hook.likeness_face()) < NEAR_BY:
		run.kit.light_face(hook.likeness_face(), eye.global_position, 1.0, Color(1.0, 0.8, 0.6))
	if not _runs and run.clock >= RUNS_AT:
		_runs = true
		_let_go(run)
		return true
	return false


## He himself again, a step before the wall; the host sends him after them.
func _let_go(run: ScareRun) -> void:
	if run.is_mine():
		run.kit.tear()
	hook.show_step(CoatHook.Step.COAT)
	var victim: Player = run.victim()
	if not run.level.is_inside_tree() or not run.level.multiplayer.is_server():
		return
	hook.step_down()
	if hook.farmer.is_inside_tree() and victim != null and victim.carrier == null and not victim.hiding.is_hidden():
		hook.farmer.go_for(victim)


func end(run: ScareRun) -> void:
	run.kit.dark()
	if hook.is_on():
		_let_go(run)
