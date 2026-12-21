extends Node
## QA lab (not shipped): the farmer of chapter 2 chases a runner across the real farm, headless and fast, and the lab
## counts what a player would call a bug: he stands in a chase without having caught anybody, he presses into a wall
## without getting anywhere, he is inside the geometry.
##   godot --headless --fixed-fps 60 --path . res://tools/qa/farmer_chase.tscn -- runs=8 seconds=45 players=4 seed=1
## A runner sprints while stamina lasts (5.2 m/s), then walks (3.74 m/s), always to the place of the farm that is
## farthest from him and still near: the way a frightened player runs. `players` sets the size of the team the farmer
## is tuned for (the other players stand far off in the cages' corner and are left alone).

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SPRINT: float = 5.2
const WALK: float = 3.74
## Standing this slow for this long in a chase is a stall.
const STALL_SPEED: float = 0.6
const STALL_SECONDS: float = 0.5
## Wanting to move and pressing into something for this long is being stuck.
const STUCK_SECONDS: float = 1.5
const GOAL_EVERY: float = 2.5
const STARTS: Array[Vector3] = [
	Vector3(60.0, 0.1, -60.0), Vector3(84.0, 0.1, -36.0), Vector3(42.2, 0.1, -5.7), Vector3(60.0, 0.1, -20.0),
	Vector3(100.0, 0.1, -60.0), Vector3(33.0, 0.1, -26.0), Vector3(70.0, 0.1, -80.0), Vector3(90.0, 0.1, -90.0),
]

var _runs: int = 8
var _seconds: float = 45.0
var _players: int = 1
var _trace: bool = false
## How far he stands from the runner when the chase begins.
var _gap: float = 9.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _totals: Dictionary = {"stalls": 0, "stall_s": 0.0, "stuck": 0, "stuck_s": 0.0, "inside": 0, "caught": 0, "chase_s": 0.0, "windups": 0, "lost": 0, "too_fast_s": 0.0}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("runs="):
			_runs = arg.trim_prefix("runs=").to_int()
		elif arg.begins_with("seconds="):
			_seconds = arg.trim_prefix("seconds=").to_float()
		elif arg.begins_with("players="):
			_players = arg.trim_prefix("players=").to_int()
		elif arg.begins_with("gap="):
			_gap = arg.trim_prefix("gap=").to_float()
		elif arg == "trace":
			_trace = true
		elif arg.begins_with("seed="):
			_rng.seed = arg.trim_prefix("seed=").to_int()
	CutscenePlayer.enabled = false
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(Notebook.new())
	for run: int in _runs:
		await _one_run(run)
	print("CHASE TOTAL players=%d runs=%d %s" % [_players, _runs, _totals])
	get_tree().quit()


func _one_run(run: int) -> void:
	var level: Node3D = LEVEL.instantiate()
	add_child(level)
	var runner: Player = PLAYER.instantiate()
	add_child(runner)
	var extras: Array[Player] = []
	for index: int in _players - 1:
		var extra: Player = PLAYER.instantiate()
		extra.name = str(100 + index)
		extra.set_multiplayer_authority(100 + index)
		add_child(extra)
		extra.global_position = Vector3(14.0 + index * 1.5, 0.3, -100.0)
		extras.append(extra)
	var start: Vector3 = STARTS[run % STARTS.size()]
	runner.global_position = start + Vector3(0.0, 0.3, 0.0)
	for i: int in 6:
		await get_tree().physics_frame
	level.get(&"story").set_physics_process(false)
	var hunters: FarmHunters = level.get(&"hunters") as FarmHunters
	var farmer: FarmsteadFarmer = hunters.farmer
	var away: Vector3 = Vector3(_gap, 0.0, 0.0).rotated(Vector3.UP, _rng.randf() * TAU)
	hunters.wake_farmer(_ground(level, start + away))
	for extra: Player in extras:
		extra.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	# He has seen the runner: the chase is on.
	farmer.rotation.y = atan2(-(start - farmer.global_position).x, -(start - farmer.global_position).z)
	farmer.selector.current = 1
	farmer.set(&"_last_known", start)
	farmer._enter(Zorka.State.CHASE, 0.0)
	var map: RID = hunters.farmer_map
	var stamina: float = 100.0
	var exhausted: bool = false
	var path: PackedVector3Array = []
	var goal_in: float = 0.0
	var clock: float = 0.0
	var stall: float = 0.0
	var stuck: float = 0.0
	var last_at: Vector3 = farmer.global_position
	var was_windup: bool = false
	var carry: FarmCarry = level.get(&"carry") as FarmCarry
	var line: String = ""
	while clock < _seconds:
		await get_tree().physics_frame
		var delta: float = 1.0 / 60.0
		clock += delta
		if carry != null and carry.is_on():
			_totals["caught"] += 1
			line = "caught after %.1f s" % clock
			break
		# The runner.
		goal_in -= delta
		if goal_in <= 0.0 or path.size() < 2:
			goal_in = GOAL_EVERY
			path = NavigationServer3D.map_get_path(map, runner.global_position, _flee_goal(level, runner, farmer), true)
		var sprinting: bool = not exhausted and stamina > 0.0
		stamina = clampf(stamina + (-14.0 if sprinting else 20.0) * delta, 0.0, 100.0)
		exhausted = (exhausted or stamina <= 0.0) and stamina < 35.0
		runner.is_sprinting = sprinting
		var step: float = (SPRINT if sprinting else WALK) * delta
		while step > 0.0 and path.size() >= 2:
			var to: Vector3 = path[1]
			var flat: Vector3 = (to - runner.global_position)
			if flat.length() <= step:
				runner.global_position = to + Vector3.UP * 0.05
				step -= flat.length()
				path.remove_at(0)
			else:
				runner.global_position += flat.normalized() * step
				step = 0.0
		runner.velocity = Vector3.ZERO
		# The farmer.
		var hunting: bool = farmer.state == Zorka.State.CHASE
		if farmer.state == Zorka.State.WINDUP and not was_windup:
			_totals["windups"] += 1
		was_windup = farmer.state == Zorka.State.WINDUP
		var moved: float = Vector2(farmer.global_position.x - last_at.x, farmer.global_position.z - last_at.z).length() / delta
		last_at = farmer.global_position
		if farmer.is_hunting():
			_totals["chase_s"] += delta
		# Faster over the ground than his own lunge, and not carrying anybody: something pushes him.
		if moved > farmer.charge_speed * 1.25 + 0.5 and not (carry != null and carry.is_on()):
			_totals["too_fast_s"] += delta
		if farmer.is_hunting() and moved < STALL_SPEED and farmer.global_position.distance_to(runner.global_position) > FarmsteadFarmer.ARMS:
			stall += delta
		else:
			if stall >= STALL_SECONDS:
				_totals["stalls"] += 1
				_totals["stall_s"] += stall
				print("  run %d t=%.1f STALL %.1f s at %s state %s gap %.1f" % [run, clock, stall, farmer.global_position.snapped(Vector3.ONE * 0.1), Zorka.State.keys()[farmer.state], farmer.global_position.distance_to(runner.global_position)])
			stall = 0.0
		var wants: bool = Vector2(farmer.velocity.x, farmer.velocity.z).length() > 1.0
		if wants and moved < 0.4:
			stuck += delta
		else:
			if stuck >= STUCK_SECONDS:
				_totals["stuck"] += 1
				_totals["stuck_s"] += stuck
				print("  run %d t=%.1f STUCK %.1f s at %s state %s" % [run, clock, stuck, farmer.global_position.snapped(Vector3.ONE * 0.1), Zorka.State.keys()[farmer.state]])
			stuck = 0.0
		if _trace and (int(clock * 60.0) % 60 == 0 or farmer.global_position.distance_to(runner.global_position) < 4.5):
			print("    t=%.2f lunge %s gap %.1f farmer %.1f m/s %s team %d chase_speed %.1f runner %s vel %s at %s" % [clock, farmer.is_lunging(), farmer.global_position.distance_to(runner.global_position), moved, Zorka.State.keys()[farmer.state], farmer.team, farmer.chase_speed, "sprint" if sprinting else "walk", farmer.velocity.snapped(Vector3.ONE * 0.1), farmer.global_position.snapped(Vector3.ONE * 0.01)])
		if int(clock * 60.0) % 30 == 0 and _is_inside(farmer):
			_totals["inside"] += 1
			print("  run %d t=%.1f INSIDE geometry at %s" % [run, clock, farmer.global_position.snapped(Vector3.ONE * 0.1)])
		if not hunting and farmer.state == Zorka.State.SEARCH and line == "":
			_totals["lost"] += 1
			line = "lost him at %.1f s" % clock
	print("run %d from %s: %s, chase %.1f s" % [run, start, line if line != "" else "still running", clock])
	runner.queue_free()
	for extra: Player in extras:
		extra.queue_free()
	level.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame


## Among the places of the farm near the runner, the one he reaches farthest ahead of the farmer by the real ways,
## never by a way that passes him: the way a player who knows the farm runs.
func _flee_goal(level: Node3D, runner: Player, farmer: FarmsteadFarmer) -> Vector3:
	var map: RID = (level.get(&"hunters") as FarmHunters).farmer_map
	var best: Vector3 = runner.global_position
	var best_score: float = -INF
	var gap: float = runner.global_position.distance_to(farmer.global_position)
	for node: Node in level.get_tree().get_nodes_in_group(FarmFarmer.POINTS):
		var at: Vector3 = (node as Node3D).global_position
		var mine: float = at.distance_to(runner.global_position)
		if mine < 8.0 or mine > 50.0:
			continue
		var way: PackedVector3Array = NavigationServer3D.map_get_path(map, runner.global_position, at, true)
		if way.size() < 2 or way[-1].distance_to(at) > 2.0:
			continue
		var passes: bool = false
		var length: float = 0.0
		for index: int in range(1, way.size()):
			length += way[index].distance_to(way[index - 1])
			if way[index].distance_to(farmer.global_position) < maxf(gap * 0.7, 3.0):
				passes = true
		if passes:
			continue
		var his: PackedVector3Array = NavigationServer3D.map_get_path(map, farmer.global_position, at, true)
		var his_length: float = 0.0
		for index: int in range(1, his.size()):
			his_length += his[index].distance_to(his[index - 1])
		var score: float = his_length - length * 0.5 + _rng.randf() * 3.0
		if score > best_score:
			best_score = score
			best = at
	return best


func _ground(level: Node3D, at: Vector3) -> Vector3:
	var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 5.0, 1))
	return (hit["position"] as Vector3) + Vector3.UP * 0.05 if not hit.is_empty() else at


## His body overlaps something solid of the world.
func _is_inside(farmer: FarmsteadFarmer) -> bool:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = FarmsteadFarmer.GIRTH / 2.0 - 0.06
	shape.height = 1.2
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, farmer.global_position + Vector3.UP * 0.9)
	query.collision_mask = 1
	query.exclude = [farmer.get_rid()]
	for hit: Dictionary in farmer.get_world_3d().direct_space_state.intersect_shape(query, 4):
		var body: Node = hit["collider"] as Node
		if body is Player or (body != null and body.get_parent() is Door):
			continue
		return true
	return false
