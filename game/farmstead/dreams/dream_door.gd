class_name DreamDoor
extends Node3D
## A door in a corridor of the endless flat (DreamHouse). It opens when one walks against it. Most are locked; some have a
## strip of light under them that comes for a moment and goes: a clean one under the right door, with the shadow of
## somebody's legs in it under a false one, who takes one step. The right one answers whoever stops before it (`heed`): its
## light grows warm and it opens a hand's breadth. From the room it always opens. Its face looks to -Z, to the corridor.

signal opened(door: DreamDoor)

enum Kind {
	LOCKED,
	RIGHT,
	FALSE,
	## Ajar, a bluish light in the gap: the room without sense (DreamTraps).
	TRAP,
	## Opens, and means nothing.
	PLAIN,
}

const SIZE: Vector2 = Vector2(0.94, 2.075)
const PUSH_SECONDS: float = 0.22
const OPEN_ANGLE: float = -1.85
const AJAR: float = -0.09
## The answer of the right one: so far it opens, so soon after somebody has stopped before it, from so near; and its light.
const ANSWER_ANGLE: float = -0.24
const ANSWERS_AFTER: float = 0.12
const HEEDS: Vector3 = Vector3(0.62, 1.0, 1.35)
const ANSWER_ENERGY: float = 1.7
const GLOW: Color = Color(1.0, 0.66, 0.3)
## In a new corridor the right one shows itself for so long, as soon as they look along it, and waits no longer than this.
const GREETS: float = 1.7
const WAITS_FOR_EYES: float = 7.0
## Somebody behind a false door takes his one step so long after the light has come, over so much of the picture.
const STEPS_AT: float = 1.5
const STEP_WIDE: float = 0.07
## The light comes so often, for so long (seconds).
const LIT_EVERY: float = 6.4
const LIT: float = 3.4
const LIT_ENERGY: float = 0.75
const WARM: Color = Color(1.0, 0.82, 0.55)
const PALE: Color = Color(0.62, 0.8, 1.0)
## After a rattle or a slam it does not move for so long.
const RATTLES: float = 1.3

static var _strip_mesh: ArrayMesh

var key: Vector3i
var kind: Kind = Kind.LOCKED
var is_open: bool = false
## How bright the strip is now (0..1, by steps).
var lit: float = 0.0

var _scenery: DreamScenery
var _hinge: Node3D
var _shape: CollisionShape3D
var _strip: MeshInstance3D
var _strip_look: StandardMaterial3D
var _lamp: OmniLight3D
var _swinging: Tween
var _phase: float = 0.0
var _rests: float = 0.0
var _pushed: float = 0.0
var _heeded: float = 0.0
var _is_answering: bool = false
var _greets_for: float = 0.0
var _waits_for: float = 0.0
var _rests_dark: float = 0.0
## Which foot the one behind it stands on (0 or 1).
var _foot: int = 0


static func create(scenery: DreamScenery, at_key: Vector3i) -> DreamDoor:
	var door: DreamDoor = DreamDoor.new()
	door.name = "Door_%d_%d_%d" % [at_key.x, at_key.y, at_key.z]
	door.key = at_key
	door._scenery = scenery
	door._phase = randf() * LIT_EVERY
	door._build()
	return door


func _build() -> void:
	const FOOT: float = 0.022
	_hinge = Node3D.new()
	_hinge.position.x = -SIZE.x / 2.0
	add_child(_hinge)
	var build: DreamBuilder = DreamBuilder.new()
	for side: float in [-1.0, 1.0]:
		var z: float = side * 0.022
		build.face(&"dream_door", Vector3(0.0, FOOT, z), Vector3(SIZE.x, FOOT, z), Vector3(SIZE.x, SIZE.y, z), Vector3(0.0, SIZE.y, z), Vector3.BACK * side,
			PackedVector2Array([Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, Vector2.ZERO]))
		build.box(Vector3(SIZE.x - 0.13, 1.0, z), Vector3(SIZE.x - 0.06, 1.025, z + side * 0.055), &"mat_metal_rust", 1.0, false)
		build.box(Vector3(SIZE.x - 0.2, 1.0, z + side * 0.04), Vector3(SIZE.x - 0.06, 1.025, z + side * 0.06), &"mat_metal_rust", 1.0, false)
	build.box(Vector3(0.0, FOOT, -0.022), Vector3(0.004, SIZE.y, 0.022), &"mat_wood_planks", 1.0, false)
	build.box(Vector3(SIZE.x - 0.004, FOOT, -0.022), Vector3(SIZE.x, SIZE.y, 0.022), &"mat_wood_planks", 1.0, false)
	build.commit(_hinge, DreamKit.materials())
	var body: StaticBody3D = StaticBody3D.new()
	_shape = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.0, 2.1, 0.1)
	_shape.shape = box
	_shape.position.y = 1.05
	body.add_child(_shape)
	add_child(body)


func set_kind(what: Kind) -> void:
	kind = what
	var shines: bool = kind in [Kind.RIGHT, Kind.FALSE, Kind.TRAP]
	if shines and _strip == null:
		_build_strip()
	if _strip != null:
		_strip.visible = shines
		_lamp.light_color = PALE if kind == Kind.TRAP else WARM
		_lamp.set_meta(&"energy", 0.0)
		# The right half of the picture has the legs in it.
		_strip_look.uv1_offset.x = 0.5 if kind == Kind.FALSE else 0.0
		_strip_look.albedo_color = Color.BLACK
	_is_answering = false
	_waits_for = 0.0
	_greets_for = 0.0
	if not is_open:
		_hinge.rotation.y = AJAR if kind == Kind.TRAP else 0.0


func _build_strip() -> void:
	_strip = strip()
	_strip_look = _strip.material_override as StandardMaterial3D
	add_child(_strip)
	_lamp = _scenery.lamp(self, Vector3(0.0, 0.16, -0.45), WARM, 0.0, 2.4)


## What falls out under the door onto the floor of the corridor, and the gap itself.
static func strip() -> MeshInstance3D:
	# Over more than half of the corridor: whoever comes along it sees the legs from afar.
	const REACHES: float = 1.5
	if _strip_mesh == null:
		var build: DreamBuilder = DreamBuilder.new()
		build.face(&"strip", Vector3(-0.46, 0.012, -0.1), Vector3(0.46, 0.012, -0.1), Vector3(0.68, 0.012, -REACHES), Vector3(-0.68, 0.012, -REACHES), Vector3.UP,
			PackedVector2Array([Vector2.ZERO, Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2.DOWN]))
		build.face(&"strip", Vector3(-0.46, 0.0, -0.045), Vector3(0.46, 0.0, -0.045), Vector3(0.46, 0.028, -0.045), Vector3(-0.46, 0.028, -0.045), Vector3.FORWARD,
			PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.5, 0.02), Vector2(0.5, 0.04), Vector2(0.0, 0.04)]))
		var holder: Node3D = Node3D.new()
		build.commit(holder, {})
		_strip_mesh = (holder.get_child(0) as MeshInstance3D).mesh as ArrayMesh
		holder.free()
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	look.albedo_texture = DreamKit.picture("doorlight")
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = _strip_mesh
	made.material_override = look
	made.layers = DreamBuilder.LAYER
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


func _process(delta: float) -> void:
	_rests = maxf(_rests - delta, 0.0)
	if _strip == null or not _strip.visible:
		return
	var before: float = _phase
	_rests_dark = maxf(_rests_dark - delta, 0.0)
	if _rests_dark <= 0.0:
		_phase = fmod(_phase + delta, LIT_EVERY)
	_greets_for = maxf(_greets_for - delta, 0.0)
	lit = 0.0 if is_open or _scenery.is_dark else (1.0 if kind == Kind.TRAP or _is_answering or _greets_for > 0.0 else (0.0 if _rests_dark > 0.0 else light_at(_phase, LIT)))
	if kind != Kind.TRAP:
		_lamp.light_color = _lamp.light_color.lerp(GLOW if _is_answering else WARM, minf(delta * 5.0, 1.0))
	_strip_look.albedo_color = Color(_lamp.light_color * lit * (1.0 if _is_answering else 0.85), 1.0)
	_lamp.set_meta(&"energy", (ANSWER_ENERGY if _is_answering or _greets_for > 0.0 else LIT_ENERGY) * lit)
	if kind == Kind.FALSE:
		if before < STEPS_AT and _phase >= STEPS_AT:
			_foot = 1 - _foot
		_strip_look.uv1_offset.x = 0.5 + STEP_WIDE * _foot


## The right door of a new corridor, after a right one: it shows itself once when they look this way.
func greet() -> void:
	_waits_for = WAITS_FOR_EYES
	rest(WAITS_FOR_EYES)


## It has its moment now, or still waits for their eyes: the false ones are to stay dark.
func is_greeting() -> bool:
	return _waits_for > 0.0 or _greets_for > 0.0


## Dark for so many seconds, then its round begins with its light.
func rest(seconds: float) -> void:
	_rests_dark = seconds
	_phase = 0.0


func is_answering() -> bool:
	return _is_answering


## One tick of a sleeper at `at` who looks along `look`: the right door answers whoever stops before it, and shuts again
## when they turn away.
func heed(world: DreamWorld, at: Vector3, look: Vector3, delta: float) -> void:
	if kind != Kind.RIGHT or is_open:
		return
	var off: Vector3 = side_of(world, at)
	if _waits_for > 0.0:
		_waits_for -= delta
		if look.dot(((global_position - world.to_global(at)) * Vector3(1.0, 0.0, 1.0)).normalized()) > 0.8 and off.z < 0.0 and off.z > -2.5:
			_waits_for = 0.0
			_greets_for = GREETS
			rest(LIT_EVERY)
	var is_before: bool = absf(off.x) < HEEDS.x and absf(off.y) < HEEDS.y and off.z < 0.0 and off.z > -HEEDS.z and look.dot(global_basis.z.normalized()) > 0.62
	_heeded = maxf(_heeded + (delta if is_before else -delta), 0.0)
	if is_before and _heeded >= ANSWERS_AFTER:
		_heeded = ANSWERS_AFTER + 0.5
		answer(world)
	elif _heeded <= 0.0 and _is_answering:
		answer(world, false)


## Its light grows warm and it opens a hand's breadth, or it shuts again.
func answer(world: DreamWorld, is_on: bool = true) -> void:
	if _is_answering == is_on or is_open:
		return
	_is_answering = is_on
	_swing(ANSWER_ANGLE if is_on else 0.0, 0.5)
	if is_on:
		world.sound.emit(&"door_eases", world.to_local(global_position) + Vector3.UP)


## How bright a mark is at a moment of its round: it comes and goes by four steps, right and false ones the same.
static func light_at(phase: float, seconds: float) -> float:
	if phase >= seconds:
		return 0.0
	return floorf(clampf(minf(phase, seconds - phase) * 3.0, 0.0, 1.0) * 4.0) / 4.0


## A place of the dream as this door sees it: z below 0 the corridor, above 0 the room; x along the door.
func side_of(world: DreamWorld, at: Vector3) -> Vector3:
	return to_local(world.to_global(at))


## One tick of a sleeper at `at` who looks along `look` (both in the dream's space). True when it opens now.
func push(world: DreamWorld, at: Vector3, look: Vector3, delta: float) -> bool:
	var off: Vector3 = side_of(world, at)
	var into: Vector3 = (global_basis.z * -signf(off.z)).normalized()
	if is_open or _rests > 0.0 or absf(off.x) > 0.52 or absf(off.z) > 0.72 or absf(off.y) > 1.0 or look.dot(into) < 0.62:
		_pushed = 0.0
		return false
	_pushed += delta
	if _pushed < PUSH_SECONDS:
		return false
	_pushed = 0.0
	if kind == Kind.LOCKED and off.z < 0.0:
		_rattle(world)
		return false
	open(world)
	return true


func _rattle(world: DreamWorld) -> void:
	_rests = RATTLES
	world.sound.emit(&"door_locked", world.to_local(global_position) + Vector3.UP)
	_stop_swinging()
	for angle: float in [-0.02, 0.0, -0.016, 0.0]:
		_swinging.tween_property(_hinge, "rotation:y", angle, 0.05)


func open(world: DreamWorld, seconds: float = 0.75) -> void:
	is_open = true
	_is_answering = false
	_shape.set_deferred(&"disabled", true)
	_swing(OPEN_ANGLE, seconds)
	world.sound.emit(&"door", world.to_local(global_position) + Vector3.UP)
	opened.emit(self)


## It opens by itself, slowly, and nobody can go through (DreamFrightDoor); `shut_again` ends that with a bang.
func gape(world: DreamWorld) -> void:
	_rests = 60.0
	_swing(OPEN_ANGLE, 1.3)
	world.sound.emit(&"door", world.to_local(global_position) + Vector3.UP)


func shut_again(world: DreamWorld) -> void:
	_rests = 0.8
	_swing(0.0, 0.09)
	world.sound.emit(&"slam", world.to_local(global_position) + Vector3.UP)


func shut(world: DreamWorld, slams: bool) -> void:
	if not is_open:
		return
	is_open = false
	_rests = 0.8
	_shape.set_deferred(&"disabled", false)
	_swing(0.0, 0.11 if slams else 0.6)
	if slams:
		world.sound.emit(&"slam", world.to_local(global_position) + Vector3.UP)


func _stop_swinging() -> void:
	if _swinging != null:
		_swinging.kill()
	_swinging = create_tween()


func _swing(to: float, seconds: float) -> void:
	_stop_swinging()
	_swinging.tween_property(_hinge, "rotation:y", to, seconds).set_trans(Tween.TRANS_SINE)
