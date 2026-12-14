extends GutTest
## The real chapter 2 level builds and exposes the nodes the story relies on.

const LEVEL: PackedScene = preload("res://levels/n2_farm/n2_farm.tscn")

var _level: Node3D


func before_all() -> void:
	SeedService.seed_value = 4242
	add_child(NoiseSystem.new())
	add_child(DeathDirector.new())
	add_child(Notebook.new())
	_level = LEVEL.instantiate()
	add_child(_level)
	await wait_physics_frames(3)


func after_all() -> void:
	_level.free()


func test_the_level_builds_its_modules() -> void:
	for node_name: String in ["Compound", "House", "Field", "Repair", "Monsters", "Escape", "Chase", "Story", "Narrator"]:
		assert_not_null(_level.get_node_or_null(node_name), node_name)


func test_the_car_and_the_repair_points_exist() -> void:
	assert_not_null(_level.get_node_or_null("Uaz"))
	for step: int in N2Repair.POINT_AT:
		assert_not_null(_level.get_node_or_null("Step%d" % step), "step %d" % step)


func test_the_four_checkpoints_exist() -> void:
	assert_eq(_level.checkpoints.size(), 4)
