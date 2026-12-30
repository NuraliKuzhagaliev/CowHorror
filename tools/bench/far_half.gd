extends "res://tools/bench/bench.gd"
## Is the far half of the riverside map seen from the near one, and the other way round? Pictures from all along both, with
## and without it, everything standing still: OUT/<night>_<place>_<turn>_a.png and _b.png (compare them outside).

const FROM: Array[Vector3] = [
	Vector3(-23.0, 1.9, 423.0), Vector3(-36.5, 2.5, 254.0), Vector3(-26.0, 2.0, 174.0), Vector3(-8.6, 2.0, 54.0), Vector3(0.0, 9.0, 0.0),
]


func _see_all(_which: String) -> void:
	for wind: Node in get_tree().root.find_children("*", "WindField", true, false):
		wind.process_mode = Node.PROCESS_MODE_DISABLED
	for node: Node in Settings.get_children():
		node.process_mode = Node.PROCESS_MODE_DISABLED
	for turn: int in 6:
		var far: Node3D = _level.get_node(^"RiversideFar") as Node3D
		var began: int = Time.get_ticks_usec()
		far.visible = turn % 2 == 1
		var said: String = "TOGGLE %s set %.1f ms, frames" % [far.visible, (Time.get_ticks_usec() - began) / 1000.0]
		for frame: int in 4:
			began = Time.get_ticks_usec()
			await get_tree().process_frame
			said += " %.1f" % ((Time.get_ticks_usec() - began) / 1000.0)
		print(said)
	for night: bool in [false, true]:
		_level.call(&"set_night", night)
		var near: Node3D = _level.get_node(^"Riverside") as Node3D
		var far: Node3D = _level.get_node(^"RiversideFar") as Node3D
		var hidden: Node3D = near if night else far
		for index: int in 5:
			var eye: Vector3 = FROM[index] if not night else RiversideKit.to_world(RiversideStory.ROUTE_OVER[index]) + Vector3.UP * 1.7
			for turn: int in 4:
				near.visible = true
				far.visible = true
				Engine.time_scale = 1.0
				_stand(eye, eye + Vector3.FORWARD.rotated(Vector3.UP, TAU * turn / 4.0) * 10.0, false)
				await _frames(8)
				Engine.time_scale = 0.001
				await _frames(4)
				await _save("%s_%d_%d_a" % [night, index, turn])
				hidden.visible = false
				await _frames(4)
				await _save("%s_%d_%d_b" % [night, index, turn])


func _save(called: String) -> void:
	await RenderingServer.frame_post_draw
	_world.get_texture().get_image().save_png("%s/%s.png" % [_out, called])
