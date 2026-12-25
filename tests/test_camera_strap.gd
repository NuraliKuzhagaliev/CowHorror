extends GutTest
## The camcorder on its strap (`CameraStrap`): up to the eyes and back, never together with the phone, never on the
## ground, to a friend only where it is calm, to somebody living when its carrier dies.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")


class Place:
	extends Node3D
	var calm: bool = true

	func is_calm() -> bool:
		return calm


var _place: Place
var _player: Player
var _friend: Player
var _camera: WorldItem
var _log: TapeLog


func before_each() -> void:
	add_child_autofree(ChapterDirector.new())
	_log = add_child_autofree(TapeLog.new()) as TapeLog
	ItemTools.register_defaults()
	_place = add_child_autofree(Place.new()) as Place
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	_place.add_child(ground)
	_player = _join("1", Vector3.ZERO)
	_friend = _join("2", Vector3(0.0, 0.0, -1.5))
	_camera = ITEM.instantiate() as WorldItem
	_camera.name = "Camcorder"
	_camera.data = ItemCatalog.data(ItemCatalog.CAMERA)
	_place.add_child(_camera)
	await wait_physics_frames(3)
	_player.inventory.pick_up(_camera)
	await wait_process_frames(2)


func _join(peer: String, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = peer
	player.position = at
	_place.add_child(player)
	return player


func _up() -> void:
	_player.camera_strap.raise()
	await wait_until(func() -> bool: return _player.camera_strap.is_viewing() and _log.view_is_up(), 4.0)


func test_picked_up_it_hangs_and_the_hands_stay_free() -> void:
	assert_eq(_player.camera_strap.camera(), _camera)
	assert_null(_player.inventory.held_item())
	assert_eq(_player.inventory.model.room_used(), 0)
	_player.inventory._request_drop.rpc_id(1)
	assert_eq(_player.camera_strap.camera(), _camera, "it cannot be thrown away")


func test_it_goes_up_to_the_eyes_and_back_to_the_strap() -> void:
	await _up()
	assert_true(_log.view_is_up(), "the screen fills the picture")
	assert_eq(_player.inventory.held_item(), _camera)
	_player.camera_strap.lower()
	await wait_until(func() -> bool: return not _player.camera_strap.is_out(), 4.0)
	assert_false(_log.view_is_up())
	assert_null(_player.inventory.held_item())
	assert_eq(_player.fov_override, 0.0)


func test_n_goes_up_into_the_night_at_once() -> void:
	_player.camera_strap.raise(true)
	await wait_until(func() -> bool: return _log.camera.night_shot, 4.0)
	assert_true(_log.camera.night_shot)
	_log.camera.night_charge = 0.001
	await wait_seconds(0.2)
	assert_false(_log.camera.night_shot, "run empty")
	assert_false(_log.host_night(1), "and it rests")


func test_the_phone_and_the_camera_are_never_out_together() -> void:
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	await wait_seconds(0.4)
	_player.camera_strap.raise()
	await wait_until(func() -> bool: return _player.camera_strap.is_out(), 4.0)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.NONE)
	assert_eq(_player.animator.light_amount(ItemCatalog.PHONE), 0.0, "the phone is away before the camera comes")
	await _up()
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_ne(_player.pocket_light.kind, PocketLight.Kind.PHONE, "first the camera goes down")
	await wait_until(func() -> bool: return _player.pocket_light.kind == PocketLight.Kind.PHONE, 4.0)
	assert_eq(_player.pocket_light.kind, PocketLight.Kind.PHONE)
	assert_false(_player.camera_strap.is_out())


func test_something_heavy_takes_the_hands_from_it() -> void:
	await _up()
	var heavy: WorldItem = ITEM.instantiate() as WorldItem
	heavy.name = "Heavy"
	heavy.data = ItemCatalog.data(&"car_battery")
	_place.add_child(heavy)
	await wait_physics_frames(2)
	_player.inventory.pick_up(heavy)
	await wait_process_frames(3)
	assert_false(_player.camera_strap.is_out())
	assert_false(_player.camera_strap.is_raised)
	assert_eq(_player.fov_override, 0.0, "the view is their own again")
	_player.camera_strap.raise()
	await wait_seconds(0.3)
	assert_false(_player.camera_strap.is_raised, "both hands are taken")
	assert_eq(_player.camera_strap.camera(), _camera, "it hangs on the strap meanwhile")


func test_a_friend_in_front_gets_it_where_it_is_calm() -> void:
	await _up()
	_friend.global_position = Vector3(0.0, 0.0, 6.0)
	assert_false(_player.camera_strap.host_hand_over(), "nobody there to take it")
	_friend.global_position = Vector3(0.0, 0.0, -1.5)
	_place.calm = false
	assert_false(_player.camera_strap.host_hand_over(), "not on the farm, not in the chase")
	assert_eq(_player.camera_strap.camera(), _camera)
	_place.calm = true
	_player.inventory._request_drop.rpc_id(1)
	assert_eq(_friend.camera_strap.camera(), _camera, "the drop key hands it over")
	assert_null(_player.camera_strap.camera())
	assert_false(_friend.camera_strap.is_out(), "it hangs, they raise it themselves")


func test_whoever_dies_leaves_it_to_the_living() -> void:
	_player.inventory.drop_all()
	assert_eq(_player.camera_strap.camera(), _camera, "carried off by the farmer it stays round the neck")
	_player.inventory.drop_all(true)
	assert_eq(_friend.camera_strap.camera(), _camera)
	_player.set_dead(true)
	_friend.inventory.drop_all(true)
	assert_eq(_friend.camera_strap.camera(), _camera, "nobody left to take it: it is not lost")


func test_a_checkpoint_knows_whose_it_is_and_its_gauges() -> void:
	_log.camera.night_charge = 0.3
	var saved: Dictionary = _player.inventory.snapshot(_place)
	_player.inventory.drop_all(true)
	_log.camera.night_charge = 1.0
	assert_false(_player.inventory.snapshot(_place).has("camera"))
	_player.inventory.restore_from(_place, saved)
	assert_eq(_player.camera_strap.camera(), _camera)
	assert_null(_friend.camera_strap.camera())
	assert_almost_eq(_log.camera.night_charge, 0.3, 0.05)
	_log.host_restore_camera(["x", NAN])
	assert_almost_eq(_log.camera.night_charge, 0.3, 0.05, "nonsense in a save changes nothing")


func test_running_it_is_only_held_before_the_face() -> void:
	await _up()
	_player.set_physics_process(false)
	_player.is_sprinting = true
	await wait_seconds(0.8)
	assert_almost_eq(_player.camera_strap.lift, CamcorderPose.OPEN, 0.01)
	assert_false(_log.view_is_up())


func test_the_way_to_the_eye_ends_with_the_screen_before_it() -> void:
	var eyes: Transform3D = Transform3D(Basis(Vector3.UP, 0.7), Vector3(3.0, 1.6, 2.0))
	var hand: Transform3D = eyes * Transform3D(Basis.IDENTITY, Vector3(0.16, -0.22, -0.42))
	assert_true(CamcorderPose.place(eyes, hand, 0.0).is_equal_approx(hand))
	var near: Transform3D = CamcorderPose.place(eyes, hand, CamcorderPose.AT_EYE)
	assert_almost_eq(near * CamcorderLook.SCREEN_AT, eyes * CamcorderPose.NEAR_EYE, Vector3.ONE * 0.001)
	assert_eq(CamcorderPose.step(0.95, 2.0, 0.2), CamcorderPose.OPEN, "it does not jump over the middle")
	assert_eq(CamcorderPose.step(2.0, 0.0, 1.0), CamcorderPose.OPEN)
