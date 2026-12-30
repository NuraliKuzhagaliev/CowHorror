extends ScareLabPlace
## The end of the bridge: Arman over the edge, his face, the dust and the water behind him. Word `names`: two friends stand
## close together before the own eyes, with their names.

const SHOTS: Array[float] = [0.45, 0.8, 1.2, 1.65, 2.1, 2.6, 3.6, 4.2, 4.6, 5.0, 5.6, 6.6]

var story: RiversideStory


func run() -> void:
	await lab.open(RiversideStory.LEVEL_INDEX)
	story = lab.level.get(&"story") as RiversideStory
	story.intro.end()
	if lab.has("names"):
		await _names(Transform3D(Basis.IDENTITY, lab.own.global_position - Vector3(-0.4, 0.0, 7.0)))
		return
	story.gate.open_at_once()
	lab.level.call(&"begin_at_night")
	lab.level.call(&"cover", false, 0.0)
	await lab.wait(1.5)
	var hand: BridgeHand = story.hand
	var bridge: BridgeCollapse = story.collapse
	bridge._apply_state(BridgeCollapse.State.FALLING, 60.0)
	var stands: Vector3 = hand.edge() * Vector3(-0.4, 0.4, 3.0)
	lab.stand(lab.own, stands, hand.edge() * Vector3(0.0, 0.4, -4.0))
	story.friend.walk_bike(true)
	story._go(RiversideStory.ROUTE_OVER, 0.0, RiversideStory.Phase.CROSSING)
	story.friend.distance = story._place_on_route(BridgeHand.EDGE_AT.z - 4.0)
	story._is_edge_seen = true
	bridge._enter(BridgeCollapse.State.GONE, "", Vector3.ZERO, 0.0)
	await lab.frames(2)
	for index: int in SHOTS.size():
		while hand.seconds() < SHOTS[index]:
			await lab.get_tree().process_frame
			if not lab.has("names") and not lab.has("alone"):
				hand._hand.set_holding(lab.own, hand.seconds() > 0.7)
		await lab.shot("%02d_%.2f" % [index, SHOTS[index]])
		if index in [2, 3, 5]:
			var face: Vector3 = story.friend.skeleton().global_transform * story.friend.skeleton().get_bone_global_pose(story.friend.skeleton().find_bone("head")).origin + Vector3.UP * 0.08
			await lab.look_from("%02d_face" % index, face + hand.edge().basis * Vector3(-0.1, 0.5, 0.75), face, 40.0)


func _names(edge: Transform3D) -> void:
	story.set_physics_process(false)
	lab.stand(lab.own, edge * Vector3(-0.4, 0.0, 7.0), edge * Vector3(-0.9, 1.7, 0.0))
	var near: Player = lab.friend(edge * Vector3(-0.9, 0.05, 3.2), 2)
	near.set_physics_process(false)
	var far: Player = lab.friend(edge * Vector3(-1.05, 0.05, 1.4), 1, 3)
	far.set_physics_process(false)
	lab.own.camera().make_current()
	for aside: int in 3:
		far.global_position = edge * Vector3(-1.05 - aside * 0.6, 0.05, 1.4)
		await lab.wait(0.8)
		lab.look(lab.own, edge * Vector3(-0.9, 1.7, 0.0))
		await lab.frames(20)
		await lab.shot("names_%d" % aside)
