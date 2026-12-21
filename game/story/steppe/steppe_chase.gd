class_name SteppeChase
extends Node
## Chapter 1, the chase from the bikes to the farm (owner, 2026-12-22). When the last of the team sits on a bike again
## after the tape, the cow behind them comes running down the road; the street lamps burst as she passes under them. On
## a bike she cannot quite get them: she keeps a few metres behind whoever is last (`ChaseRubber`), and whoever stops
## is hers. Near the herd she is gone from behind them; when the last of them is ~10 m from the herd she bursts out of
## its far end, changes once more (stage 3.5: her tentacle form with four huge 5 m flesh legs), throws the cows in her
## way aside (`HerdScatter`) and comes for them. "Turn right" shows: they ride down into the corn, she comes after them
## through it, and the story ends the chapter at the farm. The host decides everything; every peer sees it by RPC.

signal caught(player: Player)

## HELD: she has one of them and the story plays the kill; the chase goes on afterwards (`resume`) or is over.
enum Phase { READY, ROAD, AHEAD, BURST, RUN, HELD, DONE }

## She keeps this far behind the last rider, closes up this quickly when she is farther (gain per metre), never eases
## off by more than this, and never runs faster than this (m/s).
const GAP: float = 10.0
const GAIN: float = 0.6
const MAX_BOOST: float = 7.0
const MAX_EASE: float = 4.0
const TOP_SPEED: float = 16.0
const MIN_SPEED: float = 3.0
## A rider slower than this for this long has stopped: she runs at them at LUNGE_SPEED.
const STOP_SPEED: float = 1.2
const STOP_GRACE: float = 0.7
const LUNGE_SPEED: float = 12.0
const CATCH_REACH: float = 2.0
## Where she comes from when she is not already in sight: this far behind the last of them, along the road.
const START_BEHIND: float = 45.0
## A lamp bursts when she passes this near under it (flat metres).
const LAMP_REACH: float = 6.0
## She is gone from behind them once the first of them is this near the herd and nobody looks at her (or at the burst).
const LEAVE_NEAR_HERD: float = 50.0
## She bursts out of the herd when the last of them is this near to its nearest cow on the road, or to the turn into the
## field (the road turns off about 20 m before the first cow of the herd), or is already down off the road.
const HERD_NEAR: float = 10.0
## Off the road within this far of the turn counts as having turned off.
const TURN_AREA: float = 60.0
## Beyond the far end of the herd, along the road.
const BURST_BEYOND: float = 6.0
## Her legs grab at a cow she throws for so long.
const GRAB_SECONDS: float = 0.35
const HINT: String = "FR_HINT_TURN_RIGHT"

var phase: Phase = Phase.READY
var cow: N1Zorka
var stage: CowStage
var scatter: HerdScatter
var herd: Array[HerdCow] = []
var narrator: StoryNarrator
## Where the road turns off to the right, down into the field.
var turn: Vector3 = Vector3.INF
## The one she runs after now (the last of them, the nearest to her).
var prey: Player
## For tests and the bot.
var lamps_burst: int = 0
var run_time: float = 0.0

var _rubber: ChaseRubber = ChaseRubber.new()
var _clock: float = 0.0
var _stopped_for: float = 0.0
var _lamps: Array[Node3D] = []
var _burst: Dictionary[int, bool] = {}
var _held_from: Phase = Phase.ROAD


static func create(parent: Node, the_cow: N1Zorka, the_stage: CowStage, the_scatter: HerdScatter, the_narrator: StoryNarrator, steppe: Node3D) -> SteppeChase:
	var chase: SteppeChase = SteppeChase.new()
	# Named before it is added: it has RPCs (docs/PROJECT_CONTEXT.md, language session).
	chase.name = "Chase"
	chase.cow = the_cow
	chase.stage = the_stage
	chase.scatter = the_scatter
	chase.herd = the_scatter.herd
	chase.narrator = the_narrator
	chase._rubber.desired_gap = GAP
	chase._rubber.gain = GAIN
	chase._rubber.max_boost = MAX_BOOST
	chase._rubber.max_ease = MAX_EASE
	chase._rubber.top_speed = TOP_SPEED
	chase._rubber.min_speed = MIN_SPEED
	chase._find_lamps(steppe)
	parent.add_child(chase)
	return chase


func is_on() -> bool:
	return phase in [Phase.ROAD, Phase.AHEAD, Phase.BURST, Phase.RUN, Phase.HELD]


## Whether the last of them who can is on a bike: every living one rides, or at least one does and no whole bike is
## left free (one of them was wrecked).
static func all_riding(team: Array[Player], tree: SceneTree) -> bool:
	var living: Array[Player] = team.filter(func(player: Player) -> bool: return not player.is_dead)
	var riding: Array[Player] = living.filter(
		func(player: Player) -> bool: return Vehicle.of_peer(player.get_multiplayer_authority(), tree) != null)
	if living.is_empty() or riding.is_empty():
		return false
	if riding.size() == living.size():
		return true
	for node: Node in tree.get_nodes_in_group(&"vehicles"):
		var bike: Vehicle = node as Vehicle
		if bike != null and bike.kind == Vehicle.Kind.BIKE and not bike.is_wrecked and bike.occupants.count(0) == bike.occupants.size():
			return false
	return true


## Host: she comes. From where she stands if she is in the world (the silhouette behind them), else from behind them.
func begin(team: Array[Player]) -> bool:
	if phase != Phase.READY or team.is_empty():
		return false
	var last: Player = _last_on_the_road(team)
	if not cow.visible:
		var behind: Vector3 = _on_ground(last.global_position + Vector3(-START_BEHIND, 0.0, 0.0))
		stage.cut_to(behind, last.global_position)
	stage.let_go()
	cow.is_calm = false
	cow.x_limit = INF
	cow.voice.speak(&"cow_roar")
	scatter.remember()
	phase = Phase.ROAD
	_clock = 0.0
	_stopped_for = 0.0
	run_time = 0.0
	return true


## Host, every tick of the story while `is_on()`.
func tick(delta: float, team: Array[Player]) -> void:
	_clock += delta
	var living: Array[Player] = team.filter(func(player: Player) -> bool: return not player.is_dead)
	if living.is_empty():
		return
	match phase:
		Phase.ROAD:
			_hunt(delta, living)
			_burst_lamps()
			if _at_the_herd(living):
				_burst_out(living)
			elif _near_herd(living, LEAVE_NEAR_HERD, true) and not stage.is_watched(living, cow.global_position):
				_leave_the_road()
		Phase.AHEAD:
			if _at_the_herd(living):
				_burst_out(living)
		Phase.BURST:
			# She keeps coming at a trot while she changes (and so stays on the hunt, never healing back to a cow); the
			# herd she trots through is thrown aside already.
			cow.drive_to(_nearest(living, cow.global_position).global_position, Zorka.TROT_SPEED + 1.0)
			var shoved: HerdCow = scatter.scatter_around()
			if shoved != null:
				_grab(shoved)
			if cow.is_in_tentacle_form():
				phase = Phase.RUN
				stage.let_go()
		Phase.RUN:
			run_time += delta
			_hunt(delta, living)
			var flung: HerdCow = scatter.scatter_around()
			if flung != null:
				_grab(flung)


## Host: it is over (they are at the farm, or she has one of them).
func end() -> void:
	if is_on():
		phase = Phase.DONE
		cow.hold()
		stage.leave()


## Host: after a kill the team survives (the story waited over the body), she goes on as she was.
func resume() -> void:
	if phase != Phase.HELD:
		return
	phase = _held_from
	stage.let_go()
	cow.is_calm = false
	_stopped_for = 0.0


## Host: as before it began (a retry, behind the black card): the herd stands, the lamps burn, she is her own cow.
func reset() -> void:
	phase = Phase.READY
	prey = null
	run_time = 0.0
	lamps_burst = 0
	_burst.clear()
	cow.set_leg_length(0.0)
	cow.set_combat(false, false)
	scatter.reset()
	_relight.rpc()


# ---- the run ------------------------------------------------------------------------------------------------

## She runs after the one nearest to her: a few metres behind a rider, and at whoever stops.
func _hunt(delta: float, team: Array[Player]) -> void:
	prey = _nearest(team, cow.global_position)
	var apart: Vector3 = prey.global_position - cow.global_position
	var gap: float = Vector2(apart.x, apart.z).length()
	var speed: float = speed_of(prey)
	_stopped_for = _stopped_for + delta if speed < STOP_SPEED else 0.0
	cow.drive_to(prey.global_position, pace_for(speed, gap, _stopped_for))
	if gap < CATCH_REACH and absf(apart.y) < 2.5:
		_catch(prey)


## Her speed after one who goes at `speed` and is `gap` metres ahead of her, who has been stopped for `stopped_for` s.
func pace_for(speed: float, gap: float, stopped_for: float) -> float:
	return LUNGE_SPEED if stopped_for >= STOP_GRACE else _rubber.speed_for(speed, gap)


## How fast a player goes: the bike's speed when riding, else the body's.
func speed_of(player: Player) -> float:
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if ride != null:
		return absf(ride.speed)
	return Vector2(player.velocity.x, player.velocity.z).length()


func _catch(player: Player) -> void:
	_held_from = phase
	phase = Phase.HELD
	cow.hold()
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if ride != null:
		ride.dismount_to_walk(player.get_multiplayer_authority())
	caught.emit(player)


# ---- the herd -------------------------------------------------------------------------------------------------

## The last of them has come to the herd: near its first cow or the turn, or down off the road already.
func _at_the_herd(team: Array[Player]) -> bool:
	# Down off the road near the turn (not off the embankment anywhere on the way).
	var near_turn: Callable = func(player: Player) -> bool: return not turn.is_finite() or _flat(player.global_position - turn) < TURN_AREA
	if team.any(func(player: Player) -> bool: return player.global_position.y < HerdScatter.ROAD_HEIGHT - 1.0 and near_turn.call(player)):
		return true
	if turn.is_finite() and team.all(func(player: Player) -> bool: return _flat(player.global_position - turn) < HERD_NEAR):
		return true
	return _near_herd(team, HERD_NEAR, false)


## Host: a peer joined in the middle of it: the lamps that are dark, her legs, and where the herd is now.
func send_state(peer_id: int) -> void:
	if phase == Phase.READY:
		return
	_dark_lamps.rpc_id(peer_id, PackedInt32Array(_burst.keys()))
	cow._apply_leg_length.rpc_id(peer_id, cow.leg_length)
	scatter.send_state(peer_id)


## Every peer: these lamps are dark already (a joining peer), without a flash or a sound.
@rpc("authority", "call_remote", "reliable")
func _dark_lamps(indices: PackedInt32Array) -> void:
	for index: int in indices:
		if index < 0 or index >= _lamps.size():
			continue
		for node: Node in _lamps[index].find_children("*", "Light3D", true, false):
			var light: Light3D = node as Light3D
			light.set_process(false)
			if not light.has_meta(&"lit_energy"):
				light.set_meta(&"lit_energy", light.light_energy)
			light.visible = false


## Whether the first (`any`) or the last of them is this near to the herd on the road.
func _near_herd(team: Array[Player], reach: float, any: bool) -> bool:
	var near: Callable = func(player: Player) -> bool:
		return _road_herd().any(func(one: HerdCow) -> bool: return _flat(one.global_position - player.global_position) < reach)
	return team.any(near) if any else team.all(near)


## She is gone from the road behind them, unseen.
func _leave_the_road() -> void:
	cow.hold()
	stage.cut()
	phase = Phase.AHEAD


## Out of the far end of the herd: she changes into her tentacle form with the huge legs, and "turn right" shows.
func _burst_out(team: Array[Player]) -> void:
	var last: Player = _last_on_the_road(team)
	var far_end: Vector3 = _far_end_of_the_herd(last.global_position)
	stage.cut_to(far_end, last.global_position)
	cow.hold()
	cow.combat_enabled = true
	cow.set_combat(true, true)
	cow.set_leg_length(Zorka.GIANT_LEGS)
	cow.voice.speak(&"cow_roar", far_end + Vector3.UP)
	if Notebook.current != null:
		Notebook.current.give_hint(HINT)
	if narrator != null:
		narrator.message(HINT)
	phase = Phase.BURST


## The herd cow on the road farthest from `from`, and a few metres beyond it, on the ground.
func _far_end_of_the_herd(from: Vector3) -> Vector3:
	var far: HerdCow = null
	for one: HerdCow in _road_herd():
		if far == null or _flat(one.global_position - from) > _flat(far.global_position - from):
			far = one
	if far == null:
		return _on_ground(from + Vector3(40.0, 0.0, 0.0))
	var away: Vector3 = (far.global_position - from) * Vector3(1.0, 0.0, 1.0)
	return _on_ground(far.global_position + away.normalized() * BURST_BEYOND)


func _road_herd() -> Array[HerdCow]:
	return herd.filter(func(one: HerdCow) -> bool: return one.global_position.y >= HerdScatter.ROAD_HEIGHT)


## Her legs grab at the cow she throws, for a moment.
func _grab(one: HerdCow) -> void:
	cow.reach_for(one)
	await get_tree().create_timer(GRAB_SECONDS).timeout
	if is_inside_tree() and is_instance_valid(cow):
		cow.retract()


# ---- the lamps ----------------------------------------------------------------------------------------------

## The street lamps along the road: the light anchors of the model that hold a light.
func _find_lamps(steppe: Node3D) -> void:
	if steppe == null:
		return
	for node: Node in steppe.find_children("light_s_*", "Node3D", true, false):
		if not node.find_children("*", "Light3D", true, false).is_empty():
			_lamps.append(node as Node3D)


func lamp_count() -> int:
	return _lamps.size()


## Host: each lamp she runs under bursts, once.
func _burst_lamps() -> void:
	for index: int in _lamps.size():
		if _burst.has(index):
			continue
		if _flat(_lamps[index].global_position - cow.global_position) < LAMP_REACH:
			_burst[index] = true
			lamps_burst += 1
			_burst_lamp.rpc(index)


## Every peer: a flash, the glass, and the lamp is dark.
@rpc("authority", "call_local", "reliable")
func _burst_lamp(index: int) -> void:
	if index < 0 or index >= _lamps.size():
		return
	var lamp: Node3D = _lamps[index]
	Sfx.play_at(lamp, "glass_break", lamp.global_position, 6.0, randf_range(0.9, 1.1), 60.0)
	for node: Node in lamp.find_children("*", "Light3D", true, false):
		var light: Light3D = node as Light3D
		light.set_process(false)
		if not light.has_meta(&"lit_energy"):
			light.set_meta(&"lit_energy", light.light_energy)
		var flash: Tween = light.create_tween()
		flash.tween_property(light, "light_energy", light.light_energy * 4.0, 0.06)
		flash.tween_property(light, "light_energy", 0.0, 0.12)
		flash.tween_callback(func() -> void: light.visible = false)
	_sparks(lamp)


## A spray of sparks falling from the lamp.
func _sparks(lamp: Node3D) -> void:
	var sparks: CPUParticles3D = CPUParticles3D.new()
	sparks.one_shot = true
	sparks.amount = 24
	sparks.lifetime = 0.9
	sparks.explosiveness = 0.95
	sparks.direction = Vector3.DOWN
	sparks.spread = 60.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 5.0
	sparks.gravity = Vector3(0.0, -9.8, 0.0)
	var dot: QuadMesh = QuadMesh.new()
	dot.size = Vector2.ONE * 0.06
	var hot: StandardMaterial3D = StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.85, 0.5)
	# The particles' own billboard keeps each spark its size.
	hot.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dot.material = hot
	sparks.mesh = dot
	lamp.add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)


@rpc("authority", "call_local", "reliable")
func _relight() -> void:
	for lamp: Node3D in _lamps:
		for node: Node in lamp.find_children("*", "Light3D", true, false):
			var light: Light3D = node as Light3D
			light.visible = true
			light.light_energy = float(light.get_meta(&"lit_energy", light.light_energy))
			light.set_process(true)


# ---- helpers --------------------------------------------------------------------------------------------------

## The one of them farthest back along the road (the least x: the road and the team go towards +x).
static func _last_on_the_road(team: Array[Player]) -> Player:
	var last: Player = team[0]
	for player: Player in team:
		if player.global_position.x < last.global_position.x:
			last = player
	return last


static func _nearest(team: Array[Player], at: Vector3) -> Player:
	var best: Player = team[0]
	for player: Player in team:
		if _flat(player.global_position - at) < _flat(best.global_position - at):
			best = player
	return best


static func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


## The ground under a point (or the point itself where there is none).
func _on_ground(at: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 20.0, at + Vector3.DOWN * 30.0, 1)
	ray.exclude = [cow.get_rid()]
	var hit: Dictionary = cow.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] as Vector3 if not hit.is_empty() else at
