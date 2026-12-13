extends GutTest
## The farm builds without errors and exposes the shells chapter 5 relies on.

const LEVEL: PackedScene = preload("res://levels/farm/farm.tscn")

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


func test_the_shells_exist_by_name() -> void:
	for node_name: String in ["PoliceCar", "KremenTruck", "GeneratorShed", "MachineryShed", "Gatehouse", "Gate", "FeedingBell", "WaterTower", "Silo"]:
		assert_not_null(_level.get_node_or_null(node_name), node_name)
