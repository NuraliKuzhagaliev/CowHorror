class_name FarmFinaleShow
extends CowFarmerFight
## What the team sees from the stalled truck at the end of chapter 2, live and with everybody in their seats. The farmer
## runs up the track, stops, lifts his lantern and points at each of them: he counts them, as he counted his cows. The rain
## goes quiet; the corn bursts and she has him. She holds him up over his own burning lantern, and for two seconds nothing
## else happens. Then lightning, and she stands on two legs. She bends down and picks up the lantern. When the team drives,
## it follows them and swings the way his did, and it whistles his tune, too low. If nobody drives off she comes for them,
## and every peer gets her in the face.
##
## The strongest beats of `CowFarmerBeats` at their own pace (`BEATS`); `clock` runs from -RUN_SECONDS (he sets out) over
## 0 (he is caught) on. Every peer plays it by its own clock from one start; `FarmFinale` keeps the same times.

## From his first step until she has him; the last of these seconds he stands and counts.
const RUN_SECONDS: float = 9.2
const HE_STANDS: float = 3.6
## The first finger, and so long for each of them (for a lone player twice as long).
const COUNTS_FROM: float = -3.2
const COUNT_SECONDS: float = 0.5
## The rain is gone for the last second before she comes, and again while she holds him.
const RAIN_STOPS: float = -1.7
const RAIN_GONE_DB: float = -26.0
## He hangs in the air between her arms from the first to the second, limp from the third on.
const LIFTED: Vector3 = Vector3(1.3, 2.5, 4.3)
## There (the stage's space, his feet): before the fire, over the lantern.
const HELD: Vector3 = Vector3(0.1, 0.95, 1.5)
## She comes apart with him, and the bolt that ends it.
const TORN: float = 5.2
const STRIKE: float = 6.0
## On two legs she does not move for a second, then bends to the lantern and has it. She stands up and lifts it to look
## into the truck, the way he did; that is when the engine catches.
const BENDS: float = STRIKE + 1.0
const TAKES: float = STRIKE + 1.8
const UPRIGHT_AGAIN: float = TAKES + 1.1
const ENGINE_AFTER: float = 3.2
## [this scene's clock, second of `CowFarmerBeats`]: after he is gone she swallows.
const BEATS: Array = [
	[-0.75, 5.4], [0.0, 10.0], [0.25, 11.9], [0.55, 12.9], [1.2, 14.3], [1.9, 15.2], [TORN, 15.5], [TORN + 0.3, 19.0], [STRIKE, 20.9],
]
## The way the artist's stage lies here: she comes out of the corn north of the track, between him and the truck.
const TURN: float = -1.25
## Where he runs from (the stage's space is no help here): straight back towards the gate.
const RUNS_FROM: float = 37.0
const RUNS_UPRIGHT: float = 0.35
const HIS_LIGHT: float = 4.0
const HIS_LIGHT_REACH: float = 14.0
## Where she stands up: this share of the way from him to the truck (behind the lantern).
const STANDS: float = -0.12
## The lantern lies here, and its oil burns there (the stage's space).
const LANTERN_LIES: Vector3 = Vector3(0.5, 0.14, 0.35)
const FIRE_AT: Vector3 = Vector3(-0.4, 0.0, 3.6)
const FLAMES: int = 7
const FIRE_LIGHT: float = 3.2
const FIRE_REACH: float = 13.0
const FLAME: Shader = preload("res://assets/shaders/small_flame.gdshader")
const WARM: Color = Color(1.0, 0.58, 0.22)
## How far she bends, and where she carries the light (her own space, metres; -Z ahead of her).
const BEND: float = 1.12
const CARRIES: Vector3 = Vector3(0.85, 1.95, -0.95)
const LIFTS_IT: Vector3 = Vector3(1.25, 3.25, -0.7)
## So long after they drive off it sinks again (from, to).
const SINKS: Vector2 = Vector2(0.5, 1.8)
## It hangs from the tips of her claws, not in her palm: its glass is not behind them.
const FROM_CLAWS: float = 0.34
## Behind the truck: how fast she walks at most, how near she comes, how soon she goes that fast. However fast they
## drive, the light does not get smaller than from the farthest.
const WALK: float = 7.0
const NEAREST: float = 14.0
const FARTHEST: float = 17.0
const WALK_UP: float = 3.5
## Then she is black, and only the lightning shows her: a light that swings in the dark, and something carries it.
const BLACK: Color = Color(0.012, 0.01, 0.012)
const TRAIL_STEP: float = 0.6
## Since the team drives: she whistles, and the lightning shows her.
const WHISTLES: Array[float] = [1.3, 10.5]
const SHOWN_AT: Array[float] = [3.4, 7.6]
const TUNE: AudioStream = preload("res://assets/audio/sfx/farmer/whistle_hers.ogg")
const CHUNKS: int = 4
const CHUNK_SECONDS: float = 6.0
const BLOOD: String = "event_farmer_blood"
## She rushes them for so long, then is in every face for so long.
const RUSH_SECONDS: float = 0.8
const FACE_SECONDS: float = 1.25
const FACE_AHEAD: Vector2 = Vector2(2.2, 0.95)
## Her last head above her feet and ahead of them (her last body's own metres).
const HEAD: Vector3 = Vector3(0.0, 2.5, -0.35)
const SCREAM_LIFTS: float = 0.3
const FOLDER: String = "res://assets/audio/sfx/"
const RUSH_SOUND: String = "res://assets/audio/map_v15/cow_thunder_chase.wav"
const FACE_SOUND: String = "res://assets/audio/sfx/cow/cow_roar_2.wav"

var storm: Storm
var farm: Node3D
var truck: Node3D
## Names of what has happened (tests read it).
var seen: Array[StringName] = []

## Since the team drives off (every peer, `follow`); -1 before that.
var gone_for: float = -1.0
var hand: LanternHand
var fire: Node3D

var _from: Vector3 = Vector3.ZERO
var _knocked_at: float = INF
var _flames: Array[MeshInstance3D] = []
var _fire_light: OmniLight3D
var _glow: MeshInstance3D
var _still: Node
var _trail: PackedVector3Array = []
var _trail_length: float = 0.0
var _walked: float = 0.0
var _pace: float = 0.0
var _voice: AudioStreamPlayer3D
var _is_dark: bool = false
var _light: OmniLight3D
var _chunks: Array[MeshInstance3D] = []
var _throws: PackedVector3Array = []
var _sounded: float = -INF
var _rush_at: float = -1.0
var _rush_from: Transform3D
var _scare_light: OmniLight3D


## `caught` is where he is when she gets him, `gate` where he comes from.
static func play(level: Node3D, caught: Vector3, gate: Vector3, since: float) -> FarmFinaleShow:
	var show: FarmFinaleShow = FarmFinaleShow.new()
	show.name = "FinaleShow"
	show.clock = since
	show.position = caught
	show.rotation.y = TURN
	var back: Vector3 = ((gate - caught) * Vector3(1.0, 0.0, 1.0)).normalized()
	show._from = caught + back * RUNS_FROM
	level.add_child(show)
	return show


func _ready() -> void:
	super._ready()
	_light = OmniLight3D.new()
	_light.name = "Lantern"
	_light.light_color = Color(1.0, 0.66, 0.3)
	_light.light_energy = HIS_LIGHT
	_light.omni_range = HIS_LIGHT_REACH
	add_child(_light)
	_glow = LanternGlow.card(WARM, 2.6, 0.55)
	add_child(_glow)
	_build_fire()
	_show_cow(false)
	_fill.visible = false


func _process(delta: float) -> void:
	clock += delta
	_hush_the_rain()
	if gone_for >= 0.0:
		gone_for += delta
	if _rush_at >= 0.0:
		_rush(delta)
	elif clock < float(BEATS[0][0]):
		_pose_farmer(float(BEATS[0][1]), delta)
	else:
		if not seen.has(&"cow"):
			seen.append(&"cow")
			_show_cow(true)
			_corn_bursts()
		pose(second(clock), delta)
	if clock >= TORN and not seen.has(&"torn"):
		seen.append(&"torn")
		_tear_apart()
	if clock >= STRIKE and not seen.has(&"strike"):
		seen.append(&"strike")
		if storm != null:
			storm.strike(_cow.global_position + global_basis * Vector3(-2.0, 0.0, 2.5))
	if clock >= BENDS:
		_carry_the_light()
	_light.global_position = _lantern.global_position
	_glow.global_position = _lantern.global_position
	_burn(delta)
	_fly(delta)


## The second of the long scene for this clock. With the bolt she is through her change at once.
static func second(at: float) -> float:
	if at >= STRIKE:
		return CowFarmerBeats.NEW_BODY - 0.05 + (at - STRIKE)
	for index: int in range(1, BEATS.size()):
		if at <= float(BEATS[index][0]):
			var before: Array = BEATS[index - 1]
			return remap(at, float(before[0]), float(BEATS[index][0]), float(before[1]), float(BEATS[index][1]))
	return float(BEATS[BEATS.size() - 1][1])


## Where she bursts out of it, the corn is heard before she is seen.
func _corn_bursts() -> void:
	_sound(FOLDER + "ai/corn_rush_1.ogg", to_global(CowFarmerBeats.cow_frame(6.0).origin) + Vector3.UP, 8.0, 0.8)


func _show_cow(shown: bool) -> void:
	_cow.visible = shown
	_moon.visible = shown
	_maw.visible = shown


# ---- him ------------------------------------------------------------------------------------------------------

func _pose_farmer(t: float, delta: float) -> void:
	if clock >= TORN:
		_farmer.visible = false
		return
	if clock >= 0.0:
		super._pose_farmer(t, delta)
		if clock >= LIFTED.x:
			_hold_him_up(delta)
		return
	_run_and_count(delta)


## He runs, slows down, stands, lifts the lantern to see into the truck, and his finger goes from seat to seat.
func _run_and_count(delta: float) -> void:
	var goal: Vector3 = to_global(CowFarmerBeats.farmer_ground(0.0))
	var run: float = clampf((clock + RUN_SECONDS) / (RUN_SECONDS - HE_STANDS), 0.0, 1.0)
	# The last steps are slower: he sees them.
	var share: float = run if run < 0.8 else 0.8 + 0.2 * (1.0 - pow(1.0 - (run - 0.8) / 0.2, 1.6)) * 1.0
	var at: Vector3 = _on_ground(_from.lerp(goal, share))
	var speed: float = ((at - _farmer.global_position) * Vector3(1.0, 0.0, 1.0)).length() / maxf(delta, 0.001) if _last_feet.is_finite() else 0.0
	_farmer.global_position = at
	var way: Vector3 = goal - _from
	_farmer.global_rotation.y = atan2(-way.x, -way.z)
	_last_feet = at
	if clock >= -HE_STANDS and not seen.has(&"lifts"):
		seen.append(&"lifts")
		_sound(FOLDER + "farmer/squeak.ogg", at + Vector3.UP * 3.0, 6.0, 0.9)
	if clock >= COUNTS_FROM and not seen.has(&"counts"):
		seen.append(&"counts")
		_sound(FOLDER + "farmer/mutter.ogg", at + Vector3.UP * 2.8, 9.0, 0.95)
	var stands: float = smoothstep(-HE_STANDS - 0.3, -HE_STANDS + 0.4, clock)
	rig.upright = lerpf(RUNS_UPRIGHT, 1.0, stands)
	rig.show_light = stands
	rig.look_at = truck.global_position + Vector3.UP if is_instance_valid(truck) else Vector3.INF
	var pointed: Vector3 = counted_now()
	if not pointed.is_finite():
		pointed = one_more()
	if pointed.is_finite():
		rig.one_hand = true
		rig.look_at = pointed
		var from: Vector3 = _farmer.to_global(rig.arm_root())
		var finger: Vector3 = from + from.direction_to(pointed) * rig.arm_length() * 0.96
		# A jab at each of them, not a sweep.
		rig.reach_to = rig.reach_to.lerp(finger, 1.0 - exp(-18.0 * delta)) if rig.reach > 0.0 else finger
	rig.reach = move_toward(rig.reach, 1.0 if pointed.is_finite() else 0.0, delta * 5.0)
	rig.drive(delta, minf(speed, 9.0) if run < 1.0 else 0.0, INF)


## The head of the one he points at now; INF when he does not point.
func counted_now() -> Vector3:
	var heads: Array[Vector3] = _heads()
	if heads.is_empty() or clock < COUNTS_FROM or clock >= 0.0:
		return Vector3.INF
	var each: float = COUNT_SECONDS if heads.size() > 1 else COUNT_SECONDS * 2.0
	var index: int = floori((clock - COUNTS_FROM) / each)
	return heads[index] if index < heads.size() else Vector3.INF


## His clock when he has pointed at the last of them.
func counted_until() -> float:
	var heads: int = _heads().size()
	return COUNTS_FROM + heads * (COUNT_SECONDS if heads > 1 else COUNT_SECONDS * 2.0)


## He is not done: he points past them at what rides in the bed (`BedGuest`). INF when he does not.
func one_more() -> Vector3:
	var guest: BedGuest = BedGuest.of(truck)
	return guest.pointed_at(clock, counted_until()) if guest != null else Vector3.INF


## Whoever sits in the truck, seat after seat.
func _heads() -> Array[Vector3]:
	var found: Array[Vector3] = []
	var pickup: Vehicle = truck as Vehicle
	if pickup == null:
		return found
	for seat: int in pickup.occupants.size():
		if pickup.occupants[seat] != 0:
			found.append(pickup.to_global(pickup.seat_offsets[seat]) + Vector3.UP * 0.75)
	return found


## Over his own lantern, turned to them: he fights her arms, holds out a hand to the truck, and then he does not.
func _hold_him_up(delta: float) -> void:
	var up: float = smoothstep(LIFTED.x, LIFTED.y, clock)
	var fights: float = 1.0 - smoothstep(LIFTED.z - 0.5, LIFTED.z, clock)
	var ground: Vector3 = to_global(CowFarmerBeats.farmer_ground(second(clock)))
	var held: Vector3 = to_global(HELD + Vector3(sin(clock * 1.9) * 0.07, sin(clock * 2.6) * 0.04, 0.0))
	_farmer.global_position = ground.lerp(held, up) + Vector3.UP * sin(PI * up) * 0.5
	var to: Vector3 = (truck.global_position if is_instance_valid(truck) else to_global(Vector3.FORWARD * 9.0)) - _farmer.global_position
	_farmer.global_rotation.y = lerp_angle(_farmer.global_rotation.y, atan2(-to.x, -to.z), up)
	_tilt.rotation = Vector3(sin(clock * 8.0) * 0.1 * fights - 0.05, 0.0, sin(clock * 5.3) * 0.08 * fights + 0.06 * (1.0 - fights))
	rig.effort = fights
	rig.upright = 1.0 - 0.75 * (1.0 - fights)
	rig.look_at = truck.global_position + Vector3.UP if is_instance_valid(truck) and fights > 0.0 else _farmer.global_position + _farmer.global_basis.z * -1.5
	rig.one_hand = true
	rig.reach = fights * up
	var from: Vector3 = _farmer.to_global(rig.arm_root())
	rig.reach_to = from + (from.direction_to(from + to) + Vector3(0.0, 0.1 + 0.12 * sin(clock * 6.0), 0.0)) * rig.arm_length() * 0.95
	# His feet look for the ground.
	rig.drive(delta, 3.4 * fights * up, INF)


## The rain stops for her: before she comes, and while she holds him.
func _hush_the_rain() -> void:
	var before: float = smoothstep(RAIN_STOPS, RAIN_STOPS + 0.35, clock) * (1.0 - smoothstep(-0.05, 0.1, clock))
	var held: float = smoothstep(LIFTED.y - 0.3, LIFTED.y + 0.5, clock) * (1.0 - smoothstep(STRIKE - 0.05, STRIKE, clock))
	if storm != null:
		storm.hush_db = RAIN_GONE_DB * maxf(before, held)
	var is_still: bool = clock > RAIN_STOPS and clock < STRIKE
	if is_still and _still == null:
		_still = Node.new()
		_still.add_to_group(RiversideAmbience.STILL)
		_still.add_to_group(MusicDirector.QUIET)
		add_child(_still)
	elif not is_still and _still != null:
		_still.queue_free()
		_still = null


func _on_ground(at: Vector3) -> Vector3:
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at + Vector3.DOWN * 3.0, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(down)
	return hit["position"] as Vector3 if not hit.is_empty() else at


## What is left of him flies: blood on the track, and lumps of him that stay where they land.
func _tear_apart() -> void:
	var at: Vector3 = _farmer.global_position + Vector3.UP * 1.6
	var ground: float = global_position.y
	KillVfx.splash(self, at, Vector3.UP + global_basis * Vector3(0.0, 0.0, 0.4), 31, 40, 6.0, ground)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 15
	for index: int in CHUNKS:
		var chunk: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(rng.randf_range(0.08, 0.16), rng.randf_range(0.06, 0.12), rng.randf_range(0.15, 0.3))
		var flesh: StandardMaterial3D = StandardMaterial3D.new()
		flesh.albedo_color = KillVfx.COLORS[index % KillVfx.COLORS.size()].lerp(Color(0.3, 0.2, 0.13), 0.6 if index % 3 == 0 else 0.0)
		flesh.roughness = 0.5
		box.material = flesh
		chunk.mesh = box
		chunk.top_level = true
		add_child(chunk)
		chunk.global_position = at + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-1.0, 1.0), rng.randf_range(-0.4, 0.4))
		_chunks.append(chunk)
		_throws.append(Vector3(rng.randf_range(-6.0, 6.0), rng.randf_range(2.0, 8.0), rng.randf_range(-6.0, 6.0)))
	_mark_blood(true)
	_sound(FOLDER + "cow/cow_kill_hit_2.wav", at, 8.0, 0.7)
	_sound(FOLDER + "farmer/neck_snap.ogg", at, 8.0, 0.7)


func _fly(delta: float) -> void:
	if _chunks.is_empty() or clock > TORN + CHUNK_SECONDS:
		return
	for index: int in _chunks.size():
		var chunk: MeshInstance3D = _chunks[index]
		if _throws[index] == Vector3.ZERO:
			continue
		_throws[index] += Vector3.DOWN * KillVfx.GRAVITY * delta
		chunk.global_position += _throws[index] * delta
		chunk.rotate_x(5.0 * delta)
		chunk.rotate_y(3.0 * delta)
		if chunk.global_position.y <= global_position.y + 0.08:
			chunk.global_position.y = global_position.y + 0.08
			_throws[index] = Vector3.ZERO


func _mark_blood(shown: bool) -> void:
	if not is_instance_valid(farm):
		return
	for mark: Node in farm.find_children(BLOOD, "MeshInstance3D", true, false):
		(mark as MeshInstance3D).visible = shown


func _exit_tree() -> void:
	_mark_blood(false)
	if storm != null and is_instance_valid(storm):
		storm.hush_db = 0.0


# ---- her ------------------------------------------------------------------------------------------------------

func _pose_cow(t: float) -> void:
	super._pose_cow(t)
	_play_sounds(t)
	if clock < STRIKE or not is_instance_valid(truck):
		return
	if gone_for >= 0.0 and clock >= UPRIGHT_AGAIN:
		_follow()
		return
	# On two legs over his lantern in the middle of the track, and she looks at them.
	_cow.global_position = _on_ground(global_position.lerp(truck.global_position, STANDS))
	var to: Vector3 = truck.global_position - _cow.global_position
	_cow.global_rotation.y = atan2(-to.x, -to.z)


## Where she is now.
func her_place() -> Vector3:
	return _cow.global_position if clock >= STRIKE else global_position


# ---- the lantern -----------------------------------------------------------------------------------------------

## It flies out of his hand and lies where she will find it; its oil runs out behind it and burns.
func _pose_lantern(t: float) -> void:
	if _lantern == null or t < CowFarmerBeats.WHIP or clock >= TAKES:
		return
	if rig.lantern != null:
		rig.lantern = null
		_knocked_at = clock
		_lantern_from = _lantern.global_position
		_lantern.reparent(self)
	var flight: float = clampf((clock - _knocked_at) / 0.6, 0.0, 1.0)
	_lantern.global_position = _lantern_from.lerp(lantern_lies(), flight) + Vector3.UP * sin(PI * flight) * 1.6
	_lantern.rotation = Vector3(flight * 4.0, flight * 2.0, minf(flight * 5.0, PI / 2.0))


func lantern_lies() -> Vector3:
	return _on_ground(to_global(LANTERN_LIES)) + Vector3.UP * LANTERN_LIES.y


## She bends to it, takes it by its wire and stands up with it; from then on it swings from her hand as it did from his.
func _carry_the_light() -> void:
	if hand == null:
		hand = LanternHand.on(form.model_node()) if form.model_node() != null else null
		if hand == null:
			return
	var down: float = smoothstep(BENDS, TAKES, clock) * (1.0 - smoothstep(TAKES + 0.1, UPRIGHT_AGAIN, clock))
	var has_it: bool = clock >= TAKES
	var lifted: float = smoothstep(TAKES + 0.2, UPRIGHT_AGAIN, clock) * (1.0 - smoothstep(SINKS.x, SINKS.y, gone_for))
	hand.bend = lerpf(0.1 if has_it else 0.0, BEND, down)
	hand.weight = smoothstep(BENDS, BENDS + 0.5, clock)
	var beat: float = clock * TAU * clampf(form.speed / 3.2, 0.55, 1.35)
	var carried: Vector3 = _cow.global_transform * (CARRIES.lerp(LIFTS_IT, lifted) + Vector3(sin(beat) * 0.05, absf(cos(beat)) * 0.07, sin(beat) * 0.12) * clampf(form.speed / 3.0, 0.15, 1.0))
	hand.goal = carried.lerp(lantern_lies() + Vector3.UP * GiantRig.LANTERN_DROP, down) if has_it else lantern_lies() + Vector3.UP * GiantRig.LANTERN_DROP
	if not has_it or not hand.palm.is_finite():
		return
	if not seen.has(&"takes"):
		seen.append(&"takes")
		_sound(FOLDER + "lib/hit_metal_1.ogg", _lantern.global_position, -4.0, 1.35)
	var swing: float = sin(beat) * clampf(form.speed / 3.0, 0.12, 1.0) * 0.5
	var hang: Basis = Basis(Vector3.UP, _cow.global_rotation.y) * Basis(Vector3.RIGHT, swing) * Basis(Vector3.BACK, cos(beat * 0.5) * swing * 0.4)
	_lantern.global_transform = Transform3D(hang, hand.palm + hang * Vector3.DOWN * (GiantRig.LANTERN_DROP + FROM_CLAWS * smoothstep(TAKES, UPRIGHT_AGAIN, clock)))


func _build_fire() -> void:
	fire = Node3D.new()
	fire.name = "Fire"
	fire.visible = false
	add_child(fire)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 417
	for index: int in FLAMES:
		var flame: MeshInstance3D = MeshInstance3D.new()
		var card: QuadMesh = QuadMesh.new()
		card.center_offset = Vector3(0.0, 0.5, 0.0)
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = FLAME
		look.set_shader_parameter(&"cells", Vector2(12.0, 16.0))
		look.set_shader_parameter(&"lean", rng.randf_range(-0.5, 0.5))
		card.material = look
		flame.mesh = card
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = Vector3(rng.randf_range(-1.7, 1.7), -0.05, rng.randf_range(-0.7, 0.7))
		flame.set_meta(&"size", Vector2(rng.randf_range(1.3, 2.3), rng.randf_range(0.8, 1.9)))
		fire.add_child(flame)
		_flames.append(flame)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = WARM
	_fire_light.omni_range = FIRE_REACH
	_fire_light.position = Vector3(0.0, 1.0, 0.0)
	fire.add_child(_fire_light)
	var glow: MeshInstance3D = LanternGlow.card(WARM, 9.0, 0.5)
	glow.position = Vector3(0.0, 1.3, 0.0)
	fire.add_child(glow)


## It catches when the lantern breaks on the ground, and the rain puts it out when they are gone.
func _burn(_delta: float) -> void:
	var share: float = smoothstep(_knocked_at + 0.5, _knocked_at + 1.0, clock) * (1.0 - smoothstep(TAKES + 1.0, TAKES + 9.0, clock)) if is_finite(_knocked_at) else 0.0
	fire.visible = share > 0.02
	if not fire.visible:
		return
	if fire.position == Vector3.ZERO:
		fire.global_position = _on_ground(to_global(FIRE_AT))
	for index: int in _flames.size():
		var size: Vector2 = _flames[index].get_meta(&"size")
		var waver: float = 0.85 + 0.15 * sin(clock * (9.0 + index) + index * 2.0)
		_flames[index].scale = Vector3(size.x, size.y * waver * share, size.x)
	_fire_light.light_energy = FIRE_LIGHT * share * (0.86 + 0.14 * sin(clock * 19.0) * sin(clock * 7.3))
	(fire.get_child(-1) as MeshInstance3D).scale = Vector3.ONE * maxf(share, 0.05)


# ---- behind the truck ------------------------------------------------------------------------------------------

## Every peer: the engine runs and they may go; she takes the lantern and comes after them.
func follow(since: float) -> void:
	if gone_for < 0.0:
		gone_for = since


## Along the way the truck has gone, never nearer than `NEAREST`, no faster than she walks. Only the light shows where she is.
func _follow() -> void:
	var delta: float = get_process_delta_time()
	var here: Vector3 = truck.global_position
	if _trail.is_empty():
		(_glow.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(0.9, 0.9, 0.9)
		_trail.append(_on_ground(global_position.lerp(here, STANDS)))
	var last: Vector3 = _trail[_trail.size() - 1]
	if last.distance_to(here) >= TRAIL_STEP:
		_trail.append(here)
		_trail_length += last.distance_to(here)
	var room: float = _trail_length - NEAREST - _walked
	_pace = move_toward(_pace, clampf(room, 0.0, WALK), WALK_UP * delta)
	_walked = clampf(_walked + _pace * delta, _trail_length - FARTHEST, maxf(_trail_length - NEAREST, _walked))
	var at: Vector3 = _on_ground(_along(_walked))
	var to: Vector3 = _along(_walked + 2.0) - at
	if to.length() < 0.3:
		to = here - at
	_cow.global_position = at
	_cow.global_rotation.y = lerp_angle(_cow.global_rotation.y, atan2(-to.x, -to.z), 1.0) if _pace > 0.05 else atan2(at.x - here.x, at.z - here.z)
	_moon.visible = false
	_maw.visible = false
	_show_dark(storm == null or not storm.is_flashing())
	for index: int in WHISTLES.size():
		if gone_for >= WHISTLES[index] and not seen.has(StringName("whistle_%d" % index)):
			seen.append(StringName("whistle_%d" % index))
			_whistle()
	for index: int in SHOWN_AT.size():
		if gone_for >= SHOWN_AT[index] and not seen.has(StringName("shown_%d" % index)):
			seen.append(StringName("shown_%d" % index))
			if storm != null:
				storm.flash(0.95)


func _show_dark(dark: bool) -> void:
	if dark == _is_dark:
		return
	_is_dark = dark
	for node: Node in form.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = FarmThings.paint(BLACK, 1.0) if dark else null


func _along(metres: float) -> Vector3:
	var left: float = metres
	for index: int in _trail.size() - 1:
		var leg: float = _trail[index].distance_to(_trail[index + 1])
		if left <= leg and leg > 0.0:
			return _trail[index].lerp(_trail[index + 1], left / leg)
		left -= leg
	return _trail[_trail.size() - 1]


func _whistle() -> void:
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.stream = TUNE
		_voice.volume_db = 8.0
		_voice.unit_size = 13.0
		_voice.max_distance = 120.0
		_voice.bus = Settings.BUS_SFX
		_lantern.add_child(_voice)
	_voice.play()


## The sounds of the long scene that belong to the beats played here.
func _play_sounds(t: float) -> void:
	for cue: Array in CowFarmerBeats.SOUNDS:
		var at: float = float(cue[0])
		if at <= t and at > _sounded and at >= float(BEATS[0][1]) and at <= CowFarmerBeats.NEW_BODY + 0.1:
			# What she does on two legs has its own sounds; and nobody is thrown on the gate here.
			if (at > float(BEATS[BEATS.size() - 1][1]) and at < CowFarmerBeats.NEW_BODY) or StringName(cue[2]) == &"gate":
				continue
			var where: Vector3 = _farmer.global_position if StringName(cue[2]) in [&"farmer", &"lantern"] else _cow.global_position
			_sound(String(cue[1]), where + Vector3.UP * 3.0, float(cue[3]) + 3.0, float(cue[4]))
	_sounded = t


func _sound(path: String, at: Vector3, level: float, pitch: float) -> void:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = load(path) as AudioStream
	speaker.volume_db = level
	speaker.pitch_scale = pitch
	speaker.max_distance = 110.0
	speaker.unit_size = 9.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.global_position = at
	speaker.play()


## Every peer: nobody has driven off, she comes.
func rush() -> void:
	if _rush_at >= 0.0:
		return
	_rush_at = 0.0
	_show_dark(false)
	_rush_from = _cow.global_transform
	_sound(RUSH_SOUND, _cow.global_position, 8.0, 1.0)


func _rush(delta: float) -> void:
	_rush_at += delta
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(truck):
		return
	if _rush_at < RUSH_SECONDS:
		var share: float = _rush_at / RUSH_SECONDS
		var from: Vector3 = _rush_from.origin
		var to: Vector3 = camera.global_position
		var at: Vector3 = _on_ground(from.lerp(to, share * share * 0.85))
		_cow.global_position = at
		_cow.global_rotation = Vector3(0.0, atan2(at.x - to.x, at.z - to.z), 0.0)
		return
	if not seen.has(&"face"):
		seen.append(&"face")
		_begin_face()
	# In front of the eyes of this peer, wherever they look; she jerks nearer.
	var held: float = clampf((_rush_at - RUSH_SECONDS) / FACE_SECONDS, 0.0, 1.0)
	var view: Transform3D = camera.global_transform
	var near: float = lerpf(FACE_AHEAD.x, FACE_AHEAD.y, 1.0 - pow(1.0 - minf(held * 3.0, 1.0), 3.0))
	var ahead: Vector3 = -view.basis.z
	var yaw: float = atan2(ahead.x, ahead.z)
	var shiver: Vector3 = Vector3(sin(clock * 61.0), sin(clock * 47.0), 0.0) * 0.035
	_cow.global_rotation = Vector3(0.0, yaw, shiver.x * 2.0)
	# The scream throws her head up: she sinks by as much.
	var raised: Vector3 = Vector3.UP * SCREAM_LIFTS * minf(held * 2.5, 1.0)
	var head: Vector3 = _cow.global_basis * ((HEAD + raised) * CowFarmerBeats.S4_SCALE)
	_cow.global_position = view.origin + ahead * near + shiver - head
	_scare_light.global_position = view.origin + ahead * 0.15 + Vector3.UP * 0.25


func _begin_face() -> void:
	_scare_light = OmniLight3D.new()
	_scare_light.light_color = Color(1.0, 0.75, 0.7)
	_scare_light.light_energy = 1.4
	_scare_light.omni_range = 4.0
	add_child(_scare_light)
	form.cue(ZorkaClips.Intent.SCREAM)
	var roar: AudioStreamPlayer = AudioStreamPlayer.new()
	roar.stream = load(FACE_SOUND) as AudioStream
	roar.volume_db = 6.0
	roar.bus = Settings.BUS_SFX
	add_child(roar)
	roar.play()
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			(node as Player).shake(1.0)
