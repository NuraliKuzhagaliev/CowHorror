class_name HerdStampede
extends Node
## Chapter 1, the herd on the road (owner, 2026-12-21: "there is no moment of fear with the cow at all: she just appears,
## comes running from nowhere and does not run after you"). One of the herd is her: it flickers between a cow and
## her, she breaks out, the cows in her way are thrown aside and the others shy off, and she runs the team down through
## the trampled strip and into the corn. Whether she gets somebody depends on how soon they run and how well: she is a
## little faster than a walk and slower than a sprint for a small team, about a sprint for four. Deep in the corn she
## loses them. The host decides everything; every peer plays the flicker, the throws and the shying by RPC.
## Also her flicker at the watch points: she is there, she is looked at, and she flickers out in front of their eyes.

signal caught(player: Player)

enum Phase { READY, TURNING, RUNNING, DONE }

## Full speed for four living players (m/s); a smaller team meets her at `DifficultyTable.pace_for` of it: solo 5.1,
## just under a sprint (5.2).
const SPEED: float = 6.8
## The herd cow that turns out to be her flickers this long before she breaks out.
const TURN_SECONDS: float = 1.4
## She picks the herd cow on the road at least this far from the team and at most this far.
const FROM_NEAR: float = 22.0
const FROM_FAR: float = 48.0
## The herd stands on the embankment above this height (the road); the cows below are in the field.
const ROAD_HEIGHT: float = 4.5
## A cow this far ahead of her and this near her line is thrown aside.
const TOSS_AHEAD: float = 3.2
const TOSS_SIDE: float = 2.4
## Thrown this far, this high, and lying this long before it gets up.
const TOSS_METRES: float = 4.5
const TOSS_HEIGHT: float = 1.3
const TOSS_SECONDS: float = 0.75
const LIE_SECONDS: float = 3.0
const GET_UP_SECONDS: float = 0.9
const LYING_LIFT: float = 0.55
## Cows nearer than this to her as she passes shy away (and moo).
const SHY_REACH: float = 9.0
const SHY_METRES: float = 3.5
const SHY_SECONDS: float = 1.3
const CATCH_REACH: float = 1.7
## Running and not this far on in so long: she is held by something and gives up.
const STUCK_SECONDS: float = 4.0
const STUCK_METRES: float = 2.0
## From the edge of the field the herd on the road is farther off.
const FROM_FIELD: float = 80.0
## She gives up when the one she runs after is this far into the corn (z of the world), or after so long.
const RUN_LIMIT: float = 40.0
## Flicker at a watch point: after she was looked at so long; blinks over so many seconds.
const FLICKER_AFTER: float = 2.6
const FLICKER_SECONDS: float = 0.9
const FLICKER_BLINKS: Array[float] = [0.0, 0.12, 0.2, 0.34, 0.42, 0.58, 0.64, 0.78]

var phase: Phase = Phase.READY
var cow: N1Zorka
var stage: CowStage
var herd: Array[HerdCow] = []
## The z past which the hunted one is lost to her in the corn.
var corn_line: float = INF
## For tests and the bot: how many cows were thrown, how many shied, how long the run lasted.
var thrown: int = 0
var shied: int = 0
var run_time: float = 0.0
var prey: Player

var _she: HerdCow
var _clock: float = 0.0
var _done_with: Dictionary[HerdCow, bool] = {}
var _homes: Dictionary[NodePath, Transform3D] = {}
var _pace: float = 1.0
var _stuck_for: float = 0.0
var _stuck_at: Vector3 = Vector3.ZERO


static func create(parent: Node, the_cow: N1Zorka, the_stage: CowStage, the_herd: Array[HerdCow]) -> HerdStampede:
	var stampede: HerdStampede = HerdStampede.new()
	# Named before it is added: it has RPCs (docs/PROJECT_CONTEXT.md, language session).
	stampede.name = "Stampede"
	stampede.cow = the_cow
	stampede.stage = the_stage
	stampede.herd = the_herd
	parent.add_child(stampede)
	return stampede


func is_on() -> bool:
	return phase in [Phase.TURNING, Phase.RUNNING]


## Host: the herd cow that is her: one on the road, not too near the team and not too far, with as many cows as can be
## between her and them (she comes out of the herd, through it); of those the nearest. Null when there is none.
func pick(team: Array[Player], farthest: float = FROM_FAR) -> HerdCow:
	var best: HerdCow = null
	var best_score: float = -INF
	for one: HerdCow in herd:
		if not one.visible or one.global_position.y < ROAD_HEIGHT:
			continue
		var gap: float = _gap(team, one.global_position)
		if gap < FROM_NEAR or gap > farthest:
			continue
		var nearest: Player = _nearest(team, one.global_position)
		var score: float = in_the_way(one.global_position, nearest.global_position, one) * 100.0 - gap
		if score > best_score:
			best = one
			best_score = score
	return best


## How many cows of the herd stand on the line from `from` to `to` (near enough to it to be thrown aside).
func in_the_way(from: Vector3, to: Vector3, but: HerdCow = null) -> int:
	var line: Vector3 = (to - from) * Vector3(1.0, 0.0, 1.0)
	var count: int = 0
	for one: HerdCow in herd:
		if one == but or not one.visible:
			continue
		var offset: Vector3 = (one.global_position - from) * Vector3(1.0, 0.0, 1.0)
		var along: float = offset.dot(line.normalized())
		if along > 0.0 and along < line.length() and absf(offset.cross(line.normalized()).y) < TOSS_SIDE:
			count += 1
	return count


## Host: it begins. False when no cow of the herd stands where she can come from.
func begin(team: Array[Player], farthest: float = FROM_FAR) -> bool:
	if phase != Phase.READY or team.is_empty():
		return false
	var she: HerdCow = pick(team, farthest)
	if she == null:
		return false
	_she = she
	_pace = DifficultyTable.pace_for(DifficultyTable.living_players(get_tree()))
	_clock = 0.0
	_stuck_for = 0.0
	_stuck_at = she.global_position
	thrown = 0
	shied = 0
	run_time = 0.0
	_done_with.clear()
	_done_with[she] = true
	_remember_homes.rpc()
	phase = Phase.TURNING
	_turn.rpc(she.get_path(), TURN_SECONDS)
	cow.voice.speak(&"cow_alert", she.global_position + Vector3.UP * 1.3)
	return true


## Host, every tick of the story.
func tick(delta: float, team: Array[Player]) -> void:
	_clock += delta
	match phase:
		Phase.TURNING:
			if _clock >= TURN_SECONDS:
				_break_out(team)
		Phase.RUNNING:
			_run(delta, team)


func _break_out(team: Array[Player]) -> void:
	var nearest: Player = _nearest(team, _she.global_position)
	_hide_cow.rpc(_she.get_path())
	stage.cut_to(_she.global_position, nearest.global_position if nearest != null else _she.global_position + Vector3.LEFT)
	stage.let_go()
	cow.is_calm = false
	# Her own body passes the herd: they are thrown out of her way, not walls.
	for one: HerdCow in herd:
		for body: Node in one.find_children("*", "StaticBody3D", true, false):
			cow.add_collision_exception_with(body as PhysicsBody3D)
	cow.voice.speak(&"cow_roar")
	phase = Phase.RUNNING
	_clock = 0.0


func _run(delta: float, team: Array[Player]) -> void:
	run_time += delta
	prey = _nearest(team, cow.global_position)
	if prey == null:
		end()
		return
	if run_time >= RUN_LIMIT or prey.global_position.z > corn_line:
		end()
		return
	cow.drive_to(prey.global_position, SPEED * _pace)
	_throw_the_herd()
	# Something holds her (a ledge she cannot leap): she gives up rather than stand there and hold the story up.
	_stuck_for += delta
	if _stuck_for >= STUCK_SECONDS:
		if cow.global_position.distance_to(_stuck_at) < STUCK_METRES:
			end()
			return
		_stuck_for = 0.0
		_stuck_at = cow.global_position
	var apart: Vector3 = prey.global_position - cow.global_position
	if Vector2(apart.x, apart.z).length() < CATCH_REACH and absf(apart.y) < 2.0:
		phase = Phase.DONE
		cow.hold()
		caught.emit(prey)


## Host: she has lost them (or got one): she runs off.
func end() -> void:
	if phase == Phase.RUNNING or phase == Phase.TURNING:
		phase = Phase.DONE
		cow.hold()
		stage.leave()


## Host: as before the herd was ever disturbed (a retry, behind the black card).
func reset() -> void:
	phase = Phase.READY
	prey = null
	_she = null
	_restore.rpc()
	for one: HerdCow in herd:
		for body: Node in one.find_children("*", "StaticBody3D", true, false):
			cow.remove_collision_exception_with(body as PhysicsBody3D)


## The cows in front of her fly aside; the ones near her shy off.
func _throw_the_herd() -> void:
	var ahead: Vector3 = -cow.global_basis.z * Vector3(1.0, 0.0, 1.0)
	ahead = ahead.normalized()
	for one: HerdCow in herd:
		if _done_with.has(one) or not one.visible:
			continue
		var to: Vector3 = (one.global_position - cow.global_position) * Vector3(1.0, 0.0, 1.0)
		var along: float = to.dot(ahead)
		var side: float = to.cross(ahead).y
		var in_her_way: bool = along > -0.5 and absf(side) < TOSS_SIDE and absf(one.global_position.y - cow.global_position.y) < 2.0
		if in_her_way and along >= TOSS_AHEAD:
			# Still ahead: it is thrown when she gets there.
			continue
		if in_her_way:
			_done_with[one] = true
			thrown += 1
			var push: Vector3 = (ahead * 0.6 + ahead.cross(Vector3.UP) * (1.0 if side < 0.0 else -1.0)).normalized() * TOSS_METRES
			_toss.rpc(one.get_path(), push, 1.0 if side < 0.0 else -1.0)
		elif to.length() < SHY_REACH:
			_done_with[one] = true
			shied += 1
			_shy.rpc(one.get_path(), to.normalized() * SHY_METRES)


# ---- the flicker at a watch point ---------------------------------------------------------------------------

## Host: she blinks out where she stands, in front of their eyes (every peer), and is gone.
func flicker_away() -> void:
	_flicker.rpc()
	await get_tree().create_timer(FLICKER_SECONDS).timeout
	# A wish made meanwhile (the story wants her somewhere else now) stays: she comes there unseen.
	if is_inside_tree() and phase != Phase.RUNNING:
		stage.vanish()


@rpc("authority", "call_local", "reliable")
func _flicker() -> void:
	var body: Node3D = cow.form
	if body == null:
		return
	for index: int in FLICKER_BLINKS.size():
		get_tree().create_timer(FLICKER_BLINKS[index]).timeout.connect(func() -> void:
			if is_instance_valid(body):
				body.visible = index % 2 == 1)
	get_tree().create_timer(FLICKER_SECONDS + 0.05).timeout.connect(func() -> void:
		if is_instance_valid(body):
			body.visible = true)


# ---- every peer ---------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _remember_homes() -> void:
	if not _homes.is_empty():
		return
	for one: HerdCow in herd:
		_homes[one.get_path()] = one.global_transform
		# Her rim light (it reaches only figures) shows the cows she throws, in the dark of the road.
		FigureLight.mark(one)


@rpc("authority", "call_local", "reliable")
func _restore() -> void:
	for path: NodePath in _homes:
		var one: HerdCow = get_node_or_null(path) as HerdCow
		if one == null:
			continue
		for tween: Tween in one.get_meta(&"tweens", []) as Array:
			if tween.is_valid():
				tween.kill()
		one.global_transform = _homes[path]
		one.visible = true
		_solid(one, true)
	if cow.form != null:
		cow.form.visible = true


## The herd cow is her: it twitches and flickers, now a cow, now nothing, then is gone.
@rpc("authority", "call_local", "reliable")
func _turn(path: NodePath, seconds: float) -> void:
	var one: HerdCow = get_node_or_null(path) as HerdCow
	if one == null:
		return
	var tween: Tween = _tween_of(one)
	var home: Transform3D = one.global_transform
	# A cold glow that reaches only the cow: in the dark it is seen to twitch.
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(0.6, 0.72, 1.0)
	glow.light_energy = 4.0
	glow.light_specular = 0.0
	glow.omni_range = 6.0
	glow.position = Vector3(1.8, 2.6, -1.2)
	FigureLight.mark(one)
	FigureLight.limit(glow)
	one.add_child(glow)
	get_tree().create_timer(seconds + 0.3).timeout.connect(glow.queue_free)
	var steps: int = 14
	for step: int in steps:
		var jolt: float = (0.06 + 0.12 * step / steps) * (1.0 if step % 2 == 0 else -1.0)
		tween.tween_callback(func() -> void: one.visible = step % 3 != 2 or step < 4)
		tween.tween_property(one, "global_transform", home.rotated_local(Vector3.FORWARD, jolt).translated(Vector3.UP * absf(jolt) * 0.6), seconds / steps)
	tween.tween_callback(func() -> void: one.global_transform = home)


@rpc("authority", "call_local", "reliable")
func _hide_cow(path: NodePath) -> void:
	var one: HerdCow = get_node_or_null(path) as HerdCow
	if one == null:
		return
	# The flicker may still be playing: it must not show the cow again.
	for tween: Tween in one.get_meta(&"tweens", []) as Array:
		if tween.is_valid():
			tween.kill()
	one.global_transform = _homes.get(path, one.global_transform)
	one.visible = false
	_solid(one, false)


## Thrown aside: up, over and onto its side, a moo and a thud; later it gets up where it fell.
@rpc("authority", "call_local", "reliable")
func _toss(path: NodePath, push: Vector3, roll: float) -> void:
	var one: HerdCow = get_node_or_null(path) as HerdCow
	if one == null:
		return
	_solid(one, false)
	one.call(&"_apply_moo")
	Sfx.play_at(one, "hit_wood", one.global_position + Vector3.UP, 4.0, 0.55, 45.0)
	var from: Vector3 = one.global_position
	var to: Vector3 = _ground(one, from + push)
	# On its side the body is half as high as it is wide: lifted, so that it lies on the ground and not in it.
	var down: Vector3 = to + Vector3.UP * LYING_LIFT
	var lying: Basis = one.global_basis.rotated(one.global_basis.z.normalized(), roll * 1.4)
	var standing: Basis = one.global_basis
	var tween: Tween = _tween_of(one)
	tween.tween_method(func(part: float) -> void:
		one.global_position = from.lerp(down, part) + Vector3.UP * sin(part * PI) * TOSS_HEIGHT, 0.0, 1.0, TOSS_SECONDS)
	tween.parallel().tween_method(func(part: float) -> void: one.global_basis = standing.slerp(lying, part), 0.0, 1.0, TOSS_SECONDS)
	tween.tween_callback(func() -> void: Sfx.play_at(one, "hit_wood", one.global_position, 2.0, 0.45, 40.0))
	tween.tween_interval(LIE_SECONDS)
	tween.tween_method(func(part: float) -> void:
		one.global_basis = lying.slerp(standing, part)
		one.global_position = down.lerp(to, part), 0.0, 1.0, GET_UP_SECONDS)
	tween.tween_callback(func() -> void: _solid(one, true))


## Shies away from her at a trot, with a moo.
@rpc("authority", "call_local", "reliable")
func _shy(path: NodePath, away: Vector3) -> void:
	var one: HerdCow = get_node_or_null(path) as HerdCow
	if one == null:
		return
	one.call(&"_apply_moo")
	var from: Vector3 = one.global_position
	var to: Vector3 = _ground(one, from + away)
	var tween: Tween = _tween_of(one)
	tween.tween_method(func(part: float) -> void: one.global_position = from.lerp(to, part), 0.0, 1.0, SHY_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _tween_of(one: HerdCow) -> Tween:
	var tween: Tween = one.create_tween()
	var tweens: Array = (one.get_meta(&"tweens", []) as Array).filter(func(old: Tween) -> bool: return old.is_valid())
	tweens.append(tween)
	one.set_meta(&"tweens", tweens)
	return tween


static func _solid(one: HerdCow, solid: bool) -> void:
	for node: Node in one.find_children("*", "CollisionShape3D", true, false):
		(node as CollisionShape3D).set_deferred(&"disabled", not solid)


## The ground under a point (or the point itself where there is none).
static func _ground(one: Node3D, at: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 8.0, 1)
	var skip: Array[RID] = []
	for body: Node in one.find_children("*", "StaticBody3D", true, false):
		skip.append((body as StaticBody3D).get_rid())
	ray.exclude = skip
	var hit: Dictionary = one.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] as Vector3 if not hit.is_empty() else at


static func _gap(team: Array[Player], at: Vector3) -> float:
	var nearest: float = INF
	for player: Player in team:
		nearest = minf(nearest, player.global_position.distance_to(at))
	return nearest


static func _nearest(team: Array[Player], at: Vector3) -> Player:
	var best: Player = null
	for player: Player in team:
		if player.is_dead:
			continue
		if best == null or player.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = player
	return best
