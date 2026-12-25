class_name SteppeChase
extends Node
## Chapter 1, the chase from the bikes to the farm (docs/story/SCRIPT_2026-12-22.md). When the team sits on the bikes
## again (or takes too long), the cow that stood behind them under the lamp, already with her four huge 5 m flesh legs
## (`CowReveal`), comes running down the road with a sound like thunder; the street lamps burst as she passes under
## them. Whoever rides as fast as a bike goes stays just ahead of her (`ChaseRubber`); whoever dawdles, walks or stops is
## caught (the owner's change 8 of 2026-12-23), after a warning: she roars, the road lights up red, the camera shakes. Near the herd she is gone from behind them; then nearly every lamp bursts and she climbs out behind
## the herd, throws and crushes the cows in her way (`HerdScatter`) and comes at them. "Turn right" shows: they ride
## down into the corn, she comes after them through it, and the story ends the chapter at the farm. The host decides
## everything; every peer sees it by RPC.

signal caught(player: Player)

## HELD: she has one of them and the story plays the kill; the chase goes on afterwards (`resume`) or is over.
enum Phase { READY, ROAD, JUMP, BURST, RUN, HELD, DONE }
## Host: she has leapt; she is down among the herd.
signal jumped
signal landed

## Behind a rider at full speed she settles at this distance, closes up this quickly when she is farther (gain per metre)
## and never runs faster than this (m/s). Nearer than that she never falls below her own pace (PACE).
const GAP: float = 10.0
const GAIN: float = 0.6
const MAX_BOOST: float = 7.0
const MAX_EASE: float = 4.0
const TOP_SPEED: float = 16.0
const MIN_SPEED: float = 3.0
## Her own pace, whatever the one before her does: a bike goes 6.5 m/s, so full speed wins, 80 % of it, a run and a walk
## lose. Behind a bike that has strayed off the track into the corn (3.5 m/s there) she is slowed too.
const PACE: float = 5.9
const PACE_IN_CORN: float = 4.4
## Round the turn and down the bank one easily bumps into something: for this long after the herd (s) she keeps this much
## farther back (m) and lunges at one who has stopped only this much later (s), so that one slip there is not the end.
const TURN_SECONDS: float = 12.0
const TURN_ROOM: float = 5.0
const TURN_GRACE: float = 1.2
## Nearer than this she is felt: a roar, the red light, the shaking camera and a line on the screen; again only after she
## was farther off than the second. For the first moments of it she cannot take anybody.
const WARN_AT: float = 7.0
const WARN_AGAIN: float = 9.0
const WARN_SECONDS: float = 1.5
const HOLDS_OFF: float = 3.2
const SHAKE_EVERY: float = 0.45
const SHAKE: float = 0.22
const WARNING: String = "FR_CLOSE"
## The light she throws ahead of her onto the road when she is so near.
const NEAR_LIGHT_ENERGY: float = 5.0
const NEAR_LIGHT_RANGE: float = 15.0
## Gone from behind them, she comes out ahead after so long even when nobody rides on to the herd.
## Her leap over their heads into the herd before them (the owner's script of 2026-12-25): how long it takes, how high its
## middle is over the road, how long she tears at the herd before she comes at them, and the jolt of it.
const JUMP_SECONDS: float = 1.9
const JUMP_HEIGHT: float = 14.0
const LAND_SECONDS: float = 1.7
const JUMP_SHAKE: float = 0.4
const LAND_SHAKE: float = 0.55
const WIND: String = "ai:wind_gust"
## Where she comes down, between the middle of the herd and its far end.
const LANDS: float = 0.6
## A rider slower than this for this long has stopped: she runs at them at LUNGE_SPEED.
const STOP_SPEED: float = 1.2
const STOP_GRACE: float = 0.8
const LUNGE_SPEED: float = 12.0
const CATCH_REACH: float = 2.0
## Where she comes from when she is not already in sight: this far behind the last of them, along the road.
const START_BEHIND: float = 45.0
## A lamp bursts when she passes this near under it (flat metres).
const LAMP_REACH: float = 6.0
## At the herd nearly every lamp from here (metres back from the turn) on bursts; the one nearest to where she climbs out
## stays, so that she is seen.
const DARK_FROM: float = 60.0
## Off the road within this far of the turn counts as having turned off.
const TURN_AREA: float = 60.0
## Her legs grab at a cow she throws for so long.
const GRAB_SECONDS: float = 0.35
## With her while she runs: a red glow on her and on the cows she throws (figures only, the road stays dark), so that she
## is seen behind them and beyond the herd. In front of her and above.
const GLOW_FROM: Vector3 = Vector3(0.0, 4.2, -5.0)
const GLOW_RANGE: float = 17.0
const GLOW_ENERGY: float = 3.4
## She climbs out behind the herd when they are so far before the artist's trigger: she is through it before they turn.
const BURST_EARLIER: float = 7.0
const PASSES_THROUGH: Array[String] = ["*guardrail*", "*_lamps*"]
const LAMP_POP: AudioStream = preload("res://assets/audio/map_v15/lamp_pop.wav")
const THUNDER: AudioStream = preload("res://assets/audio/map_v15/cow_thunder_chase.wav")
const THUNDER_DB: float = 7.0
const THUNDER_REACH: float = 160.0
const HINT: String = "FR_HINT_TURN_RIGHT"

var phase: Phase = Phase.READY
var cow: N1Zorka
var stage: CowStage
var scatter: HerdScatter
var herd: Array[HerdCow] = []
var narrator: StoryNarrator
## Where the road turns off to the right, down into the field.
var turn: Vector3 = Vector3.INF
## Along the road (x): when the last of them is here she leaps.
var burst_from: float = INF
## Where she comes down in the herd.
var lands_at: Vector3 = Vector3.INF
var fog: RoadFog
## The one she runs after now (the last of them, the nearest to her).
var prey: Player
## For tests and the bot.
var lamps_burst: int = 0
var run_time: float = 0.0

var _rubber: ChaseRubber = ChaseRubber.new()
var _clock: float = 0.0
var _jump_from: Vector3 = Vector3.ZERO
var _stopped_for: float = 0.0
## Host: by peer, how long she has been right behind them since the warning, and the seconds until the next jolt.
var _warned: Dictionary[int, float] = {}
var _shake_in: float = 0.0
var _near_light: OmniLight3D
var _steppe: Node3D
var _glow_on_her: OmniLight3D
var _lamps: Array[Node3D] = []
var _burst: Dictionary[int, bool] = {}
var _held_from: Phase = Phase.ROAD
var _thunder: AudioStreamPlayer3D


static func create(parent: Node, the_cow: N1Zorka, the_stage: CowStage, the_scatter: HerdScatter, the_narrator: StoryNarrator, steppe: Node3D) -> SteppeChase:
	var chase: SteppeChase = SteppeChase.new()
	# Named before it is added: it has RPCs (docs/PROJECT_CONTEXT.md, language session).
	chase.name = "Chase"
	chase._steppe = steppe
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
	chase.turn = SteppeKit.marker(steppe, "trigger_turn_right_field")
	chase.burst_from = SteppeKit.marker(steppe, "trigger_herd_cow_burst").x - BURST_EARLIER
	chase.lands_at = SteppeKit.marker(steppe, "marker_herd_transform").lerp(SteppeKit.marker(steppe, "marker_cow_herd_behind"), LANDS)
	chase._find_lamps(steppe)
	parent.add_child(chase)
	return chase


func is_on() -> bool:
	return phase in [Phase.ROAD, Phase.JUMP, Phase.BURST, Phase.RUN, Phase.HELD]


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
	cow.shrugs_off_bikes = true
	cow.voice.speak(&"cow_roar")
	_apply_thunder.rpc(true)
	scatter.remember()
	_nothing_stops_her()
	_apply_free_way.rpc()
	phase = Phase.ROAD
	_clock = 0.0
	_stopped_for = 0.0
	run_time = 0.0
	return true


## Host: bikes that were left behind, the guardrails and the lamp posts do not hold her up; the ground still carries her.
func _nothing_stops_her() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		if node is PhysicsBody3D:
			cow.add_collision_exception_with(node as PhysicsBody3D)
	for pattern: String in PASSES_THROUGH:
		for piece: Node in _steppe.find_children(pattern, "", true, false):
			if piece is PhysicsBody3D:
				cow.add_collision_exception_with(piece as PhysicsBody3D)
			for body: Node in piece.find_children("*", "PhysicsBody3D", true, false):
				cow.add_collision_exception_with(body as PhysicsBody3D)


## Every peer (whoever rides moves their own bike): the bikes left standing by the road do not hold up a rider either, nor
## do the riders each other. For the rest of this level.
@rpc("authority", "call_local", "reliable")
func _apply_free_way() -> void:
	var bikes: Array[Node] = get_tree().get_nodes_in_group(&"vehicles")
	for bike: Node in bikes:
		for other: Node in bikes:
			if bike != other and bike is Vehicle and other is Vehicle:
				(bike as Vehicle).pass_through(other as Vehicle)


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
				_leap()
		Phase.JUMP:
			_fly(living)
		Phase.BURST:
			# She tears the cows apart where she came down; then she comes at them.
			cow.drive_to(_nearest(living, cow.global_position).global_position, Zorka.TROT_SPEED)
			var shoved: HerdCow = scatter.scatter_around()
			if shoved != null:
				_grab(shoved)
			if _clock >= LAND_SECONDS:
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
		_calm_down()
		_apply_thunder.rpc(false)
		cow.shrugs_off_bikes = false
		cow.hold()
		stage.leave()


## Host: they are in the field, and she is another one's now (`FieldRide`), as she runs.
func give_her_away() -> void:
	if phase != Phase.READY and phase != Phase.DONE:
		phase = Phase.DONE
		_calm_down()
		_apply_thunder.rpc(false)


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
	_calm_down()
	cow.shrugs_off_bikes = false
	cow.set_leg_length(0.0)
	cow.set_combat(false, false)
	scatter.reset()
	_relight.rpc()
	_apply_thunder.rpc(false)


# ---- the run ------------------------------------------------------------------------------------------------

## She runs after the one nearest to her: just behind a rider at full speed, nearer and nearer to a slow one.
func _hunt(delta: float, team: Array[Player]) -> void:
	prey = _nearest(team, cow.global_position)
	var apart: Vector3 = prey.global_position - cow.global_position
	var gap: float = Vector2(apart.x, apart.z).length()
	var speed: float = speed_of(prey)
	_stopped_for = _stopped_for + delta if speed < STOP_SPEED else 0.0
	_warn(delta, gap)
	var pace: float = pace_for(speed, gap - (TURN_ROOM if _is_at_the_turn() else 0.0), _stopped_for - (TURN_GRACE if _is_at_the_turn() else 0.0), _is_in_corn(prey))
	if gap < HOLDS_OFF and not may_take():
		pace = minf(pace, speed)
	cow.drive_to(prey.global_position, pace)
	if gap < CATCH_REACH and absf(apart.y) < 2.5 and may_take():
		_catch(prey)


## Her speed after one who goes at `speed` and is `gap` metres ahead of her, who has been stopped for `stopped_for` s.
func pace_for(speed: float, gap: float, stopped_for: float, in_corn: bool = false) -> float:
	if stopped_for >= STOP_GRACE:
		return LUNGE_SPEED
	return maxf(_rubber.speed_for(speed, gap), PACE_IN_CORN if in_corn else PACE)


func _is_at_the_turn() -> bool:
	return phase == Phase.RUN and run_time < TURN_SECONDS


## Whether the one before her has been warned for long enough.
func may_take() -> bool:
	return prey != null and _warned.get(prey.get_multiplayer_authority(), 0.0) >= WARN_SECONDS


## Off the trampled track: the stalks hold the bike.
func _is_in_corn(player: Player) -> bool:
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	return ride != null and ride.surface == &"corn"


## Near the one before her: a roar at once, then jolt after jolt, the stronger the nearer.
func _warn(delta: float, gap: float) -> void:
	if gap > WARN_AGAIN:
		_calm_down()
		return
	var peer: int = prey.get_multiplayer_authority()
	if not _warned.has(peer):
		if gap > WARN_AT:
			return
		if _warned.is_empty():
			cow.voice.speak(&"cow_roar")
			_apply_near.rpc(true)
		_warned[peer] = 0.0
		_shake_in = 0.0
		prey.show_message(WARNING)
	_warned[peer] += delta
	_shake_in -= delta
	if _shake_in <= 0.0:
		_shake_in = SHAKE_EVERY
		if peer == multiplayer.get_unique_id() or multiplayer.get_peers().has(peer):
			_apply_jolt.rpc_id(peer, SHAKE * clampf(remap(gap, WARN_AT, CATCH_REACH, 0.7, 2.0), 0.7, 2.0))


func _calm_down() -> void:
	if not _warned.is_empty():
		_warned.clear()
		_apply_near.rpc(false)


## The peer she is behind: the ground shakes under it.
@rpc("authority", "call_local", "reliable")
func _apply_jolt(amount: float) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.is_multiplayer_authority() and is_finite(amount):
			player.shake(clampf(amount, 0.0, 1.0))


## Every peer: the red of her falls onto the road ahead of her, past the one she is behind.
@rpc("authority", "call_local", "reliable")
func _apply_near(on: bool) -> void:
	if _near_light == null:
		_near_light = OmniLight3D.new()
		_near_light.name = "NearLight"
		_near_light.position = GLOW_FROM
		_near_light.omni_range = NEAR_LIGHT_RANGE
		_near_light.light_color = CowReveal.GLOW_COLOUR
		_near_light.light_specular = 0.0
		_near_light.light_energy = 0.0
		cow.add_child(_near_light)
	_near_light.visible = true
	var fade: Tween = _near_light.create_tween()
	fade.tween_property(_near_light, ^"light_energy", NEAR_LIGHT_ENERGY if on else 0.0, 0.3)
	if not on:
		fade.tween_callback(func() -> void: _near_light.visible = false)


## How fast a player goes: the bike's speed when riding, else the body's.
func speed_of(player: Player) -> float:
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if ride != null:
		return absf(ride.speed)
	return Vector2(player.velocity.x, player.velocity.z).length()


func _catch(player: Player) -> void:
	_held_from = phase
	phase = Phase.HELD
	_calm_down()
	cow.hold()
	var ride: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if ride != null:
		ride.dismount_to_walk(player.get_multiplayer_authority())
	caught.emit(player)


# ---- the herd -------------------------------------------------------------------------------------------------

## The last of them has come to the herd, or somebody is down off the road there already.
func _at_the_herd(team: Array[Player]) -> bool:
	if _last_on_the_road(team).global_position.x >= burst_from:
		return true
	return team.any(func(player: Player) -> bool:
		return player.global_position.y < HerdScatter.ROAD_HEIGHT - 1.0 and _flat(player.global_position - turn) < TURN_AREA)


## Host: a peer joined in the middle of it: the lamps that are dark, her legs, and where the herd is now.
func send_state(peer_id: int) -> void:
	cow._apply_leg_length.rpc_id(peer_id, cow.leg_length)
	if phase == Phase.READY:
		return
	_dark_lamps.rpc_id(peer_id, PackedInt32Array(_burst.keys()))
	scatter.send_state(peer_id)
	_apply_thunder.rpc_id(peer_id, is_on())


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
		_glow(_lamps[index], false)


## Host: off the road behind them and over their heads. Nothing of her touches anybody on the way.
func _leap() -> void:
	phase = Phase.JUMP
	_clock = 0.0
	_calm_down()
	cow.hold()
	_jump_from = cow.global_position
	cow.voice.speak(&"cow_roar")
	if narrator != null:
		narrator.cue(WIND, _jump_from.lerp(lands_at, 0.3) + Vector3.UP * 5.0, 12.0, 1.1, 120.0)
	_apply_jolts.rpc(JUMP_SHAKE)
	if fog != null:
		fog.clear_to(RoadFog.CLEAR_ALL, 1.2)
	jumped.emit()


## How she flies: a high arc from where she was to where she comes down, `share` of the time gone.
static func arc(from: Vector3, to: Vector3, share: float) -> Vector3:
	return from.lerp(to, share) + Vector3.UP * JUMP_HEIGHT * 4.0 * share * (1.0 - share)


func _fly(team: Array[Player]) -> void:
	var share: float = clampf(_clock / JUMP_SECONDS, 0.0, 1.0)
	cow.velocity = Vector3.ZERO
	cow.global_position = arc(_jump_from, _on_ground(lands_at), share)
	if share < 1.0:
		return
	_darken_the_herd()
	# Down, and round to them at once.
	var last: Vector3 = _last_on_the_road(team).global_position
	cow.look_at(Vector3(last.x, cow.global_position.y, last.z), Vector3.UP)
	cow.voice.speak(&"cow_roar", lands_at + Vector3.UP)
	_apply_jolts.rpc(LAND_SHAKE)
	if Notebook.current != null:
		Notebook.current.give_hint(HINT)
	elif narrator != null:
		narrator.message(HINT)
	phase = Phase.BURST
	_clock = 0.0
	landed.emit()


## Every peer: the wind of her, and the ground when she comes down.
@rpc("authority", "call_local", "reliable")
func _apply_jolts(amount: float) -> void:
	_apply_jolt(amount)
	if StressDirector.current != null:
		StressDirector.current.clear_eyes(JUMP_SECONDS + LAND_SECONDS)


## The lamps at the herd burst one after another, all but the one she came down under.
func _darken_the_herd() -> void:
	var kept: int = -1
	for index: int in _lamps.size():
		if kept < 0 or _flat(_lamps[index].global_position - lands_at) < _flat(_lamps[kept].global_position - lands_at):
			kept = index
	for index: int in _lamps.size():
		if index != kept and not _burst.has(index) and _lamps[index].global_position.x >= turn.x - DARK_FROM:
			_burst[index] = true
			lamps_burst += 1
			_burst_lamp.rpc(index)


## Her legs grab at the cow she throws, for a moment.
func _grab(one: HerdCow) -> void:
	cow.reach_for(one)
	await get_tree().create_timer(GRAB_SECONDS).timeout
	if is_inside_tree() and is_instance_valid(cow):
		cow.retract()


# ---- the lamps ----------------------------------------------------------------------------------------------

## The street lamps along the road as far as the herd: the light anchors of the model that hold a light. Those round the
## bend beyond it stand too far off to burst. A lamp's halo and cone are the children of its light and go with it.
func _find_lamps(steppe: Node3D) -> void:
	if steppe == null:
		return
	for node: Node in steppe.find_children("light_s_l3_*", "Node3D", true, false):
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
	_pop(lamp)
	_glow(lamp, false)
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


func _pop(lamp: Node3D) -> void:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = LAMP_POP
	speaker.volume_db = 6.0
	speaker.pitch_scale = randf_range(0.9, 1.12)
	speaker.max_distance = 90.0
	speaker.unit_size = 8.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	lamp.add_child(speaker)
	speaker.play()


## The glass of the lamp itself (the emissive surface of the artist's mesh) lit or dark.
static func _glow(lamp: Node3D, lit: bool) -> void:
	var mesh: MeshInstance3D = lamp.get_parent() as MeshInstance3D
	if mesh == null or mesh.mesh == null or mesh.mesh.get_surface_count() < 2:
		return
	var glass: StandardMaterial3D = mesh.get_active_material(1) as StandardMaterial3D
	if glass == null:
		return
	if mesh.get_surface_override_material(1) == null:
		glass = glass.duplicate() as StandardMaterial3D
		mesh.set_surface_override_material(1, glass)
	glass.emission_energy_multiplier = 1.0 if lit else 0.0
	glass.albedo_color = Color.WHITE if lit else Color(0.08, 0.08, 0.09)


## Every peer: the thunder of her run, as long as she is after them.
@rpc("authority", "call_local", "reliable")
func _apply_thunder(on: bool) -> void:
	if _thunder == null:
		_thunder = AudioStreamPlayer3D.new()
		_thunder.name = "Thunder"
		_thunder.stream = THUNDER
		_thunder.volume_db = THUNDER_DB
		_thunder.unit_size = 10.0
		_thunder.max_distance = THUNDER_REACH
		_thunder.bus = Settings.BUS_SFX
		_thunder.finished.connect(_thunder.play)
		cow.add_child(_thunder)
		_glow_on_her = OmniLight3D.new()
		_glow_on_her.name = "ChaseGlow"
		_glow_on_her.position = GLOW_FROM
		_glow_on_her.omni_range = GLOW_RANGE
		_glow_on_her.light_color = CowReveal.GLOW_COLOUR
		_glow_on_her.light_energy = GLOW_ENERGY
		_glow_on_her.light_specular = 0.0
		FigureLight.limit(_glow_on_her)
		cow.add_child(_glow_on_her)
	FigureLight.mark(cow)
	_glow_on_her.visible = on
	if on and not _thunder.playing:
		_thunder.play()
	elif not on:
		_thunder.stop()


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
		_glow(lamp, true)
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
