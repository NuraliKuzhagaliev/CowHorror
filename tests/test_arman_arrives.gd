extends GutTest
## Arman comes to the end of his ride by himself and gets off: nothing here moves him the last metres.

var _level: Node3D
var _story: RiversideStory
var _player: Player


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/riverside_road/riverside_road.tscn").instantiate())
	_player = load("res://game/player/player.tscn").instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_player.set_physics_process(false)
	_story = _level.story
	await wait_physics_frames(3)
	_level.cut_to_far()
	await wait_seconds(3.5)
	var bike: Vehicle = Vehicle.of_peer(1, get_tree())
	if bike != null:
		bike.request_exit()
	await wait_physics_frames(3)


## Puts the player down, lets him start the last `short` metres of the way and waits for him to get off.
func _arrives_with_the_player_at(local: Vector3, short: float) -> void:
	_player.global_position = RiversideKit.to_world(local) + Vector3.UP * 0.3
	_story.friend.distance = PathWalker.length(_story.on_ground(RiversideStory.ROUTE_FAR)) - short
	for tick: int in 900:
		if _story.phase == RiversideStory.Phase.SHOPPING:
			break
		await get_tree().physics_frame
	assert_eq(_story.phase, RiversideStory.Phase.SHOPPING, "he reached the station")
	assert_false(_story.friend.is_riding, "and got off his bike")


func test_he_gets_off_when_the_team_waits_at_the_parking() -> void:
	await _arrives_with_the_player_at(RiversideStory.PARKING, 12.0)


func test_he_gets_off_when_the_team_stopped_on_the_forecourt() -> void:
	await _arrives_with_the_player_at(Vector3(1570.0, 9.2, -80.0), 25.0)
