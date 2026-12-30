class_name DreamMark
extends Node3D
## A mark of the way out of a dream, in the open worlds: a scarecrow in the corn, a burning barrel under the bridge, Arman's
## camera by the trees. No beacon: every few seconds it is lit for a moment, right ones and false ones alike. One small thing
## tells them apart:
##   the scarecrow and the lens  look to where the next right one is; false ones look at the sleeper
##   the flame                   leans to where the next right one is, and crackles; a false one burns straight up, silent
## Arman shows it once (DreamLesson). Whoever reaches a right one gets its answer (`answer`), and the next one is lit for a
## moment out there where it points (`greet`).

const LIT_EVERY: float = 5.6
const LIT: float = 2.6
## The energy of its lamp in the dark and lit.
const ENERGY: Dictionary[StringName, Vector2] = {&"bridge": Vector2(0.75, 1.55), &"field": Vector2(0.12, 2.6), &"tree": Vector2(0.18, 1.7)}
const LEAN: float = 0.9
## At the first fork of a dream the difference is plainer, so that one can learn what to look for: the flame leans so far, and
## the cameras, all of them, are so large.
const FIRST_LEAN: float = 1.1
const FIRST_SIZE: float = 1.8
## A false one turns after the sleeper in jerks, so many seconds apart.
const JERKS: Vector2 = Vector2(0.18, 0.5)
const DIES_IN: float = 1.2
const FIRE_DB: float = -2.0
## Its answer to whoever has found the right one: so long; first it looks at them, then it turns to the way.
const ANSWERS: float = 1.9
const LOOKS_AT_THEM: float = 0.35
const TURNS_IN: float = 0.4
## So much brighter then, so far the flame leans, so much higher it burns.
const ANSWER_LIGHT: float = 1.7
const ANSWER_LEAN: float = 1.45
const FLARES: float = 1.45
const WHITE: Color = Color(0.86, 0.94, 1.0)
## The next one is lit for so long as soon as they look that way, and waits for it no longer than this.
const GREETS: float = 1.7
## So many times brighter: over the corn one sees the glow in the tops.
const GREET_LIGHT: Dictionary[StringName, float] = {&"bridge": 1.5, &"field": 3.0, &"tree": 2.0}
const WAITS_FOR_EYES: float = 7.0
## The lamp over a scarecrow's face, and where it hangs while it greets: over the tops of the corn, and it reaches so far.
const MOON_AT: Vector3 = Vector3(0.25, 1.3, -1.7)
const MOON_OVER_CORN: Vector3 = Vector3(0.0, 2.6, 0.0)
const MOON_REACH: Vector2 = Vector2(6.5, 11.0)

var is_right: bool = false
## Level and of length 1: to the next right one (a false one has none).
var onward: Vector3 = Vector3.ZERO
## It has been reached, or another one of its fork: it goes out, and away when nobody looks.
var is_spent: bool = false
## Nobody takes it away, looked at or not (DreamFright).
var is_kept: bool = false
## Its light stays on meanwhile (DreamFrightPost).
var is_lit: bool = false
var lamp: OmniLight3D
var crow: DreamCrow

var _world: DreamWorld
var _phase: float = 0.0
var _turns_in: float = 0.0
var _dying: float = 0.0
## Seconds since it was reached, below 0: not yet.
var _answered: float = -1.0
var _greets_for: float = 0.0
var _waits_for: float = 0.0
var _rests_for: float = 0.0
## The fire put out by somebody else (0 burns, 1 out).
var _choked: float = 0.0
var _flames: Array[MeshInstance3D] = []
var _lean: Vector3 = Vector3.ZERO
var _embers: StandardMaterial3D
var _crackle: AudioStreamPlayer3D
var _smoke: Array[CPUParticles3D] = []
## What of the camera turns on the tripod.
var _top: Node3D
var _colour: Color


static func create(world: DreamWorld, at: Vector3, right: bool, to_next: Vector3, phase: float, is_first: bool = false) -> DreamMark:
	var mark: DreamMark = DreamMark.new()
	mark.name = "Mark"
	mark._world = world
	mark.position = at
	mark.is_right = right
	mark.onward = (to_next * Vector3(1.0, 0.0, 1.0)).normalized() if right else Vector3.ZERO
	mark._phase = fmod(phase, LIT_EVERY)
	var build: DreamBuilder = DreamBuilder.new()
	match world.scenery.theme:
		&"bridge":
			mark._build_fire(build, FIRST_LEAN if is_first else LEAN)
		&"field":
			mark.crow = DreamCrow.new()
			mark.add_child(mark.crow)
			# The moon falls on its face: the back of it stays dark.
			mark.lamp = world.scenery.lamp(mark.crow.head(), MOON_AT, Color(0.72, 0.8, 1.0), 0.0, MOON_REACH.x)
		_:
			mark._build_camera(build, FIRST_SIZE if is_first else DreamScenery.CAMERA_SIZE)
	mark._colour = mark.lamp.light_color
	world.show_built(build, mark)
	mark._look(mark.onward if right or world.walker == null else world.walker.position - at)
	return mark


## Where it looks or leans to, level: what of it is seen. Nothing (0, 0, 0): a flame that burns straight up.
func looks_to() -> Vector3:
	if crow != null:
		return crow.looks_to()
	return Vector3.FORWARD.rotated(Vector3.UP, _top.rotation.y) if _top != null else _lean


## The whole of a scarecrow stands as its face looks when it is made; afterwards only the head turns.
func _look(way: Vector3) -> void:
	if crow != null and Vector2(way.x, way.z).length() > 0.01:
		crow.rotation.y = atan2(-way.x, -way.z)
	_turn(way, 1.0)


func _turn(way: Vector3, share: float) -> void:
	if crow != null:
		crow.look(way, share)
	elif _top != null and Vector2(way.x, way.z).length() > 0.01:
		_top.rotation.y = lerp_angle(_top.rotation.y, atan2(-way.x, -way.z), share)


func _build_camera(build: DreamBuilder, size: float) -> void:
	DreamScenery.tripod(build, Vector3.ZERO)
	_top = Node3D.new()
	_top.position.y = DreamScenery.CAMERA_HIGH
	add_child(_top)
	var top: DreamBuilder = DreamBuilder.new()
	DreamScenery.camera(top, Vector3.ZERO, size)
	top.commit(_top, DreamKit.materials())
	# Its light falls on the grass the lens looks at.
	lamp = _world.scenery.lamp(_top, Vector3(0.0, 0.1, -1.35), Color(1.0, 0.24, 0.16), 0.0, 4.2)


func _build_fire(build: DreamBuilder, leans: float) -> void:
	build.barrel(Vector3.ZERO)
	var glow: DreamBuilder = DreamBuilder.new()
	glow.turned(Vector3.UP * 0.72, [Vector2(0.28, 0.0), Vector2(0.001, 0.01)], &"dream_embers")
	# Holes in its foot, and the glow in them.
	for hole: int in 8:
		var out: Vector3 = Vector3(cos(TAU * (hole + 0.5) / 8.0), 0.0, sin(TAU * (hole + 0.5) / 8.0))
		var side: Vector3 = Vector3(-out.z, 0.0, out.x) * 0.032
		var at: Vector3 = out * 0.276 + Vector3.UP * (0.12 if hole % 2 == 0 else 0.17)
		glow.face(&"dream_embers", at - side, at + side, at + side + Vector3.UP * 0.05, at - side + Vector3.UP * 0.05, out,
			PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]))
	# Its own, for it grows dark with this fire.
	_embers = DreamKit.materials()[&"dream_embers"].duplicate() as StandardMaterial3D
	glow.commit(self, {&"dream_embers": _embers})
	_lean = onward * leans
	for tongue: int in 2:
		var made: MeshInstance3D = flame(tongue, _lean, _phase * 7.0 + tongue * 13.0)
		made.set_meta(&"high", made.scale.y)
		add_child(made)
		_flames.append(made)
	for smoke: bool in [false, true]:
		_smoke.append(_add_sparks(smoke, _lean))
	# The floor is brightest on the side it leans to.
	lamp = _world.scenery.lamp(self, Vector3(0.0, 1.45, 0.0) + _lean * 0.55, Color(1.0, 0.5, 0.2), ENERGY[&"bridge"].x, 7.5, true)
	if is_right:
		_crackle = AudioStreamPlayer3D.new()
		_crackle.stream = load("res://assets/audio/dream/dream_fire.wav") as AudioStream
		_crackle.finished.connect(_crackle.play)
		_crackle.unit_size = 3.0
		_crackle.max_distance = 26.0
		_crackle.volume_db = FIRE_DB
		_crackle.bus = AudioMix.SFX
		_crackle.position.y = 1.0
		_crackle.autoplay = true
		add_child(_crackle)


static func flame(index: int, lean: Vector3, seed_value: float) -> MeshInstance3D:
	var card: QuadMesh = QuadMesh.new()
	card.center_offset = Vector3(0.0, 0.5, 0.0)
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = card
	made.scale = Vector3(1.75, 1.0, 1.0) if index == 0 else Vector3(1.3, 0.74, 1.0)
	made.position = Vector3(0.0, 0.76, 0.0) if index == 0 else Vector3(0.05, 0.76, 0.05)
	made.layers = DreamBuilder.LAYER
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.extra_cull_margin = 1.0
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = preload("res://game/farmstead/dreams/dream_fire.gdshader")
	look.set_shader_parameter(&"lean_to", lean)
	look.set_shader_parameter(&"seed", seed_value)
	look.render_priority = index
	made.material_override = look
	return made


## Sparks, or thin black smoke: big squares, twelve pictures a second.
func _add_sparks(is_smoke: bool, lean: Vector3) -> CPUParticles3D:
	var made: CPUParticles3D = sparks(is_smoke, lean)
	add_child(made)
	return made


static func sparks(is_smoke: bool, lean: Vector3) -> CPUParticles3D:
	var made: CPUParticles3D = CPUParticles3D.new()
	made.amount = 11 if is_smoke else 9
	made.lifetime = 2.6 if is_smoke else 1.3
	made.fixed_fps = 12
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	made.emission_sphere_radius = 0.16
	made.direction = Vector3.UP + lean * 0.7
	made.spread = 14.0
	made.gravity = Vector3.UP * 0.6 + lean * 0.6
	made.initial_velocity_min = 0.7
	made.initial_velocity_max = 1.0 if is_smoke else 1.6
	made.scale_amount_min = 0.6
	made.scale_amount_max = 1.6 if is_smoke else 1.0
	var square: QuadMesh = QuadMesh.new()
	square.size = Vector2.ONE * (0.1 if is_smoke else 0.028)
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.albedo_color = Color(0.05, 0.042, 0.04) if is_smoke else Color(1.0, 0.62, 0.2)
	square.material = look
	made.mesh = square
	made.layers = DreamBuilder.LAYER
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.position = Vector3.UP * (1.35 if is_smoke else 0.95) + lean * (0.3 if is_smoke else 0.0)
	return made


func _physics_process(delta: float) -> void:
	_rests_for = maxf(_rests_for - delta, 0.0)
	if _rests_for <= 0.0:
		_phase = fmod(_phase + delta, LIT_EVERY)
	if _answered >= 0.0:
		_answered += delta
		_go_on_answering(delta)
	elif is_spent:
		_dying = minf(_dying + delta / DIES_IN, 1.0)
	_wait_for_eyes(delta)
	_shine()
	if is_right or not _flames.is_empty() or is_spent:
		return
	_turns_in -= delta
	if _turns_in <= 0.0:
		_turns_in = randf_range(JERKS.x, JERKS.y)
		_turn(_world.walker.position - position, 1.0)


func is_burning() -> bool:
	return not _flames.is_empty() and not is_spent and _choked <= 0.0


func _shine() -> void:
	var energy: Vector2 = ENERGY[_world.scenery.theme]
	var lit: float = lerpf(energy.x, energy.y, light_now())
	lamp.light_color = _colour
	if _answered >= 0.0:
		lit = energy.y * ANSWER_LIGHT
		if _top != null:
			lamp.light_color = WHITE
	elif _greets_for > 0.0:
		lit *= GREET_LIGHT[_world.scenery.theme]
	if crow != null:
		lamp.position = MOON_OVER_CORN if _greets_for > 0.0 else MOON_AT
		lamp.omni_range = MOON_REACH.y if _greets_for > 0.0 else MOON_REACH.x
	var left: float = (1.0 - _dying) * (1.0 - _choked)
	lamp.set_meta(&"energy", lit * left)
	for tongue: MeshInstance3D in _flames:
		(tongue.material_override as ShaderMaterial).set_shader_parameter(&"power", left)
		(tongue.material_override as ShaderMaterial).set_shader_parameter(&"lean_to", _lean)
		tongue.scale.y = float(tongue.get_meta(&"high")) * (FLARES if _answered >= 0.0 or _greets_for > 0.0 else 1.0)
	if _embers != null:
		_embers.albedo_color = DreamKit.EMBERS * left
		_embers.emission_energy_multiplier = left


## How bright it is now (0 to 1): by its round, or because it greets.
func light_now() -> float:
	if _greets_for > 0.0 or is_lit:
		return 1.0
	return 0.0 if _rests_for > 0.0 else DreamDoor.light_at(_phase, LIT)


# ---- the right one speaks ----------------------------------------------------------------------------------------

## The sleeper stands before it, and it is right: it looks at them, turns to the way, or flares and leans over; then it goes
## out. `is_for_them` false: Arman stands there, and it goes on burning as before.
func answer(is_for_them: bool = true) -> void:
	_answered = 0.0
	is_spent = is_spent or is_for_them
	if _crackle != null:
		_crackle.volume_db = FIRE_DB + 5.0


func is_answering() -> bool:
	return _answered >= 0.0


func _go_on_answering(delta: float) -> void:
	if _answered < LOOKS_AT_THEM and is_spent:
		_turn(_world.walker.position - position, minf(delta * 16.0, 1.0))
	else:
		_turn(onward, minf(delta / TURNS_IN * 4.0, 1.0))
	if not _flames.is_empty():
		_lean = _lean.move_toward(onward * ANSWER_LEAN, delta * 3.0)
	if _answered < ANSWERS:
		return
	_answered = -1.0
	if is_spent:
		_go_out()
	elif _crackle != null:
		_crackle.volume_db = FIRE_DB


## The sleeper has just left a right one: this one is the next, and shows itself once as soon as they look this way.
func greet() -> void:
	_waits_for = WAITS_FOR_EYES
	rest(WAITS_FOR_EYES)


func _wait_for_eyes(delta: float) -> void:
	_greets_for = maxf(_greets_for - delta, 0.0)
	if _waits_for <= 0.0:
		return
	_waits_for -= delta
	if is_spent:
		_waits_for = 0.0
	elif _is_looked_for():
		_waits_for = 0.0
		_greets_for = GREETS
		rest(LIT_EVERY)


func _is_looked_for() -> bool:
	var to: Vector3 = (position - _world.walker.position) * Vector3(1.0, 0.0, 1.0)
	return _world.walker.forward().dot(to.normalized()) > 0.72 and _world.is_clear(_world.walker.position + Vector3.UP * DreamWalker.EYE, position + Vector3.UP * 1.5)


## It has its moment now, or still waits for their eyes: the others of the fork are to stay dark.
func is_greeting() -> bool:
	return _waits_for > 0.0 or _greets_for > 0.0


## Dark for so many seconds, then its round begins with its light.
func rest(seconds: float) -> void:
	_rests_for = seconds
	_phase = 0.0


## Somebody puts the fire out, or lets it burn again.
func choke(is_out: bool) -> void:
	_choked = 1.0 if is_out else 0.0
	for one: CPUParticles3D in _smoke:
		one.emitting = not is_out and not is_spent
	if _crackle != null:
		_crackle.stream_paused = is_out


## Its fork is over.
func spend() -> void:
	is_spent = true
	if _answered < 0.0:
		_go_out()


func _go_out() -> void:
	for one: CPUParticles3D in _smoke:
		one.emitting = false
	if _crackle != null:
		_crackle.stop()
