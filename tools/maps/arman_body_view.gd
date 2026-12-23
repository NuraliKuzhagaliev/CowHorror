extends Node
## Frames of Arman's body in the calf pen (ArmanRemains), lit by a lamp at the eye like a torch. Not shipped.
## godot --path . --resolution 1280x720 res://tools/maps/arman_body_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
## Name, bone looked at, where the eye is from it (world offset).
const SHOTS: Array[Array] = [
	["stand", &"spine", Vector3(1.4, 1.55, 1.1)],
	["stand_other", &"spine", Vector3(-1.5, 1.55, -0.9)],
	["face", &"head", Vector3(0.35, 0.55, 0.15)],
	["face_side", &"head", Vector3(-0.1, 0.4, 0.45)],
	["chest", &"chest", Vector3(0.2, 0.75, 0.3)],
	["guts", &"spine", Vector3(0.6, 0.8, -0.5)],
	["shin", &"shin.r", Vector3(0.3, 0.6, 0.3)],
	["stump", &"chest", Vector3(0.5, 0.6, -0.6)],
	["top", &"spine", Vector3(0.01, 2.6, 0.0)],
]

var _camera: Camera3D


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	_camera = Camera3D.new()
	_camera.fov = 70.0
	_camera.near = 0.05
	add_child(_camera)
	var lamp: SpotLight3D = SpotLight3D.new()
	lamp.spot_range = 10.0
	lamp.spot_angle = 35.0
	lamp.light_energy = 2.5
	_camera.add_child(lamp)
	await get_tree().create_timer(1.5).timeout
	for node: Node in level.find_children("*", "Player", true, false):
		(node as Node3D).global_position += Vector3(0.0, -200.0, 0.0)
	var body: KillBody = (level.get(&"arman") as ArmanRemains).body
	for shot: Array in SHOTS:
		var at: Vector3 = body.bone_position(shot[1])
		var offset: Vector3 = shot[2]
		_camera.global_position = at + offset
		_camera.look_at(at, Vector3.UP if absf(offset.normalized().y) < 0.99 else Vector3.FORWARD)
		_camera.make_current()
		_camera.reset_physics_interpolation()
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s%s.png" % [prefix, shot[0]])
	get_tree().quit()
