extends Node3D
## The narrow edge of the bridge lets go piece by piece and the whole span breaks after it, while their eyes are drawn round to it (chapter 1), as the last one
## over sees it. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_bridge_end.tscn -- OUT_DIR

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const OVER: Vector3 = Vector3(1500.6, 7.6, 4.6)
const SHOTS: Array[float] = [2.1, 3.9, 4.4, 4.7, 5.0, 5.3, 5.6, 5.9, 6.2, 6.5, 6.9, 7.4, 8.2, 9.8]


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = RiversideKit.to_world(OVER)
	# On down the road, away from the bridge.
	player.rotation.y = PI
	add_child(player)
	var story: RiversideStory = level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	level.call(&"begin_at_night")
	level.call(&"cover", false, 0.0)
	for frame: int in 40:
		await get_tree().process_frame
	var collapse: BridgeCollapse = story.collapse
	collapse._apply_state(BridgeCollapse.State.FALLING, 60.0)
	story.friend.place(RiversideKit.to_world(OVER + Vector3(1.6, 0.0, 3.5)), 0.0)
	story.phase = RiversideStory.Phase.CROSSING
	player.camera().make_current()
	collapse._apply_state(BridgeCollapse.State.GONE, 0.0)
	var next: int = 0
	while next < SHOTS.size():
		await get_tree().process_frame
		if collapse.clock >= SHOTS[next]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/bridge_%02d_at_%.1f.png" % [out, next, SHOTS[next]])
			print("NOTE %.2f feet %s" % [collapse.clock, player.feet_locked])
			next += 1
	get_tree().quit()
