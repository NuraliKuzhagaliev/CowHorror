class_name StrayDog
extends Node3D
## The stray dog asleep by the petrol station's door (the map's `prop_dog_stray_sleeping`, our model). Somebody holding
## dog food (item `dog_food`, sold in the shop) holds E on it or on its empty bowl: the food is in the bowl, the dog gets
## up, goes to it, eats and from then on goes with the nearest living player. That it was fed is remembered for the
## ending (chapter flag `dog_fed`). The host decides and moves it; every peer sees the same.
## It goes the way they went (FollowTrail), beside a bike as fast as the bike, over the broken bridge too. Left behind for
## good (they were put somewhere, nothing leads to them) it comes up again behind them where nobody looks (`_rejoin`): it
## never just disappears. Awake and standing still it can be petted by anybody. The next level has a dog of its own that shows itself when the first was fed (`join`).
## When she hunts them (`danger`) it runs ahead along `escape` to its end, sits down there, whines and stays: the end of
## its way. Nothing hurts it and it stands in nobody's way.

signal fed(player: Player)

## SLEEPING is also a dog that is not here (`join`, never fed). The numbers go over the network.
enum State { SLEEPING, EATING, FOLLOWING, FLEEING, WAITING }

const WALK_MODEL: PackedScene = preload("res://assets/models/props/riverside_fixes/prop_dog_stray_walk.glb")
## The map's bowl and the food in it, and how near the dog comes to it (metres).
const BOWL: String = "prop_dog_bowl"
const BOWL_FOOD: String = "event_dog_bowl_food"
const AT_BOWL: float = 0.55
const FED_FLAG: StringName = &"dog_fed"
const FOOD_FILE: String = "dog_food.tres"
const FEED_SECONDS: float = 1.5
const EAT_SECONDS: float = 3.5
const EAT_BITE_EVERY: float = 1.1
## While it is fed it lifts its head, then gets up: from this share of the work on it is on its way up.
const WAKES_AT: float = 0.3
const LIES_LOW: float = 0.24
## The tin over the bowl: how high, and how far it is tipped.
const TIN_UP: float = 0.34
const TIN_TIP: float = 2.2
const HOLDER_NEAR: float = 2.6
const PET_PROMPT: String = "DOG_PROMPT_PET"
const PET_SECONDS: float = 1.5
const WHINES: Array[AudioStream] = [
	preload("res://assets/audio/sfx/dog/dog_whine_1.wav"), preload("res://assets/audio/sfx/dog/dog_whine_2.wav"),
]
## How close it keeps to the one it follows (metres); behind that it goes as fast as they do and faster by CATCH_UP for
## every metre, from a walk up to a run (m/s; a bike does 6.5).
const HEEL: float = 2.2
const WALK: float = 1.6
const TROT: float = 4.0
const RUN: float = 11.0
const CATCH_UP: float = 0.8
## Slower than this they stand.
const STANDS: float = 0.4
## It changes to somebody else only when they are nearer by this much (metres).
const KEEP: float = 5.0
## It runs beside a bike, so far to the side, where there is ground and room for it.
const BESIDE: float = 1.2
const BESIDE_STEP: float = 0.5
## Further behind than this, or off their trail and not getting nearer for so long, it is lost and joins them again.
const LOST: float = 60.0
const LOST_SECONDS: float = 3.0
const LOST_FROM: float = 9.0
## Where it may come up again: so far behind them (metres).
const REJOIN_FROM: float = 13.0
const REJOIN_TO: float = 45.0
const REJOIN_EVERY: float = 0.4
## At the end of its way it whines this often (seconds), heard so far.
const WHINE_EVERY: Vector2 = Vector2(3.5, 6.5)
const WHINE_REACH: float = 45.0
const TURN_RATE: float = 9.0
const ACCELERATION: float = 8.0
const SEND_EVERY: float = 0.1
const GROUND_MASK: int = 1
## What it does not walk through (the map, the shop, the pumps), felt a stride ahead at the height of its chest; the
## turns it tries round it (radians), the straight way first.
const BLOCK_MASK: int = 1
const CHEST: float = 0.35
const LOOK_AHEAD: float = 0.6
const WAY_TURNS: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2, 1.7, -1.7]
## Down on its haunches in so long: so much lower, tipped back, the hind legs forward under it, its rump on the ground.
const SITS_DOWN: float = 0.35
const SIT_LOW: float = 0.13
const SIT_TIP: float = 0.5
const SIT_LEGS: float = 0.75
## Its chest comes down a little too: the front legs are drawn up by so much.
const SIT_FRONT: float = 0.085
## How far up or down it gets in a second beside its own pace (metres): over a kerb, down with the falling deck.
const CLIMB: float = 4.0

var state: State = State.SLEEPING
## Host only: whether it has to run now (a Callable without arguments returning bool), and which way (world points).
var danger: Callable
var escape: PackedVector3Array = []

var _sleeping: MeshInstance3D
var _walker: Node3D
var _feed: RepairPoint
## Hold E here as well; the food shows while there is some.
var _bowl_feed: RepairPoint
var _food: Node3D
var _bowl_at: Vector3 = Vector3.INF
var _parts: Dictionary[StringName, Node3D] = {}
var _pet: StaticBody3D
var _petted_for: float = 0.0
var _bite_in: float = 0.0
var _speed: float = 0.0
var _eat_left: float = 0.0
var _send: float = 0.0
var _gait: DogGait
var _joints: PackedVector3Array = []
var _sitting: bool = false
## 0 on its feet, 1 sitting.
var _sat: float = 0.0
var _target: Player
var _trails: Dictionary[int, FollowTrail] = {}
var _lost_for: float = 0.0
var _last_gap: float = 0.0
var _rejoin_in: float = 0.0
var _escaped: float = 0.0
var _whine_in: float = 0.0
var _voice: AudioStreamPlayer3D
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


## A level the fed dog comes along to: it is with them there from the start, beside `beside` (world). The node is there
## on every peer in any case, so that whoever joins later finds it.
static func join(parent: Node3D, beside: Vector3, yaw: float) -> StrayDog:
	var dog: StrayDog = StrayDog.new()
	dog.name = "StrayDog"
	dog.top_level = true
	parent.add_child(dog)
	dog.global_transform = Transform3D(Basis(Vector3.UP, yaw), beside)
	dog._build()
	dog._feed.collision_layer = 0
	if dog.multiplayer.is_server() and EndingFlags.is_dog_fed():
		dog._apply_state(State.FOLLOWING, beside, yaw)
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
	var stands: PackedFloat32Array = []
	for leg: StringName in DogGait.LEGS:
		_joints.append(_parts[leg].position)
		stands.append(_foot_of(_parts[leg] as MeshInstance3D))
	_gait = DogGait.new(_joints, stands)
	_voice = AudioStreamPlayer3D.new()
	_voice.name = "Voice"
	_voice.bus = Settings.BUS_SFX
	_voice.unit_size = 6.0
	_voice.max_distance = WHINE_REACH
	_voice.position = Vector3(0.0, 0.5, 0.3)
	add_child(_voice)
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
	_make_feeding(_feed)
	_build_pet()


## Feeding is seen: the tin is tipped over the bowl, and the dog wakes and gets up meanwhile.
func _make_feeding(point: RepairPoint) -> void:
	point.completed.connect(_on_fed)
	point.interactable().kneels = true
	point.interactable().keeps_progress = false
	point.moves(_wake, JobMotion.rhythm("tin_shake", 3, 0.35, 0.85))


func _build_pet() -> void:
	_pet = StaticBody3D.new()
	_pet.name = "Pet"
	_pet.collision_mask = 0
	_pet.collision_layer = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.45, 0.6, 0.95)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 0.4
	_pet.add_child(shape)
	add_child(_pet)
	var use: Interactable = Graybox.add_interactable(_pet, PET_PROMPT)
	use.hand = &"work"
	use.shows = _pet
	use.interacted.connect(func(_player: Player) -> void:
		if _pet.collision_layer != 0 and _petted_for <= 0.0:
			_apply_petted.rpc())


@rpc("authority", "call_local", "reliable")
func _apply_petted() -> void:
	if _petted_for <= 0.0:
		WorldSfx.play_at(self, "dog_happy", global_position + Vector3.UP * 0.5, -4.0, 1.0, 14.0)
	_petted_for = PET_SECONDS


## Every peer: how far it is awake while somebody feeds it. It lies again when they stop.
func _wake(share: float) -> void:
	if state != State.SLEEPING or _sleeping == null:
		return
	var up: float = smoothstep(WAKES_AT, 1.0, share)
	_sleeping.visible = share < WAKES_AT
	_walker.visible = share >= WAKES_AT
	_walker.position.y = -LIES_LOW * (1.0 - up)
	for leg: int in 4:
		_bend(leg, 1.25 * (1.0 - up), 0.0, 0.0)
	if _parts.has(&"Head"):
		_parts[&"Head"].rotation.x = lerpf(-0.35, 0.25, up)
	if _food != null:
		_food.visible = share > 0.55


## Every peer: half awake it lifts its head and looks at `at` (world), so far (0 to 1); at 0 it sleeps on. Only while it sleeps and
## nobody is feeding it (GrowlingDog).
func lift_head(share: float, at: Vector3) -> void:
	if state != State.SLEEPING or _sleeping == null:
		return
	_sleeping.visible = share <= 0.0
	_walker.visible = share > 0.0
	_walker.position.y = -LIES_LOW
	for leg: int in 4:
		_bend(leg, 1.25, 0.0, 0.0)
	if _parts.has(&"Head"):
		var to: Vector3 = to_local(at)
		_parts[&"Head"].rotation = Vector3(lerpf(0.45, -0.12, share), clampf(atan2(to.x, to.z), -1.3, 1.3) * share, 0.0)
	if share <= 0.0:
		_walker.position.y = 0.0
		if _parts.has(&"Head"):
			_parts[&"Head"].rotation = Vector3.ZERO


func is_being_fed() -> bool:
	return [_feed, _bowl_feed].any(func(point: RepairPoint) -> bool: return point != null and (point.interactable().progress > 0.0 or not point.interactable().holders().is_empty()))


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
	_make_feeding(_bowl_feed)


func get_state() -> Dictionary:
	return {"fed": state != State.SLEEPING}


## Host (a checkpoint): a dog that was fed is up and follows again; else it sleeps where it slept.
func set_state(saved: Dictionary) -> void:
	if multiplayer.is_server():
		var is_fed: bool = str(saved.get("fed", false)) == "true"
		_apply_state.rpc(State.FOLLOWING if is_fed else State.SLEEPING, _home.origin, _home.basis.get_euler().y)


## How far ahead of its joint the sole of a leg is, as it was modelled.
static func _foot_of(leg: MeshInstance3D) -> float:
	var lowest: float = leg.mesh.get_aabb().position.y + 0.03
	var sole: PackedFloat32Array = []
	for surface: int in leg.mesh.get_surface_count():
		for point: Vector3 in leg.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			if point.y < lowest:
				sole.append(point.z)
	sole.sort()
	return (sole[0] + sole[-1]) / 2.0


## The colours of our models are in the vertices; the PS1 material is told so.
static func _paint(mesh: MeshInstance3D) -> void:
	for surface: int in mesh.mesh.get_surface_count():
		var material: ShaderMaterial = mesh.get_active_material(surface) as ShaderMaterial
		if material != null:
			# A copy: PsxMaterial hands out one cached material for every mesh of the same source.
			var own: ShaderMaterial = material.duplicate() as ShaderMaterial
			own.set_shader_parameter(&"use_vertex_color", true)
			OwnPaint.give(mesh, surface, own)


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
	reset_physics_interpolation()
	_lost_for = 0.0
	_escaped = 0.0
	_whine_in = 0.0
	var awake: bool = state != State.SLEEPING
	if _sleeping != null:
		_sleeping.visible = not awake
	_walker.visible = awake
	_feed.collision_layer = 0 if awake or _sleeping == null else VehicleParts.LAYER
	if _bowl_feed != null:
		_bowl_feed.collision_layer = 0 if awake else VehicleParts.LAYER
	if _food != null:
		_food.visible = state == State.EATING
	_bite_in = 0.4
	_gait.stand(global_transform)


## Every peer: the tin of whoever feeds it goes over the bowl (over its nose, where there is no bowl near them).
func _process(delta: float) -> void:
	_petted_for = maxf(_petted_for - delta, 0.0)
	_pet.collision_layer = VehicleParts.LAYER if state in [State.FOLLOWING, State.WAITING] and _speed < STANDS else 0
	if state == State.EATING and _speed < 0.1:
		_bite_in -= delta
		if _bite_in <= 0.0:
			_bite_in = EAT_BITE_EVERY
			WorldSfx.play_at(self, "dog_eat", global_position + Vector3.UP * 0.2, -6.0, 1.0, 14.0)
	if state != State.SLEEPING:
		return
	for point: RepairPoint in [_feed, _bowl_feed]:
		if point == null or not point.motion.is_working():
			continue
		for player: Player in Graybox.players(get_tree()):
			if not is_food(player.inventory.held_item()) or player.global_position.distance_to(point.global_position) > HOLDER_NEAR:
				continue
			var over: Vector3 = _bowl_at if _bowl_at.is_finite() and player.global_position.distance_to(_bowl_at) < HOLDER_NEAR else point.global_position
			var tip: float = smoothstep(0.15, 0.4, point.motion.share) * TIN_TIP
			var side: Vector3 = (over - player.global_position).cross(Vector3.UP).normalized()
			player.animator.offer(Transform3D(Basis(side, -tip), over + Vector3.UP * TIN_UP), point.motion.share * 4.0)
			break


func _physics_process(delta: float) -> void:
	if state == State.SLEEPING:
		return
	if multiplayer.is_server():
		_host_step(delta)
		_send -= delta
		if _send <= 0.0:
			_send = SEND_EVERY
			_apply_pose.rpc(global_position, rotation.y, _speed, _sitting, int(state))
	else:
		# The pace comes from the host with the pose: the legs swing by it.
		var keep: float = 1.0 - exp(-12.0 * delta)
		if global_position.distance_to(_target_position) > FollowTrail.JUMP:
			global_position = _target_position
			reset_physics_interpolation()
		global_position = global_position.lerp(_target_position, keep)
		rotation.y = lerp_angle(rotation.y, _target_yaw, keep)
	_animate(delta)


func _host_step(delta: float) -> void:
	_note_trails(delta)
	var hunted: bool = danger.is_valid() and not escape.is_empty() and bool(danger.call())
	match state:
		State.EATING:
			if _goes_to_bowl(delta):
				return
			_eat_left -= delta
			if _eat_left <= 0.0:
				_apply_state.rpc(State.FOLLOWING, global_position, rotation.y)
		State.FOLLOWING:
			if hunted:
				_apply_state.rpc(State.FLEEING, global_position, rotation.y)
			else:
				_follow(delta)
		State.FLEEING:
			_flee(delta)
		State.WAITING:
			_wait(delta)
			if not hunted:
				# They have to do it all again from the bikes: it is with them once more.
				_apply_state.rpc(State.FOLLOWING, global_position, rotation.y)


## The way and the pace of everybody it could follow.
func _note_trails(delta: float) -> void:
	for player: Player in Graybox.players(get_tree()):
		var id: int = player.get_instance_id()
		if not _trails.has(id):
			_trails[id] = FollowTrail.new()
		var at: Vector3 = player.global_position
		_trails[id].note(at, not player.is_dead and absf(_ground_under(at, INF) - at.y) < 1.0, delta)


func _follow(delta: float) -> void:
	_target = _choose_target()
	if _target == null:
		_sitting = true
		_go(Vector3.ZERO, 0.0, delta)
		return
	var trail: FollowTrail = _trails[_target.get_instance_id()]
	var to: Vector3 = _flat(_target.global_position - global_position)
	var gap: float = to.length()
	_rejoin_in -= delta
	if _is_lost(gap, trail.index_near(global_position) >= 0, delta) and _rejoin_in <= 0.0:
		_rejoin_in = REJOIN_EVERY
		if _rejoin(trail):
			return
	var pace: float = pace_for(gap, trail.pace)
	_sitting = pace == 0.0 and _speed < 0.2 and gap > HEEL * 2.0
	var goal: Vector3 = trail.next_from(global_position)
	if goal.is_finite():
		_go(_flat(_beside(goal, trail) - global_position).normalized(), pace, delta)
	elif gap > 0.01:
		var way: Vector3 = _way_round(to / gap)
		_go(way, pace if way != Vector3.ZERO else 0.0, delta)


## One step along `way` (flat) at `pace`: it speeds up and brakes, turns that way and keeps its feet on the ground.
func _go(way: Vector3, pace: float, delta: float) -> void:
	_speed = move_toward(_speed, pace, ACCELERATION * delta)
	if way != Vector3.ZERO and _speed > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), minf(TURN_RATE * delta, 1.0))
	var next: Vector3 = global_position + way * _speed * delta
	next.y = move_toward(global_position.y, _ground_under(next, global_position.y), (CLIMB + _speed) * delta)
	global_position = next


## Beside a bike and not behind its wheel, where there is ground and nothing in the way.
func _beside(goal: Vector3, trail: FollowTrail) -> Vector3:
	var index: int = trail.index_near(global_position)
	if index < 0 or Vehicle.of_peer(_target.get_multiplayer_authority(), get_tree()) == null:
		return goal
	var along: Vector3 = _flat(goal - trail.points[index]).normalized()
	var spot: Vector3 = goal + along.cross(Vector3.UP) * BESIDE
	var up: Vector3 = Vector3.UP * CHEST
	if absf(_ground_under(spot, INF) - goal.y) > BESIDE_STEP or not _is_clear(goal + up, spot + up):
		return goal
	return spot


## Too far off, or somewhere their trail does not lead and not getting any nearer.
func _is_lost(gap: float, on_trail: bool, delta: float) -> bool:
	var stuck: bool = not on_trail and gap > LOST_FROM and gap > _last_gap - WALK * 0.5 * delta
	_lost_for = _lost_for + delta if stuck else maxf(_lost_for - delta, 0.0)
	_last_gap = gap
	return gap > LOST or _lost_for > LOST_SECONDS


## Behind them again, on the way they came or at their backs, if neither there nor here anybody is looking.
func _rejoin(trail: FollowTrail) -> bool:
	var team: Array[Player] = Graybox.players(get_tree())
	if CowSight.is_watched(team, global_position):
		return false
	var them: Vector3 = _target.global_position
	for spot: Vector3 in _places_behind(trail):
		var away: float = spot.distance_to(them)
		if away < REJOIN_FROM or away > REJOIN_TO or CowSight.is_watched(team, spot):
			continue
		var to: Vector3 = them - spot
		_apply_state.rpc(State.FOLLOWING, spot, atan2(to.x, to.z))
		return true
	return false


func _places_behind(trail: FollowTrail) -> PackedVector3Array:
	var places: PackedVector3Array = trail.points.duplicate()
	places.reverse()
	var up: Vector3 = Vector3.UP * CHEST
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8] as Array[float]:
		var spot: Vector3 = _target.global_position + _flat(_target.global_basis.z).normalized().rotated(Vector3.UP, turn) * (REJOIN_FROM + 1.0)
		spot.y = _ground_under(spot, INF)
		if is_finite(spot.y) and absf(spot.y - _target.global_position.y) < 2.0 and _is_clear(_target.global_position + up * 3.0, spot + up * 3.0):
			places.append(spot)
	return places


## Along the way out at full speed, ahead of everybody, to its end.
func _flee(delta: float) -> void:
	_sitting = false
	if _escaped == 0.0:
		_escaped = maxf(PathWalker.project(escape, global_position), 0.01)
	_escaped = minf(_escaped + _speed * delta, PathWalker.length(escape))
	var goal: Vector3 = PathWalker.point_at(escape, _escaped + 1.5)
	var to: Vector3 = _flat(goal - global_position)
	if _flat(escape[-1] - global_position).length() < 0.8:
		_apply_state.rpc(State.WAITING, global_position, rotation.y)
		return
	_go(to.normalized(), RUN, delta)


## The end of its way: it sits, looks at whoever is near and whines.
func _wait(delta: float) -> void:
	_sitting = true
	_speed = 0.0
	var near: Player = _choose_target()
	if near != null:
		var to: Vector3 = near.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(TURN_RATE * 0.4 * delta, 1.0))
	_whine_in -= delta
	if _whine_in <= 0.0:
		_whine_in = randf_range(WHINE_EVERY.x, WHINE_EVERY.y)
		_apply_whine.rpc(randi() % WHINES.size())


@rpc("authority", "call_local", "unreliable")
func _apply_whine(which: int) -> void:
	_voice.stream = WHINES[clampi(which, 0, WHINES.size() - 1)]
	_voice.play()


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)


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
	var from: Vector3 = global_position + Vector3.UP * CHEST
	for turn: float in WAY_TURNS:
		var way: Vector3 = ahead.rotated(Vector3.UP, turn)
		if _is_clear(from, from + way * LOOK_AHEAD):
			return way
	return Vector3.ZERO


func _is_clear(from: Vector3, to: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, BLOCK_MASK)
	query.exclude = [_feed.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## How fast it goes, `distance` metres from somebody who goes at `their_pace` (pure): with them at its heel's length, faster
## the further behind it is.
static func pace_for(distance: float, their_pace: float = 0.0) -> float:
	var moving: bool = their_pace > STANDS
	if distance <= HEEL:
		return their_pace * distance / HEEL if moving else 0.0
	return clampf((their_pace if moving else 0.0) + (distance - HEEL) * CATCH_UP, WALK, RUN)


## The nearest living player, but not a new one for every step.
func _choose_target() -> Player:
	var best: Player = null
	var best_distance: float = INF
	for player: Player in Graybox.players(get_tree()):
		if player.is_dead:
			continue
		var distance: float = player.global_position.distance_to(global_position) - (KEEP if player == _target else 0.0)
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
func _apply_pose(at: Vector3, yaw: float, speed: float, sitting: bool, in_state: int) -> void:
	if in_state != int(state):
		# It came into this level later than the change was told.
		_apply_state(in_state, at, yaw)
	_target_position = at
	_target_yaw = yaw
	_sitting = sitting
	_speed = speed


## The legs stand on the feet (DogGait), the head dips while it eats, the tail wags; sitting folds the hind legs.
func _animate(delta: float) -> void:
	_gait.advance(global_transform, delta)
	var pace: float = _gait.speed
	_sat = move_toward(_sat, 1.0 if _sitting and pace < STANDS else 0.0, delta / SITS_DOWN)
	# Running, it bounds: highest when all its feet are off the ground, its chest down as they land.
	var run: float = _gait.run_share()
	var beat: float = TAU * _gait.phase
	_walker.position.y = lerpf(maxf(sin(beat - 0.6), 0.0) * 0.09 * run, -SIT_LOW, _sat)
	_walker.rotation.x = lerpf(cos(beat - 0.6) * 0.08 * run, -SIT_TIP, _sat)
	# What the body does above them, the legs take back: a foot that is down stays down.
	var lifted: float = _walker.position.y * (1.0 - _sat)
	for leg: int in 4:
		var ahead: float = _gait.ahead[leg] + _walker.rotation.x * (1.0 - _sat)
		if leg >= DogGait.BACK_LEFT:
			ahead = lerpf(ahead, SIT_LEGS, _sat)
		else:
			ahead = lerpf(ahead, -SIT_TIP, _sat)
		_bend(leg, ahead, _gait.aside[leg] * (1.0 - _sat), lerpf(_gait.drawn_up[leg] - lifted, SIT_FRONT if leg < DogGait.BACK_LEFT else 0.0, _sat))
	var nod: float = sin(beat * (1.0 if pace > DogGait.GALLOPS_FROM else 2.0)) * 0.06 * minf(pace / WALK, 1.0)
	var eating: bool = state == State.EATING and _speed < 0.1
	if _parts.has(&"Head"):
		# Positive turns the nose down: into the food while it eats, a small nod with each step.
		_parts[&"Head"].rotation.x = 0.6 + sin(GameClock.msec() / 180.0) * 0.1 if eating else nod
	var is_glad: bool = _petted_for > 0.0
	if is_glad and _parts.has(&"Head"):
		# Into the hand, and up at them.
		_parts[&"Head"].rotation.x = -0.35 + sin(GameClock.msec() / 160.0) * 0.12
	if _parts.has(&"Tail"):
		_parts[&"Tail"].rotation.z = sin(GameClock.msec() / (55.0 if is_glad else 90.0)) * (0.7 if is_glad else (0.5 if eating or _speed > 0.5 else 0.25))


## A leg about its joint (the model faces +Z): the foot so far ahead and to the left, the leg drawn up by so much.
func _bend(leg: int, ahead: float, aside: float, up: float) -> void:
	var part: Node3D = _parts[DogGait.LEGS[leg]]
	part.rotation = Vector3(-ahead, 0.0, aside)
	part.position = _joints[leg] + part.basis.y * clampf(up, -0.02, 0.16)


func _send_state(peer: int) -> void:
	if multiplayer.is_server():
		_apply_state.rpc_id(peer, state, global_position, rotation.y)
