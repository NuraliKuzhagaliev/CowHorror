class_name FarmsteadFarmer
extends FarmFarmer
## The farmer of chapter 2: he walks his round with a lantern and whistles the tune of the tape. The first time he gets
## somebody he does not kill: `on_grab` (the cages) takes the player away. Whoever sits in a cage is left alone.

const WHISTLE: AudioStream = preload("res://assets/audio/sfx/whistle.wav")
const LANTERN_AT: Vector3 = Vector3(0.42, 0.95, -0.25)
## The doors and breaches of this house are 1.1 m wide, its thresholds and stairs up to 0.4 m high.
const GIRTH: float = 0.44
## The model stoops under a lintel by itself; the body that is stopped by walls never reaches up to one, or he would
## straighten up in front of a threshold and stand there for ever.
const TALL: float = 1.65
const STEP_RISES: Array[float] = [0.22, 0.42, 0.62]
const STEP_AHEAD: float = 0.14
const WAY_ABOVE_GROUND: float = 0.2
## Nearer than usual: at the foot of the stairs he must not turn before he is round the post.
const WAY_POINT_REACH: float = 0.4
## Not a hand further in this time (seconds): he thinks of a new way from where he stands.
const STUCK_LOOK: float = 1.0
const STUCK_MOVE: float = 0.15
## A place this much higher or lower is on another floor.
const FLOOR_APART: float = 0.9

## func(player: Player) -> bool: true when the player was carried off and is not to be killed.
var on_grab: Callable = Callable()
## func(peer: int) -> bool: true for a player he does not see.
var is_out_of_play: Callable = Callable()

## Door leaves that stand open and do not stop him.
var _passing: Dictionary[Door, bool] = {}
var _look_in: float = 0.0
var _looked_at: Vector3 = Vector3.INF


func _ready() -> void:
	super._ready()
	keeps_way = true
	_agent.path_desired_distance = WAY_POINT_REACH
	# The way lies up to 0.6 m over the ground beside a sill; with less he would stand under such a point for ever.
	_agent.path_height_offset = WAY_ABOVE_GROUND


## His body is narrower than his shoulders, so that he passes the doors of the house.
func _build_body() -> void:
	# Round, so that he slides past the corners his way leads round. `Farmer` measures his pose in a box of its own.
	var round_body: CylinderShape3D = CylinderShape3D.new()
	round_body.radius = GIRTH / 2.0
	round_body.height = TALL
	_body_box = BoxShape3D.new()
	_body_box.size = Vector3(GIRTH, FarmerRig.STAND_HEIGHT, GIRTH)
	_body_shape = CollisionShape3D.new()
	_body_shape.shape = round_body
	_body_shape.position.y = TALL / 2.0
	add_child(_body_shape)
	_rig = dress(self)


## His model with the lantern under `parent` (also used for the man with the sack). Returns the rig that moves him.
static func dress(parent: Node3D) -> FarmerRig:
	var model: Node3D = PsxMaterial.spawn(Farmer.FARMER_MODEL, Farmer.MODEL_SCALE)
	model.rotation.y = Farmer.MODEL_YAW
	parent.add_child(model)
	var rig: FarmerRig = FarmerRig.new()
	parent.add_child(rig)
	rig.setup(model)
	var lantern: MeshInstance3D = MeshInstance3D.new()
	lantern.name = "Lantern"
	var glass: BoxMesh = BoxMesh.new()
	glass.size = Vector3(0.12, 0.2, 0.12)
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.72, 0.36)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.62, 0.24)
	glow.emission_energy_multiplier = 2.5
	glass.material = glow
	lantern.mesh = glass
	lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern.position = LANTERN_AT
	parent.add_child(lantern)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.34)
	light.light_energy = 1.6
	light.omni_range = 8.0
	lantern.add_child(light)
	return rig


## Over or under a place is not there: the house has three floors.
func _flat_distance(point: Vector3) -> float:
	return super._flat_distance(point) + maxf(absf(point.y - global_position.y) - FLOOR_APART, 0.0) * 8.0


## The navigation knows nothing of the leaf of an open door: he pushes past it.
func _handle_doors() -> void:
	super._handle_doors()
	for node: Node in get_tree().get_nodes_in_group(Door.GROUP):
		var door: Door = node as Door
		if door == null or bool(_passing.get(door, false)) == door.is_open:
			continue
		_passing[door] = door.is_open
		var leaf: PhysicsBody3D = door.get_node(^"Panel") as PhysicsBody3D
		if door.is_open:
			add_collision_exception_with(leaf)
		else:
			remove_collision_exception_with(leaf)


func _update_rig(delta: float) -> void:
	super._update_rig(delta)
	_body_shape.position.y = TALL / 2.0


func _walk_to(goal: Vector3, speed: float, delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = STUCK_LOOK
		if global_position.distance_to(_looked_at) < STUCK_MOVE:
			_way_to = Vector3.INF
		_looked_at = global_position
	super._walk_to(goal, speed, delta)
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if is_on_floor() and flat.length() > 0.1:
		_step_up(flat.normalized() * STEP_AHEAD)


## Blocked at the feet but free a step higher: he is put on top of the step.
func _step_up(ahead: Vector3) -> void:
	if not test_move(global_transform, ahead):
		return
	for rise: float in STEP_RISES:
		var up: Vector3 = Vector3.UP * rise
		var raised: Transform3D = global_transform.translated(up)
		if test_move(global_transform, up) or test_move(raised, ahead):
			continue
		var landing: KinematicCollision3D = KinematicCollision3D.new()
		if test_move(raised.translated(ahead), -up, landing) and landing.get_normal().y > 0.7:
			global_position = raised.origin + ahead + landing.get_travel()
			return


func _make_player(sound: String) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = super._make_player(sound)
	if sound == "bell":
		player.stream = WHISTLE
	return player


func _candidates() -> Array[Dictionary]:
	return super._candidates().filter(func(one: Dictionary) -> bool: return not _is_left_alone(int(one["id"])))


func _can_reach(player: Player) -> bool:
	return not _is_left_alone(player.get_multiplayer_authority()) and super._can_reach(player)


func _is_left_alone(peer: int) -> bool:
	return is_out_of_play.is_valid() and bool(is_out_of_play.call(peer))


func _catch(player: Player, from_a_spot: bool = false) -> void:
	if not _is_doom() and on_grab.is_valid() and bool(on_grab.call(player)):
		sight_meter = 0.0
		_after_kill(player.global_position)
		return
	super._catch(player, from_a_spot)
