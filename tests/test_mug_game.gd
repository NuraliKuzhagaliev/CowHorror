extends GutTest
## Arman's mug on the real road (MugGame): who has it and how it goes from one to another, the tag by the river, the cut, the
## listening before the station and the old road; and that nobody who does not play is held up by it.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 1.0 / 30.0
const PACE: float = RiversideStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD

var _level: Node3D
var _story: RiversideStory
var _mug: MugGame
var _player: Player
var _bike: Vehicle
## Metres along the story's way, and the speed they go at.
var _along: float = 0.0


func before_each() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_story = _level.story
	_mug = _story.mug
	_level.set_physics_process(false)
	_story.set_physics_process(false)
	_story.friend.set_physics_process(false)
	_story.intro.end()
	# Nobody of the team speaks while they pass the two on the bench: here they always may.
	_story.couple = null
	_player = _rider(1, 0)
	_bike = _level.get_node(^"Bike0") as Vehicle
	await wait_physics_frames(3)


func after_each() -> void:
	for node: Node in get_children():
		if node is Player:
			node.free()
	_level.free()


## A player in the saddle of one of the bikes, moved by the test.
func _rider(peer: int, bike_index: int) -> Player:
	var made: Player = PLAYER.instantiate() as Player
	made.name = str(peer)
	made.position = _level.spawn_point
	add_child(made)
	made.set_physics_process(false)
	TeamBikes.of(_level).settle(true)
	var bike: Vehicle = _level.get_node("Bike%d" % bike_index) as Vehicle
	bike.occupants[0] = peer
	bike.set_physics_process(false)
	if peer == 1:
		made.board(bike, 0)
	else:
		# There is no machine of theirs to be told to slow down.
		_story._held_clock = INF
	return made


func _put(player: Player, along: float, side: float, speed: float) -> void:
	var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
	var way: PackedVector3Array = _story.friend.path
	var heading: Vector3 = PathWalker.heading_at(way, along)
	bike.global_position = PathWalker.point_at(way, along) + heading.cross(Vector3.UP) * side
	bike.rotation.y = atan2(-heading.x, -heading.z)
	bike.speed = speed
	player.global_position = bike.global_position


## The story goes on for so long, the player riding down the middle at this speed; `until` ends it.
func _ride(seconds: float, speed: float = PACE, until: Callable = Callable()) -> float:
	var clock: float = 0.0
	while clock < seconds and not (until.is_valid() and until.call()):
		clock += STEP
		_along += speed * STEP
		_put(_player, minf(_along, PathWalker.length(_story.friend.path) - 0.5), 0.0, speed)
		_story.tick(STEP)
		_story.friend.advance(STEP)
	return clock


func _by_the_river() -> void:
	_story._go(RiversideStory.first_ride(), 0.0, RiversideStory.Phase.RIDE, false)
	_story._line = 0
	_story._is_bell_said = true
	_along = 0.0


func _heard(key: String) -> int:
	return _story.narrator.heard.count(key)


# ---- who has it -----------------------------------------------------------------------------------------------------------

func test_it_hangs_on_his_bike_and_only_there() -> void:
	assert_eq(_mug.holder, MugGame.ARMAN)
	_mug._place_it()
	assert_true(_story.friend.shown_bike().is_ancestor_of(_mug.look.anchor), "on the handlebar of his parked bike")
	_story.friend.mount()
	_mug._place_it()
	assert_true(_story.friend.shown_bike().is_ancestor_of(_mug.look.anchor), "of the one he rides")
	_mug._apply(1, MugGame.Stage.TAG, true)
	assert_true(_bike.is_ancestor_of(_mug.look.anchor), "on theirs")
	assert_true(_bike.is_playing)
	assert_true(_bike.balance.is_shaking(), "and their handlebar wobbles")


func test_the_host_checks_who_asks_and_how_far_he_is() -> void:
	_by_the_river()
	_story.friend.mount()
	_ride(0.5)
	_mug._apply(1, MugGame.Stage.TAG, false)
	_put(_player, _story.friend.distance + 8.0, 0.0, PACE)
	_mug._ask(1, MugGame.ARMAN)
	assert_eq(_mug.holder, 1, "too far away")
	_put(_player, _story.friend.distance, _story.friend.aside() + 1.0, PACE)
	_mug._asked_at.clear()
	_mug._ask(2, MugGame.ARMAN)
	assert_eq(_mug.holder, 1, "somebody who does not have it")
	_mug._ask(1, 77)
	assert_eq(_mug.holder, 1, "nobody of that name")
	_mug._asked_at.clear()
	_mug._ask(1, MugGame.ARMAN)
	assert_eq(_mug.holder, MugGame.ARMAN)
	_mug._apply(1, MugGame.Stage.CARRIED, false)
	_mug._asked_at.clear()
	_mug._ask(1, MugGame.ARMAN)
	assert_eq(_mug.holder, 1, "not where nobody plays")


func test_it_is_not_given_back_at_once_but_to_anybody_else() -> void:
	_by_the_river()
	_story.friend.mount()
	var other: Player = _rider(2, 1)
	_ride(0.5)
	_mug._apply(2, MugGame.Stage.TAG, false)
	_put(_player, 20.0, 0.0, PACE)
	_put(other, 20.0, 1.2, PACE)
	_mug._ask(2, 1)
	assert_eq(_mug.holder, 1)
	_mug._ask(1, 2)
	assert_eq(_mug.holder, 1, "not back to the same one")
	_mug.tick(MugGame.LOCK + 0.1)
	_mug._asked_at.clear()
	_mug._ask(1, 2)
	assert_eq(_mug.holder, 2, "after two seconds")


func test_whoever_dies_or_leaves_gives_it_to_him() -> void:
	_mug._apply(1, MugGame.Stage.TAG, false)
	_player.is_dead = true
	_mug.tick(STEP)
	assert_eq(_mug.holder, MugGame.ARMAN)
	var other: Player = _rider(2, 1)
	_mug._apply(2, MugGame.Stage.TAG, false)
	other.free()
	_mug.tick(STEP)
	assert_eq(_mug.holder, MugGame.ARMAN)


# ---- by the river ---------------------------------------------------------------------------------------------------------

func test_whoever_only_rides_on_is_not_held_up_and_left_alone_after_once() -> void:
	_by_the_river()
	_story.friend.mount()
	_ride(3.0)
	assert_eq(_mug.stage, MugGame.Stage.TAG)
	assert_eq(_heard("MUG_RULE"), 1)
	assert_eq(_mug.holder, MugGame.ARMAN, "he gives them a start")
	var got: float = _ride(12.0, PACE, func() -> bool: return _mug.holder == 1)
	assert_lt(got, 9.0, "he has them")
	var back: float = _ride(20.0, PACE, func() -> bool: return _mug.holder == MugGame.ARMAN)
	assert_between(back, MugGame.PLAYS_FOR + MugGame.OFFERS_FOR - 0.5, MugGame.PLAYS_FOR + MugGame.OFFERS_FOR + MugGame.TAKES_WITHIN + 0.5, "ten seconds, then he takes it")
	_ride(10.0)
	assert_eq(_heard("MUG_CARRY"), 1)
	assert_eq(_mug.holder, MugGame.ARMAN, "and leaves them alone")
	assert_lt(absf(_story.friend.distance - _along), 6.0, "beside them all the time")


func test_offering_himself_he_is_one_press_away() -> void:
	_by_the_river()
	_story.friend.mount()
	_ride(30.0, PACE, func() -> bool: return _mug.holder == 1)
	_ride(MugGame.PLAYS_FOR + 2.8)
	assert_eq(_mug._mood, MugGame.Mood.OFFER)
	assert_eq(_heard("MUG_GIVES_IN"), 1)
	assert_eq(_mug.in_reach(_player), MugGame.ARMAN)
	_mug.press()
	assert_eq(_mug.holder, MugGame.ARMAN, "hung on him")


func test_the_trick_once() -> void:
	_by_the_river()
	_story.friend.mount()
	# Out of his reach for as long as he plays fair.
	_ride(3.0)
	_ride(12.0, 8.6, func() -> bool: return _mug._mood == MugGame.Mood.TRICK)
	_ride(1.0, 8.0)
	assert_eq(_heard("MUG_TRICK"), 1)
	_ride(12.0, 8.0, func() -> bool: return _mug.holder == 1)
	assert_eq(_mug.holder, 1)
	_ride(1.0)
	assert_eq(_heard("MUG_GOTCHA"), 1)
	assert_true(_mug._has_tricked)


func test_it_is_over_before_the_cut_and_he_has_it() -> void:
	_by_the_river()
	_story.friend.mount()
	_ride(90.0, PACE, func() -> bool: return _along >= _story._cut_at() - MugGame.TAG_ENDS_BEFORE + 15.0)
	assert_eq(_mug.stage, MugGame.Stage.CARRIED)
	assert_eq(_mug.holder, MugGame.ARMAN)
	assert_false(_bike.is_playing, "a wall is a wall again")
	assert_true(_story.hang_the_mug(), "at the cut")
	assert_eq(_mug.holder, 1)


# ---- at night -------------------------------------------------------------------------------------------------------------

func _night_road() -> float:
	_story.friend.mount()
	_level.begin_at_night()
	_mug._apply(1, MugGame.Stage.CARRIED, false)
	_story._go(RiversideStory.ROUTE_FAR, 0.0, RiversideStory.Phase.FAR_RIDE)
	_story._is_bridge_seen = true
	_mug.begin_the_night()
	var end: float = PathWalker.length(_story._route)
	_along = end - MugGame.QUIET_FROM - 12.0
	_story.friend.distance = _along + 6.0
	return end


func test_softly_one_comes_up_to_him() -> void:
	var end: float = _night_road()
	_ride(6.0, 5.0, func() -> bool: return _mug.stage == MugGame.Stage.LISTENING)
	_ride(2.0, 3.0)
	assert_eq(_heard("MUG_QUIET"), 1)
	var took: float = _ride(25.0, Vehicle.SOFT_PEDALS, func() -> bool: return _mug.in_reach(_player) == MugGame.ARMAN)
	gut.p("softly up to him: %.1f s, %.0f m before the end" % [took, end - _along])
	assert_lt(took, 18.0)
	assert_eq(_heard("MUG_HEARD"), 0, "not heard")
	_mug.press()
	assert_eq(_mug.holder, MugGame.ARMAN)
	_ride(2.0)
	assert_eq(_heard("MUG_HERE"), 1)


func test_he_asks_for_quiet_whatever_they_still_have_to_say() -> void:
	var end: float = _night_road()
	_story.talk.play([["ARM", "S2_COUSIN"], ["ARM", "S2_TIED"], ["ARM", "S2_WORTH"], ["ARM", "S6_FILM"], ["ARM", "S6_GOT_IT"], ["ARM", "S7_SIGN"]], Vector3.ZERO)
	_ride(8.0, 5.0, func() -> bool: return _mug.stage == MugGame.Stage.LISTENING)
	assert_eq(_mug.stage, MugGame.Stage.LISTENING)
	assert_gt(end - _along, MugGame.STANDS_AT + 10.0, "there is road left to creep up on")
	_ride(6.0, 1.0)
	assert_eq(_heard("MUG_QUIET"), 1)
	assert_eq(_heard("S7_SIGN"), 0)


func test_he_overtakes_whoever_rode_on_before_him() -> void:
	var end: float = _night_road()
	_along = end - MugGame.QUIET_FROM + 6.0
	_story.friend.distance = _along - 8.0
	_ride(1.5, 4.0)
	assert_eq(_mug.stage, MugGame.Stage.LISTENING, "not given up at once")
	_ride(5.0, 1.5)
	assert_gt(_story.friend.distance, _along + 3.0, "he stands before them")
	assert_eq(_mug.holder, 1)


func test_whoever_is_loud_is_heard_and_nobody_is_held_up() -> void:
	var end: float = _night_road()
	_ride(20.0, 4.6, func() -> bool: return _mug._ear == MugGame.Ear.HEARD)
	_ride(0.5, 4.6)
	assert_eq(_heard("MUG_HEARD"), 1)
	var stood: float = _story.friend.distance
	_ride(4.0, 1.0)
	assert_gt(_story.friend.distance, stood + 4.0, "he rolls on")
	_ride(20.0, PACE, func() -> bool: return _mug.holder == MugGame.ARMAN)
	assert_eq(_mug.holder, MugGame.ARMAN, "he has it back as soon as they have ridden past him")
	assert_lt(_along, end)


func test_he_does_not_listen_for_ever() -> void:
	_night_road()
	_ride(6.0, 5.0, func() -> bool: return _mug.stage == MugGame.Stage.LISTENING)
	var took: float = _ride(40.0, 0.0, func() -> bool: return _mug.holder == MugGame.ARMAN)
	assert_almost_eq(took, MugGame.LISTENS_AT_MOST, 1.0)


func test_a_bell_from_somebody_else_draws_his_ear() -> void:
	_night_road()
	_ride(6.0, 5.0, func() -> bool: return _mug.stage == MugGame.Stage.LISTENING)
	var other: Player = _rider(2, 1)
	_put(other, _along - 10.0, -1.0, 0.0)
	_ride(8.0, 2.0, func() -> bool: return _mug._ear == MugGame.Ear.LISTENS and _mug._grace <= 0.0)
	_mug.on_rung(2, BikeBell.Voice.CALM)
	_ride(MugGame.BAITED - 0.5, 4.0)
	assert_eq(_heard("MUG_HEARD"), 0, "he listens to the bell")
	assert_almost_eq(_story.friend.heeds, other.global_position, Vector3.ONE * 0.1, "his head is turned to it")
	_mug.on_rung(1, BikeBell.Voice.CALM)
	assert_eq(_mug._ear, MugGame.Ear.HEARD, "the one who has it only gives themselves away")


# ---- the old road ---------------------------------------------------------------------------------------------------------

func test_he_comes_from_behind_once() -> void:
	_story.friend.mount()
	_level.begin_at_night()
	_story.friend.place(RiversideKit.to_world(Vector3(1498.6, 6.5, 10.0)), 0.0)
	_story._rest_of_way = PackedVector3Array([_story.friend.global_position, _story.on_ground([Vector3(1492.4, 3.5, 51.0)])[0], _story.on_ground([Vector3(1501.0, 3.4, 53.6)])[0]])
	_story._roll_down()
	assert_eq(_mug.stage, MugGame.Stage.BEHIND)
	assert_true(_mug.look.is_hushed)
	_along = 28.0
	var end: float = PathWalker.length(_story._route)
	var took: float = _ride(18.0, 8.0, func() -> bool: return _mug.holder == 1)
	gut.p("from behind after %.1f s, they are at %.0f of %.0f m" % [took, _along, end])
	assert_eq(_mug.holder, 1)
	_ride(3.0, 0.0)
	assert_eq(_heard("MUG_ALWAYS"), 1)
	assert_eq(_mug.stage, MugGame.Stage.CARRIED)
	_mug.begin_behind()
	assert_eq(_mug.stage, MugGame.Stage.CARRIED, "once")


func test_he_has_shown_them_the_sign_before() -> void:
	_story.friend.mount()
	_level.begin_at_night()
	_story.friend.place(_story.on_ground([Vector3(1498.6, 6.5, 10.0)])[0], 0.0)
	_story._rest_of_way = _story.on_ground(RiversideStory.ROUTE_OVER.slice(8))
	_story._roll_down()
	var end: float = PathWalker.length(_story._route)
	var sign_at: float = PathWalker.project(_story._route, _story.fork_sign.board())
	gut.p("the sign at %.0f of %.0f m, he may come from %.0f m" % [sign_at, end, end * MugGame.PLACES.min()])
	assert_gt(end * MugGame.PLACES.min(), sign_at - RiversideStory.SIGN_FROM + 8.0, "his word about it is begun")
	assert_lt(end * MugGame.PLACES.max() + 30.0, end - RiversideStory.AT_THE_END + 8.0, "and there is road left for it")


func test_what_he_bursts_in_on_goes_on_after_him() -> void:
	var talk: Conversation = _story.talk
	talk.play([["ARM", "S6_FILM"], ["ARM", "S6_GOT_IT"]], Vector3.ZERO)
	talk.tick(0.1, Vector3.ZERO)
	talk.burst_in(ChapterOneTalks.MUG_ALWAYS, Vector3.ZERO)
	for tick: int in 30:
		talk.tick(1.0, Vector3.ZERO)
	assert_true(talk.is_over())
	assert_lt(_story.narrator.heard.find("MUG_ALWAYS"), _story.narrator.heard.find("S6_GOT_IT"))
	assert_eq(_heard("MUG_ALWAYS"), 1)


func test_whoever_has_it_sees_it_in_the_corner_of_any_picture() -> void:
	var view: SubViewport = SubViewport.new()
	add_child_autofree(view)
	var badge: MugBadge = MugBadge.new()
	view.add_child(badge)
	for size: Vector2i in [Vector2i(640, 360), Vector2i(426, 240), Vector2i(960, 540)]:
		view.size = size
		badge.show_it(true, 0.0, 1.0)
		assert_true(badge.visible)
		var low: Vector2 = badge.get_child(0).get(&"transform") * (Vector2(0.0, MugBadge.STRING) + MugBadge.BODY)
		assert_true(Rect2(Vector2.ZERO, size).has_point(low), "%s in %s" % [low, size])
	badge.show_it(false, 0.0, 1.0, true)
	assert_true(badge.visible, "pale while it is somebody else's")
	badge.show_it(false, 0.0, 1.0)
	assert_false(badge.visible)


# ---- what it says ---------------------------------------------------------------------------------------------------------

## The cards this machine has been shown, as keys.
func _cards() -> Array[String]:
	var shown: Array[String] = []
	var book: Notebook = Notebook.new()
	add_child_autofree(book)
	book.hint_given.connect(func(key: String, codes: Dictionary) -> void:
		shown.append(key)
		assert_false(Notebook.fill(key, codes).contains("{"), "nothing left open in %s" % Notebook.fill(key, codes)))
	return shown


func test_the_cards_explain_it_when_it_happens_and_once() -> void:
	var shown: Array[String] = _cards()
	_by_the_river()
	_ride(20.0, PACE, func() -> bool: return _mug.stage == MugGame.Stage.TAG)
	assert_eq(shown, [MugGame.CARD_RULE] as Array[String])
	_ride(40.0, PACE, func() -> bool: return _mug.holder == 1)
	assert_eq(_mug.holder, 1)
	assert_eq(shown, [MugGame.CARD_RULE, MugGame.CARD_MINE] as Array[String])
	_mug._give(MugGame.ARMAN)
	_mug._give(1)
	assert_eq(shown.size(), 2, "not every time")
	assert_ne(Notebook.current.page(MugGame.PAGE_ID), {}, "and it can be read again in the notebook")


func test_the_others_are_told_who_has_it() -> void:
	var shown: Array[String] = _cards()
	var other: Player = _rider(2, 1)
	_mug._to_stage(MugGame.Stage.TAG)
	_mug._give(2)
	assert_eq(shown, [MugGame.CARD_THEIRS] as Array[String])
	assert_eq(_mug.name_key(2), PlayerRegistry.CHARACTERS[other.character])
	assert_eq(_mug.name_key(MugGame.ARMAN), "C1_SPK_ARMAN")


func test_whoever_hung_it_most_often_has_won() -> void:
	assert_eq(MugGame.winner_of({}), MugGame.NOBODY)
	assert_eq(MugGame.winner_of({0: 2, 1: 3}), 1)
	assert_eq(MugGame.winner_of({0: 2, 1: 2}), MugGame.NOBODY)
	for case: Array in [[2, 1, MugGame.CARD_WON], [1, 2, MugGame.CARD_LOST], [1, 1, MugGame.CARD_DRAW], [0, 2, MugGame.CARD_OVER]]:
		var shown: Array[String] = _cards()
		_mug._told.clear()
		_mug.gave.assign({1: case[0], MugGame.ARMAN: case[1]})
		_mug._tell_who_won()
		assert_eq(shown, [case[2]] as Array[String])
		assert_eq((Notebook.current.page(MugGame.PAGE_ID)["lines"] as Array).size(), 2)


func test_only_what_is_hung_by_the_river_counts() -> void:
	_put(_player, 20.0, 0.0, PACE)
	_story.friend.mount()
	_story.friend.start(_story.friend.path, 20.0)
	_story.friend.global_position = _player.global_position + Vector3(0.5, 0.0, 0.0)
	_mug._to_stage(MugGame.Stage.TAG)
	_mug._give(1)
	_mug._lock_left = 0.0
	_mug._ask(1, MugGame.ARMAN)
	assert_eq(_mug.holder, MugGame.ARMAN)
	assert_eq(_mug.gave, {1: 1} as Dictionary[int, int])
	assert_eq(_mug.got, {MugGame.ARMAN: 1} as Dictionary[int, int])


func test_the_sign_names_the_key_only_when_it_would_do_something() -> void:
	var sign_: MugSign = MugSign.new()
	add_child_autofree(sign_)
	sign_.show_for(_mug, _player)
	assert_false(sign_.visible, "it only hangs there")
	_put(_player, 20.0, 0.0, PACE)
	_story.friend.mount()
	_story.friend.global_position = _player.global_position + Vector3(0.5, 0.0, 0.0)
	_mug._to_stage(MugGame.Stage.TAG)
	sign_.show_for(_mug, _player)
	assert_true(sign_.visible and not sign_.press.visible)
	assert_string_contains(sign_.who.text, tr("C1_SPK_ARMAN"))
	_mug._give(1)
	sign_.show_for(_mug, _player)
	assert_eq(sign_.who.text, tr(MugSign.MINE))
	assert_eq(sign_.press.text, tr(MugSign.WAIT), "he cannot have it back at once, and the sign says so")
	_mug._process(MugGame.LOCK + 0.1)
	sign_.show_for(_mug, _player)
	assert_true(sign_.press.visible)
	assert_string_contains(sign_.press.text, tr("C1_SPK_ARMAN"))
	_story.friend.global_position += Vector3(8.0, 0.0, 0.0)
	sign_.show_for(_mug, _player)
	assert_false(sign_.press.visible)
	sign_.show_for(_mug, null)
	assert_false(sign_.visible)


# ---- knocked off his bike (ArmanKnock), on the real road ------------------------------------------------------------------

func test_the_story_saves_his_falls_and_keeps_him_when_it_needs_him() -> void:
	_by_the_river()
	ArmanKnock.falls = 7
	var saved: Dictionary = _story.get_state()
	ArmanKnock.forget()
	_story.set_state(saved)
	assert_eq(ArmanKnock.falls, 7)
	ArmanKnock.forget()
	_by_the_river()
	_story.hush = null
	assert_true(_story.can_spare_him())
	_story.friend.distance = _story._cut_at() - RiversideStory.SPARED_UNTIL + 1.0
	assert_false(_story.can_spare_him(), "the picture is about to be cut")
	_story.friend.distance = 20.0
	_mug._to_stage(MugGame.Stage.LISTENING)
	assert_false(_story.can_spare_him(), "he is listening")
	_mug._to_stage(MugGame.Stage.CARRIED)
	_story.phase = RiversideStory.Phase.CROSSING
	assert_false(_story.can_spare_him(), "on the bridge")


## The host leaves, and the player of this machine is freed before the HUD hears of it.
func test_the_hud_outlives_its_player() -> void:
	var hud: Hud = (load("res://ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	add_child_autofree(hud)
	_mug._to_stage(MugGame.Stage.TAG)
	var gone: Player = PLAYER.instantiate() as Player
	hud._player = gone
	gone.free()
	hud._process(0.016)
	assert_false(hud._mug_sign.visible)
