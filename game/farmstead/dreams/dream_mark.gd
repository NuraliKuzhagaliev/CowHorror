class_name DreamMark
extends Node3D
## A mark of the way out of a dream, in the open worlds: a scarecrow in the corn, a burning barrel under the bridge, Arman's
## camera by the trees. No beacon: every few seconds it is lit for a moment, right ones and false ones alike. One small thing
## tells them apart, and the game never says which:
##   the scarecrow and the lens  look to where the next right one is; false ones look at the sleeper
##   the flame                   leans to where the next right one is, and crackles; a false one burns straight up, silent

const LIT_EVERY: float = 5.6
const LIT: float = 2.6
## The energy of its lamp in the dark and lit.
const ENERGY: Dictionary[StringName, Vector2] = {&"bridge": Vector2(0.75, 1.55), &"field": Vector2(0.05, 3.25), &"tree": Vector2(0.1, 1.4)}
const LEAN: float = 0.85
## At the first fork of a dream the difference is plainer, so that one can learn what to look for: the flame leans so far, and
## the cameras, all of them, are so large.
const FIRST_LEAN: float = 1.2
const FIRST_SIZE: float = 2.1
## A false one turns after the sleeper in jerks, so many seconds apart.
const JERKS: Vector2 = Vector2(0.18, 0.5)
const DIES_IN: float = 1.2
const FIRE_DB: float = -2.0

var is_right: bool = false
## Level and of length 1: to the next right one (a false one has none).
var onward: Vector3 = Vector3.ZERO
## It has been reached, or another one of its fork: it goes out, and away when nobody looks.
var is_spent: bool = false
var lamp: OmniLight3D

var _world: DreamWorld
var _phase: float = 0.0
var _turns_in: float = 0.0
var _dying: float = 0.0
var _flames: Array[ShaderMaterial] = []
var _crackle: AudioStreamPlayer3D
var _smoke: Array[CPUParticles3D] = []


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
			DreamScenery.scarecrow(build, Vector3.ZERO)
			# The moon falls on it.
			mark.lamp = world.scenery.lamp(mark, Vector3(0.9, 4.3, 0.9), Color(0.62, 0.74, 1.0), 0.0, 7.5)
		_:
			DreamScenery.tripod(build, Vector3.ZERO, FIRST_SIZE if is_first else DreamScenery.CAMERA_SIZE)
			mark.lamp = world.scenery.lamp(mark, Vector3(0.1, 1.75, -0.45), Color(1.0, 0.24, 0.16), 0.0, 4.5)
	world.show_built(build, mark)
	if right:
		mark._face(mark.onward)
	elif world.walker != null:
		mark._face(world.walker.position - at)
	return mark


func _face(way: Vector3) -> void:
	# A flame has no face.
	if _flames.is_empty() and Vector2(way.x, way.z).length() > 0.01:
		rotation.y = atan2(-way.x, -way.z)


func _build_fire(build: DreamBuilder, leans: float) -> void:
	build.barrel(Vector3.ZERO)
	build.turned(Vector3.UP * 0.78, [Vector2(0.27, 0.0), Vector2(0.001, 0.01)], &"dream_fire")
	# Holes in its foot, and the glow in them.
	for hole: int in 8:
		var out: Vector3 = Vector3(cos(TAU * (hole + 0.5) / 8.0), 0.0, sin(TAU * (hole + 0.5) / 8.0))
		var side: Vector3 = Vector3(-out.z, 0.0, out.x) * 0.032
		var at: Vector3 = out * 0.276 + Vector3.UP * (0.12 if hole % 2 == 0 else 0.17)
		build.face(&"dream_fire", at - side, at + side, at + side + Vector3.UP * 0.05, at - side + Vector3.UP * 0.05, out,
			PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]))
	var lean: Vector3 = onward * leans
	for tongue: int in 2:
		_flames.append(_add_flame(tongue, lean))
	for smoke: bool in [false, true]:
		_smoke.append(_add_sparks(smoke, lean))
	lamp = _world.scenery.lamp(self, Vector3(0.0, 1.45, 0.0) + lean * 0.25, Color(1.0, 0.5, 0.2), ENERGY[&"bridge"].x, 7.5, true)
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


func _add_flame(index: int, lean: Vector3) -> ShaderMaterial:
	var made: MeshInstance3D = flame(index, lean, _phase * 7.0 + index * 13.0)
	add_child(made)
	return made.material_override as ShaderMaterial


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
	_phase = fmod(_phase + delta, LIT_EVERY)
	var energy: Vector2 = ENERGY[_world.scenery.theme]
	if is_spent:
		_dying = minf(_dying + delta / DIES_IN, 1.0)
	lamp.set_meta(&"energy", lerpf(energy.x, energy.y, DreamDoor.light_at(_phase, LIT)) * (1.0 - _dying))
	for tongue: ShaderMaterial in _flames:
		tongue.set_shader_parameter(&"power", 1.0 - _dying)
	if is_right or not _flames.is_empty() or is_spent:
		return
	_turns_in -= delta
	if _turns_in <= 0.0:
		_turns_in = randf_range(JERKS.x, JERKS.y)
		_face(_world.walker.position - position)


## Its fork is over.
func spend() -> void:
	is_spent = true
	for one: CPUParticles3D in _smoke:
		one.emitting = false
	if _crackle != null:
		_crackle.stop()
