class_name FarmFarmer
extends Farmer
## Kremen on the farm. He is not in the world until the reveal (docs/chapters/ch4_mechanics.md section 4.2),
## then patrols the zones the story allows. His body is the GDD capsule size (0.7 x 1.9 m) so he fits 1 m
## doors, and a leash sends him back into the house when he wanders off while it is still "his ground".

const POINTS: StringName = &"farmer_points"
const BACKSTAGE: StringName = &"farmer_backstage"
const BODY_SIZE: Vector3 = Vector3(0.7, 1.9, 0.7)
const HOUSE_BOX: AABB = AABB(Vector3(22.0, -5.0, -56.0), Vector3(24.0, 10.0, 28.0))
const LEASH_SECONDS: float = 10.0
const LEASH_PAUSE: float = 6.0

var zones: Array[StringName] = Ch4Rules.FARMER_ZONES_HOUSE
var nav_map: RID
var is_active: bool = false
## While true he must stay inside the house box (before the power is on).
var leashed: bool = true

var _outside_for: float = 0.0
var _model: Node3D


func _ready() -> void:
	saves_in_checkpoint = false
	super._ready()
	if nav_map.is_valid():
		_agent.set_navigation_map(nav_map)
	_apply_active(false, global_position)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if multiplayer.is_server() and leashed:
		_check_leash(delta)


## Host only: he wakes up at this spot (every peer shows him).
func activate(at: Vector3) -> void:
	if multiplayer.is_server():
		_apply_active.rpc(true, at)


## Host only: he is gone again (a reload of a checkpoint from before the reveal).
func deactivate() -> void:
	if multiplayer.is_server():
		_apply_active.rpc(false, global_position)


@rpc("authority", "call_local", "reliable")
func _apply_active(on: bool, at: Vector3) -> void:
	is_active = on
	visible = on
	collision_layer = (1 << 3) if on else 0
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	global_position = at
	_target_pose = global_transform
	velocity = Vector3.ZERO
	_outside_for = 0.0
	if on and multiplayer.is_server():
		_enter(State.PATROL, 0.0)


## He ducks under the frame: bent over at first, then unfolding to his full height.
func unfold(seconds: float) -> void:
	if _model == null:
		for child: Node in get_children():
			if child is Node3D and not child is CollisionShape3D and child.get_child_count() > 0:
				_model = child as Node3D
				break
	if _model == null:
		return
	_model.scale.y = Farmer.MODEL_SCALE * 0.55
	create_tween().tween_property(_model, "scale:y", Farmer.MODEL_SCALE, seconds)


func _check_leash(delta: float) -> void:
	if not is_active or is_hunting() or state == State.BACKSTAGE or HOUSE_BOX.has_point(global_position):
		_outside_for = 0.0
		return
	_outside_for += delta
	if _outside_for >= LEASH_SECONDS:
		_outside_for = 0.0
		go_backstage(LEASH_PAUSE)


func _pick_patrol_goal() -> void:
	var candidates: Array[Node3D] = ZoneRoute.points(get_tree(), POINTS, zones)
	if candidates.is_empty():
		_goal = global_position
		return
	_goal = candidates[_rng.randi() % candidates.size()].global_position


func patrol_towards(position_hint: Vector3) -> void:
	if state != State.PATROL:
		return
	_goal = ZoneRoute.nearest(ZoneRoute.points(get_tree(), POINTS, zones), position_hint, _goal)
	_patrol_until = 0.0


func _farthest_patrol_point() -> Vector3:
	return ZoneRoute.farthest_from_players(get_tree(), ZoneRoute.points(get_tree(), POINTS, zones), global_position)


func _backstage_point() -> Vector3:
	return ZoneRoute.hidden_point(self, BACKSTAGE, global_position)


func _build_body() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = BODY_SIZE
	shape.shape = box
	shape.position.y = BODY_SIZE.y / 2.0
	add_child(shape)
	var model: Node3D = PsxMaterial.spawn(Farmer.FARMER_MODEL, Farmer.MODEL_SCALE)
	add_child(model)
	LimbAnimator.attach(model, self, LimbAnimator.Kind.BIPED)
