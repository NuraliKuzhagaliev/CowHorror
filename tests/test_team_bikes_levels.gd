extends GutTest
## Every checkpoint with bikes (chapter 1 and the way into the farm) for one, two and four players: as many bikes as players,
## none left over, and one at hand for each (docs of the owner, 2027-01-01).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const RIVERSIDE: String = "res://levels/riverside_road/riverside_road.tscn"
const STEPPE: String = "res://levels/steppe_road/steppe_road.tscn"
const FARM: String = "res://levels/farmstead/farmstead.tscn"
const SIZES: Array[int] = [1, 2, 4]
## Nobody has further to their bike than this (metres).
const NEAR: float = 30.0

var _level: Node3D


func _build(path: String, size: int) -> void:
	_level = add_child_autofree((load(path) as PackedScene).instantiate()) as Node3D
	for peer: int in range(1, size + 1):
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(peer)
		player.position = (_level.get(&"spawn_point") as Vector3) + Vector3(0.8 * (peer - 1), 0.0, 0.0)
		_level.add_child(player)
	await wait_seconds(0.3)


func _drop() -> void:
	_level.free()
	_level = null
	await wait_process_frames(2)


func _check(where: String, size: int, at: Vector3) -> void:
	var standing: Array[Node] = get_tree().get_nodes_in_group(&"vehicles").filter(func(node: Node) -> bool: return (node as Vehicle).kind == Vehicle.Kind.BIKE)
	assert_eq(standing.size(), size, "%s with %d" % [where, size])
	for node: Node in standing:
		assert_lt((node as Vehicle).global_position.distance_to(at), NEAR, "%s with %d: %s at hand" % [where, size, node.name])
	gut.p("BIKES %s | players %d | bikes %d" % [where, size, standing.size()])


## The others are of no real machine: nobody brings them along.
func _bring_the_others(size: int) -> void:
	await wait_physics_frames(3)
	for peer: int in range(2, size + 1):
		(_level.get_node(NodePath(str(peer))) as Player).global_position = _own() + Vector3(0.8 * (peer - 1), 0.3, 0.0)


func _own() -> Vector3:
	return (_level.get_node(^"1") as Player).global_position


func test_the_river_the_night_the_station_and_the_bridge() -> void:
	for size: int in SIZES:
		for phase: int in [RiversideStory.Phase.GATHER, RiversideStory.Phase.FAR_RIDE, RiversideStory.Phase.TO_DOOR, RiversideStory.Phase.CROSSING]:
			await _build(RIVERSIDE, size)
			if phase != RiversideStory.Phase.GATHER:
				(_level.get(&"bikes") as TeamBikes).set_state({"used": 15})
				(_level.get(&"story") as RiversideStory).set_state({"phase": float(phase)})
				await _bring_the_others(size)
			await wait_seconds(1.6)
			_check("riverside %s" % RiversideStory.Phase.find_key(phase), size, _own())
			await _drop()


func test_the_steppe() -> void:
	for size: int in SIZES:
		for phase: int in [SteppeStory.Phase.SEAT, SteppeStory.Phase.MENDED, SteppeStory.Phase.AFTER, SteppeStory.Phase.REVEAL, SteppeStory.Phase.FIELD]:
			await _build(STEPPE, size)
			if phase != SteppeStory.Phase.SEAT:
				var story: SteppeStory = _level.get(&"story") as SteppeStory
				await wait_until(func() -> bool: return story.loss != null, 5.0)
				# As it was saved by a party of four whose bikes stand where they stopped.
				(_level.get(&"bikes") as TeamBikes).set_state({"used": 15})
				story.set_state({"phase": float(phase)})
				var at: Vector3 = SteppeKit.marker(_level.get(&"steppe") as Node3D, "marker_group_wait")
				for peer: int in range(1, size + 1):
					(_level.get_node(NodePath(str(peer))) as Player).global_position = at + Vector3(0.8 * peer, 0.5, 0.0)
			await wait_seconds(2.4)
			_check("steppe %s" % SteppeStory.Phase.find_key(phase), size, _own())
			await _drop()


func test_the_way_into_the_farm() -> void:
	for size: int in SIZES:
		await _build(FARM, size)
		await wait_seconds(1.6)
		_check("farm ARRIVE", size, _own())
		await _drop()
