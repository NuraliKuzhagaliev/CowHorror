class_name N1Zorka
extends Zorka
## The cow of chapter 1 (docs/story/NEW_MECHANICS.md M8.1): a real `Zorka` whose own brain is parked. She stands,
## walks to a point or runs at the speed `N1Chase` tells her; sight and noise do nothing. A flare still stuns her
## (the normal brain counts the stun and the flight, then the script goes on). Nothing here decides who is caught.

enum Mode { HOLD, DRIVE }

## Facing speed while driven (rad/s): she turns quickly enough to follow a rider round a bend.
const DRIVE_TURN: float = 6.0
## A leap over something low in her way (a guardrail): how far, how high, how long, and what she leaps: solid at the
## height of the knee and open at the height of her back.
const VAULT_METRES: float = 4.2
const VAULT_HEIGHT: float = 1.1
const VAULT_SECONDS: float = 0.55
const VAULT_KNEE: float = 0.5
const VAULT_BACK: float = 1.7
const VAULT_DROP: float = 3.5

var mode: Mode = Mode.HOLD
## Where and how fast she goes while `mode` is DRIVE.
var drive_goal: Vector3 = Vector3.ZERO
var drive_speed: float = 0.0
## She goes to the side or back without turning round: this is the way she looks meanwhile (INF: where she goes).
var slide_yaw: float = INF
## A run that is no hunt (she makes off): no chase breathing, no roars.
var is_calm: bool = false
## Whether she leaps over what is low and in her way (`CowStage` lets her).
var can_vault: bool = false
## A bike that brushes against her at speed does not stun her (a chase: whoever she has reached is not saved by it).
var shrugs_off_bikes: bool = false
## She never goes east of this x (the corn edge).
var x_limit: float = INF
## For tests and the probe: the speed she really had in the last tick.
var last_speed: float = 0.0

var _vault_time: float = -1.0
var _vault_from: Vector3
var _vault_to: Vector3


func _ready() -> void:
	checks_enabled = false
	saves_in_checkpoint = false
	super._ready()


func _physics_process(delta: float) -> void:
	if _vault_time >= 0.0 and multiplayer.is_server():
		_vault_step(delta)
		return
	super._physics_process(delta)
	if can_vault and mode == Mode.DRIVE and multiplayer.is_server() and is_on_wall() and last_speed > 0.5 and get_real_velocity().length() < 1.0:
		_try_vault()


## Something low bars the way she is driven: over it, if there is ground behind.
func _try_vault() -> void:
	var ahead: Vector3 = -global_basis.z
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var low: PhysicsRayQueryParameters3D = _ray(global_position + Vector3.UP * VAULT_KNEE, ahead * VAULT_METRES * 0.7)
	var high: PhysicsRayQueryParameters3D = _ray(global_position + Vector3.UP * VAULT_BACK, ahead * (VAULT_METRES + 1.2))
	if space.intersect_ray(low).is_empty() or not space.intersect_ray(high).is_empty():
		return
	var ground: Dictionary = space.intersect_ray(_ray(global_position + ahead * VAULT_METRES + Vector3.UP * VAULT_BACK, Vector3.DOWN * (VAULT_BACK + VAULT_DROP)))
	if ground.is_empty() or (ground["normal"] as Vector3).y < 0.7:
		return
	_vault_from = global_position
	_vault_to = (ground["position"] as Vector3) + Vector3.UP * 0.1
	_vault_time = 0.0


func _vault_step(delta: float) -> void:
	_vault_time += delta
	var part: float = minf(_vault_time / VAULT_SECONDS, 1.0)
	global_position = _vault_from.lerp(_vault_to, part) + Vector3.UP * sin(part * PI) * VAULT_HEIGHT
	if part >= 1.0:
		_vault_time = -1.0
		velocity = Vector3.ZERO
	_ticks += 1
	if _ticks % SEND_EVERY_TICKS == 0:
		_apply_pose.rpc(global_transform, state, false)


func _ray(from: Vector3, way: Vector3) -> PhysicsRayQueryParameters3D:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + way, 1)
	var ignored: Array[RID] = [get_rid()]
	for body: PhysicsBody3D in get_collision_exceptions():
		ignored.append(body.get_rid())
	ray.exclude = ignored
	return ray


## Stand still here, facing `yaw`, visible and solid.
func place(at: Vector3, yaw: float) -> void:
	global_position = at
	rotation.y = yaw
	velocity = Vector3.ZERO
	_vault_time = -1.0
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


## Host: asked by a vehicle that touches her at speed (`Vehicle._is_stun_immune`).
func is_stun_immune() -> bool:
	return shrugs_off_bikes or state in [State.STUNNED, State.FLEE] or _clock < _immune_until or _is_doom()


## Goes towards `goal` at `speed` (straight, the field is open ground).
func drive_to(goal: Vector3, speed: float) -> void:
	mode = Mode.DRIVE
	drive_goal = goal
	drive_speed = speed
	slide_yaw = INF


## The same with her face kept to one side: among people, over their heads (`FieldRide`).
func slide_to(goal: Vector3, speed: float, yaw: float) -> void:
	drive_to(goal, speed)
	slide_yaw = yaw


## The telegraph: head down and a bellow (the sound follows the state). She keeps standing.
func bellow() -> void:
	mode = Mode.HOLD
	if state not in [State.STUNNED, State.FLEE]:
		_enter(State.WINDUP, 1.0)


## Out of sight and out of reach at once (the edge of the corn, the end of the chapter). Whoever looks at her would see
## her vanish: a story takes her off through `CowStage`.
func go_away() -> void:
	mode = Mode.HOLD
	visible = false
	collision_layer = 0
	_vault_time = -1.0
	velocity = Vector3.ZERO
	_enter(State.BACKSTAGE, 0.0)


## The kill (Zorka._catch): the Director's `DeathDirector.kill` of the player.
func catch_player(player: Player) -> void:
	_vault_time = -1.0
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
	if is_finite(slide_yaw):
		_slide(delta)
		return
	var wanted: State = State.CHASE if drive_speed > TROT_SPEED + 0.5 and not is_calm else State.PATROL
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


func _slide(delta: float) -> void:
	if state != State.PATROL:
		_enter(State.PATROL, 0.0)
	rotation.y = rotate_toward(rotation.y, slide_yaw, TURN_RATE * delta)
	var way: Vector3 = (drive_goal - global_position) * Vector3(1.0, 0.0, 1.0)
	var pace: Vector3 = way.normalized() * minf(drive_speed, way.length() / maxf(delta, 0.001))
	velocity.x = pace.x
	velocity.z = pace.z
	last_speed = pace.length()
