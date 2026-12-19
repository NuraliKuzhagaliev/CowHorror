extends Node
## What building the farm costs, part by part (milliseconds on the main thread).
## godot --path . res://tools/maps/farm_split.tscn


func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	var clock: int = Time.get_ticks_usec()
	ResourceLoader.load_threaded_request("res://levels/farmstead/farmstead.tscn")
	while ResourceLoader.load_threaded_get_status("res://levels/farmstead/farmstead.tscn") == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var scene: PackedScene = ResourceLoader.load_threaded_get("res://levels/farmstead/farmstead.tscn") as PackedScene
	clock = _tell("threaded load", clock)
	var model: Node3D = FarmsteadKit.MODEL.instantiate() as Node3D
	var gore: Node3D = FarmsteadKit.GORE.instantiate() as Node3D
	clock = _tell("instantiate model + gore", clock)
	RiversideKit.two_sided_collision(model)
	clock = _tell("two sided collision", clock)
	PsxMaterial.apply_to(model)
	PsxMaterial.apply_to(gore)
	clock = _tell("psx materials", clock)
	WindSway.apply_to(model, FarmsteadKit.CORN_FADE)
	clock = _tell("wind sway", clock)
	add_child(model)
	clock = _tell("model enters the tree", clock)
	model.free()
	gore.free()
	clock = _tell("free", clock)
	for round_number: int in 2:
		var level: Node = scene.instantiate()
		add_child(level)
		clock = _tell("whole level _ready, round %d" % round_number, clock)
		PsxMaterial.apply_to(level)
		clock = _tell("loader's psx pass", clock)
		for frame: int in 4:
			await get_tree().process_frame
			clock = _tell("  frame %d" % frame, clock)
		level.free()
		await get_tree().process_frame
		clock = Time.get_ticks_usec()
	get_tree().quit()


func _tell(what: String, since: int) -> int:
	print("SPLIT %-34s %7.1f ms" % [what, (Time.get_ticks_usec() - since) / 1000.0])
	return Time.get_ticks_usec()
