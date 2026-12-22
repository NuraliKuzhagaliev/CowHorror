class_name StrayDog
extends Node3D
## The stray dog asleep by the petrol station's door (the map's `prop_dog_stray_sleeping`, our model). Somebody holding
## dog food (item `dog_food`, sold in the shop) holds E on it or on its empty bowl: the food is in the bowl, the dog gets
## up, goes to it, eats and from then on trots after the nearest living player. That it was fed is remembered for the
## ending (chapter flag `dog_fed`). The host decides and moves it; every peer sees the same.
## Where it goes: anywhere in the second location on foot or behind the bikes, up to RUN m/s (a bike at full speed
## leaves it behind; it catches up when they stop). It never goes onto the broken bridge (`stay_out`): it stops at the
## edge, sits and watches them go. Too far behind (LOST) it sits and waits where it is. It is part of the level, so the
## time skip and the next level leave it behind.

signal fed(player: Player)

enum State { SLEEPING, EATING, FOLLOWING }

const WALK_MODEL: PackedScene = preload("res://assets/models/props/riverside_fixes/prop_dog_stray_walk.glb")
## The map's bowl and the food in it, and how near the dog comes to it (metres).
const BOWL: String = "prop_dog_bowl"
const BOWL_FOOD: String = "event_dog_bowl_food"
const AT_BOWL: float = 0.55
const FED_FLAG: StringName = &"dog_fed"
const FOOD_FILE: String = "dog_food.tres"
const FEED_SECONDS: float = 1.5
const EAT_SECONDS: float = 3.5
## How close it keeps to the one it follows, and when it starts walking, trotting and running after them (m, m/s).
const HEEL: float = 2.2
const WALK: float = 1.6
const TROT: float = 4.0
const RUN: float = 9.0
const TROT_FROM: float = 5.0
const RUN_FROM: float = 12.0
## Further behind than this it gives up and sits until somebody comes back.
const LOST: float = 70.0
const TURN_RATE: float = 6.0
const ACCELERATION: float = 8.0
const SEND_EVERY: float = 0.1
const GROUND_MASK: int = 1
## What it does not walk through (the map, the shop, the pumps), felt a stride ahead at the height of its chest; the
## turns it tries round it (radians), the straight way first.
const BLOCK_MASK: int = 1
const CHEST: float = 0.35
const LOOK_AHEAD: float = 0.6
const WAY_TURNS: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2, 1.7, -1.7]
## Leg swing (radians) and steps per metre.
const SWING: float = 0.55
const STRIDE: float = 1.6

var state: State = State.SLEEPING
## Host only: a box (world) it never walks into; it waits at its edge.
var stay_out: AABB = AABB()

var _sleeping: MeshInstance3D
var _walker: Node3D
var _feed: RepairPoint
## Hold E here as well; the food shows while there is some.
var _bowl_feed: RepairPoint
var _food: Node3D
var _bowl_at: Vector3 = Vector3.INF
var _parts: Dictionary[StringName, Node3D] = {}
var _speed: float = 0.0
var _eat_left: float = 0.0
var _send: float = 0.0
var _phase: float = 0.0
var _sitting: bool = false
## Clients: where the host last said it is.
var _target_position: Vector3
var _target_yaw: float = 0.0
var _home: Transform3D


## `sleeper` is the map's sleeping dog; the awake dog starts where it lies.
static func create(parent: Node3D, sleeper: MeshInstance3D) -> StrayDog:
	var dog: StrayDog = StrayDog.new()
	dog.name = "StrayDog"
	dog._sleeping = sleeper
	# The map is turned a quarter in the world, and the dog's headings are the world's.
	dog.top_level = true
	parent.add_child(dog)
	# The sleeping model lies with its head along its +X, the walking one faces +Z.
	dog.global_transform = Transform3D(Basis(Vector3.UP, sleeper.global_rotation.y + PI / 2.0), sleeper.global_position)
	dog._build()
	dog._find_bowl(parent)
	return dog


## The map's sleeping dog by the shop door (the other one stays asleep).
static func find_sleeper(map: Node) -> MeshInstance3D:
	var found: MeshInstance3D = map.find_child("prop_dog_stray_sleeping_001", true, false) as MeshInstance3D
	if found == null:
		found = map.find_child("prop_dog_stray_sleeping*", true, false) as MeshInstance3D
	return found


func _ready() -> void:
	add_to_group(&"stateful")
	multiplayer.peer_connected.connect(_send_state)


func _build() -> void:
	_walker = PsxMaterial.spawn(WALK_MODEL)
	_walker.name = "Walker"
	_walker.visible = false
	add_child(_walker)
	for node: Node in _walker.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		_parts[StringName(mesh.name)] = mesh
		_paint(mesh)
	_home = global_transform
	_target_position = global_position
	_target_yaw = rotation.y
	_feed = RepairPoint.new()
	_feed.name = "Feed"
	_feed.prompt_key = "DOG_PROMPT_FEED"
	_feed.seconds = FEED_SECONDS
	# Along the sleeping dog: head to tail is this node's Z.
	_feed.size = Vector3(0.7, 0.6, 1.1)
	_feed.may_start = _has_food
	_feed.position = Vector3(0.0, 0.3, 0.0)
	add_child(_feed)
	_feed.completed.connect(_on_fed)


func _find_bowl(map: Node3D) -> void:
	var bowl: Node3D = map.find_child(BOWL + "*", true, false) as Node3D
	_food = map.find_child(BOWL_FOOD + "*", true, false) as Node3D
	if _food != null:
		_food.visible = false
	if bowl == null:
		return
	_bowl_at = bowl.global_position
	_bowl_feed = RepairPoint.new()
	_bowl_feed.name = "FeedBowl"
	_bowl_feed.prompt_key = "DOG_PROMPT_FEED"
	_bowl_feed.seconds = FEED_SECONDS
	_bowl_feed.size = Vector3(0.5, 0.35, 0.5)
	_bowl_feed.may_start = _has_food
	add_child(_bowl_feed)
	_bowl_feed.top_level = true
	_bowl_feed.global_position = _bowl_at + Vector3.UP * 0.12
	_bowl_feed.completed.connect(_on_fed)


func get_state() -> Dictionary:
	return {"fed": state != State.SLEEPING}


## Host (a checkpoint): a dog that was fed is up and follows again; else it sleeps where it slept.
func set_state(saved: Dictionary) -> void:
	if multiplayer.is_server():
		var is_fed: bool = str(saved.get("fed", false)) == "true"
		_apply_state.rpc(State.FOLLOWING if is_fed else State.SLEEPING, _home.origin, _home.basis.get_euler().y)


## The colours of our models are in the vertices; the PS1 material is told so.
static func _paint(mesh: MeshInstance3D) -> void:
	for surface: int in mesh.mesh.get_surface_count():
		var material: ShaderMaterial = mesh.get_active_material(surface) as ShaderMaterial
		if material != null:
			# A copy: PsxMaterial hands out one cached material for every mesh of the same source.
			var own: ShaderMaterial = material.duplicate() as ShaderMaterial
			own.set_shader_parameter(&"use_vertex_color", true)
			mesh.set_surface_override_material(surface, own)


## Host: what is in this player's hands is dog food. Says so when it is not.
func _has_food(player: Player) -> bool:
	if state != State.SLEEPING:
		return false
	if is_food(player.inventory.held_item()):
		return true
	player.show_message("DOG_MSG_NEED_FOOD")
	return false


static func is_food(item: WorldItem) -> bool:
	return item != null and item.data != null and item.data.resource_path.get_file() == FOOD_FILE


func _on_fed(player: Player) -> void:
	if not multiplayer.is_server() or state != State.SLEEPING:
		return
	var food: WorldItem = player.inventory.held_item()
	if not is_food(food):
		return
	food._apply_consumed.rpc()
	_eat_left = EAT_SECONDS
	_apply_state.rpc(State.EATING, global_position, rotation.y)
	if ChapterDirector.current != null:
		ChapterDirector.current.set_flag(FED_FLAG, true)
	fed.emit(player)


@rpc("authority", "call_local", "reliable")
func _apply_state(new_state: int, at: Vector3, yaw: float) -> void:
	state = new_state as State
	global_position = at
	rotation.y = yaw
	_target_position = at
	_target_yaw = yaw
	var awake: bool = state != State.SLEEPING
	if _sleeping != null:
		_sleeping.visible = not awake
	_walker.visible = awake
	_feed.collision_layer = 0 if awake else VehicleParts.LAYER
	if _bowl_feed != null:
		_bowl_feed.collision_layer = 0 if awake else VehicleParts.LAYER
	if _food != null:
		_food.visible = state == State.EATING
	if state == State.EATING:
		Sfx.play_at(self, "click", global_position + Vector3.UP * 0.3, -6.0, 0.7, 12.0)


func _physics_process(delta: float) -> void:
	if state == State.SLEEPING:
		return
	if multiplayer.is_server():
		_host_step(delta)
		_send -= delta
		if _send <= 0.0:
			_send = SEND_EVERY
			_apply_pose.rpc(global_position, rotation.y, _speed, _sitting)
	else:
		# The pace comes from the host with the pose: the legs swing by it.
		var keep: float = 1.0 - exp(-12.0 * delta)
		global_position = global_position.lerp(_target_position, keep)
		rotation.y = lerp_angle(rotation.y, _target_yaw, keep)
	_animate(delta)


func _host_step(delta: float) -> void:
	if state == State.EATING:
		if _goes_to_bowl(delta):
			return
		_eat_left -= delta
		if _eat_left <= 0.0:
			_apply_state.rpc(State.FOLLOWING, global_position, rotation.y)
		return
	var target: Player = _nearest_player()
	var wanted: float = 0.0
	var to: Vector3 = Vector3.ZERO
	if target != null:
		to = target.global_position - global_position
		to.y = 0.0
		wanted = pace_for(to.length())
	var way: Vector3 = _way_round(to.normalized()) if to.length() > 0.01 else Vector3.ZERO
	var step: Vector3 = way * _speed * delta
	if stay_out.has_volume() and stay_out.has_point(global_position + step + Vector3.UP * 0.5):
		wanted = 0.0
		step = Vector3.ZERO
	_speed = move_toward(_speed, wanted, ACCELERATION * delta)
	_sitting = wanted == 0.0 and _speed < 0.2 and (target == null or to.length() > HEEL * 2.0)
	if way != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), minf(TURN_RATE * delta, 1.0))
	elif to.length() > 0.01:
		# Nothing but walls that way: it stands and looks at them.
		wanted = 0.0
		_speed = move_toward(_speed, 0.0, ACCELERATION * delta)
	var next: Vector3 = global_position + step
	next.y = _ground_under(next, global_position.y)
	global_position = next


## Host: while it has not come to its bowl yet it walks there.
func _goes_to_bowl(delta: float) -> bool:
	var to: Vector3 = _bowl_at - global_position if _bowl_at.is_finite() else Vector3.ZERO
	to.y = 0.0
	_speed = WALK if to.length() > AT_BOWL else 0.0
	if to.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(TURN_RATE * delta, 1.0))
	global_position += to.normalized() * _speed * delta
	return _speed > 0.0


## Straight to them, or round what stands in the way (a wall, a pump, a bike): the first of a few turns that is clear
## for a stride at the height of its chest. Zero when every way is shut.
func _way_round(ahead: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = global_position + Vector3.UP * CHEST
	for turn: float in WAY_TURNS:
		var way: Vector3 = ahead.rotated(Vector3.UP, turn)
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + way * LOOK_AHEAD, BLOCK_MASK)
		query.exclude = [_feed.get_rid()]
		if space.intersect_ray(query).is_empty():
			return way
	return Vector3.ZERO


## How fast it goes to close `distance` (m) to the one it follows (pure).
static func pace_for(distance: float) -> float:
	if distance <= HEEL or distance > LOST:
		return 0.0
	if distance > RUN_FROM:
		return RUN
	if distance > TROT_FROM:
		return TROT
	return WALK


func _nearest_player() -> Player:
	var best: Player = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead:
			continue
		var distance: float = player.global_position.distance_to(global_position)
		if distance < best_distance:
			best_distance = distance
			best = player
	return best


func _ground_under(at: Vector3, fallback: float) -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		at + Vector3.UP * 1.2, at + Vector3.DOWN * 3.0, GROUND_MASK)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else fallback


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(at: Vector3, yaw: float, speed: float, sitting: bool) -> void:
	_target_position = at
	_target_yaw = yaw
	_sitting = sitting
	_speed = speed


## Legs swing by the distance walked, the head dips while it eats, the tail wags; sitting folds the hind legs.
func _animate(delta: float) -> void:
	_phase += _speed * delta * STRIDE * TAU
	var swing: float = sin(_phase) * SWING * clampf(_speed / TROT, 0.0, 1.0)
	_turn(&"LegFL", swing)
	_turn(&"LegBR", swing)
	_turn(&"LegFR", -swing)
	_turn(&"LegBL", -swing)
	var eating: bool = state == State.EATING and _speed < 0.1
	if _parts.has(&"Head"):
		# Positive turns the nose down: into the food while it eats, a small nod with each step.
		_parts[&"Head"].rotation.x = 0.6 + sin(Time.get_ticks_msec() / 180.0) * 0.1 if eating else absf(swing) * 0.15
	if _parts.has(&"Tail"):
		_parts[&"Tail"].rotation.z = sin(Time.get_ticks_msec() / 90.0) * (0.5 if eating or _speed > 0.5 else 0.25)
	if _sitting:
		_turn(&"LegBL", 1.1)
		_turn(&"LegBR", 1.1)
	_walker.position.y = -0.12 if _sitting else 0.0
	_walker.rotation.x = -0.35 if _sitting else 0.0


## Forward swing about the part's joint (the model faces +Z: a positive angle moves the foot forward).
func _turn(part: StringName, angle: float) -> void:
	if _parts.has(part):
		_parts[part].rotation.x = -angle


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer, state, global_position, rotation.y)
