class_name HeRuns
extends Ambush
## The yard to the north, thirty metres of open ground between the house and the slaughterhouse. The one more stands there, as he stood on the bench and in the
## picture. All evening he has not moved. Somebody looks at him, and he runs: straight at them, his arms hanging, only his steps.
## Before them the skin where his face belongs tears open; all their lamps go out; and there is nobody, only wet feet on the ground that end
## a step away. Everybody sees all of it.

const ID: String = "he_runs"
## The yard: x and z. Whoever is inside it may see him, and he stands inside it.
const YARD: Rect2 = Rect2(38.0, -95.0, 48.0, 34.0)
const FAR_OFF: Vector2 = Vector2(19.0, 26.0)
## Beside the way they look, not in it (radians), and dark at first: nobody sees him come.
const BESIDE: Vector2 = Vector2(0.45, 1.2)
const TRIES: int = 8
const COMES_AFTER: float = 2.0
const WAITS: float = 25.0
const AGAIN_AFTER: float = 12.0
## Seen: this near to the middle of somebody's view (cosine), for so long.
const SEEN: float = 0.955
const SEEN_FOR: float = 0.85
## One turn of the clip: seconds and metres (struck_clips.RUN_SECONDS, RUN_METRES).
const FASTEST: float = 4.0 / 0.44
const SETS_OFF: float = 0.45
const LONGEST_RUN: float = 7.0
const MOUTH_FROM: float = 4.5
const REACHES: float = 1.15
const SHOWN: float = 0.34
const DARK: float = 1.15
const ENDS_AFTER: float = 3.0
const STRIDE: float = 1.9
const PRINTS: int = 9
const STEPS_DB: float = 3.0
## He can be told from the night, no more.
const GLIMMER: float = 0.9

var he: Struck
var _glimmer: OmniLight3D
var _steps: AudioStreamPlayer3D
var _stands: bool = false
var _stood: float = 0.0
var _comes_in: float = COMES_AFTER
var _seen: Dictionary[int, float] = {}
var _hit_at: float = INF
var _is_gone: bool = false
var _has_left: bool = false
var _way: Vector3 = Vector3.FORWARD
var _prints: Node3D


func _init() -> void:
	super()
	id = ID
	way = ScareRhythm.Way.AHEAD
	sort = &"runner"
	longest = LONGEST_RUN + 5.0
	sounds = ["nobody_scream"]


func lies_at() -> Vector3:
	return Vector3(YARD.get_center().x, 0.1, YARD.get_center().y)


func figures() -> Array[Node3D]:
	return [he]


func furnish(level: Node3D) -> void:
	he = Struck.make(Struck.Who.NOBODY)
	he.name = "HeRuns"
	he.loop(&"nobody_runs")
	level.add_child(he)
	FigureLight.mark(he)
	_glimmer = OmniLight3D.new()
	FigureLight.limit(_glimmer)
	_glimmer.light_color = Color(0.62, 0.74, 0.95)
	_glimmer.omni_range = 5.0
	_glimmer.light_volumetric_fog_energy = 0.0
	_glimmer.position = Vector3(0.9, 2.4, -1.8)
	_glimmer.light_energy = 0.0
	he.add_child(_glimmer)
	_steps = StruckSounds.speaker(StruckSounds.steps(), STEPS_DB, 60.0)
	he.add_child(_steps)


static func is_in_yard(at: Vector3, more: float = 0.0) -> bool:
	return YARD.grow(more).has_point(Vector2(at.x, at.z)) and at.y < 2.5


func whom(team: Array[Player], delta: float) -> Player:
	if not _stands:
		_comes_in -= delta
		if _comes_in <= 0.0:
			_comes_in = 1.0
			_take_his_place(team)
		return null
	_stood += delta
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		var sees: bool = player.has_free_hands() and InSight.sees(player, he.global_position + Vector3.UP * 1.6, 45.0, SEEN)
		_seen[peer] = _seen.get(peer, 0.0) + delta if sees else 0.0
		if _seen[peer] >= SEEN_FOR:
			return player
	if _stood > WAITS or not team.any(func(player: Player) -> bool: return is_in_yard(player.global_position, 8.0)):
		forget()
	return null


## Host: unseen, in the open, with nothing between him and whoever he is for.
func _take_his_place(team: Array[Player]) -> void:
	for player: Player in team:
		if not is_in_yard(player.global_position) or not player.has_free_hands() or player.is_low():
			continue
		for attempt: int in TRIES:
			var ahead: Vector3 = (-player.view_transform().basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
			var turn: float = randf_range(BESIDE.x, BESIDE.y) * (1.0 if attempt % 2 == 0 else -1.0)
			var at: Vector3 = player.global_position + ahead.rotated(Vector3.UP, turn) * randf_range(FAR_OFF.x, FAR_OFF.y)
			if not is_in_yard(at):
				continue
			at = StruckMarks.ground(player, at, 2.0, 5.0)
			if _is_clear(player, at) and not team.any(func(other: Player) -> bool: return InSight.sees(other, at + Vector3.UP * 1.6, 60.0, 0.91)):
				post.prepare(self, Transform3D(Struck.turned_to(at, player.global_position), at), true)
				return


static func _is_clear(player: Player, at: Vector3) -> bool:
	for high: float in [0.5, 1.5]:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * high, at + Vector3.UP * high, 1)
		if not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return false
	return true


func forget() -> void:
	_seen.clear()
	_stood = 0.0
	if _stands:
		_comes_in = AGAIN_AFTER
		post.prepare(self, Transform3D.IDENTITY, false)


func get_ready(at: Transform3D, on: bool) -> void:
	_stands = on
	_stood = 0.0
	if on:
		he.appear(at, &"nobody_stands")
		he.face.rest()
		_glimmer.light_energy = 0.0
	else:
		he.vanish()


func idle(_team: Array[Player], delta: float) -> void:
	if _stands:
		_glimmer.light_energy = move_toward(_glimmer.light_energy, GLIMMER, GLIMMER * delta / 2.0)


func pick_place(_run: ScareRun) -> Transform3D:
	return he.global_transform


func begin(run: ScareRun) -> void:
	_stands = false
	_hit_at = INF
	_is_gone = false
	_has_left = false
	run.kit.hush(0.25, longest, 5.0)
	_glimmer.light_energy = GLIMMER
	he.appear(run.place, &"nobody_runs", 0.0, 0.6)
	_steps.play()


func tick(run: ScareRun, delta: float) -> bool:
	var victim: Player = run.victim()
	if victim == null:
		return true
	if is_inf(_hit_at):
		_run_at(run, victim, delta)
		return false
	var since: float = run.clock - _hit_at
	if since < SHOWN:
		_face_them(run, victim)
	elif not _is_gone:
		_is_gone = true
		run.kit.dark()
		run.kit.lamps_out(DARK, victim.global_position, 30.0)
		he.vanish()
		if run.is_mine():
			run.kit.aftermath(5.0)
	return since >= SHOWN + ENDS_AFTER


func _run_at(run: ScareRun, victim: Player, delta: float) -> void:
	var to: Vector3 = (victim.global_position - he.global_position) * Vector3(1.0, 0.0, 1.0)
	var fast: float = FASTEST * smoothstep(0.0, SETS_OFF, run.clock + 0.06)
	_way = to.normalized()
	var at: Vector3 = he.global_position + _way * minf(fast * delta, to.length())
	he.global_transform = Transform3D(Basis.looking_at(_way), StruckMarks.ground(he, at))
	he.face.put(ScareFace.MOUTH, clampf(1.0 - (to.length() - REACHES) / (MOUTH_FROM - REACHES), 0.0, 1.0))
	if to.length() <= ScareKit.stand_off(REACHES) or run.clock >= LONGEST_RUN:
		_hit_at = run.clock
		_steps.stop()
		he.face.put(ScareFace.MOUTH, 1.0)
		_face_them(run, victim)
		strike(run, "nobody_scream", he.face_point())
		_print_his_feet(run.level, he.global_position, _way)


func _face_them(run: ScareRun, victim: Player) -> void:
	var view: Transform3D = victim.view_transform()
	# Somebody who ran has him at their back: he comes round before them no more than they turn.
	if (-view.basis.z).dot(-_way) > 0.2:
		he.global_transform.basis = Basis.looking_at((view.basis.z * Vector3(1.0, 0.0, 1.0)).normalized())
		hold_face(run, he, victim)


## The last steps before them, left and right, and none after.
func _print_his_feet(level: Node3D, last: Vector3, along: Vector3) -> void:
	if is_instance_valid(_prints):
		return
	_has_left = true
	_prints = Node3D.new()
	_prints.name = "WetFeet"
	level.add_child(_prints)
	var side: Vector3 = along.cross(Vector3.UP)
	for index: int in PRINTS:
		var is_left: bool = index % 2 == 0
		var at: Vector3 = last - along * (STRIDE * 0.55 * index) + side * (-0.11 if is_left else 0.11)
		StruckMarks.foot(_prints, StruckMarks.ground(level, at, 1.0, 2.0), along, is_left)


func end(run: ScareRun) -> void:
	_steps.stop()
	he.vanish()
	run.kit.dark()


## After a save there are no prints: they have dried.
func settle(_run: ScareRun) -> void:
	_stands = false
	he.vanish()
