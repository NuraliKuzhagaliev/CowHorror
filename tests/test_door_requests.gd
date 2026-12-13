extends GutTest
## MA-38: the host does not trust slam and interact requests. MA-39: a late peer is told the door is locked.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")

var _door: Door
var _player: Player


func before_each() -> void:
	add_child_autofree(NoiseSystem.new())
	_door = DOOR.instantiate() as Door
	add_child_autofree(_door)
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 1.5)
	add_child_autofree(_player)
	await wait_physics_frames(2)


func test_a_sprinting_living_player_next_to_the_door_may_slam_it() -> void:
	_player.is_sprinting = true
	assert_true(_door.may_slam(_player))


func test_a_walking_dead_distant_or_driving_player_may_not() -> void:
	_player.is_sprinting = false
	assert_false(_door.may_slam(_player), "a request without a sprint is a modified client")
	_player.is_sprinting = true
	_player.is_dead = true
	assert_false(_door.may_slam(_player), "the dead slam nothing")
	_player.is_dead = false
	_player.global_position = Vector3(0.0, 0.05, 30.0)
	assert_false(_door.may_slam(_player), "too far")


func test_interact_requests_count_only_from_the_owner_of_a_living_player() -> void:
	var interactor: Interactor = _player.get_node(^"%Interactor") as Interactor
	assert_true(interactor.accepts_request_from(_player.get_multiplayer_authority()))
	assert_false(interactor.accepts_request_from(_player.get_multiplayer_authority() + 7), "somebody else's player")
	_player.is_dead = true
	assert_false(interactor.accepts_request_from(_player.get_multiplayer_authority()), "a dead player does nothing")


func test_a_late_peer_gets_the_lock_with_the_state() -> void:
	_door.is_locked = true
	_door._send_state(1)
	assert_true(_door.is_locked, "the lock travels with the state, it is not dropped")
	assert_false(_door.is_open)
