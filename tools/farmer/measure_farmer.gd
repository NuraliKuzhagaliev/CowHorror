extends SceneTree
## Prints the head-bone height of the farmer in each clip (run: godot --headless -s tools/farmer/measure_farmer.gd).

const MODEL: PackedScene = preload("res://assets/models/farmer/char_farmer.glb")


func _initialize() -> void:
	run()


func run() -> void:
	var model: Node3D = MODEL.instantiate() as Node3D
	root.add_child(model)
	await process_frame
	await process_frame
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	var head: int = skeleton.find_bone("head")
	print("clips: ", player.get_animation_list())
	for clip: String in ["farmer_idle", "farmer_walk", "farmer_lean"]:
		var length: float = player.get_animation(clip).length
		var lowest: float = 99.0
		var highest: float = 0.0
		var low_at: float = 0.0
		var t: float = 0.0
		player.play(clip)
		while t <= length:
			player.seek(t, true)
			skeleton.force_update_all_bone_transforms()
			var y: float = (skeleton.global_transform * skeleton.get_bone_global_pose(head).origin).y
			if clip == "farmer_lean":
				print("  lean t=%.2f head y %.3f" % [t, y])
			if y < lowest:
				lowest = y
				low_at = t
			highest = maxf(highest, y)
			t += length / 40.0
		print("%s length %.2f head y min %.3f at %.2f s, max %.3f" % [clip, length, lowest, low_at, highest])
	quit()
