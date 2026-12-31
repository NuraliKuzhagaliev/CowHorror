class_name FarmerAtGlass
extends Node3D
## The farmer has heard the starter. At the first try his lantern goes by outside, along the shut gate of the garage: its light wanders through the
## cracks between the leaves; then it is out. He stands there and listens. At the second try he is before the driver's windscreen (`StarterPalm`). Then he
## goes round the truck with the lantern, looking in, until it runs or he has had enough. It is always he himself; while he does this he takes nobody.

enum Step { OFF, PASSES, WAITS, PALM, FACE, ROUND }

## Outside along the gate, from here to there, in so many seconds; so long he listens for the next try.
const PASSES_FROM: Vector3 = Vector3(100.7, 0.05, -64.6)
const PASSES_TO: Vector3 = Vector3(100.7, 0.05, -76.2)
const PASSES_FOR: float = 3.4
const WAITS_FOR: float = 24.0
## The cracks of the gate, seen from inside: [middle, size]. The light comes through them where his lantern is, so far along.
const CRACKS_X: float = 98.9
const UPRIGHT: Array[float] = [-72.42, -70.0, -67.58]
const CRACK_HIGH: float = 2.6
const FLAT_ONES: Array[float] = [0.035, 2.72]
const PIECES: int = 14
const GATE_Z: Vector2 = Vector2(-72.4, -67.6)
const SHINES_WITHIN: float = 1.7
const GLOW: Color = Color(1.0, 0.66, 0.3)
## By the front wing on the driver's side, and round the tail to the other side (the truck's own space).
const AT_WINDOW: Vector3 = Vector3(-1.42, 0.0, -1.65)
const WAY_ROUND: Array[Vector3] = [Vector3(-1.42, 0.0, -1.65), Vector3(-1.62, 0.0, 3.35), Vector3(1.6, 0.0, 3.35), Vector3(1.6, 0.0, -0.3)]
const ROUND_PACE: float = 1.55
## So long after he has turned from the glass the driver is told about the starter.
const WORDS_AFTER: float = 0.9
## On the windscreen before the driver's eyes, and the way out of the glass there. At the side window only his friends would see it.
const PALM_ON: Vector3 = Vector3(-0.36, 1.66, -0.56)
const GLASS_OUT: Vector3 = Vector3(0.0, 0.437, -0.899)
## His back: over the wing with the arm; then down until his face is before the glass; and as he goes round, looking in.
const BOWS: float = 0.62
const BOWS_LOW: float = 1.42
## With the palm his lantern still burns low, behind him.
const LOW_LIGHT: float = 0.6
const COMES_DOWN: float = 0.4
const BOWS_ROUND: float = 0.45

var farmer: FarmsteadFarmer
var truck: Vehicle
var step: Step = Step.OFF

var _cracks: Array[MeshInstance3D] = []
var _clock: float = 0.0
var _looks_at: Vector3 = Vector3.INF
var _print: MeshInstance3D


static func create(level: Node3D, who: FarmsteadFarmer, vehicle: Vehicle) -> FarmerAtGlass:
	var made: FarmerAtGlass = FarmerAtGlass.new()
	made.name = "FarmerAtGlass"
	made.farmer = who
	made.truck = vehicle
	level.add_child(made)
	return made


func _ready() -> void:
	for z: float in UPRIGHT:
		_add_crack(Vector3(CRACKS_X, CRACK_HIGH / 2.0 + 0.04, z), Vector3(0.01, CRACK_HIGH, 0.022))
	var piece: float = (GATE_Z.y - GATE_Z.x) / PIECES
	for y: float in FLAT_ONES:
		for index: int in PIECES:
			_add_crack(Vector3(CRACKS_X, y, GATE_Z.x + (index + 0.5) * piece), Vector3(0.01, 0.022, piece))
	set_process(false)


func _add_crack(at: Vector3, size: Vector3) -> void:
	var crack: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	crack.mesh = box
	var shines: StandardMaterial3D = StandardMaterial3D.new()
	shines.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shines.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shines.albedo_color = Color(GLOW, 0.0)
	crack.material_override = shines
	crack.position = at
	crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crack.visible = false
	add_child(crack)
	_cracks.append(crack)


func is_on() -> bool:
	return step != Step.OFF


# ---- the host --------------------------------------------------------------------------------------------------------

func pass_by() -> void:
	_put(PASSES_FROM, PASSES_TO - PASSES_FROM)
	_apply_step.rpc(Step.PASSES)


func stop() -> void:
	if is_inside_tree() and multiplayer.is_server() and step != Step.OFF:
		_apply_step.rpc(Step.OFF)


## Host: he stands there. Nobody may see where he was or where he will be.
func _put(at: Vector3, facing: Vector3) -> void:
	farmer.global_position = at
	farmer.rotation.y = atan2(-facing.x, -facing.z)
	farmer.velocity = Vector3.ZERO
	farmer.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if step == Step.OFF:
		return
	_clock += delta
	_place_him()
	if not multiplayer.is_server():
		return
	if step == Step.ROUND and truck.is_hushed and _clock >= WORDS_AFTER:
		truck.is_hushed = false
	if truck.engine == Vehicle.EngineState.RUNNING or farmer.state in [Zorka.State.STUNNED, Zorka.State.FLEE]:
		stop()
	elif step == Step.PASSES and _clock >= PASSES_FOR:
		_apply_step.rpc(Step.WAITS)
	elif step == Step.WAITS and _clock >= WAITS_FOR or step == Step.ROUND and _clock >= _round_for():
		stop()


# ---- every peer --------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_step(to: Step) -> void:
	show_step(to)


func show_step(to: Step) -> void:
	if to < Step.OFF or to > Step.ROUND:
		return
	step = to
	_clock = 0.0
	if step == Step.OFF:
		farmer.stand.give_back(self)
		_looks_at = Vector3.INF
		truck.is_hushed = false
	else:
		farmer.stand.take(self, wish)
		_place_him()
	set_process(step == Step.PASSES)
	for crack: MeshInstance3D in _cracks:
		crack.visible = step == Step.PASSES
	if step == Step.PALM:
		_slap()


func look_at_them(at: Vector3) -> void:
	_looks_at = at


## On this machine alone: so far (metres) his whole body is nearer to these eyes than he stands.
func lean_in(metres: float, to: Vector3) -> void:
	var way: Vector3 = (to - farmer.to_global(farmer.rig().face())) * Vector3(1.0, 0.0, 1.0)
	farmer.rig().stand_aside(farmer.global_basis.inverse() * way.normalized() * metres if metres > 0.0 else Vector3.ZERO)


## In one frame he is there: his palm is on the glass, his lantern still low.
func _slap() -> void:
	farmer.pose.bow = BOWS
	farmer.pose.reach = 1.0
	farmer.pose.dark = LOW_LIGHT
	if multiplayer.is_server():
		_put(truck.to_global(AT_WINDOW), truck.to_global(PALM_ON) - truck.to_global(AT_WINDOW))
	if _print == null:
		_print = WetPalm.on(truck, _on_the_glass())
		(_print.material_override as ShaderMaterial).set_shader_parameter(&"colour", Color(0.62, 0.58, 0.5))
		(_print.material_override as ShaderMaterial).set_shader_parameter(&"strength", 0.5)


## The fingers up and a little towards the middle.
static func _on_the_glass() -> Transform3D:
	var up: Vector3 = Vector3(0.25, 0.899, 0.437).normalized()
	var across: Vector3 = GLASS_OUT.cross(-up).normalized()
	return Transform3D(Basis(across, GLASS_OUT, across.cross(GLASS_OUT)), PALM_ON).scaled_local(Vector3.ONE * 1.1)


func _round_for() -> float:
	var way: float = 0.0
	for index: int in WAY_ROUND.size() - 1:
		way += WAY_ROUND[index].distance_to(WAY_ROUND[index + 1])
	return way / ROUND_PACE + 1.2


func _place_him() -> void:
	match step:
		Step.PASSES:
			farmer.stand.seat = PASSES_FROM.lerp(PASSES_TO, clampf(_clock / PASSES_FOR, 0.0, 1.0))
			farmer.stand.faces = PASSES_TO - PASSES_FROM
		Step.WAITS:
			farmer.stand.seat = PASSES_TO
			farmer.stand.faces = Vector3.LEFT
		Step.PALM, Step.FACE:
			farmer.stand.seat = truck.to_global(AT_WINDOW)
			farmer.stand.faces = truck.to_global(PALM_ON) - farmer.stand.seat
		Step.ROUND:
			var before: Vector3 = farmer.stand.seat
			farmer.stand.seat = truck.to_global(_along(_clock * ROUND_PACE))
			if before.distance_to(farmer.stand.seat) > 0.001:
				farmer.stand.faces = farmer.stand.seat - before


static func _along(so_far: float) -> Vector3:
	for index: int in WAY_ROUND.size() - 1:
		var piece: float = WAY_ROUND[index].distance_to(WAY_ROUND[index + 1])
		if so_far <= piece:
			return WAY_ROUND[index].lerp(WAY_ROUND[index + 1], so_far / piece)
		so_far -= piece
	return WAY_ROUND[-1]


## `FarmerStand`.
func wish(pose: FarmerPose) -> void:
	pose.wants_dark = 1.0 if step == Step.WAITS else (LOW_LIGHT if step == Step.PALM else 0.0)
	pose.wants_light = 0.5 if step in [Step.FACE, Step.ROUND] else 0.0
	match step:
		Step.PALM:
			pose.wants_bow = BOWS
		Step.FACE:
			pose.wants_bow = lerpf(BOWS, BOWS_LOW, smoothstep(0.0, 1.0, _clock / COMES_DOWN))
		Step.ROUND:
			pose.wants_bow = BOWS_ROUND
	if step == Step.PALM or step == Step.FACE:
		pose.wants_reach = 1.0
		pose.one_hand = true
		pose.reach_to = truck.to_global(PALM_ON + GLASS_OUT * 0.05)
	if _looks_at.is_finite() and step >= Step.PALM:
		pose.look_at = _looks_at


## The light of his lantern in the cracks, where he is outside.
func _process(_delta: float) -> void:
	var at: float = farmer.global_position.z
	var burns: float = 0.9 + 0.1 * sin(_clock * 23.0)
	for crack: MeshInstance3D in _cracks:
		var near: float = clampf(1.0 - absf(crack.position.z - at) / SHINES_WITHIN, 0.0, 1.0)
		(crack.material_override as StandardMaterial3D).albedo_color.a = near * near * burns
