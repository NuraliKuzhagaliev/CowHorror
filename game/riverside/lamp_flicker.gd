class_name LampFlicker
extends Light3D
## A broken street lamp: short ragged flashes and long dark gaps. The lamp shade (surface 1 of
## its mesh, emissive) goes dark with the light, and its buzz (a generated loop, AiSfx) drops out with it.

## The buzz: level while lit (dB), how near it is full and how far it carries (m).
const BUZZ_DB: float = -4.0
const BUZZ_UNIT: float = 2.0
const BUZZ_REACH: float = 16.0
const SILENT_DB: float = -60.0
## The buzz follows the light this fast (dB a second): a 60 ms ramp, so a flash never clicks.
const BUZZ_RAMP_DB: float = 900.0

@export var lamp_mesh: MeshInstance3D
## The share of the time the lamp is lit.
@export_range(0.0, 1.0) var on_chance: float = 0.55

## How much of its light is left (a bulb that hardly glows).
var strength: float = 1.0

var _base: float = 0.0
var _left: float = 0.0
var _shade: StandardMaterial3D
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _buzz: AudioStreamPlayer3D
var _buzz_target: float = BUZZ_DB
## The halo and the cone (MapDress.glow).
var _glows: Array[MeshInstance3D] = []


func _ready() -> void:
	_base = light_energy
	for node: Node in find_children("*", "MeshInstance3D", false, false):
		_glows.append(node as MeshInstance3D)
	_random.randomize()
	_buzz = AudioStreamPlayer3D.new()
	_buzz.name = "Buzz"
	_buzz.stream = AiSfx.loop("lamp_buzz_loop")
	_buzz.bus = Settings.BUS_SFX
	_buzz.unit_size = BUZZ_UNIT
	_buzz.max_distance = BUZZ_REACH
	_buzz.area_mask = 1
	_buzz.autoplay = true
	add_child(_buzz)
	if lamp_mesh != null and lamp_mesh.mesh != null and lamp_mesh.mesh.get_surface_count() > 1:
		var source: StandardMaterial3D = lamp_mesh.get_active_material(1) as StandardMaterial3D
		if source != null:
			_shade = source.duplicate() as StandardMaterial3D
			lamp_mesh.set_surface_override_material(1, _shade)


## Its light when it burns.
func full() -> float:
	return _base * strength


## Somebody else has it from now on (RoadLamps): it burns steadily, or it is dead and its buzz with it.
func hold(lit: bool) -> void:
	set_process(false)
	light_energy = full() if lit else 0.0
	_buzz.volume_db = BUZZ_DB if lit else SILENT_DB
	for glow: MeshInstance3D in _glows:
		glow.visible = true


## It flickers as before.
func let_go() -> void:
	set_process(true)


func _process(delta: float) -> void:
	_buzz.volume_db = move_toward(_buzz.volume_db, _buzz_target, BUZZ_RAMP_DB * delta)
	_left -= delta
	if _left > 0.0:
		return
	var lit: bool = _random.randf() < on_chance
	_left = _random.randf_range(0.03, 0.12) if _random.randf() < 0.7 else _random.randf_range(0.4, 2.0)
	show_lit(lit, _random.randf_range(0.6, 1.0))


## Burning, with this share of its light, or dark: the light, its buzz, its halo and its shade together.
func show_lit(lit: bool, share: float = 1.0) -> void:
	light_energy = full() * share if lit else 0.0
	_buzz_target = BUZZ_DB if lit else SILENT_DB
	for glow: MeshInstance3D in _glows:
		glow.visible = lit
	if _shade != null:
		_shade.emission_energy_multiplier = 1.0 if lit else 0.05
