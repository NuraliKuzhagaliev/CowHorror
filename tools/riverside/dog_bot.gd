extends "res://tools/qa/qa_bot.gd"
## The stray dog in the real game (not shipped): asleep, the hint without food, fed with dog food in the hands, then
## following, and never onto the broken bridge. Logs PASS/FAIL lines and shots.
##   godot --path . res://tools/riverside/dog_bot.tscn -- out=<folder> run=dog [host|join port=<n>]

const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
## The shop session's dog food, when it is in this build; else a stand-in with the same file name.
const FOOD_PATH: String = "res://game/items/data/dog_food.tres"
const STAND_IN: String = "res://game/items/data/chocolate.tres"

var _passed: int = 0
var _failed: int = 0


func _run() -> void:
	await click("MENU_SOLO")
	await wait(1.0)
	main.call(&"_go_to_level", 12)
	await wait_for(func() -> bool: return story() is RiversideStory and player() != null, 60.0, "riverside level")
	await wait(5.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	level().call(&"set_night", true)
	story().set_physics_process(false)
	var dog: StrayDog = level().get(&"dog") as StrayDog
	_check(dog != null and dog.state == StrayDog.State.SLEEPING, "the dog sleeps by the door")
	if dog == null:
		_result()
		return
	log_("dog at %s" % dog.global_position)
	var front: Vector3 = dog.global_position + dog.global_basis.z * 1.3 + Vector3.UP * 0.3
	teleport(front)
	await wait(0.5)
	look_at_point(dog.global_position + Vector3.UP * 0.2)
	await wait(0.5)
	shot("01_asleep")
	_check(_prompt() == "DOG_PROMPT_FEED", "feed prompt on the sleeping dog (%s)" % _prompt())
	await _hold_interact(2.2)
	_check(dog.state == StrayDog.State.SLEEPING, "empty hands: it sleeps on")
	var food: WorldItem = _give_food()
	await wait(0.5)
	look_at_point(dog.global_position + Vector3.UP * 0.2)
	await frames_(4)
	await _hold_interact(2.2)
	_check(dog.state == StrayDog.State.EATING, "fed: it gets up and eats")
	_check(not is_instance_valid(food) or food.state != WorldItem.State.HELD, "the food is gone from the hands")
	await wait(1.0)
	shot("02_eating")
	await wait(StrayDog.EAT_SECONDS)
	_check(dog.state == StrayDog.State.FOLLOWING, "then it follows")
	var start: Vector3 = player().global_position
	var away: Vector3 = start + Vector3(-18.0, 0.0, 6.0)
	await go([away], 1.5, true, Callable(), 15.0)
	await wait(3.0)
	var gap: float = dog.global_position.distance_to(player().global_position)
	log_("after the run the dog is %.1f m behind" % gap)
	_check(gap < 6.0, "it keeps up with a running player (%.1f m)" % gap)
	look_at_point(dog.global_position + Vector3.UP * 0.3)
	await frames_(4)
	shot("03_following")
	# The broken bridge is kept out by `stay_out`: a box of the same kind laid between the dog and the player here.
	var bridge: AABB = dog.stay_out
	var me: Vector3 = player().global_position
	dog.global_position = _ground(me + Vector3(0.0, 2.0, 12.0))
	dog.stay_out = AABB(me + Vector3(-6.0, -2.0, 3.0), Vector3(12.0, 6.0, 5.0))
	await wait(4.0)
	var inside: bool = dog.stay_out.has_point(dog.global_position + Vector3.UP * 0.5)
	var waited: float = dog.global_position.distance_to(me)
	log_("dog waits %.1f m away, in the box: %s" % [waited, inside])
	_check(not inside and waited > 7.0, "it stops at the edge of a place it may not go")
	look_at_point(dog.global_position + Vector3.UP * 0.3)
	await wait(0.5)
	shot("04_waits_at_edge")
	dog.stay_out = bridge
	_result()


func _ground(at: Vector3) -> Vector3:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 20.0, 1)
	var hit: Dictionary = player().get_world_3d().direct_space_state.intersect_ray(query)
	return hit["position"] as Vector3 if not hit.is_empty() else at


func _give_food() -> WorldItem:
	var data: ItemData
	if ResourceLoader.exists(FOOD_PATH):
		data = load(FOOD_PATH) as ItemData
	else:
		data = (load(STAND_IN) as ItemData).duplicate() as ItemData
		data.take_over_path(FOOD_PATH)
		log_("no dog_food.tres in this build: a stand-in is used")
	var item: WorldItem = WORLD_ITEM.instantiate() as WorldItem
	item.name = "DogFood"
	item.data = data
	item.position = player().global_position + Vector3.UP * 0.6
	level().add_child(item)
	player().inventory.pick_up(item)
	return item


func _hold_interact(seconds: float) -> void:
	key(&"interact", true)
	await wait(seconds)
	key(&"interact", false)
	await wait(0.3)


func _check(ok: bool, what: String) -> void:
	if ok:
		_passed += 1
		log_("PASS " + what)
	else:
		_failed += 1
		log_("FAIL " + what)
		shot("fail_" + what.left(24).replace(" ", "_"))


func _result() -> void:
	log_("RESULT %d passed, %d failed" % [_passed, _failed])
