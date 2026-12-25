extends GutTest
## The man at the station's till: he stands behind the counter facing the customer, is reached with E over it,
## talks, and his right hand comes down on the till's keys.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _cashier: CashierNpc
var _player: Player


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(6)
	_cashier = _level.story.cashier
	_level.story.set_physics_process(false)
	_level.set_physics_process(false)
	# He is at the till: how he comes to the till is in test_station_shop.
	_level.story.scare.skip()
	await wait_physics_frames(2)


func after_all() -> void:
	_player.free()
	_level.free()


func test_he_faces_the_customer_and_the_placeholder_is_gone() -> void:
	var station: Node3D = _level.get_node(^"RiversideFar") as Node3D
	assert_false((station.find_child("npc_cashier_placeholder", true, false) as Node3D).visible)
	var customer: Vector3 = station.to_global(Vector3(1580.6, 9.19, -100.35))
	var to_customer: Vector3 = (customer - _cashier.global_position).normalized()
	assert_gt(_cashier.global_basis.z.dot(to_customer), 0.9)
	assert_almost_eq(RiversideKit.to_model(_cashier.global_position).x, RiversideStory.CASHIER_AT.x, 0.05)
	assert_eq(_cashier.animation.current_animation, "cashier_idle")


## The map's own till was moved under his hand: it stands on the counter and its top is at his finger.
func test_the_maps_till_stands_under_his_finger() -> void:
	assert_not_null(_cashier.register)
	var box: AABB = _cashier.register.global_transform * _cashier.register.mesh.get_aabb()
	var floor_height: float = _cashier.global_position.y - CashierNpc.STEP
	assert_almost_eq(box.position.y - floor_height, 0.99, 0.03, "on the counter")
	var finger: Vector3 = _cashier.to_global(CashierNpc.PRESS_POINT)
	assert_between(finger.y - box.position.y - CashierNpc.TILL_KEYS, -0.01, 0.045, "the finger comes down to the keys")
	assert_true(box.has_point(Vector3(finger.x, box.get_center().y, finger.z)), "the finger is over the till")
	var station: Node3D = _level.get_node(^"RiversideFar") as Node3D
	var props: MeshInstance3D = station.find_child("azs_interior_props*", true, false) as MeshInstance3D
	var left: int = 0
	for surface: int in props.mesh.get_surface_count():
		for point: Vector3 in props.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			var at: Vector3 = station.to_local(props.to_global(point))
			if CashierNpc.TILL_AT.has_point(at):
				left += 1
	assert_eq(left, 0, "nothing of the till is left at its old place")


func test_the_hand_comes_down_on_the_keys() -> void:
	var skeleton: Skeleton3D = _cashier.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_cashier.animation.play(CashierNpc.CLIP_COUNTER)
	_cashier.animation.seek(CashierNpc.PRESS_AT, true)
	skeleton.force_update_all_bone_transforms()
	var knuckle: Vector3 = _cashier.to_local(
		(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("fingers.R"))).origin)
	assert_lt(knuckle.distance_to(CashierNpc.PRESS_POINT), 0.07, str(knuckle))
	_cashier.animation.play(CashierNpc.CLIP_IDLE)


## Over the whole press the hand comes to the till from above: neither knuckle nor fingertip goes into it.
func test_the_hand_never_goes_through_the_till() -> void:
	var skeleton: Skeleton3D = _cashier.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var box: AABB = _cashier.register.global_transform * _cashier.register.mesh.get_aabb()
	box.size.y = CashierNpc.TILL_KEYS
	box = box.grow(-0.015)
	_cashier.animation.play(CashierNpc.CLIP_COUNTER)
	var through: PackedStringArray = []
	for step: int in 49:
		_cashier.animation.seek(step * 0.05, true)
		skeleton.force_update_all_bone_transforms()
		var wrist: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand.R"))).origin
		var knuckle: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("fingers.R"))).origin
		var tip: Vector3 = knuckle + (knuckle - wrist).normalized() * 0.06
		if box.has_point(wrist) or box.has_point(knuckle) or box.has_point(tip):
			through.append("%.2f s" % (step * 0.05))
	assert_eq(through.size(), 0, ", ".join(through))
	_cashier.animation.play(CashierNpc.CLIP_IDLE)


func test_the_customer_reaches_him_with_the_use_ray() -> void:
	var station: Node3D = _level.get_node(^"RiversideFar") as Node3D
	var eye: Vector3 = station.to_global(Vector3(1580.9, 10.8, -100.2))
	var chest: Vector3 = _cashier.global_position + Vector3.UP * 1.35
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		eye, eye + (chest - eye).normalized() * 2.2, 5, [_player.get_rid()])
	var hit: Dictionary = _level.get_world_3d().direct_space_state.intersect_ray(query)
	assert_false(hit.is_empty())
	assert_eq(hit.get("collider"), _cashier.get_node(^"TalkZone"))


func test_he_answers_two_questions_and_then_wants_them_out() -> void:
	var use: Interactable = _cashier.get_node(^"TalkZone/Interactable") as Interactable
	_level.story.talk.stop()
	for answer: String in ["S5_NOTHING_LEFT", "S5_OLD_PAPER", "S5_GET_OUT", "S5_GET_OUT"]:
		_level.story.narrator.heard.clear()
		use.interact(_player)
		use.interact(_player)
		for step: int in 200:
			_level.story.talk.tick(0.1, _player.global_position)
		assert_eq(_level.story.narrator.heard.back(), answer)
		assert_eq(_level.story.narrator.heard.count(answer), 1, "no new line over the old one")
		await wait_seconds(3.9)
		assert_eq(_cashier.animation.current_animation, "cashier_idle")

## He alone goes through the STAFF ONLY gate: it swings open before him and shuts behind him, and stays shut for a player.
func test_the_staff_gate_opens_for_him_and_holds_the_players_back() -> void:
	var scare: CashierScare = _level.story.scare
	var station: Node3D = _level.get_node(^"RiversideFar") as Node3D
	assert_eq(scare.gate_share(0.0), 0.0)
	assert_almost_eq(scare.gate_share(scare._gate_along), 1.0, 0.01)
	assert_eq(scare.gate_share(PathWalker.length(scare._walk)), 0.0)
	var closed: Basis = scare._gate.basis
	scare._swing_gate(1.0)
	assert_gt(absf(angle_difference(closed.get_euler().y, scare._gate.basis.get_euler().y)), 1.5)
	await wait_physics_frames(2)
	for at_height: float in [9.6, 10.8]:
		var through: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			station.to_global(Vector3(1581.6, at_height, -102.95)), station.to_global(Vector3(1582.9, at_height, -102.76)), 1)
		assert_false(_level.get_world_3d().direct_space_state.intersect_ray(through).is_empty(), "shut at %.1f" % at_height)
	scare._swing_gate(0.0)
	assert_true(scare._gate.basis.is_equal_approx(closed))


## Nothing of the shop stands in his way round to the till.
func test_his_way_to_the_till_is_clear() -> void:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = 0.24
	body.height = 1.5
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	var way: PackedVector3Array = _level.story.scare._walk
	for step: int in int(PathWalker.length(way) / 0.2):
		var at: Vector3 = PathWalker.point_at(way, step * 0.2)
		query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.95)
		for hit: Dictionary in _level.get_world_3d().direct_space_state.intersect_shape(query):
			var what: Node = hit["collider"] as Node
			var is_gate: bool = Vector2(RiversideKit.to_model(at).x - 1582.2, RiversideKit.to_model(at).z + 102.85).length() < 0.6
			assert_true(what == _cashier or is_gate, "%s at %s" % [what.name, RiversideKit.to_model(at)])
