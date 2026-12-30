class_name N2Escape
extends Node
## The escape timeline of chapter 2 (docs/story/NEW_MECHANICS.md M11.7), host only. From the moment the engine runs the
## farmer walks to the kill point K at 3.6 m/s by navigation (a puppet now: his AI is parked); the cow appears at the
## north fence when he is within 12 m of K, or the car leaves the shed, or 20 s have passed; bell, bellow, a straight
## charge that breaks the planks; she gores him at K; she stands over the body for 2 s; then the chase may begin.
## Players keep control the whole time. A living player on foot who comes within 10 m of her afterwards is charged.

signal cow_appeared
signal killed
signal finished

enum Stage { IDLE, WALKING, COW_COMING, CHARGING, STANDING, DONE }

const HUNT_RANGE: float = 10.0
const CATCH_RANGE: float = 2.0
const HUNT_SPEED: float = 6.0
const FARMER_STAND_RANGE: float = 1.2

var stage: Stage = Stage.IDLE
var since_running: float = 0.0
var monsters: N2Monsters
var repair: N2Repair
var compound: N2Compound
var narrator: StoryNarrator
var level: Node3D

var _stand_left: float = 0.0
var _hunted: Player


func setup(level_node: Node3D, n2_monsters: N2Monsters, n2_repair: N2Repair, n2_compound: N2Compound, story_narrator: StoryNarrator) -> void:
	level = level_node
	monsters = n2_monsters
	repair = n2_repair
	compound = n2_compound
	narrator = story_narrator
	monsters.cow.script_reached.connect(_on_cow_reached)


## Host: the engine is running; the farmer is sent to K. He must be awake (the story reveals him before this).
func begin() -> void:
	if not multiplayer.is_server() or stage != Stage.IDLE:
		return
	stage = Stage.WALKING
	since_running = 0.0
	var farmer: FarmFarmer = monsters.farmer
	if not farmer.is_active:
		monsters.wake_farmer(Vector3(36.5, 0.05, -55.5))
	# His AI is parked: from now on he only walks to K.
	farmer.process_mode = Node.PROCESS_MODE_DISABLED


func reset() -> void:
	stage = Stage.IDLE
	since_running = 0.0
	_hunted = null
	if monsters != null and multiplayer.is_server():
		monsters.farmer.process_mode = Node.PROCESS_MODE_INHERIT


func is_done() -> bool:
	return stage == Stage.DONE


func tick(delta: float) -> void:
	if not multiplayer.is_server():
		return
	match stage:
		Stage.WALKING:
			since_running += delta
			_walk_farmer(delta)
			if N2Rules.cow_should_appear(since_running, _farmer_to_kill(), not N2Rules.car_in_shed(repair.vehicle.global_position)):
				_appear()
		Stage.COW_COMING:
			_walk_farmer(delta)
		Stage.CHARGING:
			_walk_farmer(delta)
		Stage.STANDING:
			_stand_left -= delta
			if _stand_left <= 0.0:
				stage = Stage.DONE
				finished.emit()
		Stage.DONE:
			_guard_body()


func _farmer_to_kill() -> float:
	return monsters.farmer.global_position.distance_to(N2Rules.KILL_POINT)


## The farmer follows the navigation path to K at his hurry pace and then waits there, looking at the fence.
func _walk_farmer(delta: float) -> void:
	var farmer: FarmFarmer = monsters.farmer
	var here: Vector3 = farmer.global_position
	if Vector2(here.x - N2Rules.KILL_POINT.x, here.z - N2Rules.KILL_POINT.z).length() <= FARMER_STAND_RANGE:
		_push(farmer, Zorka.State.ALERT)
		return
	var next: Vector3 = _next_waypoint(here)
	var to_next: Vector3 = next - here
	to_next.y = 0.0
	if to_next.length() > 0.01:
		farmer.rotation.y = N2Cow.yaw_for(to_next)
		farmer.global_position = here + to_next.normalized() * minf(N2Rules.FARMER_KILL_WALK_SPEED * delta, to_next.length())
		farmer.global_position.y = next.y
	farmer.bell_ringing = false
	_push(farmer, Zorka.State.CHASE)


func _next_waypoint(here: Vector3) -> Vector3:
	var path: PackedVector3Array = NavigationServer3D.map_get_path(monsters.farmer_map, here, N2Rules.KILL_POINT, true)
	for point: Vector3 in path:
		if Vector2(point.x - here.x, point.z - here.z).length() > 0.4:
			return point
	return N2Rules.KILL_POINT


func _push(farmer: FarmFarmer, farmer_state: Zorka.State) -> void:
	farmer.state = farmer_state
	farmer._apply_pose.rpc(farmer.global_transform, farmer_state, false)


func _appear() -> void:
	stage = Stage.COW_COMING
	var cow: N2Cow = monsters.cow
	cow.appear_at(N2Rules.COW_ENTRY, Vector3(0.0, 0.0, 1.0))
	cow.scripted_charge(N2Rules.KILL_POINT, N2Rules.COW_CHARGE_SPEED, true)
	cow.mark_action(N2Rules.KILL_ACTION_SECONDS)
	cow_appeared.emit()
	# The planks give way as she starts her charge.
	get_tree().create_timer(Zorka.SCRIPT_WINDUP_SECONDS, false).timeout.connect(_on_charge_started)


func _on_charge_started() -> void:
	stage = Stage.CHARGING
	compound.north_planks.break_down()


## The cow got to a point: the kill at K, or the end of a charge at a player on foot.
func _on_cow_reached() -> void:
	if not multiplayer.is_server():
		return
	if stage == Stage.CHARGING or stage == Stage.COW_COMING:
		_kill_farmer()
	elif stage == Stage.DONE and _hunted != null:
		_end_hunt()


func _kill_farmer() -> void:
	_apply_kill.rpc()
	NoiseSystem.report(N2Rules.KILL_POINT, 40.0, NoiseSystem.Kind.ITEM)
	CutscenePlayer.play_story_scene(level, N2Scenes.FARMER_KILL, {"at": N2Rules.KILL_POINT})
	stage = Stage.STANDING
	_stand_left = N2Rules.KILL_STAND_SECONDS
	monsters.cow.release_script()
	killed.emit()
	if narrator != null:
		narrator.player_line("N2_GRP_020", N2Rules.KILL_POINT)


## On every peer: the farmer falls and stays down (his body is the body), the blood.
@rpc("authority", "call_local", "reliable")
func _apply_kill() -> void:
	var farmer: FarmFarmer = monsters.farmer
	farmer.process_mode = Node.PROCESS_MODE_DISABLED
	farmer.collision_layer = 0
	monsters.farmer_filmable.active = false
	var tween: Tween = create_tween()
	tween.tween_property(farmer, "rotation:x", -PI / 2.0, 0.5)
	Vfx.burst(level, N2Rules.KILL_POINT + Vector3.UP, Color(0.5, 0.02, 0.02), 40, 5.0, 0.09)
	Sfx.play_at(level, "hit_wood", N2Rules.KILL_POINT, 3.0, 0.7, 50.0)


# ---- after the kill ---------------------------------------------------------------------------------

## A living player on foot near her body is charged; one aboard the car is not her business yet.
func _guard_body() -> void:
	if _hunted != null or monsters.cow.mode == N2Cow.Mode.SCRIPT:
		return
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null or player.is_dead or player.vehicle != null:
			continue
		if player.global_position.distance_to(monsters.cow.global_position) <= HUNT_RANGE:
			_hunted = player
			monsters.cow.scripted_charge(player.global_position, HUNT_SPEED, false)
			return


## The charge at a player on foot ended (the real script gores whoever it reaches): she stands again.
func _end_hunt() -> void:
	_hunted = null
	monsters.cow.release_script()
