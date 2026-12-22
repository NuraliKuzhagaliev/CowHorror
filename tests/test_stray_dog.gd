extends GutTest
## The stray dog at the petrol station (StrayDog): its pace by distance, what counts as dog food, and that it lies asleep
## by the shop door when the level starts; that it keeps up with a bike, goes the way they went, comes up again behind them
## when it is left behind, and runs ahead of the hunt to the corn, where it stays and whines (playtest of 2026-12-23,
## change 7). The whole feed-and-follow run is the bot: tools/riverside/dog_bot.tscn.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEPPE: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const DT: float = 1.0 / 60.0
const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")


func test_pace_by_distance() -> void:
	assert_eq(StrayDog.pace_for(1.0), 0.0, "close enough: it stays")
	assert_eq(StrayDog.pace_for(4.0), StrayDog.WALK)
	assert_gt(StrayDog.pace_for(8.0), StrayDog.WALK, "faster the further behind")
	assert_eq(StrayDog.pace_for(40.0), StrayDog.RUN)
	var bike: float = RiversideStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
	assert_almost_eq(StrayDog.pace_for(StrayDog.HEEL, bike), bike, 0.01, "with a bike at its heel's length")
	assert_gt(StrayDog.pace_for(10.0, bike), bike + 2.0, "and catching up behind it")
	assert_lt(StrayDog.pace_for(1.0, bike), bike, "never past it")


func test_only_dog_food_wakes_it() -> void:
	assert_false(StrayDog.is_food(null))
	var item: WorldItem = WorldItem.new()
	item.data = (load("res://game/items/data/chocolate.tres") as ItemData)
	assert_false(StrayDog.is_food(item), "a chocolate bar is not dog food")
	var food: ItemData = ItemData.new()
	food.take_over_path("res://game/items/data/" + StrayDog.FOOD_FILE)
	item.data = food
	assert_true(StrayDog.is_food(item))
	item.free()


func test_it_sleeps_by_the_door_at_the_start() -> void:
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child_autofree(level)
	await wait_physics_frames(2)
	var dog: StrayDog = level.get(&"dog") as StrayDog
	assert_not_null(dog)
	assert_eq(dog.state, StrayDog.State.SLEEPING)
	var walker: Node3D = dog.get_node(^"Walker") as Node3D
	assert_false(walker.visible, "the standing dog is hidden while it sleeps")
	for part: String in ["Body", "Head", "Tail", "LegFL", "LegFR", "LegBL", "LegBR"]:
		assert_not_null(walker.find_child(part, true, false), "%s moves on its own" % part)
	assert_eq(dog.get_state()["fed"], false)
	dog.set_state({"fed": true})
	assert_eq(dog.state, StrayDog.State.FOLLOWING, "a checkpoint after the feeding: it is up and with them")


# ---- on open ground ------------------------------------------------------------------------------------

func _ground(at: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	add_child_autofree(body)
	body.global_position = at


func _player(at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.set_physics_process(false)
	player.global_position = at
	return player


func _fed_dog(at: Vector3) -> StrayDog:
	var place: Node3D = add_child_autofree(Node3D.new()) as Node3D
	var dog: StrayDog = StrayDog.join(place, at, PI)
	dog._apply_state(StrayDog.State.FOLLOWING, at, PI)
	return dog


func test_it_keeps_up_with_a_bike() -> void:
	_ground(Vector3(0.0, -0.5, 0.0), Vector3(30.0, 1.0, 400.0))
	var player: Player = _player(Vector3(0.0, 0.0, 100.0))
	var dog: StrayDog = _fed_dog(Vector3(1.0, 0.0, 104.0))
	var pace: float = RiversideStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD
	var furthest: float = 0.0
	for frame: int in 60 * 15:
		player.global_position.z -= pace * DT
		await get_tree().physics_frame
		if frame > 180:
			furthest = maxf(furthest, dog.global_position.distance_to(player.global_position))
	assert_lt(furthest, 5.0, "right behind them the whole way")
	assert_almost_eq(dog.global_position.y, 0.0, 0.1, "on its feet")


## A narrow deck with a corner over a drop: it goes the way they went and not straight across.
func test_it_goes_over_a_bridge_the_way_they_went() -> void:
	_ground(Vector3(0.0, -0.5, 0.0), Vector3(2.0, 1.0, 30.0))
	_ground(Vector3(14.0, -0.5, -14.0), Vector3(30.0, 1.0, 2.0))
	var player: Player = _player(Vector3(0.0, 0.0, 10.0))
	var dog: StrayDog = _fed_dog(Vector3(0.0, 0.0, 13.0))
	var lowest: float = 0.0
	for frame: int in 60 * 14:
		var gone: float = frame * DT * 4.0
		player.global_position = Vector3(0.0, 0.0, 10.0 - gone) if gone < 24.0 else Vector3(minf(gone - 24.0, 24.0), 0.0, -14.0)
		await get_tree().physics_frame
		lowest = minf(lowest, dog.global_position.y)
		assert_true(absf(dog.global_position.x) < 1.2 or absf(dog.global_position.z + 14.0) < 1.2, "on the deck at %s" % dog.global_position)
	assert_gt(lowest, -0.1)
	assert_lt(dog.global_position.distance_to(player.global_position), 4.0, "and is over with them")


func test_left_behind_it_comes_up_again_behind_them_unseen() -> void:
	_ground(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0))
	var player: Player = _player(Vector3(0.0, 0.0, 0.0))
	var dog: StrayDog = _fed_dog(Vector3(3.0, 0.0, 3.0))
	await wait_physics_frames(5)
	# A checkpoint or a cut has put them far away; they look towards -Z.
	player.global_position = Vector3(120.0, 0.0, -120.0)
	await wait_physics_frames(3)
	var team: Array[Player] = [player]
	assert_true(await wait_until(func() -> bool: return dog.global_position.distance_to(player.global_position) < 30.0, 3.0))
	assert_false(CowSight.is_watched(team, dog.global_position), "nobody sees it come")
	assert_true(await wait_until(func() -> bool: return dog.global_position.distance_to(player.global_position) < 4.0, 8.0), "then it is with them")


func test_in_the_hunt_it_runs_ahead_and_waits_whining() -> void:
	_ground(Vector3(0.0, -0.5, 0.0), Vector3(200.0, 1.0, 200.0))
	_player(Vector3.ZERO)
	var dog: StrayDog = _fed_dog(Vector3(1.0, 0.0, 2.0))
	var hunted: Array[bool] = [false]
	dog.escape = [Vector3(1.0, 0.0, 2.0), Vector3(40.0, 0.0, 2.0), Vector3(44.0, 0.0, 12.0)]
	dog.danger = func() -> bool: return hunted[0]
	await wait_physics_frames(3)
	assert_eq(dog.state, StrayDog.State.FOLLOWING)
	hunted[0] = true
	assert_true(await wait_until(func() -> bool: return dog.state == StrayDog.State.WAITING, 8.0), "it gets to the end")
	assert_lt(dog.global_position.distance_to(dog.escape[-1]), 1.0)
	await wait_physics_frames(20)
	assert_not_null(dog._voice.stream, "and is heard")
	assert_true(dog._sitting)
	hunted[0] = false
	await wait_physics_frames(3)
	assert_eq(dog.state, StrayDog.State.FOLLOWING, "they start again: it is with them again")


func test_the_river_road_has_the_fed_dog_only() -> void:
	var level: Node3D = STEPPE.instantiate() as Node3D
	add_child_autofree(level)
	await wait_physics_frames(3)
	var dog: StrayDog = level.get_node(^"StrayDog") as StrayDog
	assert_false((dog.get_node(^"Walker") as Node3D).visible, "never fed: it is not here")
	assert_eq(dog._feed.collision_layer, 0, "and nothing to feed")
	dog.set_state({"fed": true})
	assert_true((dog.get_node(^"Walker") as Node3D).visible)
	assert_eq(dog.escape.size(), 4)
	# Its way out lies on the ground and ends beside the way into the corn, not on it.
	for point: Vector3 in dog.escape:
		assert_lt(absf(dog._ground_under(point, INF) - point.y), 2.5, "ground at %s" % point)
	gut.p("escape %s" % dog.escape)
	var entry: Vector3 = SteppeKit.marker(level.get(&"steppe") as Node3D, "trigger_field_enter")
	assert_between(dog.escape[-1].distance_to(entry), 4.0, 8.0)
