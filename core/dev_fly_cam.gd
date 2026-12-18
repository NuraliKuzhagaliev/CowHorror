class_name DevFlyCam
extends Node
## Developer mode (F4, development builds only): a free camera that flies through everything, to look over a map.
## Your own body stays where it is and is locked meanwhile. WASD moves along the view, Space/E up, Q/Ctrl down,
## Shift fast, Alt slow, the mouse wheel changes the speed, F switches the fog off and on, B lights everything
## up, T puts your body where the camera is, C copies the position, F4 leaves. The mouse looks while it is captured (Esc frees it, as everywhere).

const TOGGLE_KEY: Key = KEY_F4
const START_SPEED: float = 10.0
const MIN_SPEED: float = 0.5
const MAX_SPEED: float = 400.0
const WHEEL_STEP: float = 1.25
const FAST: float = 4.0
const SLOW: float = 0.2
const PITCH_LIMIT: float = deg_to_rad(89.0)
const MOUSE_RADIANS_PER_PIXEL: float = 0.0025
const FAR_PLANE: float = 4000.0
## How far above the camera the body is put (the body's origin is at its feet).
const TELEPORT_DROP: float = 1.0

var active: bool = false
var speed: float = START_SPEED

var _world: Node
var _camera: Camera3D
var _label: Label
var _layer: CanvasLayer
var _player: Player
var _was_locked: bool = false
var _yaw: float = 0.0
var _fog_was: bool = false
var _ambient_was: Dictionary = {}
var _bright: bool = false
var _pitch: float = 0.0


## `world` is where the 3D scene lives (the viewport root that holds the level and the players).
static func create(world: Node) -> DevFlyCam:
	var fly: DevFlyCam = DevFlyCam.new()
	fly.name = "DevFlyCam"
	fly._world = world
	return fly


## The new position of a camera that moves along its own view: `wish` is x right, y up, z back (a camera looks
## down -Z), each from -1 to 1. Up and down are always the world's, however the camera looks.
static func moved(position: Vector3, basis: Basis, wish: Vector3, metres_per_second: float, delta: float) -> Vector3:
	var along: Vector3 = basis * Vector3(wish.x, 0.0, wish.z)
	var step: Vector3 = along + Vector3.UP * wish.y
	if step.length() > 1.0:
		step = step.normalized()
	return position + step * metres_per_second * delta


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 100
	_layer.visible = false
	add_child(_layer)
	_label = Label.new()
	# Top right: the top left is where the connection line is.
	_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.offset_right = -12.0
	_label.offset_top = 12.0
	_label.add_theme_color_override(&"font_color", Color(0.4, 1.0, 0.5))
	_label.add_theme_color_override(&"font_shadow_color", Color.BLACK)
	_label.add_theme_constant_override(&"shadow_offset_x", 1)
	_label.add_theme_constant_override(&"shadow_offset_y", 1)
	_layer.add_child(_label)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or not OS.is_debug_build():
		return
	if key.keycode == TOGGLE_KEY:
		set_active(not active)
	elif active and key.keycode == KEY_T:
		teleport_body_here()
	elif active and key.keycode == KEY_C:
		DisplayServer.clipboard_set(_position_text())
	elif active and key.keycode == KEY_F:
		var environment: Environment = _environment()
		if environment != null:
			environment.fog_enabled = not environment.fog_enabled
	elif active and key.keycode == KEY_B:
		_set_bright(not _bright)


func _input(event: InputEvent) -> void:
	if not active:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		# The body must not turn with the camera.
		get_viewport().set_input_as_handled()
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_yaw -= motion.screen_relative.x * MOUSE_RADIANS_PER_PIXEL
			_pitch = clampf(_pitch - motion.screen_relative.y * MOUSE_RADIANS_PER_PIXEL, -PITCH_LIMIT, PITCH_LIMIT)
		return
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	if wheel != null and wheel.pressed and (wheel.button_index == MOUSE_BUTTON_WHEEL_UP or wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		get_viewport().set_input_as_handled()
		speed = clampf(speed * (WHEEL_STEP if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / WHEEL_STEP), MIN_SPEED, MAX_SPEED)


func _process(delta: float) -> void:
	if not active:
		return
	if not is_instance_valid(_player):
		set_active(false)
		return
	var wish: Vector3 = Vector3(
		Input.get_axis(&"move_left", &"move_right"),
		(1.0 if Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E) else 0.0)
			- (1.0 if Input.is_physical_key_pressed(KEY_Q) or Input.is_physical_key_pressed(KEY_CTRL) else 0.0),
		Input.get_axis(&"move_forward", &"move_back"))
	var factor: float = 1.0
	if Input.is_physical_key_pressed(KEY_SHIFT):
		factor = FAST
	elif Input.is_physical_key_pressed(KEY_ALT):
		factor = SLOW
	_apply_look()
	_camera.global_position = moved(_camera.global_position, _camera.global_basis, wish, speed * factor, delta)
	_camera.reset_physics_interpolation()
	_label.text = "DEV FLY   %s\nspeed %.1f m/s (wheel)   Shift fast  Alt slow  Space/E up  Q/Ctrl down\nF fog   B bright   T body here   C copy position   F4 leave" % [
		_position_text(), speed]


## Switches the mode. It starts where the player's own eyes are, looking where they look.
func set_active(on: bool) -> void:
	if on == active:
		return
	if on:
		_player = _own_player()
		if _player == null:
			return
		var eyes: Camera3D = _player.get_viewport().get_camera_3d()
		if eyes == null:
			return
		# A rider's controls would still steer the bike under the camera.
		if _player.vehicle != null:
			_player.vehicle.request_exit()
		_camera = Camera3D.new()
		_camera.name = "DevCamera"
		_camera.far = FAR_PLANE
		_camera.fov = eyes.fov
		_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_world.add_child(_camera)
		_camera.global_transform = eyes.global_transform
		_yaw = _camera.global_rotation.y
		_pitch = _camera.global_rotation.x
		_camera.make_current()
		var environment: Environment = _environment()
		_fog_was = environment != null and environment.fog_enabled
		_was_locked = _player.input_locked
		_player.input_locked = true
	else:
		_set_bright(false)
		var environment: Environment = _environment()
		if environment != null:
			environment.fog_enabled = _fog_was
		if is_instance_valid(_player):
			_player.input_locked = _was_locked
			var own: Camera3D = _player.get_node_or_null(^"Head/Camera") as Camera3D
			if own != null:
				own.make_current()
		if is_instance_valid(_camera):
			_camera.queue_free()
		_camera = null
	active = on
	_layer.visible = on


## The player's own body is put where the camera is (or just below it), so that the game goes on from there.
func teleport_body_here() -> void:
	if not active or not is_instance_valid(_player):
		return
	var at: Vector3 = _camera.global_position - Vector3.UP * TELEPORT_DROP
	_player.respawn.rpc_id(_player.get_multiplayer_authority(), at)


func _environment() -> Environment:
	var world: World3D = _world.get_viewport().find_world_3d() if _world != null and _world.get_viewport() != null else null
	return world.environment if world != null else null


## Everything lit evenly, so that dark places can be looked over. Put back as it was when switched off.
func _set_bright(on: bool) -> void:
	var environment: Environment = _environment()
	if environment == null or on == _bright:
		return
	if on:
		_ambient_was = {"source": environment.ambient_light_source, "color": environment.ambient_light_color,
			"energy": environment.ambient_light_energy}
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color.WHITE
		environment.ambient_light_energy = 1.2
	else:
		environment.ambient_light_source = _ambient_was["source"] as Environment.AmbientSource
		environment.ambient_light_color = _ambient_was["color"] as Color
		environment.ambient_light_energy = float(_ambient_was["energy"])
	_bright = on


func _apply_look() -> void:
	_camera.global_rotation = Vector3(_pitch, _yaw, 0.0)


func _position_text() -> String:
	var at: Vector3 = _camera.global_position
	return "%.1f, %.1f, %.1f" % [at.x, at.y, at.z]


func _own_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_multiplayer_authority():
			return player
	return null
