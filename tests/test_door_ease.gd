extends GutTest
## A door eased open (DoorEase): a tap is what it was, a hand that stays brings the leaf slowly and silently, it stays
## where it is left, and it cries at one place unless the hand rests there. A guest's hand: test_door_ease_two_peers.gd.

const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _noise: NoiseSystem
var _heard: Array[float] = []
var _door: Door
var _player: Player
var _use: Interactable


func before_each() -> void:
	_heard.clear()
	_noise = add_child_autofree(NoiseSystem.new()) as NoiseSystem
	_noise.noise_made.connect(func(_at: Vector3, radius: float, kind: NoiseSystem.Kind, _source: int) -> void:
		if kind == NoiseSystem.Kind.DOOR:
			_heard.append(radius))
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new()) as StaticBody3D
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(100.0, 1.0, 100.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_door = DOOR.instantiate() as Door
	_door.name = _named(0.5, 0.62)
	_door.position = Vector3(-0.49, 0.0, -0.85)
	(add_child_autofree(Node3D.new()) as Node3D).add_child(_door)
	_use = _door.get_node(^"%Interactable") as Interactable
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = Vector3(0.12, 0.05, 0.0)
	add_child_autofree(_player)
	await wait_physics_frames(5)


func after_each() -> void:
	Input.action_release(&"interact")
	Input.action_release(&"move_back")


## A name whose door cries between these shares of the way.
func _named(from: float, to: float) -> String:
	for i: int in 500:
		var share: float = lerpf(DoorEase.CRIES_FROM, DoorEase.CRIES_TO, ("Door%d" % i).hash() % 1000 / 999.0)
		if share >= from and share <= to:
			return "Door%d" % i
	return "Door"


func _off() -> float:
	return rad_to_deg(absf(_door.lean()))


func _loudest() -> float:
	return 0.0 if _heard.is_empty() else float(_heard.max())


## The hand holds on until the wood tightens. Returns whether it did.
func _hold_until_tight() -> bool:
	_use.ease_by(_player, DoorEase.Way.ON)
	for frame: int in 400:
		await wait_physics_frames(1)
		if _door.easing.is_tight:
			return true
	return false


func test_a_tap_swings_it_no_later_than_before_and_as_loud() -> void:
	assert_eq((_player.get_node(^"%Interactor") as Interactor).focus, _use, "he looks at the door")
	Input.action_press(&"interact")
	await wait_physics_frames(6)
	Input.action_release(&"interact")
	var frames: int = 6
	while _off() < 0.05 and frames < 60:
		await wait_physics_frames(1)
		frames += 1
	assert_lt(frames, roundi(Door.HAND_SECONDS * 60.0) + 6, "it gives when the hand is there")
	await wait_seconds(0.9)
	assert_almost_eq(_off(), 100.0, 0.5)
	assert_true(_door.is_wide())
	assert_eq(_loudest(), NoiseSystem.DOOR_RADIUS)


func test_kept_down_the_leaf_comes_slowly_stays_where_it_is_left_and_nobody_hears_it() -> void:
	Input.action_press(&"interact")
	await wait_physics_frames(roundi((1.0 + Door.HAND_SECONDS) * 60.0))
	assert_true((_player.get_node(^"%Interactor") as Interactor).holds_breath())
	Input.action_release(&"interact")
	await wait_physics_frames(3)
	var left: float = _off()
	assert_between(left, 25.0, 40.0)
	assert_true(_door.is_open)
	assert_true(_door.is_ajar)
	await wait_seconds(0.4)
	assert_almost_eq(_off(), left, 0.01, "it stays")
	assert_lt(_loudest(), 2.0)
	assert_eq(_use.prompt_key, "PROMPT_OPEN")
	_door._on_interacted(_player)
	await wait_seconds(1.0)
	assert_almost_eq(_off(), 100.0, 0.5, "a tap swings it the rest of the way")


func test_the_feet_go_along_and_stepping_back_draws_it_shut_without_a_sound() -> void:
	var at: Vector3 = _player.global_position
	Input.action_press(&"interact")
	await wait_physics_frames(60)
	assert_gt(_off(), 10.0)
	assert_gt(at.z - _player.global_position.z, 0.15, "in with the door")
	var handle: Node3D = _door.find_child("HandleFront", true, false) as Node3D
	assert_lt(Vector2(handle.global_position.x - _player.global_position.x, handle.global_position.z - _player.global_position.z).length(), 0.95, "the hand stays on it")
	Input.action_press(&"move_back")
	await wait_physics_frames(90)
	assert_almost_eq(_off(), 0.0, 0.01)
	assert_false(_door.is_open)
	assert_lt(_player.global_position.distance_to(at), 0.2, "and back out of it")
	assert_lt(_loudest(), 2.0)
	Input.action_release(&"interact")
	await wait_physics_frames(3)
	assert_false(_player.door_step.is_finite(), "the feet are free")


func test_held_through_the_tight_place_it_cries_there_every_time() -> void:
	var places: Array[float] = []
	for time: int in 2:
		assert_true(await _hold_until_tight())
		assert_lt(_loudest(), 2.0)
		places.append(_off())
		while _loudest() < 2.0:
			await wait_physics_frames(1)
		assert_eq(_loudest(), DoorEase.CRY_NOISE)
		assert_almost_eq(_off(), rad_to_deg(_door.easing.cry_at()), 0.6)
		_use.ease_by(_player, DoorEase.Way.LET_GO)
		_door._apply_state(false, _door._closed_angle, 0.0)
		_heard.clear()
	assert_almost_eq(places[0], places[1], 0.6)


func test_a_rest_at_the_tight_place_keeps_it_silent_for_good() -> void:
	assert_true(await _hold_until_tight())
	_use.ease_by(_player, DoorEase.Way.LET_GO)
	assert_false(_use.trembles)
	await wait_physics_frames(18)
	_use.ease_by(_player, DoorEase.Way.ON)
	await wait_seconds(2.0)
	assert_gt(_off(), rad_to_deg(_door.easing.cry_at()) + 5.0)
	_use.ease_by(_player, DoorEase.Way.DRAW)
	await wait_seconds(3.4)
	assert_almost_eq(_off(), 0.0, 0.01)
	assert_lt(_loudest(), 2.0, "neither open nor shut")


func test_too_short_a_rest_does_not_help() -> void:
	assert_true(await _hold_until_tight())
	_use.ease_by(_player, DoorEase.Way.LET_GO)
	await wait_physics_frames(4)
	_use.ease_by(_player, DoorEase.Way.ON)
	await wait_seconds(1.0)
	assert_eq(_loudest(), DoorEase.CRY_NOISE)


func test_the_hand_is_gone_with_whoever_dies_or_leaves_and_the_leaf_waits() -> void:
	_use.ease_by(_player, DoorEase.Way.ON)
	await wait_physics_frames(20)
	_player.is_dead = true
	await wait_physics_frames(2)
	assert_false(_door.easing.is_held())
	_player.is_dead = false
	_use.ease_by(_player, DoorEase.Way.ON)
	await wait_physics_frames(10)
	assert_true(_door.easing.is_held())
	_player.free()
	await wait_physics_frames(2)
	assert_false(_door.easing.is_held())
	assert_gt(_off(), 5.0)


func test_a_locked_door_only_rattles_and_what_is_swung_only_does_not_ease() -> void:
	_door.is_locked = true
	watch_signals(_player)
	_use.ease_by(_player, DoorEase.Way.ON)
	await wait_seconds(0.6)
	assert_signal_emitted(_player, "message_requested")
	assert_almost_eq(_off(), 0.0, 0.01)
	assert_false(_door.easing.is_held())
	var fridge: Door = DOOR.instantiate() as Door
	fridge.leaf = Door.Leaf.FRIDGE
	fridge.swings_only = 1
	(add_child_autofree(Node3D.new()) as Node3D).add_child(fridge)
	assert_null(fridge.easing)
	assert_false((fridge.get_node(^"%Interactable") as Interactable).eases)


## A guest names any door they like: a locked one far away neither rattles nor tells them that it is locked.
func test_a_locked_door_out_of_reach_does_not_answer() -> void:
	_door.is_locked = true
	_player.global_position = Vector3(8.0, 0.05, 6.0)
	watch_signals(_player)
	_use.ease_by(_player, DoorEase.Way.ON)
	await wait_seconds(0.4)
	assert_signal_not_emitted(_player, "message_requested")
	assert_almost_eq(_off(), 0.0, 0.01)


func test_a_monster_and_a_checkpoint_find_an_ajar_door() -> void:
	_use.ease_by(_player, DoorEase.Way.ON)
	await wait_physics_frames(40)
	_use.ease_by(_player, DoorEase.Way.LET_GO)
	var state: Dictionary = _door.get_state()
	var left: float = _off()
	assert_true(_door.monster_open(Vector3(0.0, 0.0, -3.0), true))
	await wait_seconds(0.4)
	assert_almost_eq(_off(), 100.0, 0.5, "a crack does not let him through: he throws it open")
	_door.set_state(state)
	assert_almost_eq(_off(), left, 0.1)
	assert_true(_door.is_ajar)


func test_a_story_opens_a_door_that_a_hand_has_left_at_a_crack() -> void:
	_door._apply_state(true, _door.rotation.y + deg_to_rad(20.0), 0.0)
	assert_true(_door.is_ajar)
	_door.swing(true, _player.global_position)
	await wait_seconds(Door.OPEN_SECONDS + 0.2)
	assert_true(_door.is_wide(), "Arman does not walk through a leaf that stands at a crack")
	_door._apply_state(true, _door._closed_angle + deg_to_rad(20.0), 0.0)
	_door.swing(false, _player.global_position)
	await wait_seconds(Door.OPEN_SECONDS + 0.2)
	assert_false(_door.is_open, "and one that is shut for the story is shut from there too")


func test_he_opens_by_hand_while_he_hunts_nobody() -> void:
	assert_true(_door.monster_open(Vector3(0.0, 0.0, 1.0), true, true))
	await wait_seconds(0.35)
	assert_lt(_off(), 60.0, "not thrown")
	await wait_seconds(0.8)
	assert_almost_eq(_off(), 100.0, 0.5)
	assert_lt(_loudest(), NoiseSystem.SLAM_RADIUS)


func test_a_leaf_does_not_go_through_a_body() -> void:
	_player.global_position = Vector3(0.0, 0.05, -1.4)
	assert_true(_door.leaf_meets_somebody(0.6, 0.65), "it comes against them from one side")
	assert_true(_door.leaf_meets_somebody(1.0, 0.95), "and from the other")
	assert_false(_door.leaf_meets_somebody(0.65, 0.6), "away from them it may go")
	assert_false(_door.leaf_meets_somebody(-0.6, -0.7))
