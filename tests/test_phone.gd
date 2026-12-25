extends GutTest
## The button phone (docs/story/SCRIPT_CH1_2026-12-25.md, the basic item): dialling, no service, and the radio in it.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player
var _screen: PhoneScreen


## A world where the phone has a network, or has none.
class World:
	extends Node3D
	var has_network: bool = true

	func has_phone_signal() -> bool:
		return has_network


var _world: World


func before_each() -> void:
	_world = add_child_autofree(World.new())
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_world.add_child(_player)
	_screen = _player.pocket_light.get_node(^"PhoneScreen") as PhoneScreen


func _type(number: String) -> void:
	for digit: String in number:
		_screen.press((KEY_0 + int(digit)) as Key)


func test_the_screen_is_there_only_with_the_phone_out() -> void:
	assert_false(_screen.visible)
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_true(_screen.visible)
	_screen.press(KEY_ENTER)
	_type("12")
	_player.pocket_light.shine(PocketLight.Kind.NONE)
	assert_false(_screen.visible)
	assert_eq(_screen.digits, "", "put away: the number is gone")


func test_digits_are_the_belts_until_the_dialler_is_open() -> void:
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_false(_screen.press(KEY_1), "a place on the belt")
	assert_true(_screen.press(KEY_ENTER))
	assert_true(_screen.press(KEY_1))
	assert_true(_screen.press(KEY_KP_7))
	assert_eq(_screen.digits, "17")
	assert_false(_screen.press(KEY_W), "one can walk")
	_screen.press(KEY_BACKSPACE)
	assert_eq(_screen.digits, "1")
	_screen.press(KEY_BACKSPACE)
	_screen.press(KEY_BACKSPACE)
	assert_eq(_screen.step, PhoneScreen.Step.IDLE)
	assert_false(_screen.press(KEY_2), "the belt has its digits back")


func test_a_number_has_an_end_and_a_held_key_types_once() -> void:
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	_screen.press(KEY_ENTER)
	_type("12345678901234567")
	assert_eq(_screen.digits.length(), PhoneScreen.LONGEST)
	_screen.press(KEY_BACKSPACE)
	assert_true(_screen.press(KEY_5, true), "held: still the phone's")
	assert_eq(_screen.digits.length(), PhoneScreen.LONGEST - 1)


func test_a_call_rings_and_nobody_is_there() -> void:
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	_screen.press(KEY_ENTER)
	_screen.press(KEY_ENTER)
	assert_eq(_screen.step, PhoneScreen.Step.DIAL, "nothing to call yet")
	_type("112")
	_screen.press(KEY_ENTER)
	assert_eq(_screen.step, PhoneScreen.Step.RINGING)
	_screen._process(PhoneScreen.RING_SECONDS + 0.1)
	assert_eq(_screen.step, PhoneScreen.Step.ANSWER)
	_screen._process(PhoneScreen.ANSWER_SECONDS + 0.1)
	assert_eq(_screen.step, PhoneScreen.Step.IDLE)


func test_without_a_network_nothing_rings() -> void:
	_world.has_network = false
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	_screen.press(KEY_ENTER)
	_type("112")
	_screen.press(KEY_ENTER)
	assert_eq(_screen.step, PhoneScreen.Step.ANSWER)
	assert_eq(_screen.get(&"_answer"), "PHONE_NO_SERVICE")


func test_the_tones_do_not_click() -> void:
	var data: PackedByteArray = PhoneScreen.tone(697.0, 1209.0, 0.14).data
	assert_lt(absi(data.decode_s16(0)), 100)
	assert_lt(absi(data.decode_s16(data.size() - 2)), 400)


func test_the_radio_reaches_the_phones_of_those_far_away_only() -> void:
	var friend: Player = PLAYER.instantiate() as Player
	friend.name = "2"
	_world.add_child(friend)
	var frames: PackedVector2Array = PackedVector2Array()
	frames.resize(480)
	frames.fill(Vector2.ONE * 0.2)
	_player.global_position = Vector3(200.0, 0.0, 0.0)
	friend.global_position = Vector3.ZERO
	var radio: PhoneRadio = _player.pocket_light.radio
	radio.deliver(friend, frames)
	assert_false(friend.pocket_light.radio.is_receiving(), "not on the air")
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_true(radio.can_talk())
	radio.talk(true)
	radio.deliver(friend, frames)
	assert_true(friend.pocket_light.radio.is_receiving(), "two hundred metres away, the phone in the pocket")
	friend.pocket_light.radio._heard_msec = -10000
	_player.global_position = Vector3(3.0, 0.0, 0.0)
	radio.deliver(friend, frames)
	assert_false(friend.pocket_light.radio.is_receiving(), "beside each other one hears the voice itself")
	_player.global_position = Vector3(200.0, 0.0, 0.0)
	_player.pocket_light.shine(PocketLight.Kind.NONE)
	assert_false(radio.can_talk())
	radio.deliver(friend, frames)
	assert_false(friend.pocket_light.radio.is_receiving(), "put away")


func test_the_phone_on_the_air_is_a_noise_for_the_monsters() -> void:
	var heard: Array[Vector3] = []
	var listen: Callable = func(at: Vector3, _radius: float, _kind: int, _peer: int) -> void: heard.append(at)
	var system: NoiseSystem = add_child_autofree(NoiseSystem.new())
	system.noise_made.connect(listen)
	_player.pocket_light.radio.talk(true)
	await wait_process_frames(2)
	assert_eq(heard.size(), 0, "the phone is in the pocket")
	assert_false(_player.pocket_light.radio.is_on_air)
	_player.pocket_light.radio.talk(false)
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	_player.pocket_light.radio.talk(true)
	await wait_process_frames(2)
	assert_eq(heard.size(), 1, "one crackle, not one every frame")
