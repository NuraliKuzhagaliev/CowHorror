class_name DreamFrightDoor
extends DreamFright
## In the flat: the door they have just come in by opens again behind them. There is no corridor there: there is this room, and
## they themselves with their back to it, and he who stands behind them. He turns his head. The door slams.

## So far into the room they are to be (metres from the door), and so far aside.
const INSIDE: Vector2 = Vector2(2.0, 4.7)
const ASIDE: float = 2.6
const OPENS: float = 0.9
const LOOKED: float = 1.5
const TURNS_IN: float = 0.3
const SLAMS: float = 0.75
const WAITS: float = 7.0
const STRIKES: float = 1.0
const GIVES_UP: float = 5.0
const HOLDS: float = 0.6
## The other room is seen from so far behind the one who stands there.
const BEHIND: float = 1.6
const DEEPEST: float = 6.45
const HE_STANDS: float = 0.95
## The hole in the wall is seen by the sleeper's camera only.
const HOLE: int = 1 << 17
const WIDTH: float = 1.02
const HEIGHT: float = 2.12

var _door: DreamDoor
## From the sleeper's eyes to those of the second camera.
var _shift: Vector3 = Vector3.ZERO
var _looked: float = 0.0
var _slammed_at: float = -1.0
var _view: SubViewport
var _camera: Camera3D
var _air: Environment
var _hole: MeshInstance3D
## A little light on the two in there.
var _glow: OmniLight3D
var _self: DreamFigure
var _one: DreamCreature
var _skull: DreamCreature
var _lunge: DreamLunge


func prepare() -> void:
	_self = hide_away(DreamFigure.friend(own)) as DreamFigure
	_self.show_on(DOUBLES)
	_self.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_one = hide_away(DreamCreature.new()) as DreamCreature
	_one.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for mesh: Node in _one.find_children("*", "VisualInstance3D", true, false):
		(mesh as VisualInstance3D).layers = DOUBLES
	_skull = hide_away(DreamCreature.new()) as DreamCreature
	_lunge = DreamLunge.create(world, _skull, DreamLunge.CREATURE)
	add_child(_lunge)
	_air = world.walker.camera.environment.duplicate() as Environment
	# The picture goes through the curve of the sleeper's own camera once more.
	_air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_view = SubViewport.new()
	_view.size = _size()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_camera = Camera3D.new()
	_camera.cull_mask = DreamBuilder.LAYER | DOUBLES
	_camera.environment = _air
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(_camera)
	_glow = OmniLight3D.new()
	_glow.light_color = DreamHouse.WARM
	_glow.light_energy = 0.55
	_glow.omni_range = 5.0
	_glow.light_cull_mask = DOUBLES
	_glow.layers = DOUBLES
	_glow.visible = false
	add_child(_glow)
	add_child(_view)
	_hole = MeshInstance3D.new()
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(WIDTH, HEIGHT)
	card.center_offset = Vector3(0.0, HEIGHT / 2.0, 0.0)
	_hole.mesh = card
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = preload("res://game/farmstead/dreams/dream_portal.gdshader")
	look.set_shader_parameter(&"view", _view.get_texture())
	_hole.material_override = look
	_hole.layers = HOLE
	_hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hole.visible = false
	add_child(_hole)
	# After the sleeper's own eyes.
	process_priority = 10


## As the sleeper's own picture, but no larger than a small one: it is seen through a door.
func _size() -> Vector2i:
	var whole: Vector2 = world.walker.camera.get_viewport().get_visible_rect().size
	return Vector2i(whole * minf(1.0, 640.0 / maxf(whole.x, 1.0))).max(Vector2i(64, 36))


func may_begin() -> bool:
	_door = (way as DreamWayHouse).door_behind()
	if _door == null:
		return false
	var off: Vector3 = _door.side_of(world, world.walker.position)
	if off.z < INSIDE.x or off.z > INSIDE.y or absf(off.x) > ASIDE:
		return false
	# What is seen through the door lies aside of it by so much: it must be this room still.
	var key: Vector3i = _door.key
	var room: Rect2 = DreamHouse.room_area(key.x, key.y, key.z).grow(-0.9)
	var seen: float = _door_at().x + _shift_from(off).x
	if (world.scenery as DreamHouse).is_yard(key.x, key.y, key.z) or seen < room.position.x or seen > room.end.x:
		return false
	return facing(_door_at()) < 0.1 and world.is_clear(eyes(), _door_at() + Vector3.UP * 1.5 + _into() * 0.3)


## So that they see themselves in the middle of the doorway: away from it, in the line of their eyes.
func _shift_from(off: Vector3) -> Vector3:
	return DreamWay.flat(world.walker.position - _door_at()) * (minf(off.z + BEHIND, DEEPEST) / off.z)


func _door_at() -> Vector3:
	return world.to_local(_door.global_position)


## From the corridor into the room.
func _into() -> Vector3:
	return _door.global_basis.z.normalized()


func begin() -> void:
	_looked = 0.0
	_slammed_at = -1.0
	if _door.is_open:
		_door.shut(world, false)
	ears.silence(OPENS + 2.0)


func _open() -> void:
	_shift = _shift_from(_door.side_of(world, world.walker.position))
	_view.size = _size()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_hole.global_transform = Transform3D(_door.global_basis.orthonormalized(), _door.global_position - _into() * 0.07)
	_hole.visible = true
	_glow.position = _behind_them() + _shift.normalized() * 1.2 + Vector3.UP * 2.2
	_glow.visible = true
	world.walker.camera.cull_mask |= HOLE
	_light_the_doubles(true)
	show_at(_self, feet(), world.walker.forward())
	show_at(_one, _behind_them(), -_shift)
	_look_through()
	_door.gape(world)


## Between them and whoever looks, a little aside.
func _behind_them() -> Vector3:
	var back: Vector3 = _shift.normalized()
	return feet() + back * HE_STANDS + Vector3(back.z, 0.0, -back.x) * 0.3


## All that burns in the dream falls on them too.
func _light_the_doubles(is_on: bool) -> void:
	for lamp: OmniLight3D in world.scenery.lamps:
		if is_instance_valid(lamp):
			lamp.light_cull_mask = DreamBuilder.LAYER | (DOUBLES if is_on else 0)


func _process(_delta: float) -> void:
	if _hole != null and _hole.visible:
		_look_through()


## The second camera stands as much deeper in the room as the other room lies behind the door; what is nearer to it than the
## doorway is not seen, or the wall would be.
func _look_through() -> void:
	var seen_by: Camera3D = world.walker.camera
	_camera.global_transform = seen_by.global_transform.translated(_shift)
	_camera.fov = seen_by.fov
	_camera.keep_aspect = seen_by.keep_aspect
	_air.ambient_light_color = seen_by.environment.ambient_light_color
	_air.ambient_light_energy = seen_by.environment.ambient_light_energy
	var ahead: float = 0.05
	for corner: Vector2 in [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(-0.5, 1.0), Vector2(0.5, 1.0)]:
		var at: Vector3 = _hole.to_global(Vector3(corner.x * WIDTH, corner.y * HEIGHT, 0.0))
		ahead = maxf(ahead, (at - seen_by.global_position).dot(-seen_by.global_basis.z))
	_camera.near = ahead
	_self.position = feet()
	_self.rotation.y = world.walker.rotation.y
	_self.pace(DreamWay.flat(world.walker.velocity).length())
	var turned: float = smoothstep(LOOKED, LOOKED + TURNS_IN, _looked)
	_one.position = _behind_them()
	# At first he looks at the one before him, then out of the door.
	_one.rotation.y = atan2(_shift.x, _shift.z) + PI * turned
	_one.jaw = turned


func advance(delta: float) -> bool:
	if has_struck:
		return not _lunge.is_there()
	if _slammed_at >= 0.0:
		if clock > _slammed_at + STRIKES and DreamLunge.has_room(world):
			strike(_lunge, Vector3.INF, HOLDS, 1.7, Hit.BEAST)
		return clock > _slammed_at + GIVES_UP and not has_struck
	if not is_instance_valid(_door):
		return true
	if not _hole.visible:
		if clock >= OPENS:
			_open()
		return false
	var is_seen: bool = facing(_door_at()) > 0.8 and clock > OPENS + 0.6
	# Once he turns, the rest goes by itself.
	_looked += delta if is_seen or _looked >= LOOKED else 0.0
	if _looked >= LOOKED + SLAMS or (clock > OPENS + WAITS and _looked < LOOKED):
		_slam()
	return false


func _slam() -> void:
	_door.shut_again(world)
	_slammed_at = clock
	# Not seen at all: the bang was all there was.
	if _looked < LOOKED:
		_slammed_at = clock - GIVES_UP
	get_tree().create_timer(0.1, false).timeout.connect(_close)
	ears.silence(GIVES_UP)


func _close() -> void:
	if not _hole.visible:
		return
	_hole.visible = false
	_glow.visible = false
	world.walker.camera.cull_mask &= ~HOLE
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_light_the_doubles(false)
	put_away(_self)
	put_away(_one)


func leave() -> void:
	if _hole.visible and is_instance_valid(_door):
		_door.shut_again(world)
	_close()
	_lunge.stop()
