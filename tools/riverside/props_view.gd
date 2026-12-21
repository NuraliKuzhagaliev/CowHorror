extends Node
## Frames of the four props we replaced in the artist's map (MapPropFixes), at night with a torch at the eye, from the
## angles of the developer's screenshots. Run twice: with "old" as the second argument the artist's props stay.
## godot --path . --resolution 1280x720 res://tools/riverside/props_view.tscn -- OUT_PREFIX [old]

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
## Name, eye, the point looked at (in the space of the second map's model).
const SHOTS: Array[Array] = [
	["dog", Vector3(1570.9, 10.5, -96.0), Vector3(1570.27, 9.3, -96.8)],
	["dog_side", Vector3(1569.0, 10.2, -95.6), Vector3(1570.27, 9.3, -96.8)],
	["vase", Vector3(1579.4, 10.7, -94.5), Vector3(1579.09, 9.95, -96.29)],
	["sink", Vector3(1572.8, 10.75, -105.88), Vector3(1573.39, 9.95, -105.79)],
	["sink_low", Vector3(1572.55, 10.25, -105.6), Vector3(1573.39, 9.8, -105.79)],
	["baskets", Vector3(1578.21, 10.78, -100.07), Vector3(1577.92, 9.4, -98.11)],
	["baskets_side", Vector3(1578.88, 10.73, -99.66), Vector3(1577.92, 9.4, -98.11)],
]

var _camera: Camera3D
var _prefix: String
var _station: Node3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[0]
	MapPropFixes.enabled = not (args.size() > 1 and args[1] == "old")
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	_camera = Camera3D.new()
	_camera.fov = 70.0
	_camera.near = 0.05
	add_child(_camera)
	var torch: SpotLight3D = SpotLight3D.new()
	torch.spot_range = 12.0
	torch.spot_angle = 32.0
	torch.light_energy = 2.0
	torch.shadow_enabled = true
	_camera.add_child(torch)
	await _wait(1.0)
	level.story.set_physics_process(false)
	level.set_night(true)
	_station = level.get_node(^"RiversideFar") as Node3D
	for shot: Array in SHOTS:
		await _shot(str(shot[0]), shot[1], shot[2])
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = _station.to_global(from)
	_camera.look_at(_station.to_global(to), Vector3.UP)
	_camera.make_current()
	_camera.reset_physics_interpolation()
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
