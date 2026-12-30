class_name ItemGlint
extends MeshInstance3D
## Something lost that lies on the ground catches the light of a torch: now and then a small cold spark, from as far as nine
## metres. Without a light on it there is nothing. What hangs in the light of a lamp glints faintly by itself (`lamplight`).
## Pure looks: each peer reckons its own, from the torches it sees.

const SHADER: Shader = preload("res://game/items/item_glint.gdshader")
## The beam finds it from so far (at the second it is still bright), at so much of the beam's width.
const FAR: float = 9.6
const BRIGHT_WITHIN: float = 7.5
const IN_THE_BEAM: float = 0.8
## The lamp of the phone reaches less far.
const PHONE_FAR: float = 4.5
## A flare lasts so long; the next one comes so long after it began, never the same.
const FLARE_SECONDS: float = 0.42
const EVERY: Vector2 = Vector2(1.5, 2.6)
const LOOK_EVERY: float = 0.1
## Over the thing.
const ABOVE: float = 0.05
const WORLD: int = 1
## Bodies that are solid to walk into but let the light through: the bars of a cage. So many of them behind one another.
const BARS: StringName = &"lets_light_through"
const BARS_DEEP: int = 3

## Whether it may flare at all: it lies there and is somebody's loss.
var is_wanted: bool = false
## (at: Vector3) -> how well a lamp of the place lights it, 0 to 1; not set: only torches do.
var lamplight: Callable

var _item: WorldItem
var _paint: ShaderMaterial
## How well the light falls on it now, 0 to 1.
var _lit: float = 0.0
var _look_in: float = 0.0
var _clock: float = 0.0
var _next: float = 0.0


static func on(item: WorldItem, colour: Color) -> ItemGlint:
	var glint: ItemGlint = ItemGlint.new()
	glint.name = "Glint"
	glint._item = item
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	glint.mesh = quad
	glint._paint = ShaderMaterial.new()
	glint._paint.shader = SHADER
	glint._paint.set_shader_parameter(&"colour", colour)
	glint.material_override = glint._paint
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader puts it somewhere else on the screen than its mesh is.
	glint.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)
	glint.top_level = true
	glint.visible = false
	item.add_child(glint)
	return glint


func _process(delta: float) -> void:
	if not is_wanted:
		visible = false
		_lit = 0.0
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_look()
	_clock += delta
	if _clock >= _next:
		if _lit <= 0.0:
			# Ready: the moment a beam finds it, it flares.
			visible = false
			return
		_clock = 0.0
		_next = randf_range(EVERY.x, EVERY.y)
	var share: float = _clock / FLARE_SECONDS
	visible = share < 1.0 and _lit > 0.0
	if visible:
		_paint.set_shader_parameter(&"flare", sin(share * PI) * _lit)


func _look() -> void:
	global_position = top_of(_item)
	_lit = light_on(get_tree(), global_position)
	if lamplight.is_valid():
		_lit = maxf(_lit, lamplight.call(global_position))


## The highest point over the middle of a thing, however it lies.
static func top_of(item: WorldItem) -> Vector3:
	var half: Vector3 = item.data.size / 2.0
	var turned: Basis = item.global_basis
	var high: float = absf(turned.x.y) * half.x + absf(turned.y.y) * half.y + absf(turned.z.y) * half.z
	return item.global_position + Vector3.UP * (high + ABOVE)


## How well this point is lit by what the players hold, 0 to 1.
static func light_on(tree: SceneTree, at: Vector3) -> float:
	var best: float = 0.0
	for player: Player in Graybox.players(tree):
		var torch: Flashlight = player.flashlight
		if torch != null and torch.visible and _is_in_the_beam(torch, at):
			best = maxf(best, _share(torch, at, FAR))
		var phone: PocketLight = player.pocket_light
		if phone != null and phone.visible:
			best = maxf(best, _share(phone, at, PHONE_FAR))
	return best


static func _is_in_the_beam(torch: SpotLight3D, at: Vector3) -> bool:
	return (-torch.global_basis.z).angle_to(at - torch.global_position) < deg_to_rad(torch.spot_angle * IN_THE_BEAM)


static func _share(light: Light3D, at: Vector3, far: float) -> float:
	var gap: float = light.global_position.distance_to(at)
	if gap >= far:
		return 0.0
	if not reaches(light, at):
		return 0.0
	return 1.0 - 0.45 * smoothstep(far * BRIGHT_WITHIN / FAR, far, gap)


## Nothing but bars stands between a light and this point.
static func reaches(light: Light3D, at: Vector3) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(light.global_position, at, WORLD)
	var passed: Array[RID] = []
	for bars: int in BARS_DEEP + 1:
		var hit: Dictionary = light.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			return true
		if not (hit["collider"] as Node).is_in_group(BARS):
			return false
		passed.append(hit["rid"])
		ray.exclude = passed
	return false
