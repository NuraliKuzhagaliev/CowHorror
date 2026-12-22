extends Node
## Pictures of somebody asleep on the floor and getting up again, one of each kind of body.
## godot --path . --resolution 960x540 res://tools/maps/sleeper_view.tscn -- OUT_PREFIX

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _bodies: Array[Player] = []


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	var stage: Node3D = Node3D.new()
	add_child(stage)
	Graybox.box(stage, Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0), Color(0.35, 0.33, 0.3))
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation = Vector3(-1.0, 0.6, 0.0)
	stage.add_child(sun)
	var dreams: DreamDirector = DreamDirector.create(stage)
	for index: int in 4:
		# The outline of a cage's floor: the body should lie within it.
		var cage: StaticBody3D = Graybox.box(stage, Vector3(1.8, 0.02, 2.6), Vector3(index * 2.0 - 3.0, 0.0, 0.0), Color(0.5, 0.3, 0.2))
		cage.collision_layer = 0
		var body: Player = PLAYER.instantiate() as Player
		body.name = str(index + 2)
		body.set_multiplayer_authority(index + 2)
		body.character = index
		stage.add_child(body)
		_bodies.append(body)
		body.global_position = Vector3(index * 2.0 - 3.0, 0.1, 0.0)
	var camera: Camera3D = Camera3D.new()
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 3.4, 5.0), Vector3(0.0, 0.2, 0.0))
	camera.make_current()
	await get_tree().create_timer(0.7).timeout
	for index: int in 4:
		dreams.sleep(index + 2)
	await get_tree().create_timer(1.2).timeout
	await _shot(prefix + "lying")
	for index: int in 4:
		dreams.wake(index + 2)
	await get_tree().create_timer(0.85).timeout
	await _shot(prefix + "rising")
	await get_tree().create_timer(1.5).timeout
	await _shot(prefix + "up")
	get_tree().quit()


## Their owners are nowhere, so nothing comes from the net: they are animated from here.
func _physics_process(delta: float) -> void:
	for body: Player in _bodies:
		(body.get_node(^"%Animator") as CharacterAnimator).update(Vector3.ZERO, false, body.rotation.y, 0.0, delta)


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + ".png")
