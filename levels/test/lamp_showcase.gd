extends Node
## A small room with one flickering lamp and one dead one, drawn the way the game draws its
## world (half-size viewport, PS1 materials). Run it to look and listen:
##   godot --path . res://levels/test/lamp_showcase.tscn
## Keys: L puts the lamp out for good, K brings it back.

var _lamp: FlickeringLamp


func _ready() -> void:
	var container: SubViewportContainer = SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = Settings.render_shrink()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(container)
	var viewport: SubViewport = SubViewport.new()
	viewport.audio_listener_enable_3d = true
	viewport.handle_input_locally = false
	container.add_child(viewport)
	var world: Node3D = Node3D.new()
	world.name = "Room"
	viewport.add_child(world)
	_build_room(world)
	PsxMaterial.apply_to(world)

	_lamp = FlickeringLamp.new()
	_lamp.name = "Lamp"
	_lamp.position = Vector3(0.0, 2.7, -0.5)
	world.add_child(_lamp)
	var dead: FlickeringLamp = FlickeringLamp.new()
	dead.name = "DeadLamp"
	dead.lit = false
	dead.position = Vector3(-2.6, 2.7, -3.0)
	world.add_child(dead)

	var camera: Camera3D = Camera3D.new()
	camera.fov = Settings.field_of_view
	camera.position = Vector3(0.6, 1.6, 3.6)
	world.add_child(camera)
	camera.look_at(Vector3(-0.2, 1.1, -1.5))
	camera.make_current()
	_build_environment(world)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode == KEY_L:
		_lamp.die()
	elif key.keycode == KEY_K:
		_lamp.lit = true


func _build_environment(parent: Node3D) -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.01, 0.01, 0.015)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.1, 0.12, 0.14)
	environment.ambient_light_energy = 0.25
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var holder: WorldEnvironment = WorldEnvironment.new()
	holder.environment = environment
	parent.add_child(holder)


func _build_room(parent: Node3D) -> void:
	_box(parent, "Floor", Vector3(9.0, 0.2, 9.0), Vector3(0.0, -0.1, -1.0), Color(0.36, 0.33, 0.29))
	_box(parent, "Ceiling", Vector3(9.0, 0.2, 9.0), Vector3(0.0, 2.9, -1.0), Color(0.5, 0.5, 0.47))
	_box(parent, "WallBack", Vector3(9.0, 3.0, 0.2), Vector3(0.0, 1.4, -5.4), Color(0.55, 0.53, 0.47))
	_box(parent, "WallLeft", Vector3(0.2, 3.0, 9.0), Vector3(-4.4, 1.4, -1.0), Color(0.5, 0.48, 0.43))
	_box(parent, "WallRight", Vector3(0.2, 3.0, 9.0), Vector3(4.4, 1.4, -1.0), Color(0.5, 0.48, 0.43))
	_box(parent, "Crate", Vector3(0.9, 0.9, 0.9), Vector3(-0.9, 0.45, -1.6), Color(0.45, 0.33, 0.2))
	_box(parent, "CrateTop", Vector3(0.6, 0.6, 0.6), Vector3(-0.9, 1.2, -1.6), Color(0.5, 0.37, 0.22))
	_box(parent, "Barrel", Vector3(0.6, 1.0, 0.6), Vector3(1.2, 0.5, -2.4), Color(0.25, 0.3, 0.35))
	_box(parent, "Pillar", Vector3(0.4, 2.8, 0.4), Vector3(2.6, 1.4, -4.2), Color(0.58, 0.56, 0.5))
	_box(parent, "Bench", Vector3(1.8, 0.45, 0.5), Vector3(-2.8, 0.225, -4.8), Color(0.4, 0.3, 0.2))


func _box(parent: Node3D, node_name: String, size: Vector3, at: Vector3, color: Color) -> void:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = node_name
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
