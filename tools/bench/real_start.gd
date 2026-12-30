extends Node
## The game as it really starts (Main is the scene itself): how many pictures a second in the menu and in play, and that the
## world is not drawn behind the menu and is there afterwards. Nothing is saved: run it with a user folder of its own.
##   godot --path . --resolution 1280x720 res://tools/bench/real_start.tscn -- out=FOLDER


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var out: String = "user://"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	Settings.brightness_seen = true
	Settings.frame_limit = 120
	var tree: SceneTree = get_tree()
	reparent.call_deferred(tree.root)
	await tree.process_frame
	# Else this one would be freed with the change.
	tree.current_scene = null
	tree.change_scene_to_file("res://core/main.tscn")
	await tree.create_timer(3.0).timeout
	var main: Node = tree.current_scene
	await _say("menu", main, out)
	for child: Node in main.get_node(^"UI").get_children():
		if child is MainMenu:
			child.call(&"_on_solo")
	await tree.create_timer(1.0).timeout
	var cover: Control = main.get_node(^"%Loading") as Control
	while cover.visible:
		await tree.process_frame
	await tree.create_timer(12.0).timeout
	(main.get_node(^"%PauseMenu") as Control).process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node(^"%PauseMenu") as Control).visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _say("play", main, out)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.call(&"_leave_to_main_menu")
	await tree.create_timer(3.0).timeout
	await _say("menu again", main, out)
	tree.quit()


func _say(where: String, main: Node, out: String) -> void:
	await get_tree().create_timer(0.5).timeout
	var from: int = Time.get_ticks_msec()
	var frames: int = Engine.get_process_frames()
	await get_tree().create_timer(2.0).timeout
	var screen: SubViewportContainer = main.get_node(^"Screen") as SubViewportContainer
	print("START %s: %.0f fps, limit %d, world drawn %s, draw calls %d, quality %d, mouse %d" % [where, (Engine.get_process_frames() - frames) * 1000.0 / (Time.get_ticks_msec() - from),
		Engine.max_fps, screen.visible, RenderingServer.viewport_get_render_info((screen.get_child(0) as SubViewport).get_viewport_rid(),
		RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), Settings.quality, Input.mouse_mode])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, where.replace(" ", "_")])
