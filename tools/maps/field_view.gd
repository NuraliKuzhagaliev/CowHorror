extends Node
## A whole ride through the steppe's half of the field, solo, ridden for the camera along the track at full speed: one
## picture whenever she roars and then every third of a second of the wave, from the saddle or from above.
## godot --path . --resolution 960x540 res://tools/maps/field_view.tscn -- OUT_PREFIX SEED [above] [farm]

const SADDLE: float = 1.5
const EVERY: float = 0.34
const LONG: float = 330.0

var _camera: Camera3D
var _level: Node3D
var _ride: FieldRide
var _player: Player
var _metre: float = 32.0
var _is_above: bool = false
var _prefix: String
var _shot_in: float = 0.0
var _count: int = 0
var _is_ready: bool = false
var _roared: String = ""


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[0]
	_is_above = args.has("above")
	var is_farm: bool = args.has("farm")
	_level = (load("res://levels/farmstead/farmstead.tscn" if is_farm else "res://levels/steppe_road/steppe_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	add_child(_player)
	_player.set_physics_process(false)
	_player.visible = false
	_camera = Camera3D.new()
	_camera.far = 900.0
	_camera.fov = 75.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	await get_tree().create_timer(1.5).timeout
	_ride = _level.get_node(NodePath(FieldRide.NODE_NAME)) as FieldRide
	if not is_farm:
		((_level.get(&"story") as SteppeStory).fog as RoadFog).hand_over(0.1)
	_metre = 235.0 if is_farm else 32.0
	_place()
	_ride.seed_of_ride = int(args[1])
	_ride.begin([_player])
	_ride.caught.connect(func(_who: Player) -> void:
		print("CAUGHT at %.0f m" % _metre)
		get_tree().quit())
	_camera.make_current()
	_is_ready = true


func _place() -> void:
	_player.global_position = _ride.ground(Vector2(_metre, 0.0)) + Vector3.UP * 0.1


func _physics_process(delta: float) -> void:
	if not _is_ready:
		return
	_metre += FieldHunt.FULL * delta
	_place()
	_ride.tick(delta, [_player])
	if _ride.hunt.roars or _ride.hunt.noise.is_finite():
		_roared = str(FieldWave.Kind.find_key(_ride.hunt.wave.kind)).to_lower()
		_shot_in = 0.0
	if _metre > (_ride.route.length() - 100.0 if _level.has_node(^"SteppeField") else LONG):
		get_tree().quit()


func _process(delta: float) -> void:
	if not _is_ready:
		return
	var feet: Vector3 = _ride.route.at(Vector2(_metre, 0.0)) * Vector3(1.0, 0.0, 1.0) + Vector3.UP * _player.global_position.y
	var ahead: Vector3 = _ride.route.at(Vector2(_metre + 12.0, 0.0)) + Vector3.UP * (feet.y + 2.2)
	if _is_above:
		_camera.global_position = feet + Vector3.UP * 26.0 - _ride.route.way_at(_metre) * 16.0
		_camera.look_at(ahead)
	else:
		_camera.global_position = feet + Vector3.UP * SADDLE
		# Looks to where she is, as a rider would, but never far round.
		var way: Vector3 = ahead - _camera.global_position
		var to: Vector3 = _ride.cow.global_position + Vector3.UP * 3.0 - _camera.global_position
		var turn: float = clampf(way.signed_angle_to(to * Vector3(1.0, 0.0, 1.0), Vector3.UP), -1.1, 1.1) if _ride.hunt.is_up else 0.0
		_camera.look_at(_camera.global_position + way.rotated(Vector3.UP, turn))
	_shot_in -= delta
	if _shot_in <= 0.0 and not _ride.hunt.is_quiet() and _roared != "":
		_shot_in = EVERY
		_grab()


func _grab() -> void:
	var place: Vector2 = _ride.route.project(_ride.cow.global_position)
	var label: String = "%s_%02d_%s" % [_prefix, _count, _roared]
	_count += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(label + ".jpg", 0.85)
	print("%s me %.0f, she %.1f ahead, %.1f beside, %s" % [label.get_file(), _metre, place.x - _metre, place.y, FieldHunt.State.keys()[_ride.hunt.state]])
