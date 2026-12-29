class_name FootstepEmitter
extends Node
## Footsteps and landings of one player, on every peer, from where its body really is. So nobody
## sends their own steps over the network; the host also turns them into noise. It turns the player's GaitClock by the
## ground really covered, and a step plays when that clock puts a foot down: the moment the shoe is seen to land. What it
## sounds like and how loud it is lives in FootstepBank; the noise radii here are gameplay (what monsters hear), not loudness.

enum Gait { CROUCH, WALK, SPRINT }

## How far a step is heard.
const RADIUS: Dictionary[Gait, float] = {Gait.CROUCH: 1.0, Gait.WALK: 5.0, Gait.SPRINT: 14.0}
const SURFACE_FACTOR: Dictionary[StringName, float] = {
	&"concrete": 1.0, &"metal": 1.5, &"gravel": 1.3, &"wood": 1.1, &"grass": 0.7, &"hay": 0.6,
	&"water": 1.4,
}
## Lower than this over a crouched body it crawls (metres); how often it looks, and how long it stays down after it.
const ROOF: float = 1.35
const ROOF_AGAIN: float = 0.1
const ROOF_LINGER: float = 0.25
const PAT_DB: float = -2.0
const PAT_PITCH: float = 1.25
## A loose board under a step: how far the monsters hear it (metres) and its level (dB).
const CREAKS: Dictionary[Gait, Vector2] = {
	Gait.CROUCH: Vector2(StepSurface.CREAK_CROUCHED, -9.0), Gait.WALK: Vector2(StepSurface.CREAK_WALKING, -3.0),
	Gait.SPRINT: Vector2(StepSurface.CREAK_RUNNING, 1.0),
}
const WAKES_WITHIN: float = 0.5
const LANDING_RADIUS: float = 6.0
const FALL_RADIUS: float = 8.0
const FALL_HEIGHT: float = 2.0
## Lower drops, such as a step of a stair, are only walking.
const LANDING_HEIGHT: float = 0.45
const GROUND_REACH: float = 0.2
## A hard stop: from full speed to this slow (m/s) within so long is a skid; it is heard twice, so far, and a knee that
## gives this far.
const SKID_SLOW: float = 2.4
const SKID_WITHIN: float = 0.4
const SKID_AGAIN: float = 0.09
const SKID_RADIUS: float = 8.0
const KNEE_RADIUS: float = 6.0
## Moving further than this in one tick is a respawn, not a step.
const TELEPORT_METRES: float = 1.0
const GRAVITY: float = 9.8
## The owner's word that the body stands runs ahead of the body as others see it (NetInterpolator.DELAY): believed only
## when it has held so long (seconds).
const STANDS_AFTER: float = 0.15

@export var player: Player

var _last: Vector3 = Vector3.INF
var _peak: float = 0.0
var _was_grounded: bool = true
## What the shoes are on, and for how long already the owner says that the body stands.
var _under: StringName = StepSurface.DEFAULT
var _under_at: Vector3 = Vector3.ZERO
var _stood_for: float = 0.0
var _last_variant: Dictionary[StringName, int] = {}
## Two players taking turns: a quick step starts on the other one, so the last step rings out instead of being cut
## (changing a player's stream stops what it plays).
var _speakers: Array[AudioStreamPlayer3D] = []
var _next_speaker: int = 0
## Seconds since this body ran at full speed, until the second sound of a skid, and whether it was out of breath before.
var _ran_ago: float = INF
var _skids_in: float = -1.0
var _was_spent: bool = false
var _roof_in: float = 0.0
var _was_open: bool = false
var _lay: bool = false
## Seconds since they slept (DreamDirector).
var _slept_ago: float = INF
var _roof_query: PhysicsShapeQueryParameters3D
var _pats: int = 0
var _breath: BreathNoise = BreathNoise.new()


static func step_radius(gait: Gait, surface: StringName) -> float:
	return RADIUS[gait] * SURFACE_FACTOR.get(StepSurface.sound(surface), 1.0)


func _ready() -> void:
	player.gait.foot_down.connect(_on_foot_down)
	for _index: int in 2:
		var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		speaker.unit_size = FootstepBank.UNIT_SIZE
		speaker.max_db = 0.0
		speaker.max_distance = FootstepBank.REACH[Gait.WALK]
		speaker.bus = Settings.BUS_SFX
		_speakers.append(speaker)
		player.add_child.call_deferred(speaker)


func _physics_process(delta: float) -> void:
	var here: Vector3 = player.global_position
	if player.is_dead:
		_last = here
		_lay = false
		_breath.tick(delta, false)
		return
	_breathe(delta)
	var clock: GaitClock = player.gait
	var moved: Vector3 = here - _last
	_last = here
	if not moved.is_finite() or moved.length() > TELEPORT_METRES or player.is_climbing or player.carrier != null or player.animator.seated:
		clock.rest()
		_lay = false
		_peak = here.y
		_was_grounded = true
		return
	var ground: Dictionary = _ground()
	# On the edge of something nothing is right under the middle of the body, and yet it stands.
	_stood_for = _stood_for + delta if _says_it_stands() else 0.0
	if ground.is_empty() and _stood_for < STANDS_AFTER:
		clock.fly(delta)
		_peak = here.y if _was_grounded else maxf(_peak, here.y)
		_was_grounded = false
		return
	if not ground.is_empty():
		_under = StepSurface.under(ground)
		_under_at = ground["position"] as Vector3
	if not _was_grounded:
		_was_grounded = true
		var drop: float = _peak - here.y
		clock.touch_down()
		if drop >= LANDING_HEIGHT:
			clock.land(sqrt(2.0 * GRAVITY * drop))
			var is_fall: bool = drop > FALL_HEIGHT
			var radius: float = FALL_RADIUS if is_fall else LANDING_RADIUS
			var level: float = FootstepBank.landing_db(is_fall, player.is_multiplayer_authority(), randf_range(-1.0, 1.0))
			_step(_under, radius, NoiseSystem.Kind.LANDING, level, FootstepBank.LANDING_PITCH, FootstepBank.LANDING_REACH)
			WorldSfx.play_at(player, "body_cloth", here + Vector3.UP, level - 12.0, 1.0, 10.0)
		return
	clock.touch_down()
	clock.crouched = _gait() == Gait.CROUCH
	_feel_the_roof(delta)
	_hear_a_fall()
	clock.bend_down(delta)
	clock.heavy = player.inventory != null and player.inventory.model.heavy != ""
	clock.advance(moved, delta)
	_watch_the_legs(delta)


## What everybody sees in another player's body and the host hears: a sprint that ends in a skid, a knee that gives.
func _watch_the_legs(delta: float) -> void:
	if _skids_in > 0.0:
		_skids_in -= delta
		if _skids_in <= 0.0:
			_scrape(-3.0)
	var clock: GaitClock = player.gait
	_ran_ago = 0.0 if clock.speed > Player.SKID_FROM else _ran_ago + delta
	if not player.is_multiplayer_authority() and _ran_ago > 0.0 and _ran_ago < SKID_WITHIN and clock.speed < SKID_SLOW:
		_ran_ago = INF
		skid()
	var is_spent: bool = _is_exhausted()
	if is_spent and not _was_spent and clock.is_going:
		clock.stumble()
		_step(_under, KNEE_RADIUS, NoiseSystem.Kind.FOOTSTEP, FootstepBank.volume_db(Gait.WALK, player.is_multiplayer_authority(), 0.0) + 3.0, 0.85, FootstepBank.REACH[Gait.SPRINT])
	_was_spent = is_spent


## The soles slide over the ground: heard, and by the host reported.
func skid() -> void:
	_scrape(0.0)
	_skids_in = SKID_AGAIN
	NoiseSystem.report(player.global_position, SKID_RADIUS, NoiseSystem.Kind.FOOTSTEP, player.get_multiplayer_authority())


func _scrape(extra_db: float) -> void:
	var level: float = FootstepBank.volume_db(Gait.SPRINT, player.is_multiplayer_authority(), 0.0) + extra_db
	_step(_under, 0.0, NoiseSystem.Kind.FOOTSTEP, level, 0.8, FootstepBank.REACH[Gait.SPRINT])


## Thrown on the ground: the body, then the hands that push it up again.
func _hear_a_fall() -> void:
	_slept_ago = 0.0 if player.is_asleep else _slept_ago + get_physics_process_delta_time()
	var lies: bool = player.gait.lies
	if lies == _lay:
		return
	_lay = lies
	if lies and _slept_ago < WAKES_WITHIN:
		# They wake on the ground they lay on: nobody has fallen, and nobody comes to look.
		return
	var own_db: float = FootstepBank.OWN_DB * 0.5 if player.is_multiplayer_authority() else 0.0
	var at: Vector3 = player.global_position + Vector3.UP * 0.3
	if lies:
		WorldSfx.play_at(player, "body_thud", at, own_db + 1.0, 0.9, 18.0)
		_step(_under, LANDING_RADIUS, NoiseSystem.Kind.LANDING, FootstepBank.landing_db(true, player.is_multiplayer_authority(), 0.0), 0.8, FootstepBank.LANDING_REACH)
		return
	WorldSfx.play_at(player, "body_cloth", at, own_db - 5.0, 0.95, 10.0)
	if player.is_multiplayer_authority():
		player.get_node(^"%Breathing").call(&"let_out")


## A crouched body under something lower than ROOF goes down on its hands and knees: every peer looks for itself.
func _feel_the_roof(delta: float) -> void:
	var clock: GaitClock = player.gait
	if not clock.crouched:
		clock.crawls = false
		clock.ducks = 0.0
		_roof_in = 0.0
		return
	_roof_in -= delta
	if _roof_in > 0.0:
		return
	clock.ducks = TableCrawl.lowness(player.global_position)
	var is_low: bool = clock.ducks > 0.0 or _is_low_here()
	# It stays down a moment longer than the roof: gaps between two beams are no reason to get up.
	_roof_in = ROOF_AGAIN if is_low == clock.crawls or is_low else ROOF_LINGER
	if is_low or _was_open:
		clock.crawls = is_low
	_was_open = not is_low


## A box over the body and a little ahead of it: also the thin edge of a fence is found, that a ray would miss.
func _is_low_here() -> bool:
	if _roof_query == null:
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(0.3, ROOF - Stance.CROUCH_HEIGHT - 0.06, 0.75)
		_roof_query = PhysicsShapeQueryParameters3D.new()
		_roof_query.shape = box
		_roof_query.collision_mask = 1
	var ahead: Vector3 = -player.global_basis.z * 0.22
	_roof_query.transform = Transform3D(player.global_basis, player.global_position + ahead + Vector3.UP * (ROOF + Stance.CROUCH_HEIGHT + 0.06) / 2.0)
	return not player.get_world_3d().direct_space_state.intersect_shape(_roof_query, 1).is_empty()


## A hand and a knee on the ground: softer than a shoe, and every second time the cloth.
func _pat(level: float) -> void:
	_step(_under, step_radius(Gait.CROUCH, _under), NoiseSystem.Kind.FOOTSTEP, level + PAT_DB, PAT_PITCH, FootstepBank.REACH[Gait.CROUCH])
	_pats += 1
	if _pats % 2 == 0:
		WorldSfx.play_at(player, "body_cloth", player.global_position + Vector3.UP * 0.4, level + PAT_DB - 6.0, 1.1, 6.0)


## A shoe is on the ground: heard, and by the host reported. One only set round while standing is a scuff nobody else hears.
func _on_foot_down(_side: int, is_soft: bool) -> void:
	if player.is_dead or not player.is_inside_tree():
		return
	var gait: Gait = _gait()
	var surface: StringName = _under
	var level: float = FootstepBank.volume_db(gait, player.is_multiplayer_authority(), randf_range(-1.0, 1.0))
	if is_soft:
		_step(surface, 0.0, NoiseSystem.Kind.FOOTSTEP, minf(level, FootstepBank.GAIT_DB[Gait.WALK]) + FootstepBank.SCUFF_DB, 1.0, FootstepBank.REACH[Gait.CROUCH])
		return
	if player.gait.crawl > 0.5:
		_pat(level)
		return
	_step(surface, step_radius(gait, surface), NoiseSystem.Kind.FOOTSTEP, level, 1.0, FootstepBank.REACH[gait])
	ItemInside.jolt(player, gait)
	if StepSurface.is_loose_board(_under, _under_at):
		_creak(gait)


## A loose board under the shoe: it groans, further than the step itself, and next time again.
func _creak(gait: Gait) -> void:
	var how: Vector2 = CREAKS[gait]
	WorldSfx.play_at(player, "board_creak", _under_at, how.y + (FootstepBank.OWN_DB * 0.5 if player.is_multiplayer_authority() else 0.0), 1.0, how.x * 1.6)
	NoiseSystem.report(_under_at, how.x, NoiseSystem.Kind.CREAK, player.get_multiplayer_authority())


## Out of breath, a player pants: the host hears it from the owner's replicated state.
func _breathe(delta: float) -> void:
	if not _breath.tick(delta, _is_exhausted()):
		return
	var heard: float = BreathNoise.RADIUS * (player.get_node(^"%Stamina") as Stamina).breath_factor()
	NoiseSystem.report(player.global_position, heard, NoiseSystem.Kind.GASP, player.get_multiplayer_authority())


func _is_exhausted() -> bool:
	if player.is_multiplayer_authority():
		return (player.get_node(^"%Stamina") as Stamina).is_exhausted
	return (player.get_node(^"Sync") as PlayerSync).net_exhausted


func _gait() -> Gait:
	var sync: PlayerSync = player.get_node(^"Sync") as PlayerSync
	var is_own: bool = player.is_multiplayer_authority()
	if (player.get_node(^"%Stance") as Stance).is_crouched if is_own else sync.net_crouched:
		return Gait.CROUCH
	if player.is_sprinting if is_own else sync.net_sprinting:
		return Gait.SPRINT
	return Gait.WALK


## What the owner of the body says of it: it is on a floor.
func _says_it_stands() -> bool:
	if player.is_multiplayer_authority():
		return player.is_on_floor()
	return (player.get_node(^"Sync") as PlayerSync).says_it_stands()


## What is just under the feet, if anything.
func _ground() -> Dictionary:
	var feet: Vector3 = player.global_position
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		feet + Vector3.UP * GROUND_REACH, feet + Vector3.DOWN * GROUND_REACH, 1
	)
	return player.get_world_3d().direct_space_state.intersect_ray(ray)


## `kind` is the floor (StepSurface).
func _step(kind_of_floor: StringName, radius: float, kind: NoiseSystem.Kind, level_db: float, pitch: float, reach: float) -> void:
	var surface: StringName = StepSurface.sound(kind_of_floor)
	var previous: int = _last_variant[surface] if _last_variant.has(surface) else 0
	var variant: int = FootstepBank.pick(FootstepBank.VARIANTS, previous, randf())
	_last_variant[surface] = variant
	var speaker: AudioStreamPlayer3D = _speakers[_next_speaker]
	_next_speaker = (_next_speaker + 1) % _speakers.size()
	speaker.stream = FootstepBank.stream(surface, variant)
	speaker.pitch_scale = pitch * StepSurface.pitch(kind_of_floor) * FootstepBank.pitch(randf_range(-1.0, 1.0))
	speaker.volume_db = level_db
	speaker.max_distance = reach
	speaker.global_position = player.global_position
	speaker.play()
	if radius <= 0.0:
		return
	NoiseSystem.report(player.global_position, radius, kind, player.get_multiplayer_authority())
