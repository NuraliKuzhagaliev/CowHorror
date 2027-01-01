extends GutTest
## The doors, lids and drawers of the farm have room: none goes through a wall, a neighbour or what stands before it, and one that cannot stand open
## together with another waits for it. The finer search is a tool: tools/farm/farm_faults.py.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
## A leaf may touch what it lies on, and at its hinge it turns in its frame (the box round it has the depth of its handle there too).
const SKIN: float = 0.035
const AT_THE_HINGE: float = 0.15
const STEPS: int = 5
## Things of the game that may lie before a leaf or are pushed by nobody: items, people.
const WORLD: int = 1

var _level: Node3D
var _furniture: Openables


func before_each() -> void:
	_level = add_child_autofree(LEVEL.instantiate()) as Node3D
	(_level.get(&"story") as Node).set_physics_process(false)
	(_level.get(&"scares") as Node).set_physics_process(false)
	_furniture = _level.furniture
	await wait_physics_frames(3)


func _part(id: String) -> Openables.Part:
	for part: Openables.Part in _furniture.parts:
		if part.id == id:
			return part
	fail_test("no piece '%s'" % id)
	return null


## What the leaf stands in, as it stands now.
func _stands_in(part: Openables.Part) -> Array[String]:
	var bounds: AABB = part.node.get_aabb()
	var from: Vector3 = bounds.position + Vector3.ONE * SKIN
	var to: Vector3 = bounds.end - Vector3.ONE * SKIN
	if absf(to.x) > absf(from.x):
		from.x += AT_THE_HINGE
	else:
		to.x -= AT_THE_HINGE
	var box: BoxShape3D = BoxShape3D.new()
	box.size = (to - from).max(Vector3.ONE * 0.004)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.margin = 0.0
	query.transform = part.node.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, (from + to) / 2.0)
	query.collision_mask = WORLD
	var without: Array[RID] = [part.body.get_rid()]
	query.exclude = without
	var found: Array[String] = []
	for hit: Dictionary in _level.get_world_3d().direct_space_state.intersect_shape(query, 8):
		var body: Node = hit["collider"] as Node
		if not body is CharacterBody3D and not body is RigidBody3D:
			found.append("%s/%s" % [body.get_parent().name, body.name])
	return found


func _sweep(with_the_others: bool) -> void:
	for part: Openables.Part in _furniture.parts:
		part.pose(1.0 if with_the_others and not Openables.WAITS.has(part.id) else 0.0)
	await wait_physics_frames(3)
	for part: Openables.Part in _furniture.parts:
		if part.kind != &"door" or with_the_others and Openables.WAITS.has(part.id):
			continue
		for step: int in range(1, STEPS + 1):
			part.pose(float(step) / STEPS)
			assert_eq(_stands_in(part), [] as Array[String], "%s at %d of %d" % [part.id, step, STEPS])


func test_no_door_goes_through_anything() -> void:
	await _sweep(false)


func test_no_door_goes_through_another_that_stands_open() -> void:
	await _sweep(true)


func test_the_cupboard_under_the_sink_waits_for_the_fridge() -> void:
	var fridge: Openables.Part = _part("house_fridge_a")
	var cupboard: Openables.Part = _part("house_sink_r_a")
	_furniture.set_open(cupboard, false)
	_furniture.set_open(fridge, true)
	assert_true(_furniture.is_in_the_way(cupboard))
	cupboard.prompt.interact(null)
	assert_eq(cupboard.state, Openables.State.SHUT, "it has no room")
	_furniture.set_open(fridge, false)
	await wait_seconds(0.9)
	assert_false(_furniture.is_in_the_way(cupboard))
	cupboard.prompt.interact(null)
	assert_eq(cupboard.state, Openables.State.OPEN)


func test_every_limit_and_every_wait_is_of_a_piece_that_is_there() -> void:
	for id: String in Openables.LIMITS:
		assert_almost_eq(absf(_part(id).reach), Openables.LIMITS[id], 0.01, id)
	for id: String in Openables.WAITS:
		_part(id)
		_part(Openables.WAITS[id])
