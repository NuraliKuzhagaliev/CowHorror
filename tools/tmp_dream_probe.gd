extends Node3D
## Temporary probe: how long the first pictures of a dream take with nothing in the shader cache.


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var level: Node3D = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	var eye: Camera3D = Camera3D.new()
	add_child(eye)
	eye.global_position = Vector3(81.0, -1.6, -94.0)
	eye.make_current()
	await get_tree().create_timer(8.0).timeout
	var t: int = Time.get_ticks_usec()
	for frame: int in 700:
		await get_tree().process_frame
		if Time.get_ticks_usec() - t > 25000:
			print("frame of the farm %d: %.1f ms" % [frame, (Time.get_ticks_usec() - t) / 1000.0])
		t = Time.get_ticks_usec()
	for theme: String in args[0].split(","):
		print("== theme %s" % DreamRules.THEMES[int(theme)])
		var before: int = Time.get_ticks_usec()
		var had: PackedInt32Array = _made()
		var dream: Dream = Dream.create(int(theme), 12345, [1, 2] as Array[int])
		add_child(dream)
		print("built in %.1f ms" % ((Time.get_ticks_usec() - before) / 1000.0))
		var last: int = Time.get_ticks_usec()
		for frame: int in 200:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			var made: PackedInt32Array = _made()
			if now - last > 25000 or made != had:
				var news: Array[int] = []
				for index: int in made.size():
					news.append(made[index] - had[index])
				print("frame %d: %.1f ms, canvas/mesh/surface/draw/special %s" % [frame, (now - last) / 1000.0, news])
			had = made
			last = now
		dream.queue_free()
		await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _made() -> PackedInt32Array:
	var all: PackedInt32Array = []
	for kind: Performance.Monitor in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
			Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION] as Array[Performance.Monitor]:
		all.append(int(Performance.get_monitor(kind)))
	return all
