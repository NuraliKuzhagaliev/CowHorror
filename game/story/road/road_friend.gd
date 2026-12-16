class_name RoadFriend
extends ScriptedMover
## The friend who travels with the group on the riverside road: on his bike along a path, then on foot. The host
## moves him (ScriptedMover); every peer picks his clip from how fast he is seen to move. On foot he is solid, so
## nobody stands inside him.

const BIKE_NODE: String = "BikeModel"
const PARKED_NODE: String = "ParkedBike"
## Above this he runs (m/s).
const RUN_FROM: float = 2.6
const BODY_RADIUS: float = 0.3
const BODY_HEIGHT: float = 1.7
## On foot his body never comes nearer to a player's middle than this (metres): arms are wider than capsules.
const CLEAR: float = 0.75

var body: ArmanNpc
var is_riding: bool = true

var _bike: Node3D
var _solid: CollisionShape3D
var _last: Vector3
var _pace: float = 0.0


func _ready() -> void:
	super()
	_bike = PsxMaterial.spawn(Vehicle.BIKE_MODEL)
	_bike.name = BIKE_NODE
	add_child(_bike)
	LimbAnimator.attach(_bike, self, LimbAnimator.Kind.BICYCLE)
	body = ArmanNpc.new()
	body.name = "Body"
	add_child(body)
	var solid: AnimatableBody3D = AnimatableBody3D.new()
	solid.name = "Solid"
	solid.sync_to_physics = false
	solid.collision_mask = 0
	_solid = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	_solid.shape = capsule
	_solid.position.y = BODY_HEIGHT / 2.0
	_solid.disabled = true
	solid.add_child(_solid)
	add_child(solid)
	_last = global_position


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var moved: float = (global_position - _last).length() / delta
	_last = global_position
	# A jump is a placement, not a step.
	_pace = lerpf(_pace, moved if moved < 12.0 else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	if is_riding:
		return
	_step_around()
	var clip: StringName = &"idle"
	if _pace > RUN_FROM:
		clip = &"run"
	elif _pace > 0.25:
		clip = &"walk"
	if body.current_clip() != clip and (clip != &"idle" or body.current_clip() != &"talk"):
		body.play(clip)


## Every peer, for the players as it sees them: the body swings out round anyone in the way, so it is never
## drawn inside them, whoever simulates that player. The path itself (and where he ends up) stays the host's.
func _step_around() -> void:
	var right: Vector3 = global_basis.x
	var ahead: Vector3 = global_basis.z
	var shift: float = 0.0
	for player: Player in Graybox.players(get_tree()):
		var away: Vector3 = global_position - player.global_position
		if absf(away.y) > BODY_HEIGHT:
			continue
		away.y = 0.0
		var along: float = away.dot(ahead)
		var aside: float = away.dot(right)
		if absf(along) >= CLEAR or absf(aside) >= CLEAR:
			continue
		var side: float = -1.0 if aside < 0.0 else 1.0
		var need: float = sqrt(CLEAR * CLEAR - along * along) - absf(aside)
		if need <= 0.0:
			continue
		# A wall on that side: go round the other way.
		if _is_walled(right * side * (need + BODY_RADIUS)):
			side = -side
			need = sqrt(CLEAR * CLEAR - along * along) + absf(aside)
		if absf(side * need) > absf(shift):
			shift = side * need
	body.position = Vector3(shift, 0.0, 0.0)
	_solid.position = Vector3(shift, BODY_HEIGHT / 2.0, 0.0)


func _is_walled(reach: Vector3) -> bool:
	var from: Vector3 = global_position + Vector3.UP * 0.9
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + reach, 1)
	var skip: Array[RID] = [(get_node(^"Solid") as AnimatableBody3D).get_rid()]
	for player: Player in Graybox.players(get_tree()):
		skip.append(player.get_rid())
	query.exclude = skip
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Host: gets off and leaves the bike standing at `at`.
func dismount(at: Transform3D) -> void:
	_apply_dismount.rpc(at)


## Host: back on the bike (the parked one is gone).
func mount() -> void:
	_apply_mount.rpc()


@rpc("authority", "call_local", "reliable")
func _apply_dismount(at: Transform3D) -> void:
	is_riding = false
	_bike.visible = false
	_solid.disabled = false
	_drop_parked()
	var parked: Node3D = PsxMaterial.spawn(Vehicle.BIKE_MODEL)
	parked.name = PARKED_NODE
	get_parent().add_child(parked)
	parked.global_transform = at


@rpc("authority", "call_local", "reliable")
func _apply_mount() -> void:
	is_riding = true
	body.position = Vector3.ZERO
	_solid.position = Vector3(0.0, BODY_HEIGHT / 2.0, 0.0)
	_bike.visible = true
	_solid.disabled = true
	_drop_parked()


func _drop_parked() -> void:
	var parked: Node = get_parent().get_node_or_null(PARKED_NODE)
	if parked != null:
		get_parent().remove_child(parked)
		parked.queue_free()


## Brings a newly connected peer up to date.
func send_state(peer_id: int) -> void:
	_teleport.rpc_id(peer_id, transform)
	var parked: Node3D = get_parent().get_node_or_null(PARKED_NODE) as Node3D
	if not is_riding and parked != null:
		_apply_dismount.rpc_id(peer_id, parked.global_transform)
