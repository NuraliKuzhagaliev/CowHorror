class_name RoadEvents
extends Node
## Chapter 1, the ride to the lone tree after the locusts, each thing worse than the last. In the silence they leave behind
## Arman brakes at the mosaic bus stop: everybody is to kill their lights, he wants to film how dark it gets. They do it
## with their own hands. Then the lamp of the bus stop goes out as well, and nobody touched that one; the street lamps
## behind them die one after another, nearer and nearer, over their heads and on; and in the black something takes two steps
## on the asphalt. He has seen enough. From there on every lamp goes out behind the last of them, each time closer, and the
## last one before their eyes, just as they come to it.
##
## The host runs it (`tick` in the ride); the lamps and the hush go to every peer.

enum State { WAITING, ASKED, DARK, GOING_OUT, PAST }

const NODE_NAME: String = "RoadEvents"
const QUIET_GROUP: StringName = MusicDirector.SILENCE
## He stands here (world x, beside the shelter), and speaks when one of them is so near.
const BUS_STOP_X: float = -54.0
const NEAR: float = 14.0
## They stop with him: nobody rides on past him further than this in the dark, from the moment he is so near to the place.
## Whoever has got further ahead before is not waited for for ever.
const PAST_HIM: float = 7.0
const HOLDS_FROM: float = 14.0
const ASKS_ANYWAY: float = 6.0
const HOLD_EVERY: float = 0.2
## Whoever still has a light on hears which keys put it out after so long, is mocked, and is not waited for any longer.
const HINT_AFTER: float = 3.0
const CHICKEN_AFTER: float = 6.5
const GIVE_UP_AFTER: float = 11.0
## The dark, from the last of their lights on (seconds).
const STOP_LAMP_AT: float = 0.9
const HUSH_AT: float = 1.3
const WORDS_AT: float = 1.9
const FOG_PARTS_AT: float = 2.0
const FOG_PARTS: float = 0.72
## The lamps that die: where they stand (x) and when.
const DYING: Array[Vector2] = [Vector2(-194.0, 5.0), Vector2(-160.0, 5.9), Vector2(-126.0, 8.3), Vector2(-92.0, 9.2), Vector2(-58.0, 10.1), Vector2(-24.0, 10.9)]
const LOOK_BACK_AT: float = 6.5
const FOG_CLOSES_AT: float = 11.4
## Two steps on the asphalt behind them: when, and how far off (metres).
const STEPS: Array[Vector2] = [Vector2(13.0, 13.0), Vector2(14.3, 8.5)]
const STEP_DB: float = -3.0
## Between the last lamp and the steps that of the bus stop burns once more (OneMore): as soon as somebody has the bench before
## their eyes, else at the second of the two. With their own lights it burns for good, until the last of them is past it (metres).
const ONE_MORE: Vector2 = Vector2(11.75, 12.4)
const LIGHTS_ON_AT: float = 14.9
const BURNS_AGAIN_AT: float = 15.5
const LEFT_BEHIND: float = 26.0
const RIDES_AT: float = 16.2
## Lamps die when the last of them is so far past (x of the lamp, metres past it), the last two before the first of them.
const BEHIND_THEM: Array[Vector2] = [Vector2(10.0, 30.0), Vector2(44.0, 24.0), Vector2(78.0, 14.0), Vector2(112.0, 5.0)]
const IN_FRONT: Array[float] = [146.0, 180.0]
const IN_FRONT_BY: float = 9.0
const NEXT_AFTER: float = 0.55
## Everything that goes dark on this ride, for whoever begins after it.
const ALL_DARK_TO: float = 181.0

## Host: something is to be said.
signal says(beats: Array)
## Host: who has a light on is told how to put it out, or, with `on`, how to light it again (a peer).
signal hints(peer: int, on: bool)
## Host: they were counted on the bench, and there was one more.
signal counted

var state: State = State.WAITING
var clock: float = 0.0
var lamps: RoadLamps
## Every peer: how dead the air is (0 the night as it is, 1 nothing but one's own breath).
var hush: float = 0.0
var one_more: OneMore

var _friend: RoadFriend
var _loss: TreeLoss
var _fog: RoadFog
var _done: Dictionary[StringName, bool] = {}
var _hold_clock: float = 0.0
var _gone_front: float = -1.0
var _step_from: Vector3 = Vector3.ZERO


static func create(level: Node, of_lamps: RoadLamps, friend: RoadFriend, fog: RoadFog) -> RoadEvents:
	var made: RoadEvents = RoadEvents.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made.lamps = of_lamps
	made._friend = friend
	made._fog = fog
	level.add_child(made)
	return made


## His camcorder is made later than the road.
func film_with(loss: TreeLoss) -> void:
	_loss = loss


# ---- the host -------------------------------------------------------------------------------------------------------

## Where he stops on his way (metres along it); INF when nothing stops him any more.
func holds_him_at(way: PackedVector3Array) -> float:
	if state >= State.GOING_OUT:
		return INF
	for index: int in way.size():
		if way[index].x >= BUS_STOP_X:
			return PathWalker.project(way, way[index])
	return INF


## Host, every tick of the ride once the locusts are gone. `is_silent`: nobody is speaking.
func tick(delta: float, team: Array[Player], is_silent: bool) -> void:
	clock += delta
	match state:
		State.WAITING:
			if _friend.global_position.x > BUS_STOP_X - HOLDS_FROM:
				_hold(delta, team)
			if _friend.speed >= 0.1 or absf(_friend.global_position.x - BUS_STOP_X) > 4.0 or not is_silent:
				clock = 0.0
			elif _any_near(team) or clock >= ASKS_ANYWAY:
				_ask()
		State.ASKED:
			_hold(delta, team)
			_wait_for_the_dark(team, is_silent)
		State.DARK:
			_hold(delta, team)
			_let_them_die(team)
		State.GOING_OUT:
			_follow_them(delta, team, is_silent)


func _ask() -> void:
	_enter(State.ASKED)
	_apply_waits.rpc(true)
	says.emit(ChapterOneTalks.KILL_LIGHTS)


func _enter(next: State) -> void:
	state = next
	clock = 0.0
	_done.clear()


## Once in this part, when its clock has come to `when`.
func _at(what: StringName, when: float) -> bool:
	if clock < when or _done.has(what):
		return false
	_done[what] = true
	return true


## He puts his own out first.
func _wait_for_the_dark(team: Array[Player], is_silent: bool) -> void:
	if not is_silent and clock < GIVE_UP_AFTER:
		# While he still asks nobody is late.
		clock = minf(clock, 0.4)
	if _at(&"his", 0.4):
		_his_lights(false)
	var lit: Array[Player] = team.filter(func(player: Player) -> bool: return has_light(player))
	if (lit.is_empty() and clock >= 0.5) or clock >= GIVE_UP_AFTER:
		_step_from = team[0].global_position
		_enter(State.DARK)
		return
	if _at(&"hint", HINT_AFTER):
		for player: Player in lit:
			hints.emit(player.get_multiplayer_authority(), false)
	if _at(&"chicken", CHICKEN_AFTER):
		says.emit(ChapterOneTalks.CHICKEN)


func _his_lights(on: bool) -> void:
	var lamp: BikeLamp = _friend.lamp()
	if lamp != null:
		lamp.put(on)
	if _loss != null:
		_loss.set_lamp(on)


## Whether this player lights anything: the lamp of their bike, a flashlight, the phone.
static func has_light(player: Player) -> bool:
	var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), player.get_tree())
	if bike != null and bike.lamp != null and bike.lamp.is_lit:
		return true
	return player.flashlight.is_on or player.pocket_light.visible


## The black: their own doing first, then not.
func _let_them_die(team: Array[Player]) -> void:
	if _at(&"stop_lamp", STOP_LAMP_AT):
		lamps.go_out(RoadLamps.BUS_STOP)
	if _at(&"hush", HUSH_AT):
		silence(1.0)
	if _at(&"words", WORDS_AT):
		says.emit(ChapterOneTalks.IN_THE_DARK)
	if _at(&"fog", FOG_PARTS_AT):
		_fog.clear_to(FOG_PARTS, 2.0)
	for one: Vector2 in DYING:
		if _at(StringName("lamp%d" % int(one.x)), one.y):
			lamps.go_out(lamps.nearest_to(one.x))
	if _at(&"look_back", LOOK_BACK_AT):
		says.emit(ChapterOneTalks.LAMPS_DIE)
	if _at(&"fog_back", FOG_CLOSES_AT):
		_fog.clear_to(RoadFog.CLEAR_NONE, 2.5)
	if one_more != null and clock >= ONE_MORE.x and not _done.has(&"one_more") \
			and (clock >= ONE_MORE.y or team.any(func(player: Player) -> bool: return one_more.is_seen_by(player))):
		_done[&"one_more"] = true
		if one_more.has_room(team):
			one_more.flash(PackedInt32Array(team.map(func(player: Player) -> int: return player.character)))
			counted.emit()
	for one: Vector2 in STEPS:
		if _at(StringName("step%d" % int(one.y)), one.x):
			_apply_step.rpc(_behind(team, one.y))
	if _at(&"lights_on", LIGHTS_ON_AT):
		_apply_waits.rpc(false)
		says.emit(ChapterOneTalks.LIGHTS_ON)
		_his_lights(true)
	if one_more != null and one_more.wet > 0 and _at(&"burns_again", BURNS_AGAIN_AT):
		one_more.burn()
	if clock >= RIDES_AT:
		_enter(State.GOING_OUT)
		for player: Player in team:
			if not has_light(player):
				hints.emit(player.get_multiplayer_authority(), true)


## On the road behind the last of them.
func _behind(team: Array[Player], metres: float) -> Vector3:
	var last: Player = _last(team)
	return last.global_position + Vector3(-metres, 0.0, 0.6)


func _follow_them(delta: float, team: Array[Player], is_silent: bool) -> void:
	var last: float = _last(team).global_position.x
	var first: float = -INF
	for player: Player in team:
		first = maxf(first, player.global_position.x)
	if last >= BUS_STOP_X + LEFT_BEHIND and _at(&"left_behind", 0.0):
		lamps.go_out(RoadLamps.BUS_STOP)
	for index: int in BEHIND_THEM.size():
		var one: Vector2 = BEHIND_THEM[index]
		if last >= one.x + one.y and not _done.has(StringName("past%d" % index)):
			_done[StringName("past%d" % index)] = true
			lamps.go_out(lamps.nearest_to(one.x))
	if _done.has(&"past1") and is_silent and _at(&"wiring", 0.0):
		says.emit(ChapterOneTalks.WIRING)
	if _gone_front < 0.0:
		if first >= IN_FRONT[0] - IN_FRONT_BY:
			_gone_front = 0.0
			lamps.go_out(lamps.nearest_to(IN_FRONT[0]))
			says.emit(ChapterOneTalks.IN_FRONT)
		return
	_gone_front += delta
	if _gone_front >= NEXT_AFTER:
		lamps.go_out(lamps.nearest_to(IN_FRONT[1]))
		_enter(State.PAST)


## Host: behind them already (a checkpoint after it): dark, and nobody sees it happen. `with_hush`: before the scream.
func skip(with_hush: bool) -> void:
	state = State.PAST
	_apply_waits.rpc(false)
	var dark: Array[int] = [RoadLamps.BUS_STOP]
	for index: int in lamps.posts.size():
		var x: float = lamps.posts[index].global_position.x
		if x >= DYING[0].x - 1.0 and x <= ALL_DARK_TO:
			dark.append(index)
	lamps.set_dark(dark, true)
	silence(1.0 if with_hush else 0.0)
	if one_more != null:
		one_more.skip(Graybox.players(get_tree()).size())


## Host: the air goes dead (1), or the night comes back (0).
func silence(share: float) -> void:
	if multiplayer.is_server() and not is_equal_approx(share, hush):
		_apply_hush.rpc(share)


func send_state(peer_id: int) -> void:
	lamps.send_state(peer_id)
	if one_more != null:
		one_more.send_state(peer_id)
	if hush > 0.0:
		_apply_hush.rpc_id(peer_id, hush)
	if is_in_group(BikeLamp.KEEPS_DARK):
		_apply_waits.rpc_id(peer_id, true)


## Nobody rides on alone into the dark.
func _hold(delta: float, team: Array[Player]) -> void:
	_hold_clock -= delta
	if _hold_clock > 0.0:
		return
	_hold_clock = HOLD_EVERY
	for player: Player in team:
		var bike: Vehicle = Vehicle.of_peer(player.get_multiplayer_authority(), get_tree())
		if bike != null and player.global_position.x > _friend.global_position.x + PAST_HIM:
			bike.hold_back(0.0, Vector3.RIGHT, false)


func _any_near(team: Array[Player]) -> bool:
	return team.any(func(player: Player) -> bool: return player.global_position.distance_to(_friend.global_position) <= NEAR)


static func _last(team: Array[Player]) -> Player:
	var last: Player = team[0]
	for player: Player in team:
		if player.global_position.x < last.global_position.x:
			last = player
	return last


# ---- every peer -----------------------------------------------------------------------------------------------------

## Every peer: from his asking until he says "lights on" the key of a bike's lamp only puts it out.
@rpc("authority", "call_local", "reliable")
func _apply_waits(on: bool) -> void:
	if on:
		add_to_group(BikeLamp.KEEPS_DARK)
		if one_more != null:
			one_more.prepare(PackedInt32Array(Graybox.players(get_tree()).map(func(player: Player) -> int: return player.character)))
	elif is_in_group(BikeLamp.KEEPS_DARK):
		remove_from_group(BikeLamp.KEEPS_DARK)


@rpc("authority", "call_local", "reliable")
func _apply_hush(share: float) -> void:
	if not is_finite(share):
		return
	hush = clampf(share, 0.0, 1.0)
	if hush > 0.0:
		add_to_group(QUIET_GROUP)
	elif is_in_group(QUIET_GROUP):
		remove_from_group(QUIET_GROUP)


## One hoof on the asphalt. Nothing is there to be seen.
@rpc("authority", "call_local", "reliable")
func _apply_step(at: Vector3) -> void:
	if at.is_finite():
		AiSfx.play_at(self, "cow_step", at, STEP_DB, 60.0)
