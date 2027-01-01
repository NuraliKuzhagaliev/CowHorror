extends GutTest
## The two of the first road at night (docs/SCARES.md, section 8): one of them an evening, for whoever rides, and who has nobody behind or beside them.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _road: Node3D


func before_each() -> void:
	_road = add_child_autofree(Node3D.new())


func _rider(peer: int, at: Vector3, speed: float = 5.0) -> Player:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Bike%d" % peer
	_road.add_child(bike)
	bike.set_physics_process(false)
	bike.global_position = at
	bike.speed = speed
	bike.occupants[0] = peer
	var made: Player = PLAYER.instantiate() as Player
	made.name = str(peer)
	_road.add_child(made)
	made.set_physics_process(false)
	made.global_position = at
	# As it is for everybody but the rider's own machine: only the seats of the bike tell who rides (`Player.ride`).
	assert_null(made.vehicle)
	return made


func _ask(card: Ambush, team: Array[Player], seconds: float) -> Player:
	var left: float = seconds
	while left > 0.0:
		var found: Player = card.whom(team, Ambushes.LOOK_EVERY)
		if found != null:
			return found
		left -= Ambushes.LOOK_EVERY
	return null


func test_the_hands_are_for_whoever_rides_last() -> void:
	var first: Player = _rider(1, Vector3(0.0, 0.0, -6.0))
	var last: Player = _rider(2, Vector3.ZERO)
	assert_eq(_ask(GuessWho.new(), [first, last], 4.0), last)
	assert_eq(_ask(GuessWho.new(), [first], 4.0), first, "one alone is the last as well")


func test_nobody_who_stands_or_walks() -> void:
	var slow: Player = _rider(1, Vector3.ZERO, 1.0)
	assert_null(_ask(GuessWho.new(), [slow], 4.0))
	assert_null(_ask(RidesBeside.new(), [slow], 4.0))
	slow.ride().occupants[0] = 0
	assert_null(_ask(GuessWho.new(), [slow], 4.0))


func test_the_other_rides_on_the_side_where_nobody_is() -> void:
	var one: Player = _rider(1, Vector3.ZERO)
	var left: Player = _rider(2, Vector3(-1.6, 0.0, 0.0))
	assert_eq(RidesBeside.free_side(one, [one, left] as Array[Player]), 1.0)
	assert_eq(RidesBeside.free_side(left, [one, left] as Array[Player]), -1.0)
	var right: Player = _rider(3, Vector3(1.6, 0.0, 0.0))
	assert_eq(RidesBeside.free_side(one, [one, left, right] as Array[Player]), 0.0)


func test_only_one_of_them_comes() -> void:
	var post: Ambushes = autofree(Ambushes.new())
	post.cards = [GuessWho.new(), RidesBeside.new()]
	var drawn: Dictionary[String, bool] = {}
	for turn: int in 60:
		post.draw_one()
		drawn[post.only] = true
	assert_eq(drawn.size(), 2, "another evening perhaps the other")
