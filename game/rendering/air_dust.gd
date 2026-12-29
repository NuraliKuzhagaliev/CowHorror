class_name AirDust
extends MultiMeshInstance3D
## The dust in the air of a level: it is there only where a light is. Swing the beam aside and the specks are gone, swing it
## back and others hang there. Nothing of it moves on the CPU: the shader hangs the specks round the eye, and this node only
## tells it which lights are near and how dusty the place is. One in each level, local to every peer.
## It also lets dust fall from a ceiling (`fall`) where somebody heavy has stepped above (HisLight).

const GROUP: StringName = &"air_dust"
const SHADER: Shader = preload("res://assets/shaders/air_dust.gdshader")
const LIGHTS: int = 6
## Specks that hang in the air, on the low preset and on the others.
const FEW: int = 90
const MANY: int = 220
const FALLS: int = 6
const EACH_FALL: int = 44
const FALL_SECONDS: float = 2.6
## Torches this near the eye are asked, and the bulbs of the level this near.
const TORCH_REACH: float = 14.0
const BULB_REACH: float = 9.0
const BULBS: int = 2
## How often the nearest bulbs are looked for (seconds).
const LOOK_EVERY: float = 0.3
const OPEN_AIR: float = 0.12
const STRENGTH: float = 0.5
## How fast the air gets as dusty as the next room.
const CHANGE: float = 1.6

## How dusty the open air of this level is; a level may raise it.
var open_air: float = OPEN_AIR
var _look: ShaderMaterial
var _at: PackedVector4Array = []
var _to: PackedVector4Array = []
var _colour: PackedVector4Array = []
var _falls: PackedVector4Array = []
var _power: PackedFloat32Array = []
var _next_fall: int = 0
var _lamps: Array[Light3D] = []
var _near_lamps: Array[Light3D] = []
var _look_clock: float = 0.0
var _is_free: Dictionary[Light3D, bool] = {}
var _dustiness: float = OPEN_AIR
var _clock: float = 0.0


static func create(level: Node3D) -> AirDust:
	var dust: AirDust = AirDust.new()
	dust.name = "AirDust"
	level.add_child(dust)
	return dust


## The dust of the level `node` is in, or null.
static func of(node: Node) -> AirDust:
	return node.get_tree().get_first_node_in_group(GROUP) as AirDust if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	_look = ShaderMaterial.new()
	_look.shader = SHADER
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	_at.resize(LIGHTS)
	_to.resize(LIGHTS)
	_colour.resize(LIGHTS)
	_falls.resize(FALLS)
	_power.resize(FALLS)
	for index: int in FALLS:
		_falls[index] = Vector4(0.0, 0.0, 0.0, -1.0)
	_follow_quality()
	Settings.applied.connect(_follow_quality)
	_find_lamps.call_deferred()


func _follow_quality() -> void:
	var hanging: int = specks()
	if multimesh != null and multimesh.instance_count == hanging + FALLS * EACH_FALL:
		return
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	many.mesh = quad
	many.instance_count = hanging + FALLS * EACH_FALL
	multimesh = many
	_look.set_shader_parameter(&"hanging", hanging)
	_look.set_shader_parameter(&"each_fall", EACH_FALL)


static func specks() -> int:
	return FEW if Settings.quality == Settings.Quality.LOW else MANY


## Dust falls from this point of a ceiling (world). The oldest fall gives its place to the seventh.
func fall(from: Vector3, power: float) -> void:
	_falls[_next_fall] = Vector4(from.x, from.y, from.z, 0.0)
	_power[_next_fall] = power
	_next_fall = (_next_fall + 1) % FALLS


func falling() -> int:
	var count: int = 0
	for one: Vector4 in _falls:
		if one.w >= 0.0:
			count += 1
	return count


## The lamps of the maps, lit or not: which of them shines is asked when one is near.
func _find_lamps() -> void:
	_lamps.clear()
	if not is_inside_tree():
		return
	for node: Node in get_parent().find_children("Light", "Light3D", true, false):
		_lamps.append(node as Light3D)


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	visible = camera != null
	if camera == null:
		return
	var eye: Vector3 = camera.global_position
	_clock = fmod(_clock + delta, 3600.0)
	_look_clock -= delta
	if _look_clock <= 0.0:
		_look_clock = LOOK_EVERY
		_is_free.clear()
		_near_lamps = nearest_lamps(eye)
	var room: float = RoomLight.current.dust_at(eye) if RoomLight.current != null else -1.0
	_dustiness = move_toward(_dustiness, room if room >= 0.0 else open_air, CHANGE * delta)
	for index: int in FALLS:
		if _falls[index].w >= 0.0:
			_falls[index].w += delta
			if _falls[index].w > FALL_SECONDS:
				_falls[index].w = -1.0
	gather(eye)
	_look.set_shader_parameter(&"beam_at", _at)
	_look.set_shader_parameter(&"beam_to", _to)
	_look.set_shader_parameter(&"beam_colour", _colour)
	_look.set_shader_parameter(&"falls", _falls)
	_look.set_shader_parameter(&"fall_power", _power)
	_look.set_shader_parameter(&"dustiness", _dustiness)
	_look.set_shader_parameter(&"clock", _clock)


## Fills the list of lights for the shader; returns how many there are.
func gather(eye: Vector3) -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group(RoomLight.CARRIED):
		var light: Light3D = node as Light3D
		if count >= LIGHTS - BULBS or light == null or not light.is_visible_in_tree():
			continue
		if light.global_position.distance_to(eye) <= TORCH_REACH and _comes_through(light, eye):
			var torch: SpotLight3D = light as SpotLight3D
			_put(count, light, cos(deg_to_rad(torch.spot_angle * TorchBeam.EDGE)) if torch != null else -1.0)
			count += 1
	for lamp: Light3D in _near_lamps:
		if count < LIGHTS and is_instance_valid(lamp) and lamp.is_visible_in_tree() and lamp.light_energy > 0.02:
			var spot: SpotLight3D = lamp as SpotLight3D
			_put(count, lamp, cos(deg_to_rad(spot.spot_angle)) if spot != null else -1.0)
			count += 1
	for index: int in range(count, LIGHTS):
		_at[index] = Vector4.ZERO
	return count


func _put(index: int, light: Light3D, edge: float) -> void:
	var place: Transform3D = light.get_global_transform_interpolated()
	var way: Vector3 = -place.basis.z.normalized()
	_at[index] = Vector4(place.origin.x, place.origin.y, place.origin.z, light.light_energy * STRENGTH)
	_to[index] = Vector4(way.x, way.y, way.z, edge)
	var colour: Color = light.light_color.srgb_to_linear()
	_colour[index] = Vector4(colour.r, colour.g, colour.b, 1.0)


## Dust behind a wall is not lit by what is before it: there must be a free way between the light and the eye. Looked at
## now and then; one's own light is always there.
func _comes_through(light: Light3D, eye: Vector3) -> bool:
	if light.is_multiplayer_authority() and (light is Flashlight or light is PocketLight):
		return true
	if _look_clock == LOOK_EVERY or not _is_free.has(light):
		_is_free[light] = is_free_way(light.global_position, eye)
	return _is_free[light]


func is_free_way(from: Vector3, eye: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, from.move_toward(eye, 0.4), 1)).is_empty()


## The two nearest lamps within reach.
func nearest_lamps(eye: Vector3) -> Array[Light3D]:
	var near: Array[Light3D] = []
	var best: Array[float] = []
	for lamp: Light3D in _lamps:
		if not is_instance_valid(lamp) or not lamp.is_inside_tree():
			continue
		var far: float = lamp.global_position.distance_to(eye)
		if far > BULB_REACH + (lamp as SpotLight3D).spot_range * 0.5 if lamp is SpotLight3D else far > BULB_REACH:
			continue
		if not lamp.is_visible_in_tree() or not is_free_way(lamp.global_position, eye):
			continue
		var place: int = 0
		while place < best.size() and best[place] < far:
			place += 1
		if place < BULBS:
			best.insert(place, far)
			near.insert(place, lamp)
	return near.slice(0, BULBS)
