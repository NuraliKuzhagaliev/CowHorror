extends Node
## What the caught player sees when the cow of the chase has them: the kill scene, then the card.
## godot --path . --resolution 960x540 res://tools/maps/catch_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRAMES: Array[float] = [1.0, 2.5, 4.0, 5.5, 7.0, 9.0, 11.0, 13.5]


func _ready() -> void:
	var prefix: String = OS.get_cmdline_user_args()[0]
	add_child(DeathDirector.new())
	add_child(KillDirector.new())
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	level.cut_to_far()
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = level.spawn_point
	add_child(player)
	await get_tree().create_timer(4.0).timeout
	level.story.set_physics_process(false)
	var chase: RoadChase = level.story.chase
	player.global_position = RiversideKit.to_world(RoadChase.WAIT_SPOT) + Vector3.UP * 0.2
	chase.begin()
	chase.stage_time = RoadChase.PATIENCE
	while chase.stage != RoadChase.Stage.CAUGHT:
		await get_tree().physics_frame
	var passed: float = 0.0
	for index: int in FRAMES.size():
		await get_tree().create_timer(FRAMES[index] - passed).timeout
		passed = FRAMES[index]
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%sk%d.png" % [prefix, index])
	get_tree().quit()
