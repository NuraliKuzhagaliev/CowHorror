extends Node
## Walks the farmer of chapter 2 with his own legs to the places of the farm and tells which he cannot reach. Fast:
## godot --headless --fixed-fps 60 res://tools/qa/farmer_walk.tscn -- set=a|b|c
const SETS: Dictionary = {"a": ["hide_under_stairs", "hide_ruined_room", "hide_under_stairs", "hide_bedroom_wardrobe", "item_battery", "hide_ruined_room", "hide_closet", "hide_pantry"], "b": ["item_jack", "item_fanbelt", "hide_combine", "farmer_patrol_11", "hide_haystack", "item_spare_wheel_spot", "marker_friend_body", "hide_garage_shelf"],
	"c": [Vector3(42.2, 0.1, -5.7), Vector3(60.0, 0.1, -20.0), "hide_cowshed_stall", Vector3(42.0, 0.1, -19.6), Vector3(33.0, 0.1, -26.0), Vector3(42.2, 0.1, -5.7), "farmer_patrol_11"]}
func _ready() -> void:
	var which: String = "a"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("set="): which = a.trim_prefix("set=")
	var level: Node3D = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate()
	add_child(level)
	level.story.set_physics_process(false)
	for i: int in 20: await get_tree().physics_frame
	var f: FarmsteadFarmer = level.hunters.farmer
	level.hunters.wake_farmer(Vector3(78, 0.1, -38) if which == "a" else Vector3(60, 0.1, -20))
	for m: Variant in SETS[which]:
		var to: Vector3 = m if m is Vector3 else SteppeKit.marker(level.farm, str(m))
		var best: float = INF
		var at: Vector3 = Vector3.ZERO
		var t: int = 0
		while t < 60 * 60:
			if t % 120 == 0:
				f._goal = to
				f._enter(Zorka.State.INVESTIGATE, 30.0)
			await get_tree().physics_frame
			t += 1
			var flat: float = Vector2(f.global_position.x - to.x, f.global_position.z - to.z).length() + maxf(absf(f.global_position.y - to.y) - 1.3, 0.0) * 3.0
			# Near is not there when a wall stands between.
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(f.global_position + Vector3.UP * 1.2, to + Vector3.UP * 0.6, 1, [f.get_rid()])
			if flat < 1.6 and not f.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): flat = 1.7
			if flat < best:
				best = flat; at = f.global_position
			if best < 1.6: break
		if best >= 1.6:
			var hits: Array = []
			for i: int in f.get_slide_collision_count():
				hits.append("%s n%s" % [(f.get_slide_collision(i).get_collider() as Node).get_parent().name, f.get_slide_collision(i).get_normal().snapped(Vector3.ONE * 0.1)])
			print("WALK   goal %s target %s vel %s next %s fin %s state %d path %d hits %s" % [f._goal, f._agent.target_position, f.velocity.snapped(Vector3.ONE * 0.1), f._agent.get_next_path_position().snapped(Vector3.ONE * 0.1), f._agent.is_navigation_finished(), f.state, f._agent.get_current_navigation_path().size(), hits])
			level.hunters.wake_farmer(Vector3(78, 0.1, -38))
		print("WALK %s %s in %.0f s, closest %.1f at %s, now %s" % [m, "ok" if best < 1.6 else "FAILED", t / 60.0, best, at.snapped(Vector3.ONE * 0.1), f.global_position.snapped(Vector3.ONE * 0.1)])
	get_tree().quit()
