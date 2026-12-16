extends Node3D
## The old run (left) and the panic run (right) side by side, running on the spot: for a movie of the two.
## godot --path . --resolution 960x540 --fixed-fps 30 --write-movie OUT.png res://tools/maps/run_compare.tscn

func _ready() -> void:
	var labels: Array[String] = ["run", "p5_panic_run"]
	for index: int in 2:
		var body: ArmanNpc = ArmanNpc.new()
		body.position.x = -0.9 + 1.8 * index
		# Turned a little towards the camera, running to the right of the picture.
		body.rotation.y = -PI / 2.0 + 0.45
		add_child(body)
		var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		player.get_animation(StringName(labels[index])).loop_mode = Animation.LOOP_LINEAR
		player.play(StringName(labels[index]))
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	add_child(light)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.45, 0.47, 0.5)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(world)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(12.0, 6.0)
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 40.0
	camera.position = Vector3(0.0, 1.2, 4.4)
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.9, 0.0))
