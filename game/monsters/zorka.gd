class_name Zorka
extends CharacterBody3D
## The cow (docs/GDD.md section 9.2). The host thinks and moves her; clients only see her.
## She hears noise events, sees in a cone, chases, charges in a straight line,
## searches, gives up, and can be stunned by a flare. Placeholder body made of boxes.

## Host: a chase ended because she lost the target (or the Director sent her away) while the
## target is alive: an "escape" for the escalation (docs/GDD.md 9.1 rule 5). `at` is where it ended.
signal chase_lost(target_peer: int, at: Vector3)
## A scripted charge or walk (`scripted_charge`) reached its point (docs/story/NEW_MECHANICS.md M8.6).
signal script_reached
## Host: in the combat form she reached a player. `from_direction` is the flat direction from the player to her (where
## the attack comes from). The kill scene connects here; while nothing is connected the old kill runs as before.
signal caught_player(player: Player, from_direction: Vector3)

## HOLD (last, so saved numbers stay the same): she stands at the player she caught in the combat form and waits for
## the kill scene (`release_hold`) or for `HOLD_SECONDS`.
enum State { PATROL, ALERT, INVESTIGATE, CHASE, WINDUP, CHARGE, RECOVER, SEARCH, STUNNED, FLEE, CHECK_SPOT, BACKSTAGE, HOLD }
## A scripted move (`scripted_charge`): the bellow, the straight run, and standing there until `release_script`.
enum ScriptPhase { NONE, WINDUP, GO, HOLD }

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
## With `keeps_way` a new way is asked for when the goal has moved this far (metres).
const WAY_SHIFT: float = 0.3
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
const BELL_EVERY: float = 1.1
const BREATH_EVERY: float = 1.8
## Her chase loop level, the gallop level and how fast it fades (dB a second), and the speed that counts as a gallop.
const CHASE_LOOP_DB: float = 6.0
const HOOVES_DB: float = 12.0
const HOOVES_MAX_DB: float = 6.0
const HOOVES_FADE_DB: float = 60.0
const GALLOP_SPEED: float = 3.0
## So fast she gallops whatever she is about (she runs off).
const RUN_SPEED: float = 6.0
const SILENT_DB: float = -60.0
## A shotgun hit (M12): she is staggered this long and then goes on as before; a second hit inside the immune time does nothing.
const SHOT_STAGGER_SECONDS: float = 2.0
const SHOT_IMMUNE_SECONDS: float = 8.0
## A scripted charge (M8.6): the bellow before the run, how close counts as arrived, and the shove of a player in the way.
const SCRIPT_WINDUP_SECONDS: float = 0.8
const SCRIPT_REACH: float = 0.6
const SCRIPT_TURN: float = 6.0
const SHOVE_RADIUS: float = 1.2
const SHOVE_TRIGGER_DISTANCE: float = 3.0
const SHOVE_DISTANCE: float = 2.0
const SHOVE_LOCK_SECONDS: float = 1.0
const SHOVE_TRAUMA: float = 0.6
const SHOVE_COOLDOWN: float = 2.0
## The edge patrol (M17.4): a ring of this much give or take round the tower, a 6 s stare every 40 to 60 s, a bellow a minute.
const RING_JITTER: float = 3.0
const RING_STEP_METRES: float = 9.0
const RING_STARE_SECONDS: float = 6.0
const RING_STARE_MIN: float = 40.0
const RING_STARE_MAX: float = 60.0
const RING_BELLOW_EVERY: float = 60.0
const SOUND_PATH: String = "res://assets/audio/sfx/cow_%s.wav"
## Seconds she stands at a caught player when the kill scene does not release her sooner.
const HOLD_SECONDS: float = 4.0
## A client whose combat form disagrees with the host's regular sync for this long jumps to the host's (lost message,
## late joiner).
const SYNC_REPAIR_SECONDS: float = 0.5
## Seconds of the decay timeline a client may be off before the host's moment replaces its own.
const DECAY_TOLERANCE: float = 0.25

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

## Setting the agent's goal asks for a new way, and that every tick: between two equally long ways she may then turn back
## and forth for ever. With this the way is kept until the goal moves. (Off: the older maps are tuned without it.)
var keeps_way: bool = false

var _way_to: Vector3 = Vector3.INF
var _timer: float = 0.0
## Where she is heading. A point inside the light of the tower is moved to its edge (docs/story/NEW_MECHANICS.md M17).
var _goal: Vector3 = Vector3.ZERO:
	set(value):
		_goal = _outside_the_light(value)
var _last_known: Vector3 = Vector3.ZERO:
	set(value):
		_last_known = _outside_the_light(value)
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
## True while her chase breathing loop plays; the hooves loop while she gallops.
var _chase_audio: bool = false
var _hooves: AudioStreamPlayer3D
## What she says and when (the farmer has none).
var voice: CowVoice
var _bell_clock: float = 0.0
## The farmer's breathing clock (Farmer._update_audio); the cow breathes through her chase loop instead.
@warning_ignore("unused_private_class_variable")
var _breath_clock: float = 0.0
## What the chapter and the team size change (`CowTable`); the neutral table when there is no Director.
var _table: CowTable = CowTable.for_chapter(0, 1)
var _cow_model: Node3D
## Her body: one of five stages (S0 normal to S4 biped, `ZorkaClips.Stage`), drawn by `ZorkaForm`. The host decides the stage,
## everybody draws it. `auto_form` lets the chapter of the story choose it (`ZorkaClips.CHAPTER_STAGE`).
var form: ZorkaForm
var form_stage: int = ZorkaClips.Stage.S0
var auto_form: bool = true
## The combat form (docs/ZORKA_FORMS.md, `ZorkaCombat`): on every peer from the host. A chapter or a script can switch
## the rule off with `combat_enabled = false` (she stays a cow and chases at her old chase speed).
var combat: bool = false
var combat_enabled: bool = true
var _hold_peer: int = 0
var _combat_mismatch_since: float = -1.0
var _alone_for: float = 0.0
var _fallen: ZorkaHead
var _body_shape: CollisionShape3D
var _form_chapter: int = 0
var _form_state: State = State.PATROL
var _attack_until: float = 0.0
var _flinch_tween: Tween
## Seconds left of a shotgun stagger, and until when another hit does nothing.
var _staggered_left: float = 0.0
var _shot_immune_until: float = 0.0
## Shotgun hits that counted (for tests and the debug view).
var shots_taken: int = 0
## A scripted move in progress.
var _script_phase: ScriptPhase = ScriptPhase.NONE
var _script_point: Vector3 = Vector3.ZERO
var _script_speed: float = 0.0
var _script_ignores_players: bool = true
var _script_elapsed: float = 0.0
var _script_timeout: float = 0.0
var _shoved_until: Dictionary[int, float] = {}
## The edge patrol: 0 radius = off.
var _ring_centre: Vector3 = Vector3.ZERO
var _ring_radius: float = 0.0
var _ring_angle: float = 0.0
var _ring_direction: float = 1.0
var _ring_stare_at: float = 0.0
var _ring_stare_left: float = 0.0
var _ring_bellow_at: float = 0.0
## She is leaving the light because it just came on round her.
var _driven_out: bool = false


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


func _notification(what: int) -> void:
	# The fallen face lies in the level, not under her: it goes when she does.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_fallen):
		_fallen.queue_free()


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 1
	add_to_group(&"monsters")
	if saves_in_checkpoint:
		add_to_group(&"stateful")
	_build_body()
	for sound: String in ["bell", "bellow", "breath"]:
		_sounds[sound] = _make_player(sound)
	if not is_farmer():
		voice = CowVoice.create(self)
		voice.tune(_sounds["bell"], &"cow_bell")
		voice.tune(_sounds["bellow"], &"cow_alert")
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
	if form != null and form.is_busy():
		velocity.x = 0.0
		velocity.z = 0.0
	elif _script_phase != ScriptPhase.NONE:
		_script_think(delta)
	elif _staggered_left > 0.0:
		_staggered_left -= delta
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		_drive_out_of_the_light()
		var candidates: Array[Dictionary] = _candidates()
		if _is_doom():
			_doom_hunt(delta)
		else:
			_update_sight(candidates, delta)
			_think(candidates, delta)
		_react_to_flares()
	_keep_out_of_the_light(delta)
	_update_combat(delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -1.0
	# She does not walk into players: she slides off them (BodySeparation), never pushing anyone, and not while held.
	var own: Vector3 = velocity
	if _script_phase == ScriptPhase.NONE:
		velocity = BodySeparation.keep_monster_off_players(self, velocity, delta)
	var separated: bool = velocity != own
	move_and_slide()
	if separated:
		velocity = BodySeparation.after_move(self, own)
	bell_ringing = _is_moving() and state not in [State.ALERT, State.SEARCH, State.STUNNED, State.RECOVER]
	_ticks += 1
	if _ticks % SEND_EVERY_TICKS == 0:
		_apply_pose.rpc(global_transform, state, bell_ringing)
		var face: ZorkaHead = fallen_face()
		# The farmer has no form: he sends a plain body.
		_apply_form_sync.rpc(
			form_stage, form.decay_time if form != null else 0.0, form.decay_direction() if form != null else 0,
			face != null, face.global_transform if face != null else Transform3D.IDENTITY
		)
	_update_label()


## The numbers of the table for the team size. With a Director the table changes only at a checkpoint
## (MA-37); without one (a bare test level) it follows the head count at once.
func _sync_difficulty() -> void:
	var count: int = get_tree().get_nodes_in_group(&"players").size()
	if MonsterDirector.current != null:
		difficulty = MonsterDirector.current.difficulty_for(count)
		_table = MonsterDirector.current.cow_table()
		_form_from_chapter()
	elif count != _players_counted:
		_players_counted = count
		difficulty = DifficultyTable.for_players(count)


func _process(delta: float) -> void:
	_update_audio(delta)
	_update_form()
	if multiplayer.is_server():
		return
	_follow_host_poses()
	# The client's body plays the decay by itself; the face on the ground melts with it.
	combat = form != null and form.is_combat()
	_update_face()


## Her sounds that follow the state, the same on every peer (what she says between them is `CowVoice`): the bell rings
## while she moves, is silent when she listens and from the moment she hunts, she bellows when she is alerted and before a charge, and while she hunts her ragged
## breathing and growling follows her, with the gallop of her hooves while she runs (docs/GDD.md section 9.2).
## Generated sounds (AiSfx, CowSfx.CHASE_LOOP).
func _update_audio(delta: float) -> void:
	if state != _audio_state:
		_audio_state = state
		if state in [State.ALERT, State.WINDUP]:
			_play("bellow")
	var hunting: bool = state in [State.CHASE, State.CHARGE, State.RECOVER, State.SEARCH]
	if hunting != _chase_audio:
		_chase_audio = hunting
		if hunting:
			# The loop is her heavy breathing and growling while she hunts.
			sound_log.append("breath")
			CowSfx.play_chase_loop(self, CHASE_LOOP_DB)
		else:
			CowSfx.stop_chase_loop(self)
	var gallops: bool = voice.pace > (GALLOP_SPEED if state in [State.CHASE, State.CHARGE] else RUN_SPEED)
	_update_hooves(gallops and visible, delta)
	if state == State.BACKSTAGE:
		return
	_bell_clock -= delta
	if bell_ringing and visible and not is_hunting() and _bell_clock <= 0.0:
		_bell_clock = BELL_EVERY * _rng.randf_range(0.75, 1.3)
		_play("bell", _rng.randf_range(0.92, 1.08))


## The gallop loop follows her and fades with her speed; it is made once, the first time she runs.
func _update_hooves(galloping: bool, delta: float) -> void:
	if _hooves == null:
		if not galloping:
			return
		_hooves = AudioStreamPlayer3D.new()
		_hooves.name = "Hooves"
		_hooves.stream = AiSfx.loop("cow_hooves_loop")
		_hooves.bus = Settings.BUS_SFX
		_hooves.unit_size = 14.0
		_hooves.max_db = HOOVES_MAX_DB
		_hooves.max_distance = 160.0
		_hooves.area_mask = 1
		_hooves.volume_db = SILENT_DB
		add_child(_hooves)
	var target: float = HOOVES_DB if galloping else SILENT_DB
	_hooves.volume_db = move_toward(_hooves.volume_db, target, HOOVES_FADE_DB * delta)
	if galloping and not _hooves.playing:
		_hooves.play()
	elif not galloping and _hooves.playing and _hooves.volume_db <= SILENT_DB:
		_hooves.stop()


func _play(sound: String, pitch: float = 1.0) -> void:
	sound_log.append(sound)
	var player: AudioStreamPlayer3D = _sounds.get(sound)
	if player == null:
		return
	var take: AudioStream = _voice_take(sound)
	if take != null:
		player.stream = take
	player.pitch_scale = pitch
	player.play()


## A fresh take for a sound that has several (null keeps the player's own stream). The cow's bell and bellow are
## generated sets, a new take each time, never the same twice running; the farmer keeps his own voice.
func _voice_take(sound: String) -> AudioStream:
	match sound:
		"bell":
			return AiSfx.stream("cow_bell")
		"bellow":
			return AiSfx.stream("cow_alert")
	return null


func _make_player(sound: String) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = load(SOUND_PATH % sound) as AudioStream
	player.bus = Settings.BUS_SFX
	# Her bellow carries across the fields; the bell and her breath stay near her.
	player.unit_size = 10.0 if sound == "bellow" else 6.0
	player.max_distance = 120.0 if sound == "bellow" else 45.0
	player.area_mask = 1
	player.position = Vector3(0.0, 1.4, 0.0)
	add_child(player)
	return player


## Host only: a shotgun hit her from `from` (docs/story/NEW_MECHANICS.md M12). She is staggered for 2 s without
## fleeing and then goes on as she was; for the next 8 s a hit does nothing. A scripted move only flinches
## (the timeline does not change). Flares are stronger (`on_stunned`).
func on_shot(from: Vector3) -> void:
	if not multiplayer.is_server() or _clock < _shot_immune_until or _is_doom() or state == State.BACKSTAGE:
		return
	_shot_immune_until = _clock + SHOT_IMMUNE_SECONDS
	shots_taken += 1
	_apply_flinch.rpc(from)
	if _script_phase != ScriptPhase.NONE or state in [State.STUNNED, State.FLEE]:
		return
	_staggered_left = SHOT_STAGGER_SECONDS


## True while a shotgun hit holds her still.
func is_staggered() -> bool:
	return _staggered_left > 0.0


## True while a scripted move (`scripted_charge`) owns her.
func is_scripted() -> bool:
	return _script_phase != ScriptPhase.NONE


## Host only: parks her AI and sends her to `point` in a straight line: a bellow, then the run at `speed` (a speed
## below her chase speed is a walk without the bellow). While `ignore_players` is set she shoves a player in her
## way aside (2 m, input locked for a second, a camera shake) and never kills; otherwise she kills what she reaches.
## At the point she stands and breathes, and `script_reached` is emitted; she is held there until `release_script`.
func scripted_charge(point: Vector3, speed: float, ignore_players: bool) -> void:
	if not multiplayer.is_server() or speed <= 0.0 or not point.is_finite():
		return
	_script_point = Vector3(point.x, global_position.y, point.z)
	_script_speed = speed
	_script_ignores_players = ignore_players
	_script_elapsed = 0.0
	_script_timeout = _flat_distance(_script_point) / speed * 1.6 + 2.0 + SCRIPT_WINDUP_SECONDS
	_staggered_left = 0.0
	_pending_backstage = 0.0
	_driven_out = false
	selector.current = 0
	sight_meter = 0.0
	if state == State.BACKSTAGE:
		visible = true
		collision_layer = 1 << 3
	if speed >= chase_speed:
		_script_phase = ScriptPhase.WINDUP
		_enter(State.WINDUP, SCRIPT_WINDUP_SECONDS)
	else:
		_script_phase = ScriptPhase.GO
		_enter(State.CHARGE, _script_timeout)


## Host only: gives her AI back after a scripted move; she looks towards the nearest living player.
func release_script() -> void:
	if not multiplayer.is_server() or _script_phase == ScriptPhase.NONE:
		return
	_script_phase = ScriptPhase.NONE
	velocity.x = 0.0
	velocity.z = 0.0
	var prey: Player = _nearest_living_player()
	if prey == null:
		_enter(State.PATROL, 0.0)
		return
	_goal = prey.global_position
	_last_known = prey.global_position
	_enter(State.ALERT, ALERT_SECONDS)


## Host only: she walks a ring of `radius` metres (give or take 3) round `centre` at walking speed, stops every 40 to
## 60 s to stare at the nearest player for 6 s and bellows once a minute (the edge patrol of the light, M17.4). She stays
## a hunter outside the light. A radius of 0 or less puts her back on the patrol points.
func patrol_ring(centre: Vector3, radius: float) -> void:
	if not multiplayer.is_server():
		return
	_ring_radius = maxf(radius, 0.0) if is_finite(radius) else 0.0
	if _ring_radius <= 0.0:
		_ring_stare_left = 0.0
		return
	_ring_centre = centre
	_ring_angle = atan2(global_position.z - centre.z, global_position.x - centre.x)
	_ring_direction = 1.0 if _rng.randf() < 0.5 else -1.0
	_ring_stare_at = _clock + _rng.randf_range(RING_STARE_MIN, RING_STARE_MAX)
	_ring_stare_left = 0.0
	_ring_bellow_at = _clock + RING_BELLOW_EVERY
	if state == State.PATROL:
		_pick_patrol_goal()


## True while the edge patrol is on.
func is_ring_patrolling() -> bool:
	return _ring_radius > 0.0


## The state of the edge patrol for tests: the next stare in seconds of her clock.
func ring_stare_at() -> float:
	return _ring_stare_at


@rpc("authority", "call_local", "reliable")
func _apply_flinch(from: Vector3) -> void:
	_play("breath", 0.8)
	if _cow_model == null:
		return
	if _flinch_tween != null and _flinch_tween.is_valid():
		_flinch_tween.kill()
	var away: Vector3 = (global_position - from) * Vector3(1.0, 0.0, 1.0)
	var lean: float = deg_to_rad(14.0)
	_flinch_tween = create_tween()
	_flinch_tween.tween_property(_cow_model, "rotation:x", lean if away.length() > 0.01 else 0.0, 0.08)
	_flinch_tween.tween_property(_cow_model, "rotation:x", 0.0, 0.5)


@rpc("authority", "call_local", "reliable")
func _apply_bellow() -> void:
	_play("bellow")
	if form != null:
		form.cue(ZorkaClips.Intent.SCREAM)


## A scripted move: the AI is parked; the host runs the bellow, the straight run and the hold.
func _script_think(delta: float) -> void:
	_script_elapsed += delta
	velocity.x = 0.0
	velocity.z = 0.0
	var to_point: Vector3 = (_script_point - global_position) * Vector3(1.0, 0.0, 1.0)
	match _script_phase:
		ScriptPhase.WINDUP:
			_face(to_point.normalized(), delta, SCRIPT_TURN)
			if _script_elapsed >= SCRIPT_WINDUP_SECONDS:
				_script_phase = ScriptPhase.GO
				_enter(State.CHARGE, _script_timeout)
		ScriptPhase.GO:
			if to_point.length() <= SCRIPT_REACH or _script_elapsed > _script_timeout:
				_script_phase = ScriptPhase.HOLD
				_enter(State.RECOVER, 0.0)
				script_reached.emit()
				return
			var direction: Vector3 = to_point.normalized()
			_face(direction, delta, SCRIPT_TURN)
			velocity.x = direction.x * _script_speed
			velocity.z = direction.z * _script_speed
			if _script_ignores_players:
				_shove_players_in_the_way(direction)
			else:
				_gore_players_in_reach()
		ScriptPhase.HOLD:
			pass


## A living player within 1.2 m of her path and about to be run over is shoved aside, never hurt.
func _shove_players_in_the_way(direction: Vector3) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead:
			continue
		var peer: int = player.get_multiplayer_authority()
		var offset: Vector3 = (player.global_position - global_position) * Vector3(1.0, 0.0, 1.0)
		var along: float = offset.dot(direction)
		var side_offset: float = offset.dot(direction.cross(Vector3.UP))
		if along < -0.5 or offset.length() > SHOVE_TRIGGER_DISTANCE or absf(side_offset) > SHOVE_RADIUS:
			continue
		if _clock < _shoved_until.get(peer, 0.0):
			continue
		_shoved_until[peer] = _clock + SHOVE_COOLDOWN
		var side: Vector3 = direction.cross(Vector3.UP) * (1.0 if side_offset >= 0.0 else -1.0)
		_apply_shove.rpc(peer, side * SHOVE_DISTANCE)


## The owner of the shoved player moves him aside, locks his input for a second and shakes his camera.
@rpc("authority", "call_local", "reliable")
func _apply_shove(peer: int, shove: Vector3) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.get_multiplayer_authority() != peer or not player.is_multiplayer_authority():
			continue
		if player.fits_at(player.global_position + shove):
			player.global_position += shove
			player.reset_physics_interpolation()
		var camera: Camera3D = player.get_node_or_null(^"Head/Camera") as Camera3D
		if camera != null and camera.has_method(&"add_trauma"):
			camera.call(&"add_trauma", SHOVE_TRAUMA)
		player.input_locked = true
		get_tree().create_timer(SHOVE_LOCK_SECONDS).timeout.connect(_unlock_after_shove.bind(player))


func _unlock_after_shove(player: Player) -> void:
	if is_instance_valid(player):
		player.input_locked = false


func _gore_players_in_reach() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead and _can_reach(player):
			_catch(player)
			_enter(State.CHARGE, _script_timeout)
			return


func _nearest_living_player() -> Player:
	var best: Player = null
	var best_gap: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead:
			continue
		var gap: float = _flat_distance(player.global_position)
		if gap < best_gap:
			best_gap = gap
			best = player
	return best


# ---- the light of the tower (docs/story/NEW_MECHANICS.md M17) ---------------------------------------

## `point` itself, or the edge of the light it is in (the cow never aims inside).
func _outside_the_light(point: Vector3) -> Vector3:
	if not is_inside_tree():
		return point
	return LightFearZone.project(get_tree(), point)


## The light came on round her: she trots out to 40 m from its centre.
func _drive_out_of_the_light() -> void:
	if state == State.BACKSTAGE or _driven_out or not LightFearZone.blocks(get_tree(), global_position):
		return
	var way_out: Vector3 = LightFearZone.flee_point(get_tree(), global_position)
	_driven_out = true
	sight_meter = 0.0
	selector.current = 0
	_enter(State.FLEE, _flat_distance(way_out) / maxf(trot_speed * speed_scale, 0.5) + 2.0)
	_goal = way_out


## She never walks into the light: whatever carries her inward is taken away, along the edge she slides.
func _keep_out_of_the_light(delta: float) -> void:
	if velocity.x == 0.0 and velocity.z == 0.0:
		return
	var tree: SceneTree = get_tree()
	var ahead: Vector3 = global_position + Vector3(velocity.x, 0.0, velocity.z) * delta * 2.0
	if LightFearZone.blocks(tree, global_position) or not LightFearZone.blocks(tree, ahead):
		return
	var zone: LightFearZone = LightFearZone.zone_at(tree, ahead)
	var radial: Vector3 = (global_position - zone.global_position) * Vector3(1.0, 0.0, 1.0)
	if radial.length() < 0.01:
		return
	radial = radial.normalized()
	var inward: float = velocity.dot(radial)
	if inward < 0.0:
		velocity.x -= radial.x * inward
		velocity.z -= radial.z * inward


## Host only: a flare hits her. Stunned, then she flees, then she shrugs flares off for a while.
func on_stunned(seconds: float) -> void:
	# Flares have no effect during the doom sequence.
	if _is_doom():
		return
	if not multiplayer.is_server() or state in [State.STUNNED, State.FLEE] or _clock < _immune_until or _script_phase != ScriptPhase.NONE:
		return
	sight_meter = 0.0
	_staggered_left = 0.0
	_enter(State.STUNNED, seconds)


func _on_noise(at: Vector3, radius: float, _kind: int, source_peer: int) -> void:
	if state in [State.STUNNED, State.FLEE, State.BACKSTAGE, State.HOLD]:
		return
	if radius < min_noise_radius or global_position.distance_to(at) > radius * difficulty.hearing_multiplier * hearing_bonus * _table.hearing_scale:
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
		State.HOLD:
			_hold_caught(delta)
		State.FLEE:
			_walk_to(_goal, trot_speed * speed_scale, delta)
			if _timer <= 0.0 or (_driven_out and not LightFearZone.blocks(get_tree(), global_position) and _flat_distance(_goal) < 1.5):
				# Out of the light is not a flare: no immunity from it.
				if not _driven_out:
					_immune_until = _clock + IMMUNE_SECONDS
				_driven_out = false
				_enter(State.PATROL, 0.0)


## The edge patrol's extras: the stare and the bellow. True while she stands staring (nothing else this tick).
func _ring_patrol(delta: float) -> bool:
	if _clock >= _ring_bellow_at:
		_ring_bellow_at = _clock + RING_BELLOW_EVERY
		_apply_bellow.rpc()
	if _ring_stare_left > 0.0:
		_ring_stare_left -= delta
		var prey: Player = _nearest_living_player()
		if prey != null:
			_face((prey.global_position - global_position) * Vector3(1.0, 0.0, 1.0), delta, TURN_RATE)
		return true
	if _clock >= _ring_stare_at:
		_ring_stare_left = RING_STARE_SECONDS
		_ring_stare_at = _clock + RING_STARE_SECONDS + _rng.randf_range(RING_STARE_MIN, RING_STARE_MAX)
		return true
	return false


## What follows a flare stun. The cow flees for 10 s; the farmer overrides this (he hurries).
func _after_stun() -> void:
	_enter(State.FLEE, FLEE_SECONDS)


func _enter(next: State, seconds: float) -> void:
	if state == State.HOLD and next != State.HOLD:
		# Whatever ends the hold (a flare, the Director, backstage, a script), the grab lets go on every peer.
		_hold_peer = 0
		retract()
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
	if _ring_radius > 0.0 and _ring_patrol(delta):
		return
	if _give_up_until > 0.0 and _clock >= _give_up_until:
		_give_up_until = 0.0
		if _ring_radius <= 0.0:
			go_backstage(_rng.randf_range(difficulty.backstage_min, difficulty.backstage_max) * _table.pause_scale)
		return
	if _clock < _patrol_until:
		return
	_walk_to(_goal, walk_speed * speed_scale, delta)
	if _flat_distance(_goal) < 1.5 or _is_stuck(delta):
		_patrol_until = _clock + 2.0
		_pick_patrol_goal()


func _chase(candidates: Array[Dictionary], delta: float) -> void:
	# He ran into the light: the chase is over (the selector would forget him, as the zone hides him from the candidates).
	var hunted: Player = _player_of(selector.current)
	if hunted != null and LightFearZone.blocks(get_tree(), hunted.global_position):
		_emit_chase_lost()
		_enter(State.SEARCH, difficulty.search_seconds)
		return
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
	var goal: Vector3 = _chase_goal(target, sees)
	if state != State.CHASE:
		return
	_walk_to(goal, chase_speed_for(hunt_speed() * speed_scale, ride.speed if ride != null else 0.0), delta)
	if target != null and _can_reach(target):
		_catch(target)
		return
	if target != null and sees and _clock >= _next_charge_at:
		_consider_charge(target)


## Where the chase runs to this tick: where the hunted one was last seen. A monster may know better (the farmer).
func _chase_goal(_target: Player, _sees: bool) -> Vector3:
	return _last_known


## Seen and near enough: she lowers her head for the charge.
func _consider_charge(target: Player) -> void:
	var gap: float = _flat_distance(target.global_position)
	if gap >= charge_min_range and gap <= charge_max_range and not _decay_blocks_charge(gap):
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
	if state != State.PATROL or _ring_radius > 0.0:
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
	if not multiplayer.is_server() or state == State.BACKSTAGE or _script_phase != ScriptPhase.NONE:
		return
	_pending_backstage = seconds
	# She loses interest at once but only vanishes when nobody can see her (docs/GDD.md section 9.1).
	if is_hunting():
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
	if player.is_dead or player.hiding.is_hidden() or LightFearZone.blocks(get_tree(), player.global_position):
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
	if state == State.HOLD:
		return
	if combat and _script_phase == ScriptPhase.NONE:
		var from: Vector3 = (global_position - player.global_position) * Vector3(1.0, 0.0, 1.0)
		var direction: Vector3 = from.normalized() if from.length() > 0.01 else -player.global_basis.z
		if not caught_player.get_connections().is_empty():
			# The kill scene has her now: she stops at the player and waits (`release_hold`). HOLD comes first, so a
			# handler may release her at once.
			sight_meter = 0.0
			_last_known = player.global_position
			_enter(State.HOLD, HOLD_SECONDS)
			_hold_peer = player.get_multiplayer_authority()
			caught_player.emit(player, direction)
			return
		caught_player.emit(player, direction)
	sight_meter = 0.0
	_apply_cue.rpc(ZorkaClips.Intent.ATTACK)
	if DeathDirector.current != null:
		DeathDirector.current.kill(player.get_multiplayer_authority())
	_after_kill(player.global_position)


## Who she can notice right now, with the inputs of the target score.
func _candidates() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_dead or LightFearZone.blocks(get_tree(), player.global_position):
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
	if not multiplayer.is_server() or state in [State.STUNNED, State.FLEE, State.BACKSTAGE] or is_hunting() or _script_phase != ScriptPhase.NONE:
		return
	_goal = at
	_enter(State.ALERT, ALERT_SECONDS)


func yield_hunt() -> void:
	if not multiplayer.is_server() or not is_hunting() or _script_phase != ScriptPhase.NONE:
		return
	sight_meter = 0.0
	_enter(State.SEARCH, difficulty.search_seconds)


func is_hunting() -> bool:
	return state in [State.CHASE, State.WINDUP, State.CHARGE, State.RECOVER, State.HOLD]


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


func _walk_to(wanted_goal: Vector3, wanted_speed: float, delta: float) -> void:
	var goal: Vector3 = _outside_the_light(wanted_goal)
	var speed: float = wanted_speed * _table.pace_scale
	if not keeps_way or goal.distance_to(_way_to) > WAY_SHIFT:
		_way_to = goal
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
	if _ring_radius > 0.0:
		_goal = _next_ring_point()
		return
	var points: Array[Node] = get_tree().get_nodes_in_group(&"patrol_points")
	if points.is_empty():
		_goal = global_position
		return
	_goal = (points[_rng.randi() % points.size()] as Node3D).global_position


## The next point of the edge patrol: a few metres further round the ring, its radius a little different each time.
func _next_ring_point() -> Vector3:
	_ring_angle += _ring_direction * RING_STEP_METRES / maxf(_ring_radius, 1.0)
	var radius: float = _ring_radius + _rng.randf_range(-RING_JITTER, RING_JITTER)
	return _ring_centre + Vector3(cos(_ring_angle), 0.0, sin(_ring_angle)) * radius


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


# ---- the five bodies (docs/ZORKA_FORMS.md) --------------------------------------------------------

## Host: puts her into a stage. S2 to S3 with `animated` plays the transformation (she stands still for 3.6 s).
func set_form(stage: int, animated: bool = true) -> void:
	if not multiplayer.is_server() or not ZorkaClips.is_valid_stage(stage):
		return
	_apply_form.rpc(stage, animated)


@rpc("authority", "call_local", "reliable")
func _apply_form(stage: int, animated: bool) -> void:
	if not ZorkaClips.is_valid_stage(stage):
		return
	form_stage = stage
	if form != null:
		form.set_stage(stage, animated)


## The stage, the decay and the fallen face again, a few times a second, for a peer that joined late or lost a
## reliable call. The decay is repaired only when it stays off for `SYNC_REPAIR_SECONDS` (the two kinds of message are
## not ordered, and a sync that overtakes the start must not skip the change).
@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_form_sync(stage: int, time: float, direction: int, face_down: bool, face_pose: Transform3D) -> void:
	if ZorkaClips.is_valid_stage(stage) and stage != form_stage:
		_apply_form(stage, false)
	if form == null or not is_finite(time):
		return
	_follow_face(face_down, face_pose)
	var off: bool = form.decay_direction() != signi(direction) or absf(form.decay_time - time) > DECAY_TOLERANCE
	if not off:
		_combat_mismatch_since = -1.0
	elif _combat_mismatch_since < 0.0:
		_combat_mismatch_since = _clock
	elif _clock - _combat_mismatch_since >= SYNC_REPAIR_SECONDS:
		_combat_mismatch_since = -1.0
		_set_decay_here(time, direction)


# ---- the decay into the tentacle form and the regeneration (ZorkaCombat) ------------------------------------

## Whether this monster ever decays now (never the farmer, never the spider or the biped).
func takes_combat_form() -> bool:
	return combat_enabled and not is_farmer() and ZorkaClips.kind_of(form_stage) == ZorkaClips.Kind.QUADRUPED


func is_in_tentacle_form() -> bool:
	return form != null and form.is_in_tentacle_form()


func is_regenerating() -> bool:
	return form != null and form.is_regenerating()


## Her speed in a chase. In the tentacle form she sprints at the table's `combat_chase_speed`; while she decays she
## keeps coming at her trot (she stops while the legs unfold); a whole cow keeps the old `chase_speed`.
func hunt_speed() -> float:
	if not takes_combat_form() or not combat:
		return chase_speed
	return difficulty.combat_chase_speed if is_in_tentacle_form() else trot_speed


## Host: start the decay (`on`) or the regeneration, on every peer at the same moment. Not `animated` jumps to the end.
func set_combat(on: bool, animated: bool = true) -> void:
	if not multiplayer.is_server() or (on and not takes_combat_form()) or form == null:
		return
	var time: float = form.decay_time
	if not animated:
		time = ZorkaCombat.TOTAL if on else ZorkaCombat.start_of(form_stage)
	_apply_decay.rpc(time, (1 if on else -1) if animated else 0)


## Every peer: the host's moment of the decay and its direction.
@rpc("authority", "call_local", "reliable")
func _apply_decay(time: float, direction: int) -> void:
	if not is_finite(time):
		return
	_set_decay_here(time, direction)


func _set_decay_here(time: float, direction: int) -> void:
	if form == null:
		return
	if absf(form.decay_time - time) > DECAY_TOLERANCE or direction == 0:
		form.set_decay(time, direction)
	if direction > 0:
		if form.decay_direction() <= 0:
			CowSfx.play_transform(global_position + Vector3.UP, 3.0)
		form.start_decay()
	elif direction < 0:
		form.start_regen()
	combat = form.is_combat()


## Host, every tick: decay when the one she hunts comes within 10 m; after a hunt, regenerate once nobody alive has
## been within 25 m for 4 s. Backstage, the spider, the biped and a switched-off rule make her her own body at once.
func _update_combat(delta: float) -> void:
	combat = form != null and form.is_combat()
	var allowed: bool = takes_combat_form() and state != State.BACKSTAGE
	if not allowed:
		if combat:
			set_combat(false, false)
			_free_face()
		return
	var hunting: bool = is_hunting() or _is_doom()
	var nearest: float = _nearest_gap()
	_alone_for = _alone_for + delta if nearest > ZorkaCombat.REGEN_RADIUS else 0.0
	# A charge runs to its end first (the decay would turn it into a sprint).
	var charging: bool = state in [State.WINDUP, State.CHARGE]
	if form.decay_direction() <= 0 and ZorkaCombat.should_transform(hunting, _prey_gap()) and _script_phase == ScriptPhase.NONE and not charging:
		set_combat(true, true)
	elif combat and form.decay_direction() >= 0 and ZorkaCombat.should_regenerate(hunting, _alone_for):
		set_combat(false, true)
	_update_face()


## No charge while the cow body decays, nor once the prey is close enough to start the decay: she keeps coming at her
## trot and sprints only in the tentacle form (where her charge is back).
func _decay_blocks_charge(gap: float) -> bool:
	if not takes_combat_form() or is_in_tentacle_form():
		return false
	return combat or gap <= ZorkaCombat.TRANSFORM_RANGE


## After a kill: anybody alive within the chase radius is hunted at once (she keeps the form); otherwise she searches.
func _after_kill(at: Vector3) -> void:
	var next: Player = _nearest_living_player()
	if combat and next != null and ZorkaCombat.should_keep_hunting(_flat_distance(next.global_position)):
		selector.current = next.get_multiplayer_authority()
		_last_known = next.global_position
		_enter(State.CHASE, 0.0)
		return
	_enter(State.SEARCH, difficulty.search_seconds)
	_last_known = at


## Flat distance to the one she hunts (the nearest living player when she has no target).
func _prey_gap() -> float:
	var hunted: Player = _player_of(selector.current)
	if hunted != null and not hunted.is_dead:
		return _flat_distance(hunted.global_position)
	return _nearest_gap()


func _nearest_gap() -> float:
	var nearest: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead:
			nearest = minf(nearest, _flat_distance(player.global_position))
	return nearest


# ---- the fallen face (ZorkaHead) -------------------------------------------------------------------

## The prop on the ground, or null.
func fallen_face() -> ZorkaHead:
	return _fallen if is_instance_valid(_fallen) else null


## Host: the face came off; it falls here and on every peer (one reliable event, then its pose in the sync).
func _on_face_fell() -> void:
	if not multiplayer.is_server() or form == null:
		return
	_spawn_face.rpc(form.face_rest_to_world())


@rpc("authority", "call_local", "reliable")
func _spawn_face(rest_to_world: Transform3D) -> void:
	_free_face()
	var face: MeshInstance3D = form.face_mesh() if form != null else null
	var parent: Node = get_parent()
	if face == null or parent == null:
		return
	var material: ShaderMaterial = face.get_surface_override_material(0) as ShaderMaterial
	if material == null:
		return
	_fallen = ZorkaHead.make(face.mesh, material, rest_to_world, multiplayer.is_server())
	_fallen.set_melt(0.0)
	parent.add_child(_fallen)


## Client: the host's face lies here (a late joiner makes it from this).
func _follow_face(face_down: bool, pose: Transform3D) -> void:
	if not face_down:
		return
	if fallen_face() == null:
		if form.is_regenerating() and ZorkaCombat.head_melt(form.decay_time) <= 0.0:
			return  # it melted away here a frame before it did on the host
		_spawn_face(form.face_rest_to_world())
	if fallen_face() != null:
		_fallen.follow(pose)


## Every peer: on the way back the face melts into the ground while it grows on her again, then it is gone.
func _update_face() -> void:
	if fallen_face() == null or form == null:
		return
	if form.is_regenerating() or not form.is_combat():
		var melt: float = 1.0 - ZorkaCombat.head_melt(form.decay_time)
		_fallen.set_melt(melt)
		if melt >= 1.0 or not form.is_combat():
			_free_face()


func _free_face() -> void:
	if fallen_face() != null:
		_fallen.queue_free()
	_fallen = null


func _hold_caught(delta: float) -> void:
	var held: Player = _player_of(_hold_peer)
	if held != null:
		_face((held.global_position - global_position) * Vector3(1.0, 0.0, 1.0), delta, TURN_RATE)
	if _timer <= 0.0 or held == null or held.is_dead:
		release_hold()


## Host: the kill scene needs her to keep holding for at least `seconds` more (game/kill/kill_director.gd).
func extend_hold(seconds: float) -> void:
	if state == State.HOLD:
		_timer = maxf(_timer, seconds)


## Host: the kill scene is done with her (or the hold timed out): she lets go and looks around.
func release_hold() -> void:
	if not multiplayer.is_server() or state != State.HOLD:
		return
	var held: Player = _player_of(_hold_peer)
	_hold_peer = 0
	retract()
	_after_kill(held.global_position if held != null else _last_known)


## The front pair of her flesh legs grabs at `target` (for the kill scene; it shows in the tentacle form). Called on the host it shows on every peer
## (the target travels as a node path, the same on every peer); called on a client it shows only there.
func reach_for(target: Node3D) -> void:
	if target == null or not target.is_inside_tree():
		return
	if multiplayer.is_server():
		_apply_reach.rpc(get_path_to(target))
	elif form != null:
		form.reach_for(target)


## Stage 3.5 (owner, 2026-12-22): her tentacle form with the four flesh legs `metres` long (0 = her own legs). Host:
## on every peer, and for anybody who joins later.
const GIANT_LEGS: float = 5.0
var leg_length: float = 0.0


func set_leg_length(metres: float, seconds: float = ZorkaLegGrowth.GROW_SECONDS) -> void:
	if multiplayer.is_server():
		_apply_leg_length.rpc(metres, seconds)


@rpc("authority", "call_local", "reliable")
func _apply_leg_length(metres: float, seconds: float = ZorkaLegGrowth.GROW_SECONDS) -> void:
	if not is_finite(metres) or not is_finite(seconds) or metres < 0.0 or metres > 20.0:
		return
	leg_length = metres
	if form != null:
		form.set_leg_length(metres, seconds)


## Brings the grabbing tentacles back (every peer when called on the host).
func retract() -> void:
	if multiplayer.is_server():
		_apply_reach.rpc(NodePath(""))
	elif form != null:
		form.retract()


@rpc("authority", "call_local", "reliable")
func _apply_reach(path: NodePath) -> void:
	if form == null:
		return
	var target: Node3D = get_node_or_null(path) as Node3D if not path.is_empty() else null
	if target != null:
		form.reach_for(target)
	else:
		form.retract()


@rpc("authority", "call_local", "reliable")
func _apply_cue(intent: int) -> void:
	if form == null or intent < 0 or intent > int(ZorkaClips.Intent.TRANSFORM):
		return
	if intent == int(ZorkaClips.Intent.ATTACK):
		_attack_until = _clock + ZorkaClips.seconds_of("attack")
	form.cue(intent as ZorkaClips.Intent)


func _on_box_changed(size: Vector3, centre_y: float) -> void:
	if _body_shape == null:
		return
	(_body_shape.shape as BoxShape3D).size = size
	_body_shape.position.y = centre_y


## The chapter of the story picks the body (host only; it is sent to the others by `set_form`).
func _form_from_chapter() -> void:
	if not auto_form or not multiplayer.is_server() or _table.chapter <= 0 or _table.chapter == _form_chapter:
		return
	_form_chapter = _table.chapter
	var stage: int = ZorkaClips.stage_for_chapter(_form_chapter)
	if stage != form_stage:
		set_form(stage, false)


## Every peer: what the body should do from her state and the cues of the changes of state.
func _update_form() -> void:
	if form == null:
		return
	var attentive: bool = state in [State.ALERT, State.CHASE, State.CHARGE, State.WINDUP, State.SEARCH, State.INVESTIGATE, State.CHECK_SPOT, State.STUNNED, State.HOLD]
	form.set_intent(ZorkaClips.Intent.STARE if attentive and form.speed < ZorkaClips.STILL_SPEED else ZorkaClips.Intent.MOVE)
	if state == _form_state:
		return
	var before: State = _form_state
	_form_state = state
	if _clock < _attack_until:
		return
	match state:
		State.ALERT:
			form.cue(ZorkaClips.Intent.ALERT)
		State.WINDUP:
			form.cue(ZorkaClips.Intent.SCREAM)
		State.SEARCH:
			form.cue(ZorkaClips.Intent.LOSE_TARGET if before in [State.CHASE, State.CHARGE] else ZorkaClips.Intent.SNIFF)


## Every peer: a story keeps her out of sight whatever her state says.
var is_kept_hidden: bool = false
## A client: poses sent before she was put somewhere else may still arrive for so long (milliseconds).
const STALE_POSE_MSEC: int = 200
var _poses_from: int = 0


## A client: the poses of the host are shown a moment late, blended between the two around that moment, every frame.
## Chasing the newest pose instead cut every corner through the wall beside it and stuttered (docs/TECH_ARCHITECTURE.md
## 5.6, the players do the same). It runs in `_process`, never in the physics step: a story may switch a monster's physics
## off on every peer (chapter 4 parks her so) and she must still follow the host. The body is placed by hand every frame,
## so physics interpolation is off for it on a client.
const HOST_POSE_DELAY: float = 0.1
## Farther than this between two poses is a jump to another place, not a step.
const HOST_POSE_JUMP: float = 4.0
var _host_pose_times: PackedFloat64Array = []
var _host_poses: Array[Transform3D] = []
var _host_pose_last: Transform3D = Transform3D.IDENTITY


func _buffer_pose(where: Transform3D) -> void:
	if not _host_poses.is_empty() and _host_poses[-1].origin.distance_to(where.origin) > HOST_POSE_JUMP:
		_host_pose_times.clear()
		_host_poses.clear()
	_host_pose_times.append(Time.get_ticks_usec() / 1000000.0)
	_host_poses.append(where)
	_host_pose_last = where


## A client, every physics step: where the host had her a moment ago. A pose set by hand (`snap_to`, a level that
## places her) is taken at once.
func _follow_host_poses() -> void:
	if physics_interpolation_mode != Node.PHYSICS_INTERPOLATION_MODE_OFF:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _target_pose != _host_pose_last:
		_host_pose_times.clear()
		_host_poses.clear()
		_host_pose_last = _target_pose
		global_transform = _target_pose
		reset_physics_interpolation()
		return
	if _host_poses.is_empty():
		return
	var shown: float = Time.get_ticks_usec() / 1000000.0 - HOST_POSE_DELAY
	while _host_poses.size() > 2 and _host_pose_times[1] <= shown:
		_host_pose_times.remove_at(0)
		_host_poses.remove_at(0)
	if _host_poses.size() == 1:
		global_transform = _host_poses[0]
		return
	var weight: float = clampf(inverse_lerp(_host_pose_times[0], _host_pose_times[1], shown), 0.0, 1.0)
	global_transform = _host_poses[0].interpolate_with(_host_poses[1], weight)


## A client: she is here from now on, without a glide from where she was.
func snap_to(at: Vector3, yaw: float) -> void:
	global_position = at
	rotation.y = yaw
	_target_pose = global_transform
	_poses_from = Time.get_ticks_msec() + STALE_POSE_MSEC
	reset_physics_interpolation()


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(where: Transform3D, new_state: int, bell: bool) -> void:
	if Time.get_ticks_msec() >= _poses_from:
		_target_pose = where
		_buffer_pose(where)
	state = new_state as State
	bell_ringing = bell
	visible = state != State.BACKSTAGE and not is_kept_hidden


# ---- checkpoints (docs/GDD.md 13.4: the monsters' starting positions) -----------------------

## What a checkpoint stores: where she is and PATROL or BACKSTAGE. A hunt in progress is saved as a
## pause backstage, so a reload never puts a hunter next to the players.
func get_state() -> Dictionary:
	var pause: float = _timer if state == State.BACKSTAGE else (BACKSTAGE_SAVED_PAUSE if is_hunting() else 0.0)
	var saved_state: State = State.BACKSTAGE if pause > 0.0 else State.PATROL
	return {
		"pos": [global_position.x, global_position.y, global_position.z], "yaw": rotation.y,
		"state": State.keys()[saved_state], "pause": pause, "form": form_stage,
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
	set_combat(false, false)
	_free_face()
	var saved_form: Variant = saved.get("form", null)
	if saved_form is int or saved_form is float:
		if ZorkaClips.is_valid_stage(int(saved_form)):
			set_form(int(saved_form), false)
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
	_hold_peer = 0
	_pending_backstage = 0.0
	_give_up_until = 0.0
	_lost_for = 0.0
	_patrol_until = 0.0


func _update_label() -> void:
	if _label != null:
		_label.text = "%s  sight %.0f%%" % [State.keys()[state], sight_meter * 100.0]


func _build_body() -> void:
	_body_shape = CollisionShape3D.new()
	_body_shape.shape = BoxShape3D.new()
	add_child(_body_shape)
	form = ZorkaForm.new()
	add_child(form)
	form.box_changed.connect(_on_box_changed)
	form.face_fell.connect(_on_face_fell)
	form.setup(form_stage)
	_cow_model = form
	if OS.is_debug_build():
		_label = Label3D.new()
		_label.position = Vector3(0.0, 2.6, 0.0)
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.font_size = 48
		add_child(_label)
