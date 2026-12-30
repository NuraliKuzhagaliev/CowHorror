class_name GameClock
extends RefCounted
## The time of the game, and its real pause: whoever plays alone and opens the menu stops the world, the story, the sounds
## and every clock in it, and finds all of it as it was. Whatever measures a time inside the game asks `msec()` here and
## not the engine: that clock runs on behind a pause.
##
## The tree is paused (nodes, tweens, timers made with `create_timer(seconds, false)`, sounds, physics) and time itself
## stands still, so that what a shader or a loop over frames moves does not run on either. The menu lives on
## (`PROCESS_MODE_ALWAYS`).

static var _lost_msec: int = 0
static var _stopped_at: int = -1
static var _pace: float = 1.0
## Held down when the game stopped: whoever let go of one meanwhile has let go of it for the game too.
static var _held: Array[StringName] = []


static func msec() -> int:
	return (_stopped_at if _stopped_at >= 0 else Time.get_ticks_msec()) - _lost_msec


static func is_stopped() -> bool:
	return _stopped_at >= 0


static func stop(tree: SceneTree) -> void:
	if is_stopped():
		return
	_stopped_at = Time.get_ticks_msec()
	_pace = Engine.time_scale
	_held.clear()
	for action: StringName in InputMap.get_actions():
		if not action.begins_with("ui_") and Input.is_action_pressed(action):
			_held.append(action)
	tree.paused = true
	Engine.time_scale = 0.0


static func go(tree: SceneTree) -> void:
	if not is_stopped():
		return
	_lost_msec += Time.get_ticks_msec() - _stopped_at
	_stopped_at = -1
	Engine.time_scale = _pace
	tree.paused = false
	for action: StringName in _held:
		if not Input.is_action_pressed(action):
			var let_go: InputEventAction = InputEventAction.new()
			let_go.action = action
			tree.root.push_input(let_go)
	_held.clear()
