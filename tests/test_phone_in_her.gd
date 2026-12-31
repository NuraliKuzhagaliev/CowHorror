extends GutTest
## Arman's phone inside her (PhoneInHer): in the calm of the corn, from her body on every machine, broken off before she comes, at
## once for whoever dials him, and nothing she does is changed by it.

var _peers: TwoPeers


func before_each() -> void:
	ScareDirector.forget_the_evening()


func after_each() -> void:
	ScareDirector.forget_the_evening()
	if is_instance_valid(_peers):
		await _peers.close()


func _build(side: Node, peers: Array[int]) -> PhoneInHer:
	var level: Node3D = Node3D.new()
	level.name = "Level"
	side.add_child(level)
	var cow: N1Zorka = N1Zorka.new()
	cow.name = "Cow"
	level.add_child(cow)
	cow.set_physics_process(false)
	var stage: CowStage = CowStage.new(cow, func(_shown: bool, _at: Vector3, _yaw: float) -> void: pass)
	var ride: FieldRide = FieldRide.create(level, cow, stage, FieldRoute.through([Vector3.ZERO, Vector3(0.0, 0.0, -270.0), Vector3(0.0, 0.0, -540.0)]))
	for peer: int in peers:
		var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
		player.name = str(peer)
		side.add_child(player)
		player.set_physics_process(false)
	return PhoneInHer.create(level, ride)


## The hunt stands still at this closeness, with everybody at this metre.
func _calm_at(phone: PhoneInHer, metre: float, closeness: float = 0.1, act: FieldHunt.Act = FieldHunt.Act.LISTEN) -> void:
	for player: Player in phone._ride.everybody():
		player.global_position = Vector3(0.0, 0.0, -metre)
	if phone._ride.hunt == null:
		phone._ride.begin(phone._ride.everybody())
	phone._ride.hunt.act = act
	phone._ride.hunt.closeness = closeness
	phone._ride._apply_act.rpc(act, false, 0)


func _alone() -> PhoneInHer:
	var phone: PhoneInHer = _build(add_child_autofree(Node3D.new()), [1])
	await wait_physics_frames(2)
	return phone


func test_it_rings_by_itself_once_in_the_calm_and_from_her_body() -> void:
	var phone: PhoneInHer = await _alone()
	_calm_at(phone, 20.0)
	await wait_physics_frames(3)
	assert_false(phone.is_ringing, "too early")
	_calm_at(phone, 60.0, 0.7)
	await wait_physics_frames(3)
	assert_false(phone.is_ringing, "she is near: that is no calm")
	_calm_at(phone, 60.0)
	await wait_physics_frames(3)
	assert_true(phone.is_ringing and phone._voice.playing)
	assert_eq(phone._voice.get_parent(), phone._ride.cow, "it is where she is")
	await wait_seconds(PhoneInHer.RINGS_FOR + 0.3)
	assert_false(phone.is_ringing, "nobody picks up")
	await wait_physics_frames(3)
	assert_false(phone.is_ringing, "once in an evening")
	assert_true(ScareDirector.has_been(PhoneInHer.ID))


func test_it_breaks_off_before_she_comes_and_whenever_the_calm_is_over() -> void:
	var phone: PhoneInHer = await _alone()
	for end: Array in [[FieldHunt.Act.LISTEN, 0.9], [FieldHunt.Act.WARNING, 1.0], [FieldHunt.Act.TAKE, 1.0], [FieldHunt.Act.HUSH, 0.2]]:
		ScareDirector.forget_the_evening()
		_calm_at(phone, 60.0)
		await wait_physics_frames(3)
		assert_true(phone.is_ringing)
		_calm_at(phone, 60.0, end[1], end[0])
		await wait_physics_frames(3)
		assert_false(phone.is_ringing or phone._voice.playing)
	assert_lt(PhoneInHer.OVER_AT, 1.0, "before the claw, not with it")


## It must cost nobody anything: the hunt goes on number for number as without it.
func test_the_hunt_does_not_know_of_it() -> void:
	var phone: PhoneInHer = await _alone()
	_calm_at(phone, 60.0, 0.2)
	var before: float = phone._ride.hunt.closeness
	assert_true(phone.host_dial(1))
	await wait_physics_frames(5)
	assert_true(phone.is_ringing)
	assert_eq(phone._ride.hunt.closeness, before)
	assert_eq(phone._ride.hunt.act, FieldHunt.Act.LISTEN)


func test_whoever_dials_has_it_earlier_and_not_for_ever() -> void:
	var phone: PhoneInHer = await _alone()
	assert_false(phone.host_dial(1), "no hunt, no phone in the corn")
	_calm_at(phone, 10.0, 0.0, FieldHunt.Act.SILENCE)
	assert_true(phone.host_dial(1))
	await wait_physics_frames(3)
	assert_false(phone.is_ringing, "in the silence there is silence")
	assert_false(phone.host_dial(1), "one call at a time")
	_calm_at(phone, 12.0)
	await wait_physics_frames(3)
	assert_true(phone.is_ringing, "long before it would by itself")
	for call: int in PhoneInHer.CALLS + 2:
		phone._left = 0.0
		await wait_physics_frames(3)
		phone.host_dial(1)
		await wait_physics_frames(3)
	assert_false(phone.is_ringing, "so often and no more")
	assert_false(phone.host_dial(77), "a stranger")
	_calm_at(phone, 200.0, 0.0, FieldHunt.Act.LULL)
	assert_false(phone.is_reached())


func test_the_phone_gets_through_to_him_there_and_nowhere_else() -> void:
	var ui: PhoneUi = add_child_autofree(PhoneUi.new()) as PhoneUi
	ui.bars = 0
	var call: PhoneCall = PhoneCall.to(PhoneBook.ARMAN)
	call.ui = ui
	call.opened()
	assert_eq(call.phase, PhoneCall.Phase.NO_SERVICE)
	var phone: PhoneInHer = await _alone()
	_calm_at(phone, 12.0)
	for number: String in [PhoneBook.ARMAN, "112"]:
		call = PhoneCall.to(number)
		call.ui = ui
		call.opened()
		assert_eq(call.phase, PhoneCall.Phase.DIAL if number == PhoneBook.ARMAN else PhoneCall.Phase.NO_SERVICE)
		if number == PhoneBook.ARMAN:
			call.tick(PhoneCall.DIAL_SECONDS + 0.1)
			assert_eq(call.phase, PhoneCall.Phase.RINGING)
	await wait_physics_frames(3)
	assert_true(phone.is_ringing)


func test_a_guest_dials_hears_it_and_whoever_joins_now_does_too() -> void:
	_peers = add_child_autofree(TwoPeers.new()) as TwoPeers
	await _peers.open()
	var both: Array[int] = [1, _peers.id_of(_peers.guest)]
	var here: PhoneInHer = _build(_peers.host, both)
	var there: PhoneInHer = _build(_peers.guest, both)
	await wait_seconds(0.2)
	_calm_at(here, 12.0)
	await wait_seconds(0.2)
	assert_true(there.is_reached())
	assert_false(there.host_dial(both[1]), "not for a guest to decide")
	there.dial()
	await wait_seconds(0.3)
	assert_true(here.is_ringing and there.is_ringing)
	assert_eq(there._voice.get_parent(), there._ride.cow)
	there._voice.stop()
	there.is_ringing = false
	here._send_state(both[1])
	await wait_seconds(0.2)
	assert_true(there.is_ringing and there._voice.playing)
	_calm_at(here, 12.0, 0.95)
	await wait_seconds(0.2)
	assert_false(there.is_ringing or there._voice.playing)
