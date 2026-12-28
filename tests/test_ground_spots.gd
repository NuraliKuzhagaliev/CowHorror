extends GutTest
## Everything stands on the ground (GroundSpots): one spot for each body near, none for who rides, hides or stands on her
## claws, and the spot of a falling thing comes to meet it.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _spots: GroundSpots


func before_each() -> void:
	_level = add_child_autofree(Node3D.new()) as Node3D
	Graybox.box(_level, Vector3(40.0, 0.2, 40.0), Vector3(0.0, -0.1, 0.0), Color.GRAY)
	_spots = GroundSpots.create(_level)
	_spots.set_process(false)


func _player(at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = at
	_level.add_child(player)
	return player


func test_one_spot_for_each_body_and_never_two() -> void:
	var player: Player = _player(Vector3(0.0, 0.05, 0.0))
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.position = Vector3(2.0, 0.2, 0.0)
	_level.add_child(bike)
	await wait_physics_frames(2)
	for look: int in 3:
		_spots.look_round(Vector3.ZERO)
	assert_eq(_spots.count(), 2)
	assert_eq(_spots.get_child_count(), 2)
	player.respawn(Vector3(1.0, 0.1, 1.0))
	_spots.look_round(Vector3.ZERO)
	assert_eq(_spots.count(), 2, "coming back to life makes no second one")
	bike.free()
	_spots._process(0.1)
	_spots.look_round(Vector3.ZERO)
	assert_eq(_spots.count(), 1, "what is gone leaves none")
	_spots.look_round(Vector3(GroundSpots.NEAR + 10.0, 0.0, 0.0))
	assert_eq(_spots.count(), 0, "nor what is far")


func test_a_thing_in_a_pocket_has_no_spot() -> void:
	var player: Player = _player(Vector3(0.0, 0.05, 0.0))
	var item: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
	item.data = ItemCatalog.data(ItemCatalog.FLASHLIGHT)
	item.position = Vector3(0.5, 0.2, 0.0)
	_level.add_child(item)
	await wait_physics_frames(2)
	_spots.look_round(Vector3.ZERO)
	assert_true(_spots.spot_of(item) != null)
	player.inventory.pick_up(item)
	await wait_physics_frames(2)
	_spots.look_round(Vector3.ZERO)
	assert_false(_spots.spot_of(item) != null)


func test_the_spot_of_a_falling_thing_comes_to_meet_it() -> void:
	var item: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
	item.data = ItemCatalog.data(ItemCatalog.FLASHLIGHT)
	item.position = Vector3(0.0, 1.8, 0.0)
	_level.add_child(item)
	item.freeze = true
	await wait_physics_frames(2)
	_spots.look_round(Vector3.ZERO)
	var spot: Decal = _spots.spot_of(item)
	_spots._follow_item(item, spot)
	var high: float = spot.modulate.a
	assert_almost_eq(spot.global_position.y, 0.0, 0.02, "it lies on the floor")
	item.global_position.y = 0.1
	_spots._follow_item(item, spot)
	assert_gt(spot.modulate.a, high * 3.0, "darker the nearer it comes")
	item.global_position.y = GroundSpots.FALLS_FROM + 3.0
	_spots._follow_item(item, spot)
	assert_false(spot.visible, "far over the ground it has none")


func test_no_more_than_the_renderer_is_asked_for() -> void:
	for index: int in GroundSpots.MOST + 12:
		var cow: Node3D = Node3D.new()
		cow.add_to_group(&"herd_cows")
		cow.position = Vector3(index * 0.2, 0.0, 0.0)
		_level.add_child(cow)
	_spots.look_round(Vector3.ZERO)
	assert_eq(_spots.count(), GroundSpots.MOST)
