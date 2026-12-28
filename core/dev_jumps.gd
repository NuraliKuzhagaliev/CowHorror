class_name DevJumps
extends RefCounted
## Every checkpoint of the game as a save made up on the spot, for the developer panel: the story goes on from there as
## after a reload. What the team would have carried or filmed on the way is not in it (docs/DEV_MODE.md).

## Checkpoint, chapter, level, the state of the level's "Story" node and where the team stands.
const FARM_PARTS: Array[FarmsteadRules.Step] = [
	FarmsteadRules.Step.FUEL, FarmsteadRules.Step.BATTERY, FarmsteadRules.Step.BELT, FarmsteadRules.Step.KEYS, FarmsteadRules.Step.JACK_DOWN,
]
## Where the artist's markers spawn_loc03, marker_group_wait and marker_tree_evidence stand (tests/test_dev_mode.gd compares).
const STEPPE_ROAD: Vector3 = Vector3(-300.0, 6.4, 1.6)
const STEPPE_WAIT: Vector3 = Vector3(171.0, 7.1, -4.4)
const STEPPE_TREE: Vector3 = Vector3(179.0, 6.8, 16.5)
## And trigger_field_enter, the first of the corn.
const STEPPE_CORN: Vector3 = Vector3(293.1, 1.6, 41.6)


static func all() -> Array[Dictionary]:
	return _riverside() + _steppe() + _farm() + _village() + _forest()


static func find(id: String) -> Dictionary:
	for save: Dictionary in all():
		if save["checkpoint_id"] == id:
			return save
	return {}


static func _riverside() -> Array[Dictionary]:
	var level: int = RiversideStory.LEVEL_INDEX
	return [
		_save("cp1_0", 1, level, RiversideStory.Phase.RIDE, RiversideKit.SPAWN + Vector3.UP * 0.4),
		_save("cp1_1", 1, level, RiversideStory.Phase.FAR_RIDE, RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL) + Vector3.UP * 0.4),
		_save("cp1_1_c", 1, level, RiversideStory.Phase.TO_DOOR, RiversideKit.to_world(RiversideStory.IN_THE_YARD) + Vector3.UP * 0.3),
		_save("cp1_1_b", 1, level, RiversideStory.Phase.CROSSING, RiversideKit.to_world(RiversideStory.BEFORE_BRIDGE + Vector3(-2.5, 0.4, -2.0))),
	]


static func _steppe() -> Array[Dictionary]:
	var level: int = SteppeStory.LEVEL_INDEX
	return [
		_save("cp1_2", 1, level, SteppeStory.Phase.RIDE, STEPPE_ROAD),
		_save("cp1_3", 1, level, SteppeStory.Phase.MENDED, STEPPE_WAIT),
		_save("cp1_4", 1, level, SteppeStory.Phase.AFTER, STEPPE_TREE),
		_save("cp1_5", 1, level, SteppeStory.Phase.REVEAL, STEPPE_WAIT),
		_save(SteppeStory.FIELD_CHECKPOINT, 1, level, SteppeStory.Phase.FIELD, STEPPE_CORN),
	]


static func _farm() -> Array[Dictionary]:
	var level: int = FarmsteadStory.LEVEL_INDEX
	var by_truck: Vector3 = FarmsteadStory.SPAWN_BY_TRUCK
	var saves: Array[Dictionary] = [_save(FarmsteadStory.CP_SEARCH, 2, level, FarmsteadStory.Phase.SEARCH, by_truck)]
	for parts: int in range(1, FARM_PARTS.size() + 1):
		var phase: FarmsteadStory.Phase = FarmsteadStory.Phase.CAPTURE if parts == FARM_PARTS.size() else FarmsteadStory.Phase.SEARCH
		saves.append(_with_parts(_save("cp2_%d" % parts, 2, level, phase, by_truck), parts))
	saves.append(_with_parts(_save(FarmUnderground.CP_BASEMENT, 2, level, FarmsteadStory.Phase.BASEMENT, FarmUnderground.SPAWN_BELOW), FARM_PARTS.size()))
	saves.append(_with_parts(_save(FarmUnderground.CP_KEY, 2, level, FarmsteadStory.Phase.KEY, by_truck), FARM_PARTS.size()))
	saves.append(_with_parts(_save(FarmsteadStory.CP_START, 2, level, FarmsteadStory.Phase.START, by_truck), FARM_PARTS.size()))
	return saves


static func _village() -> Array[Dictionary]:
	var level: int = Chapters.level_index(3)
	return [
		_save("cp3_1", 3, level, N3Rules.Phase.REFUEL, N3Rules.SPAWN_PLAYERS),
		_save("cp3_2", 3, level, N3Rules.Phase.POST, N3Post.at(0.0, 2.0, 0.5)),
		_save("cp3_3", 3, level, N3Rules.Phase.WALK_OUT, N3Post.at(0.0, 2.0, 0.5)),
	]


static func _forest() -> Array[Dictionary]:
	var level: int = Chapters.level_index(4)
	return [
		_save("cp4_1", 4, level, N4Story.Phase.CCTV, Vector3(0.0, 0.3, -262.0)),
		_save("cp4_2", 4, level, N4Story.Phase.POWER_ON, Vector3(0.0, 0.3, -250.0)),
	]


static func _with_parts(save: Dictionary, count: int) -> Dictionary:
	var steps: Array = FARM_PARTS.slice(0, count)
	if steps.has(FarmsteadRules.Step.JACK_DOWN):
		steps.append_array([FarmsteadRules.Step.JACK_UP, FarmsteadRules.Step.NUTS, FarmsteadRules.Step.WHEEL_ON])
	(save["world"] as Dictionary)["Pickup"] = {"covered": false, "steps": steps}
	return save


static func _save(id: String, chapter: int, level: int, phase: int, spawn: Vector3) -> Dictionary:
	# The fear bar is on from the bridge onwards.
	var story: Dictionary = {String(StressDirector.FLAG_REVEALED): true} if level != RiversideStory.LEVEL_INDEX else {}
	return {
		"save_version": SaveData.VERSION, "chapter": chapter, "level_index": level, "checkpoint_id": id,
		"seed": SeedService.seed_value, "spawn": [spawn.x, spawn.y, spawn.z], "world": {"Story": {"phase": phase}},
		"director": {}, "inventories": {}, "notebook": {"objective": "", "entries": []},
		"flags": {"chapter": chapter, "evidence": [], "story": story, "deaths": 0}, "play_time_s": 0,
	}
