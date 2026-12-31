extends GutTest
## The quiet cards of chapter 1 (game/scares/cards): when each may come and when not, that it puts everything back, what of it
## stays for whoever comes later, and that a guest sees the same.

const RIVERSIDE: String = "res://levels/riverside_road/riverside_road.tscn"
const STEPPE: String = "res://levels/steppe_road/steppe_road.tscn"

var _level: Node3D
var _director: ScareDirector
var _own: Player
var _peers: TwoPeers


func before_each() -> void:
	ScareDirector.forget_the_evening()
	ScareDirector.rhythm.start_anew()


func after_each() -> void:
	ScareDirector.forget_the_evening()
	ScareDirector.rhythm.start_anew()
	if is_instance_valid(_peers):
		await _peers.close()


func _open(path: String) -> Node:
	_level = add_child_autofree((load(path) as PackedScene).instantiate()) as Node3D
	var story: Node = _level.get(&"story") as Node
	story.set_physics_process(false)
	_own = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_own.name = "1"
	_level.add_child(_own)
	_director = ScareDirector.of(_level)
	_director.set_physics_process(false)
	return story


func _stand(at: Vector3, look_at_point: Vector3) -> void:
	_own.global_position = at
	var to: Vector3 = look_at_point - at
	_own.rotation.y = atan2(-to.x, -to.z)
	_own.velocity = Vector3.ZERO
	_own.reset_physics_interpolation()
	# The eyes follow the body in its own step.
	await wait_physics_frames(3)
	await wait_process_frames(2)


func _ready_now(id: String) -> bool:
	return _director._cards[id].is_ready(_director._new_run(1, Transform3D.IDENTITY, 1))


## Runs it for so long, or to its end.
func _run(seconds: float) -> void:
	for step: int in int(seconds * 30.0):
		if _director._card == null:
			return
		_director._play(1.0 / 30.0)


func test_the_number_on_the_fridge_is_one_too_many_and_nobody_sees_it_come() -> void:
	var story: RiversideStory = _open(RIVERSIDE) as RiversideStory
	await wait_physics_frames(3)
	assert_eq([1, 2, 3, 4].map(FridgeNumber.number_for), [3, 4, 5, 6], "they, Arman, and one more")
	var glass: Vector3 = RiversideKit.to_world(FridgeNumber.TO)
	await _stand(RiversideKit.to_world(Vector3(1576.5, 9.2, -94.0)), RiversideKit.to_world(Vector3(1576.5, 9.2, -80.0)))
	story.phase = RiversideStory.Phase.TO_BRIDGE
	assert_false(_ready_now(FridgeNumber.ID))
	story.phase = RiversideStory.Phase.SHOPPING
	assert_true(_ready_now(FridgeNumber.ID))
	await _stand(_own.global_position, glass)
	assert_false(_ready_now(FridgeNumber.ID), "before their eyes nothing appears")
	_director.start(FridgeNumber.ID, 1)
	var mist: MeshInstance3D = _level.get_node_or_null(FridgeNumber.NODE_NAME) as MeshInstance3D
	assert_not_null(mist)
	_run(3.0)
	assert_true(is_instance_valid(mist), "it stays")
	var saved: Dictionary = _director.get_state()
	mist.free()
	_director.set_state(saved)
	assert_not_null(_level.get_node_or_null(FridgeNumber.NODE_NAME), "after a save too")
	for number: int in range(2, 7):
		var picture: Image = FridgeNumber.misted(number)
		var wet: int = 0
		for x: int in picture.get_width():
			for y: int in picture.get_height():
				wet += int(picture.get_pixel(x, y).is_equal_approx(FridgeNumber.WET) or picture.get_pixel(x, y).r < 0.1)
		assert_between(wet, 250, 2200, "one can read %d" % number)


func test_the_dog_growls_beside_them_and_sleeps_on() -> void:
	_open(RIVERSIDE)
	await wait_physics_frames(3)
	var dog: StrayDog = _level.get(&"dog") as StrayDog
	await _stand(dog.global_position + dog.global_basis.z * 8.0, dog.global_position)
	assert_false(_ready_now(DogGrowl.ID), "too far")
	await _stand(dog.global_position + dog.global_basis.z * 2.5, dog.global_position)
	assert_true(_ready_now(DogGrowl.ID))
	_director.start(DogGrowl.ID, 1)
	_run(2.0)
	assert_true(dog._walker.visible and not dog._sleeping.visible)
	assert_almost_eq((_director._run.place.origin * Vector3(1, 0, 1)).distance_to(_own.global_position * Vector3(1, 0, 1)), DogGrowl.BESIDE, 0.05)
	_run(20.0)
	assert_null(_director._card)
	assert_true(dog._sleeping.visible and not dog._walker.visible)
	dog._apply_state(StrayDog.State.FOLLOWING, dog.global_position, 0.0)
	assert_false(_ready_now(DogGrowl.ID), "it is up and with them")


func test_a_dog_that_is_fed_meanwhile_is_left_alone() -> void:
	_open(RIVERSIDE)
	await wait_physics_frames(3)
	var dog: StrayDog = _level.get(&"dog") as StrayDog
	await _stand(dog.global_position + dog.global_basis.z * 2.5, dog.global_position)
	_director.start(DogGrowl.ID, 1)
	_run(1.0)
	dog._apply_state(StrayDog.State.EATING, dog.global_position, 0.0)
	_run(0.2)
	assert_null(_director._card)
	assert_true(dog._walker.visible, "it eats, and is not put back to sleep")


func test_the_shadow_is_armans_and_leaves_nothing() -> void:
	var story: RiversideStory = _open(RIVERSIDE) as RiversideStory
	await wait_physics_frames(3)
	story.phase = RiversideStory.Phase.SHOPPING
	story.friend.place(RiversideKit.to_world(RiversideStory.WAY_TO_WAIT[2]), PI)
	var here: Vector3 = RiversideKit.to_world(Vector3(1577.4, 9.25, -101.4))
	await _stand(here, story.friend.global_position)
	assert_false(_ready_now(WindowShadow.ID), "they look at him")
	await _stand(here, RiversideKit.to_world(WindowShadow.WINDOW))
	assert_true(_ready_now(WindowShadow.ID))
	_director.start(WindowShadow.ID, 1)
	_run(3.0)
	assert_gt(((_level.get_node(^"FridgeGlare")) as SpotLight3D).light_energy, 1.0)
	_run(20.0)
	await wait_process_frames(2)
	assert_null(_level.get_node_or_null(^"FridgeGlare"))
	for node: Node in story.friend.find_children("*", "MeshInstance3D", true, false):
		assert_eq((node as MeshInstance3D).layers & FigureLight.LAYER, 0)
	story.friend.is_moving = true
	assert_false(_ready_now(WindowShadow.ID))


func _in_the_corn(act: FieldHunt.Act) -> SteppeStory:
	var story: SteppeStory = _open(STEPPE) as SteppeStory
	await wait_physics_frames(4)
	story.phase = SteppeStory.Phase.FIELD
	story.field.begin_in_the_lull()
	story.field.hunt.act = act
	story.field.hunt.is_away = act == FieldHunt.Act.LULL
	await _stand(story.field.ground(Vector2(185.0, 0.0)), story.field.ground(Vector2(200.0, 0.0)))
	return story


func test_the_corn_is_only_used_while_she_is_out_of_the_world() -> void:
	var story: SteppeStory = await _in_the_corn(FieldHunt.Act.LISTEN)
	for id: String in [CornLane.ID, CornFriend.ID]:
		assert_false(_ready_now(id), "she is there: every stalk that moves is hers")
	assert_true(story.scares_wait())
	story.field.hunt.act = FieldHunt.Act.LULL
	story.field.hunt.is_away = true
	assert_false(story.scares_wait())
	for id: String in [CornLane.ID, CornFriend.ID]:
		assert_true(_ready_now(id))
	await _stand(story.field.ground(Vector2(300.0, 0.0)), Vector3.ZERO)
	assert_false(_ready_now(CornLane.ID), "no corn there")


func test_the_lane_stops_a_metre_away() -> void:
	await _in_the_corn(FieldHunt.Act.LULL)
	_director.start(CornLane.ID, 1)
	var card: CornLane = _director._card as CornLane
	_run(CornLane.COMES_FOR)
	var tip: Vector2 = Vector2(card._way[0].x, card._way[0].y)
	assert_between(tip.distance_to(Vector2(_own.global_position.x, _own.global_position.z)), 0.9, 1.2 + CornLane.STEP)
	assert_lte(card._way.size(), WindSway.WAKES)
	_run(20.0)
	assert_null(_director._card)
	assert_true(card._way.is_empty())


func test_the_one_in_the_stalks_goes_when_it_is_found() -> void:
	await _in_the_corn(FieldHunt.Act.LULL)
	_director.start(CornFriend.ID, 1)
	assert_eq(CornFriend.clothes_of(_director._run), ArmanNpc.MODEL, "alone: his jacket")
	_run(2.0)
	var body: Node3D = _level.get_node(^"InTheStalks") as Node3D
	assert_eq(body.find_children("*", "Label3D", true, false).size(), 0, "no name")
	assert_eq(body.find_children("*", "CollisionShape3D", true, false).size(), 0, "nothing in the way")
	_own.global_position = body.global_position + Vector3(4.0, 0.0, 0.0)
	_run(CornFriend.GOES_FOR + 0.2)
	assert_null(_director._card)
	await wait_process_frames(2)
	assert_false(is_instance_valid(body))


## All of them are quiet, and none is a hit.
func test_none_of_them_is_loud() -> void:
	for card: ScareCard in [FridgeNumber.new(), DogGrowl.new(), WindowShadow.new(), CornLane.new(), CornFriend.new()] as Array[ScareCard]:
		assert_false(ScareRhythm.is_hit(card.kind), card.id)
		assert_false(card.has_hush)
	for sound: String in ["dog_growl", "corn_lane"]:
		for layer: Array in ScareSounds.TABLE[sound]:
			assert_lt(float(layer[1]), 0.0)


func test_a_guest_sees_the_same_and_one_who_comes_later_the_number() -> void:
	_peers = add_child_autofree(TwoPeers.new()) as TwoPeers
	var peers: TwoPeers = _peers
	await peers.open()
	var build: Callable = func(side: Node) -> void:
		var level: Node3D = Node3D.new()
		level.name = "Level"
		side.add_child(level)
		var director: ScareDirector = ScareDirector.create(level, null)
		director.add(FridgeNumber.new())
		var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
		player.name = "1"
		side.add_child(player)
		player.set_physics_process(false)
	for side: Node in [peers.host, peers.guest]:
		build.call(side)
	ScareDirector.of(peers.host.get_node(^"Level")).start(FridgeNumber.ID, 1)
	await wait_seconds(0.3)
	var here: Node3D = peers.host.get_node(^"Level/FridgeNumber") as Node3D
	var there: Node3D = peers.guest.get_node_or_null(^"Level/FridgeNumber") as Node3D
	assert_not_null(there)
	assert_almost_eq(there.global_position, here.global_position, Vector3.ONE * 0.01)
	await peers.join_late(build)
	await wait_seconds(0.4)
	assert_not_null(peers.late.get_node_or_null(^"Level/FridgeNumber"), "the scare is over, the number is there")


func test_a_light_finds_only_what_it_falls_on() -> void:
	await _in_the_corn(FieldHunt.Act.LULL)
	var eyes: Transform3D = _own.view_transform()
	var ahead: Vector3 = eyes.origin - eyes.basis.z * 10.0
	var team: Array[Player] = [_own]
	_own.flashlight.is_on = false
	assert_false(ScareCard.is_lit_by(team, ahead), "no light at all")
	_own.flashlight.is_on = true
	assert_true(ScareCard.is_lit_by(team, ahead))
	assert_false(ScareCard.is_lit_by(team, eyes.origin + eyes.basis.x * 10.0), "beside the beam")
	assert_false(ScareCard.is_lit_by(team, eyes.origin - eyes.basis.z * 40.0), "too far")
