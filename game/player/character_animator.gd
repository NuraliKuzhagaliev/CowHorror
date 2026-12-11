class_name CharacterAnimator
extends Node
## Picks a character model's animation from how its body is moving.

## Slower than this counts as standing still.
const MOVING_SPEED: float = 0.4
## Faster than this is a run: between Player.walk_speed and Player.sprint_speed.
const RUN_SPEED: float = 4.4
## Rising or falling faster than this counts as being in the air.
const AIR_SPEED: float = 1.6
const BLEND_SECONDS: float = 0.15
## The speed each moving animation was drawn for, in metres per second.
const DRAWN_SPEED: Dictionary[StringName, float] = {&"walk": 3.74, &"run": 5.2, &"crouch_walk": 1.4}
const LOOPED: Array[StringName] = [&"idle", &"walk", &"run", &"crouch_idle", &"crouch_walk"]

var _player: AnimationPlayer


## The animation for a body with this velocity.
static func pick(velocity: Vector3, crouched: bool) -> StringName:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if crouched:
		return &"crouch_walk" if speed > MOVING_SPEED else &"crouch_idle"
	if absf(velocity.y) > AIR_SPEED:
		return &"jump"
	if speed > RUN_SPEED:
		return &"run"
	return &"walk" if speed > MOVING_SPEED else &"idle"


## Takes over the AnimationPlayer inside a model.
func setup(model: Node) -> void:
	var found: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		push_error("The character model has no animations.")
		return
	_player = found[0] as AnimationPlayer
	for animation_name: StringName in LOOPED:
		_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	_player.play(&"idle")


## Call whenever the body has moved.
func update(velocity: Vector3, crouched: bool) -> void:
	if _player == null:
		return
	var wanted: StringName = pick(velocity, crouched)
	var rate: float = 1.0
	if DRAWN_SPEED.has(wanted):
		rate = Vector2(velocity.x, velocity.z).length() / DRAWN_SPEED[wanted]
	_player.speed_scale = rate
	if _player.assigned_animation != wanted:
		_player.play(wanted, BLEND_SECONDS)
