extends Node3D
## The cow up on her five metre legs beside a person's height: standing, walking, running, from the side and the front.
## godot --path . --resolution 960x540 res://tools/capture_long_legs.tscn -- OUT_FOLDER

const DAY: Color = Color(0.45, 0.5, 0.56)

var _cow: ZorkaForm
var _camera: Camera3D
var _pace: float = 0.0


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = DAY
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.6
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 40.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	_box(Vector3(400.0, 0.1, 400.0), Vector3(0.0, -0.05, 0.0), Color(0.3, 0.34, 0.25))
	_cow = ZorkaForm.new()
	add_child(_cow)
	_cow.setup(ZorkaClips.Stage.S0)
	_cow.set_decay(ZorkaCombat.TOTAL, 0)
	_cow.set_leg_length(Zorka.GIANT_LEGS, 0.1)
	# As tall as a player, going along with her.
	var man: MeshInstance3D = _box(Vector3(0.45, 1.75, 0.3), Vector3(3.2, 0.875, -3.0), Color(0.8, 0.6, 0.2))
	man.reparent(_cow)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	add_child(_camera)
	_camera.make_current()
	for look: Array in [["stand", 0.0, ZorkaClips.Intent.IDLE], ["walk", 1.8, ZorkaClips.Intent.MOVE], ["run", 9.0, ZorkaClips.Intent.MOVE]]:
		_pace = look[1]
		_cow.set_intent(look[2])
		await get_tree().create_timer(0.8).timeout
		for side: Array in [["side", Vector3(13.0, 2.6, 0.0)], ["front", Vector3(1.5, 1.7, -12.0)]]:
			_camera.set_meta(&"from", side[1])
			for index: int in 3:
				await get_tree().create_timer(0.17).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%d.jpg" % [out, look[0], side[0], index], 0.9)
	get_tree().quit()


func _process(delta: float) -> void:
	_cow.position.z = wrapf(_cow.position.z - _pace * delta, -100.0, 100.0)
	_camera.position = _cow.position + (_camera.get_meta(&"from", Vector3(13.0, 2.6, 0.0)) as Vector3)
	_camera.look_at(_cow.position + Vector3.UP * 2.6)


func _box(size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	node.material_override = material
	add_child(node)
	return node
