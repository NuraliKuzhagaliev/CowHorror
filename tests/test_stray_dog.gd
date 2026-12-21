extends GutTest
## The stray dog at the petrol station (StrayDog): its pace by distance, what counts as dog food, and that it lies asleep
## by the shop door when the level starts. The whole feed-and-follow run is the bot: tools/riverside/dog_bot.tscn.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")


func test_pace_by_distance() -> void:
	assert_eq(StrayDog.pace_for(1.0), 0.0, "close enough: it stays")
	assert_eq(StrayDog.pace_for(4.0), StrayDog.WALK)
	assert_eq(StrayDog.pace_for(8.0), StrayDog.TROT)
	assert_eq(StrayDog.pace_for(30.0), StrayDog.RUN)
	assert_eq(StrayDog.pace_for(StrayDog.LOST + 1.0), 0.0, "too far: it sits and waits")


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
	assert_true(dog.stay_out.has_volume(), "the broken bridge is kept out")
