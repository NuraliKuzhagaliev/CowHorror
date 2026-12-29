class_name FieldPresence
extends Node3D
## What the hunt in the field sounds, looks and feels like at this machine (`FieldRide` says what happens, `FieldClaws` when a
## claw touches the ground). Everything has its own sound from its own place: each claw where it comes down, her breath where
## her head is, the whistle from the farm. The nearer she is, the less is left of the night; before the worst of it there is
## nothing at all. Sent by nobody: every peer makes it from what it knows.

const NODE_NAME: String = "FieldPresence"
## A step nearer than this is heard as a blow, farther off only through the ground; between the two as both.
const NEAR_STEP: Vector2 = Vector2(13.0, 24.0)
## How a step and a blow shake the view beside them, and how far off no more.
const STEP_SHAKE: float = 0.3
const BLOW_SHAKE: float = 0.75
const SHAKE_REACH: float = 26.0
const CHASE_REACH: float = 34.0
const VOICES: int = 8
## The big sounds have speakers of their own: her steps, eight a second in the chase, never cut one of them off.
const BIG: Array[String] = ["burst", "stab", "earth", "crack"]
const BIG_VOICES: int = 3
## How much of the night is gone (RiversideAmbience.hush) in each act; in LISTEN her closeness says it.
const HUSH: Dictionary[FieldHunt.Act, float] = {
	FieldHunt.Act.SILENCE: 0.88, FieldHunt.Act.WARNING: 1.0, FieldHunt.Act.TAKE: 1.0, FieldHunt.Act.GATE: 0.85, FieldHunt.Act.HUSH: 1.0,
	FieldHunt.Act.RING: 1.0, FieldHunt.Act.OVER: 1.0, FieldHunt.Act.WHISTLE: 1.0, FieldHunt.Act.GOES: 0.85, FieldHunt.Act.LULL: 0.72,
	FieldHunt.Act.BEEP: 1.0, FieldHunt.Act.CHASE: 0.6,
}
const LISTEN_HUSH: Vector2 = Vector2(0.08, 1.0)
## The roar behind them breaks off after so long.
const ROAR_CUT: float = 0.95
## In these nothing of her steps is heard.
const SILENT_STEPS: Array[FieldHunt.Act] = [FieldHunt.Act.SILENCE, FieldHunt.Act.HUSH, FieldHunt.Act.LULL, FieldHunt.Act.BEEP]
## Her breath: in, out, and the rest after it (s); beside them only from this closeness on, and softer (dB).
const REST_AFTER_BREATH: float = 0.45
const BREATH_FROM: float = 0.55
const BREATH_BESIDE: float = 3.0
const THROAT_EVERY: Vector2 = Vector2(6.0, 11.0)
const DRIP_EVERY: Vector2 = Vector2(0.8, 2.1)
const JOINT_CHANCE: float = 0.3
## The own breath: how loud on the ride, with her beside them, and let go when she has gone (dB).
const OWN_BREATH: Vector2 = Vector2(-23.0, -13.0)
const LET_GO: float = -7.0
const LET_GO_FOR: float = 4.0
const SILENT: float = -60.0
## The own heart under her: the time between two beats at first and at last (s).
const BEATS: Vector2 = Vector2(0.78, 1.22)
## Stalks slap the handlebar: so many a metre at a walk and at full speed.
const SLAPS: Vector2 = Vector2(0.28, 0.62)
## The whistle comes from the way to the farm, from so far off, so high.
const WHISTLE_FROM: float = 70.0
const WHISTLE_NEAR_THE_FENCE: float = 34.0
## The view of whoever a claw has stopped is thrown forward by this much (radians).
const NOD: float = 0.34
const NOD_DOWN: float = 0.1
const NOD_UP: float = 0.75
## The way through the corn: a place every so often (s), and how fast the stalks stand up again (a second).
const WAKE_EVERY: float = 0.4
const WAKE_FADES: float = 0.24
const WAKE_REACH: float = 3.0
const BEND_LOW: float = 3.6
const BEND_HIGH: float = 2.4
## Act 4: her own red on her, and the red that throws the riders' shadows ahead of them onto the track.
const GLOW_AT: Vector3 = Vector3(0.0, 4.4, -4.0)
const GLOW_RANGE: float = 17.0
const GLOW_ENERGY: float = 3.2
const THROW_BEHIND: float = 8.0
const THROW_HIGH: float = 3.6
const THROW_ENERGY: float = 4.2
const THROW_NEARER: float = 1.4
const THROW_RANGE: float = 46.0
const THROW_ANGLE: float = 44.0
const SHADOW_LONG: float = 7.5
## The place a claw is about to hit: the ground breaks open so wide (metres, from the first moment to the blow), the crops
## round it lie down, dust stands over it as high as she has lifted the claw, and the riders' shadows get out of the way.
const CRACK_WIDE: Vector2 = Vector2(2.4, 4.4)
const CRACK_STAYS: float = 1.0
const CRACK_BEND: float = 5.0
const CRACK_FLAT: Vector2 = Vector2(3.4, 3.0)
const CRACK_RISES: float = 0.5
const SHADOW_LEFT: float = 0.2
const SHADOW_FADES: float = 7.0
const DUST_HIGH: float = 2.6
## Under her a breath of the night's light on her skull, on her alone, so that it is a skull and not a hole in the sky.
const RIM_ENERGY: float = 0.95
const RIM_RANGE: float = 3.2
const RIM_COLOUR: Color = Color(0.55, 0.66, 0.9)
const OWN_LUNGS: GDScript = preload("res://game/player/breathing.gd")
const THUNDER: AudioStream = preload("res://assets/audio/map_v15/cow_thunder_chase.wav")
const THUNDER_DB: float = 5.0
const THUNDER_REACH: float = 130.0
const EARTH: Color = Color(0.13, 0.1, 0.07)
const CHAFF: Color = Color(0.42, 0.4, 0.24)
const DUST: Color = Color(0.52, 0.43, 0.34)
## The broken edge of a crack, and what is below it.
const CRACK_LIP: Color = Color(0.5, 0.38, 0.28)
const CRACK_DEEP: Color = Color(0.008, 0.005, 0.005)
const SLIME: Color = Color(0.3, 0.12, 0.1, 0.85)
const POOL: int = 6

var ride: FieldRide
## Every sound that was started, by name (tests read it).
var heard: Array[String] = []

var _claws: FieldClaws
var _act: FieldHunt.Act = FieldHunt.Act.DONE
var _since: float = 0.0
var _voices: Array[AudioStreamPlayer3D] = []
var _big_voices: Array[AudioStreamPlayer3D] = []
var _next_voice: int = 0
var _head_voice: AudioStreamPlayer3D
var _throat: AudioStreamPlayer3D
var _under: AudioStreamPlayer
var _heart: AudioStreamPlayer
var _own_breath: AudioStreamPlayer
var _slap: AudioStreamPlayer
var _tune: AudioStreamPlayer3D
var _thunder: AudioStreamPlayer3D
var _glow: OmniLight3D
var _throw: SpotLight3D
var _rim: OmniLight3D
var _breath_out: bool = false
var _breath_in: float = 0.0
var _throat_in: float = 4.0
var _drip_in: float = 1.0
var _beat_in: float = 0.0
var _let_go: float = 0.0
var _slap_way: float = 0.0
var _is_breath_held: bool = false
var _nod: float = -1.0
var _nodded: float = 0.0
var _wake: Array[Vector4] = []
var _wake_in: float = 0.0
var _earth: Array[CPUParticles3D] = []
var _chaff: Array[CPUParticles3D] = []
var _next_burst: int = 0
var _shadows: Array[Decal] = []
var _drop: MeshInstance3D
var _drop_to: float = 0.0
var _drop_speed: float = 0.0
var _string: MeshInstance3D
var _string_from: Vector3 = Vector3.INF
var _string_claw: int = 0
var _string_left: float = 0.0
var _crack: Decal
var _dust: CPUParticles3D
var _shadow_share: float = 1.0
var _crack_age: float = -1.0
var _crack_for: float = 1.0


static func create(of: FieldRide) -> FieldPresence:
	var made: FieldPresence = FieldPresence.new()
	made.name = NODE_NAME
	made.ride = of
	of.add_child(made)
	return made


func _ready() -> void:
	for index: int in VOICES:
		_voices.append(_speaker("claw_near"))
	for index: int in BIG_VOICES:
		_big_voices.append(_speaker("burst"))
	_head_voice = _speaker("breath_in")
	_throat = _speaker("throat")
	_tune = _speaker("whistle_far")
	_thunder = _speaker("claw_near")
	_thunder.stream = THUNDER
	_thunder.volume_db = THUNDER_DB
	_thunder.unit_size = 9.0
	_thunder.max_distance = THUNDER_REACH
	_thunder.finished.connect(_thunder.play)
	_under = _flat(FieldSfx.loop("under_loop"))
	_heart = _flat(FieldSfx.one("heart", 1))
	_own_breath = _flat(null)
	_slap = _flat(null)
	_build_lights()
	_build_dirt()


func _exit_tree() -> void:
	var fx: StressFx = _stress_fx()
	if fx != null:
		fx.is_heart_lent = false


## Every peer: her body of the field, or null when she has given it back.
func follow(claws: FieldClaws) -> void:
	_claws = claws
	if claws != null:
		claws.landed.connect(_on_landed)
		FigureLight.mark(ride.cow)
		_glow.reparent(ride.cow, false)


# ---- what the hunt says ---------------------------------------------------------------------------------------------------

func enter(act: FieldHunt.Act, before: FieldHunt.Act) -> void:
	_act = act
	_since = 0.0
	var is_chase: bool = act == FieldHunt.Act.CHASE
	_glow.visible = is_chase
	_throw.visible = is_chase
	_throw.shadow_enabled = Settings.flashlight_shadows()
	if is_chase:
		_thunder.play()
	else:
		_thunder.stop()
	if act in [FieldHunt.Act.SILENCE, FieldHunt.Act.LISTEN, FieldHunt.Act.WARNING, FieldHunt.Act.TAKE, FieldHunt.Act.GATE, FieldHunt.Act.HUSH,
			FieldHunt.Act.RING, FieldHunt.Act.OVER, FieldHunt.Act.WHISTLE, FieldHunt.Act.GOES, FieldHunt.Act.LULL, FieldHunt.Act.BEEP]:
		add_to_group(MusicDirector.SILENCE)
	elif is_in_group(MusicDirector.SILENCE):
		remove_from_group(MusicDirector.SILENCE)
	match act:
		FieldHunt.Act.WARNING:
			_throat_in = FieldHunt.RAISED_FOR + FieldHunt.STANDS_FOR + FieldHunt.PULLS_FOR
		FieldHunt.Act.RING:
			_beat_in = 0.4
		FieldHunt.Act.OVER:
			_is_breath_held = false
			_breath_in = 0.7
			_breath_out = true
			_throat_in = 2.6
			_drip_in = 1.3
			_play("joint", _claws.belly() if _claws != null else global_position)
		FieldHunt.Act.GOES:
			_let_go = LET_GO_FOR
	var fx: StressFx = _stress_fx()
	if fx != null:
		fx.is_heart_lent = act in [FieldHunt.Act.HUSH, FieldHunt.Act.RING, FieldHunt.Act.OVER, FieldHunt.Act.WHISTLE, FieldHunt.Act.BEEP]
	if before == FieldHunt.Act.OVER and act != FieldHunt.Act.WHISTLE:
		_head_voice.stop()


func happen(kind: FieldHunt.Kind, at: Vector3, peer: int, _index: int) -> void:
	var is_mine: bool = peer != 0 and peer == multiplayer.get_unique_id()
	match kind:
		FieldHunt.Kind.CRACK:
			# The first of her steps: one, and nothing after it.
			_play("stalks", at, 5.0)
			_play("claw_far", at, 10.0)
			_shake(at, STEP_SHAKE)
		FieldHunt.Kind.RAISE:
			_play("limb", at + Vector3.UP * 3.0)
			_play("joint", at + Vector3.UP * 3.0)
		FieldHunt.Kind.STAB:
			_play("stab", at)
			_play("earth", at)
			_dig(at, 1.0)
			_shake(at, BLOW_SHAKE)
			if _act == FieldHunt.Act.CHASE:
				# What the claw leaves stays open until they are past it.
				_crack_age = _crack_for
				_dust.emitting = false
		FieldHunt.Kind.HALT:
			if is_mine:
				_throw_forward()
		FieldHunt.Kind.DOWN:
			if is_mine:
				_throw_forward()
				ride.me().shake(0.9)
			_play("earth", at)
		FieldHunt.Kind.PULL:
			_play("pull", at)
			_string_from = at
			_string_claw = ride._striker
			_string_left = FieldHunt.PULLS_FOR
		FieldHunt.Kind.BAR, FieldHunt.Kind.CLAW:
			_play("limb", at + Vector3.UP * 4.0, -3.0)
		FieldHunt.Kind.NOTE:
			_hold_the_breath()
			whistle(1, WHISTLE_FROM)
		FieldHunt.Kind.NOTE_AGAIN:
			whistle(2, WHISTLE_FROM + 25.0)
		FieldHunt.Kind.BEEP:
			_beep()
		FieldHunt.Kind.BURST:
			_play("burst", at)
			for step: int in 4:
				_dig(at + Vector3(randf_range(-3.0, 3.0), randf_range(0.0, 1.5), randf_range(-3.0, 3.0)), 1.0)
			_shake(at, 1.0)
		FieldHunt.Kind.MARK:
			_play("crack", at)
			_play("limb", at + Vector3.UP * 5.0)
			_show_crack(at)
		FieldHunt.Kind.NEAR:
			if is_mine:
				ride.me().shake(0.5)
				ride.jolt(1.0)


## Every peer: the farmer's tune from the farm; the first or the fainter take, from so far off.
func whistle(take: int, from: float) -> void:
	var player: Player = ride.me()
	if player == null:
		return
	var end: Vector3 = ride.route.at(Vector2(ride.route.length(), 0.0))
	var way: Vector3 = ((end - player.global_position) * Vector3(1.0, 0.0, 1.0)).normalized()
	_tune.global_position = player.global_position + way * from + Vector3.UP * 3.0
	_tune.stream = FieldSfx.one("whistle_far", take)
	_tune.play()
	heard.append("whistle")


## Arman's camera on somebody's strap: its battery, as at the very beginning.
func _beep() -> void:
	var at: Vector3 = Vector3.INF
	for player: Player in ride.everybody():
		if player.camera_strap.camera() != null:
			at = player.global_position + Vector3.UP * 1.1
	var own: Player = ride.me()
	if not at.is_finite():
		at = own.global_position + Vector3.UP * 1.1 if own != null else global_position
	TapeSounds.play_at(self, "low_battery", at, 4.0, 40.0)
	heard.append("beep")


func _hold_the_breath() -> void:
	_is_breath_held = true
	_head_voice.stop()
	if _claws != null:
		_claws.breath = 0.0


# ---- her claws ------------------------------------------------------------------------------------------------------------

func _on_landed(index: int, at: Vector3, force: float) -> void:
	if _act in SILENT_STEPS or not ride.cow.visible:
		return
	var is_blow: bool = force >= 1.0
	var ear: float = _ear().distance_to(at)
	var near: float = 1.0 - smoothstep(NEAR_STEP.x, NEAR_STEP.y, ear)
	var softer: float = step_level(force)
	if near > 0.05:
		_play("claw_near", at, softer + linear_to_db(near))
	if near < 0.95:
		_play("claw_far", at, softer + linear_to_db(1.0 - near))
	var is_in_corn: bool = ride.route.project(at).x < FieldRide.LOW_FROM and absf(ride.route.project(at).y) > 2.6
	if is_in_corn:
		_play("stalks", at, softer - 2.0)
	if randf() < JOINT_CHANCE or is_blow:
		_play("joint", at + Vector3.UP * 2.5, softer)
	if is_in_corn or is_blow or _act == FieldHunt.Act.CHASE:
		_dig(at, 0.45 if not is_blow else 0.8, is_in_corn)
	_shake(at, (BLOW_SHAKE if is_blow else STEP_SHAKE * (0.6 + force)))
	if index == FieldClaws.FRONT_LEFT and ear < 9.0:
		_rattle_the_bike()


## A step is softer than a blow, a slow one softer than a running one (dB).
static func step_level(force: float) -> float:
	return 0.0 if force >= 1.0 else lerpf(-7.0, -1.0, force)


func _rattle_the_bike() -> void:
	var player: Player = ride.me()
	if player == null or Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) == null:
		return
	_slap.stream = load(VehicleRideSound.RATTLE_PATH % randi_range(1, VehicleRideSound.RATTLES)) as AudioStream
	_slap.volume_db = -9.0
	_slap.play()


## The ground jumps under the player at this machine, the less the farther off it was.
func _shake(at: Vector3, amount: float) -> void:
	var player: Player = ride.me()
	if player == null or player.is_dead:
		return
	var reach: float = CHASE_REACH if _act == FieldHunt.Act.CHASE else SHAKE_REACH
	var share: float = 1.0 - clampf(player.global_position.distance_to(at) / reach, 0.0, 1.0)
	player.shake(amount * share)
	ride.jolt(amount * share * 1.4)


# ---- every frame ------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_since += delta
	_cover_the_lights(delta)
	if _act == FieldHunt.Act.SILENCE and _since >= ROAR_CUT and _since - delta < ROAR_CUT:
		ride.cow.voice.cut_off()
	_hush()
	_breathe(delta)
	_mind_the_heart(delta)
	_mind_the_own_breath(delta)
	_slap_the_bars(delta)
	_drip(delta)
	_nod_the_view(delta)
	_push_the_corn(delta)
	_light_the_chase()
	_stretch_the_slime(delta)
	_open_the_crack(delta)
	if _claws != null and ride.cow.visible:
		_thunder.global_position = ride.cow.global_position


## How much of the night is taken away now.
func hush() -> float:
	if _act == FieldHunt.Act.DONE:
		return -1.0
	if _act == FieldHunt.Act.LISTEN:
		return lerpf(LISTEN_HUSH.x, LISTEN_HUSH.y, ride.closeness)
	return HUSH[_act]


func _hush() -> void:
	var ambience: RiversideAmbience = ride.get_parent().get_node_or_null(^"RiversideAmbience") as RiversideAmbience
	if ambience != null:
		ambience.hush = hush()


## In, out, a rest: over their heads as loud as it is, beside them through the corn.
func _breathe(delta: float) -> void:
	if _claws == null or not ride.cow.visible:
		return
	var is_over: bool = _act == FieldHunt.Act.OVER
	var is_heard: bool = is_over or _act in [FieldHunt.Act.LISTEN, FieldHunt.Act.WARNING, FieldHunt.Act.GATE] and ride.closeness >= BREATH_FROM
	_head_voice.global_position = _claws.head()
	_throat.global_position = _claws.head()
	if not is_heard or _is_breath_held:
		_claws.breath = move_toward(_claws.breath, 0.0, delta * 2.0)
		return
	_breath_in -= delta
	if _breath_in <= 0.0:
		_breath_out = not _breath_out
		var sound: String = "breath_out" if _breath_out else "breath_in"
		_head_voice.stream = FieldSfx.stream(sound)
		FieldSfx.tune(_head_voice, sound, 0.0 if is_over else BREATH_BESIDE)
		_head_voice.pitch_scale = randf_range(0.86, 0.97)
		_head_voice.play()
		heard.append(sound)
		_breath_in = _head_voice.stream.get_length() * 0.9 + (REST_AFTER_BREATH if _breath_out else 0.1)
	_claws.breath = move_toward(_claws.breath, 1.0 if _breath_out else 0.0, delta * 0.7)
	_throat_in -= delta
	if _throat_in <= 0.0:
		_throat_in = randf_range(THROAT_EVERY.x, THROAT_EVERY.y) * (0.5 if is_over else 1.0)
		_throat.stream = FieldSfx.stream("throat")
		_throat.pitch_scale = randf_range(0.8, 0.95)
		_throat.play()
		heard.append("throat")


## They hold their breath under her, and their own body wants to give them away: slower and louder, beat after beat. In the
## second before the whistle even that is gone.
func _mind_the_heart(delta: float) -> void:
	var is_under: bool = _act in [FieldHunt.Act.RING, FieldHunt.Act.OVER]
	_under.volume_db = move_toward(_under.volume_db, 0.0 if is_under else SILENT, delta * (22.0 if is_under else 90.0))
	if is_under and not _under.playing:
		_under.volume_db = -40.0
		_under.play()
	elif not is_under and _under.playing and _under.volume_db <= SILENT + 1.0:
		_under.stop()
	if not is_under and not (_act == FieldHunt.Act.GOES and _since < 5.0):
		return
	_beat_in -= delta
	if _beat_in > 0.0:
		return
	var far_in: float = clampf(_since / FieldHunt.OVER_FOR, 0.0, 1.0) if _act == FieldHunt.Act.OVER else 0.0
	_beat_in = lerpf(BEATS.x, BEATS.y, far_in)
	_heart.volume_db = lerpf(-7.0, 1.0, far_in) if is_under else lerpf(-5.0, -20.0, _since / 5.0)
	_heart.play()
	heard.append("heart")


func _mind_the_own_breath(delta: float) -> void:
	var player: Player = ride.me()
	_let_go = maxf(_let_go - delta, 0.0)
	var wanted: float = SILENT
	if player != null and not player.is_dead:
		if _let_go > 0.0:
			wanted = lerpf(OWN_BREATH.x, LET_GO, _let_go / LET_GO_FOR)
		elif _act in [FieldHunt.Act.SILENCE, FieldHunt.Act.LISTEN, FieldHunt.Act.GATE, FieldHunt.Act.LULL]:
			wanted = lerpf(OWN_BREATH.x, OWN_BREATH.y, ride.closeness)
		elif _act == FieldHunt.Act.CHASE:
			wanted = LET_GO
	# Held at once, let go slowly.
	_own_breath.volume_db = move_toward(_own_breath.volume_db, wanted, delta * (120.0 if wanted < _own_breath.volume_db else 60.0))
	if wanted > SILENT and not _own_breath.playing:
		_own_breath.stream = AiSfx.loop("breath_%s_%s" % [OWN_LUNGS.voice_of(player.character), "heavy"])
		_own_breath.play()
	elif wanted <= SILENT and _own_breath.playing and _own_breath.volume_db <= SILENT + 1.0:
		_own_breath.stop()


## Dry leaves against the handlebar, the more the faster one rides.
func _slap_the_bars(delta: float) -> void:
	var player: Player = ride.me()
	if player == null or _act in [FieldHunt.Act.DONE, FieldHunt.Act.HUSH, FieldHunt.Act.OVER] or not ride.is_in_tall_corn():
		return
	var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	if bike == null or bike.speed < 0.5:
		return
	_slap_way -= bike.speed * delta * lerpf(SLAPS.x, SLAPS.y, clampf(bike.speed / FieldHunt.FULL, 0.0, 1.0))
	if _slap_way > 0.0:
		return
	_slap_way = randf_range(0.4, 1.6)
	_slap.stream = FieldSfx.stream("slap")
	_slap.volume_db = lerpf(-10.0, -3.0, clampf(bike.speed / FieldHunt.FULL, 0.0, 1.0)) + randf_range(-3.0, 0.0)
	_slap.pitch_scale = randf_range(0.85, 1.15)
	_slap.play()


## A drop from her jaw, seen as it falls and heard where it lands.
func _drip(delta: float) -> void:
	if _drop.visible:
		_drop_speed += 9.8 * delta
		_drop.global_position.y -= _drop_speed * delta
		if _drop.global_position.y <= _drop_to:
			_drop.visible = false
			_play("drip", _drop.global_position)
	if _act != FieldHunt.Act.OVER or _claws == null:
		return
	_drip_in -= delta
	if _drip_in > 0.0 or _drop.visible:
		return
	_drip_in = randf_range(DRIP_EVERY.x, DRIP_EVERY.y)
	var from: Vector3 = _claws.head() + ride.cow.global_basis.z * 0.35 if _claws.look > 0.4 else _claws.belly()
	_drop.global_position = from + Vector3(randf_range(-0.15, 0.15), -0.35, randf_range(-0.15, 0.15))
	_drop_to = ride.cow.global_position.y + (0.95 if randf() < 0.5 else 0.03)
	_drop_speed = 0.0
	_drop.visible = _drop.global_position.y > _drop_to


## Stopped twice in a moment is thrown once: the view must come back to where it was.
func _throw_forward() -> void:
	if _nod < 0.0:
		_nod = 0.0
		_nodded = 0.0


## Whoever a claw has stopped is thrown over the handlebar and comes back up.
func _nod_the_view(delta: float) -> void:
	if _nod < 0.0:
		return
	var player: Player = ride.me()
	_nod += delta
	if player == null or _nod > NOD_DOWN + NOD_UP:
		_nod = -1.0
		return
	var wanted: float = NOD * (_nod / NOD_DOWN if _nod < NOD_DOWN else 1.0 - smoothstep(0.0, 1.0, (_nod - NOD_DOWN) / NOD_UP))
	wanted *= lerpf(0.25, 1.0, Settings.camera_shake)
	player.turn_view(0.0, _nodded - wanted)
	_nodded = wanted


## The stalks lie down where she goes, and where she has been their tops still shudder.
func _push_the_corn(delta: float) -> void:
	for index: int in range(_wake.size() - 1, -1, -1):
		_wake[index].z -= WAKE_FADES * delta
		if _wake[index].z <= 0.0:
			_wake.remove_at(index)
	var is_there: bool = _claws != null and ride.cow.visible and _act != FieldHunt.Act.DONE
	if is_there:
		var at: Vector3 = ride.cow.global_position
		if _crack_age >= 0.0:
			# She is behind them now: what they have to see is where the claw comes down.
			WindSway.bend(_crack.global_position, CRACK_BEND * _crack_lies())
		else:
			WindSway.bend(at, BEND_HIGH if _claws.stands else BEND_LOW)
		_wake_in -= delta
		if _wake_in <= 0.0 and _claws.pace > 0.6:
			_wake_in = WAKE_EVERY
			_wake.push_front(Vector4(at.x, at.z, 1.0, WAKE_REACH))
			if _wake.size() > WindSway.WAKES:
				_wake.pop_back()
	elif _act != FieldHunt.Act.DONE:
		WindSway.bend(Vector3.ZERO, 0.0)
	if _crack_age >= 0.0:
		# Right down, and trembling: several places in one.
		var flat: Vector4 = Vector4(_crack.global_position.x, _crack.global_position.z, _crack_lies(), CRACK_FLAT.x)
		var places: Array[Vector4] = []
		places.resize(int(CRACK_FLAT.y))
		places.fill(flat)
		WindSway.wake(places)
	elif is_there or not _wake.is_empty():
		WindSway.wake(_wake)


## With her head before one's face the light of the farm is behind it.
func _cover_the_lights(delta: float) -> void:
	var lights: FarmAhead = ride.get_parent().get_node_or_null(^"FarmAhead") as FarmAhead
	if lights == null:
		return
	var is_behind_her: bool = false
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and _claws != null and ride.cow.visible and _act in [FieldHunt.Act.OVER, FieldHunt.Act.WHISTLE]:
		var end: Vector3 = ride.route.at(Vector2(ride.route.length(), 0.0))
		var way: Vector2 = Vector2(end.x - camera.global_position.x, end.z - camera.global_position.z)
		var head: Vector3 = _claws.head() - camera.global_position
		is_behind_her = head.y < 0.75 and absf(way.angle_to(Vector2(head.x, head.z))) < 0.3 and head.length() < 6.0
	lights.covered = move_toward(lights.covered, 1.0 if is_behind_her else 0.0, delta * 5.0)


## The red light behind the last of them: their own shadows run before them.
func _light_the_chase() -> void:
	_rim.visible = _claws != null and _claws.look > 0.2 and _act == FieldHunt.Act.OVER
	if _rim.visible:
		_rim.global_position = _claws.head() + Vector3.UP * 0.7 - ride.cow.global_basis.z * 0.5
		_rim.light_energy = RIM_ENERGY * _claws.look
	if not _throw.visible:
		return
	var last: float = INF
	var her: Vector2 = ride.route.project(ride.cow.global_position)
	for player: Player in ride.everybody():
		if not player.is_dead:
			var metre: float = ride.route.project(player.global_position).x
			if metre > her.x:
				last = minf(last, metre)
	if last == INF:
		last = her.x + FieldHunt.GAP
	var at: float = maxf(last - THROW_BEHIND, her.x + 1.5)
	var way: Vector3 = ride.route.way_at(at)
	_throw.global_position = ride.route.at(Vector2(at, 0.0)) * Vector3(1.0, 0.0, 1.0) + Vector3.UP * (ride.cow.global_position.y + THROW_HIGH)
	_throw.look_at(_throw.global_position + way * 10.0 + Vector3.DOWN * 1.1)
	_shadow_share = move_toward(_shadow_share, SHADOW_LEFT if _crack_age >= 0.0 else 1.0, get_process_delta_time() * SHADOW_FADES)
	_throw.shadow_opacity = _shadow_share
	_lay_the_shadows()
	# The nearer she is, the harder it burns: seen without looking back.
	var near: float = 1.0 - smoothstep(FieldHunt.SURGE_TO, FieldHunt.GAP - 1.0, last - her.x)
	_throw.light_energy = THROW_ENERGY * (1.0 + near * THROW_NEARER) * (0.86 + 0.14 * sin(_since * 19.0) * sin(_since * 7.3))


## Where the lights throw no shadows (the low quality) the riders' shadows are laid onto the track by hand.
func _lay_the_shadows() -> void:
	var riders: Array[Player] = ride.everybody()
	for index: int in _shadows.size():
		var shadow: Decal = _shadows[index]
		shadow.visible = not _throw.shadow_enabled and _throw.visible and index < riders.size() and not riders[index].is_dead
		if not shadow.visible:
			continue
		var feet: Vector3 = riders[index].global_position
		var bike: Vehicle = Vehicle.of_peer(riders[index].get_multiplayer_authority(), get_tree())
		if bike != null:
			feet = bike.get_global_transform_interpolated().origin
		var way: Vector3 = ((feet - _throw.global_position) * Vector3(1.0, 0.0, 1.0)).normalized()
		shadow.global_position = feet + way * (SHADOW_LONG * 0.5 + 0.2)
		shadow.albedo_mix = _shadow_share
		shadow.rotation = Vector3(0.0, atan2(-way.x, -way.z), 0.0)


## Between the hole and the claw that comes out of it.
func _stretch_the_slime(delta: float) -> void:
	_string_left -= delta
	_string.visible = _string_left > 0.0 and _claws != null
	if not _string.visible:
		return
	var tip: Vector3 = _claws.tip(_string_claw)
	var long: float = maxf(tip.y - _string_from.y, 0.02)
	var thin: float = clampf(1.0 - long / FieldClaws.PULLED_UP, 0.12, 1.0)
	_string.global_position = _string_from.lerp(tip, 0.5)
	_string.scale = Vector3(0.09 * thin, long, 0.09 * thin)


# ---- dirt, cracks and lights ------------------------------------------------------------------------------------------------

## Clods and scraps of stalks where a claw comes down.
func _dig(at: Vector3, amount: float, is_in_corn: bool = true) -> void:
	_next_burst = (_next_burst + 1) % POOL
	_burst(_earth[_next_burst], at, amount)
	if is_in_corn and ride.route.project(at).x < FieldRide.LOW_FROM + 25.0:
		_burst(_chaff[_next_burst], at + Vector3.UP * 0.8, amount)


static func _burst(particles: CPUParticles3D, at: Vector3, amount: float) -> void:
	particles.global_position = at + Vector3.UP * 0.05
	particles.initial_velocity_max = lerpf(3.0, 7.5, amount)
	particles.restart()


func _show_crack(at: Vector3) -> void:
	_crack_age = 0.0
	_crack_for = FieldHunt.SOLO_CRACKS_FOR if ride.everybody().size() <= 1 else FieldHunt.CRACKS_FOR
	_crack.global_position = at
	_crack.rotation.y = randf() * TAU
	_crack.visible = true
	_dust.global_position = at + Vector3.UP * DUST_HIGH * 0.5
	_dust.restart()
	_burst(_earth[_next_burst], at, 0.35)


func _open_the_crack(delta: float) -> void:
	if _crack_age < 0.0:
		return
	_crack_age += delta
	var wide: float = lerpf(CRACK_WIDE.x, CRACK_WIDE.y, sqrt(clampf(_crack_age / _crack_for, 0.0, 1.0)))
	_crack.size = Vector3(wide, _crack.size.y, wide)
	if _crack_age > _crack_for + CRACK_STAYS:
		_crack_age = -1.0
		_crack.visible = false
		_dust.emitting = false


## 1: the crops round the crack lie on the ground; at the end they stand up again.
func _crack_lies() -> float:
	return clampf((_crack_for + CRACK_STAYS - _crack_age) / CRACK_RISES, 0.0, 1.0)


func _build_lights() -> void:
	_glow = OmniLight3D.new()
	_glow.name = "FieldGlow"
	_glow.position = GLOW_AT
	_glow.omni_range = GLOW_RANGE
	_glow.light_color = CowReveal.GLOW_COLOUR
	_glow.light_energy = GLOW_ENERGY
	_glow.light_specular = 0.0
	_glow.visible = false
	FigureLight.limit(_glow)
	add_child(_glow)
	_throw = SpotLight3D.new()
	_throw.name = "RedBehind"
	_throw.spot_range = THROW_RANGE
	_throw.spot_angle = THROW_ANGLE
	_throw.spot_attenuation = 0.7
	_throw.light_color = CowReveal.GLOW_COLOUR
	_throw.light_specular = 0.0
	_throw.visible = false
	add_child(_throw)
	_rim = OmniLight3D.new()
	_rim.name = "SkullRim"
	_rim.omni_range = RIM_RANGE
	_rim.light_color = RIM_COLOUR
	_rim.light_specular = 0.6
	_rim.visible = false
	FigureLight.limit(_rim)
	add_child(_rim)


func _build_dirt() -> void:
	for index: int in POOL:
		_earth.append(_particles("Earth%d" % index, EARTH, 26, Vector3(0.09, 0.07, 0.08), 0.95))
		_chaff.append(_particles("Chaff%d" % index, CHAFF, 20, Vector3(0.03, 0.2, 0.012), 1.5))
		_chaff[index].gravity = Vector3(0.0, -4.0, 0.0)
	for index: int in 4:
		var shadow: Decal = Decal.new()
		shadow.name = "Shadow%d" % index
		shadow.size = Vector3(3.0, 2.4, SHADOW_LONG)
		shadow.texture_albedo = shadow_picture()
		shadow.top_level = true
		shadow.visible = false
		add_child(shadow)
		_shadows.append(shadow)
	_drop = _mesh("Drop", BoxMesh.new(), SLIME)
	_drop.scale = Vector3(0.02, 0.09, 0.02)
	_string = _mesh("Slime", BoxMesh.new(), SLIME)
	# Laid onto the ground as it is, hollow or hump, and lit like it.
	_crack = Decal.new()
	_crack.name = "Crack"
	_crack.size = Vector3(CRACK_WIDE.x, 1.6, CRACK_WIDE.x)
	_crack.texture_albedo = crack_picture()
	_crack.sorting_offset = 10.0
	_crack.top_level = true
	_crack.visible = false
	add_child(_crack)
	_dust = _particles("CrackDust", DUST, 34, Vector3.ONE * 0.1, 0.75)
	_dust.one_shot = false
	_dust.explosiveness = 0.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.25, DUST_HIGH * 0.5, 0.25)
	_dust.spread = 25.0
	_dust.initial_velocity_min = 0.3
	_dust.initial_velocity_max = 1.3
	_dust.gravity = Vector3(0.0, 0.6, 0.0)
	_dust.scale_amount_min = 0.7
	_dust.scale_amount_max = 1.2
	var puff: QuadMesh = QuadMesh.new()
	puff.size = Vector2.ONE * 0.62
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = DUST
	look.albedo_texture = puff_picture()
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.billboard_keep_scale = true
	look.roughness = 1.0
	puff.material = look
	_dust.mesh = puff


func _mesh(called: String, mesh: Mesh, colour: Color) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.name = called
	made.mesh = mesh
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = colour
	look.roughness = 0.2
	made.material_override = look
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.top_level = true
	made.visible = false
	add_child(made)
	return made


func _particles(called: String, colour: Color, amount: int, size: Vector3, lifetime: float) -> CPUParticles3D:
	var made: CPUParticles3D = CPUParticles3D.new()
	made.name = called
	made.emitting = false
	made.one_shot = true
	made.amount = amount
	made.lifetime = lifetime
	made.explosiveness = 0.96
	made.direction = Vector3.UP
	made.spread = 52.0
	made.initial_velocity_min = 1.2
	made.initial_velocity_max = 5.0
	made.gravity = Vector3(0.0, -11.0, 0.0)
	made.angle_min = -180.0
	made.angle_max = 180.0
	made.scale_amount_min = 0.5
	made.scale_amount_max = 1.7
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	made.emission_sphere_radius = 0.35
	var clod: BoxMesh = BoxMesh.new()
	clod.size = size
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.albedo_color = colour
	look.roughness = 1.0
	clod.material = look
	made.mesh = clod
	made.top_level = true
	add_child(made)
	return made


## A handful of dust: specks, close in the middle and lost at the edge.
static func puff_picture() -> ImageTexture:
	var size: int = 40
	var picture: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 11
	for y: int in size:
		for x: int in size:
			var off: float = Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * size * 0.5) / (size * 0.5)
			if dice.randf() > 0.6 + off * 0.45:
				picture.set_pixel(x, y, Color.WHITE.darkened(dice.randf() * 0.45))
	return ImageTexture.create_from_image(picture)


## Thin jagged lines from a hole in the middle, black, with a lip of broken earth along one side of them that takes the
## light; 64 pixels wide.
static func crack_picture() -> ImageTexture:
	var size: int = 64
	var picture: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 6
	for arm: int in 11:
		var at: Vector2 = Vector2.ONE * size * 0.5
		var way: float = TAU * arm / 11.0 + dice.randf_range(-0.2, 0.2)
		for step: int in dice.randi_range(19, 30):
			var wide: int = 3 if step < 4 else 2 if step < 13 else 1
			picture.fill_rect(Rect2i(Vector2i(at) - Vector2i.ONE * (wide >> 1), Vector2i.ONE * wide), CRACK_DEEP)
			way += dice.randf_range(-0.5, 0.5)
			at += Vector2.from_angle(way)
	var lines: Image = picture.duplicate() as Image
	for y: int in range(1, size - 1):
		for x: int in range(1, size - 1):
			if lines.get_pixel(x, y).a == 0.0 and (lines.get_pixel(x, y + 1).a > 0.0 or lines.get_pixel(x + 1, y).a > 0.0):
				picture.set_pixel(x, y, CRACK_LIP)
	return ImageTexture.create_from_image(picture)


## Somebody on a bike with a light low behind them, drawn out long: the wheel at the near end, the head at the far one.
static func shadow_picture() -> ImageTexture:
	var picture: Image = Image.create_empty(26, 75, false, Image.FORMAT_RGBA8)
	for y: int in 75:
		# From the wheel (0) to the head (1): the legs, the hips, the trunk with the elbows out, the neck, the head.
		var up: float = 1.0 - float(y) / 74.0
		var wide: float = 3.4
		if up >= 0.89:
			wide = 2.7 * sqrt(maxf(1.0 - pow((up - 0.945) / 0.055, 2.0), 0.0))
		elif up >= 0.86:
			wide = 1.5
		elif up >= 0.6:
			wide = lerpf(7.6, 4.4, absf(up - 0.7) / 0.16)
		elif up >= 0.42:
			wide = 3.4
		for x: int in 26:
			var off: float = absf(x - 12.5)
			# Between the legs a little light comes through.
			if off < wide and not (up < 0.36 and off < 0.9 and up > 0.06):
				picture.set_pixel(x, y, Color(0.02, 0.01, 0.01, lerpf(0.95, 0.8, up)))
	return ImageTexture.create_from_image(picture)


# ---- speakers ---------------------------------------------------------------------------------------------------------------

func _play(sound: String, at: Vector3, softer: float = 0.0) -> void:
	if not at.is_finite():
		return
	var speaker: AudioStreamPlayer3D = _voices[_next_voice]
	if sound in BIG:
		speaker = _free_big_voice()
	else:
		_next_voice = (_next_voice + 1) % VOICES
	speaker.stream = FieldSfx.stream(sound)
	FieldSfx.tune(speaker, sound, softer)
	speaker.pitch_scale = randf_range(0.93, 1.05)
	speaker.global_position = at
	speaker.play()
	heard.append(sound)


## One that is silent, else the one that has played the longest.
func _free_big_voice() -> AudioStreamPlayer3D:
	var oldest: AudioStreamPlayer3D = _big_voices[0]
	for speaker: AudioStreamPlayer3D in _big_voices:
		if not speaker.playing:
			return speaker
		if speaker.get_playback_position() > oldest.get_playback_position():
			oldest = speaker
	return oldest


func _speaker(like: String) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.bus = Settings.BUS_SFX
	speaker.area_mask = 1
	speaker.top_level = true
	speaker.max_polyphony = 1
	add_child(speaker)
	FieldSfx.tune(speaker, like)
	return speaker


func _flat(stream: AudioStream) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = Settings.BUS_SFX
	player.stream = stream
	player.volume_db = SILENT if stream == null else 0.0
	add_child(player)
	return player


func _ear() -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	return camera.global_position if camera != null else global_position


static func _stress_fx() -> StressFx:
	return StressDirector.current.get_node_or_null(^"StressFx") as StressFx if StressDirector.current != null else null
