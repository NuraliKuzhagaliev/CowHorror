extends N3TestBase
## The village level loads with its map, items and actors in the right places (SPEC 3.1).


func test_the_level_builds_with_every_actor() -> void:
	await _start(1)
	for node_name: String in ["UAZ", "Niva", "Zorka", "Bekov", "Sadykov", "PoliceTV", "PostZone", "TrailheadZone", "MoskvichFiller", "UAZ/FillerPad", "Story", "Attack", "ShopWindow", "ShopDoor"]:
		assert_not_null(_level.get_node_or_null(NodePath(node_name)), "missing %s" % node_name)
