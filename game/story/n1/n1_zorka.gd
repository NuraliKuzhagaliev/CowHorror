class_name N1Zorka
extends Zorka
## The cow of chapter 1 (docs/story/NEW_MECHANICS.md M8.1): a real `Zorka` whose own brain is parked. She stands,
## walks to a point or runs at the speed `N1Chase` tells her; sight and noise do nothing. A flare still stuns her
## (the normal brain counts the stun and the flight, then the script goes on). Nothing here decides who is caught.

enum Mode { HOLD, DRIVE }

## Facing speed while driven (rad/s): she turns quickly enough to follow a rider round a bend.
const DRIVE_TURN: float = 6.0

var mode: Mode = Mode.HOLD
## Where and how fast she goes while `mode` is DRIVE.
var drive_goal: Vector3 = Vector3.ZERO
var drive_speed: float = 0.0
## She never goes east of this x (the corn edge).
var x_limit: float = INF
## For tests and the probe: the speed she really had in the last tick.
var last_speed: float = 0.0


func _ready() -> void:
	checks_enabled = false
	saves_in_checkpoint = false
	super._ready()


## Stand still here, facing `yaw`, visible and solid.
func place(at: Vector3, yaw: float) -> void:
	global_position = at
	rotation.y = yaw
	velocity = Vector3.ZERO
	_target_pose = global_transform
	visible = true
	collision_layer = 1 << 3
	mode = Mode.HOLD
	_enter(State.PATROL, 0.0)
	reset_physics_interpolation()


func hold() -> void:
	mode = Mode.HOLD
	drive_speed = 0.0
	if state not in [State.STUNNED, State.FLEE]:
		_enter(State.PATROL, 0.0)


## Goes towards `goal` at `speed` (straight, the field is open ground).
func drive_to(goal: Vector3, speed: float) -> void:
	mode = Mode.DRIVE
	drive_goal = goal
	drive_speed = speed


## The telegraph: head down and a bellow (the sound follows the state). She keeps standing.
func bellow() -> void:
	mode = Mode.HOLD
	if state not in [State.STUNNED, State.FLEE]:
		_enter(State.WINDUP, 1.0)


## Out of sight and out of reach for good (the edge of the corn, the end of the chapter).
func go_away() -> void:
	mode = Mode.HOLD
	visible = false
	collision_layer = 0
	velocity = Vector3.ZERO
	_enter(State.BACKSTAGE, 0.0)


## The kill (Zorka._catch): the Director's `DeathDirector.kill` of the player.
func catch_player(player: Player) -> void:
	_catch(player)


## For tests and the bot: one tick of the script without the physics step (the cow is moved by hand).
func advance(delta: float) -> void:
	var none: Array[Dictionary] = []
	_think(none, delta)
	global_position += Vector3(velocity.x, 0.0, velocity.z) * delta


func _update_sight(_candidates: Array[Dictionary], _delta: float) -> void:
	sight_meter = 0.0


func _on_noise(_at: Vector3, _radius: float, _kind: int, _source_peer: int) -> void:
	return


func go_backstage(_seconds: float) -> void:
	return


func _think(candidates: Array[Dictionary], delta: float) -> void:
	if state in [State.STUNNED, State.FLEE]:
		super._think(candidates, delta)
		last_speed = 0.0
		return
	velocity.x = 0.0
	velocity.z = 0.0
	last_speed = 0.0
	if mode != Mode.DRIVE:
		return
	# Breathing and the bell follow the state: a run is a CHASE, a walk is a PATROL.
	var wanted: State = State.CHASE if drive_speed > TROT_SPEED + 0.5 else State.PATROL
	if state != wanted:
		_enter(wanted, 0.0)
	var direction: Vector3 = (drive_goal - global_position) * Vector3(1.0, 0.0, 1.0)
	if direction.length() < 0.05:
		return
	direction = direction.normalized()
	_face(direction, delta, DRIVE_TURN)
	var heading: Vector3 = -global_basis.z
	var forward: float = maxf(heading.dot(direction), 0.0)
	velocity.x = heading.x * drive_speed * forward
	velocity.z = heading.z * drive_speed * forward
	if global_position.x >= x_limit and velocity.x > 0.0:
		velocity.x = 0.0
	last_speed = Vector2(velocity.x, velocity.z).length()
