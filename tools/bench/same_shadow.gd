extends "res://tools/bench/bench.gd"
## Do the stand-ins of ShadowCasters throw the same shadow as the models themselves? The farm, everything standing still:
## OUT/<place>_a.png with them, _b.png with the models, _c.png with them once more (what differs by itself).

var _silent: Array[MeshInstance3D] = []


func _see_all(_which: String) -> void:
	_find_silent()
	for view: String in FARM:
		if not _wants(view):
			continue
		_set_quality(_qualities[0])
		Engine.time_scale = 1.0
		for turn: int in 2:
			_stand(FARM[view][0], FARM[view][1], FARM[view][2])
			await _frames(20)
		Engine.time_scale = 0.001
		_main.process_mode = Node.PROCESS_MODE_DISABLED
		await _frames(6)
		await _save(view + "_a")
		_use_models(true)
		await _frames(6)
		await _save(view + "_b")
		_use_models(false)
		await _frames(6)
		await _save(view + "_c")
		_main.process_mode = Node.PROCESS_MODE_INHERIT
	Engine.time_scale = 1.0


func _use_models(models: bool) -> void:
	for node: Node in _level.find_children(ShadowCasters.NODE_NAME + "*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			(node as MeshInstance3D).visible = not models
	for source: MeshInstance3D in _silent:
		if is_instance_valid(source):
			source.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if models else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The models that threw their own shadow before: a farm made without stand-ins tells which.
func _find_silent() -> void:
	var fresh: Node3D = Node3D.new()
	FarmsteadKit._add_model(fresh, FarmsteadKit.MODEL)
	FarmsteadKit._add_model(fresh, FarmsteadKit.GORE)
	for node: Node in fresh.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			var mine: MeshInstance3D = _level.find_child(node.name, true, false) as MeshInstance3D
			if mine != null and mine.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				_silent.append(mine)
	fresh.free()
	print("SILENT %d" % _silent.size())


func _save(called: String) -> void:
	await RenderingServer.frame_post_draw
	_world.get_texture().get_image().save_png("%s/%s.png" % [_out, called])
