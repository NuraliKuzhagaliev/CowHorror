class_name WindowLocusts
extends Node3D
## The locusts at the shop of the station, long before the swarm: three sit on the glass when they come, thirty when they
## have paid, and when they leave a cloud of them turns round the lamp over the pumps. So the swarm has not fallen from the
## sky. Two meshes and two shaders, no shadows. The host says how far it has come; every peer shows it. What the cashier
## does to the lamps goes before them: where he stands at the glass none sits, and when the lamp dies they are gone.

enum Stage { NONE, FEW, MANY, CLOUD }

const SITS: Shader = preload("res://assets/shaders/locust_sits.gdshader")
const TURNS: Shader = preload("res://assets/shaders/locust_cloud.gdshader")
const FEW: int = 3
const MANY: int = 30
const CLOUD: int = 44
## The two panes from outside: from corner to corner along the ground (model coordinates), and the heights they sit at.
const PANES: Array[Array] = [
	[Vector3(1570.55, 0.0, -98.565), Vector3(1575.9, 0.0, -97.765)], [Vector3(1577.45, 0.0, -97.535), Vector3(1582.8, 0.0, -96.735)],
]
const LOW: float = 10.2
const HIGH: float = 11.68
## Off the glass (metres), and where the first three sit: beside the door, at the height of the eyes.
const OFF: float = 0.012
const FIRST: Array[Vector3] = [Vector3(0.0, 0.955, 10.9), Vector3(1.0, 0.045, 10.72), Vector3(0.0, 0.89, 11.2)]
## He stands behind this part of the left pane (CashierScare.AT_THE_GLASS, metres to each side): they keep away from there.
const KEEPS_OFF: float = 0.75
const BIG: float = 2.7
## So quickly they come (a second).
const COME: Array[float] = [3.0, 3.0, 2.2, 2.2]
## The light is out: so many a second fly off.
const LEAVE_AT_ONCE: float = 22.0
const LAMP: String = "light_u_azs_02_canopy"
const LAMP_BELOW: float = 0.15
## The cloud gathers and scatters in so long (seconds).
const GATHERS: float = 9.0
const SCATTERS: float = 1.6
const SEEN_FROM: float = 60.0
## One of them stirs against the glass now and then; one that lands is heard as well (seconds, dB, metres).
const STIRS: Vector2 = Vector2(3.0, 8.0)
const TICK_DB: float = -9.0
const TICK_REACH: float = 12.0
const PASS_DB: float = -8.0

var stage: Stage = Stage.NONE
## Every peer: how many sit there by now, and how much of the cloud there is (0 to 1).
var sitting: float = 0.0
var cloud: float = 0.0

var _glass: MultiMeshInstance3D
var _round: MultiMeshInstance3D
var _sits: ShaderMaterial
var _turns: ShaderMaterial
var _lamp: Light3D
var _places: PackedVector3Array = []
var _stir_in: float = 2.0
var _was_lit: bool = false


static func create(station: Node3D) -> WindowLocusts:
	var made: WindowLocusts = WindowLocusts.new()
	# Named before it is added: it has RPCs.
	made.name = "WindowLocusts"
	station.add_child(made)
	return made


func _ready() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 1217
	_sits = ShaderMaterial.new()
	_sits.shader = SITS
	_glass = _many(MANY, _sits)
	for index: int in MANY:
		var place: Transform3D = _place(index, dice)
		_places.append(place.origin)
		_glass.multimesh.set_instance_transform(index, place)
		_glass.multimesh.set_instance_custom_data(index, Color(dice.randf(), dice.randf(), dice.randf(), float(index)))
	_glass.custom_aabb = AABB(Vector3(1569.0, 9.6, -100.0), Vector3(15.5, 3.4, 5.5))
	var anchor: Node = get_parent().find_child(LAMP, true, false)
	_lamp = anchor.get_node_or_null(^"Light") as Light3D if anchor != null else null
	_turns = ShaderMaterial.new()
	_turns.shader = TURNS
	_round = _many(CLOUD, _turns)
	for index: int in CLOUD:
		_round.multimesh.set_instance_transform(index, Transform3D.IDENTITY)
		_round.multimesh.set_instance_custom_data(index, Color(dice.randf(), dice.randf(), dice.randf(), float(index) / CLOUD))
	_round.custom_aabb = AABB(Vector3.ONE * -7.0, Vector3.ONE * 14.0)
	if _lamp != null:
		_round.global_position = _lamp.global_position + Vector3.DOWN * LAMP_BELOW
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server():
			_apply.rpc_id(peer, stage, true))
	_show_them()


func _many(count: int, paint: ShaderMaterial) -> MultiMeshInstance3D:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = LocustMesh.mesh()
	many.instance_count = count
	var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = paint
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.visibility_range_end = SEEN_FROM
	add_child(shown)
	return shown


## Where the n-th of them sits: its belly to the glass, its head mostly up.
static func _place(index: int, dice: RandomNumberGenerator) -> Transform3D:
	var pane: Array = PANES[0]
	var along: float = 0.0
	var height: float = 0.0
	if index < FEW:
		pane = PANES[int(FIRST[index].x)]
		along = FIRST[index].y
		height = FIRST[index].z
	else:
		for attempt: int in 12:
			var side: int = dice.randi() % 2
			pane = PANES[side]
			along = dice.randf()
			# More of them up where the light is.
			height = lerpf(LOW, HIGH, sqrt(dice.randf()))
			var at: Vector3 = (pane[0] as Vector3).lerp(pane[1] as Vector3, along)
			if side == 1 or absf(at.x - CashierScare.AT_THE_GLASS.x) > KEEPS_OFF:
				break
	var from: Vector3 = pane[0]
	var way: Vector3 = ((pane[1] as Vector3) - from).normalized()
	var out: Vector3 = way.cross(Vector3.UP)
	if out.z < 0.0:
		out = -out
	var where: Vector3 = from.lerp(pane[1] as Vector3, along) + Vector3.UP * height + out * OFF
	var ahead: Vector3 = Vector3.UP.rotated(out, dice.randf_range(-1.3, 1.3))
	# The mesh looks along -Z with its back to +Y.
	return Transform3D(Basis(out.cross(-ahead), out, -ahead) * Basis.from_scale(Vector3.ONE * BIG), where)


# ---- the host ------------------------------------------------------------------------------------------------------

## How far it is in each part of the evening at the station (RiversideStory.Phase).
static func stage_at(phase: int) -> Stage:
	if phase >= RiversideStory.Phase.LEAVE:
		return Stage.CLOUD
	if phase >= RiversideStory.Phase.PAID:
		return Stage.MANY
	return Stage.FEW if phase >= RiversideStory.Phase.SHOPPING else Stage.NONE


## Host: it has come so far. It never goes back.
func reach(next: Stage) -> void:
	if multiplayer.is_server() and next > stage:
		_apply.rpc(next, false)


# ---- every peer ----------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply(next: int, at_once: bool) -> void:
	stage = clampi(next, 0, Stage.size() - 1) as Stage
	if at_once:
		sitting = _wanted()
		cloud = 1.0 if stage == Stage.CLOUD else 0.0
	_show_them()


func _wanted() -> float:
	return [0.0, float(FEW), float(MANY), float(MANY) if _is_lit() else 0.0][stage]


## The lamp over the pumps burns.
func _is_lit() -> bool:
	return _lamp == null or _lamp.is_visible_in_tree() and _lamp.light_energy > 0.05


func _process(delta: float) -> void:
	if stage == Stage.NONE or not is_visible_in_tree():
		return
	var before: int = int(sitting)
	var wanted: float = _wanted()
	sitting = move_toward(sitting, wanted, (COME[stage] if wanted >= sitting else LEAVE_AT_ONCE) * delta)
	if int(sitting) > before:
		_tick(before)
	var burns: bool = _is_lit()
	var gathers: bool = stage == Stage.CLOUD and burns
	if _was_lit and not burns and cloud > 0.4:
		# The lamp is dead: they go over their heads into the dark, the way the road goes.
		AiSfx.play_at(self, "locust_pass", _round.global_position, PASS_DB, SEEN_FROM)
	_was_lit = burns
	cloud = move_toward(cloud, 1.0 if gathers else 0.0, delta / (GATHERS if gathers else SCATTERS))
	_stir_in -= delta
	if _stir_in <= 0.0 and sitting >= 1.0:
		_stir_in = randf_range(STIRS.x, STIRS.y) * (1.0 if stage == Stage.FEW else 0.5)
		_tick(randi() % int(sitting))
	_turns.set_shader_parameter(&"scatters", stage == Stage.CLOUD and not burns)
	_show_them()


func _show_them() -> void:
	_glass.visible = sitting > 0.0
	_round.visible = cloud > 0.0
	_sits.set_shader_parameter(&"sitting", sitting)
	_turns.set_shader_parameter(&"there", cloud)


func _tick(index: int) -> void:
	WorldSfx.play_at(self, "ai:moth_tick", to_global(_places[clampi(index, 0, MANY - 1)]), TICK_DB, 1.0, TICK_REACH)
