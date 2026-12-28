class_name LampShadows
extends Node
## Which lamps throw shadows. Light is cheap, shadows are not: only the lamps nearest to the eye get them, as many as the
## graphics setting pays for (Settings.lamp_shadows), and those of the story first (the farmer's lantern, the lamp over the
## cow). On the low setting it is one, and never a street lamp. One in each level, local to every peer.

const NEAR: float = 26.0
## A bulb lights a room: past its reach and this much more (metres), or from another room, its shadows are not seen.
const BULB_NEAR: float = 4.0
const LOOK_EVERY: float = 0.25
## A lamp takes the place of another only when it is this much nearer: nobody standing between two sees them change.
const CLEARLY_NEARER: float = 2.0
## Under a cube of shadows a near lamp must not lie on its own wire.
const BIAS: float = 0.08
const NORMAL_BIAS: float = 1.2

var casting: Array[Light3D] = []

var _clock: float = 0.0
var _rooms: RoomLight


static func create(level: Node3D) -> LampShadows:
	var made: LampShadows = LampShadows.new()
	made.name = "LampShadows"
	level.add_child(made)
	return made


func _ready() -> void:
	Settings.applied.connect(func() -> void: _clock = 0.0)


func _process(delta: float) -> void:
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = LOOK_EVERY
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		choose(camera.global_position, Settings.lamp_shadows())


## Gives the shadows to `most` lamps near this point and takes them from the others.
func choose(eye: Vector3, most: int) -> void:
	var far: Dictionary[Light3D, float] = {}
	_rooms = RoomLight.current
	for node: Node in get_tree().get_nodes_in_group(LampTable.CASTS):
		_weigh(node as Light3D, eye, 0.0, far)
	for node: Node in get_tree().get_nodes_in_group(LampTable.CASTS_FIRST):
		_weigh(node as Light3D, eye, -1000.0, far)
	var wanted: Array[Light3D] = far.keys()
	wanted.sort_custom(func(one: Light3D, other: Light3D) -> bool: return far[one] < far[other])
	wanted = wanted.slice(0, most)
	for lamp: Light3D in casting:
		if is_instance_valid(lamp) and not wanted.has(lamp):
			lamp.shadow_enabled = false
	for lamp: Light3D in wanted:
		if not lamp.shadow_enabled:
			lamp.shadow_bias = BIAS
			lamp.shadow_normal_bias = NORMAL_BIAS
			lamp.shadow_caster_mask &= ~LampTable.SHADE_LAYER
			lamp.shadow_enabled = true
	casting = wanted


func _weigh(lamp: Light3D, eye: Vector3, ahead: float, far: Dictionary[Light3D, float]) -> void:
	if lamp == null or not lamp.is_visible_in_tree() or lamp.light_energy <= 0.0 or lamp.has_meta(&"lit_energy") and not lamp.visible:
		return
	var way: float = lamp.global_position.distance_to(eye)
	var bulb: OmniLight3D = lamp as OmniLight3D
	if bulb == null and ahead >= 0.0 and not Settings.street_lamp_shadows():
		return
	if bulb != null and ahead >= 0.0:
		if way > bulb.omni_range + BULB_NEAR or (_rooms != null and _rooms.number_at(eye) != _rooms.number_at(lamp.global_position)):
			return
	if way <= NEAR:
		far[lamp] = way + ahead - (CLEARLY_NEARER if casting.has(lamp) else 0.0)
