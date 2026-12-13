class_name Zorka
extends CharacterBody3D
## The cow (docs/GDD.md section 9.2). The host thinks and moves her; clients only see her.
## She hears noise events, sees in a cone, chases, charges in a straight line,
## searches, gives up, and can be stunned by a flare. Placeholder body made of boxes.

## Host: a chase ended because she lost the target (or the Director sent her away) while the
## target is alive: an "escape" for the escalation (docs/GDD.md 9.1 rule 5). `at` is where it ended.
signal chase_lost(target_peer: int, at: Vector3)

enum State { PATROL, ALERT, INVESTIGATE, CHASE, WINDUP, CHARGE, RECOVER, SEARCH, STUNNED, FLEE, CHECK_SPOT, BACKSTAGE }

## While searching on the spot she turns this fast (radians per second), so nobody stands unseen behind her.
## Noise this much further from where she is already heading makes her stop and bellow again.
const NEW_ALERT_DISTANCE: float = 8.0
const SEARCH_TURN_SPEED: float = 1.1
const WALK_SPEED: float = 1.8
const TROT_SPEED: float = 4.0
const CHASE_SPEED: float = 4.8
const CHARGE_SPEED: float = 8.5
const CHARGE_MAX_SECONDS: float = 2.5
const CHARGE_TURN: float = 0.5
const TURN_RATE: float = 2.5
const RECOVER_SECONDS: float = 2.0
const WINDUP_SECONDS: float = 0.8
const ALERT_SECONDS: float = 1.0
const ATTACK_RANGE: float = 1.5
## Extra reach (metres) towards a rider, because the vehicle's body keeps her away from the seat.
const VEHICLE_REACH_BONUS: float = 2.3
const CHARGE_MIN_RANGE: float = 5.0
const CHARGE_MAX_RANGE: float = 14.0
const CHARGE_COOLDOWN: float = 6.0
const SIGHT_HALF_ANGLE: float = deg_to_rad(50.0)
const SIGHT_DARK: float = 10.0
const SIGHT_LIT: float = 20.0
const SIGHT_AROUND: float = 3.0
const LOSE_SECONDS: float = 4.0
const DOOM_SPEED_FACTOR: float = 1.3
## A hidden return point is "in view" when a player has a clear line to it within this distance.
const BACKSTAGE_SEEN_RANGE: float = 40.0
const NOISE_ERROR_MIN: float = 2.0
const NOISE_ERROR_MAX: float = 4.0
const STUN_SECONDS: float = 5.0
const FLEE_SECONDS: float = 10.0
const IMMUNE_SECONDS: float = 30.0
const GIVE_UP_PATROL_SECONDS: float = 60.0
const HEAT_SECONDS: float = 3.0
## A hunt in progress at a checkpoint is saved as this pause backstage.
const BACKSTAGE_SAVED_PAUSE: float = 20.0
const SEND_EVERY_TICKS: int = 3
const CHECK_REACH: float = 8.0
const INVESTIGATE_SECONDS: float = 15.0
const STUCK_SECONDS: float = 3.0
const STUCK_DISTANCE: float = 0.4
const MAX_HEIGHT_GAP: float = 1.5
const CHECK_SECONDS: float = 4.0
const CHECK_AGAIN_SECONDS: float = 20.0
const DISTRACTED_BY: float = 6.0
const GRAVITY: float = 20.0
## Share of a vehicle's speed she matches, and the most she ever runs.
const VEHICLE_MATCH: float = 0.9
const VEHICLE_MATCH_CAP: float = 12.5
## A burning flare is looked at from this far (the farmer is drawn from further, `HandFlares`).
const FLARE_SEEN_RANGE: float = HandFlares.FARMER_DRAW_RANGE
const BELL_EVERY: float = 0.5
const BREATH_EVERY: float = 1.8
const SOUND_PATH: String = "res://assets/audio/sfx/cow_%s.wav"
const MODEL: PackedScene = preload("res://assets/models/creatures/zorka.glb")

var state: State = State.PATROL
## Per-monster tuning: the farmer reuses this brain but is slower and lunges instead of charging.
var speed_scale: float = 1.0
var charge_min_range: float = CHARGE_MIN_RANGE
var charge_max_range: float = CHARGE_MAX_RANGE
var charge_speed: float = CHARGE_SPEED
var walk_speed: float = WALK_SPEED
var trot_speed: float = TROT_SPEED
var chase_speed: float = CHASE_SPEED
var charge_seconds: float = CHARGE_MAX_SECONDS
var recover_seconds: float = RECOVER_SECONDS
var attack_range: float = ATTACK_RANGE
var sight_half_angle: float = SIGHT_HALF_ANGLE
var sight_dark: float = SIGHT_DARK
var sight_lit: float = SIGHT_LIT
## How long she keeps chasing a player she can no longer see.
var lose_seconds: float = LOSE_SECONDS
## Noises with a smaller radius than this are not heard at all (the farmer only hears loud events).
var min_noise_radius: float = 0.0
## The bell rings when she moves and is silent when she stops to listen.
var bell_ringing: bool = false
## 0 to 1: how much she has made out of what she is looking at. One meter per player (MA-34): reading
## gives the fullest, writing 0 empties them all (a flare, a catch), any other value sets them all.
var sight_meter: float = 0.0:
	get:
		var fullest: float = 0.0
		for value: float in _meters.values():
			fullest = maxf(fullest, value)
		return fullest
	set(value):
		if value <= 0.0:
			_meters.clear()
		else:
			for peer: int in _meters.keys():
				_meters[peer] = value
## Chapter 3 has no hiding-spot checks (docs/GDD.md section 9.2).
var checks_enabled: bool = true
## Whether a checkpoint saves and restores this monster (levels that place their monsters
## themselves on a restore, the farm and chapter 3, turn it off).
var saves_in_checkpoint: bool = true
## For tests: a fixed roll instead of a random one (0 to 1; negative = random).
var roll_override: float = -1.0
var difficulty: DifficultyTable = DifficultyTable.for_players(1)
## A story event that makes her hear further (chapter 5 enrage); survives the table being rebuilt.
var hearing_bonus: float = 1.0
var selector: TargetSelector = TargetSelector.new()

var _timer: float = 0.0
var _goal: Vector3 = Vector3.ZERO
var _last_known: Vector3 = Vector3.ZERO
var _lost_for: float = 0.0
var _charge_direction: Vector3 = Vector3.FORWARD
var _next_charge_at: float = 0.0
var _immune_until: float = 0.0
var _patrol_until: float = 0.0
var _clock: float = 0.0
var _heat: Dictionary[int, float] = {}
## Peer id -> that player's own sight meter.
var _meters: Dictionary[int, float] = {}
var _could_see: Dictionary[int, bool] = {}
var _rolled_at: Dictionary[int, float] = {}
var _check_spot: HideSpot
## Peer id -> the spot this monster saw that player go into (for the escalation headbutt).
var _saw_enter_spot: Dictionary[int, HideSpot] = {}
## The farmer's one weak-cue check per search has been used.
var _weak_check_used: bool = false
var _give_up_until: float = 0.0
var _pending_backstage: float = 0.0
var _players_counted: int = -1
var _stuck_at: Vector3 = Vector3.ZERO
var _stuck_timer: float = 0.0
var _next_rescore: float = 0.0
var _ticks: int = 0
var _agent: NavigationAgent3D
var _label: Label3D
var _target_pose: Transform3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Every sound she started, by name (for tests and the debug view).
var sound_log: Array[String] = []
var _sounds: Dictionary[String, AudioStreamPlayer3D] = {}
var _audio_state: State = State.PATROL
var _bell_clock: float = 0.0
var _breath_clock: float = 0.0


## Whether a point is inside her view cone: forward is where she faces.
static func in_cone(forward: Vector3, to_target: Vector3, half_angle: float = SIGHT_HALF_ANGLE) -> bool:
	var flat_forward: Vector3 = Vector3(forward.x, 0.0, forward.z).normalized()
	var flat_to: Vector3 = Vector3(to_target.x, 0.0, to_target.z)
	if flat_to.length() < 0.01:
		return true
	return flat_forward.angle_to(flat_to.normalized()) <= half_angle


## How far she can see a player: 10 m in the dark, 20 m if lit.
static func sight_range(is_lit: bool) -> float:
	return SIGHT_LIT if is_lit else SIGHT_DARK


## Whether a player at this offset is noticed, ignoring walls: the cone and the range,
## or the small circle all around for somebody running.
static func notices(forward: Vector3, to_target: Vector3, is_lit: bool, is_running: bool) -> bool:
	var distance: float = to_target.length()
	if is_running and distance <= SIGHT_AROUND:
		return true
	return distance <= sight_range(is_lit) and in_cone(forward, to_target)


## Whether a player at this offset is noticed by THIS monster (its own cone and ranges).
func sees_player(offset: Vector3, is_lit: bool, is_running: bool) -> bool:
	var distance: float = offset.length()
	if is_running and distance <= SIGHT_AROUND:
		return true
	return distance <= (sight_lit if is_lit else sight_dark) and in_cone(-global_basis.z, offset, sight_half_angle)


## How fast the sight meter fills at this distance (1 = the table's time). The cow: always 1.
func sight_rate(_distance: float) -> float:
	return 1.0


## Seconds the sight meter needs to fill, from the difficulty table (the farmer's own column).
func sight_fill_seconds() -> float:
	return difficulty.cow_sight_seconds


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 1
	add_to_group(&"monsters")
	if saves_in_checkpoint:
		add_to_group(&"stateful")
	_build_body()
	for sound: String in ["bell", "bellow", "breath"]:
		_sounds[sound] = _make_player(sound)
	_agent = NavigationAgent3D.new()
	_agent.radius = 0.7
	_agent.height = 1.9
	_agent.path_desired_distance = 0.6
	_agent.target_desired_distance = 1.0
	add_child(_agent)
	_target_pose = global_transform
	_rng.randomize()
	if multiplayer.is_server() and NoiseSystem.current != null:
		NoiseSystem.current.noise_made.connect(_on_noise)
	elif multiplayer.is_server():
		# The system may be added a moment later.
		get_tree().process_frame.connect(_find_noise_system, CONNECT_ONE_SHOT)
	_pick_patrol_goal()


func _find_noise_system() -> void:
	if NoiseSystem.current != null:
		NoiseSystem.current.noise_made.connect(_on_noise)


func _physics_process(delta: float) -> void:
	_clock += delta
	if not multiplayer.is_server():
		return
	_sync_difficulty()
	_decay_heat(delta)
	_try_pending_backstage()
	var candidates: Array[Dictionary] = _candidates()
	if _is_doom():
		_doom_hunt(delta)
	else:
		_update_sight(candidates, delta)
		_think(candidates, delta)
	_react_to_flares()
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -1.0
	move_and_slide()
	bell_ringing = _is_moving() and state not in [State.ALERT, State.SEARCH, State.STUNNED, State.RECOVER]
	_ticks += 1
	if _ticks % SEND_EVERY_TICKS == 0:
		_apply_pose.rpc(global_transform, state, bell_ringing)
	_update_label()


## The numbers of the table for the team size. With a Director the table changes only at a checkpoint
## (MA-37); without one (a bare test level) it follows the head count at once.
func _sync_difficulty() -> void:
	var count: int = get_tree().get_nodes_in_group(&"players").size()
	if MonsterDirector.current != null:
		difficulty = MonsterDirector.current.difficulty_for(count)
	elif count != _players_counted:
		_players_counted = count
		difficulty = DifficultyTable.for_players(count)


func _process(delta: float) -> void:
	_update_audio(delta)
	if multiplayer.is_server():
		return
	global_transform = global_transform.interpolate_with(_target_pose, clampf(delta * 12.0, 0.0, 1.0))


## Her voice, the same on every peer from the state: the bell rings while she moves and is
## silent when she listens, she bellows when she is alerted and before a charge, and breathes
## heavily while she hunts (docs/GDD.md section 9.2). Placeholder sounds made by tools/.
func _update_audio(delta: float) -> void:
	if state != _audio_state:
		_audio_state = state
		if state in [State.ALERT, State.WINDUP]:
			_play("bellow")
	if state == State.BACKSTAGE:
		return
	_bell_clock -= delta
	if bell_ringing and _bell_clock <= 0.0:
		_bell_clock = BELL_EVERY
		_play("bell", _rng.randf_range(0.92, 1.08))
	_breath_clock -= delta
	if state in [State.CHASE, State.CHARGE, State.RECOVER, State.SEARCH] and _breath_clock <= 0.0:
		_breath_clock = BREATH_EVERY
		_play("breath")


func _play(sound: String, pitch: float = 1.0) -> void:
	sound_log.append(sound)
	var player: AudioStreamPlayer3D = _sounds.get(sound)
	if player != null:
		player.pitch_scale = pitch
		player.play()
	if sound == "bellow":
		# A recorded snarl under her own bellow, lowered to something the size of a cow.
		Sfx.play_at(self, "monster_snarl", global_position + Vector3.UP * 1.4, -2.0, 0.55, 45.0)


func _make_player(sound: String) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = load(SOUND_PATH % sound) as AudioStream
	player.bus = Settings.BUS_SFX
	player.unit_size = 6.0
	player.max_distance = 45.0
	player.position = Vector3(0.0, 1.4, 0.0)
	add_child(player)
	return player


## Host only: a flare hits her. Stunned, then she flees, then she shrugs flares off for a while.
func on_stunned(seconds: float) -> void:
	# Flares have no effect during the doom sequence.
	if _is_doom():
		return
	if not multiplayer.is_server() or state in [State.STUNNED, State.FLEE] or _clock < _immune_until:
		return
	sight_meter = 0.0
	_enter(State.STUNNED, seconds)


func _on_noise(at: Vector3, radius: float, _kind: int, source_peer: int) -> void:
	if state in [State.STUNNED, State.FLEE, State.BACKSTAGE]:
		return
	if radius < min_noise_radius or global_position.distance_to(at) > radius * difficulty.hearing_multiplier * hearing_bonus:
		return
	if source_peer != 0:
		_heat[source_peer] = HEAT_SECONDS
		var maker: Player = _player_of(source_peer)
		if maker != null and maker.hiding.is_in_spot():
			maker.hiding.has_cue = true
	if state == State.CHECK_SPOT and _check_spot != null:
		if at.distance_to(_check_spot.global_position) >= DISTRACTED_BY:
			# A teammate made a noise elsewhere: she turns away from the spot.
			_goal = at
			_enter(State.ALERT, ALERT_SECONDS)
		# A noise at the spot itself only tells her she is right.
		return
	if state in [State.CHASE, State.WINDUP, State.CHARGE, State.RECOVER]:
		return
	var angle: float = _rng.randf() * TAU
	var error: float = _rng.randf_range(NOISE_ERROR_MIN, NOISE_ERROR_MAX)
	var heard_at: Vector3 = at + Vector3(cos(angle), 0.0, sin(angle)) * error
	# Footsteps arrive every quarter second: more noise while she is already alert or on her way
	# only moves her goal; it does not freeze her in a new bellow each time.
	if state == State.ALERT or (state == State.INVESTIGATE and _goal.distance_to(heard_at) < NEW_ALERT_DISTANCE):
		_goal = heard_at
		return
	_goal = heard_at
	_enter(State.ALERT, ALERT_SECONDS)


func _think(candidates: Array[Dictionary], delta: float) -> void:
	_timer -= delta
	velocity.x = 0.0
	velocity.z = 0.0
	match state:
		State.PATROL:
			_patrol(delta)
		State.ALERT:
			if _timer <= 0.0:
				_enter(State.INVESTIGATE, INVESTIGATE_SECONDS)
		State.INVESTIGATE:
			_consider_checks()
			if state != State.INVESTIGATE:
				return
			_walk_to(_goal, trot_speed * speed_scale, delta)
			# Arrived, out of time, or stuck against a wall: she looks around here.
			if _flat_distance(_goal) < 1.5 or _timer <= 0.0 or _is_stuck(delta):
				_last_known = _goal
				_enter(State.SEARCH, difficulty.search_seconds)
		State.CHASE:
			_chase(candidates, delta)
		State.WINDUP:
			_face(_charge_direction, delta, TURN_RATE)
			if _timer <= 0.0:
				_enter(State.CHARGE, charge_seconds)
		State.CHARGE:
			_charge(delta)
		State.RECOVER:
			if _timer <= 0.0:
				_enter(State.CHASE, 0.0)
		State.CHECK_SPOT:
			_check(delta)
		State.BACKSTAGE:
			if _timer <= 0.0:
				_return_from_backstage()
		State.SEARCH:
			_consider_checks()
			if _flat_distance(_last_known) > 1.5:
				_walk_to(_last_known, trot_speed * speed_scale, delta)
			else:
				# Sniffing in place: she turns slowly, so the sight cone sweeps round her.
				rotation.y += SEARCH_TURN_SPEED * delta
			if _timer <= 0.0:
				# Gave up: she patrols the nearby zone for a minute, then rests backstage.
				_enter(State.PATROL, 0.0)
				patrol_towards(_last_known)
				_give_up_until = _clock + GIVE_UP_PATROL_SECONDS
		State.STUNNED:
			if _timer <= 0.0:
				_after_stun()
		State.FLEE:
			_walk_to(_goal, trot_speed * speed_scale, delta)
			if _timer <= 0.0:
				_immune_until = _clock + IMMUNE_SECONDS
				_enter(State.PATROL, 0.0)


## What follows a flare stun. The cow flees for 10 s; the farmer overrides this (he hurries).
func _after_stun() -> void:
	_enter(State.FLEE, FLEE_SECONDS)


func _enter(next: State, seconds: float) -> void:
	state = next
	_timer = seconds
	match next:
		State.PATROL:
			_pick_patrol_goal()
		State.CHASE:
			_lost_for = 0.0
		State.SEARCH:
			_weak_check_used = false
		State.FLEE:
			_goal = _farthest_patrol_point()


func _patrol(delta: float) -> void:
	if _give_up_until > 0.0 and _clock >= _give_up_until:
		_give_up_until = 0.0
		go_backstage(_rng.randf_range(difficulty.backstage_min, difficulty.backstage_max))
		return
	if _clock < _patrol_until:
		return
	_walk_to(_goal, walk_speed * speed_scale, delta)
	if _flat_distance(_goal) < 1.5 or _is_stuck(delta):
		_patrol_until = _clock + 2.0
		_pick_patrol_goal()


func _chase(candidates: Array[Dictionary], delta: float) -> void:
	if _clock >= _next_rescore:
		_next_rescore = _clock + 0.5
		selector.choose(candidates, _clock)
	var target: Player = _player_of(selector.current)
	var sees: bool = false
	for candidate: Dictionary in candidates:
		if candidate["id"] == selector.current and float(candidate["visible"]) > 0.0:
			sees = true
	if target != null and sees:
		_last_known = target.global_position
		_lost_for = 0.0
	else:
		_lost_for += delta
		if _lost_for >= lose_seconds:
			_emit_chase_lost()
			_enter(State.SEARCH, difficulty.search_seconds)
			return
	var ride: Vehicle = Vehicle.of_peer(selector.current, get_tree())
	_walk_to(_last_known, chase_speed_for(chase_speed * speed_scale, ride.speed if ride != null else 0.0), delta)
	if target != null and _can_reach(target):
		_catch(target)
		return
	if target != null and sees and _clock >= _next_charge_at:
		var gap: float = _flat_distance(target.global_position)
		if gap >= charge_min_range and gap <= charge_max_range:
			_charge_direction = (target.global_position - global_position) * Vector3(1.0, 0.0, 1.0)
			_charge_direction = _charge_direction.normalized()
			_next_charge_at = _clock + CHARGE_COOLDOWN
			_enter(State.WINDUP, WINDUP_SECONDS)


func _charge(delta: float) -> void:
	_face(_charge_direction, delta, CHARGE_TURN)
	var forward: Vector3 = -global_basis.z
	velocity.x = forward.x * charge_speed
	velocity.z = forward.z * charge_speed
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead and _can_reach(player):
			_catch(player)
			return
	if _timer <= 0.0 or is_on_wall():
		_enter(State.RECOVER, recover_seconds)


## Hiding spots near her with somebody inside who gave a cue: she may go and look. What counts as
## a cue for her depends on the kind of spot (`HidingRules`); the farmer may check one spot per
## search on a weak (stale) cue once the escalation allows it.
func _consider_checks() -> void:
	if not checks_enabled:
		return
	for node: Node in get_tree().get_nodes_in_group(&"hide_spots"):
		var spot: HideSpot = node as HideSpot
		if spot.occupants.is_empty() or _flat_distance(spot.global_position) > CHECK_REACH:
			continue
		for peer: int in spot.occupants:
			var player: Player = _player_of(peer)
			if player == null or _clock - _rolled_at.get(peer, -999.0) < CHECK_AGAIN_SECONDS:
				continue
			var hiding: HideController = player.hiding
			var strong: bool = HidingRules.may_check(
				spot.kind, is_farmer(), hiding.was_seen_by(get_instance_id()), hiding.cue_noise or hiding.cue_habit
			)
			var weak: bool = not strong and hiding.weak_cue and _may_use_weak_cue(spot)
			if not strong and not weak:
				continue
			_rolled_at[peer] = _clock
			var roll: float = roll_override if roll_override >= 0.0 else _rng.randf()
			if roll < difficulty.hide_check_chance:
				if weak:
					_weak_check_used = true
					_commit_weak_check()
				_check_spot = spot
				_enter(State.CHECK_SPOT, CHECK_SECONDS)
				return


## The farmer overrides this (his rules differ, `HidingRules`).
func is_farmer() -> bool:
	return false


## A burning hand flare (MA-32): the cow keeps 3 m from it, whatever she is doing; the farmer overrides
## `_flare_drawn` to walk to it. Not during the doom sequence.
func _react_to_flares() -> void:
	if _is_doom() or state == State.BACKSTAGE:
		return
	var flare: WorldItem = HandFlares.nearest(get_tree(), global_position, FLARE_SEEN_RANGE)
	if flare == null:
		return
	if _flare_drawn(flare):
		return
	var speed: float = maxf(trot_speed * speed_scale, walk_speed)
	velocity = HandFlares.repelled_velocity(velocity, global_position, flare.global_position, speed)


## Whether this monster goes to the flare instead of avoiding it. The cow never does.
func _flare_drawn(_flare: WorldItem) -> bool:
	return false


## The farmer overrides this: a weak cue is enough only after escalation (docs/GDD.md 9.3).
func _may_use_weak_cue(_spot: HideSpot) -> bool:
	return false


## The farmer overrides this: the weak check was spent.
func _commit_weak_check() -> void:
	pass


## Host: the escalation has her go and headbutt the spot she saw a player enter (GDD 9.2).
## Returns the spot, or null when she saw nobody go in who is still inside.
func seen_spot_with_occupant() -> HideSpot:
	for peer: int in _saw_enter_spot.keys():
		var spot: HideSpot = _saw_enter_spot[peer]
		if is_instance_valid(spot) and spot.occupants.has(peer):
			return spot
	return null


## Host: checks this spot now, whatever the cue and the roll. False when she cannot (no checks, wrong state).
func force_check(spot: HideSpot) -> bool:
	if not multiplayer.is_server() or not checks_enabled or spot == null or spot.occupants.is_empty():
		return false
	if state in [State.STUNNED, State.FLEE, State.BACKSTAGE] or is_hunting():
		return false
	_check_spot = spot
	_enter(State.CHECK_SPOT, CHECK_SECONDS)
	return true


func _emit_chase_lost() -> void:
	var target: Player = _player_of(selector.current)
	if target != null and not target.is_dead:
		chase_lost.emit(selector.current, target.global_position)


func _check(delta: float) -> void:
	if _check_spot == null or _check_spot.occupants.is_empty():
		_enter(State.SEARCH, difficulty.search_seconds)
		return
	_walk_to(_check_spot.global_position, trot_speed * speed_scale, delta)
	if _flat_distance(_check_spot.global_position) <= ATTACK_RANGE + 0.8 and absf(_check_spot.global_position.y - global_position.y) < MAX_HEIGHT_GAP:
		for peer: int in _check_spot.occupants.duplicate():
			var victim: Player = _player_of(peer)
			if victim != null:
				_catch(victim, true)
		_check_spot = null
	elif _timer <= 0.0:
		_enter(State.SEARCH, difficulty.search_seconds)


## Whether she can see this player right now (for the Director's menace).
func sees(peer_id: int) -> bool:
	return _could_see.get(peer_id, false)


## Host only: the Director sends her to look around the zone of this position: the patrol
## point nearest to it, never the exact spot.
func patrol_towards(position_hint: Vector3) -> void:
	if state != State.PATROL:
		return
	var best: Vector3 = _goal
	var best_gap: float = INF
	for point: Node in get_tree().get_nodes_in_group(&"patrol_points"):
		var spot: Vector3 = (point as Node3D).global_position
		if spot.distance_to(position_hint) < best_gap:
			best_gap = spot.distance_to(position_hint)
			best = spot
	_goal = best
	_patrol_until = 0.0


## Host only: the Director sends her out of sight for a while (a peak is over).
func go_backstage(seconds: float) -> void:
	if not multiplayer.is_server() or state == State.BACKSTAGE:
		return
	_pending_backstage = seconds
	# She loses interest at once but only vanishes when nobody can see her (docs/GDD.md section 9.1).
	if state in [State.CHASE, State.WINDUP, State.CHARGE, State.RECOVER]:
		_emit_chase_lost()
		_enter(State.SEARCH, 2.0)
	_try_pending_backstage()


func _try_pending_backstage() -> void:
	if _pending_backstage <= 0.0 or state == State.BACKSTAGE or _is_in_view_of_a_player():
		return
	_enter(State.BACKSTAGE, _pending_backstage)
	_pending_backstage = 0.0
	selector.current = 0
	sight_meter = 0.0
	visible = false
	collision_layer = 0
	global_position = _backstage_point()
	_target_pose = global_transform


func _is_in_view_of_a_player() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead:
			continue
		var offset: Vector3 = global_position - player.global_position
		if offset.length() < 40.0 and _has_line_of_sight(player):
			return true
	return false


func _return_from_backstage() -> void:
	# Never pop up in front of somebody: wait until nobody can see this spot.
	if _seen_by_a_player(global_position):
		_timer = 2.0
		return
	visible = true
	collision_layer = 1 << 3
	_enter(State.PATROL, 0.0)


## True when a living player has a clear line to this point.
func _seen_by_a_player(spot: Vector3) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead:
			continue
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			spot + Vector3.UP * 1.4, player.global_position + Vector3.UP * 1.2, 1
		)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty() and spot.distance_to(player.global_position) < BACKSTAGE_SEEN_RANGE:
			return true
	return false


## A backstage point no player can see right now, as far from them as possible.
func _backstage_point() -> Vector3:
	var best: Vector3 = global_position
	var best_score: float = -INF
	for point: Node in get_tree().get_nodes_in_group(&"backstage_points"):
		var spot: Vector3 = (point as Node3D).global_position
		var nearest: float = INF
		var seen: bool = false
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			var player: Node3D = node as Node3D
			nearest = minf(nearest, spot.distance_to(player.global_position))
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				spot + Vector3.UP * 1.4, player.global_position + Vector3.UP * 1.2, 1
			)
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				seen = true
		var score: float = nearest - (1000.0 if seen else 0.0)
		if score > best_score:
			best_score = score
			best = spot
	return best


## Within the gore range, on her level, with nothing solid between, and not hidden.
func _can_reach(player: Player) -> bool:
	if player.is_dead or player.hiding.is_hidden():
		return false
	# A car or bike is no shelter: she reaches whoever sits in it from beside the vehicle's body.
	var reach: float = attack_range + (VEHICLE_REACH_BONUS if player.is_riding() else 0.0)
	if _flat_distance(player.global_position) > reach:
		return false
	if absf(player.global_position.y - global_position.y) >= MAX_HEIGHT_GAP:
		return false
	return _has_line_of_sight(player)


## Whether she has hardly moved for a few seconds while trying to walk.
func _is_stuck(delta: float) -> bool:
	_stuck_timer += delta
	if _stuck_timer < STUCK_SECONDS:
		return false
	var moved: float = global_position.distance_to(_stuck_at)
	_stuck_timer = 0.0
	_stuck_at = global_position
	return moved < STUCK_DISTANCE


func _catch(player: Player, _from_a_spot: bool = false) -> void:
	sight_meter = 0.0
	if DeathDirector.current != null:
		DeathDirector.current.kill(player.get_multiplayer_authority())
	_enter(State.SEARCH, difficulty.search_seconds)
	_last_known = player.global_position


## Who she can notice right now, with the inputs of the target score.
func _candidates() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead:
			continue
		var peer: int = player.get_multiplayer_authority()
		var offset: Vector3 = player.global_position - global_position
		var lit: bool = (player.get_node(^"%Flashlight") as Flashlight).is_on or LitArea.any_contains(get_tree(), player.global_position + Vector3.UP)
		var in_view: bool = (
			state != State.BACKSTAGE
			and sees_player(offset, lit, player.is_sprinting)
			and _has_line_of_sight(player)
		)
		var hidden: bool = player.hiding.is_hidden()
		# Seeing somebody go into a spot (the 0.8 s they are still visible) is a cue for HER.
		if (hidden and _could_see.get(peer, false)) or (player.hiding.is_entering() and in_view):
			_note_saw_enter(player)
		_could_see[peer] = in_view and not hidden
		var visible_now: bool = in_view and not hidden
		if hidden:
			# A silent hider is nobody's target (docs/GDD.md section 9.6).
			continue
		list.append({
			"id": peer, "visible": 1.0 if visible_now else 0.0, "in_light": 1.0 if lit else 0.0,
			"noise": clampf(_heat.get(peer, 0.0) / HEAT_SECONDS, 0.0, 1.0),
			"distance": offset.length(), "ignored": _ignored_of(peer),
		})
	return list


func _note_saw_enter(player: Player) -> void:
	var spot: HideSpot = player.hiding.spot
	if spot == null:
		return
	player.hiding.mark_seen_by(get_instance_id())
	_saw_enter_spot[player.get_multiplayer_authority()] = spot


## 0 to 1: how long the Director has left this player alone (the 10 % "recently ignored" weight).
func _ignored_of(peer: int) -> float:
	return MonsterDirector.current.ignored_of(peer) if MonsterDirector.current != null else 0.0


## Each player has a meter of their own: it fills while THAT player is seen and drains when not, so two
## people glimpsed in turn do not add up. A full meter means she has that player (MA-34).
func _update_sight(candidates: Array[Dictionary], delta: float) -> void:
	var present: Dictionary[int, bool] = {}
	var full: Array[Dictionary] = []
	for candidate: Dictionary in candidates:
		var peer: int = int(candidate["id"])
		present[peer] = true
		var meter: float = _meters.get(peer, 0.0)
		if float(candidate["visible"]) > 0.0:
			meter = minf(meter + delta * sight_rate(float(candidate["distance"])) / sight_fill_seconds(), 1.0)
		else:
			meter = maxf(meter - delta / 2.0, 0.0)
		_meters[peer] = meter
		if meter >= 1.0 and float(candidate["visible"]) > 0.0:
			full.append(candidate)
	# Somebody who left the list (hidden, dead, gone) cools down and is forgotten.
	for peer: int in _meters.keys():
		if not present.has(peer):
			_meters[peer] = maxf(_meters[peer] - delta / 2.0, 0.0)
			if _meters[peer] <= 0.0:
				_meters.erase(peer)
	if full.is_empty() or state not in [State.PATROL, State.ALERT, State.INVESTIGATE, State.SEARCH] or not _may_hunt():
		return
	selector.current = 0
	var chosen: int = selector.choose(full, _clock)
	var seen_player: Player = _player_of(chosen)
	if seen_player != null:
		_last_known = seen_player.global_position
	_enter(State.CHASE, 0.0)


## Chasing somebody on wheels she runs nearly as fast as they drive, up to a cap, so a chase
## stays a chase; on turns and against walls the vehicle still gains ground.
static func chase_speed_for(base: float, vehicle_speed: float) -> float:
	return maxf(base, minf(absf(vehicle_speed) * VEHICLE_MATCH, VEHICLE_MATCH_CAP))


## Only one monster hunts at a time: the Director holds the token.
func _may_hunt() -> bool:
	return MonsterDirector.current == null or MonsterDirector.current.may_hunt(self)


## Host only: the Director took the hunt away; this monster drops back to looking around.
## The doom sequence (docs/GDD.md section 13.3): both monsters go straight for the nearest survivor,
## hidden or not, faster, and nothing stops them.
func _is_doom() -> bool:
	return DeathDirector.current != null and DeathDirector.current.is_doomed and state != State.BACKSTAGE


func _doom_hunt(delta: float) -> void:
	var prey: Player = null
	var nearest: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead:
			continue
		var gap: float = _flat_distance(player.global_position)
		if gap < nearest:
			nearest = gap
			prey = player
	velocity.x = 0.0
	velocity.z = 0.0
	if prey == null:
		return
	if not is_hunting():
		_enter(State.CHASE, 0.0)
	_last_known = prey.global_position
	_walk_to(_last_known, chase_speed * DOOM_SPEED_FACTOR, delta)
	if nearest <= attack_range + (VEHICLE_REACH_BONUS if prey.is_riding() else 0.0):
		_catch(prey)


## Host only: a scripted sequence sends her to look at a place (as if she had heard a noise there).
func investigate(at: Vector3) -> void:
	if not multiplayer.is_server() or state in [State.STUNNED, State.FLEE, State.BACKSTAGE] or is_hunting():
		return
	_goal = at
	_enter(State.ALERT, ALERT_SECONDS)


func yield_hunt() -> void:
	if not multiplayer.is_server() or not is_hunting():
		return
	sight_meter = 0.0
	_enter(State.SEARCH, difficulty.search_seconds)


func is_hunting() -> bool:
	return state in [State.CHASE, State.WINDUP, State.CHARGE, State.RECOVER]


func _has_line_of_sight(player: Player) -> bool:
	# Crouching in tall plants hides from eyes (GDD 9.2), not from ears.
	if ConcealVolume.hides(get_tree(), player, _flat_distance(player.global_position)):
		return false
	var from: Vector3 = global_position + Vector3.UP * 1.4
	for height: float in sight_heights(player):
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, player.global_position + Vector3.UP * height, 1)
		ray.exclude = [get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return true
	return false


## The three points she looks at: head, chest and feet (docs/TECH_ARCHITECTURE.md 7), lower if crouched.
func sight_heights(player: Player) -> Array[float]:
	var stance: Stance = player.get_node_or_null(^"%Stance") as Stance
	if stance != null and stance.is_crouched:
		return [0.9, 0.6, 0.25]
	return [1.55, 1.1, 0.3]


func _decay_heat(delta: float) -> void:
	for peer: int in _heat.keys():
		_heat[peer] -= delta
		if _heat[peer] <= 0.0:
			_heat.erase(peer)


func _walk_to(goal: Vector3, speed: float, delta: float) -> void:
	_agent.target_position = goal
	var next: Vector3 = goal
	# Without a navigation mesh (a bare test floor) she walks straight at the goal.
	if _has_navigation() and not _agent.is_navigation_finished():
		next = _agent.get_next_path_position()
	var direction: Vector3 = (next - global_position) * Vector3(1.0, 0.0, 1.0)
	if direction.length() < 0.05:
		return
	direction = direction.normalized()
	_face(direction, delta, TURN_RATE)
	# A wide turn: she does not corner sharply, she goes where she faces.
	var forward: Vector3 = -global_basis.z
	var alignment: float = maxf(forward.dot(direction), 0.0)
	velocity.x = forward.x * speed * alignment
	velocity.z = forward.z * speed * alignment


func _has_navigation() -> bool:
	return not NavigationServer3D.map_get_regions(_agent.get_navigation_map()).is_empty()


func _face(direction: Vector3, delta: float, turn_rate: float) -> void:
	if direction.length() < 0.01:
		return
	var wanted: float = atan2(-direction.x, -direction.z)
	rotation.y = rotate_toward(rotation.y, wanted, turn_rate * delta)


func _pick_patrol_goal() -> void:
	var points: Array[Node] = get_tree().get_nodes_in_group(&"patrol_points")
	if points.is_empty():
		_goal = global_position
		return
	_goal = (points[_rng.randi() % points.size()] as Node3D).global_position


func _farthest_patrol_point() -> Vector3:
	var best: Vector3 = global_position
	var best_gap: float = -1.0
	for point: Node in get_tree().get_nodes_in_group(&"patrol_points"):
		var spot: Vector3 = (point as Node3D).global_position
		var gap: float = INF
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			gap = minf(gap, spot.distance_to((node as Node3D).global_position))
		if gap > best_gap:
			best_gap = gap
			best = spot
	return best


func _is_moving() -> bool:
	return Vector2(velocity.x, velocity.z).length() > 0.2


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _player_of(peer_id: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer_id:
			return node as Player
	return null


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(where: Transform3D, new_state: int, bell: bool) -> void:
	_target_pose = where
	state = new_state as State
	bell_ringing = bell
	visible = state != State.BACKSTAGE


# ---- checkpoints (docs/GDD.md 13.4: the monsters' starting positions) -----------------------

## What a checkpoint stores: where she is and PATROL or BACKSTAGE. A hunt in progress is saved as a
## pause backstage, so a reload never puts a hunter next to the players.
func get_state() -> Dictionary:
	var pause: float = _timer if state == State.BACKSTAGE else (BACKSTAGE_SAVED_PAUSE if is_hunting() else 0.0)
	var saved_state: State = State.BACKSTAGE if pause > 0.0 else State.PATROL
	return {
		"pos": [global_position.x, global_position.y, global_position.z], "yaw": rotation.y,
		"state": State.keys()[saved_state], "pause": pause,
	}


## Host only: puts her back (an unknown or broken entry changes nothing).
func set_state(saved: Dictionary) -> void:
	if not multiplayer.is_server() or not saved.get("pos") is Array or (saved["pos"] as Array).size() != 3:
		return
	for part: Variant in saved["pos"] as Array:
		if not (part is float or part is int) or not is_finite(float(part)):
			return
	var at: Array = saved["pos"]
	global_position = Vector3(float(at[0]), float(at[1]), float(at[2]))
	var yaw: Variant = saved.get("yaw", 0.0)
	rotation.y = float(yaw) if (yaw is float or yaw is int) and is_finite(float(yaw)) else 0.0
	velocity = Vector3.ZERO
	_target_pose = global_transform
	reset_physics_interpolation()
	_reset_brain()
	var pause: Variant = saved.get("pause", 0.0)
	if str(saved.get("state", "PATROL")) == "BACKSTAGE" and (pause is float or pause is int) and float(pause) > 0.0:
		_enter(State.BACKSTAGE, float(pause))
		visible = false
		collision_layer = 0
	else:
		visible = true
		collision_layer = 1 << 3
		_enter(State.PATROL, 0.0)
	_apply_pose.rpc(global_transform, state, false)


## Forget the chase, the checks and the timers: a restored monster starts calm.
func _reset_brain() -> void:
	selector.current = 0
	sight_meter = 0.0
	_heat.clear()
	_could_see.clear()
	_rolled_at.clear()
	_saw_enter_spot.clear()
	_check_spot = null
	_pending_backstage = 0.0
	_give_up_until = 0.0
	_lost_for = 0.0
	_patrol_until = 0.0


func _update_label() -> void:
	if _label != null:
		_label.text = "%s  sight %.0f%%" % [State.keys()[state], sight_meter * 100.0]


func _build_body() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.4, 1.7, 2.8)
	shape.shape = box
	shape.position.y = 0.85
	add_child(shape)
	var model: Node3D = PsxMaterial.spawn(MODEL)
	add_child(model)
	LimbAnimator.attach(model, self, LimbAnimator.Kind.QUADRUPED)
	if OS.is_debug_build():
		_label = Label3D.new()
		_label.position = Vector3(0.0, 2.6, 0.0)
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.font_size = 48
		add_child(_label)
