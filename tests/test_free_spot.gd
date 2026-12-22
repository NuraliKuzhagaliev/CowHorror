extends GutTest
## Nobody is put into a wall: every place where the game sets down a team, in the real levels.

const RIVERSIDE: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const STEPPE: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const FARM: PackedScene = preload("res://levels/farmstead/farmstead.tscn")


## Four players in a row from each of these places: whoever would stand in something is moved to free ground close by.
func _all_free(level_scene: PackedScene, places: Callable) -> void:
	var level: Node3D = level_scene.instantiate() as Node3D
	add_child(level)
	await wait_physics_frames(5)
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child(player)
	player.global_position = Vector3(0.0, 900.0, 0.0)
	player.set_physics_process(false)
	await wait_physics_frames(2)
	var rows: Dictionary = places.call(level)
	var moved: int = 0
	for place: String in rows:
		for slot: int in 4:
			var at: Vector3 = rows[place][0] + rows[place][1] * slot
			var spot: Vector3 = FreeSpot.near(player, at)
			moved += int(spot != at)
			assert_true(FreeSpot.is_free(player, spot), "%s, slot %d at %s" % [place, slot, at])
			assert_lt(spot.distance_to(at), 4.0, "%s, slot %d" % [place, slot])
	gut.p("%s: %d places were taken" % [level.name, moved])
	_get_off_everywhere(level, player)
	player.free()
	level.free()


## The petrol station: a bike stopped anywhere in the yard, facing anywhere: its rider gets off 1.7 m beside it, which is
## how somebody came to stand in a pillar.
func _get_off_everywhere(level: Node3D, player: Player) -> void:
	if not level.name.begins_with("Riverside"):
		return
	var middle: Vector3 = RiversideKit.to_world(RiversideStory.IN_THE_YARD)
	var in_something: int = 0
	var stops: int = 0
	for x: int in range(-16, 17):
		for z: int in range(-16, 17):
			var stop: Vector3 = middle + Vector3(x, 0.3, z)
			if not FreeSpot.is_free(player, stop):
				continue
			for turn: int in 8:
				var beside: Vector3 = stop + Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 8.0) * 1.7
				stops += 1
				if FreeSpot.is_free(player, beside):
					continue
				in_something += 1
				assert_true(FreeSpot.is_free(player, FreeSpot.near(player, beside)), str(beside))
	gut.p("getting off in the yard: %d of %d ways end in something solid" % [in_something, stops])
	assert_gt(in_something, 0, "the yard has things to get stuck in")


func test_riverside() -> void:
	await _all_free(RIVERSIDE, func(l: Node3D) -> Dictionary:
		var yard: Vector3 = RiversideKit.to_world(RiversideStory.IN_THE_YARD) + Vector3.UP * 0.3
		var bridge: Vector3 = RiversideKit.to_world(RiversideStory.BEFORE_BRIDGE) + Vector3.UP * 0.3
		return {"start": [l.get(&"spawn_point"), Vector3.RIGHT], "far": [l.call(&"far_spot", 0), Vector3(0, 0, -1.6)],
			"far save": [RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL) + Vector3.UP * 0.4, Vector3.RIGHT],
			"yard": [yard + Vector3(1.2, 0, 0), Vector3(0, 0, -1.6)], "yard save": [yard, Vector3.RIGHT],
			"bridge": [bridge + Vector3(1.2, 0, 0), Vector3(0, 0, -1.6)],
			"bridge save": [RiversideKit.to_world(RiversideStory.BEFORE_BRIDGE + Vector3(-2.5, 0.4, -2.0)), Vector3.RIGHT]})


func test_steppe() -> void:
	await _all_free(STEPPE, func(l: Node3D) -> Dictionary:
		var found: Dictionary = {"spawn": [l.get(&"spawn_point"), Vector3.BACK]}
		for mark: String in ["spawn_loc03", "marker_group_wait", "marker_tree_evidence"]:
			var at: Vector3 = SteppeKit.marker(l.get(&"steppe") as Node3D, mark) + Vector3.UP * 0.4
			found[mark + " right"] = [at, Vector3.RIGHT]
			found[mark + " back"] = [at, Vector3.BACK * 1.2]
		return found)


func test_farm() -> void:
	await _all_free(FARM, func(l: Node3D) -> Dictionary:
		return {"spawn": [l.get(&"spawn_point"), Vector3.RIGHT], "truck": [FarmsteadStory.SPAWN_BY_TRUCK, Vector3.RIGHT],
			"basement": [FarmUnderground.SPAWN_BELOW, Vector3.RIGHT]})


# ---- small worlds ----------------------------------------------------------------------------------------------------

func _box(holder: Node, size: Vector3, at: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	holder.add_child(body)
	return body


func _world() -> Player:
	var holder: Node3D = add_child_autofree(Node3D.new())
	_box(holder, Vector3(40.0, 1.0, 40.0), Vector3(0.0, -0.5, 0.0))
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	player.position = Vector3(15.0, 0.1, 15.0)
	holder.add_child(player)
	return player


func test_a_free_place_is_left_as_it_is() -> void:
	var player: Player = _world()
	await wait_physics_frames(3)
	assert_eq(FreeSpot.near(player, Vector3(1.0, 0.1, 2.0)), Vector3(1.0, 0.1, 2.0))
	assert_eq(FreeSpot.near(player, Vector3(1.0, 30.0, 2.0)), Vector3(1.0, 30.0, 2.0), "in the air: meant so")


func test_nobody_is_put_into_a_pillar() -> void:
	var player: Player = _world()
	_box(player.get_parent(), Vector3(0.8, 4.0, 0.8), Vector3(0.0, 2.0, 0.0))
	await wait_physics_frames(3)
	player.respawn.rpc_id(1, Vector3(0.0, 0.1, 0.0))
	assert_true(FreeSpot.is_free(player, player.global_position))
	assert_between(player.global_position.length(), 0.6, 2.0)


func test_nobody_is_put_into_a_hollow_pillar() -> void:
	var player: Player = _world()
	var pillar: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(1.6, 4.0, 1.6)
	pillar.mesh = mesh
	pillar.position = Vector3(0.0, 1.9, 0.0)
	player.get_parent().add_child(pillar)
	pillar.create_trimesh_collision()
	await wait_physics_frames(3)
	assert_true(FreeSpot.is_inside_a_model(player, Vector3(0.0, 0.1, 0.0)))
	var spot: Vector3 = FreeSpot.near(player, Vector3(0.0, 0.1, 0.0))
	assert_gt(maxf(absf(spot.x), absf(spot.z)), 1.0)
	assert_false(FreeSpot.is_inside_a_model(player, Vector3(3.0, 0.1, 0.0)))


func test_the_way_out_never_leads_through_a_wall() -> void:
	var player: Player = _world()
	# Close to a long wall, boxes on the near side: only the far side has room right beside them.
	_box(player.get_parent(), Vector3(30.0, 4.0, 0.2), Vector3(0.0, 2.0, 0.5))
	await wait_physics_frames(3)
	for step: float in [0.8, 1.6, 3.0]:
		var spot: Vector3 = FreeSpot.beside(player, Vector3(0.0, 0.05, 0.0), step, Vector3.INF)
		assert_lt(spot.z, 0.4, "on this side of the wall")
		assert_gt(Vector2(spot.x, spot.z).length(), step - 0.05)
